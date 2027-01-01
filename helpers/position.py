"""Optional Wayland position sources. Never read or return editor contents."""
import json
import os
import socket
import sys
import time
from pathlib import Path


def emit(**values):
    print(json.dumps(values), flush=True)


def follow():
    path = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"] / ".socket.sock"
    previous = None
    while True:
        with socket.socket(socket.AF_UNIX) as conn:
            conn.settimeout(0.2)
            conn.connect(str(path))
            conn.sendall(b"j/cursorpos")
            point = json.loads(conn.recv(512))
        if point != previous:
            emit(x=point["x"], y=point["y"])
            previous = point
        time.sleep(1 / 30)


def access():
    import gi
    gi.require_version("Atspi", "2.0")
    from gi.repository import Atspi, GLib

    Atspi.init()
    Atspi.set_timeout(80, 160)
    last_mode = None
    pending = None

    def report(source):
        nonlocal pending, last_mode
        pending = None
        try:
            if not source.get_state_set().contains(Atspi.StateType.FOCUSED):
                return
            info = {"pid": source.get_process_id()}
            attrs = source.get_attributes() or {}
            mode = attrs.get("overwrite-mode", attrs.get("overwrite"))
            if mode in ("true", "false") and mode != last_mode:
                info["overwrite"] = mode == "true"
                last_mode = mode
            if source.get_role() != Atspi.Role.PASSWORD_TEXT and "Text" in source.get_interfaces():
                offset = source.get_caret_offset()
                if offset >= 0:
                    rect = source.get_character_extents(offset, Atspi.CoordType.SCREEN)
                    if 0 < rect.height < 500 and max(abs(rect.x), abs(rect.y)) < 100000:
                        info.update(x=rect.x, y=rect.y, h=rect.height)
            emit(**info)
        except (GLib.Error, RuntimeError, TypeError):
            emit()

    def event(e, *_):
        nonlocal pending
        if pending:
            GLib.source_remove(pending)
            pending = None
        if e.type.endswith(":focused") and not e.detail1:
            emit()
        else:
            pending = GLib.timeout_add(24, report, e.source)

    listener = Atspi.EventListener.new(event)
    for kind in ("object:state-changed:focused", "object:text-caret-moved", "object:attributes-changed"):
        listener.register(kind)
    GLib.MainLoop().run()


if __name__ == "__main__":
    if sys.argv[1] == "follow":
        follow()
    elif sys.argv[1] == "access":
        access()
    elif sys.argv[1] == "scroll":
        for path in Path("/sys/class/leds").glob("input*::scrolllock/brightness"):
            try:
                print(int(path.read_text().strip()) > 0)
                break
            except (ValueError, OSError):
                continue
