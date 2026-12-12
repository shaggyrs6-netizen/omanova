import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import "../qml/Omanova" as App
import "../qml/Omanova/StationGlyph.js" as Glyph
import "Panorama.js" as Geo

ColumnLayout {
    id: view
    required property var model
    spacing: 9
    readonly property var pass: model.window
    readonly property var night: model.strip
    readonly property bool narrow: width < 700
    readonly property bool normal: App.Palette.observingMode === "normal"
    readonly property color ink: normal ? "#f0f6ff" : App.Palette.ink
    readonly property color accent: normal ? "#a6f5ff" : App.Palette.accent
    readonly property double begin: Date.parse(pass?.start.time || night?.start)
    readonly property double finish: Date.parse(pass?.end.time || night?.end)
    property string mode: pass ? "Follow" : "Explore"
    property real fraction: pass ? (Date.parse(pass.peak.time)-begin)/(finish-begin) : .4
    readonly property double stamp: mode==="Live" ? model.sky.now : begin+fraction*(finish-begin)
    readonly property var path: pass && model.event ? [pass.start,...model.event.path.filter(p=>Date.parse(p.time)>begin && Date.parse(p.time)<finish),pass.end] : []
    readonly property var station: Geo.at(path,stamp)
    property real heading: 180
    property real span: 104
    readonly property real center: mode==="Follow" && station ? station.az : heading
    readonly property real ceiling: Math.max(32,(pass?.peak.el || 40)*1.32)
    property var frame: null
    property bool failed: false
    readonly property string query: night && Number.isFinite(stamp) ?
        JSON.stringify({source:night.source,time:new Date(mode==="Live" ? Math.floor(stamp/60000)*60000 : stamp).toISOString()}) : ""
    function timeLabel(ms) {
        if (!night || !Number.isFinite(ms)) return "—"
        if (mode==="Live" && ms===stamp) return new Date(ms+night.nowOffset*60000).toISOString().slice(11,16)
        return model.clock(new Date(ms).toISOString())
    }
    function resetView() {
        span = 104
        fraction = pass ? (Date.parse(pass.peak.time)-begin)/(finish-begin) : .4
        heading = pass?.peak.az || 180
        mode = pass ? "Follow" : "Explore"
    }
    onPassChanged: Qt.callLater(resetView)
    readonly property string selection: [night?.source,night?.night,night?.placeName].join("/")
    onSelectionChanged: Qt.callLater(resetView)
    function pan(amount) {
        heading = (center + amount + 3600)%360
        mode = "Explore"
    }
    function switchTo(name) {
        if (name==="Explore") {
            heading=center
            if (mode==="Live") fraction=Math.max(0,Math.min(1,(stamp-begin)/(finish-begin)))
        }
        if (name==="Follow" && mode!=="Follow") resetView()
        mode=name
    }
    onQueryChanged: { frame=null; failed=false; if(query) delay.restart() }
    Timer {
        id: delay; interval: 140
        onTriggered: if (!job.running && view.query) {
            job.payload=view.query
            job.stdinEnabled=true
            job.running=true
        }
    }
    Process {
        id: job
        property string payload
        command: [view.model.sky.runtime+"/.venv/bin/python",view.model.sky.runtime+"/observatory/horizon_view.py"]
        environment: ({"OPENBLAS_NUM_THREADS":"1"})
        onStarted: { write(payload+"\n"); stdinEnabled=false }
        stdout: StdioCollector { id: response }
        onExited: code=>{
            if (payload!==view.query) { delay.restart(); return }
            try {
                if (code===0) { view.frame=JSON.parse(response.text); return }
            } catch (_) {}
            view.failed=true
        }
    }
    component Copy: Text {
        textFormat: Text.PlainText
        color: view.ink
        font.pixelSize:15
        wrapMode:Text.Wrap
        Layout.fillWidth:true
    }
    Rectangle {
        Layout.fillWidth:true
        implicitHeight: view.narrow ? info.implicitHeight+284 : Math.max(344,info.implicitHeight+62)
        radius:14; clip:true; color:App.Palette.background
        Image {
            anchors.fill:parent
            source:"assets/horizon-dusk.png"
            visible:view.normal
            fillMode:Image.PreserveAspectCrop
            verticalAlignment:Image.AlignBottom
        }
        Rectangle {
            anchors.fill:parent; visible:view.normal
            gradient: Gradient {
                orientation:view.narrow?Gradient.Vertical:Gradient.Horizontal
                GradientStop { position:0; color:"#fc050d20" }
                GradientStop { position:.39; color:"#cf060e21" }
                GradientStop { position:1; color:"#23051327" }
            }
        }
        ColumnLayout {
            id: info
            x:20; y:view.narrow?14:32
            width:view.narrow?parent.width-40:parent.width*.41
            spacing:10
            Copy {
                text:view.mode.toUpperCase()+"   /   "+view.timeLabel(view.stamp)+"  ·  "+(view.night?.zone||"")
                color:view.accent; font.family:"monospace"; font.pixelSize:13
            }
            Copy {
                font.pixelSize:view.width>820?33:24; font.bold:true
                text:view.pass && view.model.event ? view.model.event.name+" "+view.model.countdown.toLowerCase() : "Explore the horizon"
            }
            Copy { visible:!!view.pass; text:view.model.rangeLabel+"   ·   Start "+view.model.lookAt(view.pass?.start) }
            Copy { visible:!!view.pass; text:"Peak "+view.model.timeLabel+"   ·   "+view.model.lookAt(view.pass?.peak) }
            Copy {
                text:view.pass ? view.model.outlook : view.model.fallback
                color:view.normal?"#ffd380":App.Palette.warning
            }
            Flow {
                Layout.fillWidth:true; Layout.topMargin:6; spacing:8
                App.ActionButton { text:"Plan My Night"; enabled:!!view.night; onClicked:view.model.plan() }
                App.ActionButton { text:"Open Orbit"; onClicked:view.model.inspectOrbit() }
            }
        }
        Canvas {
            id: plot
            x:view.narrow ? 0 : parent.width*.445
            y:view.narrow ? info.y+info.height+12 : 0
            width:parent.width-x; height:parent.height-y
            clip:true
            Accessible.name: "Sky centred on "+Geo.bearing(view.center)+" at "+Math.round(view.center)+" degrees. Use arrow buttons to pan."
            onWidthChanged:requestPaint()
            onHeightChanged:requestPaint()
            Connections {
                target:view
                function onFrameChanged(){plot.requestPaint()}
                function onStampChanged(){plot.requestPaint()}
                function onCenterChanged(){plot.requestPaint()}
                function onSpanChanged(){plot.requestPaint()}
                function onAccentChanged(){plot.requestPaint()}
                function onPathChanged(){plot.requestPaint()}
            }
            onPaint: {
                const c=getContext("2d")
                c.reset()
                const base=height-42
                const x=az=>width*(.5+Geo.delta(az,view.center)/view.span)
                const y=el=>base-el*(base-36)/view.ceiling
                function dot(px,py,r,color) {
                    c.fillStyle=color; c.beginPath(); c.arc(px,py,r,0,Math.PI*2); c.fill()
                }
                function label(text,px,py,color) {
                    c.textAlign="center"; c.font="bold 13px sans-serif"
                    c.fillStyle=view.normal?"#071222":App.Palette.background
                    c.fillText(text,px+1,py+1)
                    c.fillStyle=color; c.fillText(text,px,py)
                }
                if(view.frame) {
                    for (const s of view.frame.stars) {
                        if(s.status==="clear" && s.el<=view.ceiling+5)
                            dot(x(s.az),y(s.el),Math.max(.55,1.85-.34*s.mag),view.ink)
                    }
                    for(const p of view.frame.objects) {
                        if(p.status!=="clear" || p.el>view.ceiling) continue
                        dot(x(p.az),y(p.el),3,view.ink)
                        label(p.name,x(p.az),y(p.el)-10,view.ink)
                    }
                    if(view.frame.manual || view.frame.terrainLoaded) {
                        c.strokeStyle=App.Palette.warning; c.lineWidth=2;c.beginPath()
                        for(let px=0;px<=width;px+=2) {
                            const az=view.center+(px/width-.5)*view.span
                            const py=y(view.frame.skyline[Math.round((az+360)*2)%720])
                            if(px)c.lineTo(px,py);else c.moveTo(px,py)
                        }
                        c.stroke()
                    }
                }
                for(let az=0;az<360;az+=view.span>130?45:22.5)
                    if(x(az)>14 && x(az)<width-14)label(Geo.bearing(az),x(az),height-15,view.ink)
                if (!view.pass || !view.model.event) return
                c.lineWidth=2.5; c.strokeStyle=view.accent; c.beginPath()
                let prev=null
                for(const p of view.path) {
                    const px=x(p.az)
                    if(prev===null || Math.abs(prev-px)>width) c.moveTo(px,y(p.el))
                    else c.lineTo(px,y(p.el))
                    prev=px
                }
                c.stroke()
                for(const p of [view.pass.start,view.pass.end]) {
                    const px=x(p.az), py=y(p.el)
                    dot(px,py,4,view.accent)
                    c.lineWidth=1; c.setLineDash([3,4]); c.beginPath();c.moveTo(px,py);c.lineTo(px,base);c.stroke()
                    label(view.model.clock(p.time),px,py-13,view.ink)
                }
                if(view.station) {
                    const px=x(view.station.az),py=y(view.station.el)
                    c.save(); c.translate(px,py); c.rotate(-.48)
                    Glyph.draw(c,0,0,42,view.accent,"#081225");c.restore()
                    label(view.model.event.name+" · "+view.timeLabel(view.stamp),px,py-29,view.ink)
                }
            }
            MouseArea {
                anchors.fill:parent
                property real lastX
                cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
                onPressed:mouse=>lastX=mouse.x
                onPositionChanged:mouse=>{if(pressed){view.pan((lastX-mouse.x)*view.span/width);lastX=mouse.x}}
            }
        }
    }
    Flow {
        Layout.fillWidth:true; spacing:5
        Repeater {
            model:["Live","Explore","Follow"]
            App.ActionButton {
                required property string modelData
                text:(view.mode===modelData?"● ":"")+modelData
                enabled: !!view.night && (modelData!=="Follow" || !!view.pass)
                onClicked:view.switchTo(modelData)
            }
        }
        App.ActionButton {text:"←"; Accessible.name:"Pan left"; onClicked:view.pan(-view.span/4)}
        App.ActionButton {text:"→"; Accessible.name:"Pan right"; onClicked:view.pan(view.span/4)}
        App.ActionButton {text:"−"; Accessible.name:"Zoom out"; enabled:view.span<200; onClicked:view.span=Math.min(200,view.span*1.3)}
        App.ActionButton {text:"+"; Accessible.name:"Zoom in"; enabled:view.span>30; onClicked:view.span=Math.max(30,view.span/1.3)}
        App.ActionButton {text:"Reset"; onClicked:view.resetView()}
    }
    RowLayout {
        visible:!!view.night
        Copy {Layout.fillWidth:false; color:App.Palette.ink; text:view.timeLabel(view.begin)}
        Slider {
            id: scrub
            Layout.fillWidth:true; implicitHeight:34
            background: Rectangle {
                x:scrub.leftPadding; y:scrub.height/2-3
                width:scrub.availableWidth; height:6; radius:3; color:App.Palette.line
                Rectangle { width:parent.width*scrub.visualPosition; height:6; radius:3; color:App.Palette.accent }
            }
            handle: Rectangle {
                width:19; height:19; radius:10; color:App.Palette.accent
                border.width:scrub.visualFocus?3:1; border.color:App.Palette.ink
                x:scrub.leftPadding+scrub.visualPosition*(scrub.availableWidth-width)
                y:(scrub.height-height)/2
            }
            Accessible.name:"Viewing time"
            value:view.fraction; stepSize:.005
            onMoved:{if(view.mode==="Live")view.mode="Explore";view.fraction=value}
        }
        Copy {Layout.fillWidth:false; color:App.Palette.ink; text:view.timeLabel(view.finish)+(view.pass?"":" +1d")}
    }
    Copy {
        color:App.Palette.muted; font.pixelSize:13
        text:(view.model.sky.fixture?"Sample clock · ":"")+"Illustrated backdrop · "+
            (view.failed?"Sky calculation unavailable":!view.frame?"Calculating sky…":"Calculated stars and planets · "+
            (view.frame.manual || view.frame.terrainLoaded?"Saved skyline shown":"Geometric horizon"))+
            (view.station && view.frame && view.station.el<=view.frame.skyline[Math.round(view.station.az*2)%720]?" · Station behind skyline":view.pass?" · Predicted pass":"")
    }
}
