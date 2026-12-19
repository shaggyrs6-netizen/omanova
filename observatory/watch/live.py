"""Live Orbital Watch. Provider queries contain only public group or satellite IDs."""
from datetime import UTC, date, datetime, timedelta
from pathlib import Path
import json
import sys
from zoneinfo import ZoneInfo

from skyfield.api import load
sys.path.insert(0,str(Path(__file__).resolve().parents[2]))
from astronomy import STATIONS, iso, station_rows, utc
from worker import DEFAULT_STATE, get_json, location, lock, orbital_feed, orbital_pause, read, settings_at, write
from observing_context import trip_state
from observing_preferences import preferences
from observatory.field.field import point
from observatory.trips.horizon import place_key
from observatory.trips.trips import night_bounds, validate_config
from observatory.night_context import cached_clouds
from observatory.satellites.watchlist import FEED, CATALOG
from observatory.watch import replay


def catalogue(state, settings, now, refresh):
    cache_dir=state/'planning/satellites'
    ts=load.timescale(builtin=True)
    rows={}
    warnings=[]
    def accept(cache, number=None, station=False):
        try:
            if not timedelta(0)<=now-utc(cache['fetched'])<timedelta(hours=72):
                return
        except (ValueError, TypeError, KeyError):
            return
        for row in cache.get('data') or []:
            try:
                n=row['NORAD_CAT_ID']
                if (number and n!=number) or (station and n not in STATIONS):
                    continue
                if not isinstance(row['OBJECT_NAME'],str) or not row['OBJECT_NAME'].strip():
                    continue
                station_rows([row],ts,catalog={n:''})
                if n not in rows or utc(row['EPOCH'])>utc(rows[n]['EPOCH']):
                    rows[n]=row
            except (KeyError,TypeError,ValueError,OverflowError):
                continue
    def feed(number=None):
        path=cache_dir/(f'object-{number}.json' if number else 'orbit.json')
        url=f'https://celestrak.org/NORAD/elements/gp.php?CATNR={number}&FORMAT=JSON' if number else FEED
        def validate(data):
            result=station_rows(data,ts,catalog={number:''} if number else CATALOG,require_all=False)
            if not result:
                raise ValueError('No matching objects')
            return result
        if refresh and settings.get('online'):
            with lock(cache_dir):
                cache=read(path,{})
                old=cache.copy()
                orbital_feed(state,cache,now,lambda:get_json(url),validate,'Orbital Watch')
                if old!=cache:
                    write(path,cache)
        else:
            cache=read(path,{})
        if cache.get('error'):
            warnings.append('Refresh failed')
        accept(cache,number)
    accept(read(state/'orbit.json',{}),station=True)
    feed()
    saved={item['number']:item['name'] for item in preferences(settings)['watchlist']}
    for number in sorted({53807}|(set(saved)-set(CATALOG))):
        if number not in rows:
            feed(number)
    if not settings.get('online'):
        warnings.append('Downloads off')
    elif orbital_pause(state).get('paused'):
        warnings.append('Orbits paused · see Downloads')
    return list(rows.values()),saved,' · '.join(dict.fromkeys(warnings))


def calculate(rows, saved, site, terrain, day, now, clouds, fetched):
    zone=ZoneInfo(site['timezone'])
    noon,end=night_bounds(day,site['timezone'])
    if end<=now or noon>now+timedelta(hours=60):
        raise ValueError('Choose a current or upcoming night')
    # Include the daytime approach to tonight as well as any pass already underway.
    start=now.replace(second=0,microsecond=0)-timedelta(minutes=15)
    if noon-start>timedelta(hours=12):
        start=noon
    duration=int((end-start).total_seconds())
    def forecast(sec):
        hour=(start+timedelta(seconds=sec)).replace(minute=0,second=0,microsecond=0)
        return clouds.get(hour,{}).get('cloud_cover') if fetched else None
    result=replay.build(rows,start,site,site['horizon'],terrain,forecast,duration,now)
    result['passes']=[p for p in result['passes'] if start+timedelta(seconds=p['end'])>=max(now,noon)]
    for obj in result['objects']+result['passes']:
        if obj['id'] in saved and obj['id'] not in CATALOG:
            obj['name']=saved[obj['id']]
    stamps=[]
    for i in range(0,duration+1,60):
        t=(start+timedelta(seconds=i)).astimezone(zone)
        stamps.append([t.strftime('%H:%M'),t.strftime('%Z'),t.strftime('%a %d %b')])
    result.update(stamps=stamps,startMs=int(start.timestamp()*1000),generated=iso(now),
                  weatherFetched=fetched,siteName=site['name'],date=day.isoformat(),
                  horizon=' + '.join(x for x in ('Terrain' if terrain else '', 'Manual' if site['horizon'] else '') if x) or 'Flat horizon',
                  saved=list(saved))
    return result


def build(selection,now,refresh=True):
    source=selection['source']
    if source not in ('active','trip-home','trip-destination'):
        raise ValueError
    day=date.fromisoformat(selection['night'])
    settings=settings_at(DEFAULT_STATE)
    site,terrain=point(source)
    if source=='active' and not site['horizon']:
        config=read(trip_state()/'trip.json',{})
        if config:
            site['horizon']=validate_config(config)['horizonStore'].get(place_key(site),[])
    active=location(settings)
    directory=None if active and place_key(site)==place_key(active) else trip_state()
    clouds,fetched,_=cached_clouds(DEFAULT_STATE,dict(settings=settings,place=site),now,directory)
    if selection.get('stale'):
        clouds,fetched={},None
    rows,saved,status=catalogue(DEFAULT_STATE,settings,now,refresh)
    result=calculate(rows,saved,site,terrain,day,now,clouds,fetched)
    result['status']=status
    return result


if __name__=='__main__':
    try:
        result=build(json.loads(sys.stdin.buffer.readline(1024)),datetime.now(UTC),'--cached' not in sys.argv)
        print(json.dumps(result,allow_nan=False,separators=(',',':')))
    except (ValueError,TypeError,KeyError,IndexError,OSError,OverflowError):
        sys.exit(1)
