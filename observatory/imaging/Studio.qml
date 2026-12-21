import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../qml/Omanova" as App
import "../../qml/Omanova/Framing.js" as Optics
import "Plan.js" as Plan

Item {
    id: studio
    readonly property var studioRoot: studio
    required property bool live
    required property var context
    required property var skyModel
    readonly property string dir: Quickshell.env(live?"OMANOVA_IMAGING_STATE":"OMANOVA_IMAGING_PREVIEW")
    function surveyUrl(id) {
        return ["M31","M42","M45"].includes(id) ? Qt.resolvedUrl("survey/"+id+".jpg").toString() : ""
    }
    readonly property string zone:nightData?.zoneLabel??(live?"":"CST")
    readonly property string site:nightData?.site??(live?"":"Nashville demo")
    readonly property string day:nightData?.date??(live?"":"2026-12-19")
    readonly property int last: target ? target.samples.length-1 : 72
    readonly property string key: live && context.current ? JSON.stringify([context.contextKey,context.tripRevision,skyModel.snapshotStale,
        skyModel.data?.weather_fetched,skyModel.data?.settings?.weather,skyModel.equipmentFraming,skyModel.equipmentBase]) : ""
    property string requested:""
    property string received:""
    readonly property bool ready: !!nightData && (!live || (!!key && received===key))
    readonly property bool expiredForecast:live && !!nightData?.weatherFetched &&
        (skyModel.now-Date.parse(nightData.weatherFetched)>=21600000 || skyModel.now<Date.parse(nightData.weatherFetched))
    property string errorText:""
    property bool manual:false
    property string requestBody:""
    function matches(row) {
        return !!nightData && row?.date===day && row.siteId===nightData.siteId && row.timezone===(nightData.timezone||"America/Chicago")
    }
    function nextNight(){
        const date=new Date(day+"T12:00:00Z")
        date.setUTCDate(date.getUTCDate()+1)
        context.select(context.source,date.toISOString().slice(0,10))
    }
    property var nextWeekFrame:null
    function weekFrame(r){
        if(!Quickshell.env("OMANOVA_WEEK"))return
        if(live){
            if(!ready||day!==r.date||context.source!==r.source){nextWeekFrame=r;return}
            nextWeekFrame=null
            chooseTarget(nightData.targets.findIndex(t=>t.id===r.id))
            tab=2
            if(r.length){
                const base=Date.parse(r.origin)
                const a=target.samples.findIndex(t=>Date.parse(t.utc)===base+r.start*300000)
                const b=target.samples.findIndex(t=>Date.parse(t.utc)===base+r.end*300000)
                if(a>=0&&b>a){manual=true;start=a;end=b;notice="Window from The Week Ahead"}
            }
            return
        }
        if(!nightData){nextWeekFrame=r;return}
        const targets=nightData.targets.map(t=>{
            const v=r.frames[t.id]
            return Object.assign({},t,{samples:v.alt.map((h,i)=>({
                label:v.labels[i],alt:h,az:v.az[i],horizon:v.horizon[i],dark:v.dark[i],
                cloud:v.clouds[i],moonUp:v.moon[i],separation:v.separation[i]}))})
        })
        nightData=Object.assign({},nightData,{targets:targets,site:r.site,date:r.date,siteId:"week-"+r.site,timezone:"America/Chicago",zoneLabel:"CST"})
        chooseTarget(targets.findIndex(t=>t.id===r.id))
        if(r.length){start=r.start;end=r.end}
        tab=2
    }
    function stamp(i) {
        if(nightData?.siteId?.startsWith("week-"))return target.samples[i]?.label??"—"
        if(!live)return Plan.stamp(i)
        if(i<0)return nightData?.setupLabels[0]??"—"
        return target?.samples[i]?.label??"—"
    }
    function loadNight(){
        if(!live || !visible || !key || calculate.running)return
        requested=key
        requestBody=JSON.stringify({source:context.source,night:context.dataSet.night,stale:skyModel.snapshotStale})+"\n"
        calculate.stdinEnabled=true
        calculate.running=true
    }
    onKeyChanged:if(live){received="";errorText="";Qt.callLater(loadNight)}
    onExpiredForecastChanged:if(expiredForecast){received="";Qt.callLater(loadNight)}
    onReadyChanged:if(!ready && queuePopup.visible)queuePopup.close()
    onVisibleChanged:if(visible && live)Qt.callLater(loadNight)
    Component.onCompleted:if(live)Qt.callLater(loadNight)
    Timer {interval:60000;running:studio.live && studio.visible;repeat:true;onTriggered:studio.loadNight()}
    Process {
        id:calculate
        command:[studio.runtime+"/.venv/bin/python",studio.runtime+"/observatory/imaging/live.py"]
        environment:({"OPENBLAS_NUM_THREADS":"1","PYTHONDONTWRITEBYTECODE":"1"})
        stdout:StdioCollector{id:result}
        onStarted:{write(studio.requestBody);stdinEnabled=false}
        onExited:code=>{
            if(studio.requested!==studio.key){Qt.callLater(studio.loadNight);return}
            try{
                if(code!==0)throw Error()
                const d=JSON.parse(result.text)
                const first=!studio.nightData || studio.nightData.siteId!==d.siteId || studio.nightData.date!==d.date
                const cameraChange=JSON.stringify(studio.nightData?.cameras)!==JSON.stringify(d.cameras) || studio.nightData?.mount!==d.mount
                if(cameraChange)studio.camera=0
                studio.nightData=d
                if(first || cameraChange){
                    studio.camera=d.cameras[0].example && ledger.kits.length?d.cameras.length:0
                    let pick=0,score=-1
                    for(let i=0;i<d.targets.length;i++){
                        const w=Plan.best(d.targets[i].samples),length=w.end-w.start
                        if(length>score){score=length;pick=i}
                    }
                    if(first)studio.targetIndex=pick
                    studio.survey=true
                    ledger.preset(0,d.mount)
                }
                if(first || !studio.manual) studio.resetWindow()
                studio.received=studio.requested
                if(studio.nextWeekFrame)Qt.callLater(()=>{if(studio.nextWeekFrame)studio.weekFrame(studio.nextWeekFrame)})
                studio.errorText=""
            }catch(e){studio.received="";studio.errorText="Check your location, saved horizon, terrain cache and equipment in Settings."}
        }
    }
    readonly property string runtime: skyModel.runtime
    property var nightData: null
    property alias book:ledger
    readonly property var allKits: (nightData?.cameras??[]).concat(ledger.kits)
    StudioBook { id:ledger;studio:studioRoot }
    onCameraChanged:if(target && kit)ledger.preset(ledger.shot?.mode??0,ledger.shot?.mount??0)
    onTargetIndexChanged:if(target && kit)ledger.preset(0,ledger.shot?.mount??0)
    function selectModeTab(index) {
        if(!ready)return
        if(index===4)openField()
        else {
            if(index===3 && tab<3 && ledger.shot.mode!==0)ledger.preset(0,0)
            tab=index
        }
    }
    function openField() {
        if(!ready)return
        if(!ledger.pending){if(tab<3 && ledger.shot.mode)ledger.preset(0,0);ledger.prepare(null)}
        else tab=4
    }
    property int targetIndex: 0
    property int camera: 0
    property int tab: live?0:3
    property int angle: 15
    property bool grid: true
    property bool outline: false
    property bool survey: false
    property int start:21
    property int end:52
    property string notice: ""
    property string payload
    readonly property var target: nightData?.targets[targetIndex] ?? null
    readonly property var kit: allKits[camera] ?? null
    readonly property var field: kit?Optics.cameraField(kit.w,kit.h,kit.f):null
    readonly property var suggested: target?Plan.best(target.samples):null
    readonly property var info: target?Plan.describe(target.samples,start,end):null
    readonly property bool fits: !!field && !!target && Math.min(field.width,field.height)>=target.extent
    readonly property bool noWindow: (live || !!nightData?.siteId?.startsWith("week-")) && !manual && suggested?.end===0
    readonly property string times: noWindow?"No window":stamp(start)+" – "+stamp(end)
    readonly property string duration: noWindow?"—":Plan.duration(start,end)
    readonly property bool small: width<790
    readonly property int gap: width>=1100?18:12
    readonly property int pad: small?10:21
    readonly property int titleSize: width>1180?34:width>920?29:24
    readonly property int fs:width>=1100?17:14
    readonly property bool useArt: targetIndex===0 && !survey
    function resetWindow(){
        manual=false
        const range=suggested.end?suggested:Plan.best(target.samples,true)
        start=range.start;end=range.end||last
    }
    function chooseTarget(i){targetIndex=i;resetWindow();notice="";if(i===0 && !survey)outline=false}
    function adjust(side,t){
        manual=true
        const minWidth=Math.max(3,Math.ceil(last*68/Math.max(195,studio.width-232)))
        if(side)end=Math.min(last,Math.max(start+minWidth,t))
        else start=Math.max(0,Math.min(end-minWidth,t))
    }
    function save(kind){
        if(writer.running || !ready)return
        if(kind==="session"){if(book.shot.mode!==0)book.preset(0,book.shot.mount);book.queue()}
        payload=JSON.stringify({kind,target:target.id,camera,angle,grid,outline,survey,start,end,
            kit:kit.name,frame:field,date:day,site:site,siteId:nightData.siteId,timezone:nightData.timezone||"America/Chicago",
            interval:times,minutes:(end-start)*5,sample:!live})
        writer.running=true
    }
    function restore(saved) {
        try {
            const obj=JSON.parse(saved)
            const i=nightData.targets.findIndex(t=>t.id===obj.target)
            const match=allKits.findIndex(k=>k.name===obj.kit)
            if(i<0 || match<0 || !(obj.start>=0 && obj.start<obj.end)
                || !Number.isInteger(obj.angle) || Math.abs(obj.angle)>180) throw Error()
            chooseTarget(i);camera=match;angle=obj.angle;grid=!!obj.grid;outline=!!obj.outline;survey=!!obj.survey
            if(obj.kind==="session" && matches(obj) && obj.end<=last){manual=true;start=obj.start;end=obj.end}
            else if(obj.kind==="session"){notice="Loaded equipment · recalculated for the selected night";return true}
            notice="Restored saved "+(obj.kind==="session"?"session":"framing");return true
        } catch(e){notice="Saved setup unavailable · check your equipment"}
    }
    onTabChanged:{notice="";if(body.item)body.item.contentItem.contentY=0}
    Timer { id:timer;interval:3500;onTriggered:studio.notice="" }
    onNoticeChanged:if(notice)timer.restart()
    FileView {
        path:studio.live?"":studio.dir+"/night.json";printErrors:false
        onLoaded:{studio.nightData=JSON.parse(text());studio.resetWindow();ledger.preset(0,0);if(studio.nextWeekFrame)studio.weekFrame(studio.nextWeekFrame)}
    }
    FileView { id:frameFile;path:studio.dir+"/frame.json";printErrors:false;watchChanges:true;onFileChanged:reload() }
    FileView { id:sessionFile;path:studio.dir+"/session.json";printErrors:false;watchChanges:true;onFileChanged:reload() }
    Process {
        id:writer
        command:[studio.runtime+"/.venv/bin/python",studio.runtime+"/observatory/imaging/save.py"]
        stdinEnabled:true
        onStarted:{write(studio.payload+"\n");stdinEnabled=false}
        onExited:function(code){
            stdinEnabled=true
            if(code!==0){studio.notice="Could not save imaging data";return}
            frameFile.reload();sessionFile.reload()
            studio.notice=JSON.parse(studio.payload).kind==="session"?"Session saved locally":"Framing saved locally"
        }
    }
    component LabelText: Text {
        textFormat:Text.PlainText;color:App.Palette.ink;font.pixelSize:studio.fs
        verticalAlignment:Text.AlignVCenter
    }
    component Hint: LabelText {color:App.Palette.muted;font.pixelSize:studio.fs-1}
    component Head: LabelText {font.bold:true;font.pixelSize:studio.titleSize}
    component Panel: Rectangle {
        radius:12;color:App.Palette.themed?App.Palette.surface:"#0b1727";border.color:App.Palette.border
    }
    component Rule: Rectangle {Layout.fillWidth:true;implicitHeight:1;color:App.Palette.line}
    component Primary: App.MissionAction {
        primary:true;implicitHeight:48
        contentItem:LabelText { text:parent.text;font.bold:true;font.pixelSize:studio.fs+2;horizontalAlignment:Text.AlignHCenter;color:App.Palette.background }
    }
    component Pick: ComboBox {
        id:pick
        implicitHeight:43
        textRole:"name"
        palette.buttonText:App.Palette.ink;palette.text:App.Palette.ink
        palette.window:App.Palette.surface;palette.button:App.Palette.field
        palette.highlight:App.Palette.hover;palette.highlightedText:App.Palette.accent
        background:Rectangle {color:App.Palette.field;radius:7;border.color:pick.activeFocus?App.Palette.accent:App.Palette.border}
        contentItem:LabelText {text:pick.displayText;leftPadding:5;rightPadding:28;elide:Text.ElideRight}
        indicator:LabelText {text:"⌄";x:pick.width-25;y:6;font.pixelSize:21}
        delegate:ItemDelegate {
            required property var modelData
            width:pick.width
            contentItem:LabelText {text:modelData.name;elide:Text.ElideRight}
            background:Rectangle{color:parent.hovered?App.Palette.hover:App.Palette.surface}
        }
    }
    component Toggle: RowLayout {
        property string label
        property bool value
        signal flip()
        Layout.fillWidth:true
        LabelText {text:parent.label;Layout.fillWidth:true}
        App.StateSwitch {current:parent.value;text:"";Accessible.name:parent.label;onRequestChange:parent.flip()}
    }
    ColumnLayout {
        anchors.fill:parent;anchors.leftMargin:studio.pad;anchors.rightMargin:studio.pad;anchors.bottomMargin:12;spacing:studio.gap
        RowLayout {
            Layout.fillWidth:true;spacing:7
            Repeater {
                model:["Overview","Framing","Night Planner","Exposure","Field Mode","My Sessions"]
                App.MissionAction {
                    required property int index
                    required property string modelData
                    text:modelData+(index===4 && ledger.running?"  ●":"");selected:studio.tab===index
                    visible:studio.width>=745
                    leftPadding:studio.width<415?5:15;rightPadding:leftPadding
                    onClicked:studio.selectModeTab(index)
                }
            }
            StudioChoice {
                visible:studio.width<745
                model:["Overview","Framing","Night Planner","Exposure","Field Mode","My Sessions"]
                currentIndex:studio.tab;Layout.fillWidth:true;Accessible.name:"Imaging tab"
                onActivated:i=>studio.selectModeTab(i)
            }
            Item {Layout.fillWidth:true;visible:studio.width>=745}
            Pick {
                visible:studio.ready && studio.width>=880 && studio.tab<4 && !(studio.tab===3 && ledger.shot?.mode)
                Layout.preferredWidth:studio.width>950?234:184
                model:studio.nightData?.targets ?? [];currentIndex:studio.targetIndex
                Accessible.name:"Imaging target"
                onActivated:i=>studio.chooseTarget(i)
            }
        }
        Pick {
            visible:studio.ready && studio.width<880 && studio.tab<4 && !(studio.tab===3 && ledger.shot?.mode); Layout.fillWidth:true
            model:studio.nightData?.targets ?? [];currentIndex:studio.targetIndex
            Accessible.name:"Imaging target"
            onActivated:i=>studio.chooseTarget(i)
        }
        Hint {
            visible:!studio.ready;Layout.fillHeight:true;Layout.fillWidth:true;wrapMode:Text.Wrap
            text:studio.errorText || studio.context.error || (!studio.skyModel.data?.place && studio.context.source==="active"?"Set an observing location in Settings.":"Calculating the selected night…")
        }
        Loader {
            id:body
            Layout.fillWidth:true;Layout.fillHeight:true
            active:studio.ready && !!studio.kit && !!studio.target && !!studio.info && !!ledger.shot
            sourceComponent:Component {
                ScrollView {
                    id:viewport
                    clip:true
                    contentWidth:availableWidth
                    ScrollBar.horizontal.policy:ScrollBar.AlwaysOff
                    Loader {
                        width:viewport.availableWidth
                        height:Math.max(viewport.availableHeight,studio.tab>=3 ? (item?.implicitHeight??0) : studio.small?[962,970,858][studio.tab]:[558,587,595][studio.tab])
                        sourceComponent:[overview,framing,planner,exposure,fieldPage,history][studio.tab]
                    }
                }
            }
        }
        Hint {
            Layout.fillWidth:true;font.pixelSize:12;wrapMode:Text.Wrap
            text:ledger.failed?"Local save unavailable. Previous records preserved.":studio.notice || (studio.live?
                [studio.ready?studio.nightData?.horizon:"Updating",studio.zone,studio.kit?.example?"Example camera · add yours in Equipment":studio.kit?.name,
                studio.ready && studio.nightData?.weatherFetched && studio.target?.samples.some(p=>Number.isFinite(p.cloud))?"Cached hourly forecast":"Forecast unavailable", "Timer only · no camera control"].filter(Boolean).join("   ·   "):
                studio.site+"   ·   "+studio.day+"   ·   Simulated skyline and weather   ·   Times in CST   ·   Preview saves stay separate")
            color:studio.notice?App.Palette.accent:App.Palette.muted
        }
    }
    Component {
        id:overview
        ColumnLayout {
            spacing:studio.gap
            GridLayout {
                Layout.fillWidth:true;Layout.fillHeight:true
                columns:studio.small?1:2;columnSpacing:studio.gap;rowSpacing:studio.gap
                Panel {
                    Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:studio.small?340:300
                    RowLayout {
                        id:frameTitle
                        anchors {left:parent.left;right:parent.right;top:parent.top;leftMargin:16;rightMargin:7}
                        height:50;spacing:14
                        LabelText {text:"Camera frame";font.bold:true;font.pixelSize:studio.small?17:21}
                        Hint {text:studio.kit.name;visible:parent.width>360;Layout.maximumWidth:parent.width*.46;elide:Text.ElideRight;maximumLineCount:1}
                        Item {Layout.fillWidth:true}
                        App.MissionAction {text:"↗";Accessible.name:"Open framing";onClicked:studio.tab=1}
                    }
                    CameraView {
                        studio:studioRoot;overview:true
                        anchors {fill:parent;topMargin:frameTitle.height;leftMargin:1;rightMargin:1;bottomMargin:2}
                        TapHandler {onTapped:studioRoot.tab=1}
                    }
                }
                Panel {
                    Layout.fillWidth:studio.small;Layout.preferredWidth:Math.max(316,parent.width*.375)
                    Layout.fillHeight:true;Layout.minimumHeight:studio.small?365:330
                    ColumnLayout {
                        anchors.fill:parent;anchors.margins:studio.width>1150?22:15
                        spacing:5
                        LabelText {text:studio.live || studio.targetIndex?"SELECTED TARGET":"TONIGHT’S PICK";color:App.Palette.accent;font.bold:true;font.letterSpacing:2;font.pixelSize:13}
                        Head {text:studio.target.name; Layout.fillWidth:true; fontSizeMode:Text.HorizontalFit;minimumPixelSize:19}
                        Hint {text:studio.target.id+"   ·   "+(studio.targetIndex===0?"Emission nebula":studio.target.kind)}
                        LabelText {
                            readonly property bool ok:!studio.noWindow && studio.info.good && studio.info.moon>=35 && studio.fits
                            text:studio.noWindow?"●   No confirmed window":!studio.info.good?"●   Check conditions":!studio.fits?"●   Target may be cropped":studio.info.moon<35?"●   Moon nearby":"●   Good opportunity"
                            color:ok?App.Palette.good:App.Palette.warning
                        }
                        Rule {}
                        RowLayout {
                            Layout.fillWidth:true
                            LabelText {text:studio.times;font.bold:true;font.pixelSize:studio.titleSize*.82}
                            Item {Layout.fillWidth:true}
                            LabelText {text:studio.duration;font.pixelSize:studio.fs+2;color:App.Palette.accent}
                        }
                        Rule {}
                        RowLayout {
                            Layout.fillWidth:true
                            Repeater {
                                model:[["landscape","Peak altitude",studio.info.peak+"°"],["cloud","Cloud cover",studio.info.cloud===null?"—":studio.info.cloud+"%"],["nightlight","Moon angle",studio.info.moon+"°"]]
                                ColumnLayout {
                                    required property var modelData
                                    Layout.fillWidth:true;Layout.preferredWidth:100;spacing:4
                                    App.MissionIcon {name:modelData[0];size:30;color:App.Palette.muted;Layout.alignment:Qt.AlignHCenter}
                                    Hint {text:modelData[1];font.pixelSize:13;Layout.alignment:Qt.AlignHCenter}
                                    Head {text:modelData[2];Layout.alignment:Qt.AlignHCenter}
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth:true
                            Primary {text:studio.noWindow?"Review":"Plan session";Layout.fillWidth:true;onClicked:studio.tab=2}
                            App.MissionAction {visible:studio.noWindow;text:"Next night";onClicked:studio.nextNight()}
                        }
                    }
                }
            }
            Panel {
                Layout.fillWidth:true;Layout.preferredHeight:Math.max(174,parent.height*.292)
                LabelText {x:18;y:12;text:"Imaging window";font.pixelSize:19;font.bold:true}
                Timeline {studio:studioRoot;compact:true;anchors{fill:parent;margins:12;topMargin:42}}
                TapHandler { onTapped:studio.tab=2 }
            }
        }
    }
    Component {
        id:framing
        ColumnLayout {
            spacing:studio.gap
            Panel {
                Layout.fillWidth:true;Layout.preferredHeight:62
                RowLayout {
                    anchors.fill:parent;anchors.margins:14;spacing:12
                    App.MissionIcon {name:"stars";color:App.Palette.accent;size:26}
                    LabelText {text:studio.target.id+"   "+studio.target.name;font.bold:true;font.pixelSize:studio.fs+2;Layout.fillWidth:true;elide:Text.ElideRight}
                    Hint {text:studio.kit.name;visible:!studio.small;Layout.maximumWidth:parent.width*.36;elide:Text.ElideRight;maximumLineCount:1}
                    App.MissionAction {text:"Load saved";enabled:frameFile.loaded;onClicked:studio.restore(frameFile.text())}
                }
            }
            GridLayout {
                columns:studio.small?1:2;columnSpacing:studio.gap;rowSpacing:studio.gap
                Layout.fillHeight:true; Layout.fillWidth:true
                CameraView {
                    studio:studioRoot
                    Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:studioRoot.small?300:320
                }
                Panel {
                    Layout.preferredWidth:Math.max(281,parent.width*.273);Layout.fillWidth:studio.small
                    Layout.fillHeight:true;Layout.minimumHeight:427
                    ColumnLayout {
                        anchors.fill:parent;anchors.margins:17;spacing:5
                        Head {text:studio.target.name;Layout.fillWidth:true;font.pixelSize:studio.titleSize*.85;fontSizeMode:Text.HorizontalFit;minimumPixelSize:18}
                        Hint {text:studio.live?"Camera setup":"Sample equipment"}
                        Pick {
                            model:studio.allKits;currentIndex:studio.camera;Layout.fillWidth:true
                            Accessible.name:"Camera setup"
                            onActivated:i=>studio.camera=i
                        }
                        Rule {}
                        RowLayout {
                            LabelText {text:"Rotation";Layout.fillWidth:true}
                            LabelText {text:(studio.angle>0?"+":"")+studio.angle+"°";font.bold:true;color:App.Palette.accent}
                        }
                        Slider {
                            id:rotationControl
                            Layout.fillWidth:true;from:-180;to:180;stepSize:1;value:studio.angle
                            Accessible.name:"Rotation in degrees"
                            onMoved:studio.angle=Math.round(value)
                            background:Rectangle {
                                x:rotationControl.leftPadding;y:rotationControl.height/2-3
                                width:rotationControl.availableWidth;height:6;radius:3;color:App.Palette.border
                                Rectangle {width:parent.width*rotationControl.visualPosition;height:6;radius:3;color:App.Palette.accent}
                            }
                            handle:Rectangle {
                                x:rotationControl.leftPadding+rotationControl.visualPosition*(rotationControl.availableWidth-width)
                                y:rotationControl.height/2-height/2
                                implicitWidth:21;implicitHeight:21;radius:11;color:App.Palette.accent
                                border.width:rotationControl.visualFocus?3:0;border.color:App.Palette.ink
                            }
                        }
                        RowLayout {
                            App.MissionAction {text:"Reset";Layout.fillWidth:true;onClicked:studio.angle=0}
                            App.MissionAction {text:"+90°";Layout.fillWidth:true;onClicked:studio.angle=(studio.angle+630)%360-180}
                        }
                        Rule {}
                        Toggle {label:"Thirds grid";value:studio.grid;onFlip:studio.grid=!studio.grid}
                        Toggle {label:"DSS2 survey";visible:!studio.targetIndex;value:studio.survey;onFlip:{studio.survey=!studio.survey;if(!studio.survey)studio.outline=false}}
                        Toggle {label:"Target outline";value:studio.outline;onFlip:{studio.outline=!studio.outline;if(studio.outline)studio.survey=true}}
                        Rule {}
                        RowLayout {
                            Hint {text:"Frame size";Layout.fillWidth:true}
                            LabelText {text:studio.field.width.toFixed(1)+"° × "+studio.field.height.toFixed(1)+"°";font.bold:true}
                        }
                        Hint {text:studio.useArt?"Illustration · use DSS2 for scale":studio.fits?"Approximate target size fits":"Target may be cropped";color:studio.fits?App.Palette.muted:App.Palette.warning; font.pixelSize:13}
                    }
                }
            }
            Panel {
                Layout.fillWidth:true;Layout.preferredHeight:64
                RowLayout {
                    anchors.fill:parent;anchors.margins:10;spacing:14
                    App.MissionIcon {visible:!studio.small;name:"event";size:26;color:App.Palette.muted}
                    LabelText {text:studio.times+(studio.small?"":" "+studio.zone);font.bold:true;font.pixelSize:studio.fs+2;Layout.fillWidth:true}
                    Hint {visible:!studio.small;text:studio.noWindow?"Check conditions":studio.duration+" available";Layout.fillWidth:true}
                    Primary {text:"Save framing";implicitHeight:44;onClicked:studio.save("frame")}
                }
            }
        }
    }
    Component {
        id:planner
        ColumnLayout {
            spacing:studio.gap
            Panel {
                Layout.fillWidth:true;Layout.preferredHeight:studio.small?145:86
                GridLayout {
                    anchors.fill:parent;anchors.margins:12;columns:studio.small?2:4;columnSpacing:10
                    RowLayout {
                        Layout.fillWidth:true
                        Image {visible:!studio.small; Layout.preferredHeight:56;Layout.preferredWidth:56;fillMode:Image.PreserveAspectCrop;source:studio.useArt?"orion-art.png":studio.surveyUrl(studio.target.id)}
                        ColumnLayout {
                            Layout.fillWidth:true
                            LabelText {text:studio.target.name;font.bold:true;font.pixelSize:studio.fs+3;Layout.fillWidth:true;elide:Text.ElideRight}
                            Hint {text:studio.target.id+" · "+studio.kit.name;font.pixelSize:13;Layout.fillWidth:true;elide:Text.ElideRight}
                        }
                    }
                    Head {text:studio.times;Layout.fillWidth:true;fontSizeMode:Text.HorizontalFit;minimumPixelSize:14}
                    ColumnLayout {
                        Layout.fillWidth:true
                        Head {text:studio.duration;color:App.Palette.accent}
                        Hint {text:studio.noWindow?"Review only":studio.start===studio.suggested.start && studio.end===studio.suggested.end?"Best window":"Custom window"}
                    }
                    Primary {text:"Save session";enabled:!studio.noWindow;onClicked:studio.save("session")}
                }
            }
            Panel {
                Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:358
                Timeline {studio:studioRoot; anchors{fill:parent;topMargin:10;leftMargin:12;rightMargin:12;bottomMargin:48}}
                LabelText {
                    anchors.bottom:parent.bottom;anchors.bottomMargin:10;width:parent.width-14;x:7
                    horizontalAlignment:Text.AlignHCenter;font.pixelSize:studio.small?13:16
                    text:studio.info.reason;wrapMode:Text.Wrap
                    color:studio.info.good?App.Palette.ink:App.Palette.warning
                }
            }
            Flow {
                Layout.fillWidth:true; Layout.preferredHeight:childrenRect.height;spacing:7
                Repeater {
                    model:["Start","End"]
                    Row {
                        required property int index
                        required property string modelData
                        spacing:5
                        App.MissionAction {text:"−";Accessible.name:modelData+" five minutes earlier";onClicked:studio.adjust(index,(index?studio.end:studio.start)-1)}
                        LabelText {text:modelData; height:40}
                        App.MissionAction {text:"+";Accessible.name:modelData+" five minutes later";onClicked:studio.adjust(index,(index?studio.end:studio.start)+1)}
                    }
                }
                App.MissionAction {text:"Multi-target";onClicked:queuePopup.open()}
                App.MissionAction {text:"Best window";onClicked:studio.resetWindow()}
                App.MissionAction {text:"Load saved";enabled:sessionFile.loaded;onClicked:studio.restore(sessionFile.text())}
            }
            Panel {
                Layout.fillWidth:true;Layout.preferredHeight:studio.small?130:84
                RowLayout {
                    anchors.fill:parent;anchors.margins:14
                    LabelText {visible:!studio.small;text:studio.noWindow?"No qualifying window · try a different night or target":"Session plan";font.bold:true;font.pixelSize:studio.fs+3;Layout.preferredWidth:parent.width*(studio.noWindow?.98:.22);wrapMode:Text.Wrap}
                    Repeater {
                        model:studio.noWindow?[]:[["settings",studio.live?studio.nightData.setupLabels[studio.start]:studio.stamp(studio.start-6),"Set up"],["photo_camera",studio.stamp(studio.start),"Start imaging"],["check",studio.stamp(studio.end),"Finish"]]
                        GridLayout {
                            required property var modelData
                            Layout.fillWidth:true;Layout.preferredWidth:150;columns:studio.small?1:2
                            Rectangle {
                                Layout.rowSpan:studio.small?1:2
                                implicitWidth:42;implicitHeight:42;radius:21;color:"transparent";border.color:App.Palette.accent
                                App.MissionIcon {anchors.centerIn:parent;name:modelData[0];color:App.Palette.accent}
                            }
                            LabelText {text:modelData[1];font.bold:true;font.pixelSize:studio.fs+4}
                            Hint {text:modelData[2];font.pixelSize:studio.small?12:15}
                        }
                    }
                }
            }
        }
    }
    QueuePopup {id:queuePopup;studio:studioRoot}
    Component {id:exposure;ExposurePage{studio:studioRoot}}
    Component {id:fieldPage;FieldPage{studio:studioRoot}}
    Component {id:history;Sessions{studio:studioRoot}}
}
