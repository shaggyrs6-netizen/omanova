"""Read-only equipment/sky suitability trial. Does not change planner recommendations."""
import argparse
from copy import deepcopy
from datetime import UTC,datetime,timedelta
import json
from math import atan, degrees, isfinite
import os
from pathlib import Path
import re
import sys

ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT))
from worker import DEFAULT_STATE,read,write,lock
from astronomy import iso,utc
from observatory.events.launches import stream_url

LIVE_STATE=Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')/'omanova-equipment'

def allowed_state(state):
    state=state.resolve()
    return state==LIVE_STATE.resolve() or state.is_relative_to((ROOT/'.preview').resolve())

GEAR=('eye','binoculars','telescope','camera')
SKIES=('unknown','bright','moderate','dark')
DEFAULT={'gear':['eye'],'sky':'unknown','filter':True,'uncertain':True,'showExcluded':False,'apertureMm':None,'fieldOfViewDeg':None,'binocularMagnification':None,'cameraMode':'unknown'}


MAX_SETUPS = 12
SETUP_KEYS = {'opticalSetups', 'activeOpticalSetup'}
PROFILE_ACTIONS = ('save', 'patch', 'save_field', 'save_setup', 'select_setup', 'remove_setup')


def validate_optics(optics):
    if not isinstance(optics, dict) or set(optics) != {'telescopeMm', 'eyepieceMm', 'apparentDeg'}:
        raise ValueError('Invalid telescope and eyepiece details')
    if any(type(value) not in (int, float) or not isfinite(value) or value <= 0 for value in optics.values()) or optics['apparentDeg'] > 180:
        raise ValueError('Invalid telescope and eyepiece values')
    return optics


def setup_details(name, optics=None, camera=None):
    if not isinstance(name, str) or not 1 <= len(name.strip()) <= 48 or not name.strip().isprintable():
        raise ValueError('Enter a setup name of up to 48 characters')
    name = name.strip()
    if camera is not None:
        if optics is not None or not isinstance(camera, dict) or set(camera) != {'sensorWidthMm', 'sensorHeightMm', 'focalLengthMm'}:
            raise ValueError('Invalid camera setup')
        if any(type(value) not in (int, float) or not isfinite(value) or value <= 0 for value in camera.values()):
            raise ValueError('Enter positive sensor dimensions and focal length')
        width, height = (degrees(2 * atan((camera[key] / camera['focalLengthMm']) / 2))
                         for key in ('sensorWidthMm', 'sensorHeightMm'))
        if not (.01 <= width < 180 and .01 <= height < 180):
            raise ValueError('Camera field outside the supported range')
        return {'name': name, 'camera': camera, 'widthDeg': width, 'heightDeg': height}
    optics = validate_optics(optics)
    # Multiply by the eyepiece-to-telescope ratio to avoid dividing by an underflowed magnification.
    field = optics['apparentDeg'] * (optics['eyepieceMm'] / optics['telescopeMm'])
    if not .01 <= field <= 180:
        raise ValueError('Estimated field outside the supported range')
    return {'name': name, 'optics': optics, 'fieldDeg': field}


def active_setup(p):
    return next((setup for setup in p.get('opticalSetups', []) if setup['name'] == p.get('activeOpticalSetup')), None)


def active_field(p):
    setup = active_setup(p)
    return setup.get('fieldDeg') if setup else p.get('fieldOfViewDeg')


