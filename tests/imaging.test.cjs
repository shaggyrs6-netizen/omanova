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
