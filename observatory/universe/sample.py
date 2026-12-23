"""Fictional private-preview journal. Never initialise or read the installed profile."""
from datetime import date, timedelta
import json, re
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
HERE=Path(__file__).parent
SITES=['Lakeside','Home','Cedar Hill','Timber Point','The Ridge','East Meadow','Valley Farm','Pine Camp']
CONSTELLATIONS="""Andromeda|Antlia|Apus|Aquarius|Aquila|Ara|Aries|Auriga|Boötes|Caelum|Camelopardalis|Cancer|Canes Venatici|Canis Major|Canis Minor|Capricornus|Carina|Cassiopeia|Centaurus|Cepheus|Cetus|Chamaeleon|Circinus|Columba|Coma Berenices|Corona Australis|Corona Borealis|Corvus|Crater|Crux|Cygnus|Delphinus|Dorado|Draco|Equuleus|Eridanus|Fornax|Gemini|Grus|Hercules|Horologium|Hydra|Hydrus|Indus|Lacerta|Leo|Leo Minor|Lepus|Libra|Lupus|Lynx|Lyra|Mensa|Microscopium|Monoceros|Musca|Norma|Octans|Ophiuchus|Orion|Pavo|Pegasus|Perseus|Phoenix|Pictor|Pisces|Piscis Austrinus|Puppis|Pyxis|Reticulum|Sagitta|Sagittarius|Scorpius|Sculptor|Scutum|Serpens|Sextans|Taurus|Telescopium|Triangulum|Tucana|Ursa Major|Ursa Minor|Vela|Virgo|Volans|Vulpecula""".split('|')


def catalogue():
    field=HERE.parent/'field'
    src=json.loads((field/'catalog.json').read_text())['targets']+json.loads((field/'messier-openngc.json').read_text())
    messier={int(t['id'][1:]):t for t in src if re.fullmatch('M[0-9]+',t['id'])}
    rows=[]
    def add(group,key,name,art=-1,kind='',**extra):
        rows.append(dict(group=group,key=key,name=name,art=art,kind=kind,**extra))
    order=[31,42,45,51,57,81]
    for n in order+[n for n in range(1,111) if n not in order]:
        t=messier.get(n,{})
        name={31:'Andromeda Galaxy',42:'Orion Nebula',45:'Pleiades',51:'Whirlpool',57:'Ring Nebula',81:'Bode’s Galaxy',102:'Identification debated'}.get(n,t.get('name','').split(' · ')[-1])
        add('Messier',f'M{n}',name,{31:0,42:3,45:4,51:5,57:6,81:7,13:10}.get(n,-1),
            t.get('type','Manual only'),ra=t.get('ra'),dec=t.get('dec'),sky=t.get('constellation',''))
    for group,names in [
        ('Planets','Saturn|Mars|Jupiter|Mercury|Venus|Uranus|Neptune'),
        ('Satellites','ISS|Tiangong|Hubble|Aqua|Terra|ALOS-2|Envisat|NOAA 19'),
        ('Constellations','|'.join(CONSTELLATIONS)),
        ('Meteor showers','Perseids|Geminids|Orionids|Leonids|Quadrantids|Lyrids|Eta Aquariids|Ursids'),
        ('Lunar phases','New Moon|Waxing crescent|First quarter|Waxing gibbous|Full Moon|Waning gibbous|Last quarter|Waning crescent'),
        ('Rare events','Lunar eclipse|Solar eclipse|Aurora|Comet|Conjunction|Occultation'),
        ('Spaceflight','Rocket launch|Twilight plume|Re-entry|Docking webcast')]:
        for name in names.split('|'):
            art={'Saturn':2,'Mars':9,'Jupiter':8,'ISS':1}.get(name,11 if group=='Meteor showers' else -1)
            add(group,name,name,art,group)
    return rows


def journal(rows):
    entries=[]
    def log(key,day,site,note='',kit='Naked eye'):
        row=next(r for r in rows if r['key']==key)
        seen=key+' · '+row['name'] if row['group']=='Messier' else key
        entries.append(dict(id=f'demo-{len(entries):04}',seen=seen,observed=str(day)+'T21:15-06:00',
                     place=SITES[site],notes=note,target=key,kit=kit))
    log('M31','2026-12-19',0,'A faint oval, much wider than I expected.','10×50 binoculars')
    log('ISS','2026-12-15',1,'Bright overhead pass. Faded out near the trees.')
    log('Saturn','2026-12-09',2,'The rings were clear once the air settled.','150 mm reflector')
    selected=['M42','M45','M57','M13','M33','M63','M64','M82']
    selected += [r['key'] for r in rows if r['group']=='Messier' and r['key'] not in selected+['M31','M51','M81','M102'] and 'galaxy' not in r['kind'].lower()][:29]
    other=[r['key'] for r in rows if r['group'] in ('Planets','Satellites','Lunar phases','Meteor showers') and r['key'] not in ('ISS','Saturn','Neptune','New Moon','Ursids','NOAA 19')]
    other+=['Aurora','Conjunction','Rocket launch','Twilight plume']
    other+=[s for s in CONSTELLATIONS if s not in ('Apus','Ara','Carina','Chamaeleon','Circinus','Crux','Dorado','Grus','Hydrus','Indus','Mensa','Musca','Norma','Octans','Pavo','Phoenix','Reticulum','Tucana','Volans','Vela')][:126-40-len(other)]
    for i,key in enumerate(selected+other):
        d=date(2026,12,3)-timedelta(days=(i%44)*7)
        log(key,d,(i*3+1)%8,'Clear patch between the clouds.' if i%2 else 'Observed from the field before packing up.',
            '200 mm reflector' if key in selected else 'Naked eye')
    for i,key in enumerate(['Jupiter','M42','Orion','M45','M13']):
        log(key,date(2025,12,18)-timedelta(days=i*12),i,'First season in the field.','10×50 binoculars')
    return entries


if __name__=='__main__':
    import sys
    if sys.argv[1:]==['--catalogue-only']:
        print(json.dumps(dict(items=catalogue(),sites=[])))
        raise SystemExit
    state=ROOT/'.preview/universe/observing-log'
    if state.resolve()!=state.absolute():
        raise SystemExit('Preview folders must be local')
    state.mkdir(parents=True,exist_ok=True)
    cat=catalogue()
    (state/'passport.json').write_text(json.dumps(dict(items=cat,sites=SITES)))
    path=state/'observations.json'
    if not path.exists():
        with path.open('x') as f:json.dump(dict(schema=1,entries=journal(cat)),f)