def profile(raw):
    if not isinstance(raw,dict) or set(raw)-DEFAULT.keys()-{'telescopeOptics'}-SETUP_KEYS:raise ValueError('Invalid equipment profile')
    out={**deepcopy(DEFAULT),**raw};gear=out['gear']
    if not isinstance(gear,list) or len(gear)>4 or any(g not in GEAR for g in gear):raise ValueError('Choose recognised equipment')
    out['gear']=list(dict.fromkeys(gear))
    if out['sky'] not in SKIES:raise ValueError('Choose a sky description')
    for k in ('filter','uncertain','showExcluded'):
        if type(out[k]) is not bool:raise ValueError('Filter controls require true or false')
    for key,lo,hi in (('apertureMm',20,600),('fieldOfViewDeg',.01,180),('binocularMagnification',2,30)):
        v=out[key]
        if v is not None and (type(v) not in (int,float) or not isfinite(v) or not lo<=v<=hi):raise ValueError('Equipment value outside supported range')
    optics = out.pop('telescopeOptics', None)
    if optics is not None:
        out['telescopeOptics'] = validate_optics(optics)
    setups = out.pop('opticalSetups', [])
    active = out.pop('activeOpticalSetup', None)
    if not isinstance(setups, list) or len(setups) > MAX_SETUPS:
        raise ValueError('Too many optical setups')
    cleaned = []
    for setup in setups:
        if not isinstance(setup, dict) or set(setup) - {'name', 'optics', 'fieldDeg', 'camera', 'widthDeg', 'heightDeg'}:
            raise ValueError('Invalid optical setup')
        cleaned.append(setup_details(setup.get('name'), setup.get('optics'), setup.get('camera')))
    names = {setup['name'] for setup in cleaned}
    if len(names) != len(cleaned) or (active is not None and (not isinstance(active, str) or active not in names)):
        raise ValueError('Invalid optical setup selection')
    if cleaned:
        out['opticalSetups'] = cleaned
    if active is not None:
        out['activeOpticalSetup'] = active
    if out['cameraMode'] not in ('unknown','widefield','tracked'):raise ValueError('Choose a camera mode')
    return out


FRAMING_KEYS = SETUP_KEYS | {'telescopeOptics', 'narrowFieldDeg'}


def load_profile(state):
    base = state/'profile.json'
    framing = state/'framing.json'
    saved = read(base, None)
    extra = read(framing, None)
    if (saved is None and base.exists()) or (extra is None and framing.exists()):
        raise ValueError('Keep unreadable equipment files for inspection')
    saved = {} if saved is None else saved
    extra = {} if extra is None else extra
    if not isinstance(saved, dict) or not isinstance(extra, dict) or set(extra)-FRAMING_KEYS:
        raise ValueError('Invalid saved equipment files')
    optics = {**saved, **{key:value for key,value in extra.items() if key != 'narrowFieldDeg'}}
    narrow = extra.get('narrowFieldDeg')
    if narrow is not None:
        if type(narrow) not in (int,float) or not .01 <= narrow < .1:
            raise ValueError('Invalid saved narrow field')
        if saved.get('fieldOfViewDeg') is None:
            optics['fieldOfViewDeg'] = narrow
    return profile(optics)


def save_profile(state, normalized):
    base = {key:normalized[key] for key in DEFAULT}
    extra = {key:normalized[key] for key in FRAMING_KEYS if key in normalized}
    field = normalized['fieldOfViewDeg']
    if field is not None and field < .1:
        base['fieldOfViewDeg'] = None
        extra['narrowFieldDeg'] = field
    base_path = state/'profile.json'
    extra_path = state/'framing.json'
    previous = read(base_path, {})
    # Save extensions first when moving data out of an inline local-build profile.
    # On other changes write the older profile first when it carries the new field.
    preserve_extra_first = bool(set(previous)-DEFAULT.keys()) or ('narrowFieldDeg' in extra) or (
        previous.get('fieldOfViewDeg') is not None and previous['fieldOfViewDeg'] < .1)
    def save_base():
        if base != previous:
            write(base_path, base)
    def save_extra():
        if extra != read(extra_path, {}):
            write(extra_path, extra)
    writes = (save_extra, save_base) if preserve_extra_first else (save_base, save_extra)
    for persist in writes:
        persist()


