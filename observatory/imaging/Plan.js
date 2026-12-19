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
