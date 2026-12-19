.pragma library
function stamp(tick) {
    const minutes = (1140 + tick*5) % 1440
    return String(Math.floor(minutes/60)).padStart(2,"0")+":"+String(minutes%60).padStart(2,"0")
}
function duration(a,b) {
    const m=(b-a)*5
    return (m>=60?Math.floor(m/60)+"h ":"")+(m%60 || !m ? (m%60)+"m" : "")
}
function valid(s) {
    return !!s && s.dark && s.alt > Math.max(20,s.horizon) && Number.isFinite(s.cloud) && s.cloud<=30
}
function best(samples) {
    let from=0, start=0, end=0
    for(let i=0;i<samples.length-1;i++){
        if(!valid(samples[i])) from=i+1
        else if(i+1-from>end-start) {start=from;end=i+1}
    }
    return {start,end}
}
function describe(rows,start,end) {
    const s=rows.slice(start,end)
    if (!s.length) return {peak:0,moon:0,cloud:0,good:false,reason:"No usable samples"}
    const good=s.every(valid)
    const moon=Math.min(...s.map(p=>p.separation))
    const first=rows[start-1], last=rows[end]
    let reason=[]
    if (first && first.alt<=first.horizon) reason.push("Clears trees at "+stamp(start))
    if (last && last.cloud>30) reason.push("Cloud expected after "+stamp(end))
    if (moon<35) reason.push("Moon close to target")
    if (!good) reason=["Outside the suggested window"]
    return {peak:Math.round(Math.max(...s.map(p=>p.alt))),moon:Math.round(moon),
            cloud:Math.round(Math.max(...s.map(p=>p.cloud))),good,reason:reason.join("   ·   ") || "Above the skyline throughout"}
}

// Three catalogue examples. Exhaustive search over ordered five-minute slots.
// Prefer more targets, then higher altitude, better sky and equipment fit.
function sequence(targets,field,ticks,first,last) {
    if(!Number.isInteger(ticks)||ticks<1)return []
    const windows=targets.map((t,i)=>{
        const out=[]
        for(let a=first; a+ticks<=last; ++a){
            const b=a+ticks, points=t.samples.slice(a,b)
            if(points.length!==ticks || !points.every(valid))continue
            let score=0
            for(const s of points)score+=s.alt-s.cloud-((s.moonUp && s.separation<35)?22:0)
            const tight=Math.min(field.width,field.height)<t.extent
            out.push({index:i,start:a,end:b,tight,score:score/ticks-(tight?35:0)})
        }
        return out
    })
    const cache={}
    function solve(from,mask){
        const key=from+"."+mask
        if(cache[key])return cache[key]
        let best={rows:[],score:0}
        for(let i=0;i<windows.length;i++){
            if(mask & (1<<i))continue
            for(const w of windows[i]){
                if(w.start<from)continue
                const tail=solve(w.end+2,mask|(1<<i))
                const score=w.score+tail.score
                if(1+tail.rows.length>best.rows.length || (1+tail.rows.length===best.rows.length && score>best.score))
                    best={rows:[w].concat(tail.rows),score}
            }
        }
        cache[key]=best
        return best
    }
    return solve(first,0).rows
}
