"""Check stable GitHub releases and install only the selected tag."""
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile
import tempfile
import time
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
REPO = "specSach/omarchy-language-switching-notification-plugin"
REMOTE = f"https://github.com/{REPO}.git"
API = f"https://api.github.com/repos/{REPO}/releases/latest"
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home()/".config")/"omarchy/osd.language_nt.json"


class Failure(Exception):
    pass


def version(value):
    if not isinstance(value, str) or not re.fullmatch(r"(?:0|[1-9]\d{0,5})(?:\.(?:0|[1-9]\d{0,5})){2}", value, re.ASCII):
        raise Failure("badRelease")
    return tuple(map(int, value.split(".")))


def latest():
    request = urllib.request.Request(API, headers={"Accept": "application/vnd.github+json",
                                                   "User-Agent": "Language-OSD-nt"})
    try:
        with urllib.request.urlopen(request, timeout=7) as response:
            data = response.read(262145)
    except urllib.error.HTTPError as error:
        raise Failure("rateLimit" if error.code in (403, 429) else "offline") from error
    except OSError as error:
        raise Failure("offline") from error
    if len(data) > 262144:
        raise Failure("badRelease")
    try:
        release = json.loads(data)
    except ValueError as error:
        raise Failure("badRelease") from error
    if not isinstance(release, dict) or release.get("draft") is not False or release.get("prerelease") is not False:
        raise Failure("badRelease")
    tag = release.get("tag_name")
    if not isinstance(tag, str) or not tag.startswith("v"):
        raise Failure("badRelease")
    version(tag[1:])
    return tag[1:]


def run(*args, timeout=10):
    return subprocess.run(args, cwd=ROOT, timeout=timeout, check=True, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, env=dict(os.environ, GIT_TERMINAL_PROMPT="0")).stdout


def git(*args):
    return run("git", "-c", "core.hooksPath=/dev/null", *args, timeout=40).decode().strip()


def check_tree():
    if not (ROOT/".git").exists() or git("remote", "get-url", "origin") not in (
            REMOTE, REMOTE[:-4], f"git@github.com:{REPO}.git"):
        raise Failure("wrongOrigin")
    if git("branch", "--show-current") != "main" or git("status", "--porcelain", "--untracked-files=normal"):
        raise Failure("localChanges")
    return git("rev-parse", "HEAD")


def validate(path, target):
    manifest = json.loads((path/"manifest.json").read_text())
    if not isinstance(manifest, dict) or manifest.get("id") != "osd.language_nt" or manifest.get("version") != target:
        raise Failure("badRelease")
    run("omarchy", "plugin", "validate", str(path))


PREVIOUS = {"3.0.0": ("2.1.0", "92f77d4aaf0385367e72552cdbe76d0f4bfa557c")}


def reenable():
    # rescanPlugins returns before the registry sees the service-only manifest.
    run("omarchy-shell", "shell", "rescanPlugins")
    wanted = json.loads((ROOT/"manifest.json").read_text())["kinds"]
    for _ in range(30):
        catalog = json.loads(run("omarchy-shell", "shell", "listPlugins"))
        if any(m["id"] == "osd.language_nt" and set(m["kinds"]) == set(wanted) for m in catalog):
            run("omarchy", "plugin", "enable", "osd.language_nt")
            return
        time.sleep(0.1)
    raise Failure("updateFailed")


