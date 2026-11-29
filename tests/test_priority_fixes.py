"""Regression checks for 0.1.13's review findings."""
from contextlib import closing
from datetime import timedelta
from email.message import Message
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import Mock, patch
from urllib.error import HTTPError

from skyfield.api import load, load_file

from astronomy import utc
from observatory.field import instruments
from observatory.my_night import plan
from observatory.trips.horizon_sky import ROOT, calculate
from worker import orbital_feed, orbital_pause, resume_orbit_downloads


class PriorityFixTests(TestCase):
    def test_http_error_pauses_other_celestrak_sources_until_human_resume(self):
        now = utc('2026-11-29T12:00:00Z')
        header = Message()
        header['Retry-After'] = '1200'
        fetch = Mock(side_effect=HTTPError('https://celestrak.org', 503, '', header, None))
        other = Mock(return_value=['new'])
        first, second = {'data': ['old']}, {'data': ['cached']}
        validate = Mock()
        with TemporaryDirectory() as prefix:
            state = Path(prefix)
            orbital_feed(state, first, now, fetch, validate, 'Watchlist object 42')
            pause = orbital_pause(state)
            self.assertEqual(pause['source'], 'Watchlist object 42')
            self.assertGreaterEqual(utc(pause['resumeAfter']), now + timedelta(minutes=20))
            self.assertEqual(first['data'], ['old'])
            with self.assertRaisesRegex(ValueError, 'cooldown'):
                resume_orbit_downloads(state, now + timedelta(minutes=19))
            later = now + timedelta(minutes=21)
            orbital_feed(state, second, later, other, validate, 'Space stations')
            other.assert_not_called()
            self.assertEqual(second['data'], ['cached'])
            resume_orbit_downloads(state, later)
            orbital_feed(state, first, later, other, validate, 'Watchlist object 42')
            other.assert_called_once()
            self.assertEqual(first['data'], ['new'])
            self.assertFalse(orbital_pause(state).get('paused'))

    def test_legacy_pause_can_be_resumed_and_403_requires_human(self):
        now = utc('2026-11-29T12:00:00Z')
        old = {'data': ['cached'], 'blocked': True, 'error': 'HTTP 503'}
        with TemporaryDirectory() as prefix:
            state = Path(prefix)
            fetch = Mock(side_effect=HTTPError('https://celestrak.org', 403, '', None, None))
            orbital_feed(state, old, now, fetch, Mock(), 'Stations')
            fetch.assert_not_called()
            self.assertEqual(utc(orbital_pause(state)['resumeAfter']), now + timedelta(minutes=15))
            later = now + timedelta(minutes=16)
            resume_orbit_downloads(state, later)
            orbital_feed(state, old, later, fetch, Mock(), 'Stations')
            self.assertEqual(orbital_pause(state)['error'], 'HTTP 403')
            fetch.assert_called_once()
            orbital_feed(state, old, later + timedelta(days=1), fetch, Mock(), 'Stations')
            fetch.assert_called_once()

    def test_stop_cancels_goto_before_its_first_write(self):
        request = {'device':'Telescope Simulator', 'target':'M110',
                   'confirm':True, 'requestId':'123456789abc'}
        connection = 'Telescope Simulator.CONNECTION.CONNECT=On'
        with TemporaryDirectory() as prefix, patch.object(instruments, 'tool', return_value=connection) as tool:
            interlock = Path(prefix)

            def stop_during_pointing(_):
                instruments.mount('stop', request, interlock=interlock)
                return 1.25, 41.5

            with patch.object(instruments, 'pointing', side_effect=stop_during_pointing):
                with self.assertRaisesRegex(ValueError, 'cancelled'):
                    instruments.mount('goto', request, interlock=interlock)
            writes = [entry.args[1][-1] for entry in tool.call_args_list if entry.args[0]=='indi_setprop']
            self.assertEqual(writes, ['Telescope Simulator.TELESCOPE_ABORT_MOTION.ABORT=On'])

    def test_unknown_my_night_target_is_retained_alongside_known_targets(self):
        now = utc('2026-11-29T01:00:00Z')
        unavailable = {'id':'t:NGC99999','kind':'target','name':'An older saved target'}
        known = {'id':'t:M31','kind':'target','name':'Andromeda'}
        picks = [unavailable,known]
        with TemporaryDirectory() as prefix:
            data = Path(prefix)
            context = plan.snapshot_context(data, now, True)
            frame, _ = plan.build({'source':'active','night':'2026-11-28','picks':picks},
                                  context,data,True,now,unavailable['id'])
        self.assertEqual(frame['plan']['picks'],picks)
        self.assertEqual(frame['rows'][0]['category'],'unavailable')
        self.assertFalse(frame['rows'][0]['eligible'])
        self.assertIn('Unavailable in this version',frame['rows'][0]['note'])
        self.assertIn('note',frame['rows'][1])

    def test_clearance_reports_light_at_crossing_time(self):
        now = utc('2026-11-28T11:40:00Z')
        site = {'lat':36.1627,'lon':-86.7816,'elevation':0,'timezone':'America/Chicago',
                'horizon':[{'from':92,'to':118,'height':30}]}
        with closing(load_file(str(ROOT/'assets/de440s.bsp'))) as eph:
            args=(eph,load.timescale(builtin=True),site,None,now,'Mercury')
            with patch('observatory.trips.horizon_sky.next_clear', return_value=utc('2026-11-28T12:46:00Z')):
                data = calculate(*args)
        self.assertEqual(data['nextClearLight'],'daylight')
        self.assertLess(data['sunAltitude'],0)
