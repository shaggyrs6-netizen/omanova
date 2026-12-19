from datetime import date, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import patch
import json
from observatory.watch import live as w
from worker import write

SITE=dict(name='Test',lat=36.16,lon=-86.78,elevation=0,observingHeight=1.7,timezone='America/Chicago',horizon=[])
NOW=w.utc('2026-12-19T13:00:00Z')
DAY=date(2026,12,19)
CSS=next(row for row in json.loads((w.replay.HERE/'visual-20261219.json').read_text()) if row['NORAD_CAT_ID']==48274)


class LiveWatch(TestCase):
    def test_geometry_and_forecast(self):
        clouds={w.utc("2026-12-19T23:00Z"):{'cloud_cover':91}}
        d=w.calculate([CSS],{},SITE,None,DAY,NOW,clouds,w.iso(NOW))
        p=d['passes'][0]
        self.assertEqual(p['cloud'],91)
        self.assertEqual(d['stamps'][p['peak']//60][1],"CST")
        self.assertIsNone(w.calculate([CSS],{},SITE,None,DAY,NOW,clouds,None)['passes'][0]['cloud'])
        self.assertEqual(w.calculate([CSS],{},SITE,{'samples':[70]*720},DAY,NOW,{},None)['passes'],[])
        blocked=dict(SITE,horizon=[{'from':0,'to':359.99,'height':85}])
        self.assertEqual(w.calculate([CSS],{},blocked,None,DAY,NOW,{},None)['passes'],[])
        self.assertFalse(w.calculate([CSS],{},SITE,None,DAY,NOW+timedelta(hours=14),{},None)['passes'])

    def test_dst_and_past(self):
        d=w.calculate([],{},SITE,None,date(2026,10,31),w.utc('2026-10-31T20:00Z'),{},None)
        self.assertEqual([s[1] for s in d['stamps'] if s[0]=='01:00'],['CDT','CST'])
        with self.assertRaises(ValueError):
            w.calculate([],{},SITE,None,DAY,NOW+timedelta(days=2),{},None)

    def test_cache_respects_optout_pause_and_age(self):
        with TemporaryDirectory() as folder,patch.object(w,'get_json',side_effect=AssertionError):
            root=Path(folder)
            write(root/'orbit.json',dict(fetched=w.iso(NOW),data=[CSS]))
            self.assertEqual(w.catalogue(root,{'online':False},NOW,True)[0],[CSS])
            write(root/'celestrak-pause.json',dict(paused=True,error='HTTP 503'))
            self.assertIn('paused',w.catalogue(root,{'online':True},NOW,True)[2])
            self.assertEqual(w.catalogue(root,{'online':False},NOW+timedelta(days=4),True)[0],[])
