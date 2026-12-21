var modes=["Best overall","Naked eye","Binoculars","Telescope","Astrophotography","Smartphone","Satellites","Spaceflight"]
var names={M42:"Orion Nebula",M31:"Andromeda Galaxy",M45:"Pleiades",ISS:"ISS",Jupiter:"Jupiter",Mars:"Mars",Venus:"Venus",Moon:"Moon",Meteors:"Meteor watch",Launch:"Launch webcast",Tiangong:"Tiangong",Aurora:"Aurora watch"}
var images={ISS:0,Tiangong:0,Jupiter:1,Rain:2,M45:3,Mars:4,Venus:5,M42:9,M31:10,Moon:11,Meteors:8,Launch:0,Aurora:7}
var featured=["ISS","Jupiter","Moon","M42","M45","Mars","Venus"]
var choices=["M42","M31","M45","Jupiter","Mars","Venus","Moon","Meteors","ISS","Tiangong","Launch","Aurora"]
var priorities=[
    choices,["ISS","Venus","Moon","Meteors","Jupiter","Mars","M45","Tiangong","Aurora"],
    ["M45","M31","M42","Moon","Jupiter"],["Jupiter","Mars","Moon","M42","M31","M45","Venus"],
    ["M42","M45","M31","Jupiter","Mars","Venus","Moon","ISS"],["Moon","Venus","Jupiter","ISS","Tiangong","Mars"],
    ["ISS","Tiangong"],["Launch","ISS","Tiangong"]]
function pad(n){return ("0"+n).slice(-2)}
function time(i){let m=(1080+i*5)%1440;return pad(Math.floor(m/60))+":"+pad(m%60)}
function duration(i){return i<=0?"—":((i>=12?Math.floor(i/12)+"h ":"")+(i%12?i%12*5+"m":"")).trim()}
function span(row){return row.length?row.pass?row.pass.label:labelAt(row,row.start)+"–"+labelAt(row,row.end):"No confirmed window"}
function bestRun(flags){
    let start=0,end=0,a=0
    for(let i=0;i<flags.length;i++){
        if(!flags[i])a=i+1
        else if(i+1-a>end-start){start=a;end=i+1}
    }
    return {start,end,length:end-start}
}
function distance(a,b){
    const d=Math.PI/180
    return Math.round(7917.6*Math.asin(Math.sqrt(Math.sin((a.lat-b.lat)*d/2)**2+Math.cos(a.lat*d)*Math.cos(b.lat*d)*Math.sin((a.lon-b.lon)*d/2)**2)))
}
// Fictional intervals, in five-minute ticks after 18:00. No extrapolated orbits.
function opportunity(site,index,id,calculated,weatherOff,now){
    if(site.snapshot)return copiedOpportunity(site,index,id,weatherOff,now)
    const day=site.nights[index],d=index%7,home=site.name==="Home",lake=site.name==="Lakeside"
    const cloud=weatherOff?null:day.cloud
    const special=["ISS","Tiangong","Launch","Aurora"].includes(id)
    const slot={ISS:[0,10,12],Tiangong:[1,26,27],Launch:[3,38,46],Aurora:[0,80,92]}[id]
    const scheduled=!!slot&&index===7+slot[0]&&!calculated
    const deep=["M31","M42","M45","Meteors"].includes(id)
    const series=day.tracks[id],sample=!calculated&&index>=7&&index<14
    const clouds=[],moon=[],dark=[],alt=[],horizon=[],flags=[],geometry=[],az=[]
    const clearStart=[8,25,145,0,30,36,145][d],clearEnd=[39,35,145,lake?78:home?63:56,67,72,145][d]
    for(let i=0;i<=144;i++){
        let h=series?series[i][0]:special?0:90
        let cut=series?Math.max(deep?20:10,series[i][2]):10
        let up=day.tracks.Moon[i][0]>0
        const night=day.tracks.Sun[i][0]<(deep?-18:-6)
        if(sample&&id==="Jupiter"&&d===1)h=32+18*Math.sin(i/35)
        if(sample&&id==="M42"&&d===3){
            h=20+(i-14)*1.44-.0108*(i-14)**2
            cut=lake?20:home?28:24
            up=i<10||i>95
        }
        if(special)h=scheduled&&i>=slot[1]&&i<slot[2]?48:0
        const c=cloud==null?null:i>=clearStart&&i<clearEnd?Math.min(cloud,d===1?26:100):
             Math.min(100,Math.max(40,cloud)+Math.round(33*(1+Math.cos(i/9+d))/2))
        const eligible=special?scheduled&&h>0:night&&h>=cut
        const usable=eligible&&c!=null&&c<=30&&!(id==="Meteors"&&up)
        clouds.push(c);dark.push(night);moon.push(up);alt.push(h);horizon.push(cut);az.push(series?series[i][1]:null)
        if(i<144){flags.push(usable);geometry.push(eligible)}
    }
    const r=bestRun(flags),geo=bestRun(geometry)
    const provisional=day.confidence==="Provisional"
    const status=cloud==null?"Pending":special&&!scheduled?"Unconfirmed":id==="Launch"||id==="Aurora"?"Unconfirmed":provisional?"Provisional":
        !r.length?"Poor":d===1&&cloud>30?"Fair":r.length>=42?"Excellent":"Good"
    const moonUp=moon.slice(r.start,r.end).some(Boolean)
    const score=!r.length||["Pending","Unconfirmed"].includes(status)?0:
        (special?30:r.length)+(100-cloud)/6-(deep&&moonUp?12:0)-(provisional?24:0)
    return Object.assign(r,{id,cloud,day:day.label,date:day.date,long:day.long,title:names[id],short:id==="M42"?"Orion":id==="M31"?"Andromeda":names[id],
        image:images[id],site:site.name,status,score,moonUp,clouds,moon,alt,dark,horizon,flags,az,geo,special,scheduled,geometry,
        phase:day.moon,waxing:day.waxing,notes:day.notes,known:cloud!=null,deep})
}
function week(site,weekIndex,mode,calculated,weatherOff,now){
    if(site.snapshot)return copiedWeek(site,weekIndex,mode,weatherOff,now)
    return featured.map((key,d)=>{
        const k=weekIndex*7+d
        const list=priorities[mode].map(id=>opportunity(site,k,id,calculated,weatherOff))
        let valid=list.filter(r=>!r.special||r.scheduled)
        if(!valid.length)valid=list
        valid.sort((a,b)=>b.score-a.score)
        if(mode===7&&valid.some(r=>r.id==="Launch"))return valid.find(r=>r.id==="Launch")
        let top=valid.find(r=>r.id===key&&(!r.known||r.length))||valid[0]
        if(!top.special&&!calculated&&weekIndex===1&&d===2&&top.cloud>90)top=Object.assign({},top,{short:"Rain",image:2})
        return top
    })
}
function best(rows){
    const reliable=rows.some(r=>r.source&&r.score>0&&r.status!=="Provisional")
    let best=-1
    for(let i=0;i<rows.length;i++)if((!reliable||rows[i].status!=="Provisional")&&rows[i].score>0&&(best<0||rows[i].score>rows[best].score))best=i
    return best
}

