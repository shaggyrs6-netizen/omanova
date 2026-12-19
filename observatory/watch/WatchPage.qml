import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../qml/Omanova" as App
import "../orbit" as Orbit
import "Watch.js" as W

Item {
    id: page
    property var dataSet:null
    required property bool live
    required property var skyModel
    required property var context
    property bool realTime:false
    property double wall:Date.now()
    property double lastTick:Date.now()
    property double restoreAt:0
    property int restoreId:0
    readonly property real offset:dataSet&&live?(wall-dataSet.startMs)/1000:0
    readonly property bool inRange:live&&dataSet!==null&&offset>=0&&offset<=dataSet.duration
    readonly property string siteLabel:live?(dataSet?.siteName??""):"Nashville"
    readonly property string clockLabel:live?(realTime?"NOW":"PLAN"):"REPLAY"
    function stamp(t){
        if(!live)return W.clock(t,true)
        const local=dataSet?.stamps[Math.floor(t/60)]
        return local?local[0]+":"+String(Math.floor(t)%60).padStart(2,"0"):"—"
    }
    function zone(t){return live?(dataSet?.stamps[Math.floor(t/60)]?.[1]??""):"CST"}
    function day(t){return live?(dataSet?.stamps[Math.floor(t/60)]?.[2]??""):"19–20 Dec 2026"}
    function absolute(r){return live?dataSet.startMs+r.start*1000:r.start}
    function resetData(){
        if(dataSet){restoreAt=dataSet.startMs+seconds*1000;restoreId=picked?.id??0}
        showDesk=false;playing=false;rotating=false
        picked=null;dataSet=null;previousId=0
    }
    function accept(d){
        const old=picked?.id??restoreId
        const at=dataSet?dataSet.startMs+seconds*1000:restoreAt
        wall=Date.now()
        dataSet=d
        pinned=pinned.filter(id=>!!byId[id])
        const best=W.candidates(d.passes,0,"",0,3)[0]??d.passes[0]??byId[25544]??d.objects[0]
        if(old&&byId[old]&&at>=d.startMs&&at<=d.startMs+d.duration*1000){
            seconds=realTime&&inRange?offset:(at-d.startMs)/1000
            selectIdAfterRefresh(old)
        }else{
            mode=0;filter=0;search.clear()
            choose(best)
            if(inRange&&(!best.points||best.start<=offset))goNow()
        }
        restoreAt=0;restoreId=0
        alerts=alerts.filter(a=>d.passes.some(r=>r.id===a.id&&absolute(r)===a.at&&W.bright(r,3,null)))
    }
    function selectIdAfterRefresh(id){
        const list=all.filter(r=>r.id===id)
        picked=list.sort((a,b)=>Math.abs(a.peak-seconds)-Math.abs(b.peak-seconds))[0]??byId[id]
    }
    function goNow(){
        if(!inRange)return
        playing=false;realTime=true;seek(offset)
    }
    function stepNight(){
        if(!context.current)return
        const date=new Date(context.dataSet.night+"T12:00:00Z")
        date.setUTCDate(date.getUTCDate()+1)
        context.select(context.source,date.toISOString().slice(0,10))
    }
    function tick(){
        wall=Date.now()
        if(!dataSet||!feed.needed)return
        const dt=wall-Date.parse(dataSet.generated)
        const weatherAge=wall-Date.parse(dataSet.weatherFetched)
        if(dt<0||dt>900000||offset>dataSet.duration||(dataSet.weatherFetched&&(weatherAge>=21600000||weatherAge<0))){
            resetData();feed.refresh();return
        }
        if(realTime&&inRange)seek(offset)
        if(picked?.points&&picked.end<offset&&!realTime){
            const next=all.find(r=>r.id===picked.id&&r.end>=offset)
            choose(next??current)
            if(!next&&inRange)goNow()
        }
        for(const a of alerts){
            const r=all.find(p=>p.id===a.id&&absolute(p)===a.at)
            if(!r||!W.liveDue(a,wall,lastTick,r)||sent.includes(a.at+"-"+a.id))continue
            sent=sent.concat(a.at+"-"+a.id)
            const msg=r.name+" · "+stamp(r.start)+" "+zone(r.start)+" · Look "+W.bearing(r.points[0])
            say("15 MIN   /   "+msg)
            if(desktopAlerts&&!notify.running){
                notify.command=["notify-send","--app-name=OMANOVA","--expire-time=8000","Orbital Watch · 15 minutes",msg]
                notify.running=true
            }
        }
        lastTick=wall
    }
    LiveFeed {id:feed;watch:page}
    Timer {interval:1000;repeat:true;running:page.live&&feed.needed;onTriggered:page.tick()}

    property var picked:null
    property int mode:0
    property int filter:0
    property real seconds:3770
    property real spin:0
    property bool playing:false
    property bool rotating:false
    property bool following:false
    property bool showDesk:false
    property int angleFilter:-1
    readonly property real facing:following?marker[0]:(dataSet?.site.lon??0)+spin
    LazyLoader {
        active:page.showDesk
        DesktopWatch {watch:page}
    }
    property int speed:1
    property var pinned:live?[]:[23088,2802]
    property int previousId:0
    property bool desktopAlerts:false
    Process {
        id:notify
        onExited:(code,status)=>{if(code!==0)page.say("Desktop delivery unavailable · reminders still work here")}
    }
    property var alerts:[]
    property var sent:[]
    property string notice:""
    readonly property bool narrow:width<820
    readonly property var accent:App.Palette.accent
    readonly property var amber:App.Palette.warning
    readonly property int cutoff:Math.ceil(offset/10)*10
    readonly property var all:live?(dataSet?.passes??[]).filter(p=>p.end>=cutoff):(dataSet?.passes??[])
    readonly property var objects:dataSet?.objects??[]
    readonly property var byId:objects.reduce((m,o)=>{m[o.id]=o;return m},{})
    readonly property var closePairs:W.pairs(all)
    readonly property var catalog:objects.map(o=>all.find(p=>p.id===o.id)??o).sort((a,b)=>a.name.localeCompare(b.name))
    readonly property var matches:W.candidates(mode===2?closePairs:mode===4?catalog:mode===5?catalog.filter(o=>dataSet?.saved.includes(o.id)):all,mode,search.text,mode===1?Math.floor(seconds):0,filter===0?null:filter===1?3:1)
    readonly property var rows:mode===1&&angleFilter!==-1?matches.filter(r=>Math.round((W.point(r,seconds)?.[0]??-90)/45)%8===angleFilter):matches
    readonly property var current:picked?byId[picked.id]:null
    readonly property var marker:current?W.ground(current,seconds):[0,0,0]
    readonly property var here:W.point(picked,seconds)
    readonly property string visibility:!here?"Outside window":here[4]==null?"Cloud unknown":here[4]>30?"Cloud risk":here[2]==null?"Brightness unknown":here[2]>3?"Faint estimate":"Bright candidate"
    readonly property var layers:current?pinned.concat(picked.other?.id,previousId||undefined).filter((v,i,a)=>a.indexOf(v)===i).filter(n=>n&&n!==current.id).map(n=>byId[n]).filter(Boolean).concat(current):[]
    readonly property string key:picked?picked.id+"-"+picked.start:""
    readonly property var remind:alerts.find(r=>live?(picked?.points&&r.id===picked.id&&r.at===absolute(picked)):r.id+"-"+r.start===key)
    function say(message){notice=message;clearNotice.restart()}
    function choose(row,jump=true){
        if(!row||!dataSet)return
        previousId=0
        picked=row
        if(jump){
            realTime=false;playing=false;rotating=false;following=false
            if(row.points){seconds=row.near??row.peak;spin=0;if(live&&inRange&&seconds<offset&&offset<=row.end)goNow()}
            else following=true
        }
    }
    function setLimit(i){
        filter=i
        Qt.callLater(()=>{
            list.positionViewAtBeginning()
            if(rows.length&&!rows.includes(picked))choose(rows[0],mode!==1)
        })
    }
    function switchMode(i){
        mode=i;search.clear();filter=0;angleFilter=-1;if(live&&i===1)goNow()
        Qt.callLater(()=>{list.positionViewAtBeginning();choose(rows[0],i!==1)})
    }
    function selectId(n){
        if(n===current?.id)return
        const retain=previousId===n?current?.id:(previousId||current?.id)
        const candidates=all.filter(r=>r.id===n)
        const near=candidates.sort((a,b)=>Math.abs(a.peak-seconds)-Math.abs(b.peak-seconds))[0]
        choose(candidates.find(r=>W.point(r,seconds))??near??byId[n],false)
        previousId=retain
    }
    function pin(n){
        if(pinned.includes(n)){pinned=pinned.filter(x=>x!==n);if(previousId===n)previousId=0}
        else if(pinned.length<4)pinned=pinned.concat(n)
        else say("Four paths pinned. Unpin one to add another.")
    }
    function toggleAlert(){
        if(remind){alerts=alerts.filter(r=>r!==remind);say("Reminder removed");return}
        if(!W.bright(picked,3,null)||picked.other)return
        if(live){
            if(absolute(picked)<=wall+900000)return
            alerts=alerts.concat([{id:picked.id,at:absolute(picked)}])
            say("15-minute reminder armed · keep Observatory open on this night and site")
            return
        }
        alerts=alerts.concat([picked])
        sent=sent.filter(s=>s!==key)
        say("Reminder armed · press Try alert to rehearse the 15-minute warning")
    }
    function seek(t){
        seconds=Math.max(0,Math.min(dataSet.duration,t))
        if(picked&&!picked.other&&!here){
            const passing=all.find(r=>r.id===picked.id&&W.point(r,seconds))
            if(passing)picked=passing
        }
    }
    function advance(next){
        if(!live)for(const r of alerts){
            const k=r.id+"-"+r.start
            if(!sent.includes(k)&&W.reminder(r,seconds,next)){
                sent=sent.concat(k)
                if(desktopAlerts&&!notify.running){
                    notify.command=["notify-send","--app-name=OMANOVA Preview","--expire-time=8000","[Replay] "+r.name+" in 15 minutes","Nashville sample · "+W.clock(r.start,true)+" CST · Look "+W.bearing(r.points[0])]
                    notify.running=true
                }
                say("15 MIN   /   "+r.name+"   ·   "+W.clock(r.start,true)+" CST   ·   Look "+W.bearing(r.points[0]))
            }
        }
        seek(next)
        if(seconds>=dataSet.duration)playing=false
    }
    Timer {id:clearNotice;interval:7000;onTriggered:page.notice=""}
    Timer {
        running:page.visible&&(page.rotating||page.playing)
        interval:50;repeat:true
        onTriggered:{
            if(page.rotating)page.spin+=.16
            if(page.playing)page.advance(page.seconds+.05*page.speed)
        }
    }
    FileView {
        path:page.live?"":Quickshell.env("OMANOVA_WATCH_REPLAY");printErrors:false
        onLoaded:{page.dataSet=JSON.parse(text());page.choose(page.all.find(p=>p.id===48274)??page.rows[0])}
    }
    component Txt:Text {
        color:App.Palette.ink;font.pixelSize:15;textFormat:Text.PlainText
        elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
    }
    component Soft:Txt {color:App.Palette.muted;font.pixelSize:13}
    component Options:Menu {
        implicitWidth:245
        background:Rectangle {radius:8;color:App.Palette.surface;border.color:App.Palette.border}
    }
    component Option:MenuItem {
        implicitHeight:39
        contentItem:Txt {text:parent.text;color:parent.highlighted?page.accent:App.Palette.ink}
        background:Rectangle {radius:6;color:parent.highlighted?App.Palette.hover:"transparent"}
    }
    component Panel:Rectangle {color:App.Palette.surface;radius:12;border.color:App.Palette.border;clip:true}
    component Btn:App.MissionAction {implicitHeight:36;leftPadding:11;rightPadding:11}
    component Tag:Txt {font.pixelSize:12;font.letterSpacing:1.4;font.bold:true;color:page.accent}
    ColumnLayout {
        visible:!page.dataSet
        anchors.centerIn:parent;width:Math.min(parent.width-40,510)
        Txt {Layout.fillWidth:true;wrapMode:Text.Wrap;text:feed.error || page.context?.error || "Calculating passes and ground tracks…"}
        RowLayout {
            visible:!!feed.error
            Btn {text:"Retry";onClicked:feed.refresh()}
            Btn {text:"Current night";onClicked:page.context.select(page.context.source,"")}
        }
    }
    ColumnLayout {
        visible:!!page.dataSet
        anchors.fill:parent;anchors.leftMargin:14;anchors.rightMargin:14;anchors.bottomMargin:10;spacing:8
        Flow {
            Layout.fillWidth:true;spacing:6
            Layout.preferredHeight:childrenRect.height
            Repeater {
                model:page.live?["Tonight","Overhead","Pairs","Rockets","Catalogue","Saved"]:["Tonight","Overhead","Pairs","Rockets","Catalogue"]
                Btn {required property string modelData;required property int index;text:modelData;selected:page.mode===index;onClicked:page.switchMode(index)}
            }
            Btn {text:page.narrow?"?":"About";onClicked:help.showPage(0)}
            Btn {text:page.narrow?"Desk":"Mission Control";enabled:!!page.current;onClicked:page.desktop()}
        }
        GridLayout {
            Layout.fillWidth:true;Layout.fillHeight:true;columns:page.narrow?1:2;columnSpacing:12;rowSpacing:10
            Panel {
                Layout.fillHeight:!page.narrow;Layout.fillWidth:page.narrow
                Layout.preferredWidth:page.narrow?0:Math.min(414,page.width*.366)
                Layout.preferredHeight:page.narrow?(page.mode===1?224:184):0
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:12;spacing:8
                    RowLayout {
                        Layout.fillWidth:true
                        Tag {text:["BRIGHT OBJECTS","ABOVE THE SKYLINE","CLOSE ON THE SKY","ROCKET BODIES","ORBIT INDEX","SAVED OBJECTS"][page.mode]}
                        Item {Layout.fillWidth:true}
                        Soft {text:page.rows.length+(page.mode>=4?" objects":page.mode===2?" pairs":" windows")}
                    }
                    RowLayout {
                        Layout.fillWidth:true
                        TextField {
                            id:search;Layout.fillWidth:true;Layout.minimumWidth:40;implicitHeight:36
                            placeholderText:"Name or NORAD ID";Accessible.name:placeholderText
                            color:App.Palette.ink;placeholderTextColor:App.Palette.muted;font.pixelSize:14
                            background:Rectangle{color:App.Palette.field;radius:7;border.color:search.activeFocus?page.accent:App.Palette.line}
                            onTextEdited:list.positionViewAtBeginning()
                            onAccepted:page.choose(page.rows[0],page.mode!==1)
                        }
                        Btn {text:["All passes ▾","Naked eye ▾","Brightest ▾"][page.filter];selected:page.filter!==0;onClicked:limits.open()
                            Options {
                                id:limits
                                Option{text:"All · include unknown";onTriggered:page.setLimit(0)}
                                Option{text:"Naked eye · ≤ +3, low cloud";onTriggered:page.setLimit(1)}
                                Option{text:"Brightest · ≤ +1, low cloud";onTriggered:page.setLimit(2)}
                            }
                        }
                    }
                    RowLayout {
                        visible:page.mode===1
                        Layout.fillWidth:true
                        Soft {text:"Looking towards"}
                        Btn {text:page.angleFilter<0?"Any direction ▾":"N NE E SE S SW W NW".split(" ")[page.angleFilter]+" ▾";onClicked:direction.open()
                            Options {
                                id:direction
                                Repeater {
                                    model:["Any direction","N","NE","E","SE","S","SW","W","NW"]
                                    Option {required property int index;required property string modelData;text:modelData;onTriggered:{page.angleFilter=index-1;Qt.callLater(()=>page.choose(page.rows[0],false))}}
                                }
                            }
                        }
                    }
                    ListView {
                        id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:5;model:page.rows
                        ScrollBar.vertical:ScrollBar {}
                        delegate:Button {
                            id:cell
                            required property var modelData
                            readonly property var r:modelData
                            readonly property bool chosen:r.id===page.picked?.id&&r.start===page.picked?.start&&r.other?.id===page.picked?.other?.id
                            width:list.width-8;height:68
                            Accessible.name:r.name+" "+bottom.text
                            background:Rectangle{radius:8;color:cell.chosen?App.Palette.hover:cell.hovered?App.Palette.button:App.Palette.field;border.color:cell.chosen?page.accent:App.Palette.line}
                            onClicked:page.choose(r,page.mode!==1)
                            contentItem:ColumnLayout {
                                spacing:3
                                RowLayout {
                                    Txt {Layout.fillWidth:true;font.bold:true;font.pixelSize:16;text:cell.r.name;color:cell.chosen?page.accent:App.Palette.ink}
                                    Txt {color:cell.r.other?page.amber:App.Palette.ink;text:cell.r.other?cell.r.gap.toFixed(1)+"° apart":page.mode>=4?"#"+cell.r.id:page.mode===1?W.mag(W.point(cell.r,page.seconds)?.[2]):cell.r.mag==null?"—":"~"+W.mag(cell.r.mag)}
                                }
                                Soft {
                                    id:bottom;Layout.fillWidth:true
                                    text:cell.r.other?"with "+cell.r.other.name+"   ·   "+page.stamp(cell.r.near):!cell.r.points?"No eligible pass this night":page.mode===1?(W.point(cell.r,page.seconds)?W.bearing(W.point(cell.r,page.seconds)):"Outside window"):page.stamp(cell.r.start)+"   "+W.direction(cell.r.points[0][0])+" → "+W.direction(cell.r.points[cell.r.points.length-1][0])+"   ·   "+Math.round(cell.r.high)+"° up   ·   "+(cell.r.cloud==null?"Cloud ?":cell.r.cloud+"% cloud")
                                }
                            }
                        }
                        Soft {anchors.centerIn:parent;width:parent.width-12;wrapMode:Text.Wrap;visible:!list.count;text:page.live&&page.mode===0&&!page.all.length?"No more qualifying windows this night. Choose Next night or explore Catalogue.":page.mode===1?"No sunlit matches above the skyline. Drag the time slider or choose Tonight.":"No matches. Try All passes, clear the search or choose another night."}
                    }
                    Soft {visible:!page.narrow;Layout.fillWidth:true;wrapMode:Text.Wrap;text:page.mode===2?"Apparent proximity only. No docking inferred.":page.mode===3?"Sunlit hardware. Tumbling and flashes unconfirmed.":"~ Estimated magnitude at "+(page.mode===1?"cursor":"peak")+"   ·   Lower is brighter\n— Brightness unknown"}
                }
            }
            Panel {
                Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:210
                Image {anchors.fill:parent;source:"../../mission-control/assets/cosmos.png";fillMode:Image.PreserveAspectCrop;opacity:App.Palette.observingMode==="normal"?.55:0}
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:14;spacing:6
                    RowLayout {
                        Txt {Layout.fillWidth:true;Layout.minimumWidth:0;text:page.picked?.name??"Loading orbits";font.bold:true;font.pixelSize:page.narrow?18:24}
                        Btn {text:page.pinned.includes(page.picked?.id)?"Unpin":"Pin orbit";selected:page.pinned.includes(page.picked?.id);onClicked:page.pin(page.picked.id)}
                        Btn {text:page.rotating?"Stop spin":"Rotate";selected:page.rotating;onClicked:{page.following=false;page.rotating=!page.rotating}}
                        Btn {text:"Home";onClicked:{page.rotating=false;page.following=false;page.spin=0}}
                        Btn {text:"Follow";selected:page.following;onClicked:{page.rotating=false;page.following=!page.following}}
                    }
                    Item {
                        Layout.fillWidth:true;Layout.fillHeight:true;clip:true
                        Orbit.OrbitGlobe {
                            id:globe;anchors.fill:parent;overview:true;hideObserver:true
                            observer:({lon:page.facing,lat:page.following?page.marker[1]:(page.dataSet?.site.lat??36)})
                        }
                        TrackLayer {
                            id:tracks;anchors.fill:parent;home:page.dataSet?.site??({lat:0,lon:0});objects:page.layers;choice:page.current?.id??0;seconds:page.seconds
                            longitude:globe.observer.lon;latitude:globe.observer.lat;radius:globe.radius
                            accent:page.accent;secondary:page.amber
                            onPicked:n=>page.selectId(n)
                            onTurn:d=>{page.spin=page.facing-page.dataSet.site.lon+d;page.following=false;page.rotating=false}
                        }
                        Column {
                            anchors.left:parent.left;anchors.top:parent.top;spacing:5
                            Tag {text:page.mode>=4?"CATALOGUE":"GROUND TRACK"}
                            Txt {text:"#"+(page.current?.id??"")+"   ·   "+Math.round(page.marker[2])+" km"}
                            Soft {text:tracks.far?"Far side · Follow":page.visibility;color:page.here&&W.bright(page.picked,3,page.seconds)?page.accent:page.amber}
                        }
                        Column {
                            visible:parent.width>575&&parent.height>198
                            anchors.right:parent.right;anchors.top:parent.top;spacing:4
                            Tag {text:"ON GLOBE"}
                            Repeater {
                                model:page.layers
                                delegate:Button {
                                    required property var modelData
                                    height:26;width:146
                                    background:Rectangle{color:"#aa07111e";radius:5}
                                    contentItem:Soft {color:modelData.id===page.current?.id?page.accent:page.amber;text:modelData.name}
                                    onClicked:page.selectId(modelData.id)
                                }
                            }
                        }
                        SkyScope {
                            visible:page.mode===1&&parent.width>480
                            width:Math.min(parent.width*.25,174,parent.height*.52);height:width
                            anchors.bottom:parent.bottom;anchors.left:parent.left
                            rows:page.rows;seconds:page.seconds;choice:page.current?.id??0
                            onIdentified:n=>page.selectId(n)
                        }
                        Soft {anchors.left:parent.left;anchors.bottom:parent.bottom;visible:parent.height>215&&page.mode!==1;text:"◆  Site\nDrag to rotate\nSelect a path"}
                    }
                    RowLayout {
                        Layout.fillWidth:true
                        ColumnLayout {
                            Layout.fillWidth:true;spacing:4
                            Tag {text:page.picked?.other?"SKY PAIR   /   "+page.stamp(page.picked.near):page.here?"LOOK AT "+page.stamp(page.seconds):"PASS PEAK"}
                            Txt {Layout.fillWidth:true;font.bold:true;font.pixelSize:17;text:!page.picked?.points?"No eligible window":W.bearing(page.here??W.point(page.picked,page.picked.peak))}
                            Soft {Layout.fillWidth:true;text:page.picked?.other?page.picked.other.name+" · "+page.picked.gap.toFixed(1)+"° apart at closest":page.picked?.points?page.stamp(page.picked.start)+" – "+page.stamp(page.picked.end)+" "+page.zone(page.picked.end):"Ground track only"}
                        }
                        ColumnLayout {
                            visible:parent.width>452
                            Tag {text:"EST. MAG";Layout.minimumWidth:88}
                            Txt {font.pixelSize:18;text:W.mag(page.here?page.here[2]:page.picked?.mag)}
                            Soft {text:page.picked?.kind==="Communications"?"Comms":page.picked?.kind??""}
                        }
                        ColumnLayout {
                            visible:parent.width>560
                            Tag {text:"SKYLINE"}
                            Txt {font.pixelSize:18;text:page.here?page.here[3]+"°":"—"}
                            Soft {text:page.here?(page.here[4]==null?"Cloud unknown":page.here[4]+"% cloud"):(page.live?"Site horizon":"Sample site")}
                        }
                        ColumnLayout {
                            Btn {text:page.mode===2?"Rendezvous demo":page.mode===3?"Flash guide":page.remind?"Alert set ✓":"Alert · 15 min";selected:!!page.remind
                                enabled:page.mode===2||page.mode===3||!!page.remind||!!page.picked?.points&&(!page.live||page.absolute(page.picked)>page.wall+900000)&&W.bright(page.picked,3,null)&&!page.picked.other
                                onClicked:{if(page.mode===2||page.mode===3)help.showPage(page.mode);else page.toggleAlert()}}
                            Btn {visible:!page.live&&!!page.remind&&page.mode!==2;text:"Try alert";onClicked:{page.sent=page.sent.filter(k=>k!==page.key);page.seconds=page.picked.start-901;page.playing=true;page.speed=1}}
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth:true;spacing:8
            Btn {visible:page.live;text:"Now";selected:page.realTime;enabled:page.inRange;onClicked:page.goNow()}
            Btn {text:page.playing?"Pause":"Play";primary:true;onClicked:{page.realTime=false;if(page.seconds>=page.dataSet.duration)page.seconds=0;page.playing=!page.playing}}
            Btn {text:page.speed+"×";onClicked:page.speed=page.speed===1?10:page.speed===10?60:1}
            Btn {visible:!page.narrow;text:"Start";enabled:!!page.picked?.points;onClicked:{page.realTime=false;page.playing=false;page.seek(page.picked.start)}}
            Slider {
                id:slider;Layout.fillWidth:true;from:0;to:page.dataSet?.duration??50400;value:page.seconds
                Accessible.name:"Pass time";onMoved:{page.realTime=false;page.playing=false;page.seek(value)}
                background:Rectangle {
                    x:slider.leftPadding;y:slider.height/2-3;height:6;width:slider.availableWidth;radius:3;color:App.Palette.line
                    Rectangle {height:6;width:slider.visualPosition*parent.width;color:page.accent;radius:3}
                    Repeater {
                        model:page.all.filter(r=>W.bright(r,3,null))
                        Rectangle {required property var modelData;x:modelData.peak/slider.to*parent.width;y:-4;width:3;height:14;color:page.amber}
                    }
                }
            }
            Txt {text:page.stamp(page.seconds)+" "+page.zone(page.seconds);font.family:"monospace";font.bold:true}
            Btn {text:page.picked?.other?"Closest":"Peak";enabled:!!page.picked?.points;onClicked:page.choose(page.picked)}
        }
        RowLayout {
            visible:page.live
            Tag {text:page.clockLabel}
            Soft {Layout.fillWidth:true;wrapMode:Text.Wrap;text:[page.day(page.seconds),page.dataSet?.horizon,page.dataSet?.weatherFetched?"Hourly forecast":"Cloud unknown",page.dataSet?.status,page.alerts.length?page.alerts.length+" armed":"Alerts off"].filter(Boolean).join("  ·  ")}
            Btn {visible:!!page.context.requestedNight;text:"Tonight";onClicked:page.context.select(page.context.source,"")}
            Btn {text:"Next night";onClicked:page.stepNight()}
        }
        Soft {visible:!page.live;Layout.fillWidth:true;text:"REPLAY    /    Nashville    ·    19–20 Dec 2026    ·    "+(page.dataSet?.count??0)+" catalogue entries    ·    Sample skyline and clouds    ·    "+(page.desktopAlerts?"Desktop alerts enabled":"In-app alerts only")}
    }
    Rectangle {
        visible:page.notice!=="";anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:65
        width:Math.min(parent.width-12,message.implicitWidth+38);height:Math.max(52,message.implicitHeight+18);radius:10;color:App.Palette.field;border.color:page.accent
        Txt {id:message;anchors.centerIn:parent;width:parent.width-28;wrapMode:Text.Wrap;horizontalAlignment:Text.AlignHCenter;text:page.notice;color:page.accent;font.bold:true}
    }
    function desktop(){rotating=false;showDesk=true}
    Research {id:help;watch:page}
}
