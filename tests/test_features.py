import ctypes.util
import unittest
from helpers import convert, gallery


class ExchangeTest(unittest.TestCase):
    def test_roundtrip(self):
        body = '{"Тест":{"style":"ring"}}'.encode()
        code = gallery.encode(body)
        self.assertEqual(gallery.decode(code), body)
        for bad in (code[:-3], code + "xxxx", "NT3.<b>", "NT3." + "a" * 22001):
            with self.assertRaises(ValueError):
                gallery.decode(bad)

    def test_limit_decompressed_output(self):
        import base64
        import zlib
        oversized = zlib.compress(b"x" * 2000000)
        with self.assertRaises(ValueError):
            gallery.decode("NT3." + base64.urlsafe_b64encode(oversized).decode().rstrip("="))

    @unittest.skipUnless(ctypes.util.find_library("xkbcommon"), "libxkbcommon not installed")
    def test_reversible_text(self):
        value = "Ghbdtn? vbh! ✨"
        result = value.translate(convert.keymap("us", "ru"))
        self.assertEqual(result, "Привет, мир! ✨")
        self.assertEqual(result.translate(convert.keymap("ru", "us")), value)
        with self.assertRaises(ValueError):
            convert.keymap("us,ru", "fr")
