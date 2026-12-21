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
function span(row){return row.length?time(row.start)+"–"+time(row.end):"No confirmed window"}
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
function opportunity(site,index,id,calculated,weatherOff){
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
function week(site,weekIndex,mode,calculated,weatherOff){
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
    let best=-1
    for(let i=0;i<rows.length;i++)if(rows[i].score>0&&(best<0||rows[i].score>rows[best].score))best=i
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
