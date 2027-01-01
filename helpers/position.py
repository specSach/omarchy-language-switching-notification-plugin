"""Optional Wayland position sources. Never read or return editor contents."""
import json
import os
import socket
import sys
import time
from pathlib import Path


def emit(**values):
    print(json.dumps(values), flush=True)


def follow(caret=False, generation=0):
    path = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"] / ".socket.sock"
    previous = None
    while True:
        with socket.socket(socket.AF_UNIX) as conn:
            conn.settimeout(0.2)
            conn.connect(str(path))
            conn.sendall(b"j/language-nt-caret" if caret else b"j/cursorpos")
            point = json.loads(conn.recv(512))
        if not point:
            if caret:
                emit(lost=True, generation=generation)
            return
        if point != previous:
            emit(x=point["x"], y=point["y"], h=point.get("h", 0), generation=generation)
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

    focused = None
    motion = False
    edits = False
    generation = 0
    remainder = b""

    def rectangle(source, offset, coord):
        try:
            rect = source.get_character_extents(offset, coord)
            if rect.height <= 0 and offset > 0 and offset == source.get_character_count():
                rect = source.get_character_extents(offset - 1, coord)
                rect.x += rect.width
            if 0 < rect.height < 500 and max(abs(rect.x), abs(rect.y)) < 100000:
                return {"x": rect.x, "y": rect.y, "h": rect.height}
        except (GLib.Error, RuntimeError, TypeError):
            pass
        return {}

    def report(source, ticket=0, moved=False, edited=False):
        nonlocal last_mode
        info = {"ticket": ticket, "moved": moved, "edited": edited, "generation": generation}
        try:
            if not source or not source.get_state_set().contains(Atspi.StateType.FOCUSED):
                return
            info["pid"] = source.get_process_id()
            if source.get_role() == Atspi.Role.PASSWORD_TEXT:
                info["privateField"] = True
                return
            if edited:
                return  # Do not inspect event payloads, characters or selections.
            if ticket:
                info["editable"] = "EditableText" in source.get_interfaces()
            attrs = source.get_attributes() or {}
            mode = attrs.get("overwrite-mode", attrs.get("overwrite"))
            if mode in ("true", "false") and mode != last_mode:
                info["overwrite"] = mode == "true"
                last_mode = mode
            if (ticket or moved) and "Text" in source.get_interfaces():
                offset = source.get_caret_offset()
                if offset >= 0:
                    info.update(rectangle(source, offset, Atspi.CoordType.SCREEN))
                    info["local"] = rectangle(source, offset, Atspi.CoordType.WINDOW)
        except (GLib.Error, RuntimeError, TypeError):
            pass
        finally:
            emit(**info)

    def delayed():
        nonlocal pending
        pending = None
        report(focused)
        return False

    def request(stream, condition):
        nonlocal motion, edits, generation, remainder
        line = os.read(stream.fileno(), 4096)
        if not line:
            loop.quit()
            return False
        # A burst of layout changes only needs the newest request.
        ticket = None
        *lines, remainder = (remainder + line).split(b"\n")
        for value in lines:
            if value.startswith(b"watch:"):
                _, serial, mode = value.split(b":")
                generation = int(serial)
                motion = mode != b"off"
                if edits != (mode == b"edits"):
                    edits = not edits
                    change = listener.register if edits else listener.deregister
                    change("object:text-changed")
            elif value.isdigit():
                ticket = value
        if ticket:
            report(focused, int(ticket))
        return True

    def event(e, *_):
        nonlocal pending, focused
        losing = e.type.endswith(":focused") and not e.detail1
        if (losing or "attributes-changed" in e.type) and e.source != focused:
            return
        if pending:
            GLib.source_remove(pending)
            pending = None
        if losing:
            try:
                emit(lost=True, pid=focused.get_process_id(), generation=generation)
            except (GLib.Error, RuntimeError, AttributeError):
                pass
            focused = None
        elif "text-changed" in e.type:
            if edits and e.type.startswith(("object:text-changed:insert", "object:text-changed:delete")):
                report(e.source, edited=True)
        else:
            focused = e.source
            if "text-caret-moved" in e.type:
                if motion:
                    report(focused, moved=True)
            else:
                pending = GLib.timeout_add(24, delayed)

    listener = Atspi.EventListener.new(event)
    for kind in ("object:state-changed:focused", "object:text-caret-moved", "object:attributes-changed"):
        listener.register(kind)
    loop = GLib.MainLoop()
    GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, request)
    loop.run()


if __name__ == "__main__":
    if sys.argv[1] in ("follow", "movement"):
        follow(sys.argv[1] == "movement", int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    elif sys.argv[1] == "access":
        access()
    elif sys.argv[1] == "scroll":
        for path in Path("/sys/class/leds").glob("input*::scrolllock/brightness"):
            try:
                print(int(path.read_text().strip()) > 0)
                break
            except (ValueError, OSError):
                continue
