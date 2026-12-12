const {test}=require('node:test'),assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs'),{execFileSync}=require('node:child_process');
const c={};vm.createContext(c);vm.runInContext(fs.readFileSync('qml/Omanova/Equipment.js','utf8').replace(/^\.pragma library\n/,''),c);
const cases=JSON.parse(execFileSync(process.env.PYTHON||'.venv/bin/python',['-c',`
from observatory.equipment.equipment import profile,fixtures,assess
from datetime import datetime,UTC
from astronomy import iso
import json
now=datetime(2026,11,14,18,tzinfo=UTC);cases=[]
for gear in ([],['eye'],['binoculars'],['telescope'],['camera'],['eye','telescope']):
 for sky in ('unknown','bright','moderate','dark'):
  for uncertain in (True,False):
   p=profile({'gear':gear,'sky':sky,'uncertain':uncertain})
   for r in fixtures(now):
    if r.get('sampleRule'):continue
    a=assess(r,p,now,iso(now));cases.append({'row':r,'profile':p,'match':not a['excluded']})
print(json.dumps(cases))
`],{encoding:'utf8',env:{...process.env,OPENBLAS_NUM_THREADS:'1'}}));
test('Overview equipment rules agree with export/backend rules',()=>{for(const x of cases)assert.equal(c.evaluate(x.row,x.profile),x.match,JSON.stringify([x.row.name,x.profile]));});
test('Invalid equipment profile is rejected rather than widening suggestions',()=>{assert.equal(c.validProfile({gear:['laser'],sky:'dark',filter:true,uncertain:true,showExcluded:false}),false);assert.equal(c.validProfile({gear:['eye'],sky:'dark',filter:true,uncertain:true,showExcluded:false,apertureMm:NaN}),false)});
test('Catalogue equipment filters match the backend for each gear and camera mode',()=>{
 const results=JSON.parse(execFileSync(process.env.PYTHON||'.venv/bin/python',['-c',`
import json
from observatory.equipment.equipment import assess, profile, fixtures
from astronomy import iso
from datetime import datetime, UTC
now=datetime.now(UTC)
out=[]
for name in ('M31','M13','M1','M57','NGC 869','IC 405','Unknown'):
 for gear in ('eye','binoculars','telescope','camera'):
  for mode in ('unknown','tracked','widefield'):
   p=profile(dict(gear=[gear],sky='dark',cameraMode=mode))
   row=dict(fixtures(now)[0],name=name,kind='deep-sky')
   out.append([row,p,not assess(row,p,now,iso(now))['excluded']])
print(json.dumps(out))
`],{encoding:'utf8'}));
 for(const [row,p,expected] of results)assert.equal(c.evaluate(row,p),expected,row.name+' '+p.gear);
 const fit=(name,gear,cameraMode)=>c.evaluate({name,kind:'deep-sky'},{gear:[gear],sky:'dark',cameraMode});
 assert.equal(fit('M31','eye'),true);assert.equal(fit('M1','eye'),false);
 assert.equal(fit('M13','binoculars'),true);assert.equal(fit('M57','binoculars'),false);
 assert.equal(fit('M57','telescope'),true);assert.equal(fit('M57','camera','widefield'),false);
 assert.equal(fit('M57','camera','tracked'),true);
});
