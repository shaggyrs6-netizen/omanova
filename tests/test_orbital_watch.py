from datetime import timedelta
import json
import math
import unittest
from observatory.watch import replay as r


class WatchReplay(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.raw = json.loads((r.HERE/'visual-20261219.json').read_text())
        cls.data = r.build(cls.raw)

    def test_catalogue_and_dark_pass(self):
        ids={o['id'] for o in self.data['objects']}
        self.assertTrue({48274,25544,53807,20580,61045,67232} <= ids)
        self.assertTrue(any(o['kind']=='Rocket body' for o in self.data['objects']))
        self.assertEqual(len(ids),len(self.data['objects']))
        self.assertFalse(any(p['id']==25544 for p in self.data['passes']))
        css=next(p for p in self.data['passes'] if p['id']==48274)
        self.assertEqual((css['start'],css['peak'],css['end']),(3600,3770,3870))
        self.assertAlmostEqual(css['high'],30.6,places=1)
        self.assertEqual(css['points'][17][3],21)
        self.assertTrue(all(len(o['track'])==941 for o in self.data['objects']))

    def test_no_stale_or_invalid_elements(self):
        good=next(o for o in self.raw if o['NORAD_CAT_ID']==48274)
        bad=[dict(good,EPOCH=(r.START+timedelta(hours=h)).isoformat()) for h in (-73,7)]
        bad.append(dict(good,MEAN_MOTION=1))
        self.assertFalse(r.build(bad)['objects'])

    def test_blocked_and_unknown(self):
        css=[o for o in self.raw if o['NORAD_CAT_ID']==48274]
        self.assertFalse(r.build(css,terrain={'samples':[60]*720})['passes'])
        self.assertFalse(r.build(css,manual=[{'from':0,'to':359.99,'height':70}])['passes'])
        self.assertIsNone(r.build(css,forecast=lambda _:None)['passes'][0]['cloud'])

    def test_photometry_and_intervals(self):
        self.assertEqual(r.magnitude(2,1000,math.pi/2),2)
        self.assertEqual(r.magnitude(2,2000,math.pi/2),3.5)
        self.assertIsNone(r.magnitude(None,1000,0))
        self.assertIsNone(r.magnitude(1,1000,math.pi))
        self.assertEqual(r.chunks([True,True,False,True,True,True]),[(3,5)])
        for p in self.data['passes']:
            self.assertTrue(all(pt[1]>=pt[3] for pt in p['points']))
            self.assertEqual(p['end']-p['start'],10*(len(p['points'])-1))
