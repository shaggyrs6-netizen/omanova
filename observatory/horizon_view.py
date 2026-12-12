"""Plot catalogue objects and the saved skyline for the shared observing night."""
from contextlib import closing
import json
from pathlib import Path
import sys
import numpy as np
from skyfield.api import load, load_file

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from astronomy import utc
from observatory.field.field import point
from observatory.trips.horizon_sky import calculate, combined_altitude
import os


def frame(request):
    when = utc(request["time"])
    if not 2000 <= when.year <= 2051:
        raise ValueError("Outside the supported planning dates")
    sample = os.environ.get("OMASKY_FIXTURE") == "1"
    place, terrain = point(request["source"], sample)
    ts = load.timescale(builtin=True)
    with closing(load_file(str(ROOT / "assets/de440s.bsp"))) as eph:
        result = calculate(eph, ts, place, terrain, when, "Moon")
    result["skyline"] = combined_altitude(np.arange(720) / 2, place["horizon"], terrain).tolist()
    result["manual"] = bool(place["horizon"])
    return result


if __name__ == "__main__":
    request = sys.stdin.buffer.readline(1025)
    if len(request) > 1024 or not request.endswith(b"\n"):
        sys.exit("Expected one sky request")
    print(json.dumps(frame(json.loads(request)), allow_nan=False))
