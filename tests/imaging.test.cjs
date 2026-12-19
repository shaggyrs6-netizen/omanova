const {test}=require('node:test'), assert=require('node:assert/strict')
const vm=require('node:vm'),fs=require('node:fs'),{execFileSync}=require('node:child_process')
const plan={}
vm.runInNewContext(fs.readFileSync('observatory/imaging/Plan.js','utf8').replace(/^\.pragma library/,''),plan)
const sample=JSON.parse(execFileSync(process.env.PYTHON||'.venv/bin/python',['-c','from observatory.imaging.sample import build;import json;print(json.dumps(build()))'],{encoding:'utf8'}))
test('Nashville session and geometry stay in sync across the three views',()=>{
    for(const target of sample.targets) {
        const rows=target.samples, {start,end}=plan.best(rows)
        assert.equal(rows.length,73)
        assert.ok(end>start)
        assert.ok(plan.describe(rows,start,end).good)
        assert.ok(rows.slice(start,end).every(plan.valid))
        assert.equal(plan.stamp(end),'23:20')
        if(target.id==='M42') {
            assert.equal(plan.stamp(start),'20:45')
            assert.equal(plan.duration(start,end),'2h 35m')
            assert.equal(plan.describe(rows,start,end).peak,48)
            assert.ok(!plan.describe(rows,start-1,end).good)
            assert.ok(!plan.describe(rows,start,end+1).good)
        }
    }
})
test('Unknown conditions split the window and midnight wraps',()=>{
    const point={dark:true,alt:40,horizon:20,cloud:10}
    const rows=Array(73).fill(point)
    rows[30]={...point,cloud:null}
    assert.equal(plan.best(rows).start,31)
    assert.equal(plan.stamp(60),'00:00')
    assert.equal(plan.stamp(72),'01:00')
    assert.equal(plan.stamp(-6),'18:30')
})
const ex={}
vm.runInNewContext(fs.readFileSync('observatory/imaging/Exposure.js','utf8').replace(/^\.pragma library/,''),ex)
test('All ten modes have selectable, editable defaults',()=>{
    assert.equal(ex.modes.length,10)
    for(let i=0;i<10;i++) for(let m=0;m<3;m++) for (const kit of sample.cameras) {
        const p=ex.defaults(i,m,kit,sample.targets[0])
        assert.ok(ex.shutter.includes(p.seconds))
        assert.ok(ex.iso.includes(p.iso))
        assert.ok(ex.stops.includes(p.stop))
        assert.ok(ex.elapsed(p)>0)
        assert.equal(ex.progress(p,ex.elapsed(p)).frames,p.count)
        assert.equal(ex.progress(p,0).frames,0)
    }
})
test('Exposure duration excludes the final gap and accounts for fractional shutter speeds',()=>{
    const p={seconds:0.004,count:40,gap:1}
    assert.equal(ex.elapsed(p),39.16)
    assert.equal(ex.progress(p,.003).frames,0)
    assert.equal(ex.progress(p,.004).frames,1)
    assert.ok(ex.progress(p,.8).gap)
    assert.equal(ex.progress(p,39.159).frames,39)
    assert.equal(ex.progress(p,39.16).complete,true)
    assert.equal(ex.progress(p,100).frames,40)
    assert.equal(ex.elapsed({...p,count:1}),.004)
})
test('Tripod test avoids more than two pixels drift at default and warns about longer exposures',()=>{
    const t=sample.targets[0], k=sample.cameras[0],p=ex.defaults(0,1,k,t)
    assert.ok(ex.scale(k)>1.9 && ex.scale(k)<2)
    assert.ok(p.seconds<=ex.limit(k,t.dec))
    assert.match(ex.recipeWarning({...p,seconds:1},k,t,9999),/drift/)
    assert.match(ex.recipeWarning(p,k,t,1),/exceeds/)
})
test('Multi-target sequence never overlaps, repeats targets or runs outside the chosen night',()=>{
    for(const ticks of [4,6,9,12]){
        const slots=plan.sequence(sample.targets,{width:3.2,height:2.1},ticks,21,52)
        assert.equal(new Set(slots.map(x=>x.index)).size,slots.length)
        for(const [i,w] of slots.entries()) {
            assert.ok(w.start>=21 && w.end<=52)
            assert.equal(w.end-w.start,ticks)
            assert.ok(sample.targets[w.index].samples.slice(w.start,w.end).every(plan.valid))
            if(i)assert.ok(w.start>=slots[i-1].end+2)
        }
        if(ticks===6)assert.equal(slots.length,3)
    }
    assert.equal(plan.sequence(sample.targets,{width:3.2,height:2.1},6,52,72).length,0)
})
test('Exclude past samples, distinguish uncertain weather and preserve calculated local times',()=>{
    const sample={alt:42,horizon:0,dark:true,cloud:12,separation:54,moonUp:true}
    const rows=[{...sample,past:true},{...sample,horizon:60},{...sample,label:"20:55"},{...sample,cloud:85,label:"21:00"}]
    assert.equal(plan.best(rows).start,2)
    assert.equal(plan.best(rows).end,3)
    assert.match(plan.describe(rows,2,3).reason,/20:55.*21:00/)
    rows[2].cloud=null
    assert.equal(plan.best(rows).end,0)
    assert.equal(plan.describe(rows,2,3).cloud,null)
    assert.equal(plan.describe(rows,2,3).good,false)
    assert.equal(plan.best(rows,true).start,2)
    assert.equal(plan.sequence(rows.map((_,i)=>({samples:rows,extent:.4})),{width:3,height:2},1,0,3).length,0)
})
