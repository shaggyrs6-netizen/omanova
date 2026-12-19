import QtQuick
import Quickshell
import Quickshell.Io
import "Exposure.js" as Expo
import "Plan.js" as Plan

Item {
    id:book
    required property var studio
    property var records:[]
    property var kits:[]
    property var pending:null
    property var shot:null
    property int device:0
    property bool sound:false
    property int selected:0
    property bool ready:false
    property bool failed:false
    property bool running:false
    property real elapsed:0
    property real anchor:0
    property int speed:1
    property int lastCheckpoint:0
    readonly property var progress:pending?Expo.progress(pending.shot,elapsed):null
    readonly property var active:records[selected]??null
    readonly property string label:shot?.mode?Expo.modes[shot.mode][0]:studio.target?.name??""
    readonly property bool available:ready && !failed
    FileView {
        id:store
        path:studio.dir+"/library.json"
        printErrors:false
        blockLoading:true
        blockWrites:true
        atomicWrites:true
        onSaveFailed:book.failed=true
    }
    Component.onCompleted:{
        const raw=store.text()
        if(raw){
            try {
                const s=JSON.parse(raw)
                if(s.schema!==1 || !Array.isArray(s.records) || !Array.isArray(s.kits))throw Error()
                records=s.records;kits=s.kits;pending=s.pending??null
                elapsed=pending?.elapsed??0
                sound=!!s.sound
            }catch(e){failed=true}
        }
        ready=true
    }
    function persist(){
        if(!available)return false
        store.setText(JSON.stringify({schema:1,records,kits,sound,pending:pending?Object.assign({},pending,{elapsed}):null}))
        return !failed
    }
    function preset(mode,mount){
        shot=Expo.defaults(mode,mount,studio.kit,studio.target)
    }
    function modify(key,value){shot=Object.assign({},shot,{[key]:value})}
    function make(){
        const s=studio
        const generic=shot.mode!==0
        return {id:Date.now(),name:label,kind:"session",target:s.target.id,camera:s.camera,kit:s.kit.name,
                angle:s.angle,grid:s.grid,survey:s.survey,outline:s.outline,frame:s.field,
                start:s.start,end:s.end,minutes:(s.end-s.start)*5,interval:generic || s.noWindow?"Practice only":s.times,
                date:s.day,site:s.site,timezone:s.nightData.timezone||"America/Chicago",siteId:s.nightData.siteId,zone:s.zone,shot:Object.assign({},shot),device,info:s.info,
                image:generic?"":s.useArt?Qt.resolvedUrl("orion-art.png").toString():"file://"+s.dir+"/"+s.target.id+".jpg",
                status:generic || s.noWindow?"Practice":s.info.good?"Planned":"Review",notes:"",photos:[],checks:[],elapsed:0,frames:0}
    }
    function archive(row){
        records=[row,...records.filter(r=>r.id!==row.id)]
        selected=0
        persist()
    }
    function amend(fields){
        if(!active)return
        const copy=records.slice()
        copy[selected]=Object.assign({},active,fields)
        records=copy
        persist()
    }
    function queue(){
        archive(make())
        studio.notice="Saved to My Sessions"
    }
    function prepare(row){
        if(row && !studio.matches(row)){studio.notice="Select the saved night and site first";return}
        if(pending && (running || elapsed>0 || pending.checks.length)){
            studio.tab=4;studio.notice="Existing run restored · finish it before starting a new one";return
        }
        pending=Object.assign({},row||make(),{id:Date.now(),checks:[],elapsed:0,frames:0,status:"Ready"})
        elapsed=0;lastCheckpoint=0;speed=1;persist();studio.tab=4
    }
    function check(index){
        let list=pending.checks.slice()
        if(list.includes(index))list=list.filter(v=>v!==index)
        else list.push(index)
        pending=Object.assign({},pending,{checks:list})
        persist()
    }
    function play(){
        if(!pending||progress.complete)return
        anchor=Date.now()-elapsed*1000/speed
        running=true
        persist()
    }
    function sync(){
        if(!running)return
        elapsed=Math.min(Expo.elapsed(pending.shot),Math.max(elapsed,(Date.now()-anchor)*speed/1000))
        if(progress.complete){
            running=false
            persist()
            if(sound && !tone.running)tone.running=true
        }else if(Math.floor(elapsed/5)!==lastCheckpoint){
            lastCheckpoint=Math.floor(elapsed/5);persist()
        }
    }
    function pause(){sync();running=false;persist()}
    function finish(){
        if(!pending)return
        pause()
        const row=Object.assign({},pending,{elapsed,frames:progress.frames,status:progress.complete?"Completed":"Ended early"})
        pending=null;elapsed=0
        archive(row)
        studio.tab=5
        studio.notice="Practice run added to My Sessions"
    }
    Timer {interval:200;repeat:true;running:book.running;onTriggered:book.sync()}
    Process { id:tone;command:["pw-play","/usr/share/sounds/freedesktop/stereo/complete.oga"]
        environment:({XDG_RUNTIME_DIR:Quickshell.env("OMANOVA_IMAGING_AUDIO")})
        onExited:code=>{if(code)studio.notice="Completion sound unavailable"}
    }
}
