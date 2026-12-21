import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".." as Core
import "./orbit" as Orbit
import "./moon" as Moon
import "../qml/Omanova/StationGlyph.js" as Glyph
import "../qml/Omanova" as App

ColumnLayout {
    id: hero
    required property var sky
    required property var strip
    required property bool weatherCurrent
    property bool stationContext: true
    property var clock: value => Qt.formatDateTime(new Date(value), "HH:mm")
    function inNight(window) {
        return Date.parse(window.end.time) > Math.max(sky.now, Date.parse(strip?.start)) &&
            Date.parse(window.start.time) < Date.parse(strip?.end)
    }
    signal openOrbit(var target)
    spacing: 14
    property bool panorama: false
    property string fallback: ""
    signal showHorizon()
    signal plan()
    signal navigate(string key)
    readonly property int minutes: window ? Math.max(0,Math.ceil((Date.parse(window.start.time)-sky.now)/60000)) : 0
    readonly property string countdown: !window ? "No station pass" : minutes <= 0 ? "Pass underway" :
        minutes < 60 ? "In "+minutes+" min" : "In "+Math.floor(minutes/60)+"h "+minutes%60+"m"
    readonly property string outlook: !weatherCurrent ? "Forecast uncertain" : window?.conditions?.label || "Visibility uncertain"
    readonly property string rangeLabel: window ? clock(window.start.time)+"–"+clock(window.end.time) : ""
    function direction(d) { return ({S:"South",N:"North",W:"West",E:"East"})[d] || d }
    function lookAt(p) { return p ? direction(p.direction)+" · "+Math.round(p.el)+"° up" : "—" }
    function inspectOrbit() {
        if (!footprint || !event || !groundPass) { navigate("orbit"); return }
        openOrbit({station:event.name, rise:groundPass.rise, time:footprint.time, tracks:trackData})
    }

    readonly property var event: sky.snapshotStale || !stationContext ? null : sky.events.find(e =>
        e.confidence !== "Stale orbit" && e.windows?.some(w => inNight(w)))
    readonly property var window: event?.windows.find(w => inNight(w))
    readonly property var marker: window?.peak
    readonly property var place: stationContext ? sky.data?.place : null
    readonly property string key: event ? [place?.lat, place?.lon, event.id, sky.data?.orbit_fetched].join("/") : ""
    readonly property var cloud: {
        if (!marker || !weatherCurrent) return null
        const at = Date.parse(marker.time)
        const hour = strip.hours.find(h => Date.parse(h.time) <= at && at < Date.parse(h.time) + 3600000)
        return Number.isFinite(hour?.cloud) ? hour.cloud : null
    }
    readonly property string timeLabel: marker ? clock(marker.time) : ""
    property var trackData: null
    property var groundPass: null
    function loadTrack() {
        if (!key || !Quickshell.env("OMASKY_ORBIT_TOOL") || !Quickshell.env("OMASKY_ORBIT")) return
        if (calculate.running) return
        calculate.requestKey = key
        calculate.running = true
    }
    onKeyChanged: { trackData = null; groundPass = null; refresh.restart() }
    Timer { id: refresh; interval: 75; onTriggered: hero.loadTrack() }
    FileView {
        id: tracks
        printErrors: false
        path: Quickshell.env("OMASKY_ORBIT")
        onLoaded: {
            if (!hero.event || calculate.requestKey !== hero.key) return
            try {
                const data = JSON.parse(text())
                if (data.observer.lat !== hero.place?.lat || data.observer.lon !== hero.place?.lon) return
                hero.trackData = data
                const station = data.stations.find(s => s.name === hero.event.name)
                hero.groundPass = station?.passes.find(p => p.confidence !== "Stale orbit" &&
                    Math.abs(Date.parse(p.rise) - Date.parse(hero.event.start)) <= 5000) || null
            } catch (_) { hero.groundPass = null }
        }
    }
    Process {
        id: calculate
        property string requestKey: ""
        readonly property string tool: Quickshell.env("OMASKY_ORBIT_TOOL")
        command: [tool + "/.venv/bin/python", tool + "/observatory/orbit/tracks.py",
                  tracks.path, hero.sky.fixture ? "fixture" : "live"]
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        onExited: function(code) {
            if (requestKey !== hero.key) refresh.restart()
            else if (code === 0) tracks.reload()
        }
    }
    readonly property var footprint: {
        if (!groundPass || !marker) return null
        const t = Date.parse(marker.time)
        return groundPass.pass.reduce((best,p) => !best || Math.abs(Date.parse(p.time)-t) <
            Math.abs(Date.parse(best.time)-t) ? p : best, null)
    }

    component Label: Text {
        color: App.Palette.ink
        font.pixelSize: 17
        font.bold: true
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }
    component Panel: Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        radius: 13
        color: App.Palette.themed ? App.Palette.surface : "#0d1929"
        border.color: App.Palette.themed ? App.Palette.border : "#263e56"
    }
    Loader {
        active: hero.panorama; visible: active
        Layout.fillWidth: true
        sourceComponent: Component { HorizonView { model: hero } }
    }
    component Instrument: Panel {
        id: panel
        property string heading
        property string caption
        property string action
        signal expand()
        color: App.Palette.themed ? App.Palette.surface : "#091421"
        implicitHeight: hero.panorama ? 192 : hero.width < 600 ? 288 : 331
        Rectangle { x:18; width:40; height:2; color:App.Palette.accent }
        Label { x:17; y:14; text: panel.heading; font.pixelSize:19 }
        Label { anchors.right: parent.right; anchors.rightMargin: 16; y: 13; text: "⤢"; color: App.Palette.muted; font.pixelSize:20 }
        Label {
            x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            width: Math.max(0, detail.x-24)
            text: panel.caption; font.pixelSize: 13; font.bold:false; color:App.Palette.muted
            maximumLineCount:1; elide:Text.ElideRight
        }
        Label {
            id: detail
            anchors { right: parent.right; bottom: parent.bottom; rightMargin:16; bottomMargin:12 }
            text: panel.action; font.pixelSize:13; font.bold:false; color:App.Palette.accent
        }
        Button {
            z: 2; anchors.fill:parent; hoverEnabled:true
            Accessible.name: panel.heading+" · "+panel.caption+" · "+panel.action
            background: Rectangle { color:"transparent"; radius:13; border.width:parent.visualFocus?3:1; border.color:parent.visualFocus || parent.hovered ? App.Palette.accent : "transparent" }
            onClicked: panel.expand()
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: width < 600 ? 1 : 2
        columnSpacing: 12
        rowSpacing: 10
        Instrument {
            heading: "Local sky"
            caption: hero.window ? hero.direction(hero.window.start.direction)+" to "+hero.window.end.direction : "Sky compass"
            action: hero.panorama ? "Open Sky Atlas ↗" : hero.marker ? "Peak "+Math.round(hero.marker.el)+"° "+hero.marker.direction : "Horizon View ↗"
            onExpand: hero.panorama ? hero.navigate("star-chart") : hero.showHorizon()
            Core.Compass {
                anchors { fill: parent; topMargin: hero.panorama?8:37; bottomMargin: hero.panorama?20:24 }
                instrument: true
                points: hero.event?.path || []
                marker: hero.marker || null
                Label {
                    visible: !!hero.marker && !hero.panorama
                    text: hero.event?.name || ""; color:parent.pathAccent; font.pixelSize:13
                    readonly property real a: (hero.marker?.az||0)*Math.PI/180
                    readonly property real r: Math.max(0,(Math.min(parent.width,parent.height)/2-23)*(1-(hero.marker?.el||0)/90)-44)
                    x:parent.width/2+r*Math.sin(a)-width/2
                    y:parent.height/2-r*Math.cos(a)-height/2
                }
            }
        }
        Instrument {
            heading: "Orbit"
            caption: hero.footprint && hero.event ? hero.event.name+" at "+hero.timeLabel+" local" :
                calculate.running ? "Calculating track…" : "No pass selected"
            action: "Open Orbit ↗"
            onExpand: hero.inspectOrbit()
            Canvas {
                anchors.fill: earth
                visible: earth.textured
                onVisibleChanged: if (visible) requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d")
                    c.reset()
                    const r = earth.radius
                    if (r <= 0) return
                    const halo = c.createRadialGradient(width/2,height/2,r-1,width/2,height/2,r+13)
                    halo.addColorStop(0,"#4986b4")
                    halo.addColorStop(1,"transparent")
                    c.fillStyle = halo; c.fillRect(0,0,width,height)
                }
            }
            Orbit.OrbitGlobe {
                id: earth
                overview: true
                anchors { fill: parent; topMargin: 38; bottomMargin: 35 }
                observer: hero.place
                selected: hero.groundPass
                sample: hero.footprint
            }
        }
    }
    Panel {
        visible: !hero.panorama
        implicitHeight: Math.max(119,stripBody.implicitHeight+28)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position:0; color:App.Palette.themed ? App.Palette.surface : "#12293b" }
            GradientStop { position:1; color:App.Palette.themed ? App.Palette.surface : "#0a182b" }
        }
        GridLayout {
            id: stripBody
            anchors { left:parent.left; right:parent.right; verticalCenter:parent.verticalCenter; margins:18 }
            columns: hero.width < 530 ? 1 : hero.width < 790 ? 2 : 4
            columnSpacing: 16; rowSpacing: 12
            RowLayout {
                Layout.fillWidth: true
                Layout.maximumWidth: hero.window && stripBody.columns===4 ? 294 : Infinity
                Layout.columnSpan: !hero.window && stripBody.columns === 4 ? 3 : 1
                spacing: 12
                Canvas {
                    visible: hero.width >= 825 && !!hero.window
                    Layout.preferredWidth: 56; Layout.preferredHeight: 56
                    property color tint: App.Palette.accent
                    onTintChanged: requestPaint()
                    onPaint: {
                        const c=getContext("2d")
                        c.reset(); c.translate(28,28); c.rotate(-.48)
                        Glyph.draw(c,0,0,52,tint,App.Palette.background)
                    }
                }
                ColumnLayout {
                    spacing:4
                    Label {
                        text: hero.window ? "NEXT PASS · "+hero.countdown.toUpperCase() : "TONIGHT · NO CURRENT PASS"
                        color:App.Palette.accent; font.family:"monospace"; font.letterSpacing:1; font.pixelSize:11
                    }
                    Label {
                        Layout.fillWidth:true
                        text: hero.window && hero.event ? hero.event.name+"  "+hero.rangeLabel : hero.fallback
                        font.pixelSize: hero.width >= 840 && hero.event?.name === "ISS" ? 23 : 19
                    }
                    Label {
                        Layout.fillWidth:true
                        text: hero.window ? hero.outlook : hero.sky.snapshotStale ? "Stale predictions · check Settings" : "Explore the sky or plan your night"
                        font.pixelSize:14; font.bold:false; color:App.Palette.warning
                    }
                }
            }
            Repeater {
                model: hero.window ? [hero.window.start,hero.marker] : []
                RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth:true
                    spacing:16
                    Rectangle { visible: stripBody.columns===4; implicitWidth:1; implicitHeight:54; color:App.Palette.line }
                    ColumnLayout {
                        Label { text: index===0 ? "Start looking" : "Peak at "+hero.timeLabel; color:App.Palette.muted; font.pixelSize:15; font.bold:false }
                        Label { text: hero.lookAt(modelData); font.pixelSize:20 }
                    }
                }
            }
            App.ActionButton {
                text: "Plan My Night"
                enabled: !!hero.strip
                onClicked: hero.plan()
                background: Rectangle { radius:10; color:parent.hovered ? App.Palette.ink : App.Palette.accent; border.color:parent.visualFocus ? App.Palette.ink : "transparent"; border.width:3 }
                contentItem: Label { text:parent.text; color:App.Palette.background; font.pixelSize:15; verticalAlignment:Text.AlignVCenter; horizontalAlignment:Text.AlignHCenter }
            }
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: hero.width < 350 ? 1 : hero.width < 730 ? 2 : 4
        columnSpacing: 13; rowSpacing: 10
        component Tile: Panel {
            property string heading
            property string value
            property string glyph
            implicitHeight: 79
            RowLayout {
                anchors { fill:parent; margins:12 }
                spacing:9
                App.MissionIcon { visible:glyph!=="nightlight" || !Number.isFinite(hero.strip?.moonFraction); name:glyph;size:31; color:App.Palette.accent }
                Moon.MoonDisk {
                    visible:glyph==="nightlight" && Number.isFinite(hero.strip?.moonFraction)
                    Layout.preferredWidth:38; Layout.preferredHeight:38
                    fraction:hero.strip?.moonFraction??0
                    waxing:hero.strip?.moonWaxing??true
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing:2
                    Label { text:heading; font.pixelSize:13; font.bold:false; color:App.Palette.muted; Layout.fillWidth:true }
                    Label { text:value; font.pixelSize:18 }
                }
            }
        }
        Tile { glyph:"cloud"; heading: hero.marker ? "Cloud at peak" : "Cloud cover"; value:hero.cloud===null?"Unknown":hero.cloud+"%" }
        Tile {
            glyph:"nightlight"
            readonly property var phase: hero.strip?.moonFraction
            heading: !Number.isFinite(phase) ? "Moon" : phase < 0.005 ? "New Moon" : phase > 0.995 ? "Full Moon" :
                (hero.strip.moonWaxing ? "Waxing " : "Waning ")+(phase < .48 ? "crescent" : phase > .52 ? "gibbous" : "half Moon")
            value: Number.isFinite(phase) ? Math.round(phase*100)+"% lit" : "—"
        }
        Tile { glyph:"wb_twilight"; heading:"Sunset"; value:hero.strip?.sunsetLabel || "—" }
        Tile { glyph:"light_mode"; heading:"Sunrise"; value:hero.strip?.sunriseLabel || "—" }
    }
    Panel {
        implicitHeight: 99
        Label { x:17; y:13; text:"Night timeline"; font.pixelSize:16 }
        Row {
            visible:parent.width>465
            anchors.right:parent.right; anchors.rightMargin:17; y:15; spacing:14
            Repeater {
                model:["Daylight","Twilight","Dark"]
                Row {
                    required property int index
                    required property string modelData
                    spacing:7
                    Rectangle {
                        width:10; height:10; radius:5; y:3
                        color: App.Palette.observingMode==="normal" ? ["#eda75a","#916bb6","#456da8"][index] : App.Palette.accent
                        opacity: App.Palette.observingMode==="normal" ? 1 : [1,.6,.3][index]
                    }
                    Label { text:modelData; font.pixelSize:13; color:App.Palette.muted; font.bold:false }
                }
            }
        }
        Row {
            id: band
            x:17; y:48; width:parent.width-34; height:16
            readonly property var rows: hero.strip?.hours || []
            readonly property int first: Math.max(0,rows.findIndex(h=>Date.parse(h.time)>=Date.parse(hero.strip?.sunset))-1)
            readonly property int last: rows.findIndex(h=>Date.parse(h.time)>=Date.parse(hero.strip?.sunrise))
            readonly property var hours: last>first ? rows.slice(first,last) : rows
            Repeater {
                model: band.hours
                Item {
                    required property var modelData
                    required property int index
                    width: band.width/band.hours.length; height:16
                    Rectangle {
                        width:parent.width-1; height:16; radius:2
                        color: App.Palette.observingMode==="normal" ?
                            ({daylight:"#eda75a",twilight:"#916bb6",dark:"#294574"})[modelData.light] : App.Palette.accent
                        opacity: App.Palette.observingMode==="normal" ? 1 : modelData.light==="dark" ? .3 : modelData.light==="twilight" ? .6 : 1
                    }
                    Label {
                        y:21; visible:index%Math.ceil(62/parent.width)===0 && (band.width-parent.x)>65
                        text:modelData.label; font.family:"monospace"; font.pixelSize:12; color:App.Palette.muted; font.bold:false
                    }
                }
            }
        }
        Label { visible:!!band.hours.length; anchors.right:parent.right; anchors.rightMargin:17; y:69; text:hero.strip?.hours[band.last]?.label || ""; font.family:"monospace"; font.pixelSize:12; color:App.Palette.muted; font.bold:false }
        Rectangle {
            readonly property real fraction:(hero.sky.now-Date.parse(band.hours[0]?.time))/(3600000*band.hours.length)
            visible:fraction>=0 && fraction<1
            x:band.x+band.width*(visible?fraction:0); y:43; width:2; height:26; color:App.Palette.ink
            Rectangle { x:-3; width:8; height:8; radius:4; color:App.Palette.ink }
        }
    }
}