def rule(row,sample=False):
    """Conservative guidance, not telescope limiting-magnitude or exposure predictions."""
    kind=row['kind'];name=row['name'].casefold();reason=row.get('reason','')
    if sample and row.get('sampleRule')=='meteor-photo':
        return ['camera'],'dark','Wide-field camera exercise: tripod and exposure technique needed; no exposure prediction.'
    if kind=='landmark':return ['eye','binoculars','camera'],'any','Bright-star landmark overview; not a whole-constellation visibility guarantee.'
    if kind=='deep-sky':
        # Match catalogue tokens exactly (M1 must never match M13).
        token = re.search(r'\b(M|NGC|IC)\s*(\d+)\b', name, re.I)
        if not token:
            return None,'dark','No recognised catalogue number. Equipment fit is uncertain.'
        key = token[1].upper()+token[2]
        if key in {'M31','M42','M45','M44','M7'}:
            return list(GEAR),'dark','Dark-sky naked-eye candidate. Binoculars help. A wide camera view may show only the brightest parts.'
        if key in {'M4','M8','M13','M22','M24','M34','M35','M36','M37','M38','M41','M46','M47','NGC869','NGC884'}:
            return ['binoculars','telescope','camera'],'dark','Try binoculars or a telescope. A camera may need tracking. Fine detail is uncertain.'
        return ['telescope','camera'],'dark','Conservative starting point for other catalogue targets. Try a telescope or tracked camera. Detail depends on size, contrast and optics.'
    if kind=='moon':return list(GEAR),'any','Moon viewing fits all four choices. Telescope detail and camera results depend on the instrument.'
    if kind=='planet' and row['name'] in ('Mercury','Venus','Mars','Jupiter','Saturn'):
        return list(GEAR),'any','Bright-planet overview: an eye/camera may record a point; resolved detail requires appropriate optics.'
    if kind=='station':return ['eye','binoculars','camera'],'any','Track the pass with a wide view. Telescope tracking is not assessed; a camera does not guarantee a detailed station image.'
    if kind=='meteor':return ['eye','camera'],'dark','Meteors favour a wide field. Binocular/telescope-only selections are less suitable for watching a shower.'
    if kind=='comet':
        tier=re.match(r'^Equipment: (eye|binoculars|telescope|large)\.',reason)
        if tier:
            label=tier.group(1)
            options={'eye':['eye','binoculars','telescope'],'binoculars':['binoculars','telescope'],'telescope':['telescope'],'large':[]}[label]
            return options,'dark',('Existing dated comet guidance: '+label+'. Brightness is diffuse/variable; camera, aperture and tracking requirements are not inferred.')
        return None,'unknown','Comet equipment metadata unavailable; no limiting magnitude or camera capability is assumed.'
    if kind=='conjunction':return ['eye','camera'],'any','Wide-field pairing overview. Optical field of view and resolved detail are not known; binocular/telescope framing is unassessed.'
    if kind=='eclipse' and 'lunar' in name:return list(GEAR),'any','Lunar eclipse overview; camera scale and telescope detail depend on the instrument.'
    if kind in ('aurora','plume','train'):return ['eye','camera'],'dark','Wide-field experimental guidance. Equipment selection cannot confirm brightness or local visibility.'
    if kind=='launch':return None,'unknown','A launch schedule or webcast is not an established local observing target.'
    return None,'unknown','Equipment/brightness data are insufficient for a confident match.'


def clean_row(raw):
    if not isinstance(raw,dict):return None
    start,end=raw.get('start'),raw.get('end')
    try:
        if not start or not end or utc(end)<=utc(start):return None
    except (ValueError,TypeError,OverflowError):return None
    def text(k,limit=800):return str(raw.get(k,'') or '')[:limit]
    c=raw.get('conditions') if isinstance(raw.get('conditions'),dict) else {}
    look=raw.get('look') if isinstance(raw.get('look'),dict) else {}
    point={}
    for k in ('az','el'):
        v=look.get(k);point[k]=v if type(v) in (float,int) and isfinite(v) and (0<=v<360 if k=='az' else -90<=v<=90) else None
    point['direction']=str(look.get('direction',''))[:20]
    point['time']=str(look.get('time','') or '')[:80]
    score=raw.get('score',0);score=score if type(score) in (int,float) and isfinite(score) else 0
    return {'id':text('id',100),'kind':text('kind',30),'name':text('name',180),'start':start,'end':end,'look':point,
            'visibility':text('visibility',30),'reason':text('reason'),'safety':text('safety'),
            'valid_until':text('valid_until',80),'source':stream_url(raw.get('source')),
            'conditions':{'label':str(c.get('label','Uncertain'))[:40],'reason':str(c.get('reason',''))[:500],'fetched':c.get('fetched')},
            'recommended':raw.get('recommended') is True,'score':score}


