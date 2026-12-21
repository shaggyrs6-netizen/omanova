"""Local exports and handoffs with separate preview and installed paths."""
from datetime import datetime, date, time, timedelta, UTC
from pathlib import Path
from zoneinfo import ZoneInfo
import html
import json
import os
import sys
import uuid

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT))
from worker import DEFAULT_STATE, read, write, week_receipts
from astronomy import utc
from observatory.trips.trips import validate_config
from observatory.my_night import plan
from observatory.week.week import SITES, FIRST, CENTRAL


def event_times(row):
    if row.get('source'):
        a,b=utc(row['begin']),utc(row['finish'])
        if not row['known'] or not a<b<=a+timedelta(hours=25):
            raise ValueError
        zone=ZoneInfo(row['timezone'])
        return a.astimezone(zone),b.astimezone(zone)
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
    out=['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//OMANOVA//Week Ahead//EN']
    for r in rows:
        a,b=event_times(r)
        label=' '.join(r['title'].split())[:35].replace(',','').replace(';','')
        def escape(text):
            return text.replace(chr(92),chr(92)*2).replace(chr(10),' ').replace(chr(13),' ').replace(',',chr(92)+',').replace(';',chr(92)+';')
        out+=['BEGIN:VEVENT' ,f'UID:{uuid.uuid4()}@omanova.local','DTSTAMP:'+stamp(datetime.now(UTC)),
              'DTSTART:'+stamp(a),'DTEND:'+stamp(b),'SUMMARY:'+('' if r.get('live') else '[Preview] ' if r.get('source') else '[Sample] ')+escape(label),
              'LOCATION:'+escape(r['site']),'STATUS:TENTATIVE','DESCRIPTION:Recheck conditions before observing.','END:VEVENT']
    return '\r\n'.join(out+['END:VCALENDAR',''])


def guide(rows):
    out=['<!doctype html><meta charset="utf-8"><title>OMANOVA · The Week Ahead</title>',
         '<style>body{font:17px system-ui;max-width:52rem;margin:3rem auto;padding:1rem;color:#ebf6ff;background:#081325}h1,h2{color:#63edf1}section{break-inside:avoid;border-top:1px solid #748596}@media print{body,h1,h2{color:black;background:white}button{display:none}}</style>',
         '<h1>OMANOVA · The Week Ahead</h1><p>Sample only · Central time · Forecasts and events are illustrative. Recheck before going out.</p><button onclick="window.print()">Print guide</button>']
    if rows[0].get("source"):
        out[-1]='<h1>The Week Ahead</h1><p>Site local times. Check weather and orbital predictions again before observing.</p>'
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
    live=os.environ.get('OMANOVA_WEEK_LIVE')=='1'
    folder=root/'omanova-week' if live else root/'week'
    if action in ('alerts','briefing') and (live or os.environ.get('OMANOVA_WEEK_COPY')=='1'):
        now=datetime.now().astimezone()
        if action=='briefing':
            prefs=request['prefs']
            if not (prefs['enabled'] and now.weekday()==prefs['day'] and now.hour>=prefs['hour']):
                return 'Off'
            return 'Due' if week_receipts(folder,now,['briefing']) else 'Already shown'
        alerts=week_receipts(folder,now,request['alerts'][:12])
        return 'Simulation · '+'\n'.join(alerts) if alerts else 'Already shown · duplicate suppressed'
    if action=='preferences':
        write(folder/'preferences.json',request['prefs'])
        return 'Preferences saved locally' if live else 'Saved in this preview only'
    rows=request['rows']
    copied=live or os.environ.get("OMANOVA_WEEK_COPY")=="1"
    if copied:
        path=folder/'week.json'
        if path.stat().st_size > 12*1024*1024:
            raise ValueError
        sites=json.loads(path.read_text())
        now=datetime.now(UTC)
        for row in rows:
            site=next((s for s in sites if s['source']==row.get('source') and s['name']==row['site']),None)
            if not site or not timedelta(0)<=now-utc(site['snapshot'])<timedelta(hours=2):
                raise ValueError
            night=next((n for n in site['nights'] if n['date']==row['date']),None)
            if not night:
                raise ValueError
            row['live']=live
            row['timezone']=site['timezone']
            a,b=row['start'],row['end']
            if a<b:
                if not (site.get('fetched') and timedelta(0)<=now-utc(site['fetched'])<timedelta(hours=6)
                        and 0<=a<b<len(night['labels']) and all(night['dry'][a:b]) and all(c is not None and c<=30 for c in night['forecast'][a:b])):
                    raise ValueError
                origin=utc(night['origin'])
                start,end=[origin+timedelta(minutes=5*i) for i in (a,b)]
                if row['id'] in ('ISS','Tiangong'):
                    entry=next((v for v in night['slots'].get(row['id'],[]) if start<=utc(v['begin'])<end),None)
                    if not entry:
                        raise ValueError
                    start,end=utc(entry['begin']),utc(entry['finish'])
                if start<now:
                    raise ValueError
                row.update(begin=start.isoformat(),finish=end.isoformat())
            elif action in ('ics','save'):
                raise ValueError
    if not 1<=len(rows)<=7 or not copied and any(r['site'] not in [s[0] for s in SITES] for r in rows):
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
        return 'Night saved locally' if live else 'Night saved in this preview'
    if copied:
        data=root if live else root/'data'
        if live and action=='trips':raise ValueError
        if action=='my-night':
            reference={'ISS':'25544','Tiangong':'48274'}.get(r['id'])
            plan.run(data/'omanova-my-night',data/'omasky',data/'omanova-offline',False,
                     dict(action='add',kind='reference' if reference else 'target',key=reference or r['id'],
                          context=dict(source=r['source'],night=r['date'])),now)
        else:
            path=data/'omanova-trips/trip.json'
            config=read(path,{})
            config.update(start=r['date'],end=r['date'])
            write(path,validate_config(config))
        return 'Ready'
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
        root=ROOT/'.preview'
        if os.environ.get('OMANOVA_WEEK_LIVE')=='1':
            root=DEFAULT_STATE.parent
        elif os.environ.get('OMANOVA_WEEK_COPY')=='1':
            root=Path(os.environ['OMANOVA_WEEK']).resolve().parent
            if root.parent!=ROOT/'.preview' or not root.name.startswith('private-week-'):
                raise ValueError
        print(run(root,json.loads(sys.stdin.buffer.readline(65536))))
    except (KeyError,OSError,IndexError,ValueError,TypeError):
        sys.exit(1)
