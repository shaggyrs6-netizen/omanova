from datetime import datetime, timedelta, UTC
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from conditions import weather_hours, FIELDS
from observatory.week.copied import grid, weather_sample, local_events
from observatory.week.actions import calendar
from worker import week_receipts
from zoneinfo import ZoneInfo


class WeekCopy(unittest.TestCase):
    def test_dst(self):
        for month,day,hours in [(3,7,23),(10,31,25)]:
            ticks=grid(datetime(2026,month,day).date(),'America/Chicago')
            self.assertEqual(len(ticks),hours*12+1)
            self.assertEqual(ticks[-1]-ticks[0],timedelta(hours=hours))

    def test_long_forecast(self):
        now=datetime.now(UTC).replace(minute=0,second=0,microsecond=0)
        data={key:[0]*216 for key in FIELDS}
        data['time']=[(now+timedelta(hours=i)).isoformat() for i in range(216)]
        self.assertEqual(len(weather_hours(dict(hourly=data))),216)
        data['time'].append('overflow')
        with self.assertRaises(ValueError):
            weather_hours(dict(hourly=data))
        self.assertEqual(weather_sample(dict(cloud_cover=0)),(None,None))
        self.assertEqual(weather_sample(dict(cloud_cover=1,precipitation=1,visibility=15000)),(1,False))

    def test_after_midnight_calendar(self):
        r=dict(source='active',timezone='Europe/London',title='Moon',site='Test, site',known=True,
               begin='2027-07-05T23:10:00Z',finish='2027-07-06T00:01:00Z')
        content=calendar([r])
        self.assertIn('DTSTART:20270705T231000Z',content)
        self.assertIn('DTEND:20270706T000100Z',content)
        self.assertNotIn('VALARM',content)
        self.assertNotIn('[Sample]',content)

    def test_alert_replay(self):
        with TemporaryDirectory() as d:
            now=datetime.now(UTC)
            self.assertEqual(week_receipts(Path(d),now,['one','one']),['one'])
            self.assertFalse(week_receipts(Path(d),now,['one']))
            self.assertEqual(week_receipts(Path(d),now+timedelta(days=1),['one']),['one'])

    def test_blocked_pass(self):
        ticks=grid(datetime(2026,12,21).date(),'UTC')
        data=dict(kind='station',object_id='25544',name='ISS',station_id='pass',provisional=False,
                  start='2026-12-21T20:00Z',end='2026-12-21T20:02Z',rise='2026-12-21T19:56Z',
                  look=dict(az=90,el=28,direction='E',time='2026-12-21T20:01Z'))
        site=dict(horizon=[{'from':70,'to':110,'height':35,'name':'Trees'}])
        self.assertFalse(local_events([data],site,None,ticks,ZoneInfo('UTC'),[]))
        site['horizon']=[]
        self.assertIn('ISS',local_events([data],site,None,ticks,ZoneInfo('UTC'),[]))


class DestinationWeather(unittest.TestCase):
    def setUp(self):
        from unittest.mock import patch
        from observatory.week import copied
        from worker import forecast_key, write
        from astronomy import iso
        import hashlib
        self.now = datetime(2026, 12, 21, 11, tzinfo=UTC)
        self.site = dict(lat=51.5074, lon=-0.1278)
        self.root = Path(self.enterContext(TemporaryDirectory()))
        self.enterContext(patch.object(copied, 'trip_state', return_value=self.root))
        self.enterContext(patch.object(copied, 'DEFAULT_STATE', self.root))
        self.enterContext(patch('socket.getaddrinfo', side_effect=AssertionError('Unexpected network access')))
        self.fetch = copied.site_forecast
        key = hashlib.sha256(forecast_key(self.site).encode()).hexdigest()[:16]
        self.path = self.root / f'weather-{key}.json'
        write(self.root/'trip.json', dict(weather=False))
        hourly = {key: [0] for key in FIELDS}
        hourly.update(time=[iso(self.now)], visibility=[20000], cloud_cover=[14])
        self.cache = dict(fetched=iso(self.now), data=dict(hourly=hourly))
        write(self.path, self.cache)

    def test_one_time_permission_is_not_required_to_read_fresh_cache(self):
        original = self.path.read_bytes()
        hours, fetched, _ = self.fetch('trip-destination', self.site, {'weather':True}, self.now)
        self.assertEqual(hours[self.now]['cloud_cover'], 14)
        self.assertEqual(fetched, self.cache['fetched'])
        self.assertEqual(self.path.read_bytes(), original)
        self.assertEqual((self.root/'trip.json').read_text(), '{"weather":false}')

    def test_disabled_and_unmatched_forecasts_stay_unknown(self):
        for source, place, enabled in [('active',self.site,True),('trip-destination',self.site,False),
                                       ('trip-destination',dict(lat=36.16,lon=-86.78),True)]:
            with self.subTest(source=source, enabled=enabled):
                self.assertEqual(self.fetch(source,place,{'weather':enabled},self.now)[:2], ({},None))

    def test_destination_age_limits(self):
        for age in [timedelta(hours=6),timedelta(seconds=-1)]:
            self.assertEqual(self.fetch('trip-destination',self.site,{'weather':True},self.now+age)[:2],({},None))
