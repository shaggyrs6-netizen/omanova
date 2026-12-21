import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../qml/Omanova" as App
import "PlanWeek.js" as P

Item {
    id:ctl
    required property var weekPage
    readonly property var w:weekPage
    property var pick:null
    property string section:""
    property string message:""
    property string pending:""
    property string verb:""
    property var prefs:({enabled:false,day:6,hour:18,improved:false,rare:false,changed:false,best:false})
    property string lastBrief:""
    property bool expanded:false
    property var plans:[]
    property var batch:[]
    property var alerts:[]
    property string summary:w.best>=0?w.rows[w.best].day+" · "+w.rows[w.best].title+"   "+P.when(w.rows[w.best]):"No confirmed best night"
    Connections {
        target:w
        function onClockChanged(){
            if(ctl.pick&&dialog.opened&&ctl.section==="plan"){
                const site=w.sites.find(s=>s.source===ctl.pick.source)
                ctl.pick=P.opportunity(site,w.week*7+w.selected,ctl.pick.id,true,w.weatherOff,w.clock)
            }
        }
    }
    function showPlan(r){if(body.contentItem)body.contentItem.contentY=0;pick=r;section="plan";message="";dialog.open()}
    function eventSummary(){
        if(!w.site)return ""
        return w.site.nights.slice(w.week*7,w.week*7+7).map(d=>{
            const highlights=w.copied?(w.current?.status==="Expired"?[]:d.notes):d.notes.filter(n=>n.includes("peak")||n.includes("apart"))
            return highlights.length?d.label+"   ·   "+highlights.join(w.copied?"\n          ":", "):""
        }).filter(Boolean).join("\n")
    }
    function openTools(){if(body.contentItem)body.contentItem.contentY=0;section="tools";message="";dialog.open()}
    function direction(r){
        if(r.pass)return "Peak · "+Math.round(r.pass.bearing)+"° bearing · "+Math.round(r.pass.elevation)+"° up. Check the full path in Orbit."
        if(!r.length||r.special||r.id==="Meteors")return "Check the sky guide"
        let i=Math.floor((r.start+r.end)/2)
        return "N NE E SE S SW W NW".split(" ")[Math.round(r.az[i]/45)%8]+"   ·   "+Math.round(r.alt[i])+"° up at "+P.labelAt(r,i)
    }
    function pack(r){
        return {source:r.source,id:r.id,title:r.title,date:r.date,site:r.site,known:r.known,start:r.start,end:r.end,status:r.status,direction:direction(r),mode:P.modes[w.mode]}
    }
    function run(action,rows){
        if(worker.running)return
        verb=action
        batch=rows
        pending=JSON.stringify({action,rows:rows.map(r=>pack(r)),prefs,destination:w.dest,alerts})+"\n"
        message="Preparing…"
        worker.stdinEnabled=true;worker.running=true
    }
    function trip(r){if(w.live){w.openTool("trips",r,r.source);return}pick=r;run("trips",[r])}
    function exportRows(action,rows){
        const valid=action==="ics"?rows.filter(r=>r.length&&r.status!=="Unconfirmed"):rows
        if(!valid.length){show("No eligible observing windows to export");return}
        run(action,valid)
    }
    function png(){
        const name="Week-"+w.current.date+"-"+Date.now()+".png"
        dialog.close()
        toastTimer.stop()
        w.grabToImage(result=>show(result.saveToFile(w.dir+"/exports/"+name)?"Saved "+name:"Could not save PNG"))
    }
    function show(value){message=value;if(!dialog.opened){toast.text=value;toastTimer.restart()}}
    function change(key,value){let p=Object.assign({},prefs);p[key]=value;prefs=p}
    function testAlerts(){
        const good=w.rows.filter(r=>r.score>0)
        const improved=good[0],risk=good[1]
        const before=w.rows.map(r=>r===improved?Object.assign({},r,{cloud:62}):r)
        const after=w.rows.map(r=>r===risk?Object.assign({},r,{cloud:76,clouds:r.clouds.map(()=>76)}):r)
        const selection=P.changes(before,after,risk?[pack(risk)]:[],prefs,w.rows[1].date)
        if(prefs.best&&w.best>=0)selection.unshift("Best night · "+summary)
        if(w.copied&&selection.length){
            alerts=selection
            run("alerts",[])
        }else show(selection.length?"Simulation · "+selection.join("\n"):"No matching alerts for this sample")
    }
    function brief(){
        const count=w.rows.filter(r=>r.score>0).length
        show(count+" promising nights   ·   "+summary)
    }
    function checkBrief(){
        const now=new Date()
        if(!worker.running&&prefs.enabled&&(now.getDay()+6)%7===prefs.day&&now.getHours()>=prefs.hour&&lastBrief!==now.toDateString()&&w.current&&w.current.status!=="Expired"){
            lastBrief=now.toDateString()
            if(w.copied)run("briefing",[])
            else brief()
        }
    }
    Timer {running:true;repeat:true;interval:30000;onTriggered:ctl.checkBrief()}
    FileView {path:w.dir+"/preferences.json";printErrors:false;onLoaded:ctl.prefs=JSON.parse(text())}
    FileView {id:saved;path:w.dir+"/plans.json";printErrors:false;onLoaded:ctl.plans=JSON.parse(text())}
    Process {
        id:worker
        readonly property string runtime:Quickshell.env("OMASKY_RUNTIME")
        command:[runtime+"/.venv/bin/python",runtime+"/observatory/week/actions.py"]
        environment:({"OPENBLAS_NUM_THREADS":"1","PYTHONDONTWRITEBYTECODE":"1"})
        onStarted:{write(ctl.pending);stdinEnabled=false}
        stdout:StdioCollector{id:reply}
        onExited:code=>{
            if(code!==0){ctl.show("Could not complete this action. Check the selected night.");return}
            if(ctl.verb==="briefing"){if(reply.text.trim()==="Due")ctl.brief();return}
            if(ctl.verb==="trips"||ctl.verb==="my-night"){
                dialog.close()
                const r=ctl.batch[0]
                w.openTool(ctl.verb,r,r.source||(r.site==="Home"?"trip-home":"trip-destination"))
            }else{
                if(ctl.verb==="save")saved.reload()
                ctl.show((["ics","html"].includes(ctl.verb)?"Saved in exports / ":"")+reply.text.trim())
            }
        }
    }
    Timer {id:toastTimer;interval:6200}
    Rectangle {
        parent:ctl.w;z:40;visible:toastTimer.running
        anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:54
        color:App.Palette.field;border.color:App.Palette.accent;radius:9;width:toast.implicitWidth+32;height:52
        Text {id:toast;anchors.centerIn:parent;color:App.Palette.ink;font.pixelSize:16;textFormat:Text.PlainText}
    }
    component WeekText:Text {Layout.fillWidth:true;color:App.Palette.ink;textFormat:Text.PlainText;wrapMode:Text.Wrap;font.pixelSize:16}
    component WeekLabel:WeekText {color:App.Palette.accent;font.pixelSize:14;font.bold:true;font.letterSpacing:1}
    component WeekButton:App.MissionAction {implicitHeight:37}
    Popup {
        id:dialog;parent:Overlay.overlay;anchors.centerIn:parent
        width:Math.min(672,parent.width-26);height:Math.min(660,parent.height-28)
        modal:true;focus:true;padding:22
        background:Rectangle {color:App.Palette.surface;radius:12;border.color:App.Palette.border}
        contentItem:ColumnLayout {
            spacing:13
            RowLayout{
                WeekText {font.pixelSize:24;font.bold:true;text:ctl.section==="plan"?"Plan this night":"Weekly sky briefing"}
                WeekButton {text:"Close";onClicked:dialog.close()}
            }
            WeekText {visible:!!ctl.message;text:ctl.message;color:App.Palette.accent}
            ScrollView {
                id:body;Layout.fillHeight:true;Layout.fillWidth:true;clip:true;contentWidth:availableWidth
                ColumnLayout {
                    width:body.availableWidth-12;spacing:13
                    ColumnLayout {
                        visible:ctl.section==="plan"&&!!ctl.pick
                        Layout.fillWidth:true;spacing:12
                        WeekLabel {text:(ctl.pick?.site??"")+"   /   "+(ctl.pick?.long??"")+"   /   "+(ctl.pick?.zone??"CST")}
                        Art {Layout.fillWidth:true;Layout.preferredHeight:138;waxing:ctl.pick?.waxing??true;fraction:(ctl.pick?.phase??50)/100;index:ctl.pick?.image??9}
                        WeekText {font.pixelSize:22;font.bold:true;text:ctl.pick?.title??""}
                        WeekText {text:ctl.pick?w.note(ctl.pick)+"\n"+ctl.direction(ctl.pick):""}
                        RowLayout {
                            WeekButton {text:"Save plan";primary:true;enabled:!!ctl.pick?.length&&ctl.pick.status!=="Unconfirmed";onClicked:ctl.run("save",[ctl.pick])}
                            WeekButton {text:"Add to My Night";visible:!["Meteors","Aurora","Launch"].includes(ctl.pick?.id);onClicked:ctl.run("my-night",[ctl.pick])}
                            WeekButton {text:"Calendar";enabled:!!ctl.pick?.length;onClicked:ctl.exportRows("ics",[ctl.pick])}
                            WeekButton {text:ctl.pick?w.details(ctl.pick):"";onClicked:{dialog.close();w.tool(ctl.pick)}}
                        }
                        WeekText {visible:!!ctl.pick?.notes?.length;text:ctl.pick?.notes?.join("\n")??"";color:App.Palette.accent}
                        WeekLabel {text:"OTHER OPPORTUNITIES"}
                        Repeater {
                            model:ctl.pick?P.choices.filter(k=>k!==ctl.pick.id).map(k=>P.opportunity(w.sites.find(s=>s.name===ctl.pick.site),w.week*7+w.selected,k,w.calculated,w.weatherOff)).filter(r=>r.length||r.scheduled).sort((a,b)=>a.start-b.start):[]
                            RowLayout {
                                required property var modelData
                                WeekText {text:modelData.title+"   ·   "+(modelData.special&&modelData.status==="Unconfirmed"?"Unconfirmed":P.span(modelData))}
                                WeekButton {text:"Select";onClicked:ctl.pick=parent.modelData}
                            }
                        }
                        WeekText {text:w.live?"My Night and Imaging Studio recalculate for this date and site.":w.copied?"Private copy only. My Night and Imaging Studio recalculate for this date and site. Other tools show their own current schedules.":"Sample only. My Night recalculates the sky for this site and date. Tool pages with independent sample events keep their own dates.";color:App.Palette.muted}
                    }
                    ColumnLayout {
                        visible:ctl.section==="tools";Layout.fillWidth:true;spacing:12
                        WeekLabel {text:w.siteLabel+"   /   "+w.range+"   /   "+P.modes[w.mode]}
                        WeekText {text:ctl.summary;font.bold:true;font.pixelSize:19}
                        WeekText {text:w.rows.filter(r=>r.score>0).length+" promising nights · "+w.rows.filter(r=>r.status==="Pending").length+" awaiting forecasts. "+(w.copied?w.site?.timezone:"All sample times are Central.")}
                        RowLayout {
                            WeekButton {visible:w.live;text:"Refresh from cache";onClicked:{dialog.close();w.recalculate()}}
                            WeekButton {visible:!w.copied;text:"Mockup week";selected:!w.calculated;onClicked:{w.calculated=false;w.resetPick()}}
                            WeekButton {visible:!w.copied;text:"Calculated sky";selected:w.calculated;onClicked:{w.calculated=true;w.resetPick()}}
                            WeekButton {text:w.weatherOff?"Weather off":w.copied?"Cached weather":"Sample weather";selected:!w.weatherOff;onClicked:{w.weatherOff=!w.weatherOff;w.resetPick()}}
                        }
                        WeekButton {visible:w.copied;text:ctl.expanded?"Hide events  ▴":"Passes, launches & sky events  ▾";onClicked:ctl.expanded=!ctl.expanded}
                        WeekText {text:ctl.eventSummary();visible:!!text&&(!w.copied||ctl.expanded);color:App.Palette.accent}
                        WeekText {text:w.copied?"Best overall uses your saved kit ("+(w.site?.gear??[]).join(", ")+"). Ranked by clear time, altitude, cloud and moonlight. Windows require ≤30% cloud, no precipitation and ≥10 km visibility. Unknown hours are excluded. Check conditions again before leaving.":"Calculated sky uses local Sun, Moon and target positions. Clouds, trees and sky darkness are examples. Missing weather never counts as clear.";color:App.Palette.muted}
                        WeekLabel {text:w.live?"EXPORT   /   LOCAL FILES":w.copied?"EXPORT   /   PRIVATE COPY":"EXPORT   /   SAMPLE DATA"}
                        RowLayout {
                            WeekButton {text:"Calendar (.ics)";onClicked:ctl.exportRows("ics",w.rows)}
                            WeekButton {text:"Printable offline guide";onClicked:ctl.exportRows("html",w.rows)}
                            WeekButton {text:"Save view as PNG";onClicked:ctl.png()}
                        }
                        WeekText {text:"Local files only · "+w.dir+"/exports";font.pixelSize:13;color:App.Palette.muted;wrapMode:Text.WrapAnywhere}
                        WeekLabel {text:w.live?"OPTIONAL   /   WHILE OPEN":"OPTIONAL   /   IN THIS PREVIEW ONLY"}
                        RowLayout {
                            WeekButton {text:ctl.prefs.enabled?"Briefing on":"Briefing off";selected:ctl.prefs.enabled;onClicked:ctl.change("enabled",!ctl.prefs.enabled)}
                            WeekButton {text:["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"][ctl.prefs.day];onClicked:ctl.change("day",(ctl.prefs.day+1)%7)}
                            WeekButton {text:P.pad(ctl.prefs.hour)+":00";onClicked:ctl.change("hour",(ctl.prefs.hour+1)%24)}
                            WeekButton {text:"Test briefing";onClicked:ctl.brief()}
                        }
                        RowLayout {
                            Repeater {
                                model:[["best","Best night"],["improved","Improving skies"],["rare","Rare events"],["changed","Plan at risk"]]
                                WeekButton {required property var modelData;text:modelData[1];selected:ctl.prefs[modelData[0]];onClicked:ctl.change(modelData[0],!selected)}
                            }
                        }
                        RowLayout {
                            WeekButton {text:"Save preferences";primary:true;onClicked:ctl.run("preferences",[])}
                            WeekButton {text:"Test alerts";onClicked:ctl.testAlerts()}
                        }
                        WeekText {text:"Briefing uses the PC clock while open. Test alerts simulates changing forecasts and a sample plan. Nothing runs at login or sends a desktop notification.";color:App.Palette.muted}
                        RowLayout {
                            WeekButton {visible:!w.live;text:"Compact panel";onClicked:{dialog.close();w.compactRequested()}}
                            Repeater {
                                model:["normal","dim","red"]
                                WeekButton {required property string modelData;text:modelData;selected:App.Palette.observingMode===modelData;onClicked:App.Palette.setObserving(modelData)}
                            }
                        }
                        WeekLabel {text:"SAVED PLANS   /   "+ctl.plans.length}
                        Repeater {
                            model:ctl.plans
                            RowLayout {
                                required property var modelData
                                WeekText {text:modelData.date+"   ·   "+modelData.site+"   ·   "+modelData.title}
                                WeekButton {text:"Review";onClicked:{
                                    const r=parent.modelData
                                    const idx=w.sites.findIndex(s=>s.name===r.site&&(!r.source||r.source===s.source))
                                    const i=idx<0?-1:w.sites[idx].nights.findIndex(n=>n.date===r.date)
                                    if(i<0){ctl.show("Outside the current planning dates or saved locations.");return}
                                    w.siteIndex=idx
                                    w.week=Math.floor(i/7);w.choose(i%7)
                                    ctl.showPlan(P.opportunity(w.site,i,r.id,w.calculated,w.weatherOff))
                                }}
                            }
                        }
                    }
                }
            }
        }
    }
}
