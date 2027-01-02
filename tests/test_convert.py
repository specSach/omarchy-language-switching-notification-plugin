"""Exercise the helper protocol without connecting to a desktop or clipboard."""
import io
import json
import sys
import unittest
from types import SimpleNamespace
from unittest.mock import Mock, patch

from helpers import convert


class ConversionTest(unittest.TestCase):
    def setUp(self):
        self.api = Mock()
        self.field = Mock()
        self.api.get_desktop.return_value.get_child_count.return_value = 1
        self.api.get_desktop.return_value.get_child_at_index.return_value = self.field
        self.field.get_process_id.return_value = 42
        self.field.get_role.return_value = "editor"
        self.field.get_child_count.return_value = 0
        self.field.get_state_set.return_value.contains.return_value = True
        self.field.get_interfaces.return_value = ["Text", "EditableText"]
        self.api.Text.get_n_selections.return_value = 1
        self.api.Text.get_selection.return_value = SimpleNamespace(start_offset=3, end_offset=9)
        self.api.Text.get_text.return_value = "Ghbdtn"
        self.request = {"action": "preview", "from": "us", "to": "ru", "value": "Ghbdtn"}

    def run_session(self, pid, *requests):
        stream = io.StringIO("".join(json.dumps(r) + "\n" for r in requests))
        output = io.StringIO()
        modules = {"gi": Mock(), "gi.repository": SimpleNamespace(Atspi=self.api)}
        with patch.dict(sys.modules, modules), patch("sys.stdin", stream), patch("sys.stdout", output), \
                patch.object(convert, "keymap", return_value=str.maketrans("Ghbdtn", "Привет")):
            convert.main(pid)
        self.assertEqual(self.api.EditableText.mock_calls, [], "must never write to the editor")
        return [json.loads(line) for line in output.getvalue().splitlines()]

    def test_editable_field_is_read_once_and_legacy_writes_are_rejected(self):
        replies = self.run_session(42, self.request, {"action": "apply"}, {"action": "undo"},
                                   {**self.request, "value": "Ghbdtn!"})
        self.assertEqual(replies, [{"value": "Ghbdtn"}, {"preview": "Привет"},
                                   {"error": True}, {"error": True}, {"preview": "Привет!"}])
        self.api.Text.get_text.assert_called_once_with(self.field, 3, 9)

    def test_read_only_field_supports_the_same_preview(self):
        self.field.get_interfaces.return_value = ["Text"]
        self.assertEqual(self.run_session(42, self.request), [{"value": "Ghbdtn"}, {"preview": "Привет"}])

    def test_password_and_unfocused_fields_are_not_read(self):
        self.field.get_role.return_value = self.api.Role.PASSWORD_TEXT
        self.assertEqual(self.run_session(42), [{"value": ""}])
        self.field.get_role.return_value = "editor"
        self.field.get_state_set.return_value.contains.return_value = False
        self.assertEqual(self.run_session(42), [{"value": ""}])
        self.assertEqual(self.run_session(43), [{"value": ""}])
        self.api.Text.get_text.assert_not_called()

    def test_incomplete_or_oversized_selection_falls_back_to_manual_input(self):
        self.api.Text.get_text.return_value = "Ghb"
        self.assertEqual(self.run_session(42, self.request), [{"value": ""}, {"preview": "Привет"}])
        self.api.Text.get_selection.return_value.end_offset = 8196
        self.assertEqual(self.run_session(42), [{"value": ""}])
        self.api.Text.get_text.assert_called_once()

    def test_manual_input_limit_counts_unicode_without_truncating(self):
        text = "😀" * 8192
        replies = self.run_session(0, {**self.request, "value": text + "!"}, {**self.request, "value": text})
        self.assertEqual(replies, [{"value": ""}, {"error": True}, {"preview": text}])
        self.api.init.assert_not_called()
