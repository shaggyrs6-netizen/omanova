import errno
import socket
import ssl
import unittest
from datetime import timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock
from urllib.error import HTTPError, URLError

from worker import DEMO_NOW, orbital_feed, orbital_pause, update_source, utc


class DownloadRecovery(unittest.TestCase):
    def test_boot_dns_backoff_survives_cache_reuse_and_resets(self):
        with TemporaryDirectory() as tmp:
            cache = {"data": ["old"]}
            now = DEMO_NOW
            fetch = Mock(side_effect=URLError(socket.gaierror("private URL")))
            for minutes in [1, 5, 15, 30, 60, 120]:
                orbital_feed(Path(tmp), cache, now, fetch, Mock(), "Stations")
                self.assertEqual(cache["data"], ["old"])
                self.assertEqual(cache["error"], "Network name lookup failed")
                now += timedelta(minutes=minutes)
                self.assertEqual(utc(cache["next"]), now)
                orbital_feed(Path(tmp), cache, now-timedelta(seconds=1),
                             lambda: self.fail("early retry"), Mock(), "Stations")
            orbital_feed(Path(tmp), cache, now, lambda: ["new"], Mock(), "Stations")
            self.assertEqual(cache["data"], ["new"])
            self.assertNotIn("retryCount", cache)
            self.assertEqual(utc(cache["next"]), now + timedelta(hours=2))
            self.assertFalse(orbital_pause(Path(tmp)))

    def test_no_shortened_orbit_wait_after_possible_request(self):
        for error in [TimeoutError(), ssl.SSLError(), ValueError(), ConnectionResetError()]:
            cache = {}
            update_source(cache, DEMO_NOW, timedelta(hours=2), Mock(side_effect=error),
                          Mock(), recovery="orbit")
            self.assertEqual(utc(cache["next"]), DEMO_NOW + timedelta(hours=2))

    def test_weather_network_and_server_errors_keep_valid_cache(self):
        for error, minutes in [
            (URLError(OSError(errno.ENETUNREACH, "private URL")), 1),
            (TimeoutError(), 1), (ValueError("bad data"), 180),
            (HTTPError("private", 503, "", {}, None), 1),
            (HTTPError("private", 503, "", {"Retry-After":"900"}, None), 15),
            (HTTPError("private", 429, "", {"Retry-After":"14400"}, None), 240),
        ]:
            cache = {"fetched":"old time", "data":["old"]}
            update_source(cache, DEMO_NOW, timedelta(hours=3), Mock(side_effect=error),
                          Mock(), recovery="weather")
            self.assertEqual(utc(cache["next"]), DEMO_NOW + timedelta(minutes=minutes))
            self.assertEqual(cache["fetched"], "old time")
            self.assertEqual(cache["data"], ["old"])
            self.assertNotIn("private", str(cache))

    def test_http_503_never_auto_resumes_orbits(self):
        with TemporaryDirectory() as tmp:
            fetch = Mock(side_effect=HTTPError("private", 503, "", {}, None))
            cache = {}
            for when in (DEMO_NOW, DEMO_NOW+timedelta(days=2)):
                orbital_feed(Path(tmp), cache, when, fetch, Mock(), "Stations")
            fetch.assert_called_once()
            self.assertTrue(orbital_pause(Path(tmp))["paused"])
