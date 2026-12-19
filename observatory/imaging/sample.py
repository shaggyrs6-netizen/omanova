"""Generate a reproducible Nashville composition exercise without a user profile."""
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo
from pathlib import Path
from contextlib import closing
import json
import sys
from skyfield.api import load, load_file, wgs84, Star

ROOT = Path(__file__).resolve().parents[2]
START = datetime(2026, 12, 19, 19, tzinfo=ZoneInfo("America/Chicago"))
KIT = [
    ("APS-C", 22.3, 14.9, 400),
    ("Full frame", 36, 24, 500),
    ("Micro 4/3", 17.3, 13, 600),
    ("APS-C", 23.5, 15.6, 800),
]


def build():
    catalogue = json.loads((ROOT/'observatory/field/catalog.json').read_text())
    targets = {t['id']: t for t in catalogue['targets']}
    times = load.timescale(builtin=True).from_datetimes(
        [START+timedelta(minutes=m) for m in range(0, 361, 5)])
    rows = []
    with closing(load_file(str(ROOT/"assets/de440s.bsp"))) as eph:
        observer = (eph['earth']+wgs84.latlon(36.1627,-86.7816)).at(times)
        moon = observer.observe(eph['moon']).apparent()
        sun_alt = observer.observe(eph['sun']).apparent().altaz()[0].degrees
        moon_alt = moon.altaz()[0].degrees
        for key in ("M42", "M31", "M45"):
            t = targets[key]
            obj = observer.observe(Star(ra_hours=t['ra'],dec_degrees=t['dec'])).apparent()
            altitude, azimuth, _ = obj.altaz()
            separation = moon.separation_from(obj).degrees
            samples = []
            for i, (alt, az) in enumerate(zip(altitude.degrees, azimuth.degrees)):
                # Fictional trees, cloud and equipment. No forecast or survey request.
                limit = 12 + 4 * abs((az % 60)-30)/30
                if 90 <= az < 128:
                    limit = 33.4 + (128-az)*0.11
                samples.append(dict(alt=round(alt,2), az=round(az,2), horizon=round(limit,2),
                                    cloud=6 if i<52 else 72, dark=bool(sun_alt[i]<=-18),
                                    moonUp=bool(moon_alt[i]>0), separation=round(separation[i],1)))
            rows.append(dict(id=key,name=t['name'].split(' · ')[1],kind=t['type'],
                             extent=t['extent'],dec=t['dec'],samples=samples))
    return dict(targets=rows, cameras=[dict(name=f"{n} · {f} mm",w=w,h=h,f=f,pixels=6000)
                                       for n,w,h,f in KIT])


if __name__ == "__main__":
    Path(sys.argv[1]).write_text(json.dumps(build(),allow_nan=False))
