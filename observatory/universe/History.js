function unique(values) {return Array.from(new Set(values))}
function match(text,items){
    const norm=s=>s.trim().toLowerCase().replace(/^m\s+([0-9])/,"m$1")
    const term=norm(text), key=term.split(" · ")[0]
    const exact=items.find(t=>norm(t.key)===key)
    if(exact)return exact
    const names=items.filter(t=>norm(t.name)===term)
    return names.length===1?names[0]:null
}
function history(entries,items){
    const lookup=new Map(items.map(t=>[t.key,t]))
    const first=new Map()
    return entries.slice().sort((a,b)=>Date.parse(a.observed)-Date.parse(b.observed)).map(e=>{
        const target=lookup.get(e.target)||match(e.seen,items)
        const key=target?.key||e.seen.trim().toLowerCase()
        const fresh=!first.has(key)
        first.set(key,true)
        return Object.assign({},e,{key,first:fresh,title:target?.name||e.seen,art:target?.art??-1,
            group:target?.group||"Other",kind:target?.kind||"",date:e.observed.slice(0,10)})
    }).reverse()
}
function scope(log,place,year){
    return log.filter(e=>(!place||place===e.place)&&(!year||e.date.slice(0,4)===year))
}
function summary(rows){
    const objects=[], keys=new Set()
    for(const e of rows)if(!keys.has(e.key)){keys.add(e.key);objects.push(e)}
    return {objects,nights:unique(rows.map(e=>e.date)).length,sites:unique(rows.map(e=>e.place))}
}
function awards(rows,photos={}){
    const ordered=rows.slice().reverse()
    const rules=[
        ["First Light","Record your first observation",1,e=>e.id],
        ["Station Spotter","Spot both ISS and Tiangong",2,e=>["ISS","Tiangong"].includes(e.key)&&e.key],
        ["Galaxy Hunter","Observe five different galaxies",5,e=>e.kind==="Galaxy"&&e.key],
        ["Red Planet","Observe Mars",1,e=>e.key==="Mars"],
        ["Messier Explorer","Record 25 Messier objects",25,e=>e.group==="Messier"&&e.key],
        ["Moonwalker","Record all eight lunar phases",8,e=>e.group==="Lunar phases"&&e.key],
        ["Dark Sky Traveller","Observe from five places",5,e=>e.place],
        ["Cosmic Photographer","Attach an observing photo",1,e=>!!photos[e.id]],
        ["Four Seasons","Observe in all four seasons",4,e=>String(Math.floor(Number(e.date.slice(5,7))%12/3))],
        ["Century Club","Record 100 unique objects",100,e=>e.key],
        ["Ring Watcher","Observe Saturn",1,e=>e.key==="Saturn"],
        ["Comet Chaser","Record a comet",1,e=>e.key==="Comet"]]
    return rules.map(([name,rule,goal,measure],id)=>{
        let values=new Set(),earned=null
        for(const e of ordered){
            const k=measure(e)
            if(k)values.add(k)
            if(!earned&&values.size===goal)earned=e
        }
        return {id,name,rule,goal,count:values.size,earned}
    })
}

function records(data){
    if(data.schema!==1||!Array.isArray(data.entries))throw Error("Unknown journal format")
    return data.entries.filter(e=>e&&typeof e.id==="string"&&typeof e.seen==="string"&&e.seen.trim()
        &&typeof e.observed==="string"&&Number.isFinite(Date.parse(e.observed))&&typeof e.place==="string"
        &&!/^Field (trial|Mode) · Missed/.test(e.notes||""))
}
function mappable(profiles){
    return profiles.filter(p=>p&&typeof p.name==="string"&&p.name.trim()
        &&Number.isFinite(p.lon)&&Math.abs(p.lon)<=180&&Number.isFinite(p.lat)&&Math.abs(p.lat)<=90)
        .map(p=>({name:p.name,x:(p.lon+180)/360,y:(90-p.lat)/180}))
}
