// Seconds are relative to 16:30 CST in this fixed Nashville replay.
function clock(t, seconds) {
    const n=Math.floor(t+59400)%86400
    const pad=x=>String(Math.floor(x)).padStart(2,"0")
    return pad(n/3600)+":"+pad(n%3600/60)+(seconds?":"+pad(n%60):"")
}
function direction(a) {return "N NE E SE S SW W NW".split(" ")[Math.round(a/45)%8]}
function bearing(p){return direction(p[0])+" "+Math.round(p[0])+"°  ·  "+Math.round(p[1])+"° up"}
function mag(m){return m==null?"Unknown":(m>0?"+":"")+m.toFixed(1)}
function point(row,t) {
    if(!row?.points || !Number.isFinite(t) || t<row.start || t>row.end)return null
    return row.points[Math.round((t-row.start)/10)]
}
function ground(obj,t){
    const v=t/60+50, i=Math.floor(v), f=v-i
    const a=obj.track[i], b=obj.track[i+1]
    return [a[0]+((b[0]-a[0]+540)%360-180)*f,a[1]+(b[1]-a[1])*f,a[2]+(b[2]-a[2])*f]
}
function distance(a,b){
    const d=Math.PI/180
    const s=Math.sin((a[1]-b[1])*d/2)**2+Math.cos(a[1]*d)*Math.cos(b[1]*d)*Math.sin((a[0]-b[0])*d/2)**2
    return 2*Math.asin(Math.sqrt(Math.min(1,s)))/d
}
function pairs(rows){
    let out=[]
    for(let i=0;i<rows.length;i++){
        const a=rows[i]
        for(let j=i+1;j<rows.length && rows[j].start<=a.end;j++){
            const b=rows[j]
            if(a.id===b.id)continue
            let gap=181, near=0
            for(let t=b.start;t<=Math.min(a.end,b.end);t+=10){
                const sep=distance(point(a,t),point(b,t))
                if(sep<gap){gap=sep;near=t}
            }
            if(gap<=20)out.push(Object.assign({},a,{other:b,near,gap}))
        }
    }
    return out.sort((a,b)=>a.gap-b.gap)
}
function bright(row,limit,t){
    const pt=t==null?null:point(row,t)
    const m=pt?pt[2]:row.mag, cloud=pt?pt[4]:row.cloud
    return m!=null && m<=limit && cloud!=null && cloud<=30
}
function candidates(rows,mode,query,t,limit){
    const q=query.toLowerCase().trim()
    const list=rows.filter(r=>{
        if(q&&!(r.name+" "+r.id+" "+r.kind+" "+(r.other?.name||"")).toLowerCase().includes(q))return false
        if(mode===1&&!point(r,t))return false
        if(mode===3&&r.kind!=="Rocket body")return false
        if(limit!==null&&(!bright(r,limit,r.other?r.near:mode===1?t:null)|| (r.other&&!bright(r.other,limit,r.near))))return false
        return true
    })
    if(mode===0||mode===1)list.sort((a,b)=>{
        const score=r=> (mode===1?point(r,t)[2]:r.mag)??99
        return score(a)-score(b)||a.start-b.start
    })
    return list
}
function reminder(row,from,to){
    return row && !row.other && !row.demo && bright(row,3,null) && from<row.start-900 && to>=row.start-900 && to<row.start
}

// Live reminders use UTC wall time only. Never backfill a missed alarm after sleep.
function liveDue(armed,now,last,row){
    const due=armed.at-900000
    return last<due && now>=due && now-due<30000 && armed.id===row.id && bright(row,3,null)
}
