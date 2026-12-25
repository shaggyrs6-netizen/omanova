from datetime import UTC, datetime, timedelta
import csv
import io
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

from skyfield.api import load
from observatory.trains import trains
from worker import orbital_pause, read, write


class RecentOrbitsTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.state = Path(tmp.name)
        self.ts = load.timescale(builtin=True)
        self.now = datetime.now(UTC)
        self.launch = self.now - timedelta(days=1)
        self.rows = [dict(id=f"00000000-0000-0000-0000-{n:012}", name=f"Starlink Group 31-{n}",
                          net=self.launch.isoformat(), launch_designator=f"{self.launch.year}-{n:03}",
                          status={"id":3}, launch_service_provider={"name":"SpaceX"}) for n in (1,2)]
        self.cache()

    def cache(self):
        write(self.state/"recent.json", dict(data={"results":self.rows}, fetched=self.now.isoformat()))

    def run_feed(self, online=True):
        return trains.live_rows(None,self.ts,None,self.state,self.now,online,False,self.state)[0][:2]

    def test_shared_catalogue_missing_batch_is_not_an_http_error(self):
        row = read(trains.ROOT/"tests/fixtures/stations.json", [])[0].copy()
        row.update(OBJECT_ID=self.rows[0]["launch_designator"]+"A", OBJECT_NAME="STARLINK-12345",
                   EPOCH=self.now.replace(tzinfo=None).isoformat())
        stream = io.StringIO()
        writer = csv.DictWriter(stream,fieldnames=list(row))
        writer.writeheader()
        writer.writerow(row)
        with patch.object(trains,"get_bytes",return_value=stream.getvalue().encode()) as fetch:
            first = self.run_feed()
            self.assertEqual([r["members"] for r in first],[1,0])
            self.assertEqual(first[1]["windows"],[])
            self.run_feed()
            fetch.assert_called_once_with(trains.RECENT_ORBITS, max_bytes=2_000_000)
        self.assertFalse(orbital_pause(self.state).get("paused"))

    def test_no_opt_in_or_missing_designator_makes_no_request(self):
        with patch.object(trains,"get_bytes") as fetch:
            self.run_feed(False)
            for row in self.rows:
                row.pop("launch_designator")
            self.cache()
            self.assertTrue(all(not r["members"] for r in self.run_feed()))
            fetch.assert_not_called()

    def test_real_http_error_still_stops_all_queries(self):
        error = HTTPError(trains.RECENT_ORBITS,404,"missing",None,None)
        with patch.object(trains,"get_bytes",side_effect=error) as fetch:
            self.run_feed()
            self.run_feed()
            fetch.assert_called_once()
        self.assertTrue(orbital_pause(self.state)["paused"])
