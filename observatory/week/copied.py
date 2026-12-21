"""Compute week views offline from an immutable set of Observatory files."""
from contextlib import closing
from datetime import UTC, datetime, timedelta
import json
import os
from pathlib import Path
import sys
from zoneinfo import ZoneInfo

import numpy as np
from skyfield.api import load, load_file, Star, wgs84
from skyfield import almanac

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from astronomy import iso, utc
from worker import DEFAULT_STATE, read, settings_at, location, write
from observing_context import equipment_profile, trip_state
from observatory.field.field import point, CAT
from observatory.night_context import cached_clouds
from observatory.trips.trips import night_bounds, validate_config
from observatory.trips.horizon import place_key
from observatory.trips.terrain import combined_altitude, load_profile

STEP = timedelta(minutes=5)


def sites():
    active, terrain = point('active')
    trip = read(trip_state()/'trip.json', {})
    config = validate_config(trip) if trip else {}
    if not active['horizon']:
        active['horizon'] = config.get('horizonStore', {}).get(place_key(active), [])
    yield 'active', active, terrain
    for key in ('destination', 'home'):
        site = config.get(key)
        if site and place_key(site) != place_key(active):
            mask = load_profile(site, trip_state()) if site['useTerrain'] else None
            yield 'trip-'+key, site, mask


