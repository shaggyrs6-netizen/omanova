"""Local observing session planner. No service, account or internet access."""
from contextlib import closing
from datetime import datetime, timedelta, UTC
from zoneinfo import ZoneInfo
from pathlib import Path
import json
import os
import sys
import re
import uuid
import hashlib
import numpy as np
from skyfield.api import Star, load, load_file, wgs84
from skyfield import almanac

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT/'observatory/observing-log'))
from observatory.my_night import plan
from observatory.equipment.equipment import rule, profile
from observatory.trips.terrain import combined_altitude
from observatory.trips.horizon import place_key
from observing_log import add_observation, read_log, FILENAME
from worker import lock, read, write, DEMO_NOW
from astronomy import iso, utc, DIRECTIONS

STEP = timedelta(minutes=5)
GEAR = {'eye':'Naked eye','binoculars':'Binoculars','telescope':'Telescope','camera':'Camera'}
EASY = {'M45','M31','M42','M44','M7'}
MAX_STOPS = 12


def local_time(day, zone, text):
    if not re.fullmatch(r'(?:[01]\d|2[0-3]):[0-5]\d', text):
        raise ValueError('Enter local times as HH:MM.')
    clock = datetime.strptime(text, '%H:%M').time()
    wall = datetime.combine(day + timedelta(days=clock.hour < 12), clock)
    values = {wall.replace(tzinfo=zone,fold=i).astimezone(UTC) for i in (0,1)}
    valid = [v for v in values if v.astimezone(zone).replace(tzinfo=None)==wall]
    if len(valid)!=1:
        raise ValueError('That time repeats or is skipped by the clock change. Choose another time.')
    return valid[0]


def bounds(day, zone, req, now):
    noon, end = plan.night_bounds(day,zone.key)
    duration = req['duration']
    if duration=='custom':
        start,finish = [local_time(day,zone,req[k]) for k in ('start','finish')]
        if start<now or finish>end or finish-start<STEP:
            raise ValueError('Choose at least five future minutes within this observing night.')
        return start,finish
    if duration not in ('15','30','60','120','night'):
        raise ValueError('Choose a session length.')
    start = max(now, noon)
    if end-start<STEP:
        raise ValueError('This observing night has ended. Choose another date.')
    return start,end


def schedule(start, end, fixed, tracks, minutes, saved, missed):
    """Reserve fixed passes, then pack distinct five- or ten-minute visits."""
    stops = []
    for item in sorted(fixed,key=lambda s:s['at']):
        if start<=item['at']<item['until']<=end and (not stops or stops[-1]['until']<=item['at']):
            stops.append(item)
    # Spread long sessions across the available night instead of using all
    # twelve places in the first two hours. Pass reservations are independent.
    spacing = max(STEP, (end-start)/max(1,MAX_STOPS-len(stops))) if end-start>timedelta(hours=2) else STEP
    next_slot = start
    chosen = set()
    for i,at in enumerate(minutes[:-1]):
        if at<next_slot or at+STEP>end or len(stops)>=MAX_STOPS:
            continue
        if any(s['at']<at+STEP and s['until']>at for s in stops):
            continue
        count = 2 if end-start>timedelta(minutes=30) and i+2<len(minutes) and at+2*STEP<=end and not any(
            s['at']<at+2*STEP and s['until']>at for s in stops) else 1
        options = []
        for key,track in tracks.items():
            if key in chosen: continue
            span = track[i:i+count+1]
            if len(span)!=count+1 or any(point is None for point in span):continue
            best = max(span,key=lambda p:p['score'])
            retry = key in missed and best['cloud'] is not None and best['cloud']<=30 and best['el']>=35
            score = min(p['score'] for p in span)+(18 if key in saved else 0)+(12 if retry else 0)
            options.append((score,key,dict(best, at=at,until=at+count*STEP,retry=retry)))
        if options:
            _,key,stop=max(options)
            next_slot=at+spacing
            chosen.add(key)
            stops.append(stop)
    return sorted(stops,key=lambda s:s['at'])


def site_key(place,terrain):
    values = [place.get(k) for k in ('lat','lon','elevation','timezone','name','horizon','observingHeight')]
    return hashlib.sha256(json.dumps([values,terrain],sort_keys=True).encode()).hexdigest()