def assess(raw,p,now,generated,sample=False,source_error=False):
    row=clean_row(raw)
    if row is None:return None
    if sample:row['sampleRule']=raw.get('sampleRule')
    options,sky,explanation=rule(row,sample)
    camera_only = (row['kind']=='deep-sky' and options and 'camera' in p['gear']
                   and not set(p['gear']).intersection(set(options)-{'camera'}))
    if camera_only and 'eye' not in options and p.get('cameraMode')=='widefield':
        options = [g for g in options if g!='camera']
        explanation += ' Wide-field mode is excluded for this target as a precaution.'
    if camera_only:
        explanation += ' Camera suitability is uncertain without verified framing, tracking and exposure.'
    notes=[explanation];restricted=(row['kind']=='eclipse' and ('solar' in row['name'].casefold() or bool(row['safety'])))
    unknown_gear=options is None or options==[]
    gear_match=bool(set(p['gear'])&set(options or []))
    if not p['gear']:notes.append('No equipment selected.')
    elif unknown_gear:notes.append('Aperture, brightness or required capability is unknown; check the source.')
    elif not gear_match:notes.append('Your selected equipment does not match this overview rule.')
    sky_uncertain=sky!='any' and (p['sky']=='unknown' or sky=='unknown')
    sky_mismatch=sky=='dark' and p['sky'] in ('bright','moderate')
    if sky_uncertain:notes.append('Sky suitability unknown: a self-reported sky choice is not a measurement.')
    elif sky_mismatch:notes.append('Less suited to your sky description. A darker site is preferred; this does not mean observation is impossible.')
    else:notes.append('Sky description does not exclude this target; Moon, cloud and glare still matter.')
    stale=False
    try:
        stale=not timedelta(0)<=now-utc(generated)<=timedelta(minutes=3)
        if row['valid_until']:stale |= now>utc(row['valid_until'])
        stale |= utc(row['end'])<=now
        if row['look']['time']:stale |= utc(row['look']['time'])<now-timedelta(minutes=5)
    except (ValueError,TypeError,OverflowError):stale=True
    visibility=row['visibility']
    if stale:visibility='stale';notes.append('Source timing/data expired or is invalid.')
    weather=row['conditions']['label'];weather_unknown=weather not in ('Favourable','Mixed','Poor') or not row['conditions']['fetched']
    if not row['conditions']['fetched']:
        weather='Uncertain';notes.append('Forecast freshness unavailable.')
    try:
        if row['conditions']['fetched'] and not timedelta(0)<=now-utc(row['conditions']['fetched'])<timedelta(hours=6):weather_unknown=True;weather='Uncertain';notes.append('Forecast expired or future-dated.')
    except (ValueError,TypeError,OverflowError):weather_unknown=True;weather='Uncertain'
    row['conditions']['label']=weather
    if weather=='Poor':notes.append('Poor forecast remains a blocker; equipment does not improve the weather.')
    geometry_unknown=row['look']['az'] is None or row['look']['el'] is None or row['look']['el']<=0
    if geometry_unknown:notes.append('Above-horizon look direction unavailable; inspect the source before planning a sighting.')
    uncertain=bool(camera_only) or geometry_unknown or unknown_gear or sky_uncertain or visibility!='possible' or weather_unknown or row['kind'] in ('aurora','plume','train') or source_error
    if restricted:notes.append('Solar safety review required: a general gear choice does not establish safe filters for eyes or optics.')
    blocked=not p['gear'] or (not unknown_gear and not gear_match) or sky_mismatch
    badge='Safety review required' if restricted else 'Filtered by profile' if blocked else 'Uncertain match' if uncertain else 'Equipment/sky match'
    filtered=blocked or restricted or (uncertain and not p['uncertain'])
    # Filtering can remove eligibility; it can never create it.
    eligible=row['recommended'] and not filtered and not uncertain and weather!='Poor' and visibility=='possible'
    if not row['recommended']:notes.append('The underlying planner did not recommend this event; profile matching cannot promote it.')
    return {**row,'visibility':visibility,'equipment':options or [],'skyRule':sky,'profileBadge':badge,'notes':notes,
            'excluded':filtered,'eligible':eligible,'uncertain':uncertain,'restricted':restricted}