// Compare two forecasts for the same night and site, never across locations.
function changes(before,after,plans,prefs,tomorrow){
    const messages=[]
    for(const n of after){
        const old=before.find(p=>p.date===n.date&&p.site===n.site)
        if(prefs.rare&&n.date===tomorrow){
            const note=n.notes.find(x=>x.includes("peak")||x.includes("apart"))
            if(note)messages.push(n.day+" · "+note)
        }
        if(!old||!old.known||!n.known)continue
        if(prefs.improved&&old.cloud>30&&n.cloud<=30&&n.length)
            messages.push(n.day+" · Cloud down to "+n.cloud+"% · "+n.title)
        if(prefs.changed&&plans.some(p=>p.date===n.date&&p.site===n.site&&p.start<p.end&&
            old.clouds.slice(p.start,p.end).every(v=>v!=null&&v<=30)&&n.clouds.slice(p.start,p.end).some(v=>v>30)))
            messages.push(n.day+" · Cloud now overlaps your plan")
    }
    return messages
}

// Snapshot data is always calculated, including in the weather-off rehearsal.
function when(row){
    if(!row.source||!row.length)return span(row)
    const next=row.start>=row.midnight
    const day=new Date(Date.parse(row.date+"T12:00Z")+86400000)
    return (next?["Sun","Mon","Tue","Wed","Thu","Fri","Sat"][day.getUTCDay()]+" ":"")+span(row)+
        (!next&&row.end>=row.midnight?" (+1)":"")
}
function labelAt(row,i){return row.labels ? row.labels[i] : time(i)}
function elapsed(row){
    if(row.pass)return Math.round((Date.parse(row.pass.finish)-Date.parse(row.pass.begin))/1000)+" s"
    return duration(row.length)
}
function copiedOpportunity(site,index,id,weatherOff,now){
    const day=site.nights[index], origin=Date.parse(day.origin), step=300000
    now=now||Date.now()
    const age=now-Date.parse(site.snapshot), fresh=age>=0&&age<7200000
    const weatherAge=now-Date.parse(site.fetched)
    const forecast=fresh&&!weatherOff&&site.fetched&&weatherAge>=0&&weatherAge<21600000
    const special=["ISS","Tiangong","Launch","Aurora"].includes(id)
    const deep=["M42","M31","M45","Meteors"].includes(id)
    const series=day.tracks[id], n=day.labels.length-1
    const clouds=[],moon=[],dark=[],alt=[],horizon=[],flags=[],geometry=[],az=[]
    const slots=fresh&&!site.blocked?(day.slots[id]||[]).filter(p=>Date.parse(p.begin)>=now):[]
    function at(t){return Math.floor((Date.parse(t)-origin)/step)}
    function clear(p){
        if(!forecast)return false
        for(let j=at(p.begin);j<=Math.floor((Date.parse(p.finish)-origin-1)/step);j++){
            if(day.forecast[j]==null||day.forecast[j]>30||day.dry[j]!==true)return false
        }
        return true
    }
    const launch=id==="Launch"?slots[0]:null
    const pass=launch?null:slots.find(clear)||slots[0]
    const shower=day.notes.some(s=>s.endsWith(" active")||s.endsWith(" peak date"))
    let missing=false
    for(let i=0;i<=n;i++){
        const up=day.tracks.Moon[i][0]>0
        const night=day.tracks.Sun[i][0]<(deep?-18:-6)
        const inside=pass&&i>=at(pass.begin)&&i<Math.ceil((Date.parse(pass.finish)-origin)/step)
        const h=series?series[i][0]:inside?pass.elevation:0
        const cut=series?Math.max(20,series[i][2]):0
        const c=forecast?day.forecast[i]:null
        clouds.push(c);dark.push(night);moon.push(up);alt.push(h);horizon.push(cut)
        az.push(series?series[i][1]:inside?pass.bearing:null)
        if(i===n)break
        const eligible=!site.blocked&&(special?!!inside:origin+i*step>=now&&night&&
            (series?h>cut&&day.tracks.Sun[i+1][0]<(deep?-18:-6)&&series[i+1][0]>=Math.max(20,series[i+1][2]):id==="Meteors"&&shower&&!up))
        if(eligible&&c==null)missing=true
        geometry.push(eligible)
        flags.push(eligible&&c!=null&&c<=30&&day.dry[i]===true&&(!special||clear(pass)))
    }
    const r=bestRun(flags), geo=bestRun(geometry)
    const known=!!forecast&&clouds.some((v,i)=>v!=null&&dark[i])&&!site.blocked&&(!geo.length||!!r.length||!missing)
    const slice=r.length?r:geo
    const values=clouds.filter((v,i)=>v!=null&&(slice.length?i>=slice.start&&i<slice.end:dark[i]))
    const cloud=known&&values.length?Math.round(values.reduce((a,b)=>a+b,0)/values.length):null
    const moonUp=moon.slice(slice.start,slice.end).some(Boolean)
    const status=site.blocked?"No terrain":!fresh?"Expired":special&&!pass?"Unconfirmed":
        !known||(!r.length&&missing)?"Pending":!r.length?"Poor":day.provisional||missing||pass?.provisional?"Provisional":
        deep&&moonUp&&day.moon>65?"Fair":r.length>=36&&cloud<=15?"Excellent":"Good"
    let score=0
    if(r.length){
        const heights=alt.slice(r.start,r.end)
        const clearance=heights.reduce((a,b)=>a+b,0)/heights.length
        const close=series&&series.slice(r.start,r.end).some(p=>p[3]<30)
        const glare=deep&&moonUp?day.moon*(close ? .6 : .36):0
        score=Math.max(1,(special?30:r.length)+clearance*.35+(30-cloud)*.6-glare-(status==="Provisional"?18:0))
    }
    return Object.assign(r,{id,cloud,day:day.label,date:day.date,long:day.long,title:names[id],short:names[id],
        image:images[id],site:site.name,status,score,moonUp,clouds,moon,alt,dark,horizon,flags,az,geo,special,
        scheduled:!!pass||!!launch,pass,launch,midnight:day.midnight,geometry,phase:day.moon,waxing:day.waxing,notes:fresh?day.notes:[],known,deep,
        complete:known&&!missing,source:site.source,labels:day.labels,zone:day.zone,origin:day.origin})
}
function copiedWeek(site,weekIndex,mode,weatherOff,now){
    const gear=site.gear||[]
    const candidates=priorities[mode].filter(id=>mode!==0||!["M31","M42"].includes(id)||
        gear.some(g=>["binoculars","telescope","camera"].includes(g)))
    return site.nights.slice(weekIndex*7,weekIndex*7+7).map((day,d)=>{
        const list=candidates.map(id=>copiedOpportunity(site,weekIndex*7+d,id,weatherOff,now))
        if(mode===7&&list[0].launch)return list[0]
        if(mode===4){
            const deep=list.filter(r=>r.deep&&r.score>0&&r.length>=6)
            if(deep.length)return deep.sort((a,b)=>b.score-a.score)[0]
        }
        return list.sort((a,b)=>b.score-a.score||b.geo.length-a.geo.length)[0]
    })
}
