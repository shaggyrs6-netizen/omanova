import unittest
from datetime import datetime
from observatory.field.field import window_caption


class FinderTimeTest(unittest.TestCase):
    def caption(self, start, end):
        a, b = datetime.fromisoformat(start), datetime.fromisoformat(end)
        return window_caption(a, b, a + (b-a)/2, "America/Chicago")

    def test_one_evening(self):
        result = self.caption("2026-11-10T00:00Z", "2026-11-10T02:00Z")
        self.assertEqual(result["rangeLabel"], "Mon 18:00 – 20:00 CST")
        self.assertEqual(result["peakLabel"], "19:00")

    def test_across_midnight(self):
        result = self.caption("2026-11-10T04:00Z", "2026-11-10T08:00Z")
        self.assertEqual(result["rangeLabel"], "Mon 22:00 – Tue 02:00 CST")

    def test_repeated_hour(self):
        result = self.caption("2026-11-01T06:10Z", "2026-11-01T07:10Z")
        self.assertEqual(result["rangeLabel"], "Sun 01:10 CDT – Sun 01:10 CST")
        self.assertEqual(result["peakLabel"], "01:40 CDT")
