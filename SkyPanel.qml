import "./qml/Omanova" as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    required property var sky
    property string weekHint:""
    signal openWeek()
    property string selection: ""
    readonly property var selected: sky.events.find(event => event.id === selection) || sky.featured || sky.events[0] || null
    readonly property bool staleOrbit: selected?.confidence === "Stale orbit"
    readonly property bool geometryOnly: staleOrbit || sky.snapshotStale
    readonly property var window: sky.bestWindow(selected)
    Rectangle { anchors.fill: parent; color: App.Palette.background }
    readonly property color ink: App.Palette.ink
    readonly property color accent: App.Palette.accent
    readonly property color surface: App.Palette.surface

    component ThemedButton: App.MissionAction {}
    component SkyTab: TabButton {
        id: tab
        Accessible.selected:checked
        implicitHeight: 40
        contentItem: Text {
            text: tab.text
            color: tab.checked ? root.accent : App.Palette.muted
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius:8; border.width:tab.visualFocus ? 3 : 1
            color: tab.checked || tab.hovered ? App.Palette.hover : App.Palette.field
            border.color: tab.checked || tab.visualFocus ? root.accent : App.Palette.line
        }
    }

    function local(when) {
        return when ? Qt.formatDateTime(new Date(when), "ddd d MMM · HH:mm") : "—"
    }

    function position(point) {
        return point ? point.direction + " " + point.az + "° · " + point.el + "° up" : "—"
    }

    component Copy: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        color: root.ink
        font.family: "sans-serif"
        font.pixelSize: 14
    }
    component Heading: Copy {
        font.bold: true
        font.pixelSize: 18
    }
    component View: ScrollView {
        clip: true
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    }

    property alias tabIndex: tabs.currentIndex

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Image {
                Layout.preferredWidth:32;Layout.preferredHeight:26
                source:"assets/omanova-logo.svg";fillMode:Image.PreserveAspectFit
                visible:App.Palette.observingMode==="normal"
            }
            Heading { text:"OMANOVA";font.letterSpacing:2;Layout.fillWidth:false;font.pixelSize:17 }
            Copy {
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.sky.fixture ? "Sample · system time"
                     : (root.sky.data && root.sky.data.place ? root.sky.data.place.name + " · system time" : "Setup")
            }
        }

        ThemedButton {
            visible:!!root.weekHint;Layout.fillWidth:true
            text:root.weekHint;onClicked:root.openWeek()
        }
        TabBar {
            id: tabs
            spacing:4
            Layout.fillWidth: true
            background: Rectangle { color: App.Palette.background }
            SkyTab { text: root.width<500 ? "Now":"Now & Next" }
            SkyTab { text: root.width<500 ? "Sky":"Compass" }
            SkyTab { text: root.width<500 ? "Passes":"Upcoming" }
            SkyTab { text: root.width<500 ? "Cloud":"Conditions" }
            SkyTab { text: "Settings" }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: tabs.currentIndex
            View {
                ColumnLayout {
                    width: parent.width
                    spacing: 9
                    App.InstrumentCard {
                        visible:!!root.selected
                        spacing:5
                        RowLayout {
                            Layout.fillWidth:true
                            ColumnLayout {
                                Layout.fillWidth:true
                                spacing:5
                                Copy {
                                    text:root.geometryOnly?"STALE · INSPECT ONLY":root.window?"STATION PASS":"GEOMETRY ONLY"
                                    color:root.geometryOnly?App.Palette.warning:root.accent
                                    font.bold:true;font.letterSpacing:1.2;font.pixelSize:12
                                }
                                Heading {
                                    text:(root.selected?.name || "")+(root.window?"   ·   "+root.sky.countdown(root.window.start.time):"")
                                    font.pixelSize:22
                                }
                                Copy {
                                    text:root.window ? root.local(root.window.start.time)+" – "+Qt.formatDateTime(new Date(root.window.end.time),new Date(root.window.start.time).toDateString()===new Date(root.window.end.time).toDateString()?"HH:mm":"ddd HH:mm")
                                         :root.geometryOnly?"Viewing guidance unavailable":root.selected?.reason || ""
                                    color:App.Palette.muted
                                }
                                Copy {visible:!!root.window;text:root.window?"Look  "+root.position(root.window.start):"";font.bold:true}
                                Copy {visible:!!root.window;text:root.window?"Peak  "+root.position(root.window.peak)+" at "+Qt.formatDateTime(new Date(root.window.peak.time),"HH:mm"):""}
                                Copy {
                                    visible:!!root.window;text:"Weather · "+(root.window?.conditions?.label || "Unknown")
                                    color:root.window?.conditions?.label==="Favourable" ? root.accent:App.Palette.warning
                                }
                            }
                            Compass {
                                visible:root.width>=440
                                Layout.preferredWidth:162;Layout.preferredHeight:151
                                instrument:true
                                points:root.selected?.path || []
                                marker:root.window?.peak || null
                                highlightVisibility:!root.geometryOnly
                            }
                        }
                    }
                    Copy {
                        visible:!root.sky.data?.place
                        text:qsTr("Set a location in Settings to see the local sky.")
                    }
                    App.InstrumentCard {
                        Layout.fillWidth: true
                        spacing: 5
                        Copy {text:"TONIGHT";font.letterSpacing:1.6;font.bold:true;color:root.accent;font.pixelSize:12}
                        Copy { text: root.sky.nightOutlook.label; font.bold: true;font.pixelSize:17 }
                        Copy { text: root.sky.nightOutlook.detail; color: App.Palette.muted }
                    }
                    Copy {
                        visible: root.selected !== null
                        text: root.selected ? "Geometric rise   " + root.local(root.selected.start)
                             + "\nCulmination      " + root.local(root.selected.peak) + " · " + root.selected.culmination.el + "°"
                             + "\nGeometric set   " + root.local(root.selected.end) + " · " + root.selected.duration_s + "s total" : ""
                    }
                    Copy {
                        visible: root.selected !== null
                        text: root.selected ? "At culmination · "
                            + (root.selected.culmination.sunlit ? "station sunlit" : "station in shadow")
                            + " · " + (root.selected.culmination.sky_dark ? "sky dark enough" : "sky too bright") : ""
                    }
                    Copy {
                        visible: root.selected !== null
                        text: root.selected ? root.selected.confidence + " · elements " + root.selected.epoch_hours + "h from pass"
                            + (root.window ? " · " + root.window.conditions.label + " weather" : "") : ""
                    }
                    Copy {
                        text: root.sky.snapshotStale ? "Data stale · Refresh or check the worker."
                            : root.sky.data ? root.sky.data.status + " · updated " + root.local(root.sky.data.generated) : ""
                    }
                    ThemedButton {
                        text: "CelesTrak orbital source"
                        visible: root.selected !== null
                        onClicked: Qt.openUrlExternally("https://celestrak.org/norad/elements/table.php?GROUP=stations")
                    }
                }
            }
            View {
                ColumnLayout {
                    width: parent.width
                    Heading { text: root.selected ? root.selected.name + " · True north up" : "Sky compass" }
                    Compass {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 238
                        instrument:true;marker:root.window?.peak || null
                        points: root.selected ? root.selected.path : []
                        highlightVisibility: !root.geometryOnly
                    }
                    Copy { text: root.geometryOnly ? "Stale data · Geometric path only."
                        : "Thick line shows potential viewing geometry. Thin line shows the rest of the pass." }
                    Copy {
                        text: root.window ? "First look " + root.position(root.window.start)
                             + "  →  " + root.position(root.window.end) : "No usable viewing window for this selection."
                    }
                }
            }
            ListView {
                id: passes
                clip: true
                spacing: 3
                model: root.sky.events
                ScrollBar.vertical: ScrollBar {}
                delegate: ItemDelegate {
                    required property var modelData
                    width: ListView.view.width - 12
                    highlighted: root.selected && root.selected.id === modelData.id
                    background: Rectangle {radius:8;border.color:parent.visualFocus || parent.highlighted ? root.accent : App.Palette.line; color: parent.highlighted || parent.hovered ? App.Palette.hover : App.Palette.field }
                    onClicked: {
                        root.selection = modelData.id
                        tabs.currentIndex = 0
                    }
                    contentItem: Text {
                        textFormat: Text.PlainText
                        color: root.ink
                        font.family: "sans-serif"
                        font.pixelSize: 14
                        elide: Text.ElideRight
                        text: modelData.name + "   " + root.local(modelData.start) + "   " + modelData.culmination.el + "°   "
                             + (modelData.confidence === "Stale orbit" ? "Stale orbit" : root.sky.snapshotStale
                                ? "Data stale" : root.sky.bestWindow(modelData)?.conditions.label ?? "Geometric only")
                    }
                }
            }
            View {
                ColumnLayout {
                    width: parent.width
                    App.MissionHeading {
                        symbol:"partly_cloudy_night";label:"Station conditions"
                        title:root.window ? root.window.conditions.label : "Conditions unavailable"
                    }
                    Copy { text: root.sky.snapshotStale ? "Data stale · Refresh or check the worker."
                        : root.staleOrbit ? "Orbital elements are too old for a viewing recommendation."
                        : root.window ? root.window.conditions.reason : "Select a pass with a potential viewing window." }
                    Copy { text: "Stations · " + root.sky.orbitHealth.text
                        color: root.sky.orbitHealth.warning ? App.Palette.warning : App.Palette.muted }
                    Copy { text: "Weather · " + root.sky.weatherHealth.text
                        color: root.sky.weatherHealth.warning ? App.Palette.warning : App.Palette.muted }
                    Repeater {
                        model: root.window ? root.window.conditions.hours : []
                        delegate: Copy {
                            required property var modelData
                            text: root.local(modelData.time) + " · cloud " + (modelData.cloud_cover ?? "—")
                                + "% · visibility " + root.sky.formatDistance((modelData.visibility ?? NaN) / 1000, 1)
                                + " · precipitation " + (modelData.precipitation ?? "—") + " mm"
                                + "\nCloud low/mid/high " + (modelData.cloud_cover_low ?? "—") + "/"
                                + (modelData.cloud_cover_mid ?? "—") + "/" + (modelData.cloud_cover_high ?? "—") + "%"
                                + " · wind " + (modelData.wind_speed_10m ?? "—") + " km/h"
                        }
                    }
                    Copy { text: "Forecasts describe the area around the observing location. Trees, buildings and local cloud can affect the view." }
                    ThemedButton {
                        text: "Open-Meteo forecast source"
                        onClicked: Qt.openUrlExternally("https://open-meteo.com/")
                    }
                }
            }
            View {
                id: settingsScroll
                SettingsPage {
                    width: settingsScroll.availableWidth
                    sky: root.sky
                    compact: true
                }
            }
        }
    }
}
