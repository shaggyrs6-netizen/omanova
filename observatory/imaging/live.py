"""Read-only Skyfield imaging context. Only the shared night/source cross stdin."""
from contextlib import closing
from datetime import date, datetime, timedelta, UTC
import hashlib
import json
from pathlib import Path
import sys
from zoneinfo import ZoneInfo

from skyfield.api import load, load_file, wgs84, Star

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from astronomy import iso
from worker import DEFAULT_STATE, settings_at, location
from observing_context import equipment_profile, trip_state
from observatory.field.field import point, CAT
from observatory.trips.terrain import combined_altitude
from observatory.trips.horizon import place_key
from observatory.trips.trips import night_bounds, validate_config
from observatory.night_context import cached_clouds
from worker import read


def camera_list(profile):
    setups = profile.get('opticalSetups', [])
    active = profile.get('activeOpticalSetup')
    cameras = []
    for row in sorted(setups, key=lambda item: item['name'] != active):
        cam = row.get('camera')
        if cam:
            cameras.append(dict(name=row['name'], w=cam['sensorWidthMm'], h=cam['sensorHeightMm'],
                                f=cam['focalLengthMm'], saved=True))
    if not cameras:
        cameras.append(dict(name="Example · APS-C 400 mm", w=22.3, h=14.9, f=400, pixels=6000, example=True))
    return cameras


def calculate(site, terrain, day, now, clouds, fetched, profile):
    zone = ZoneInfo(site['timezone'])
    start, end = night_bounds(day, site['timezone'])
    # A UTC grid keeps repeated and missing civil hours correct at DST changes.
    instants = [start+timedelta(minutes=5*i) for i in range(int((end-start).total_seconds()/300)+1)]
    ts = load.timescale(builtin=True)
    observer = wgs84.latlon(site['lat'],site['lon'],elevation_m=site['elevation']+site['observingHeight'])
    with closing(load_file(str(ROOT/'assets/de440s.bsp'))) as eph:
        sun = (eph['earth']+observer).at(ts.from_datetimes(instants)).observe(eph['sun']).apparent().altaz()[0].degrees
        night = [i for i,h in enumerate(sun) if h < -6]
        a = max(0,night[0]-6) if night else 0
        b = min(len(instants),night[-1]+7) if night else len(instants)
        times = instants[a:b]
        obs = (eph['earth']+observer).at(ts.from_datetimes(times))
        moon = obs.observe(eph['moon']).apparent()
        moon_alt = moon.altaz()[0].degrees
        local = [t.astimezone(zone) for t in times]
        changed = local[0].utcoffset()!=local[-1].utcoffset()
        labels = [t.strftime('%H:%M %Z' if changed else '%H:%M') for t in local]
        common = []
        for i,t in enumerate(times):
            hour=t.replace(minute=0,second=0,microsecond=0)
            common.append(dict(dark=bool(sun[a+i]<=-18), moonUp=bool(moon_alt[i]>0),
                               cloud=clouds.get(hour,{}).get('cloud_cover') if fetched else None,
                               past=t<now, label=labels[i], utc=iso(t)))
        targets = []
        for key in ('M42','M31','M45'):
            obj = next(t for t in CAT['targets'] if t['id']==key)
            pos = obs.observe(Star(ra_hours=obj['ra'],dec_degrees=obj['dec'])).apparent()
            alt,az,_ = pos.altaz()
            mask = combined_altitude(az.degrees,site['horizon'],terrain)
            separation = moon.separation_from(pos).degrees
            samples = [dict(c,alt=round(float(alt.degrees[i]),3),az=round(float(az.degrees[i]),3),
                            horizon=round(float(mask[i]),3),separation=round(float(separation[i]),1))
                       for i,c in enumerate(common)]
            targets.append(dict(id=key,name=obj['name'].split(' · ')[-1],kind=obj['type'],
                                dec=obj['dec'],extent=obj['extent'],samples=samples))
    mask_text = (["Terrain"] if terrain else [])+([f"{len(site['horizon'])} manual sectors"] if site['horizon'] else [])
    return dict(targets=targets,cameras=camera_list(profile),date=str(day),site=site['name'],
                timezone=site['timezone'],zoneLabel=site['timezone'] if changed else local[0].tzname(),
                generated=iso(now),weatherFetched=fetched,mount=0 if profile['cameraMode']=='tracked' else 1,
                cameraMode=profile['cameraMode'],hasCamera='camera' in profile['gear'],
                setupLabels=[(t-timedelta(minutes=30)).astimezone(zone).strftime('%H:%M %Z' if changed else '%H:%M') for t in times],
                horizon=' + '.join(mask_text) or 'Flat horizon · terrain off',
                siteId=hashlib.sha256(place_key(site).encode()).hexdigest()[:20])


def build(selection, now):
    source = selection['source']
    if source not in ('active','trip-home','trip-destination'):
        raise ValueError
    day = date.fromisoformat(selection['night'])
    if not 2000<=day.year<=2050:
        raise ValueError
    settings = settings_at(DEFAULT_STATE)
    active = location(settings)
    site, terrain = point(source)
    # Retain stored obstructions for an active site even after trip columns move.
    if source=='active' and not site['horizon']:
        config = read(trip_state()/'trip.json',{})
        if config:
            site['horizon']=validate_config(config)['horizonStore'].get(place_key(site),[])
    directory = None if active and place_key(site)==place_key(active) else trip_state()
    clouds, fetched, _ = cached_clouds(DEFAULT_STATE,dict(settings=settings,place=site),now,directory)
    if selection.get("stale") is True:
        clouds, fetched = {}, None
    return calculate(site,terrain,day,now,clouds,fetched,equipment_profile())


if __name__=='__main__':
    try:
        data=build(json.loads(sys.stdin.buffer.readline(1024)),datetime.now(UTC))
        print(json.dumps(data,allow_nan=False,separators=(',',':')))
    except (ValueError,TypeError,KeyError,IndexError,OSError,OverflowError):
        sys.exit(1)
