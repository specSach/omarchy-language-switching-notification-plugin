"""Release checks consume metadata only, without contacting GitHub in tests."""
import json
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError

from helpers import update


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        request = patch.object(update.urllib.request, "urlopen")
        self.addCleanup(request.stop)
        self.open = request.start()
        self.response = self.open.return_value.__enter__.return_value
        self.response.geturl.return_value = update.API
        self.stable = dict(tag_name="v3.2.1", draft=False, prerelease=False)

    def test_only_release_number_is_returned(self):
        self.response.read.return_value = json.dumps({**self.stable, "body": "notes", "assets": [{}]}).encode()
        self.assertEqual(update.check(), {"latest": "3.2.1"})
        self.assertEqual(self.open.call_args.args[0].full_url, update.API)

    def test_requires_stable_release(self):
        for change in (dict(draft=True), dict(prerelease=True), dict(draft=0), dict(prerelease=None)):
            self.response.read.return_value = json.dumps({**self.stable, **change}).encode()
            self.assertEqual(update.check(), {"error": "badRelease"})

    def test_rejects_noncanonical_tags(self):
        for tag in ("v2.1.0-beta", "v1.0.0/../main", "v02.0.0", "v1.2.3\n", "v1.2.٣", "3.2.1", None):
            self.response.read.return_value = json.dumps({**self.stable, "tag_name": tag}).encode()
            self.assertEqual(update.check(), {"error": "badRelease"})

    def test_unexpected_endpoint(self):
        self.response.geturl.return_value = "https://example.invalid/"
        self.assertEqual(update.check(), {"error": "badRelease"})
        self.response.read.assert_not_called()

    def test_network_errors(self):
        for status in (403, 429):
            self.open.side_effect = HTTPError(update.API, status, "rate", None, None)
            self.assertEqual(update.check(), {"error": "rateLimit"})
        self.open.side_effect = URLError("unreachable")
        self.assertEqual(update.check(), {"error": "offline"})

    def test_bounded_input(self):
        for body in (b"<html>", b"[]", b"[" * 2000, b"\xff", json.dumps(self.stable).encode() + b" " * 262144):
            self.response.read.return_value = body
            self.assertEqual(update.check(), {"error": "badRelease"})
            self.response.read.assert_called_with(262145)

    def test_legacy_update_requests_refused(self):
        # A cached pre-3.2.1 settings window may still invoke the old CLI.
        for mode in ("install", "rollback"):
            result = subprocess.run([sys.executable, "-I", str(Path(update.__file__)), mode,
                                     "3.2.0", "3.2.1", "1798829900000"],
                                    capture_output=True, timeout=3)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, b"")
            self.assertIn(b"Usage: update.py check", result.stderr)
