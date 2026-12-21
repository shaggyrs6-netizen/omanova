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
