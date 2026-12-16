"""Offline checks for desktop preferences. Never use the logged-in user's helper."""
import json
import socket
import shutil
import sys
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class LivingDesktop(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.env = dict(HOME=tmp.name, PATH=f'{self.home}:/usr/bin',
                        XDG_CONFIG_HOME=tmp.name, XDG_RUNTIME_DIR=tmp.name,
                        PYTHONDONTWRITEBYTECODE='1', WAYLAND_DISPLAY='test')
        self.config = self.home / 'omanova/wallpaper-power.json'
        probe = self.home / 'hyprctl'
        probe.write_text("""#!/bin/sh
case "$1" in
 monitors) echo '[{"name":"DP-1"},{"name":"HDMI-A-1"}]' ;;
 layers) echo '{}' ;;
 *) exit 1 ;;
esac
""")
        probe.chmod(0o700)

    def helper(self,*args,ok=True):
        result = subprocess.run([getattr(self,'launcher',ROOT/'bin/wallpaper'),*args],env=self.env,
                                capture_output=True,text=True,timeout=5)
        self.assertEqual(result.returncode == 0,ok,result.stderr)
        return json.loads(result.stdout)

    def test_first_use(self):
        d=self.helper('status')
        self.assertTrue(d['cinematic'])
        self.assertFalse(d['running'] or d['autostart'])
        self.assertEqual(d['display'],'primary')
        self.assertEqual(d['outputs'],['DP-1','HDMI-A-1'])
        self.assertFalse(self.config.exists())

    def test_settings_and_turn_off_without_control(self):
        # Stand in for Wayland and the built renderer without using either
        # the host compositor or the user's real login entry.
        (self.home/'python3').symlink_to(sys.executable)
        self.env['PATH']=str(self.home)
        with socket.socket(socket.AF_UNIX) as display:
            display.bind(str(self.home/'test'))
            for rel in ('bin/wallpaper','startup_options.py'):
                dest=self.home/rel
                dest.parent.mkdir(exist_ok=True)
                shutil.copy2(ROOT/rel,dest)
            renderer=self.home/'build/omanova-mission-control-preview'
            renderer.parent.mkdir()
            renderer.touch(mode=0o700)
            self.launcher=self.home/'bin/wallpaper'
            status=self.helper('status')
            self.assertTrue(status['startupAvailable'] and status['xdgLogin'])
            self.assertFalse(status['autostart'])
            self.assertTrue(self.helper('startup','on')['enabled'])
            self.assertTrue(self.helper('status')['autostart'])
            self.assertFalse(self.helper('normal')['autostart'])
            self.assertFalse(self.helper('startup','status')['enabled'])

    def test_round_trip_and_legacy_power(self):
        self.config.parent.mkdir()
        self.config.write_text('{"frameRate":15,"batteryRate":0}')
        prefs=dict(display='HDMI-A-1',style=1,lines=0,overlay=3,events=0,direction=7,
                   palette=2,custom='#e5abb9',density=2,atmosphere=0)
        for name,value in prefs.items():
            self.helper('power',name,str(value))
        actual=self.helper('status')
        for name,value in dict(prefs,frameRate=15,batteryRate=0).items():
            self.assertEqual(actual[name],value)
        self.assertFalse(actual['autostart'])
        self.assertEqual(self.helper('power','display','all')['display'],'all')

    def test_invalid_options_dont_overwrite(self):
        self.helper('power','style','2')
        before=self.config.read_bytes()
        for key,value in [('direction','8'),('style','-1'),('display','missing'),
                          ('custom','red'),('overlay','5'),('batteryRate','30'),
                          ('frameRate','60'),('autostart','1')]:
            self.helper('power',key,value,ok=False)
            self.assertEqual(self.config.read_bytes(),before)

    def test_cinematic_pass_and_local_axis(self):
        extra=json.loads((ROOT/'assets/demo-axis.json').read_text())
        axis=extra['axis']
        self.assertEqual(axis['ticks'][0]['clock'],'16:43')
        self.assertEqual(axis['ticks'][-1]['clock'],'00:00')
        self.assertEqual(axis['ticks'][-1]['time'],axis['end'])
        offsets=[p['offset'] for p in extra['arc']]
        self.assertEqual(offsets,sorted(set(offsets)))
        self.assertTrue(offsets[0]<0<offsets[-1])
        now=extra['arc'][offsets.index(0)]
        self.assertAlmostEqual(now['az'],145.69,places=1)
        self.assertAlmostEqual(now['el'],17.21,places=1)
        self.assertTrue(all(p['el']>=0 for p in extra['arc']))

    def test_sample_is_labelled_and_has_a_solar_vector(self):
        frame=json.loads((ROOT/'assets/nashville.json').read_text())
        self.assertEqual(frame['mode'],'sample')
        self.assertAlmostEqual(sum(x*x for x in frame['sunlight']),1)
        self.assertEqual(len(frame['chart']['horizon']),360)
        self.assertEqual(len(frame['satellites']['objects']),2)
