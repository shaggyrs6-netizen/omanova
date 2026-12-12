import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../qml/Omanova" as App

FocusScope {
    id: view
    required property var context
    signal leave()
    signal fieldChangedByUser(bool on)
    signal picksAdded()
    readonly property bool sampleMode: context.skyModel.fixture
    property double clock: Date.now()
    readonly property bool stale: !sampleMode && !!session &&
        (!(clock >= Date.parse(session.created) && clock-Date.parse(session.created)<7200000)
         || context.skyModel.snapshotStale)
    readonly property bool cloudCurrent: sampleMode || (context.skyModel.data?.settings?.weather === true &&
        clock>=Date.parse(session?.fetched) && clock-Date.parse(session?.fetched)<21600000)
    function usable(row) {
        if (sampleMode) return true
        if (!row || stale || Date.parse(row.until)<=clock) return false
        if (row.kind!=="station") return true
        return !context.skyModel.plannerStale && context.skyModel.plannedEvents.some(e=>
            e.id===row.item.event.id && e.recommended && e.visibility==="possible")
    }
    readonly property bool validStop: !!stop && usable(stop)
    readonly property bool waiting: !sampleMode && !!stop && clock<Date.parse(stop.at)
    readonly property var available: ids.filter(i=>usable(rows[i]) && !outcomes[i])
    property bool field: false
    property var session: null
    property int current: 0
    property var excluded: []
    property var outcomes: ({})
    property string duration: "60"
    property string gear: "eye"
    property string sky: "unknown"
    property string notice: ""
    property string verb: ""
    property string pending: ""
    property string outcome: ""
    property bool complete: false
    property double elapsed: 0
    property bool paused: false
    onFieldChanged: Qt.callLater(()=>plot.requestPaint())
    property bool voice: false
    readonly property bool small: width<860
    readonly property var rows: session?.rows || []
    readonly property var stop: rows[current] ?? null
    readonly property var ids: rows.map((s,i)=>i).filter(i=>!excluded.includes(i))
    readonly property int nextIndex: available.find(i=>i>current) ?? -1
    readonly property var next: rows[nextIndex] ?? null
    readonly property color ink: field?"#ff8978":App.Palette.ink
    readonly property color muted: field?"#fa6459":App.Palette.muted
    readonly property color accent: field?"#ff9b80":App.Palette.accent
    readonly property color surface: field?"#130201":App.Palette.surface
    readonly property color edge: field?"#c14035":App.Palette.border
    readonly property color base: field?"#050000":App.Palette.background
    readonly property bool busy: task.running || !!pending
    readonly property string key: context.contextKey
    onKeyChanged: if (session) { endField();session=null;notice="Night or location changed. Build a new plan." }
    function submit(action) {
        if(busy||!key)return
        verb=action
        const args={action,source:context.source,night:context.dataSet.night,duration,gear,sky,
            start:fromTime.text,finish:toTime.text,token:session?.token,ids:action==="log"?[current]:ids,
            outcome,note:notes.text}
        if(action==="plan"){ session=null;excluded=[];current=0;outcomes={};complete=false }
        notice=action==="plan"?"Checking the skyline, Moon and forecast…":"Saving locally…"
        pending=JSON.stringify(args)+"\n"
        task.sentKey=key
        task.stdinEnabled=true
        task.running=true
    }
    function invalidate(){session=null;notice="Choose Build plan to update the itinerary."}
    function toggle(i){excluded=excluded.includes(i)?excluded.filter(x=>x!==i):excluded.concat(i)}
    function startField(){
        if(!available.length||busy)return
        notice="";scroll.contentItem.contentY=0;field=true;complete=false;fieldChangedByUser(true);selectStop(available[0])
    }
    function endField(){
        if(!field)return
        voice=false;scroll.contentItem.contentY=0;field=false;complete=false;fieldChangedByUser(false)
    }
    function compassName(direction) {
        return ({"N":"north","NNE":"north north east","NE":"north east","ENE":"east north east",
            "E":"east","ESE":"east south east","SE":"south east","SSE":"south south east",
            "S":"south","SSW":"south south west","SW":"south west","WSW":"west south west",
            "W":"west","WNW":"west north west","NW":"north west","NNW":"north north west"})[direction]
    }
    function speak(){
        if(!validStop||waiting||!voice||!field||complete||!speaker.item)return
        speaker.item.readout(stop.name+", "+compassName(stop.direction)+", "+Math.round(stop.el)+" degrees up.")
    }
    function selectStop(i){
        if(i<0){complete=true;voice=false;scroll.contentItem.contentY=0;return}
        current=i;elapsed=0;paused=false;notes.text="";speak()
    }
    function record(result){outcome=result;submit("log")}
    function countdown(t){
        const s=Math.ceil((Date.parse(t)-(sampleMode?Date.parse(stop.at)+1000*elapsed:clock))/1000)
        if (s<=0) return "now"
        if (s>=86400) return Math.floor(s/86400)+"d "+Math.floor(s%86400/3600)+"h"
        if (s>=3600) return Math.floor(s/3600)+"h "+Math.floor(s%3600/60)+"m"
        return Math.floor(s/60)+"m "+String(s%60).padStart(2,"0")+"s"
    }
    Timer {interval:1000;repeat:true;running:view.sampleMode&&view.field&&!view.complete&&!view.paused;onTriggered:view.elapsed+=10}
    Timer {
        interval:1000;repeat:true;running:!view.sampleMode
        onTriggered: {
            const before=view.waiting
            view.clock=Date.now()
            if(before&&!view.waiting)view.speak()
        }
    }
    Loader {
        id:speaker
        active:view.voice
        source:"Speech.qml"
        onLoaded:Qt.callLater(view.speak)
        onStatusChanged:if(status===Loader.Error){view.notice="Local speech is unavailable.";view.voice=false}
    }
    Connections {
        target:speaker.item
        ignoreUnknownSignals:true
        function onUnavailable(){view.notice="No usable local speech engine.";view.voice=false}
    }
    Process {
        id:task
        property string sentKey
        command:[Quickshell.env("OMANOVA_FIELD_RUNTIME")+"/.venv/bin/python","-B",Quickshell.env("OMANOVA_FIELD_RUNTIME")+"/observatory/my_night/itinerary.py"]
        environment:({OPENBLAS_NUM_THREADS:"1"})
        onStarted:{write(view.pending);view.pending="";stdinEnabled=false}
        stdout:StdioCollector {id:output}
        onExited:code=>{
            view.pending=""
            if(sentKey!==view.key){view.notice="Night changed. Build a new plan.";return}
            try {
                const data=JSON.parse(output.text)
                if(data.error||code){view.notice=data.error||"Session unavailable.";return}
                if(view.verb==="plan"){
                    view.session=data
                    view.notice=data.rows.length?"":"No suitable stops. Try a longer session or change Night & location in My Night."
                }else{
                    view.notice=data.message
                    if(view.verb==="add")view.picksAdded()
                    if(view.verb==="log"){
                        view.outcomes=Object.assign({},view.outcomes,{[view.current]:view.outcome})
                        view.selectStop(view.nextIndex)
                    }
                }
            }catch(e){view.notice="Could not read the session. Try again."}
        }
    }
    Component.onCompleted: {
        forceActiveFocus()
        const saved=context.skyModel.equipmentProfile
        if(!sampleMode && saved){
            gear=saved.gear?.[0]||"eye"
            sky=saved.sky||"unknown"
        }
        Qt.callLater(()=>submit("plan"))
    }
    Shortcut {sequence:"Escape";enabled:!view.busy;onActivated:if(view.field)view.endField();else view.leave()}
    Rectangle {anchors.fill:parent;color:view.base}
    MouseArea {anchors.fill:parent;onWheel:w=>w.accepted=true}
    component Copy: Text {
        color:view.ink;font.pixelSize:15;textFormat:Text.PlainText;wrapMode:Text.WordWrap;Layout.fillWidth:true
    }
    component Cap: Copy {font.bold:true;font.letterSpacing:1.4;font.pixelSize:12;color:view.accent}
    component B: Button {
        id:b
        property bool active:false
        implicitHeight:view.field?54:42
        leftPadding:13;rightPadding:13
        focusPolicy:Qt.StrongFocus
        background:Rectangle {radius:9;color:b.active&&b.enabled?view.accent:b.hovered?view.edge:view.surface
            border.width:b.visualFocus?3:1;border.color:b.visualFocus?view.ink:b.active?view.accent:view.edge}
        contentItem:Text {text:b.text;color:!b.enabled?view.muted:b.active?view.base:view.ink
            font.pixelSize:view.field?17:14;font.bold:true;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
    }
    component ClockField:TextField {
        width:85;implicitHeight:42;color:view.ink;font.pixelSize:16;maximumLength:5
        onTextEdited:view.invalidate()
        background:Rectangle{radius:6;color:view.surface;border.color:parent.activeFocus?view.accent:view.edge}
    }
    ScrollView {
        id:scroll
        anchors.fill:parent;clip:true;contentWidth:availableWidth
        ColumnLayout {
            width:scroll.availableWidth;spacing:12
            ColumnLayout {
                Layout.fillWidth:true;Layout.margins:20;spacing:12
                RowLayout {
                    Layout.fillWidth:true
                    Image {
                        visible:!view.field && App.Palette.observingMode==="normal" && view.width>600
                        source:"../../assets/omanova-logo.svg"
                        Layout.preferredWidth:52;Layout.preferredHeight:46
                        Layout.rightMargin:10;fillMode:Image.PreserveAspectFit
                    }
                    ColumnLayout {
                        spacing:4
                        Cap {text:view.field?(view.sampleMode?"FIELD MODE   /   SAMPLE CLOCK ×10":"FIELD MODE   /   REAL TIME"):(view.sampleMode?"OMANOVA   /   SAMPLE NIGHT":"OMANOVA   /   OBSERVING SESSION")}
                        Copy {text:view.field?(view.complete?"Session complete":"Stop "+(view.ids.indexOf(view.current)+1)+" of "+view.ids.length):"Plan My Night";font.pixelSize:28;font.bold:true}
                    }
                    B {text:view.field?"Back to plan":"My Night";enabled:!view.busy;onClicked:if(view.field)view.endField();else view.leave()}
                }
                Copy {color:view.muted;text:[view.session?.place||view.context.dataSet?.placeName,view.context.dataSet?.night,view.context.dataSet?.zone,view.session?view.session.start+" – "+view.session.finish:""].filter(Boolean).join("   ·   ")}
                Flow {
                    visible:!view.field;Layout.fillWidth:true;spacing:6
                    Repeater {
                        model:["15","30","60","120","night","custom"]
                        B {required property string modelData
                            text:modelData==="night"?"All night":modelData==="custom"?"Custom":modelData+" min"
                            active:view.duration===modelData;enabled:!view.busy
                            onClicked:{view.duration=modelData;view.invalidate();if(modelData!=="custom")view.submit("plan")}}
                    }
                    ClockField {id:fromTime;visible:view.duration==="custom";text:"19:00";Accessible.name:"Start local HH:MM"}
                    ClockField {id:toTime;visible:view.duration==="custom";text:"21:00";Accessible.name:"End local HH:MM"}
                }
                Flow {
                    visible:!view.field;Layout.fillWidth:true;spacing:6
                    Repeater {
                        model:[["eye","Naked eye"],["binoculars","Binoculars"],["telescope","Telescope"],["camera","Camera"]]
                        B {required property var modelData;text:modelData[1];active:view.gear===modelData[0];enabled:!view.busy
                            onClicked:{view.gear=modelData[0];view.invalidate();view.submit("plan")}}
                    }
                    B {text:"Sky · "+view.sky;enabled:!view.busy;onClicked:{const modes=["unknown","dark","moderate","bright"];view.sky=modes[(modes.indexOf(view.sky)+1)%4];view.invalidate();view.submit("plan")}}
                    B {text:"Build plan";active:!view.session;enabled:!view.busy;onClicked:view.submit("plan")}
                }
                Copy {visible:!!text;text:view.notice;color:view.accent;font.bold:true}
                Copy {
                    visible:!view.sampleMode && (view.stale || (view.field && !view.validStop && !view.complete))
                    text:view.stale?"Plan expired or worker data stale. Rebuild before observing.":"Stop ended or station data changed. Skip or rebuild the plan."
                    color:view.accent;font.bold:true
                }
                Copy {visible:view.complete;text:"Recorded "+Object.keys(view.outcomes).length+" of "+view.ids.length+" stops. Skipped stops leave no log entry. Open Log from the Observatory to review your observations.";font.pixelSize:21}
                GridLayout {
                    visible:!!view.stop&&!view.complete
                    Layout.fillWidth:true;columns:view.small||view.field?1:2;columnSpacing:14;rowSpacing:12
                    Rectangle {
                        visible:!view.field
                        Layout.preferredWidth:390;Layout.fillWidth:view.small;Layout.alignment:Qt.AlignTop
                        implicitHeight:Math.min(410,view.rows.length*72+54)
                        color:view.surface;radius:10;border.color:view.edge
                        Cap {x:14;y:12;text:"ITINERARY   /   "+view.ids.length+" SELECTED"}
                        ListView {
                            id:list;anchors.fill:parent;anchors.margins:10;anchors.topMargin:40;model:view.rows;clip:true
                            ScrollBar.vertical:ScrollBar{}
                            delegate:RowLayout {
                                required property var modelData
                                required property int index
                                width:list.width-8;height:72;spacing:6
                                B {text:view.excluded.includes(index)?"+":"✓";active:!view.excluded.includes(index);enabled:!view.busy
                                    Accessible.name:(active?"Remove ":"Include ")+modelData.name;onClicked:view.toggle(index)}
                                Button {
                                    id:pick
                                    Layout.fillWidth:true;implicitHeight:66;leftPadding:10;topPadding:8
                                    Accessible.name:modelData.time+" "+modelData.name
                                    onClicked:view.current=index
                                    background:Rectangle {color:view.current===index||pick.hovered?view.base:view.surface;radius:6;border.color:pick.visualFocus||view.current===index?view.accent:view.edge}
                                    contentItem:Column {
                                        spacing:4
                                        Text {width:parent.width;elide:Text.ElideRight;text:modelData.name;font.pixelSize:16;font.bold:true;color:view.ink}
                                        Text {width:parent.width;elide:Text.ElideRight;text:modelData.time+"   ·   "+modelData.direction+" "+Math.round(modelData.el)+"°   ·   "+(view.outcomes[index]|| (!view.usable(modelData)?"Recheck":modelData.kind==="station"?"Fixed pass":!view.cloudCurrent||modelData.cloud==null?"Cloud unknown":modelData.cloud+"% cloud"));font.pixelSize:13;color:view.muted}
                                    }
                                }
                            }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth:true;Layout.minimumWidth:260;Layout.alignment:Qt.AlignTop
                        implicitHeight:detail.implicitHeight+30;radius:10;color:view.surface;border.color:view.edge
                        ColumnLayout {
                            id:detail;anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:15;spacing:8
                            Cap {text:(view.session?.gear||"")+"   /   "+(view.stop?.time||"")+" – "+(view.stop?.endTime||"")}
                            Copy {text:view.stop?.name||"";font.pixelSize:view.field?34:23;font.bold:true}
                            Copy {text:view.validStop?"Look "+view.stop.direction+"   ·   "+view.stop.az+"° bearing   ·   "+view.stop.el+"° up at "+view.stop.lookTime:"";font.pixelSize:view.field?24:17;color:view.accent}
                            Canvas {
                                id:plot
                                Layout.fillWidth:true;Layout.preferredHeight:view.field?Math.max(145,Math.min(320,view.height*0.29)):144
                                property var sample:view.validStop?view.stop:null
                                property color line:view.accent
                                onSampleChanged:requestPaint()
                                onLineChanged:requestPaint()
                                onWidthChanged:requestPaint()
                                onHeightChanged:requestPaint()
                                onPaint:{
                                    let c=getContext("2d");c.reset()
                                    if(!sample||width<100)return
                                    const left=32,w=width-44,base=height-25,h=base-14
                                    c.font="12px sans-serif";c.fillStyle=view.muted;c.textAlign="left"
                                    for(let a=0;a<=90;a+=30){
                                        let y=base-a*h/90;c.fillText(a+"°",0,y+4);c.strokeStyle=view.edge;c.beginPath();c.moveTo(left,y);c.lineTo(left+w,y);c.stroke()
                                    }
                                    c.textAlign="center"
                                    for(let i=0;i<8;i++)c.fillText(["N","NE","E","SE","S","SW","W","NW"][i],left+w*i/8,height-5)
                                    c.fillStyle=view.edge;c.beginPath();c.moveTo(left,base)
                                    let line=view.session.horizon
                                    for(let i=0;i<=72;i++)c.lineTo(left+w*i/72,base-2-Math.max(0,line[i%72])*h/90)
                                    c.lineTo(left+w,base);c.fill()
                                    let x=left+sample.az*w/360,y=base-sample.el*h/90
                                    c.strokeStyle=view.accent;c.lineWidth=2;c.beginPath();c.moveTo(x,base);c.lineTo(x,y);c.stroke()
                                    c.fillStyle=view.accent;c.beginPath();c.arc(x,y,6,0,Math.PI*2);c.fill()
                                }
                            }
                            Copy {text:view.stop?view.stop.why+(view.stop.retry?" · Try again tonight":"")+"   ·   "+(!view.cloudCurrent||view.stop.cloud==null?"Cloud unknown":view.stop.cloud+"% cloud")+"   ·   Moon "+view.stop.moon+"% "+(view.stop.moonUp?"above horizon":"below horizon"):"";color:view.muted}
                            Copy {visible:view.field&&view.validStop;text:!view.stop?"":view.waiting?"Starts in "+view.countdown(view.stop.at):(view.countdown(view.stop.limit)==="now"?"Window ended":view.stop.limitLabel+" in "+view.countdown(view.stop.limit))+"   ·   "+(view.next?"Next "+view.next.name+" in "+view.countdown(view.next.at):"Last target");font.pixelSize:18;font.bold:true}
                        }
                    }
                }
                Copy {visible:!view.field&&!!view.session;text:!view.sampleMode?"Up to 12 stops · Gaps are free time. Gear choices apply to this plan only. Rebuild after two hours or if conditions change.":"Sample skyline · Up to 12 stops. Gaps are free time. Visibility is uncertain. The log uses the simulated time.";color:view.muted}
                Flow {
                    Layout.fillWidth:true;spacing:8;visible:!view.field&&!!view.stop;enabled:!view.busy&&view.ids.length>0
                    B {text:"Add to My Night";onClicked:view.submit("add")}
                    B {text:"Save offline";onClicked:view.submit("guide")}
                    B {text:"Start Field Mode";enabled:view.available.length>0;active:true;onClicked:view.startField()}
                }
                TextField {
                    id:notes;visible:view.field&&!view.complete;Layout.fillWidth:true
                    implicitHeight:46;maximumLength:500;color:view.ink;placeholderText:"Optional observing note";placeholderTextColor:view.muted
                    background:Rectangle {radius:7;color:view.surface;border.color:parent.activeFocus?view.accent:view.edge}
                }
                Flow {
                    visible:view.field&&!view.complete;Layout.fillWidth:true;spacing:8;enabled:!view.busy
                    B {text:"I saw it";active:true;enabled:!view.outcomes[view.current]&&!view.waiting&&!view.stale;onClicked:view.record("Seen")}
                    B {text:"Couldn’t see it";enabled:!view.outcomes[view.current]&&!view.waiting&&!view.stale;onClicked:view.record("Missed")}
                    B {text:"Skip";onClicked:{view.notice="Skipped · no log entry.";view.selectStop(view.nextIndex)}}
                    B {visible:view.sampleMode;text:view.paused?"Resume":"Pause";onClicked:view.paused=!view.paused}
                    B {text:view.voice?"Mute voice":"Enable voice";active:view.voice;onClicked:view.voice=!view.voice}
                }
            }
        }
    }
}
