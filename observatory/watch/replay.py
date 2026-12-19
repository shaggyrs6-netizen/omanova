"""Offline Orbital Watch rehearsal. All times are seconds since replay start."""
from pathlib import Path
import json
import sys

import numpy as np
from skyfield.api import EarthSatellite, load, load_file, wgs84

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT))
from astronomy import station_rows, utc
from observatory.trips.terrain import combined_altitude

START = utc("2026-12-19T22:30:00Z")
DURATION = 14 * 3600
STEP = 10
SITE = dict(lat=36.1627, lon=-86.7816)
TREES = [{"from":320,"to":30,"height":21}, {"from":100,"to":144,"height":16}]
# Illustrative priors at 1000 km, phase 90 degrees. Not calibrated photometry.
PRIORS = {25544:("ISS",-1.8),48274:("Tiangong",-.4),20580:("Hubble",2.4),
          53807:("BlueWalker 3",1.6),25994:("Terra",3.1),27424:("Aqua",3.3),
          27386:("Envisat",2.8),39766:("ALOS-2",3.6)}


def classify(row):
    name = row['OBJECT_NAME']
    number = row['NORAD_CAT_ID']
    if number in PRIORS:
        label, mag = PRIORS[number]
        return label, ('Station' if number in (25544,48274) else 'Satellite'), mag
    if name.startswith('SPACEMOBILE-'):
        return 'BlueBird '+str(int(name.split('-')[-1])), 'Communications', 3.7
    if 'R/B' in name:
        return name.replace(' R/B','')+' · '+str(number), 'Rocket body', 3.5 if name.startswith('SL-16 ') else None
    if name.startswith(('DRAGON','PROGRESS','SOYUZ','TIANZHOU','SHENZHOU','CREW DRAGON')):
        return name, 'Visiting craft', None
    return name, 'Satellite', None


def magnitude(base, km, angle):
    if base is None:
        return None
    phase = np.sin(angle)+(np.pi-angle)*np.cos(angle)
    if phase < .01 or km <= 0 or not np.isfinite(phase+km):
        return None
    return round(float(base+5*np.log10(km/1000)-2.5*np.log10(phase)),1)


def chunks(mask):
    edges = np.flatnonzero(np.diff(np.r_[False,mask,False]))
    return [(int(a),int(b-1)) for a,b in edges.reshape(-1,2) if b-a>=3]


def weather(sec):
    # Artificial hourly forecast. None intentionally tests missing weather.
    return [12,9,17,47,61,None,20,14,8,9,12,43,20,7,7][int(sec)//3600]


def build(rows, start=START, site=SITE, manual=TREES, terrain=None, forecast=weather,
          duration=DURATION, now=None):
    ts = load.timescale(builtin=True)
    eph = load_file(str(ROOT/'assets/de440s.bsp'))
    loc = wgs84.latlon(site["lat"],site["lon"],elevation_m=site.get("elevation",0)+site.get("observingHeight",0))
    offsets = np.arange(0,duration+1,STEP)
    t = ts.from_datetime(start)+offsets/86400
    solar = (eph['sun']-eph['earth']).at(t)
    dark = (eph["sun"]-(eph["earth"]+loc)).at(t).altaz()[0].degrees <= -6
    track_t = ts.from_datetime(start)+np.arange(-3000,duration+3001,60)/86400
    objects, passes = [], []
    for row in rows:
        number=row['NORAD_CAT_ID']
        try:
            station_rows([row],ts,catalog={number:''})
        except (ValueError, TypeError, KeyError):
            continue
        epoch=utc(row['EPOCH'])
        age=(start-epoch).total_seconds()
        if not -21600 <= ((now or start)-epoch).total_seconds() <= 72*3600 or age+duration+3000>72*3600:
            continue
        name, kind, base=classify(row)
        sat=EarthSatellite.from_omm(ts,row)
        rel=(sat-loc).at(t)
        alt,az,dist=rel.altaz()
        h,a=alt.degrees,az.degrees
        limits=np.maximum(10,combined_altitude(a,manual,terrain))
        above=(h>=limits)&dark&(age+offsets+3000<=72*3600)
        idx=np.flatnonzero(above)
        if len(idx): above[idx] &= sat.at(t[idx]).is_sunlit(eph)
        windows=chunks(above)
        geo=wgs84.geographic_position_of(sat.at(track_t))
        track=np.column_stack((geo.longitude.degrees,geo.latitude.degrees,geo.elevation.km))
        if not np.isfinite(track).all(): continue
        objects.append(dict(id=number,name=name,kind=kind,epoch=row['EPOCH'],track=track.round(2).tolist()))
        for lo,hi in windows:
            points=[]
            for i in range(lo,hi+1):
                sun=solar.position.km[:,i]-sat.at(t[i]).position.km
                obs=-rel.position.km[:,i]
                angle=np.arccos(np.clip(np.dot(sun,obs)/np.linalg.norm(sun)/np.linalg.norm(obs),-1,1))
                points.append([round(float(a[i]),1),round(float(h[i]),1),magnitude(base,dist.km[i],angle),round(float(limits[i]),1),forecast(int(offsets[i]))])
            peak=int(np.argmax(h[lo:hi+1]))
            passes.append(dict(id=number,name=name,kind=kind,start=lo*STEP,end=hi*STEP,peak=(lo+peak)*STEP,
                               points=points,mag=points[peak][2],cloud=points[peak][4],high=points[peak][1]))
    eph.close()
    return dict(site=dict(lat=site["lat"],lon=site["lon"]),objects=objects,passes=sorted(passes,key=lambda p:p["start"]),count=len(rows),duration=duration)


if __name__=='__main__':
    data=build(json.loads((HERE/'visual-20261219.json').read_text()))
    Path(sys.argv[1]).write_text(json.dumps(data,separators=(',',':'),allow_nan=False))
