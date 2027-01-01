"""Transport only. The panel validates all settings before rendering or saving."""
import base64
import json
import re
import sys
import urllib.request
import zlib

URL = "https://raw.githubusercontent.com/specSach/omarchy-language-switching-notification-plugin/main/gallery.json"


def encode(body):
    if not body or len(body) > 16384:
        raise ValueError()
    return "NT3." + base64.urlsafe_b64encode(zlib.compress(body, 9)).decode().rstrip("=")


def decode(code):
    if not re.fullmatch(r"NT3\.[A-Za-z0-9_-]{1,22000}", code):
        raise ValueError()
    packed = base64.urlsafe_b64decode(code[4:] + "=" * (-len(code) % 4))
    decoder = zlib.decompressobj()
    data = decoder.decompress(packed, 16385)
    if len(data) > 16384 or not decoder.eof or decoder.unused_data:
        raise ValueError()
    return data


def transfer(action):
    if action == "fetch":
        with urllib.request.urlopen(URL, timeout=6) as response:
            if response.geturl() != URL:
                raise ValueError()
            raw = response.read(49153)
            if len(raw) > 49152:
                raise ValueError()
    else:
        line = sys.stdin.buffer.readline(22010).strip()
        if action == "encode":
            return {"code": encode(line)}
        raw = decode(line.decode("ascii"))
    data = json.loads(raw)
    if not isinstance(data, dict) or not 1 <= len(data) <= (24 if action == "fetch" else 1):
        raise ValueError()
    return {"items": data}


if __name__ == "__main__":
    try:
        print(json.dumps(transfer(sys.argv[1]), allow_nan=False))
    except (ValueError, OSError, zlib.error, RecursionError):
        sys.exit(1)
