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


def install(current, target):
    if version(target) <= version(current) or latest() != target:
        raise Failure("changedRelease")
    old = check_tree()
    validate(ROOT, current)
    tag = f"refs/tags/v{target}"
    git("fetch", "--quiet", "--no-tags", "--no-recurse-submodules", REMOTE, f"{tag}:{tag}")
    new = git("rev-parse", "--verify", tag+"^{commit}")
    if old == new or git("merge-base", old, new) != old:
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
        formatter = Path("/usr/lib/qt6/bin/qmlformat")
        if formatter.is_file():
            for file in stage.rglob("*.qml"):
                run(str(formatter), str(file))
    if check_tree() != old:
        raise Failure("localChanges")
    if CONFIG.is_file():
        with tempfile.NamedTemporaryFile(dir=CONFIG.parent, delete=False) as copy:
            copy.write(CONFIG.read_bytes())
        os.replace(copy.name, CONFIG.with_suffix(".before-update.json"))
    git("merge", "--quiet", "--ff-only", "--no-overwrite-ignore", new)
    try:
        validate(ROOT, target)
    except Exception as error:
        # --keep refuses to overwrite an edit made during the update.
        if git("rev-parse", "HEAD") != new:
            raise Failure("updateFailed") from error
        git("reset", "--keep", old)
        raise Failure("rolledBack") from error


def main(args):
    if args == ["check"]:
        return {"latest": latest()}
    if len(args) == 3 and args[0] == "install":
        lock = Path(os.environ["XDG_RUNTIME_DIR"])/"osd.language_nt.update.lock"
        with lock.open("a") as handle:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
            install(*args[1:])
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
    if len(args) == 4 and args[0] == "install" and re.fullmatch(r"[0-9]{13}", args[3]):
        runtime = Path(os.environ["XDG_RUNTIME_DIR"])
        reply = result(args[:3])
        with tempfile.NamedTemporaryFile(dir=runtime, mode="w", delete=False) as out:
            json.dump(dict(reply, ticket=args[3]), out)
        os.replace(out.name, runtime/"osd.language_nt.update.json")
    else:
        print(json.dumps(result(args)))
