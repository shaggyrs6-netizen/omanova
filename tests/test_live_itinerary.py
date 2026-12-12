"""Live code paths with only a temporary home and public test coordinates."""
from datetime import datetime, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
import json, os, subprocess, unittest
from worker import DEMO_NOW, write, settings_at
from observatory.my_night import itinerary as it


class LiveSession(unittest.TestCase):
    def setUp(self):
        tmp=TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root=Path(tmp.name)
        self.data=self.root/'omasky'
        self.data.mkdir()
        self.env=dict(os.environ,HOME=str(self.root),XDG_DATA_HOME=str(self.root),
                      OMASKY_STATE=str(self.data),OMASKY_FIXTURE='0',
                      OMANOVA_TRIP_STATE=str(self.root/'omanova-trips'),
                      OMANOVA_EQUIPMENT_STATE=str(self.root/'omanova-equipment'))
        self.place={'name':'Test observatory','id':'test','lat':36.16,'lon':-86.78,'elevation':0}
        self.settings=settings_at(self.data)
        self.settings.update(profiles=[self.place],active='test',weather=False)
        write(self.data/'settings.json',self.settings)
        write(self.data/'snapshot.json',{'place':self.place,'demo':False})
        self.req=dict(action='plan',source='active',night=(datetime.now().date()+timedelta(days=1)).isoformat(),
                      duration='night',gear='eye',sky='dark')

    def send(self,success=True,**req):
        proc=subprocess.run([os.sys.executable,'-B',it.__file__],env=self.env,
            input=json.dumps(req)+'\n',text=True,capture_output=True,timeout=15)
        self.assertEqual(proc.returncode==0,success,proc.stderr+proc.stdout[:150])
        return json.loads(proc.stdout)

    def test_real_paths_with_isolated_data(self):
        result=self.send(**self.req)
        self.assertFalse(result['fixture'])
        self.assertEqual(result['place'],self.place['name'])
        self.assertFalse(any(result['horizon']))
        self.assertTrue(result['rows'])
        self.assertTrue(all(r['cloud'] is None for r in result['rows']))
        self.assertFalse((self.data/'my-night').exists())
        request=dict(ids=[0],token=result['token'])
        self.assertIn('not started',self.send(False,action='log',outcome='Seen',**request)['error'])
        self.send(action='add',**request)
        self.assertTrue((self.root/'omanova-my-night/plan.json').exists())
        guide=self.send(action='guide',**request)
        deck=json.loads(Path(guide['guide']).with_name('deck.json').read_text())
        self.assertEqual(deck['source'],'live')
        self.assertNotIn('simulated',str(deck))
        self.assertFalse(deck['sampleClock'])
        self.place['lon']=-87.2
        write(self.data/'settings.json',self.settings)
        self.assertIn('Location',self.send(False,action='add',**request)['error'])

    def test_no_sample_snapshot_or_token_in_live_data(self):
        write(self.data/'snapshot.json',{'place':self.place,'demo':True})
        self.assertIn('unavailable',self.send(False,**self.req)['error'])

    def test_live_log_uses_observation_instant(self):
        from unittest.mock import patch
        location=dict(self.place,timezone='America/Chicago',horizon=[],useTerrain=False)
        with patch.object(it.plan,'get_point',return_value=(location,None)):
            result=it.handle(self.data,dict(self.req,night='2026-11-09'),DEMO_NOW,fixture=False)
            row=result['rows'][0]
            now=it.utc(row['at'])+timedelta(minutes=2)
            it.handle(self.data,dict(action='log',outcome='Seen',note='Test',token=result['token'],ids=[0]),now,fixture=False)
        log=it.read_log(self.data/'observing-log'/it.FILENAME)
        self.assertEqual(it.utc(log['entries'][0]['observed']),now.replace(second=0,microsecond=0))
        self.assertIn('Field Mode · Seen',log['entries'][0]['notes'])