def grid(day, zone):
    start, end = night_bounds(day, zone)
    return [start+i*STEP for i in range((end-start)//STEP+1)]


def fresh(data, now, age):
    try:
        return timedelta(0) <= now-utc(data['generated']) <= age
    except (ValueError, TypeError, KeyError):
        return False


def events(settings, now):
    plan = read(DEFAULT_STATE/'planner.json', {})
    snap = read(DEFAULT_STATE/'snapshot.json', {})
    active = location(settings)
    if (plan.get('fixture') or snap.get('demo') or not active or
            plan.get('location_id') != active['id'] or snap.get('place') != active or
            not all(fresh(d, now, timedelta(minutes=3)) for d in (snap, plan))):
        return []
    result = []
    for e in plan.get('events', []):
        kind = e['kind']
        if kind not in ('station','satellite','launch','aurora'):
            continue
        if not settings[{'launch':'launches','aurora':'aurora'}.get(kind,'online')]:
            continue
        if not e.get('valid_until') or utc(e['valid_until']) <= now or utc(e['end']) <= now:
            continue
        if kind in ('station','satellite'):
            if e['visibility'] != 'possible' or utc(e['end']) > now+timedelta(days=3):
                continue
            if kind == 'station' and utc(e['end']) > utc(e['valid_until']):
                continue
        if kind=='station':
            station=next((p for p in snap.get('events',[]) if p['id']==e['station_id']),None)
            if not station or station['confidence']=='Stale orbit':
                continue
            e=dict(e,rise=station['start'],provisional=station['confidence']=='Provisional')
        result.append(e)
    return result


def local_events(rows, site, terrain, times, zone, notes):
    slots = {}
    noon, next_noon = night_bounds(times[0].astimezone(zone).date(),str(zone))
    for e in rows:
        start, end = utc(e['start']), utc(e['end'])
        if e['kind']=='launch':
            if not noon <= start < next_noon:
                continue
        elif not times[0] <= start < end <= times[-1]:
            continue
        label = start.astimezone(zone).strftime('%H:%M %Z')+' · '+e['name']
        if e['kind'] in ('launch','aurora'):
            notes.append(label+' · local visibility unconfirmed')
            if e['kind']=='launch':
                slots.setdefault('Launch',[]).append(dict(label=label,begin=e['start']))
            continue
        look = e.get('look') or {}
        if look.get('az') is None or look.get('el') is None:
            continue
        limit = combined_altitude(np.array([look['az']]), site['horizon'], terrain)[0]
        if look['el'] <= limit:
            continue
        notes.append(f"{label} · {look['direction']} {look['el']:.0f}° at peak")
        if e['kind']=='station':
            key = {'25544':'ISS','48274':'Tiangong'}.get(str(e['object_id']))
            if key:
                slots.setdefault(key, []).append(dict(begin=iso(start),finish=iso(end),
                    elevation=look['el'],bearing=look['az'],passId=e['station_id'],rise=e['rise'],peak=look['time'],provisional=e['provisional'],
                    label=start.astimezone(zone).strftime('%H:%M:%S')+'–'+end.astimezone(zone).strftime('%H:%M:%S')))
    return slots


def weather_sample(row):
    if any(row.get(k) is None for k in ('cloud_cover','precipitation','visibility')):
        return None,None
    return row['cloud_cover'],row['visibility']>=10000 and row['precipitation']==0


def site_forecast(source, site, settings, now):
    # The trip checkbox authorises one download only. Reuse its site-keyed
    # cache offline under the global weather switch and normal freshness rules.
    directory = None if source == 'active' else trip_state()
    return cached_clouds(DEFAULT_STATE, dict(settings=settings, place=site), now, directory)


def calculate(eph, ts, source, site, terrain, first, now, settings, profile, rows):
    zone = ZoneInfo(site['timezone'])
    active = source == 'active'
    clouds, fetched, _ = site_forecast(source, site, settings, now)
    unavailable = site['useTerrain'] and not terrain
    if unavailable:
        rows = []
    bodies = {k:eph[v] for k,v in [('Sun','sun'),('Moon','moon'),('Jupiter','jupiter barycenter'),
                                    ('Mars','mars barycenter'),('Venus','venus')]}
    for obj in CAT['targets']:
        if obj['id'] in ('M42','M31','M45'):
            bodies[obj['id']] = Star(ra_hours=obj['ra'], dec_degrees=obj['dec'])
    observer = eph['earth']+wgs84.latlon(site['lat'],site['lon'],elevation_m=site['elevation']+site['observingHeight'])
    showers = read(ROOT/'observatory/meteors/showers.json',{})['showers']
    nights = []
    for week in range(3):
        days = [first+timedelta(days=week*7+d) for d in range(7)]
        grids = [grid(day, site['timezone']) for day in days]
        sun = observer.at(ts.from_datetimes(sum(grids,[]))).observe(eph['sun']).apparent().altaz()[0].degrees
        # Trim only hours outside civil twilight for the entire week.
        chunks = np.split(sun, np.cumsum([len(g) for g in grids])[:-1])
        trim = min([48]+[min(np.argmax(c < -6),np.argmax(c[::-1] < -6)) for c in chunks])
        trim = max(0,(int(trim)-1)//36*36)
        grids = [g[trim:len(g)-trim] for g in grids]
        times = ts.from_datetimes(sum(grids,[]))
        obs = observer.at(times)
        pos = {k:obs.observe(v).apparent() for k,v in bodies.items()}
        sky = {}
        for key, body in pos.items():
            alt, az, _ = body.altaz()
            mask = combined_altitude(az.degrees,site['horizon'],terrain)
            sky[key] = np.stack([alt.degrees,az.degrees,mask,body.separation_from(pos['Moon']).degrees],axis=1).round(2)
        fraction = almanac.fraction_illuminated(eph,'moon',times)
        offset = 0
        for day, ticks in zip(days,grids):
            stop = offset+len(ticks)
            tracks = {k:v[offset:stop].tolist() for k,v in sky.items()}
            local = [t.astimezone(zone) for t in ticks]
            changed = local[0].utcoffset()!=local[-1].utcoffset()
            notes = []
            for shower in showers:
                if shower['activeStart'] <= str(day) <= shower['activeEnd']:
                    peak = shower['peak']
                    match = ticks[0]<=utc(peak)<ticks[-1] if 'T' in peak else peak==str(day)
                    notes.append(shower['name']+(' peak date' if match else ' active'))
            for key in ('Mars','Jupiter','Venus'):
                matches = [(p[3],j) for j,p in enumerate(tracks[key]) if p[3]<=6 and p[0]>p[2]
                           and tracks['Sun'][j][0]<-6 and tracks['Moon'][j][0]>tracks['Moon'][j][2]]
                if matches:
                    gap,j = min(matches)
                    notes.append(f"Moon and {key} · {gap:.1f}° apart at {local[j]:%H:%M}")
            slots = local_events(rows,site,terrain,ticks,zone,notes)
            values, dry = zip(*(weather_sample(clouds.get(t.replace(minute=0,second=0,microsecond=0),{})) for t in ticks))
            nights.append(dict(date=str(day),label=day.strftime('%a %d'),long=day.strftime('%A %d %b'),
                tracks=tracks,notes=notes,slots=slots,forecast=values,dry=dry,midnight=next((i for i,t in enumerate(local) if t.date()>day),len(local)),origin=iso(ticks[0]),
                labels=[t.strftime('%H:%M %Z' if changed else '%H:%M') for t in local],
                zone=site['timezone'] if changed else local[0].tzname(),provisional=ticks[0]-now>timedelta(days=3),
                moon=round(100*fraction[(offset+stop)//2]),waxing=bool(fraction[stop-1]>fraction[offset])))
            offset=stop
    return dict(name=site['name'],lat=site['lat'],lon=site['lon'],source=source,nights=nights,
                timezone=site['timezone'],snapshot=iso(now),fetched=fetched,gear=profile['gear'],
                fetchedLocal=utc(fetched).astimezone(zone).strftime('%d %b · %H:%M %Z') if fetched else None,
                sky=profile['sky'] if active else 'unknown',miles=settings['distance_unit']=='mi',
                blocked=unavailable,mask=('Terrain + ' if terrain else '')+str(len(site['horizon']))+' sectors')


def main():
    now = datetime.now(UTC)
    settings = settings_at(DEFAULT_STATE)
    profile = equipment_profile()
    rows = events(settings,now)
    points = list(sites())
    first = now.astimezone(ZoneInfo(points[0][1]['timezone'])).date()
    ts = load.timescale(builtin=True)
    with closing(load_file(str(ROOT/'assets/de440s.bsp'))) as eph:
        data = [calculate(eph,ts,key,site,mask,first,now,settings,profile,rows if key=='active' else [])
                for key,site,mask in points]
    for i,site in enumerate(data):
        if any(s['name']==site['name'] for s in data[:i]):
            site['name'] += ' · '+site['source']
    write(Path(os.environ['OMANOVA_WEEK'])/'week.json',data)


if __name__ == '__main__':
    main()
