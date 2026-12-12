import "../../qml/Omanova" as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: ui
    spacing: 12
    property var lunar: null
    property var formatDistance: (km, digits) => km.toLocaleString(Qt.locale(), 'f', digits) + " km"
    readonly property color ink: App.Palette.ink
    readonly property color muted: App.Palette.muted
    readonly property color cyan: App.Palette.accent
    readonly property int gutter: width < 650 ? 15 : 22
    readonly property var full: lunar?.full || null
    readonly property bool named: Quickshell.env("OMASKY_NAMED_MOONS") === "1"

    function when(value, format) {
        return value ? Qt.formatDateTime(new Date(value), format || "ddd d MMM · HH:mm") : "Unavailable"
    }
    function interval(start, end) {
        const sameDay = new Date(start).toDateString() === new Date(end).toDateString()
        return when(start) + " – " + when(end, sameDay ? "HH:mm" : "ddd d MMM · HH:mm") + " local"
    }
    function percent(value) {
        return value > 0 && value < 0.01 ? "<1%" : Math.round(value * 100) + "%"
    }

    component Copy: Text {
        Layout.fillWidth: true
        color: ui.ink
        font.family: "sans-serif"
        font.pixelSize: 14
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }
    component Tag: Copy {
        color: ui.muted
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 1.1
    }
    component Rule: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: App.Palette.line
    }
    component ViewingList: ColumnLayout {
        id: list
        property var windows: []
        spacing: 10
        Repeater {
            model: list.windows
            delegate: ColumnLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: 4
                Rule {}
                Copy { text: ui.interval(row.modelData.start.time, row.modelData.end.time); color: ui.cyan }
                Copy {
                    text: "Start " + row.modelData.start.direction + " · " +
                        "Highest " + row.modelData.peak.direction + " at " + ui.when(row.modelData.peak.time, "HH:mm") +
                        " · " + Math.round(row.modelData.peak.el) + "° up · " + ui.percent(row.modelData.illumination) + " lit"
                    color: ui.muted
                }
            }
        }
        Copy { visible: !list.windows.length; text: "No darker-sky window found in this range."; color: ui.muted }
    }

    FileView {
        id: snapshot
        printErrors: false
        path: Quickshell.env("OMASKY_MOON")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { ui.lunar = JSON.parse(text()) }
            catch (error) { ui.lunar = null }
        }
    }

    readonly property string tool: Quickshell.env("OMASKY_MOON_TOOL")
    property string loadMessage: ""
    Component.onCompleted: {
        if (tool && snapshot.path) calculate.running = true
    }
    Process {
        id: calculate
        command: [ui.tool + "/.venv/bin/python", ui.tool + "/observatory/moon/moon.py",
            snapshot.path, Quickshell.env("OMASKY_FIXTURE") === "1" ? "fixture" : "live"]
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        stderr: StdioCollector { id: diagnostics }
        onExited: function(code) {
            if (code === 0) snapshot.reload()
            else ui.loadMessage = diagnostics.text.trim() || "Moon calculation unavailable"
        }
    }
    Copy {
        visible: calculate.running || !!ui.loadMessage
        Layout.leftMargin: ui.gutter; Layout.rightMargin: ui.gutter
        text: calculate.running ? "Calculating lunar positions…" : ui.loadMessage
        color: ui.muted
    }
    function summary() {
        return { fixture: lunar?.fixture, phase: lunar?.phase, illumination: lunar?.illumination,
            full: full?.time, fullBelowHorizon: full ? full.el < 0 : null, windows: full?.windows.length,
            fullName: named ? full?.name : undefined, fullSize: named ? full?.size : undefined,
            nextRise: lunar?.horizon?.rise?.time,
            currentDisk: [currentDisk.width, currentDisk.height], fullDisk: [fullDisk.width, fullDisk.height] }
    }
    Copy {
        Layout.leftMargin:ui.gutter;Layout.rightMargin:ui.gutter
        text:ui.loadMessage || (ui.lunar ? "Phase at "+ui.when(ui.lunar.computed)+" local" : "Calculating the Moon…")
        color:ui.loadMessage ? App.Palette.warning : ui.muted
    }
    GridLayout {
        Layout.fillWidth: true
        Layout.leftMargin: ui.gutter; Layout.rightMargin: ui.gutter
        columns: width < 600 ? 1 : 2
        columnSpacing: 12
        rowSpacing: 18
        App.MissionPanel {
            instrument:true
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: Math.max(290,phaseBody.implicitHeight+28)
            Layout.fillHeight:true

            ColumnLayout {
                id:phaseBody
                anchors.fill: parent
                anchors.margins: 13
                spacing: 3
                Tag { text: "CURRENT PHASE"; color:ui.cyan }
                Copy { text: ui.lunar?.phase || "Calculating…"; font.pixelSize: 25; font.weight: Font.DemiBold }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    MoonDisk {
                        id: currentDisk
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.preferredWidth: 180
                        Layout.minimumHeight: 140
                        fraction: ui.lunar?.illumination || 0
                        waxing: ui.lunar?.waxing ?? true
                    }
                    ColumnLayout {
                        Layout.preferredWidth: 108
                        Copy { text: ui.lunar ? ui.percent(ui.lunar.illumination) : "—"; font.pixelSize: 32; color: ui.cyan }
                        Tag { text: "ILLUMINATED" }
                    }
                }
                Copy {
                    text: !ui.lunar ? "" : ui.lunar.position.el < 0 ? "Below your horizon at calculation time" :
                        "At calculation time · " + ui.lunar.position.direction + " · " + Math.round(ui.lunar.position.el) + "° above horizon"
                    color: ui.muted
                }
            }
        }
        App.InstrumentCard {
            radius:13; border.color:App.Palette.line
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.fillHeight:true
            spacing: 9
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                MoonDisk {
                    id: fullDisk
                    Layout.preferredWidth: 70; Layout.preferredHeight: 70
                    fraction: 1
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Tag { text: "NEXT FULL MOON"; color: ui.cyan }
                    Copy {
                        text: (ui.named && ui.full?.name) || ui.when(ui.full?.time) + " local"
                        font.pixelSize: 25; font.weight: Font.DemiBold
                    }
                    Copy {
                        visible: ui.named && !!ui.full?.size
                        text: visible ? ui.full.size + " · " + ui.formatDistance(ui.full.distanceKm, 0) : ""
                        color: ui.cyan
                    }
                }
            }
            Copy {
                visible: ui.named && !!ui.full
                text: "Exact phase · " + ui.when(ui.full?.time) + " local"
                color: ui.muted
            }
            Copy {
                text: !ui.full ? "Calculating…" : ui.full.el < 0 ? "Below your horizon at the exact full moon." :
                    "Above your horizon at the exact full moon · " + ui.full.direction + " · " +
                    Math.round(ui.full.el) + "° up" + (ui.full.dark ? "." : " · sky still bright.")
                color: ui.muted
            }
            Rule {}
            Copy { text: "Next moonrise · " + ui.when(ui.lunar?.horizon?.rise?.time) +
                    (ui.lunar?.horizon?.rise ? " · " + ui.lunar.horizon.rise.direction : "") }
            Copy { text: "Next moonset · " + ui.when(ui.lunar?.horizon?.set?.time) +
                    (ui.lunar?.horizon?.set ? " · " + ui.lunar.horizon.set.direction : "") }
        }
    }
    GridLayout {
        Layout.fillWidth:true;Layout.leftMargin:ui.gutter;Layout.rightMargin:ui.gutter
        columnSpacing:10;rowSpacing:10
        columns:width>=780?4:width>=420?2:1
        Repeater {
            model:ui.lunar?.phases || []
            App.MissionPanel {
                id:phaseCard
                required property var modelData
                Layout.fillWidth:true;Layout.preferredWidth:1
                implicitHeight:Math.max(86,phaseRow.implicitHeight+20)
                RowLayout {
                    id:phaseRow
                    anchors {left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;margins:10}
                    MoonDisk {
                        Layout.preferredHeight:52;Layout.preferredWidth:52
                        fraction:phaseCard.modelData.name==="Full Moon"?1:phaseCard.modelData.name==="New Moon"?0:.5
                        waxing:phaseCard.modelData.name==="First Quarter"
                    }
                    ColumnLayout {
                        Layout.fillWidth:true
                        Copy {text:phaseCard.modelData.name;font.bold:true}
                        Copy {text:ui.when(phaseCard.modelData.time,"d MMM · HH:mm");color:ui.muted;font.pixelSize:13}
                    }
                }
            }
        }
    }
    property bool aroundFull:false
    App.InstrumentCard {
        radius:13;border.color:App.Palette.line
        Layout.leftMargin:ui.gutter;Layout.rightMargin:ui.gutter
        Flow {
            Layout.fillWidth:true;spacing:8
            App.MissionAction {text:"Next viewing windows";selected:!ui.aroundFull;onClicked:ui.aroundFull=false}
            App.MissionAction {text:"Around full Moon";selected:ui.aroundFull;onClicked:ui.aroundFull=true}
        }
        ViewingList { Layout.fillWidth:true;windows:ui.aroundFull ? ui.full?.windows || [] : ui.lunar?.nextWindows || [] }
        Copy {
            visible:ui.named && ui.aroundFull
            text:"Names follow common North American usage. Supermoon and micromoon use the nearest and farthest 10% of the orbit’s distance range around full phase."
            color:ui.muted;font.pixelSize:12
        }
    }
    Copy {
        Layout.leftMargin: ui.gutter; Layout.rightMargin: ui.gutter; Layout.bottomMargin: ui.gutter
        text: "Darker-sky windows use Moon ≥5° and Sun ≤−6°. A thin crescent can be hard to spot. Cloud and terrain are not included. Disk shows phase, not its tilt in your sky."
        color: ui.muted
        font.pixelSize: 12
    }
}
