"""Read-only, network-free Mission Control view of an installed OMANOVA runtime.

Only fixed state/runtime paths travel in argv. Private coordinates remain in
local files and the child stdout pipe, never process arguments or diagnostics.
"""
import argparse
import json
import os
from pathlib import Path
import sys
from datetime import UTC, datetime, timedelta
from zoneinfo import ZoneInfo


def fresh(value, now, seconds):
    try:
        age=(now-datetime.fromisoformat(value.replace('Z','+00:00'))).total_seconds()
        return 0 <= age <= seconds
    except (ValueError,TypeError,AttributeError):return False


def cards(state, settings, place, now, read, utc, forecast_key, weather_hours):
    snap=read(state/'snapshot.json',{})
    valid=(fresh(snap.get('generated'),now,180) and not snap.get('demo') and
           snap.get('place',{}).get('lat')==place['lat'] and snap.get('place',{}).get('lon')==place['lon'])
    passes={}
    for number in (25544,48274):
        rows=[]
        if valid:
            for event in snap.get('events',[]):
                try:
                    if event.get('source_id')!=number or not -6 <= (now-utc(event['element_epoch'])).total_seconds()/3600 <=48:continue
                    if utc(event['end'])<=now:continue
                    rows.append(event)
                except (KeyError,ValueError,TypeError):continue
        rows.sort(key=lambda r:r['start'])
        row=rows[0] if rows else None
        passes[str(number)]={'value':'Predictions unavailable','detail':'Snapshot missing, stale or no upcoming pass'}
        if row:
            rise=row['rise'];clock=utc(row['start']).astimezone(ZoneInfo(place['timezone'])).strftime('%a %H:%M')
            passes[str(number)]={'start':row['start'],'end':row['end'],'value':row['name']+' · '+clock,'detail':f"Look {rise['direction']} · {row['culmination']['el']:.0f}° peak · visibility unconfirmed"}
    weather=read(state/'weather.json',{});cloud={'value':'Weather unavailable','detail':'Forecast missing, stale or downloads off'}
    if settings.get('weather') and weather.get('key')==forecast_key(place) and fresh(weather.get('fetched'),now,21600):
        try:
            hours=weather_hours(weather['data']);r=hours.get(now.replace(minute=0,second=0,microsecond=0))
            if r and r['cloud_cover'] is not None:cloud={'value':f"Cloud {r['cloud_cover']:.0f}%",'detail':('Cached forecast · refresh failed' if weather.get('error') else 'Area forecast')+' · visibility uncertain'}
        except (KeyError,ValueError,TypeError):pass
    launch={'value':'Launch data unavailable','detail':'Feed missing, stale or downloads off'}
    cache=read(state/'planning/launches/launches.json',{})
    if settings.get('launches') and not cache.get('fixture') and fresh(cache.get('fetched'),now,21600):
        upcoming=[]
        for r in cache.get('launches',[]):
            try:
                if utc(r['net'])>now:upcoming.append(r)
            except (ValueError,TypeError,KeyError):pass
        if upcoming:
            r=min(upcoming,key=lambda r:r['net']);clock=utc(r['net']).astimezone(ZoneInfo(place['timezone'])).strftime('%a %H:%M')
            launch={'start':r['net'],'value':r['name'],'detail':clock+' · '+r.get('status','Schedule unconfirmed')+' · visibility unconfirmed'}
    return {'passes':passes,'weather':cloud,'launch':launch,'snapshotFresh':valid}


