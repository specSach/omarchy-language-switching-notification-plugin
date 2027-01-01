"""Local, non-mutating component probes. No window titles or device IDs."""
import json
import shutil
import subprocess


def probe(command):
    try:
        result = subprocess.run(command, timeout=2, capture_output=True, check=True)
        return json.loads(result.stdout)
    except (OSError, ValueError, subprocess.SubprocessError):
        return None


def diagnostics():
    try:
        import gi
        gi.require_version("Atspi", "2.0")
        from gi.repository import Atspi
        atspi = Atspi.init() == 0
    except (ImportError, ValueError):
        atspi = False
    return {
        "Hyprland": bool(probe(["hyprctl", "-j", "version"])),
        "XKB": bool((probe(["hyprctl", "-j", "devices"]) or {}).get("keyboards")),
        "AT-SPI": atspi,
        "Wayland": isinstance(probe(["hyprctl", "-j", "language-nt-caret"]), dict),
        **{name: bool(shutil.which(name)) for name in ("pw-play", "xkbcli", "git", "node", "g++", "pkg-config")}
    }


if __name__ == "__main__":
    print(json.dumps(diagnostics()))