def fixtures(now):
    entries=[('station','ISS',['possible','Favourable'],''),('moon','Moon',['possible','Favourable'],''),
             ('planet','Jupiter',['possible','Mixed'],''),('meteor','Meteor shower · wide view',['possible','Favourable'],''),
             ('meteor','Meteor photography exercise',['possible','Favourable'],'meteor-photo'),
             ('comet','Faint comet · telescope exercise',['possible','Favourable'],'telescope'),
             ('comet','Very faint comet · aperture unknown',['possible','Favourable'],'large'),
             ('satellite','Satellite · brightness unknown',['unconfirmed','Uncertain'],''),
             ('eclipse','Partial solar eclipse · safety example',['possible','Favourable'],''),
             ('eclipse','Lunar eclipse',['possible','Favourable'],''),
             ('aurora','Aurora · uncertain brightness',['unconfirmed','Uncertain'],''),
             ('planet','Venus',['possible','Poor'],''),('station','Expired station pass',['stale','Favourable'],''),
             ('launch','Launch webcast · no local geometry',['unconfirmed','Uncertain'],'')]
    rows=[]
    for i,(kind,name,flags,tag) in enumerate(entries):
        row={'id':'sample-'+str(i),'kind':kind,'name':name,'start':iso(now+timedelta(minutes=20+i*3)),
             'end':iso(now+timedelta(hours=2+i/10)),'look':{'az':140,'el':40,'direction':'SE'},'visibility':flags[0],
             'conditions':{'label':flags[1],'reason':'Simulated forecast','fetched':iso(now)},'recommended':flags[0]=='possible' and flags[1]!='Poor',
             'score':100-i,'source':'https://science.nasa.gov/skywatching/','reason':'Public sample geometry, not a current prediction.','valid_until':iso(now+timedelta(hours=3))}
        if kind=='comet':row['reason']='Equipment: '+tag+'. Magnitude estimate is a fictional fixture, not a live comet report.'
        if tag=='meteor-photo':row['sampleRule']=tag
        if kind=='eclipse' and 'solar' in name:row['safety']='Use appropriate safe solar viewers or front-mounted optical solar filters. Read NASA safety guidance.';row['source']='https://science.nasa.gov/eclipses/safety/'
        rows.append(row)
    return rows


def build(p,source,now,state,live_path=None):
    error='';generated=iso(now)
    if source=='sample':
        stored=read(state/'samples.json',None)
        if stored is None:
            stored={'clock':iso(now),'rows':fixtures(now)};write(state/'samples.json',stored)
        now=utc(stored['clock']);rows=stored['rows'];generated=stored['clock']
    else:
        path=live_path or DEFAULT_STATE/'planner.json'
        if path.exists() and path.stat().st_size>2097152:raise ValueError('Planning data exceeds preview limit')
        data=read(path,{})
        if not isinstance(data,dict):data={}
        rows=data.get('events',[]);generated=data.get('generated')
        if not isinstance(rows,list) or len(rows)>3000:raise ValueError('Unexpected planning data')
        if not rows:error='Live planner data unavailable or empty. No data were downloaded.'
        if data.get('issues'):error='Planner reports source issues; inspect the live Observatory for details. Matches remain uncertain.'
    assessed=[a for r in rows if (a:=assess(r,p,now,generated,sample=source=='sample',source_error=bool(error)))]
    visible=[r for r in assessed if not p['filter'] or p['showExcluded'] or not r['excluded']]
    visible.sort(key=lambda r:(r['excluded'],not r['eligible'],not r['recommended'],-r['score'],r['start']))
    return {'source':source,'profile':p,'generated':generated,'clock':iso(now),'error':error,'rows':visible[:200],
            'counts':{'total':len(assessed),'shown':min(200,len(visible)),'eligible':sum(r['eligible'] for r in assessed),
                      'uncertain':sum(r['uncertain'] for r in assessed),'excluded':sum(r['excluded'] for r in assessed)},
            'limits':'Equipment and sky rules are planning guidance. No telescope aperture, camera exposure, limiting magnitude, Bortle rating or actual sighting probability is predicted. Profile changes never enable downloads, alerts or GO recommendations.'}


