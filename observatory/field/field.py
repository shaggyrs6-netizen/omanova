"""Local destination catalogue and small, cached-kernel sky finder. No network calls."""
import argparse
from contextlib import closing
from datetime import UTC,date,datetime,timedelta
import hashlib,json,math,os,sys
from pathlib import Path
from zoneinfo import ZoneInfo
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT))
from astronomy import iso,utc,DIRECTIONS
from worker import read,write,lock,DEFAULT_STATE,location,settings_at
from observatory.trips.trips import validate_config,system_zone,night_bounds,geometry,local_stamp
from observatory.trips.horizon import place_key
from observatory.trips.terrain import load_profile,combined_altitude
from observatory.moon.moon import intervals
from observing_context import trip_state,equipment_profile,match
DATA=Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')
LIVE_STATE=DATA/'omanova-field'
CAT=json.loads((Path(__file__).parent/'catalog.json').read_text())
for subset in ('messier-openngc.json', 'extended-openngc.json'):
    CAT['targets'] += json.loads(Path(__file__).with_name(subset).read_text())
SITES=json.loads((Path(__file__).parent/'sites.json').read_text())

LANDMARK_IDS = {item['id'] for item in CAT['landmarks']}

def chart_star_key(star):
    name = star['name'].lower()
    return name if name in LANDMARK_IDS else f"hip-{star['id']}"


def distance(lat1,lon1,lat2,lon2):
    a,b=math.radians(lat1),math.radians(lat2);c=math.sin((b-a)/2)**2+math.cos(a)*math.cos(b)*math.sin(math.radians(lon2-lon1)/2)**2
    return 6371.0088*2*math.asin(min(1,math.sqrt(max(0,c))))

def point(source,fixture=False,load_terrain=True):
    if fixture:
        sample = {'name':'Public Nashville sample','lat':36.1627,'lon':-86.7816,'elevation':0,
                  'timezone':'America/Chicago','horizon':[],'observingHeight':1.7,'useTerrain':False}
        if source == 'active':
            fixture_state = os.environ.get('OMASKY_STATE')
            if fixture_state and Path(fixture_state).resolve().is_relative_to(ROOT / '.preview'):
                active = read(Path(fixture_state) / 'snapshot.json', {}).get('place')
                if active and active.get('name') == 'Sydney demo':
                    sample.update(active, timezone='Australia/Sydney')
            return sample, None
        if source not in ('trip-home', 'trip-destination'):
            raise ValueError('Choose active, Trip Home or Trip destination')
        fixture_trip = os.environ.get('OMANOVA_TRIP_STATE')
        if fixture_trip and Path(fixture_trip).resolve().is_relative_to(ROOT / '.preview'):
            config = read(Path(fixture_trip) / 'trip.json', {})
            if config:
                p = validate_config(config)['home' if source == 'trip-home' else 'destination']
                terrain = load_profile(p, Path(fixture_trip)) if p.get('useTerrain') and load_terrain else None
                if p.get('useTerrain') and load_terrain and terrain is None:
                    raise ValueError('Enabled terrain missing: estimate again in Trip Planner or switch it off')
                return p, terrain
        if source == 'trip-home':
            sample['name'] = 'Home · Nashville sample'
        else:
            sample.update(name='London example', lat=51.5074, lon=-.1278, elevation=10, timezone='Europe/London')
        return sample, None
    if source in ('trip-home','trip-destination'):
        config=validate_config(read(trip_state()/'trip.json',{}));p=config['home' if source=='trip-home' else 'destination']
    elif source=='active':
        p=location(settings_at(DEFAULT_STATE))
        if not p:raise ValueError('Set an observing location first')
        p={**p,'timezone':system_zone(),'horizon':[],'useTerrain':False,'observingHeight':1.7}
        config=read(trip_state()/'trip.json',{})
        if config:
            config=validate_config(config)
            for key in ('home','destination'):
                if place_key(config[key])==place_key(p):p=config[key];break
    else:raise ValueError('Choose active, Trip Home or Trip destination')
    terrain=load_profile(p,trip_state()) if p.get('useTerrain') and load_terrain else None
    if p.get('useTerrain') and load_terrain and terrain is None:raise ValueError('Enabled terrain missing: estimate again in Trip Planner or switch it off')
    return p,terrain

