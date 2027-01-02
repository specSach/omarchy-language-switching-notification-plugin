"""Read a stable release number. Plugin installation belongs to Omarchy."""
import json
import re
import sys
import urllib.error
import urllib.request

API = "https://api.github.com/repos/specSach/omarchy-language-switching-notification-plugin/releases/latest"
MAX_BYTES = 262144


def check():
    request = urllib.request.Request(API, headers={"Accept": "application/vnd.github+json",
                                                   "User-Agent": "Language-OSD-nt"})
    try:
        with urllib.request.urlopen(request, timeout=7) as response:
            if response.geturl() != API:
                return {"error": "badRelease"}
            data = response.read(MAX_BYTES + 1)
        if len(data) > MAX_BYTES:
            return {"error": "badRelease"}
        release = json.loads(data)
    except urllib.error.HTTPError as error:
        error.close()
        return {"error": "rateLimit" if error.code in (403, 429) else "offline"}
    except OSError:
        return {"error": "offline"}
    except (ValueError, RecursionError):
        return {"error": "badRelease"}
    if not isinstance(release, dict) or release.get("draft") is not False or release.get("prerelease") is not False:
        return {"error": "badRelease"}
    tag = release.get("tag_name")
    if not isinstance(tag, str) or not re.fullmatch(r"v(?:0|[1-9]\d{0,5})(?:\.(?:0|[1-9]\d{0,5})){2}", tag, re.ASCII):
        return {"error": "badRelease"}
    return {"latest": tag[1:]}


if __name__ == "__main__":
    if sys.argv[1:] != ["check"]:
        sys.exit("Usage: update.py check")
    print(json.dumps(check()))
