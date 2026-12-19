"""Persist only the latest preview composition and session in the sample sandbox."""
from pathlib import Path
import json
import os
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]/'.preview/studio'


def save(record):
    if (record['target'] not in ('M42','M31','M45') or
            type(record['camera']) is not int or record['camera'] < 0 or not -180 <= record['angle'] <= 180 or
            not 0 <= record['start'] < record['end'] <= 72):
        raise ValueError("Invalid preview session")
    filename = {'frame':'frame.json','session':'session.json'}[record['kind']]
    with tempfile.NamedTemporaryFile(mode='w', dir=ROOT,delete=False) as f:
        json.dump(record,f,allow_nan=False)
        f.flush()
        os.fsync(f.fileno())
    os.replace(f.name,ROOT/filename)


if __name__ == '__main__':
    save(json.loads(sys.stdin.readline(4096)))
