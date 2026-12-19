const test=require('node:test'),assert=require('node:assert/strict'),w={}
require('vm').runInNewContext(require('fs').readFileSync('observatory/watch/Watch.js','utf8'),w)
const row={name:"BlueBird 1",id:61047,kind:"Communications",start:1000,end:1020,mag:2.5,cloud:21,points:[[359,30,2.5,10,21],[0,40,2.5,10,21],[1,35,3.5,10,21]]}
test('clock wraps midnight and longitude wraps at the dateline',()=>{
 assert.equal(w.clock(27000,true),'00:00:00')
 const track=Array(50).fill(null).concat([[179,1,100],[-179,5,104]])
 assert.equal(w.ground({track},30)[0],180)
})
test('overhead, names and ID filters use the cursor',()=>{
 assert.equal(w.candidates([row],1,'61047',1010,3).length,1)
 assert.equal(w.candidates([row],1,'blue',1020,3).length,0)
 assert.equal(w.candidates([row],1,'',1030,null).length,0)
 assert.equal(w.candidates([row],3,'',1010,null).length,0)
})
test('no optimistic estimate for missing or bad conditions',()=>{
 for(const patch of [{mag:null},{cloud:null},{cloud:31},{mag:5}])
  assert.ok(!w.bright({...row,...patch},3,null))
})
test('close angular pairs require overlapping samples and distinct spacecraft',()=>{
 const other={...row,id:2,points:row.points.map(p=>[1,p[1],...p.slice(2)])}
 assert.ok(w.distance(row.points[0],other.points[0])<2)
 assert.equal(w.pairs([row,other])[0].near,1020)
 assert.equal(w.pairs([row,row]).length,0)
 assert.equal(w.pairs([row,{...other,start:1200}]).length,0)
})
test('alert only on lead crossing, never for a rehearsal pair or past pass',()=>{
 assert.ok(w.reminder(row,99,100))
 assert.ok(!w.reminder(row,100,101))
 assert.ok(!w.reminder(row,98,1100))
 assert.ok(!w.reminder({...row,other:row},99,102))
 assert.ok(!w.reminder({...row,cloud:null},99,102))
})
test('catalogue-only objects have ground tracks without a pass or an alert',()=>{
 const unlit={name:'ISS',id:25544,track:[]}
 assert.equal(w.point(unlit,3600),null)
 assert.ok(!w.reminder(unlit,0,3000))
 assert.equal(w.candidates([unlit],4,'ISS',0,3).length,0)
})
test('live reminders follow UTC only and cannot backfill after sleep',()=>{
 const a={id:row.id,at:1800000}
 assert.ok(w.liveDue(a,900300,899300,row))
 assert.ok(!w.liveDue(a,960000,899000,row))
 assert.ok(!w.liveDue(a,900300,900000,row))
 assert.ok(!w.liveDue(a,900300,899300,{...row,cloud:99}))
 assert.ok(!w.liveDue(a,900300,899300,{...row,id:999}))
})