def compatible(stage, settings):
    checker = """
      const schema = require(process.argv[1])
      const data = schema.parse(require("fs").readFileSync(0,"utf8"))
      const result = schema.validate(data)
      process.exit(result.errors.length ? 1 : 0)
    """
    try:
        subprocess.run(["node", "-e", checker, str(stage/"Config.js")], input=settings,
                       check=True, timeout=5, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except FileNotFoundError as error:
        raise Failure("nodeMissing") from error
    except subprocess.CalledProcessError as error:
        raise Failure("incompatible") from error


def install(current, target, rollback=False):
    if rollback:
        if PREVIOUS.get(current, ("", ""))[0] != target:
            raise Failure("badRelease")
    elif version(target) <= version(current) or latest() != target:
        raise Failure("changedRelease")
    old = check_tree()
    validate(ROOT, current)
    tag = f"refs/tags/v{target}"
    if not rollback or not git("tag", "--list", "v"+target):
        git("fetch", "--quiet", "--no-tags", "--no-recurse-submodules", REMOTE, f"{tag}:{tag}")
    new = git("rev-parse", "--verify", tag+"^{commit}")
    if rollback and (new != PREVIOUS[current][1] or git("rev-parse", f"refs/tags/v{current}^{{commit}}") != old):
        raise Failure("localChanges")
    if old == new or git("merge-base", old, new) != (new if rollback else old):
        raise Failure("localChanges")
    # Validate outside the live plugin directory, before Quickshell sees any file.
    with tempfile.TemporaryDirectory() as work:
        stage = Path(work)/"osd.language_nt"
        archive = Path(work)/"release.tar"
        run("git", "archive", "--format=tar", "-o", str(archive), new)
        with tarfile.open(archive) as tar:
            if any(not (m.isfile() or m.isdir()) for m in tar):
                raise Failure("badRelease")
            tar.extractall(stage, filter="data")
        validate(stage, target)
        if rollback:
            settings = CONFIG.read_bytes() if CONFIG.exists() else b"{}"
            compatible(stage, settings)
        formatter = Path("/usr/lib/qt6/bin/qmlformat")
        if formatter.is_file():
            for file in stage.rglob("*.qml"):
                run(str(formatter), str(file))
    if check_tree() != old:
        raise Failure("localChanges")
    if rollback and (CONFIG.read_bytes() if CONFIG.exists() else b"{}") != settings:
        raise Failure("incompatible")
    if CONFIG.is_file():
        with tempfile.NamedTemporaryFile(dir=CONFIG.parent, delete=False) as copy:
            copy.write(CONFIG.read_bytes())
        os.replace(copy.name, CONFIG.with_suffix(".before-rollback.json" if rollback else ".before-update.json"))
    if not rollback:
        git("merge", "--quiet", "--ff-only", "--no-overwrite-ignore", new)
    try:
        if rollback:
            run("omarchy", "plugin", "disable", "osd.language_nt")
            if check_tree() != old or (CONFIG.read_bytes() if CONFIG.exists() else b"{}") != settings:
                raise Failure("localChanges")
            git("reset", "--keep", new)
        validate(ROOT, target)
    except Exception as error:
        # --keep refuses to overwrite an edit made during the update.
        if git("rev-parse", "HEAD") != new:
            raise Failure("updateFailed") from error
        git("reset", "--keep", old)
        raise Failure("rolledBack") from error
    finally:
        if rollback:
            reenable()


def main(args):
    if args == ["check"]:
        return {"latest": latest()}
    if len(args) == 3 and args[0] in ("install", "rollback"):
        lock = Path(os.environ["XDG_RUNTIME_DIR"])/"osd.language_nt.update.lock"
        with lock.open("a") as handle:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
            install(*args[1:], rollback=args[0] == "rollback")
        return {"installed": args[2]}
    raise Failure("badRelease")


def result(args):
    try:
        return main(args)
    except Failure as error:
        return {"error": str(error)}
    except (OSError, ValueError, KeyError, subprocess.SubprocessError, tarfile.TarError):
        return {"error": "updateFailed"}


if __name__ == "__main__":
    # Omarchy unloads a plugin as soon as its files change. Run the entire
    # transaction outside that object's lifetime, including rollback.
    args = sys.argv[1:]
    if len(args) == 4 and args[0] in ("install", "rollback") and re.fullmatch(r"[0-9]{13}", args[3]):
        runtime = Path(os.environ["XDG_RUNTIME_DIR"])
        reply = result(args[:3])
        with tempfile.NamedTemporaryFile(dir=runtime, mode="w", delete=False) as out:
            json.dump(dict(reply, ticket=args[3]), out)
        os.replace(out.name, runtime/"osd.language_nt.update.json")
    else:
        print(json.dumps(result(args)))
