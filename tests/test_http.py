import unittest

from src.app import handle_request


class HttpTests(unittest.TestCase):
    def test_health(self):
        self.assertEqual(handle_request("/health"), (200, {"status": "ok"}))

    def test_add(self):
        self.assertEqual(handle_request("/add?a=2&b=3"), (200, {"result": 5}))

    def test_bad_numbers(self):
        self.assertEqual(handle_request("/add?a=x&b=3")[0], 400)
