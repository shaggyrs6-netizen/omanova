"""Network-free Week Ahead preview. All forecast and event inputs are fictional."""
from contextlib import closing
from datetime import date, datetime, timedelta, time
import json
from pathlib import Path
import sys
from zoneinfo import ZoneInfo
import numpy as np
from skyfield.api import load, load_file, wgs84, Star
from skyfield import almanac

ROOT = Path(__file__).resolve().parents[2]
CENTRAL = ZoneInfo('America/Chicago')
FIRST = date(2026,12,21)
SITES = [('Home',36.2,-86.5,6), ('Lakeside',36.7,-86.94,3), ('Ridge',36.41,-86.31,4)]
CLOUDS = [[18,56,98,8,22,15,None],[12,28,97,5,48,14,None],[47,21,88,25,11,28,None]]


def build():
    ts = load.timescale(builtin=True)
    start = datetime.combine(FIRST-timedelta(days=7),time(18),CENTRAL)
    instants=[start+timedelta(days=i,minutes=5*j) for i in range(21) for j in range(145)]
    times=ts.from_datetimes(instants)
    cat=json.loads((ROOT/'observatory/field/catalog.json').read_text())['targets']
    showers=json.loads((ROOT/'observatory/meteors/showers.json').read_text())['showers']
    result=[]
    with closing(load_file(str(ROOT/'assets/de440s.bsp'))) as eph:
        bodies={key:eph[planet] for key,planet in [('Jupiter','jupiter barycenter'),('Mars','mars barycenter'),('Venus','venus'),('Moon','moon'),('Sun','sun')]}
        for t in cat:
            if t['id'] in ('M42','M45','M31'):
                bodies[t['id']]=Star(ra_hours=t['ra'],dec_degrees=t['dec'])
        fraction=almanac.fraction_illuminated(eph,'moon',times)
        for k,(name,lat,lon,bortle) in enumerate(SITES):
            obs=(eph['earth']+wgs84.latlon(lat,lon)).at(times)
            positions={key:obs.observe(body).apparent() for key,body in bodies.items()}
            tracks={}
            for key,pos in positions.items():
                alt,az,_=pos.altaz()
                limit=np.where((az.degrees>95)&(az.degrees<142),[33,8,19][k],[14,6,11][k])
                tracks[key]=np.stack([alt.degrees,az.degrees,limit,pos.separation_from(positions['Moon']).degrees],axis=1).round(1)
            nights=[]
            separations={(a,b):positions[a].separation_from(positions[b]).degrees
                         for a,b in [('Moon','Mars'),('Moon','Venus'),('Moon','Jupiter'),('Mars','Jupiter')]}
            for i in range(21):
                day=instants[i*145].date()
                # Five nights of sample hourly data, an indicative sixth and a deliberate gap.
                cloud=CLOUDS[k][i%7] if i//7==1 else None
                notes=[]
                for shower in showers:
                    if shower['activeStart']<=day.isoformat()<=shower['activeEnd']:
                        peak=shower['peak'][:10]==day.isoformat()
                        notes.append(shower['name']+(' peak date' if peak else ' active'))
                for (a,b),gaps in separations.items():
                    indexes=range(i*145,(i+1)*145)
                    matches=[j for j in indexes if gaps[j]<=6 and tracks['Sun'][j,0]<=-6 and
                             all(tracks[key][j,0]>tracks[key][j,2] for key in (a,b))]
                    if matches:
                        t=min(matches,key=lambda j:gaps[j])
                        notes.append(f'{a} and {b} · {gaps[t]:.1f}° apart at {instants[t]:%H:%M}')
                nights.append(dict(notes=notes,waxing=bool(fraction[i*145+144]>fraction[i*145]),date=day.isoformat(),label=day.strftime('%a %d'),long=day.strftime('%A %d %b'),
                    cloud=cloud,confidence='Pending' if cloud is None else 'Provisional' if i%7==5 else 'Sample',
                    moon=round(100*fraction[i*145+72]),
                    tracks={key:v[i*145:(i+1)*145].tolist() for key,v in tracks.items()}))
            result.append(dict(name=name,lat=lat,lon=lon,bortle=bortle,nights=nights))
    return result


if __name__=='__main__':
    Path(sys.argv[1]).write_text(json.dumps(build(),allow_nan=False,separators=(',',':')))