def night_axis(eph, ts, place, now):
    """UTC intervals with site-local labels, including offset transitions."""
    from skyfield import almanac
    from skyfield.api import wgs84
    from astronomy import iso
    zone = ZoneInfo(place["timezone"])
    local = now.astimezone(zone)
    midnight = local.replace(hour=0,minute=0,second=0,microsecond=0)
    if local.hour >= 12:
        midnight += timedelta(days=1)
    day = midnight.astimezone(UTC)
    start = day - timedelta(hours=12)
    end = day + timedelta(hours=12)
    site = wgs84.latlon(place["lat"],place["lon"],elevation_m=place.get("elevation",0))
    events = []
    def add(when, label):
        events.append(dict(time=iso(when),label=label,clock=when.astimezone(zone).strftime("%H:%M")))
    for body,labels,func in [
        ("sun",("Sunset","Sunrise"),almanac.sunrise_sunset(eph,site)),
        ("moon",("Moonset","Moonrise"),almanac.risings_and_settings(eph,eph["moon"],site,radius_degrees=.26))
    ]:
        times, flags = almanac.find_discrete(ts.from_datetime(start),ts.from_datetime(end),func)
        for t,flag in zip(times,flags):
            add(t.utc_datetime(),labels[int(flag)])
    add(day,"Midnight")
    # Use the first sunset / midnight span in the evening, roll on after midnight.
    sunset=next((e for e in events if e["label"]=="Sunset"),None)
    if sunset and local.hour>=12 and sunset['time']<=iso(now) and (day-now)>timedelta(minutes=30):
        left=datetime.fromisoformat(sunset['time'])
        right=day
    else:
        left=now.replace(minute=0,second=0,microsecond=0)-timedelta(hours=1)
        right=left+timedelta(hours=7)
    cursor=left.replace(minute=0,second=0,microsecond=0)
    while cursor<=right:
        if cursor>=left and cursor!=day:
            add(cursor,"")
        cursor+=timedelta(hours=1)
    return dict(start=iso(left),end=iso(right),ticks=sorted(
        [e for e in events if iso(left)<=e['time']<=iso(right)],key=lambda e:e["time"]))