def sites(source='active',fixture=False,now=None):
    now=now or datetime.now(UTC);p,_=point(source,fixture,load_terrain=False);rows=[]
    regional=json.loads((ROOT/'observatory/dark-sites/sites.json').read_text())
    for s in regional['sites']:
        rows.append({'name':s['name'],'area':s['area'],'lat':s['latitude'],'lon':s['longitude'],'darkness':s['darkness']+' · '+s['darknessDetail'],
                     'access':s['access']+' · '+s['accessDetail'],'source':s['visit'],'checked':regional['checked']})
    for s in SITES['sites']:rows.append({**s,'checked':SITES['checked']})
    for r in rows:
        r['distanceKm']=round(distance(p['lat'],p['lon'],r['lat'],r['lon']),1)
        r['evidenceOld']=(now.date()-datetime.fromisoformat(r['checked']).date()).days>90
    rows.sort(key=lambda r:r['distanceKm'])
    return {'source':source,'fixture':fixture,'generated':iso(now),'rows':rows,'limits':SITES['limits'],
            'origin':'Public Nashville sample' if fixture else 'Active location' if source=='active' else source.replace('-',' ').title(),
            'distanceBasis':'Great-circle straight-line distance, not a road route, drive time or access permission. Coordinates are approximate site reference points.'}

def catalogue():
    from skyfield.api import load_constellation_names
    names = dict(load_constellation_names())
    return [
        {**target, 'constellationName': names.get(target.get('constellation', ''), target.get('constellation', '')),
         'kind': 'landmark' if target['id'] in LANDMARK_IDS else 'deep-sky'}
        for target in CAT['landmarks'] + CAT['targets']
    ]


def finder_inputs(source, fixture):
    from observatory.equipment.equipment import profile
    place, terrain = point(source, fixture)
    return place, terrain, profile({}) if fixture else equipment_profile()


def finder_key(source, night, fixture, inputs):
    # No raw coordinates or profile details in the stored key. Bump the format
    # when scoring, thresholds or projection conventions change.
    payload = [2, source, night, fixture, inputs, CAT]
    return hashlib.sha256(json.dumps(payload,sort_keys=True,allow_nan=False).encode()).hexdigest()


def reusable(value, key, now):
    if not isinstance(value,dict) or value.get('finderKey') != key:
        return False
    try:
        rows = value['rows']
        return (timedelta(0) <= now-utc(value['generated']) < timedelta(hours=2)
                and isinstance(value['darkness'],dict) and isinstance(value['skyline'],dict)
                and [row['id'] for row in rows] == [row['id'] for row in catalogue()]
                and all(isinstance(row['windows'],list) for row in rows))
    except (KeyError,ValueError,TypeError,AttributeError,OverflowError):
        return False


def window_caption(start, end, peak, zone):
    a, b, highest = (stamp.astimezone(ZoneInfo(zone)) for stamp in (start, end, peak))
    # Keep both dates and offsets across daylight saving changes.
    if a.utcoffset() != b.utcoffset():
        return {"rangeLabel": f"{a:%a %H:%M %Z} – {b:%a %H:%M %Z}",
                "peakLabel": f"{highest:%H:%M %Z}"}
    finish = b.strftime("%a %H:%M" if a.date() != b.date() else "%H:%M")
    return {"rangeLabel": f"{a:%a %H:%M} – {finish} {b:%Z}", "peakLabel": highest.strftime("%H:%M")}


