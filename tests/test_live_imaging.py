"""Deterministic local inputs, no desktop or feed access."""
from datetime import date, timedelta
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from astronomy import utc
from observatory.imaging import live
from observatory.night_context import cached_clouds
from worker import forecast_key, write
from conditions import FIELDS

SITE=dict(name='Demo',lat=36.16,lon=-86.78,elevation=0,observingHeight=1.7,
          timezone='America/Chicago',horizon=[])
NOW=utc('2026-12-20T02:00:00Z')
DAY=date(2026,12,19)
PROFILE=dict(cameraMode='tracked', gear=['camera'])


class ImagingLive(unittest.TestCase):
    def test_cameras_are_selected_by_name_and_not_eyepiece(self):
        setup=dict(sensorWidthMm=22.3,sensorHeightMm=14.9,focalLengthMm=420)
        kits=live.camera_list(dict(activeOpticalSetup="B",opticalSetups=[
            dict(name="A",camera=setup),dict(name="Eye",optics={}),dict(name="B",camera=setup)]))
        self.assertEqual([k['name'] for k in kits], ['B','A'])
        self.assertEqual(kits[0]['f'],420)
        self.assertNotIn('pixels',kits[0])
        self.assertTrue(live.camera_list(PROFILE)[0]['example'])

    def test_combined_obstructions_and_past_samples(self):
        site=dict(SITE,horizon=[dict(name='Tree',height=55,**{'from':90,'to':180})])
        weather={NOW:{'cloud_cover':12}}
        data=live.calculate(site,{'samples':[15.]*720}, DAY, NOW, weather, NOW.isoformat(), PROFILE)
        rows=data['targets'][0]['samples']
        self.assertTrue(any(p['past'] for p in rows))
        self.assertTrue(any(not p['past'] for p in rows))
        self.assertTrue({15.,55.}.issubset({p['horizon'] for p in rows}))
        self.assertTrue(all(p['cloud']==12 for p in rows if p['utc'].startswith("2026-12-20T02:")))
        self.assertTrue(any(p['cloud'] is None for p in rows))
        self.assertNotIn('lat',data)
        self.assertEqual(data['date'],'2026-12-19')

    def test_dst_repeated_hour_has_distinct_labels(self):
        d=live.calculate(SITE,None,date(2026,10,31),NOW,{},None,PROFILE)
        samples=d['targets'][0]['samples']
        stamps=[utc(p['utc']) for p in samples]
        self.assertTrue(all(b-a==timedelta(minutes=5) for a,b in zip(stamps,stamps[1:])))
        self.assertEqual(len({r['label'] for r in samples if r['label'].startswith('01:00')}),2)

    def test_expired_mismatched_and_disabled_clouds(self):
        with TemporaryDirectory() as root:
            state=Path(root)
            payload={'hourly':dict(time=['2026-12-20T02:00'],**{k:[10] for k in FIELDS})}
            key=forecast_key(SITE)
            for enabled,place,hours,ok in [(True,key,1,True),(False,key,1,False),(True,'other',0,False),
                                           (True,key,6,False),(True,key,-1,False)]:
                write(state/'weather.json',dict(fetched=(NOW-timedelta(hours=hours)).isoformat(),data=payload,key=place))
                self.assertEqual(bool(cached_clouds(state,dict(place=SITE,settings=dict(weather=enabled)),NOW)[0]),ok)

    def test_stale_snapshot_and_trip_cache_separation(self):
        with patch.object(live,'settings_at',return_value={}),patch.object(live,'location',return_value=dict(SITE,lat=10)), \
             patch.object(live,'point',return_value=(SITE,None)),patch.object(live,'trip_state',return_value=Path('/fixture')), \
             patch.object(live,'equipment_profile',return_value=PROFILE),patch.object(live,'cached_clouds',return_value=({NOW:{}},'fresh',None)) as lookup:
            data=live.build({'source':'trip-destination','night':str(DAY),'stale':True},NOW)
            self.assertEqual(lookup.call_args.args[-1],Path('/fixture'))
            self.assertIsNone(data['weatherFetched'])
            self.assertTrue(all(r['cloud'] is None for r in data['targets'][0]['samples']))