def build(runtime,state,now=None):
    # Imports inherit an isolated data root in tests, the real configured root in live use.
    os.environ['XDG_DATA_HOME']=str(state.parent)
    sys.path.insert(0,str(runtime))
    from astronomy import utc,iso,station_rows,STATIONS
    from worker import read,settings_at,forecast_key
    from conditions import weather_hours
    from observatory.field.field import point
    from observatory.final_sky.geometry import sky_chart
    from observatory.final_sky.satellite_layer import cached_rows,calculate
    from skyfield.api import load,load_file,EarthSatellite,wgs84
    from skyfield import almanac
    from contextlib import closing
    now=now or datetime.now(UTC);settings=settings_at(state)
    p,terrain=point('active',False)
    ts=load.timescale(builtin=True)
    with closing(load_file(str(runtime/'assets/de440s.bsp'))) as eph:
        chart=sky_chart(eph,ts,p,terrain,now)
        axis=night_axis(eph,ts,p,now)
        site=wgs84.latlon(p["lat"],p["lon"],elevation_m=p.get("elevation",0)+p.get("observingHeight",1.7))
        rows,_=cached_rows(state,False,runtime)
        layer=calculate(rows,STATIONS,ts,eph,p,terrain,now)
        by={}
        for raw in rows:
            try:
                for n,row in station_rows([raw],ts,require_all=False).items():
                    if n not in by or utc(row['EPOCH'])>utc(by[n]['EPOCH']):by[n]=row
            except (ValueError,TypeError,KeyError,OverflowError):pass
        for r in layer['objects']:
            sat=EarthSatellite.from_omm(ts,by[r['id']]);pos=sat.at(ts.from_datetime(now));sub=wgs84.subpoint_of(pos)
            times=ts.from_datetimes([now+timedelta(seconds=s) for s in range(-2700,2701,60)])
            positions=sat.at(times)
            if any(positions.message):raise ValueError('Track unavailable')
            track=wgs84.subpoint_of(positions)
            # Dense, time-stamped positions span the entire 15-second frame lifetime.
            # Align samples to UTC seconds so consecutive refreshes share knots.
            anchor=now.replace(microsecond=0)
            sample_times=ts.from_datetimes([anchor+timedelta(seconds=s) for s in range(17)])
            samples=sat.at(sample_times)
            if any(samples.message):raise ValueError("Station interpolation unavailable")
            subpoints=wgs84.subpoint_of(samples)
            elevations,bearings,_=(sat-site).at(sample_times).altaz()
            r["motion"]=[[float(lon),float(lat),float(az),float(el)] for lon,lat,az,el in zip(
                subpoints.longitude.degrees,subpoints.latitude.degrees,bearings.degrees,elevations.degrees)]
            if r["el"]>=0:
                offsets=list(range(-480,481,5))
                samples=ts.from_datetimes([now+timedelta(seconds=s) for s in offsets])
                el,az,_=(sat-site).at(samples).altaz()
                r["arc"]=[dict(az=float(a),el=float(b),offset=s)
                          for a,b,s in zip(az.degrees,el.degrees,offsets) if b>=0]
            r.update(lat=float(sub.latitude.degrees),lon=float(sub.longitude.degrees),altitudeKm=float(sub.elevation.km),
                     groundTrack=[[float(a),float(b)] for a,b in zip(track.longitude.degrees,track.latitude.degrees)])
        t=ts.from_datetime(now);moon={'fraction':float(almanac.fraction_illuminated(eph,'moon',t)),
                                     'angle':float(almanac.moon_phase(eph,t).degrees)}
        from skyfield.framelib import itrs
        solar=(eph['earth'].at(t).observe(eph['sun']).apparent().frame_xyz(itrs).au)
        sunlight=(solar / (solar**2).sum()**.5).tolist()
        _,az,_=(eph['earth']+wgs84.latlon(p['lat'],p['lon'])).at(t).observe(eph['sun']).apparent().altaz()
        chart['sunAzimuth']=float(az.degrees)
    selected_cards=cards(state,settings,p,now,read,utc,forecast_key,weather_hours)
    if settings.get("aurora"):
        # Use the existing NOAA cache. Never download from the wallpaper.
        from observatory.aurora.aurora import kp_blocks
        cache=read(state/"planning/aurora/kp.json",{})
        if isinstance(cache,dict) and fresh(cache.get("fetched"),now,43200):
            try:
                for start,value in kp_blocks(cache.get("data")):
                    if start<=now<start+timedelta(hours=3) and 0<=value<=9:
                        selected_cards["aurora"]=f"Kp {value:.1f} · forecast"
            except (KeyError,ValueError,TypeError,OverflowError):
                pass
        from observatory.aurora.solar_wind import MAX_AGE
        plasma=read(runtime/".preview/aurora/cache/solar-wind-plasma.json",{})
        row=plasma.get("data") if isinstance(plasma,dict) else None
        if isinstance(row,dict) and fresh(row.get("observed"),now,MAX_AGE.total_seconds()):
            value=row.get("speed")
            if type(value) in (float,int) and 0<=value<=5000:
                selected_cards["wind"]=f"{value:.0f} km/s"
    return {'mode':'live','generated':now.isoformat(timespec='milliseconds'),'localDate':now.astimezone(ZoneInfo(p['timezone'])).strftime('%a   %d %b   %Y'),'localClock':now.astimezone(ZoneInfo(p['timezone'])).strftime('%H:%M:%S'),
            'utcClock':now.strftime('%H:%M:%S'),'zone':p['timezone'],'sunlight':sunlight,'axis':axis,
            'zoneShort':now.astimezone(ZoneInfo(p['timezone'])).tzname(),'chart':chart,'satellites':layer,
            'observer':{'lat':p['lat'],'lon':p['lon']},'moon':moon,'cards':selected_cards,
            'miles':settings.get('distance_unit')=='mi',
            'basis':'Read-only local data · calculated SGP4, not telemetry · sky looks up: east left · globe ground tracks ±45 min · visibility uncertain'}


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--runtime',type=Path,required=True);parser.add_argument('--state',type=Path,required=True);args=parser.parse_args()
    try:
        result=build(args.runtime,args.state)
        print(json.dumps(result,allow_nan=False,separators=(',',':')))
    except Exception:
        # No private values or exception repr in logs/argv.
        print(json.dumps({'mode':'live','generated':datetime.now(UTC).isoformat(),'error':'Live calculation unavailable. Check the observing location, cached elements, terrain and runtime in OMANOVA.'}))
        return 1
    return 0
if __name__=='__main__':raise SystemExit(main())
