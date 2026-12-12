"""Speak a short local cue only on explicit request in Field Mode."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile


def render(text, directory):
    root = Path(__file__).resolve().parents[2]
    local = (root/'.preview/lab/speech/usr' if os.environ.get('OMASKY_FIXTURE')=='1'
             else Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')/'omasky/voice/usr')
    env = dict(os.environ)
    engine = shutil.which('flite')
    if not engine and (local/'bin/flite').is_file():
        engine = str(local/'bin/flite')
        env['LD_LIBRARY_PATH'] = str(local/'lib')
    if not engine:
        raise OSError('Local voice unavailable')
    wave = Path(directory)/'cue.wav'
    subprocess.run([engine, '-t', text, '-o', str(wave)], check=True, env=env, timeout=8)
    return wave


if __name__ == '__main__':
    if os.environ.get('OMASKY_FIXTURE') not in ('0','1'):
        raise SystemExit(1)
    cue = sys.stdin.readline(301).strip()
    if not 0<len(cue)<300:
        raise SystemExit(1)
    with tempfile.TemporaryDirectory() as tmp:
        wave = render(cue, tmp)
        os.environ.setdefault('PIPEWIRE_RUNTIME_DIR', f'/run/user/{os.getuid()}')
        subprocess.run(['pw-play',str(wave)],check=True,timeout=20)
