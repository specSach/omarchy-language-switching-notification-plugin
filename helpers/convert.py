"""Read a selection once, then convert plain text without access to the editor."""
import ctypes as c
import json
import re
import sys
import time

MAX_CHARS = 8192


def keymap(source, destination):
    """Map characters by physical XKB position, preserving Shift and AltGr."""
    if not all(re.fullmatch(r"[a-z0-9_]{1,16}", name) for name in (source, destination)):
        raise ValueError("layout")
    lib = c.CDLL("libxkbcommon.so.0")
    ptr, uint, string = c.c_void_p, c.c_uint, c.c_char_p

    def bind(name, result, *args):
        fn = getattr(lib, "xkb_" + name)
        fn.restype, fn.argtypes = result, args
        return fn

    ctx = bind("context_new", ptr, uint)(0)
    if not ctx:
        raise ValueError("context")
    names = (string * 5)(b"evdev", b"pc105", f"{source},{destination}".encode(), b"", b"")
    keyboard = bind("keymap_new_from_names", ptr, ptr, ptr, uint)(ctx, names, 0)
    try:
        if not keyboard:
            raise ValueError("layout")
        symbol = bind("keymap_key_get_syms_by_level", c.c_int, ptr, uint, uint, uint, c.POINTER(c.POINTER(uint)))
        unicode = bind("keysym_to_utf32", uint, uint)

        def glyph(key, group, level):
            syms = c.POINTER(uint)()
            if symbol(keyboard, key, group, level, c.byref(syms)) == 1:
                code = unicode(syms[0])
                if code and chr(code).isprintable():
                    return chr(code)
            return None

        table = {}
        for level in range(4):
            for key in range(10, 62):
                a, b = glyph(key, 0, level), glyph(key, 1, level)
                if a and b:
                    table.setdefault(a, b)
        return str.maketrans(table)
    finally:
        if keyboard:
            bind("keymap_unref", None, ptr)(keyboard)
        bind("context_unref", None, ptr)(ctx)


def selection(pid):
    import gi
    gi.require_version("Atspi", "2.0")
    from gi.repository import Atspi as A
    A.init()
    A.set_timeout(100, 200)
    end = time.monotonic() + 1.5
    root = A.get_desktop(0)
    queue = []
    for i in range(min(root.get_child_count(), 512)):
        if time.monotonic() >= end:
            break
        app = root.get_child_at_index(i)
        if app and app.get_process_id() == pid:
            queue.append(app)
            break
    while queue and time.monotonic() < end:
        obj = queue.pop()
        if obj.get_role() == A.Role.PASSWORD_TEXT or obj.get_process_id() != pid:
            continue
        if obj.get_state_set().contains(A.StateType.FOCUSED) and "Text" in obj.get_interfaces():
            if A.Text.get_n_selections(obj) != 1:
                break
            span = A.Text.get_selection(obj, 0)
            i, j = span.start_offset, span.end_offset
            if not 0 <= i < j <= i + MAX_CHARS:
                break
            value = A.Text.get_text(obj, i, j)
            if len(value) != j-i:
                break
            return value
        for i in range(min(obj.get_child_count(), 256)):
            child = obj.get_child_at_index(i)
            if child and len(queue) < 512:
                queue.append(child)
    raise ValueError("selection")


def emit(**data):
    print(json.dumps(data, ensure_ascii=False), flush=True)


def main(pid):
    # AT-SPI has no atomic range replacement. Only return a snapshot, even
    # when the target advertises editing support. Manual input needs no AT-SPI.
    try:
        value = selection(pid) if pid > 0 else ""
    except Exception:
        value = ""
    emit(value=value)
    for line in sys.stdin:
        try:
            data = json.loads(line)
            if data["action"] != "preview":
                raise ValueError("unsupported action")
            value = data["value"]
            if not isinstance(value, str) or not 0 < len(value) <= MAX_CHARS:
                raise ValueError("input length")
            emit(preview=value.translate(keymap(data["from"], data["to"])))
        except (KeyError, TypeError, ValueError, OSError, RecursionError):
            emit(error=True)


if __name__ == "__main__":
    main(int(sys.argv[1]))