def update_profile(current, action, payload):
    if not isinstance(payload, dict):
        raise ValueError('Invalid profile edit')
    if action == 'save':
        return profile(payload)
    if action == 'patch':
        if set(payload) - DEFAULT.keys() or 'fieldOfViewDeg' in payload:
            raise ValueError('Invalid preference edit')
        return profile({**current, **payload})
    if action == 'save_field':
        if 'fieldOfViewDeg' not in payload or set(payload) - {'fieldOfViewDeg', 'telescopeOptics'}:
            raise ValueError('Invalid field edit')
        return profile({**current, **payload, 'activeOpticalSetup': None})
    setups = current.get('opticalSetups', [])
    name = payload.get('name')
    if action == 'save_setup':
        saved = setup_details(name, payload.get('optics'), payload.get('camera'))
        name = saved['name']
        existing = next((setup for setup in setups if setup['name'] == name), None)
        if existing and ('camera' in existing) != ('camera' in saved):
            raise ValueError('Use a different name for this equipment type')
        updated = [saved if setup['name'] == name else setup for setup in setups] if existing else [*setups, saved]
        return profile({**current, 'opticalSetups': updated, 'activeOpticalSetup': name})
    if name is not None and not any(setup['name'] == name for setup in setups):
        raise ValueError('Optical setup no longer exists')
    if action == 'select_setup':
        return profile({**current, 'activeOpticalSetup': name})
    if name is None:
        raise ValueError('Choose an optical setup to remove')
    active = current.get('activeOpticalSetup')
    return profile({**current, 'opticalSetups': [setup for setup in setups if setup['name'] != name],
                    'activeOpticalSetup': None if active == name else active})


def command(state,action,payload,now=None):
    now=now or datetime.now(UTC)
    with lock(state):
        p=load_profile(state);source=read(state/'source.json',{'source':'sample'}).get('source','sample')
        if state.resolve()==LIVE_STATE.resolve():source='live'
        if source not in ('sample','live'):raise ValueError('Invalid saved source selection')
        if action in PROFILE_ACTIONS:
            p = update_profile(p, action, payload)
            save_profile(state, p)
        elif action == 'init':
            stored=read(state/'profile.json',{})
            field=stored.get('fieldOfViewDeg')
            if set(stored)-DEFAULT.keys() or (field is not None and field < .1):
                save_profile(state, p)
        elif action=='source':
            source=payload.get('source')
            if source not in ('sample','live') or (state.resolve()==LIVE_STATE.resolve() and source!='live'):raise ValueError('Choose sample or read-only live suggestions')
            write(state/'source.json',{'source':source})
        elif action not in ('init','tick'):raise ValueError('Unknown profile action')
        write(state/'view.json',build(p,source,now,state))


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--state',type=Path,required=True);parser.add_argument('action',choices=('init','source','tick', *PROFILE_ACTIONS));args=parser.parse_args()
    state=args.state.resolve()
    if not allowed_state(state):raise ValueError('Use the dedicated equipment state or checkout preview directory')
    os.umask(0o077);payload={}
    if args.action in ('source', *PROFILE_ACTIONS):
        raw=sys.stdin.buffer.readline(8193)
        if len(raw)>8192 or not raw.endswith(b'\n'):raise ValueError('Expected one bounded JSON request')
        payload=json.loads(raw)
    command(state,args.action,payload)
    print('Equipment preview updated')

if __name__=='__main__':
    try:main()
    except (OSError,ValueError,KeyError,TypeError,AttributeError,OverflowError):raise SystemExit('Could not update the equipment preview. Check the selection or local planning data.')
