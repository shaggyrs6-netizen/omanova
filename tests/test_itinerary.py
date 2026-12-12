from datetime import date, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zoneinfo import ZoneInfo

from observatory.my_night import itinerary as it


class ItineraryTests(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.data = Path(tmp.name)
        (self.data/"my-night").mkdir()
        self.request = dict(source='active',night='2026-11-09',duration='60',gear='eye')

    def generate(self, **kw):
        return it.handle(self.data,{**self.request,**kw})

    def test_fixed_pass_preempts_flexible_stop(self):
        start=it.DEMO_NOW
        times=[start+it.STEP*i for i in range(7)]
        fixed=dict(at=times[1]+timedelta(seconds=20),until=times[2],key='ISS')
        tracks={k:[dict(score=20,key=k,cloud=None,el=30)]*7 for k in ['a','b','c']}
        stops=it.schedule(start,times[-1],[fixed],tracks,times,set(),set())
        self.assertIn(fixed,stops)
        self.assertEqual(stops[0]['until'],times[1])
        self.assertTrue(all(a['until']<=b['at'] for a,b in zip(stops,stops[1:])))

    def test_lengths_and_no_forecast(self):
        for duration in ('15','30','60','120','night'):
            rows=self.generate(duration=duration)['rows']
            self.assertTrue(rows)
            self.assertLessEqual(len(rows),12)
            self.assertTrue(all(s['cloud'] is None and s['el']>s['horizon'] for s in rows))
            self.assertEqual(len({s['key'] for s in rows}),len(rows))
            self.assertTrue(all(a['until']<=b['at'] for a,b in zip(rows,rows[1:])))
            if duration!='night':
                self.assertLessEqual(it.utc(rows[-1]['until'])-it.utc(rows[0]['at']),timedelta(minutes=int(duration)))

    def test_local_midnight_and_dst(self):
        req=dict(duration='custom',start='23:30',finish='00:30')
        data=self.generate(**req)
        self.assertTrue(data['rows'])
        self.assertEqual(data['finish'],'00:30 CST')
        with self.assertRaises(ValueError):
            self.generate(**dict(req,finish='21:00'))
        zone=ZoneInfo('America/Chicago')
        for day,t in [(date(2026,10,31),'01:30'),(date(2026,3,7),'02:30')]:
            with self.assertRaises(ValueError):it.local_time(day,zone,t)

    def test_weather_sky_and_horizon(self):
        with patch.object(it.plan,'weather',return_value=({it.DEMO_NOW.replace(minute=0,second=0):{'cloud_cover':99}},'sample','test')):
            out=self.generate(duration='custom',start='17:30',finish='17:55')
            self.assertFalse(out['rows'])
        place,_=it.plan.get_point('active',True,None)
        place['horizon']=[{'from':0,'to':360,'height':90}]
        with patch.object(it.plan,'get_point',return_value=(place,None)):
            self.assertFalse(self.generate()['rows'])
        self.assertFalse(any(s['kind']=='deep-sky' for s in self.generate(sky='bright')['rows']))

    def test_review_add_save_and_observation(self):
        existing={'id':'t:Moon','kind':'target','name':'Moon'}
        it.write(self.data/'my-night/plan.json',dict(night='2026-11-09',source='active',picks=[existing]))
        session=self.generate()
        def act(action,**extra):
            return it.handle(self.data,dict(action=action,ids=[0],token=session['token'],**extra))
        act('add');act('add')
        picks=it.read(self.data/'my-night/plan.json',{})['picks']
        self.assertEqual(picks[0],existing)
        self.assertEqual(len(picks),len({existing['id'],session['rows'][0]['item']['id']}))
        guide=Path(act('guide')['guide'])
        self.assertIn(session['rows'][0]['name'],guide.read_text())
        act('log',outcome='Missed',note='Tree')
        self.assertIn('Missed',it.read_log(self.data/'observing-log'/it.FILENAME)['entries'][0]['notes'])
        with self.assertRaises(ValueError):act('log',outcome='Seen')
        self.generate()
        with self.assertRaises(ValueError):act('add')