def generate(req, data, state, now, fixture=True):
    source, night = req['source'],req['night']
    if source not in plan.SOURCES: raise ValueError('Select an observing place.')
    context=plan.snapshot_context(data,now,fixture)
    place,terrain=plan.get_point(source,fixture,context[3])
    if fixture and source=='active' and place['name']=='Public Nashville sample' and not place['horizon'] and not terrain:
        # Illustrative obstructions for the public sample only.
        place=dict(place,horizon=[
            {'from':335,'to':28,'height':12,'name':'Trees'},
            {'from':55,'to':105,'height':18,'name':'House'},
            {'from':115,'to':161,'height':6,'name':'Fence'},
            {'from':245,'to':305,'height':24,'name':'Woodland'}])
    zone=ZoneInfo(place['timezone'])
    start,end=bounds(plan.checked_night(night),zone,req,now)
    kit=profile({'gear':[req['gear']],'sky':req.get('sky','unknown')})
    gear=kit['gear'][0]
    clouds,fetched,weather_note=plan.weather(data,context,place,source,now)
    def cover(at):
        return clouds.get(at.replace(minute=0,second=0,microsecond=0),{}).get('cloud_cover')
    saved={p['id'][2:] for p in read(state/'plan.json',{'picks':[]})['picks'] if p['kind']=='target'}
    missed={}
    for row in read_log(data/'observing-log'/FILENAME)['entries']:
        prefix='Field trial · ' if fixture else 'Field Mode · '
        if row['place']==place['name'] and (row.get('notes') or '').startswith(prefix):
            missed.setdefault(row['seen'],row['notes'].startswith(prefix+'Missed'))
    times=[start+i*STEP for i in range(int((end-start)//STEP)+1)]
    ts=load.timescale(builtin=True)
    site=wgs84.latlon(place['lat'],place['lon'],elevation_m=place['elevation']+place.get('observingHeight',1.7))
    fixed=[]; tracks={}
    with closing(load_file(str(ROOT/'assets/de440s.bsp'))) as eph:
        obs,sun=plan.profile(eph,ts,site,times)
        moon=obs.observe(eph['moon']).apparent()
        moon_el=moon.altaz()[0].degrees
        fraction=almanac.fraction_illuminated(eph,'moon',ts.from_datetimes(times))
        def phase(i):return round(float(fraction[i])*100)
        def horizon(az):return combined_altitude(az,place.get('horizon',[]),terrain)
        def point(key,name,kind,t,az,el,mask,i):
            return dict(key=key,name=name,kind=kind,peak=t,az=round(float(az),1),el=round(float(el),1),
                        direction=DIRECTIONS[int((az+11.25)//22.5)%16],horizon=round(float(mask),1),
                        cloud=cover(t),moon=phase(i),moonUp=bool(moon_el[i]>0))
        if source=='active' and context[4] and gear!='telescope' and 'station' in context[0].get('observing',{}).get('interests',['station']):
            for raw in context[2]['events']:
                if raw['kind']!='station' or raw['visibility']!='possible' or not raw['recommended']:continue
                item=dict(id='e:'+raw['id'],kind='event',name=raw['name'],site=place_key(context[3]),
                          station=raw['station_id'],event=plan.clean_row(raw))
                _,r,_,eligible=plan.event_chart(item,context,place,start,end,now,fixture,terrain,eph,ts,site)
                if not eligible or not r or r['visibility']!='possible':continue
                if r['look']['el']<context[0].get('observing',{}).get('minimum_elevation',10):continue
                look=r['look']; t=utc(look['time'])
                i=min(len(times)-1,max(0,round((t-start)/STEP)))
                fixed.append(dict(point(item['id'],r['name'],'station',t,look['az'],look['el'],horizon(look['az']),i),
                                  at=utc(r['start']),until=utc(r['end']),item=item,limit=utc(r['end']),why='Fixed pass · visibility uncertain'))
        keys=list(dict.fromkeys(list(plan.PLANETS)+['Moon']+list(plan.PICKER_KEYS[:30])+sorted(saved)))
        for key in keys:
            spec=plan.TARGETS.get(key)
            if not spec:continue
            name,kind=spec['name'],spec['kind']
            deep=kind=='deep-sky'
            options,sky,_=rule(dict(name=name,kind=kind))
            if gear not in (options or []) or (sky=='dark' and kit['sky'] in ('bright','moderate')):continue
            body=eph[spec['body']] if 'body' in spec else Star(ra_hours=spec['ra'],dec_degrees=spec['dec'])
            pos=obs.observe(body).apparent()
            alt,az,_=pos.altaz()
            el=alt.degrees; az=az.degrees; mask=horizon(az)
            sep=pos.separation_from(moon).degrees
            usable=(el>= (10 if kind in ('planet','moon') else 20)) & (el>mask) & (sun<=(-18 if deep else -6))
            track=[None]*len(times)
            limit=end
            for i in reversed(range(len(times))):
                if not usable[i]:
                    limit=times[max(0,i-1)];continue
                t=times[i];cloud=cover(t)
                if cloud is not None and cloud>=80:continue
                glare=deep and moon_el[i]>0 and fraction[i]>.3 and sep[i]<60
                easy=not deep or key in EASY
                score=float(el[i])*.48+(18 if easy else 0)+(10 if kind=='planet' else 0)-(14 if glare else 0)-(cloud*.42 if cloud is not None else 15)
                why='Bright target' if easy else 'Faint target'
                if glare:why+=' · Moon glare'
                if deep and kit['sky']=='unknown':why+=' · sky quality unknown'
                if gear=='camera':why+=' · check framing and tracking'
                if key in saved:why+=' · saved pick'
                track[i]=dict(point(key,name,kind,t,az[i],el[i],mask[i],i),score=score,limit=limit,why=why,
                              item=dict(id='t:'+key,kind='target',name=name))
            tracks[key]=track
    if req['duration']!='custom':
        # Start at the first reachable slot, including any early station pass.
        first=[t for i,t in enumerate(times[:-1]) if any(track[i] and track[i+1] for track in tracks.values())]
        first.extend(item['at'] for item in fixed)
        if first:start=min(first)
        if req['duration']!='night':
            end=min(end,start+timedelta(minutes=int(req['duration'])))
        else:
            last=[times[i+1] for i in range(len(times)-1) if any(track[i] and track[i+1] for track in tracks.values())]
            last.extend(item['until'] for item in fixed)
            if last:end=max(last)
    retries={k for k in tracks if missed.get(plan.TARGETS[k]['name'])}
    stops=schedule(start,end,fixed,tracks,times,saved,retries)
    def stamp(t):return t.astimezone(zone).strftime('%H:%M %Z')
    for s in stops:
        if not s.get('retry'):s['retry']=False
        s['time']=stamp(s['at']);s['endTime']=stamp(s['until']);s['lookTime']=stamp(s['peak'])
        s['limitLabel']='Pass ends' if s['kind']=='station' else 'Viewing limit' if s['limit']<end else 'Session ends'
        if s['limit']>end:s['limit']=end
        s['limitTime']=stamp(s['limit'])
        for k in ('at','until','peak','limit'):s[k]=iso(s[k])
    return dict(token=uuid.uuid4().hex,fixture=fixture,created=iso(now),siteKey=site_key(place,terrain),
                fetched=fetched,source=source,night=night,place=place['name'],zone=zone.key,
                gear=GEAR[gear],sky=kit['sky'],start=stamp(start),finish=stamp(end),
                horizon=[round(float(h),1) for h in horizon(np.arange(0,360,5))],
                weather=weather_note,rows=stops)


def handle(data, req, now=DEMO_NOW, *, fixture=True):
    state=data/'my-night' if fixture else data.parent/'omanova-my-night'
    action=req.get('action','plan')
    with lock(state):
        path=state/'itinerary.json'
        if action=='plan':
            result=generate(req,data,state,now,fixture)
            write(path,result)
            return result
        session=read(path,None)
        if not session or session.get('fixture') is not fixture or session['token']!=req.get('token'):
            raise ValueError('This itinerary has changed. Plan again.')
        rows=session['rows']
        ids=req.get('ids',[])
        if not isinstance(ids,list) or not ids or not all(isinstance(i,int) and 0<=i<len(rows) for i in ids):
            raise ValueError('Choose a stop first.')
        chosen=[row for i,row in enumerate(rows) if i in ids]
        if not fixture:
            context=plan.snapshot_context(data,now,False)
            place,terrain=plan.get_point(session['source'],False,context[3])
            if site_key(place,terrain)!=session['siteKey']:
                raise ValueError('Location or skyline changed. Build a new plan.')
            if not plan.fresh(session['created'],now,7200):
                raise ValueError('This plan has expired. Build a new plan.')
            if action=='log' and utc(chosen[0]['at'])>now:
                raise ValueError('This stop has not started yet.')
            if action!='log':
                if any(utc(s['until'])<=now for s in chosen):
                    raise ValueError('A stop has expired. Deselect it or build a new plan.')
                for s in chosen:
                    if s['kind']=='station' and (not context[4] or not any(
                            e['id']==s['item']['event']['id'] and e.get('recommended') and
                            e.get('visibility')=='possible' and utc(e['end'])>now
                            for e in context[2].get('events',[]))):
                        raise ValueError('Station data changed. Build a new plan.')
            if not context[0].get('weather') or not plan.fresh(session.get('fetched'),now,21600):
                for s in chosen:s['cloud']=None
        if action=='add':
            saved=read(state/'plan.json',None)
            if saved is None:
                if (state/'plan.json').exists():raise ValueError('Existing picks could not be read.')
                saved=dict(source=session['source'],night=session['night'],picks=[])
            keys={p['id'] for p in saved['picks']}
            extra=[row['item'] for row in chosen if row['item']['id'] not in keys]
            if len(extra)+len(keys)>plan.LIMIT:
                raise ValueError('My Night holds 24 picks. Choose fewer stops.')
            saved['picks'].extend(extra)
            write(state/'plan.json',saved)
            return dict(message=f'{len(extra)} new picks. My Night shows the best times for each target. Save offline to keep this exact schedule.')
        if action=='guide':
            offline=data/'offline' if fixture else data.parent/'omanova-offline'
            events=[]
            for s in chosen:
                events.append(dict(id=s['item']['id'],kind=s['kind'],name=s['name'],start=s['at'],end=s['until'],
                    visibility='unconfirmed',reason=s['why']+' · '+session['gear']+(' · simulated itinerary' if fixture else ' · planned session'),
                    look=dict(time=s['peak'],el=s['el'],az=s['az'],direction=s['direction']),
                    conditions=dict(label='Uncertain',fetched=session.get('fetched') if s['cloud'] is not None else None,
                                    reason='Forecast unknown' if s['cloud'] is None else str(s['cloud'])+'% forecast cloud.')))
            source='sample' if fixture else ('live' if session['source']=='active' else session['source'])
            deck=plan.offline.prepare(offline,dict(source=source,night=session['night'],zone=session['zone']),
                                      now,selected_source=(events,iso(now),now,[]),
                                      session_profile={'gear':[next(k for k,v in GEAR.items() if v==session['gear'])],'sky':session['sky']})
            if any(r['staleAtCapture'] or r['unsupported'] for r in deck['rows']) or len(deck['rows'])!=len(chosen):
                raise ValueError('Some stops no longer qualify. Build a new plan.')
            with lock(offline):
                guide,_=plan.offline.persist(offline,deck,now)
            return dict(message=f'{len(events)} stops saved in Offline Cards.',guide=str(offline/'guides'/guide/'guide.html'))
        if action=='log':
            s=chosen[0]
            outcome=req['outcome']
            if outcome not in ('Seen','Missed') or len(chosen)!=1:raise ValueError('Choose one observation.')
            if s.get('outcome'):raise ValueError('This stop is already recorded.')
            note=req.get('note','').strip()
            if len(note)>500:raise ValueError('Keep notes under 500 characters.')
            cloud='unknown' if s['cloud'] is None else str(s['cloud'])+'%'
            prefix='Field trial' if fixture else 'Field Mode'
            notes=(f"{prefix} · {outcome} · {session['gear']} · {s['direction']} {s['el']}° up\n"
                   f"Planned cloud {cloud} · Moon {s['moon']}% · {s['why']}\n"+note)
            add_observation(data/'observing-log',dict(seen=s['name'],place=session['place'],
                observed=(utc(s['peak']) if fixture else now).astimezone(ZoneInfo(session['zone'])).isoformat(),notes=notes))
            s['outcome']=outcome
            write(path,session)
            return dict(message=outcome+(' saved in the sample log.' if fixture else ' saved in Observing Log.'))
        raise ValueError('Unknown session action.')


if __name__=='__main__':
    os.umask(0o077)
    try:
        data=Path(os.environ.get('OMASKY_STATE','')).resolve()
        fixture=os.environ.get('OMASKY_FIXTURE')=='1'
        if fixture:
            if not data.is_relative_to(ROOT/'.preview') or read(data/'snapshot.json',{}).get('demo') is not True:
                raise ValueError('This trial requires sample data.')
        elif data!=plan.DEFAULT_STATE.resolve() or read(data/'snapshot.json',{}).get('demo') is not False:
            raise ValueError('Live Observatory data unavailable. Check the worker.')
        raw=sys.stdin.buffer.readline(8193)
        if not raw.endswith(b'\n') or len(raw)>8192:raise ValueError('Invalid session request.')
        print(json.dumps(handle(data,json.loads(raw),DEMO_NOW if fixture else datetime.now(UTC),fixture=fixture),allow_nan=False))
    except (ValueError,TypeError,KeyError,OSError,OverflowError) as err:
        print(json.dumps(dict(error=str(err) if isinstance(err,ValueError) else 'Check the selected night and sample data.')))
        sys.exit(1)
