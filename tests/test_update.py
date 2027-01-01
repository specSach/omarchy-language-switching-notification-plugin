"""Use a disposable local remote. Never touch the installed plugin or GitHub."""
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError

from helpers import update


class ReleaseTest(unittest.TestCase):
    def test_api_filters(self):
        with patch.object(update.urllib.request, "urlopen") as request:
            response = request.return_value.__enter__.return_value
            stable = dict(tag_name="v2.10.0", draft=False, prerelease=False)
            response.read.return_value = json.dumps(stable).encode()
            self.assertEqual(update.latest(), "2.10.0")
            for change in (dict(draft=True), dict(prerelease=True), dict(tag_name="v2.1.0-beta"),
                           dict(tag_name="v1.0.0/../main"), dict(tag_name="v02.0.0")):
                response.read.return_value = json.dumps({**stable, **change}).encode()
                with self.assertRaisesRegex(update.Failure, "badRelease"):
                    update.latest()
            request.side_effect = URLError("unreachable")
            with self.assertRaisesRegex(update.Failure, "offline"):
                update.latest()
            request.side_effect = HTTPError(update.API, 429, "rate", None, None)
            with self.assertRaisesRegex(update.Failure, "rateLimit"):
                update.latest()
            request.side_effect = None
            for body in (b"<html>not a release</html>", b" " * 262145):
                response.read.return_value = body
                with self.assertRaisesRegex(update.Failure, "badRelease"):
                    update.latest()


class InstallTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        remote = base/"remote"
        self.root = base/"installed"
        self.config = base/"osd.language_nt.json"
        self.config.write_text('{"style":"dot"}\n')
        self.git(base, "init", "--quiet", "-b", "main", str(remote))
        manifest = {"id":"osd.language_nt","version":"2.1.0"}
        (remote/"manifest.json").write_text(json.dumps(manifest))
        self.git(remote, "add", ".")
        self.git(remote, "commit", "-qm", "initial")
        self.git(base, "clone", "-q", str(remote), str(self.root))
        self.old = self.git(self.root, "rev-parse", "HEAD")
        for value in ("2.2.0", "2.3.0"):
            manifest["version"] = value
            (remote/"manifest.json").write_text(json.dumps(manifest))
            self.git(remote, "commit", "-qam", value)
            self.git(remote, "tag", "v"+value)
        for key, value in (("ROOT", self.root), ("CONFIG", self.config), ("REMOTE", str(remote)),
                           ("latest", lambda:"2.2.0")):
            mock = patch.object(update, key, value)
            mock.start()
            self.addCleanup(mock.stop)
        # Use the real manifest checks. Replace only the host-specific CLI.
        original = update.run

        def run(*args, **kwargs):
            if args[:3] == ("omarchy", "plugin", "validate"):
                if self.fail_after_merge and args[3] == str(self.root) and update.git("rev-parse", "HEAD") != self.old:
                    raise OSError("validation failed")
                return b""
            return original(*args, **kwargs)

        self.fail_after_merge = False
        mock = patch.object(update, "run", run)
        mock.start()
        self.addCleanup(mock.stop)

    def git(self, root, *args):
        return subprocess.check_output(["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                                        "-c", "commit.gpgsign=false", *args], cwd=root, text=True).strip()

    def test_installs_exact_tag_instead_of_main_and_backs_up_settings(self):
        update.install("2.1.0", "2.2.0")
        self.assertEqual(update.git("rev-parse", "HEAD"), update.git("rev-parse", "v2.2.0"))
        self.assertEqual(self.config.with_suffix(".before-update.json").read_bytes(), self.config.read_bytes())

    def test_rejects_modified_tree_and_changed_release(self):
        with self.assertRaisesRegex(update.Failure, "changedRelease"):
            update.install("2.1.0", "2.3.0")
        (self.root/"local").write_text("keep")
        with self.assertRaisesRegex(update.Failure, "localChanges"):
            update.install("2.1.0", "2.2.0")
        self.assertEqual((self.root/"local").read_text(), "keep")
        self.assertEqual(update.git("rev-parse","HEAD"), self.old)

    def test_bad_install_returns_to_original_tree(self):
        self.fail_after_merge = True
        with self.assertRaisesRegex(update.Failure, "rolledBack"):
            update.install("2.1.0", "2.2.0")
        self.assertEqual(update.git("rev-parse","HEAD"), self.old)
        self.assertFalse(update.git("status","--porcelain"))

    def test_pinned_rollback_checks_settings_before_disabling(self):
        remote = Path(update.REMOTE)
        self.git(remote, "tag", "v2.1.0", self.old)
        update.install("2.1.0", "2.2.0")
        installed = update.git("rev-parse","HEAD")
        with patch.object(update, "PREVIOUS", {"2.2.0": ("2.1.0", self.old)}), \
             patch.object(update, "compatible", side_effect=update.Failure("incompatible")) as check, \
             patch.object(update, "reenable") as enable:
            with self.assertRaisesRegex(update.Failure, "incompatible"):
                update.install("2.2.0", "2.1.0", rollback=True)
            self.assertEqual(update.git("rev-parse","HEAD"), installed)
            enable.assert_not_called()
            check.side_effect = None
            original = update.run

            def execute(*args, **kwargs):
                if args[:3] == ("omarchy", "plugin", "disable"):
                    return b""
                return original(*args, **kwargs)

            with patch.object(update, "run", execute):
                update.install("2.2.0", "2.1.0", rollback=True)
            self.assertEqual(update.git("rev-parse","HEAD"), self.old)
            self.assertEqual(self.config.with_suffix(".before-rollback.json").read_bytes(), self.config.read_bytes())
            enable.assert_called_once()

    def test_refuses_a_different_origin_before_fetch(self):
        self.git(self.root, "remote", "set-url", "origin", "https://example.invalid/other.git")
        with self.assertRaisesRegex(update.Failure, "wrongOrigin"):
            update.install("2.1.0", "2.2.0")
        self.assertEqual(update.git("rev-parse", "HEAD"), self.old)

    def test_mismatched_tag_is_rejected_before_backup_or_checkout(self):
        remote = Path(update.REMOTE)
        self.git(remote, "tag", "-f", "v2.2.0", "v2.3.0")
        with self.assertRaisesRegex(update.Failure, "badRelease"):
            update.install("2.1.0", "2.2.0")
        self.assertFalse(self.config.with_suffix(".before-update.json").exists())
        self.assertEqual(update.git("rev-parse", "HEAD"), self.old)