def finder(request,fixture=False,now=None,*,inputs=None):
    from skyfield.api import load,load_file,wgs84,Star
    from skyfield import almanac
    import numpy as np
    now=now or datetime.now(UTC);source=request.get('source','active')
    p,terrain,selected=inputs or finder_inputs(source,fixture)
    tz=p['timezone'];local=now.astimezone(ZoneInfo(tz))
    requested_night = request.get('night')
    day = date.fromisoformat(requested_night) if requested_night else local.date()
    if not 2000<=day.year<=2050:raise ValueError('Choose a night from 2000 to 2050')
    ts=load.timescale(builtin=True);rows=[]
    with closing(load_file(str(ROOT/'assets/de440s.bsp'))) as eph:
        observer=eph['earth']+wgs84.latlon(p['lat'],p['lon'],elevation_m=p['elevation']+p.get('observingHeight',1.7))
        def sun(t):return observer.at(t).observe(eph['sun']).apparent().altaz()[0].degrees

        if not requested_night and local.hour < 12 and sun(ts.from_datetime(now)) < -6:
            day -= timedelta(days=1)
        start, end = night_bounds(day, tz)
        # Every target searches the same five-minute grid first. Refined
        # crossings use their own times and fall back to an exact evaluation.
        grid_time = grid_observer = grid_sun = None
        start_time = ts.from_datetime(start)
        start_observer = observer.at(start_time)
        start_sun = start_observer.observe(eph['sun']).apparent().altaz()[0].degrees

        def search_sample(t):
            nonlocal grid_time, grid_observer, grid_sun
            if not t.shape and t.whole == start_time.whole and t.tt_fraction == start_time.tt_fraction:
                return start_observer, start_sun
            if grid_time is None and t.shape and t.shape[0] > 200:
                grid_time = t
                grid_observer = observer.at(t)
                grid_sun = grid_observer.observe(eph['sun']).apparent().altaz()[0].degrees
            if (t is grid_time or (grid_time is not None and t.shape == grid_time.shape
                    and np.array_equal(t.whole, grid_time.whole)
                    and np.array_equal(t.tt_fraction, grid_time.tt_fraction))):
                return grid_observer, grid_sun
            at = observer.at(t)
            return at, at.observe(eph['sun']).apparent().altaz()[0].degrees

        def dark(t):return sun(t)<=-18
        def moonfree(t):return dark(t)&(observer.at(t).observe(eph['moon']).apparent().altaz()[0].degrees<0)
        dark.step_days=moonfree.step_days=1/48
        ds=list(intervals(ts,start,end,dark));ms=list(intervals(ts,start,end,moonfree))
        darkness={'darkHours':round(sum((b-a).total_seconds() for a,b in ds)/3600,1),'moonFreeHours':round(sum((b-a).total_seconds() for a,b in ms)/3600,1),
                  'basis':'Astronomical darkness (Sun below −18°) and Moon-below-horizon time; not a Bortle/SQM or light-pollution estimate. Cloud and glare remain unknown.'}
        for target in catalogue():
            body=Star(ra_hours=target['ra'],dec_degrees=target['dec']);landmark=target['kind']=='landmark';threshold=-6 if landmark else -18
            def position(t):return observer.at(t).observe(body).apparent().altaz()
            def clear(t):
                at, sun_altitude = search_sample(t)
                allowed = sun_altitude <= threshold
                if not np.any(allowed):
                    return allowed
                alt, az, _ = at.observe(body).apparent().altaz()
                return allowed & (alt.degrees >= 20) & (alt.degrees > combined_altitude(az.degrees, p['horizon'], terrain))
            clear.step_days=1/288
            windows=[]
            for a,b in intervals(ts,start,end,clear):
                if (b-a).total_seconds()<60:continue
                points=[a+(b-a)*i/60 for i in range(61)];alt,az,_=position(ts.from_datetimes(points));index=int(np.argmax(alt.degrees));when=points[index]
                bearing=float(az.degrees[index]);height=float(alt.degrees[index]);moonalt=float(observer.at(ts.from_datetime(when)).observe(eph['moon']).apparent().altaz()[0].degrees)
                r={'id':target['id']+'-'+iso(a),'kind':'landmark' if landmark else 'deep-sky','name':target['name'],'start':iso(a),'end':iso(b),
                   'look':{'time':iso(when),'az':round(bearing,1),'el':round(height,1),'direction':DIRECTIONS[int((bearing+11.25)//22.5)%16]},
                   'visibility':'unconfirmed','conditions':{'label':'Uncertain','reason':'No forecast is fetched by the finder'},'recommended':False,'reason':target['hint'],
                   'source':target.get('source',CAT['coordinateSource']),'valid_until':iso(now+timedelta(hours=2))}
                assessment=match(r,selected,now,include_field=False)
                moon_free_seconds = sum(max(0, (min(b, right)-max(a, left)).total_seconds()) for left, right in ms)
                windows.append({**window_caption(a,b,when,tz),'moonFreeSeconds': round(moon_free_seconds), 'when':local_stamp(a,tz)+' — '+local_stamp(b,tz),'lookWhen':local_stamp(when,tz),'event':r,'equipment':assessment['notes'] if assessment else ['Equipment unknown'],'profileExcluded':bool(selected['filter'] and assessment and assessment['excluded']),
                    'moonAltitude':round(moonalt),'moonPercent':round(100*float(almanac.fraction_illuminated(eph,'moon',ts.from_datetime(when))))})
            rows.append({**target,'windows':windows,'status':'Potential geometry only; brightness/conditions unconfirmed' if windows else 'No usable window: below threshold, daylight or saved horizon blocked'})
    return {'finderKey':finder_key(source,day.isoformat(),fixture,(p,terrain,selected)),
            'source':source,'fixture':fixture,'night':day.isoformat(),'zone':tz,'generated':iso(now),'rows':rows,'darkness':darkness,
            'nightEnd':iso(end),
            'skyline':{'sectors':p['horizon'],'terrain':terrain['samples'] if terrain else []},
            'horizon':'Saved manual sectors and enabled terrain applied; no new terrain downloads.','limits':'Rounded J2000/ICRS centres from the original finder and OpenNGC. Minimum 20° elevation; twilight for bright landmarks, astronomical darkness for deep-sky targets. No GO, weather guarantee, refraction or telescope alignment solution.'}

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--state',required=True,type=Path);parser.add_argument('--fixture',action='store_true');parser.add_argument('action',choices=('sites','finder','catalogue'));args=parser.parse_args()
    state=args.state.resolve()
    if state!=LIVE_STATE.resolve() and not state.is_relative_to((ROOT/'.preview').resolve()):raise ValueError('Use the dedicated field state')
    if args.action == 'catalogue':
        print(json.dumps(catalogue()))
        return
    os.umask(0o077);raw=sys.stdin.buffer.readline(8193)
    if len(raw)>8192 or not raw.endswith(b'\n'):raise ValueError('Expected a bounded request')
    request=json.loads(raw)
    if not isinstance(request,dict):raise ValueError('Invalid field request')
    source = request.get('source', 'active')
    if args.action == 'sites':
        with lock(state):
            write(state/'sites.json',sites(source,args.fixture))
        return
    path = state/'finder.json'
    inputs = finder_inputs(source,args.fixture)
    stream = request.get('stream') is True
    if stream and request.get('night'):
        cached = read(path,None)
        key = finder_key(source,request['night'],args.fixture,inputs)
        if reusable(cached,key,datetime.now(UTC)):
            print(json.dumps({'cached':True,'data':cached}),flush=True)
    result = finder(request,args.fixture,inputs=inputs)
    with lock(state):
        if finder_inputs(source,args.fixture) != inputs:
            raise ValueError('Observing inputs changed during refresh')
        write(path,result)
    if stream:
        print(json.dumps({'cached':False,'data':result}),flush=True)
if __name__=='__main__':
    try:main()
    except (ValueError,OSError,KeyError,TypeError,OverflowError):raise SystemExit('Field view unavailable. Check location, night and saved terrain in Trip Planner. Existing data were retained.')
