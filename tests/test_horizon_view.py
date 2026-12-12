import os
import unittest
from unittest.mock import patch

from observatory.horizon_view import frame


class PanoramaTests(unittest.TestCase):
    @patch.dict(os.environ, {"OMASKY_FIXTURE":"1", "OMASKY_STATE":"", "OMANOVA_TRIP_STATE":""})
    def test_sample_frame(self):
        sky = frame({"source":"active","time":"2026-11-09T23:43:00Z"})
        self.assertEqual(len(sky["skyline"]),720)
        self.assertFalse(any(sky["skyline"]))
        self.assertGreater(len(sky["stars"]),50)
        self.assertIn("17:43",sky["localTime"])
        for point in sky["objects"]:
            self.assertTrue(0 <= point["az"] < 360)
            self.assertTrue(-90 <= point["el"] <= 90)

    def test_outside_planning_range(self):
        with self.assertRaises(ValueError):
            frame({"source":"active","time":"1999-01-01T00:00:00Z"})
