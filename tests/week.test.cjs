const test=require('node:test'),assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs')
const w={}
vm.runInNewContext(fs.readFileSync("observatory/week/PlanWeek.js","utf8"),w)
const build=JSON.parse(require('node:child_process').execFileSync(process.env.PYTHON||'.venv/bin/python',['-B','-c','from observatory.week.week import build;import json;print(json.dumps(build(),separators=(",",":")))'],{encoding:'utf8',maxBuffer:8*1024*1024}))
test("21 days, 3 sites, night spans midnight",()=>{
 assert.equal(build.length,3)
 assert.equal(build[0].nights[20].date,'2027-01-03')
 assert.equal(w.time(72),'00:00')
 assert.equal(w.distance(build[0],build[1]),42)
 assert.equal(w.duration(12),'1h')
})
test("Thursday and destination examples match the selection",()=>{
 const r=w.week(build[0],1,4,false,false)
 assert.equal(w.best(r),3)
 assert.equal(r[3].id,"M42")
 assert.equal(w.span(r[3]),"19:40–23:15")
 const d=w.opportunity(build[1],10,'M42',false,false)
 assert.equal(w.span(d),"19:10–00:30")
 assert.equal(w.duration(d.length-r[3].length),"1h 45m")
 assert.equal(r[2].length,0)
 assert.equal(r[5].status,"Provisional")
 assert.equal(r[6].status,"Pending")
})
test("all equipment modes suppress missing forecasts and stay within eligible slots",()=>{
 for(let i=0;i<w.modes.length;i++)for(const site of build){
  for(let k of [0,1,2])for(const calc of [true,false]){
    const r=w.week(site,k,i,calc,true)
    assert.equal(w.best(r),-1)
    for(const night of r)assert.equal(night.length,0)
  }
  for(const n of w.week(site,1,i,true,false)){
    assert.ok(w.priorities[i].includes(n.id))
    for(let j=n.start;j<n.end;j++)assert.ok(n.flags[j]&&n.dark[j]&&n.alt[j]>=n.horizon[j]&&n.clouds[j]<=30)
  }
 }
})
test("no invented future satellite, launch or aurora windows",()=>{
 for(const id of ["Launch","ISS","Tiangong","Aurora"])
  for(let i=0;i<21;i++)assert.equal(w.opportunity(build[0],i,id,true,false).length,0)
})
test('alert rehearsal respects opt-in, missing data and site boundaries',()=>{
 const rows=w.week(build[0],1,4,false,false),thu=rows[3]
 const bad={...thu,cloud:80,clouds:thu.clouds.map(()=>80)}
 const prefs={improved:true,rare:true,changed:true}
 assert.equal(w.changes([bad],[thu],[],{},null).length,0)
 assert.equal(w.changes([bad],[thu],[],prefs,null).length,1)
 assert.equal(w.changes([thu],[bad],[thu],prefs,null).length,1)
 assert.equal(w.changes([thu],[{...bad,site:'Ridge'}],[thu],prefs,null).length,0)
 assert.equal(w.changes([thu],[{...bad,known:false}],[thu],prefs,null).length,0)
 assert.ok(w.changes(rows,rows,[],prefs,rows[1].date)[0].includes("Ursids"))
})

function privateSite(){
 const day={date:"2026-12-21",origin:"2026-12-21T22:00Z",slots:{},label:"Mon 21",long:"Monday 21 Dec",zone:"CST",
    tracks:{},moon:80,midnight:96,notes:[],labels:[],forecast:[],dry:[]}
 for(const id of ["Sun","Moon","Jupiter","Mars","Venus","M42","M45","M31"]){
  day.tracks[id]=Array.from({length:13},()=>[id==="Sun"?-23:id==="Jupiter"?68:25,120,12,50])
 }
 for(let i=0;i<13;i++){day.labels.push("16:"+i);day.forecast.push(4);day.dry.push(true)}
 return {source:"active",gear:["eye"],name:"Example",snapshot:"2026-12-21T20:00Z",fetched:"2026-12-21T19:00Z",nights:Array(7).fill(day)}
}
const now=Date.parse("2026-12-21T20:05Z")
test("private copy ranks the actual track over weekday artwork, excludes missing and stale inputs",()=>{
 const site=privateSite(), pick=()=>w.week(site,0,0,false,false,now)
 assert.equal(pick()[0].id,"Jupiter")
 assert.equal(pick()[3].id,"Jupiter")
 assert.equal(w.best(w.week(site,0,0,false,false,now+7200000)),-1)
 assert.equal(w.best(w.week(site,0,0,false,true,now)),-1)
 site.fetched=null
 assert.equal(w.best(pick()),-1)
 site.fetched=site.snapshot
 site.blocked=true
 assert.equal(w.best(pick()),-1)
})
test("private windows never bridge unknown hours, precipitation or obstructions",()=>{
 const s=privateSite(), d=s.nights[0], pick=()=>w.opportunity(s,0,"Jupiter",true,false,now)
 d.forecast[3]=null
 d.dry[7]=false
 d.tracks.Jupiter[10][2]=80
 assert.equal(pick().length,3)
 assert.equal(pick().complete,false)
 assert.equal(pick().status,"Provisional")
 assert.equal(pick().flags[9],false)
})
test("short station passes preserve exact times and require fresh weather",()=>{
 const s=privateSite(), d=s.nights[0], pick=()=>w.opportunity(s,0,"ISS",true,false,now)
 assert.equal(pick().status,"Unconfirmed")
 d.slots.ISS=[{begin:"2026-12-21T22:01:05Z",finish:"2026-12-21T22:02:16Z",label:"16:01:05–16:02:16",provisional:true}]
 assert.equal(w.elapsed(pick()),"71 s")
 assert.equal(pick().status,"Provisional")
 d.forecast[0]=null
 assert.equal(pick().length,0)
})
test("prefer reliable night over longer provisional and no pick for unconfirmed",()=>{
 assert.equal(w.best([{source:"active",score:21,status:"Good"},{source:"active",score:60,status:"Provisional"}]),0)
 assert.equal(w.best([{score:0}]),-1)
})
test("freshness uses load time without relaxing future, expired or stale-weather checks",()=>{
 const site=privateSite()
 const created=Date.parse(site.snapshot)
 const rowsAt=t=>w.week(site,0,0,true,false,t)
 assert.ok(rowsAt(created-1).every(r=>r.status==="Expired"))
 assert.equal(w.best(rowsAt(created+1500)),0)
 assert.ok(rowsAt(created+7200000).every(r=>r.status==="Expired"))
 site.fetched=new Date(created-21600000).toISOString()
 assert.equal(w.best(rowsAt(created)), -1)
})
