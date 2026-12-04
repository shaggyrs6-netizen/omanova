"""Usability data must remain local and must not hide freshness/identity gaps."""
from datetime import datetime, UTC, timedelta
import json
import hashlib
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import unittest
from unittest.mock import patch
from runtime_identity import identity
from observatory.night_context import build, cached_clouds
from worker import forecast_key

ROOT=Path(__file__).resolve().parents[1]

class UsabilityTests(unittest.TestCase):
    def test_runtime_identity_only_exposes_valid_build_metadata(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/'manifest.json').write_text('{"version":"0.1.3", "private":"not included"}')
            (p/'.omanova-build.json').write_text(json.dumps({'revision':'a'*40,'private':'not included'}))
            self.assertEqual(identity(p),{'version':'0.1.3','build':'release','revision':'a'*40})
            (p/'.omanova-build.json').write_text('{"revision":"invalid"}')
            self.assertEqual(identity(p)['revision'],'')
            (p/'manifest.json').write_text('[]');self.assertEqual(identity(p)['version'],'unknown')
    def test_identity_command_does_not_create_or_read_observing_state(self):
        with tempfile.TemporaryDirectory() as d:
            state=Path(d)/'absent'
            result=subprocess.run([str(ROOT/'.venv/bin/python'),str(ROOT/'worker.py'),'--state',str(state),'runtime-info'],capture_output=True,text=True,check=True,timeout=10)
            self.assertEqual(json.loads(result.stdout)['version'],json.loads((ROOT/'manifest.json').read_text())['version']);self.assertFalse(state.exists())
    def test_night_strip_is_network_free_dst_aware_and_omits_precise_place(self):
        now=datetime(2026,10,31,18,tzinfo=UTC)
        snapshot={'place':{'id':'sample','lat':40.7,'lon':-74.,'elevation':0,'name':'private sample'},'settings':{'weather':False}}
        with tempfile.TemporaryDirectory() as d, patch('observatory.night_context.system_zone',return_value='America/New_York'), patch.object(socket,'socket',side_effect=AssertionError('No network')):
            data=build(Path(d),snapshot,now)
            self.assertEqual(len(data['hours']),25)
            self.assertTrue(data['sunset']);self.assertTrue(data['sunrise'])
            self.assertGreaterEqual(data['moonFraction'],0)
            self.assertLessEqual(data['moonFraction'],1)
            self.assertIsInstance(data['moonWaxing'],bool)
            self.assertNotIn('private sample',json.dumps(data));self.assertNotIn('lat',data);self.assertTrue(all(r['cloud'] is None for r in data['hours']))
    def test_predawn_rollover_accepts_numpy_boolean_and_uses_previous_night(self):
        now=datetime(2026,11,15,9,tzinfo=UTC)
        snapshot={'place':{'id':'sample','lat':36.16,'lon':-86.78,'elevation':0},'settings':{'weather':False}}
        with tempfile.TemporaryDirectory() as d, patch('observatory.night_context.system_zone',return_value='America/Chicago'), patch.object(socket,'socket',side_effect=AssertionError('No network')):
            data=build(Path(d),snapshot,now)
            self.assertEqual(data['night'],'2026-11-14')
            self.assertEqual(len(data['hours']),24)

    def test_weather_opt_out_and_expiry_do_not_expose_cached_clouds(self):
        now=datetime(2026,11,15,18,tzinfo=UTC);place={'id':'sample','lat':36.,'lon':-86.,'elevation':0}
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);snapshot={'place':place,'settings':{'weather':False}}
            (p/'weather.json').write_text(json.dumps({'key':forecast_key(place),'fetched':(now-timedelta(hours=7)).isoformat(),'data':{}}))
            self.assertEqual(cached_clouds(p,snapshot,now)[0],{})
            snapshot['settings']['weather']=True
            self.assertEqual(cached_clouds(p,snapshot,now)[0],{})

    def test_selected_night_uses_only_its_location_and_eligible_weather(self):
        from conditions import FORECAST_FIELDS
        from observatory.field.field import point
        now = datetime(2026, 11, 9, 23, tzinfo=UTC)
        home, _ = point('active', True)
        destination, _ = point('trip-destination', True)
        snapshot = {'demo': True, 'place': {**home, 'id':'test-home'}, 'settings': {'weather': True}}
        selected = {'source':'trip-destination', 'night':'2026-11-09'}
        hours = {'time': [(now + timedelta(hours=i)).isoformat() for i in range(3)]}
        hours.update({field: [20] * 3 for field in FORECAST_FIELDS})
        hours.update(temperature_2m=[8] * 3, dew_point_2m=[7] * 3, cloud_cover_low=[11] * 3)
        cache = {'fetched': now.isoformat(), 'data': {'hourly': hours}}
        with tempfile.TemporaryDirectory() as d, patch.object(socket, 'socket', side_effect=AssertionError('No network')):
            state = Path(d)
            (state/'weather.json').write_text(json.dumps({**cache, 'key':forecast_key(home)}))
            with patch('observing_context.trip_state', return_value=state):
                no_destination = build(state, snapshot, now, selection=selected)
                self.assertEqual((no_destination['night'], no_destination['zone']), ('2026-11-09', 'Europe/London'))
                self.assertIsNone(no_destination['weatherFetched'])
                key = hashlib.sha256(forecast_key(destination).encode()).hexdigest()[:16]
                (state/f'weather-{key}.json').write_text(json.dumps(cache))
                available = build(state, snapshot, now, selection=selected)
                row = next(row for row in available['hours'] if row['cloud'] is not None)
                self.assertEqual((row['cloud'], row['cloudLow'], row['dewRisk']), (20, 11, 'High'))
                self.assertTrue(any(row['cloud'] is None for row in available['hours']))
                outside = build(state, snapshot, now, selection={**selected,'night':'2026-12-01'})
                self.assertIsNone(outside['weatherFetched'])
                snapshot['settings']['weather'] = False
                paused = build(state, snapshot, now, selection=selected)
                self.assertTrue(all(row['cloud'] is None and row['dewRisk'] is None for row in paused['hours']))
