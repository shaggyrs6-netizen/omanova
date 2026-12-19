import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../qml/Omanova" as App
import "Watch.js" as W

Popup {
    id: research
    required property var watch
    anchors.centerIn:parent;parent:Overlay.overlay
    width:Math.min(630,parent.width-24);height:Math.min(595,parent.height-20)
    padding:20;modal:true;focus:true
    property int topic:0
    property int elapsed:0
    property var taps:[]
    readonly property var station:watch.all.find(p=>p.id===48274&&p.end-p.start>=45)
    readonly property var capsule:station?Object.assign({},station,{id:-1,start:station.start+20,end:station.end+20}):null
    readonly property int when:(station?.start??0)+25+elapsed
    readonly property var a:W.point(station,when)
    readonly property var b:W.point(capsule,when)
    readonly property real interval:taps.length<2?0:(taps[taps.length-1]-taps[0])/(taps.length-1)/1000
    function showPage(i){topic=i;elapsed=0;taps=[];open()}
    function tap(){
        const now=Date.now()
        if(!taps.length||now-taps[taps.length-1]>100)taps=taps.concat(now).slice(-20)
    }
    Timer {interval:300;running:research.visible&&research.topic===2;repeat:true;onTriggered:research.elapsed=(research.elapsed+5)%Math.max(5,(research.station?.end??0)-(research.station?.start??0)-25)}
    background:Rectangle {color:App.Palette.surface;radius:14;border.color:App.Palette.border}
    component TextLine: Text {
        Layout.fillWidth:true;wrapMode:Text.Wrap;color:App.Palette.ink;font.pixelSize:16;textFormat:Text.PlainText
    }
    component Lead:TextLine {color:App.Palette.accent;font.bold:true}
    contentItem:ColumnLayout {
        spacing:12
        RowLayout {
            TextLine {font.bold:true;font.pixelSize:21;text:["How to read Orbital Watch","","Rendezvous rehearsal","Tumbling & flashes"][research.topic]}
            App.MissionAction {text:"Close";onClicked:research.close()}
        }
        ScrollView {
            Layout.fillWidth:true;Layout.fillHeight:true;clip:true;id:body;contentWidth:availableWidth
            ColumnLayout {
                width:body.availableWidth-12;spacing:12
                ColumnLayout {
                    visible:research.topic===0;spacing:12;Layout.fillWidth:true
                    App.MissionAction {
                        text:watch.live?(watch.desktopAlerts?"Desktop alerts on":"Enable desktop alerts"):watch.desktopAlerts?"Desktop replay alerts on":"Enable desktop replay alerts"
                        selected:watch.desktopAlerts
                        onClicked:watch.desktopAlerts=!watch.desktopAlerts
                    }
                    Lead {text:watch.live?watch.siteLabel+"   /   "+watch.day(watch.seconds)+"   /   "+watch.zone(watch.seconds):"Nashville   /   19–20 December 2026   /   CST"}
                    TextLine {text:watch.objects.length+" usable low orbits from "+watch.dataSet?.count+" CelesTrak entries. The catalogue includes objects without a visible pass. Unsupported or stale elements are excluded."}
                    TextLine {text:watch.live?"Predictions use sunlit objects above 10° and your skyline, with the Sun at least 6° down. Cloud cover comes from the matching hourly forecast. Unknown weather suppresses recommendations. Gold ticks mark bright candidates.":"The replay samples every 10 seconds. It requires a sunlit object above 10° and the sample skyline with the Sun at least 6° down. The forecast and trees are examples. Gold ticks mark bright candidates."}
                    Lead {text:"Brightness is a rough model"}
                    TextLine {text:"Example brightness at 1,000 km adjusted for distance and Sun angle. Attitude, haze and glints can change it considerably. A dash means no estimate. Naked eye uses +3 or brighter and at most 30% cloud."}
                    Lead {text:"Aim and identify"}
                    TextLine {text:"Select a pass to jump to peak, then Play. Use Overhead and your compass direction to narrow the list. East is left on the sky view. Select a dot, a ground track or a name. Pin up to four comparison paths."}
                    TextLine {text:watch.live?"Arm each bright pass separately. Keep Observatory open on this night and site. Timings use the actual clock even while exploring other times. Desktop delivery is optional and off by default. Changing site or night clears reminders.":"Alerts are off by default. Arm a bright pass and play through its 15-minute mark. Reminders appear once per pass inside this preview. Optionally mirror replay reminders to this desktop until the preview closes."}
                }
                ColumnLayout {
                    visible:research.topic===2;Layout.fillWidth:true;spacing:10
                    Lead {text:research.station?"SIMULATION   /   No confirmed approach":"No suitable Tiangong pass for this rehearsal"}
                    TextLine {text:"The Pairs list finds objects within 20° at the same time. They can be hundreds of kilometres apart. A genuine rendezvous needs independent, fresh orbits and confirmed mission information."}
                    SkyScope {
                        Layout.preferredWidth:240;Layout.preferredHeight:240;Layout.alignment:Qt.AlignHCenter
                        seconds:research.when;choice:48274
                        rows:research.station?[research.capsule,research.station]:[]
                    }
                    Lead {text:research.a?"Tiangong    "+W.bearing(research.a):""}
                    TextLine {color:App.Palette.warning;text:research.b?"Simulated visitor    "+W.bearing(research.b):""}
                    TextLine {text:research.a&&research.b?"Example separation "+W.distance(research.a,research.b).toFixed(1)+"°. The visitor replays the station path 20 seconds behind.":""}
                }
                ColumnLayout {
                    visible:research.topic===3;Layout.fillWidth:true;spacing:16
                    Lead {text:(watch.picked?.name??"")+"    /    Flash timing"}
                    TextLine {text:"A rocket body can appear to pulse as different surfaces catch sunlight. Orbital data gives us a viewing window, but cannot establish whether this object is tumbling or predict the next flash."}
                    TextLine {text:watch.picked?.points?"Watch from "+W.bearing(watch.picked.points[0])+" at "+watch.stamp(watch.picked.start)+" "+watch.zone(watch.picked.start)+".":""}
                    TextLine {text:"Practise tapping each time you notice a brightening. This stopwatch uses real elapsed time, independent of replay speed."}
                    TextLine {font.pixelSize:28;font.bold:true;text:research.taps.length<2?"Waiting for two taps":research.interval.toFixed(2)+" s  ·  mean gap"}
                    Lead {text:research.taps.length+" taps   /   "+Math.max(0,research.taps.length-1)+" intervals"}
                    RowLayout {
                        App.MissionAction {text:"Mark flash";primary:true;onClicked:research.tap()}
                        App.MissionAction {text:"Reset";onClicked:research.taps=[]}
                    }
                    TextLine {text:"A flash interval is not a rotation period. The last 20 taps are kept only while this tool is open."}
                }
            }
        }
    }
}
