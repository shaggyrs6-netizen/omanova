import "../../qml/Omanova" as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: page
    property int section: 0
    property var dataSet: null
    property string loadError: ""
    readonly property string tool: Quickshell.env("OMASKY_PLANETS_TOOL")
    Component.onCompleted: if (tool && snapshot.path) calculate.running = true
    spacing: 0

    function stamp(value, format) {
        return Qt.formatDateTime(new Date(value), format || "ddd d MMM · HH:mm")
    }
    function span(first, last) {
        const sameDay = new Date(first).toDateString() === new Date(last).toDateString()
        return stamp(first) + " – " + stamp(last, sameDay ? "HH:mm" : "ddd d MMM · HH:mm")
    }
    function position(item) {
        return qsTr("%1 · %2° up").arg(item.direction).arg(item.altitude)
    }
    function degrees(value) {
        return value.toLocaleString(Qt.locale(), 'f', 1) + "°"
    }

    component Copy: Text {
        Layout.fillWidth: true
        color: App.Palette.ink
        font.pixelSize: 15
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }
    component Heading: Copy {
        font.pixelSize: 23
        font.bold: true
    }
    component Card: App.MissionPanel {
        Layout.fillWidth: true
        Layout.leftMargin: 22
        Layout.rightMargin: 22

    }

    component ViewTab: TabButton {
        id: tab
        implicitHeight: 44
        contentItem: Text {
            text: tab.text
            color: tab.checked ? App.Palette.ink : App.Palette.muted
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: tab.width < 150 ? 12 : 15
            wrapMode:Text.Wrap
            font.bold: tab.checked
        }
        background: Rectangle {
            color: tab.checked ? App.Palette.button : tab.hovered ? App.Palette.surface : App.Palette.background
            border.color: tab.visualFocus ? App.Palette.accent : App.Palette.line
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 2
                color: tab.checked ? App.Palette.accent : "transparent"
            }
        }
    }

    FileView {
        id: snapshot
        printErrors: false
        path: Quickshell.env("OMASKY_PLANETS")
        onLoaded: {
            try { page.dataSet = JSON.parse(text()) }
            catch (error) { page.loadError = qsTr("Could not read the planet calculations.") }
        }
        onLoadFailed: if (!page.tool) page.loadError = qsTr("Could not load the planet calculations.")
    }

    Process {
        id: calculate
        command: [page.tool + "/.venv/bin/python", page.tool + "/observatory/planets/planets.py",
            snapshot.path, Quickshell.env("OMASKY_FIXTURE") === "1" ? "fixture" : "live"]
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        stderr: StdioCollector { id: diagnostics }
        onExited: function(code) {
            if (code === 0) snapshot.reload()
            else page.loadError = diagnostics.text.trim() || qsTr("Planet calculation unavailable.")
        }
    }

    TabBar {
        Layout.fillWidth: true
        Layout.leftMargin: 22
        Layout.rightMargin: 22
        currentIndex: page.section
        onCurrentIndexChanged: {
            page.section = currentIndex
            scroll.contentItem.contentY = 0
        }
        background: Rectangle { color: App.Palette.background }
        ViewTab { text: qsTr("Next 24 hours") }
        ViewTab { text: qsTr("Pairings · 30 days") }
        ViewTab { text: qsTr("Jupiter’s moons") }
    }

    ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        clip: true

        ColumnLayout {
            width: scroll.availableWidth
            spacing: 12
            Copy {
                visible: page.section !== 2
                Layout.leftMargin:22;Layout.rightMargin:22;Layout.topMargin:12
                color: App.Palette.muted
                text: page.loadError || (!page.dataSet ? qsTr("Loading viewing windows…") :
                    page.section === 0
                    ? qsTr("The five naked-eye planets. Windows require the planet to be at least 10° up and the Sun at least 6° below the horizon. Clouds and obstructions can affect the view.")
                    : qsTr("Close approaches within 5° for two planets or 8° for a Moon–planet pair. The closest approach is measured from Earth’s centre. Local windows use your observing point and the same darkness and height limits."))
            }

            Loader {
                Layout.fillWidth: true
                active: page.section === 2
                visible: active
                sourceComponent: JupiterMoons { runtime: page.tool }
            }

            App.ToolBrowser {
        mission:true; symbol:"public"
                heading: qsTr("Planets")
                subtitle:row=>row.windows.length ? page.span(row.windows[0].start,row.windows[0].end) : qsTr("No local window")
                entries: page.section === 0 ? (page.dataSet?.highlights || []).slice().sort((a,b)=>
                    (Date.parse(a.windows[0]?.start)||Infinity)-(Date.parse(b.windows[0]?.start)||Infinity)) : []
                detail: Card {
                    Layout.leftMargin:0;Layout.rightMargin:0
                    id: planet
                    required property var modelData
                    implicitHeight: planetDetails.implicitHeight + 32
                    ColumnLayout {
                        id: planetDetails
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 6
                        App.SkyPortrait {
                            subject:planet.modelData.name; title:subject; caption:"PLANET"
                            detail:planet.modelData.windows.length ? "Local viewing window" : "Outside the viewing limits"
                        }
                        Copy {
                            visible: !planet.modelData.windows.length
                            text: qsTr("No suitable window in the next 24 hours.")
                            color: App.Palette.muted
                        }
                        PlanetTimeline {
                            Layout.fillWidth:true
                            origin:page.dataSet?.computed || ""
                            windows:planet.modelData.windows
                        }
                        Repeater {
                            model: planet.modelData.windows
                            delegate: ColumnLayout {
                                id: period
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4
                                Copy {
                                    color: App.Palette.accent
                                    text: page.span(period.modelData.start, period.modelData.end)
                                }
                                App.LookBearing {
                                    point:period.modelData
                                    label:qsTr("Highest around %1").arg(page.stamp(period.modelData.time,"HH:mm"))
                                }
                            }
                        }
                    }
                }
            }

            App.ToolBrowser {
        mission:true; symbol:"public"
                heading: qsTr("Conjunctions")
                entries: page.section === 1 ? page.dataSet?.pairings ?? [] : []
                subtitle: row => page.stamp(row.peak)
                detail: Card {
                    Layout.leftMargin:0;Layout.rightMargin:0
                    id: pairing
                    required property var modelData
                    readonly property var viewing: modelData.window
                    implicitHeight: pairDetails.implicitHeight + 32
                    ColumnLayout {
                        id: pairDetails
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 6
                        Heading { text: pairing.modelData.name }
                        Copy {text:pairing.viewing ? "Local viewing opportunity" : "No local window";color:pairing.viewing?App.Palette.accent:App.Palette.warning}
                        Copy {
                            color: App.Palette.muted
                            text: qsTr("Closest approach · %1 · %2 apart")
                                .arg(page.stamp(pairing.modelData.peak))
                                .arg(page.degrees(pairing.modelData.separation))
                        }
                        Copy {
                            color: pairing.viewing ? App.Palette.accent : App.Palette.warning
                            text: pairing.viewing
                                ? qsTr("Local window · %1").arg(page.span(pairing.viewing.start, pairing.viewing.end))
                                : qsTr("No suitable local viewing window near this pairing.")
                        }
                        Copy {
                            visible: !!pairing.viewing
                            text: pairing.viewing ? qsTr("Look around %1 · %2 apart")
                                .arg(page.stamp(pairing.viewing.time)).arg(page.degrees(pairing.viewing.separation)) : ""
                            font.bold: true
                        }
                        Repeater {
                            model: pairing.viewing?.positions ?? []
                            delegate: App.LookBearing {
                                required property var modelData
                                point:modelData;label:modelData.name
                            }
                        }
                    }
                }
            }

            Copy {
                visible: page.section === 1 && page.dataSet && !page.dataSet.pairings.length
                Layout.leftMargin:22;Layout.rightMargin:22;Layout.topMargin:12
                text: qsTr("No close pairings meet these limits in the next 30 days.")
            }
            Item { implicitHeight: 12 }
        }
    }
}
