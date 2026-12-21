"""Preview-only exports and handoffs. No desktop commands or external services."""
from datetime import datetime, date, time, timedelta, UTC
from pathlib import Path
from zoneinfo import ZoneInfo
import html
import json
import sys
import uuid

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT))
from worker import read, write
from observatory.trips.trips import validate_config
from observatory.my_night import plan
from observatory.week.week import SITES, FIRST, CENTRAL


def event_times(row):
    day=date.fromisoformat(row['date'])
    if not FIRST-timedelta(days=7)<=day<FIRST+timedelta(days=14):
        raise ValueError
    a,b=row['start'],row['end']
    if not (isinstance(a,int) and isinstance(b,int) and 0<=a<b<=144 and row['known']):
        raise ValueError
    start=datetime.combine(day,time(18),CENTRAL)
    return tuple(start+timedelta(minutes=i*5) for i in (a,b))


def calendar(rows):
    def stamp(t):
        return t.astimezone(UTC).strftime('%Y%m%dT%H%M%SZ')
    out=['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//OMANOVA//Sample week//EN']
    for r in rows:
        a,b=event_times(r)
        label=' '.join(r['title'].split())[:35].replace(',','').replace(';','')
        out+=['BEGIN:VEVENT',f'UID:{uuid.uuid4()}@omanova.local','DTSTAMP:'+stamp(datetime.now(UTC)),
              'DTSTART:'+stamp(a),'DTEND:'+stamp(b),'SUMMARY:[Sample] '+label,
              'LOCATION:'+r['site'],'STATUS:TENTATIVE','DESCRIPTION:Preview only. Recheck conditions before observing.','END:VEVENT']
    return '\r\n'.join(out+['END:VCALENDAR',''])


def guide(rows):
    out=['<!doctype html><meta charset="utf-8"><title>OMANOVA · The Week Ahead</title>',
         '<style>body{font:17px system-ui;max-width:52rem;margin:3rem auto;padding:1rem;color:#ebf6ff;background:#081325}h1,h2{color:#63edf1}section{break-inside:avoid;border-top:1px solid #748596}@media print{body,h1,h2{color:black;background:white}button{display:none}}</style>',
         '<h1>OMANOVA · The Week Ahead</h1><p>Sample only · Central time · Forecasts and events are illustrative. Recheck before going out.</p><button onclick="window.print()">Print guide</button>']
    for r in rows:
        info={k:html.escape(str(r[k])) for k in ('title','site','date','status','mode','direction')}
        detail="No confirmed window"
        if r['known'] and r['end']>r['start']:
            a,b=event_times(r)
            detail=f'{a:%a %H:%M} – {b:%a %H:%M %Z} · {info["direction"]}'
        out.append(f'<section><h2>{info["date"]} · {info["title"]}</h2><p>{info["site"]} · {info["mode"]} · {info["status"]}</p><p>{detail}</p></section>')
    return '\n'.join(out)


def run(root,request):
    action=request['action']
    folder=root/'week'
    if action=='preferences':
        write(folder/'preferences.json',request['prefs'])
        return 'Saved in this preview only'
    rows=request['rows']
    if not 1<=len(rows)<=7 or any(r['site'] not in [s[0] for s in SITES] for r in rows):
        raise ValueError
    r=rows[0]
    if action in ('html','ics'):
        path=folder/'exports'/('Week-'+r['date']+'-'+uuid.uuid4().hex[:6]+'.'+action)
        blob=guide(rows) if action=='html' else calendar(rows)
        with path.open('x',encoding='utf-8',newline='') as f:
            f.write(blob)
        return path.name
    if action not in ('trips','my-night','save'):
        raise ValueError
    if action=='save':
        plans=read(folder/'plans.json',[])
        write(folder/'plans.json',[r]+[p for p in plans if (p['date'],p['site'],p['id'])!=(r['date'],r['site'],r['id'])][:49])
        return 'Night saved in this preview'
    state=root/'settings'
    def place(index):
        name,lat,lon,_=SITES[index]
        return dict(name=name,lat=lat,lon=lon,timezone='America/Chicago',elevation=0,
                    horizon=[{'name':'Sample trees','from':95,'to':142,'height':[33,8,19][index]}])
    dest=next((i for i,s in enumerate(SITES) if s[0]==r['site'] and i),request.get('destination',1))
    trip=validate_config(dict(home=place(0),destination=place(dest),start=r['date'],end=r['date']))
    (state/'trips').mkdir(parents=True,exist_ok=True)
    write(state/'trips/trip.json',trip)
    if action=='my-night':
        reference={'ISS':'25544','Tiangong':'48274'}.get(r['id'])
        plan.run(state/'my-night',state,state/'offline',True,
                 dict(action='add',kind='reference' if reference else 'target',key=reference or r['id'],
                      context=dict(source='trip-home' if r['site']=='Home' else 'trip-destination',night=r['date'])),plan.DEMO_NOW)
    return 'Ready'


if __name__=='__main__':
    try:
        print(run(ROOT/'.preview',json.loads(sys.stdin.buffer.readline(65536))))
    except (KeyError,OSError,IndexError,ValueError,TypeError):
        sys.exit(1)
