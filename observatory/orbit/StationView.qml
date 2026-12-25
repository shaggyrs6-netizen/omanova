import QtQuick
import QtQuick.Layouts
import "../../qml/Omanova" as App

GridLayout {
    id: view
    required property var dataSet
    required property var station
    required property bool expired
    required property var formatDistance
    property bool flat: false
    property bool follow: true
    signal selectStation(int index)
    readonly property var position: station?.usable && !expired ? station : null
    readonly property color tint: station?.name === "Tiangong" ? App.Palette.warning : App.Palette.accent
    columns: width >= 700 ? 2 : 1
    rowSpacing: 12
    columnSpacing: 12

    component Readout: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        color: App.Palette.ink
        wrapMode: Text.Wrap
        font.pixelSize: 15
    }

    App.MissionPanel {
        instrument: true
        Layout.fillWidth: true
        Layout.preferredWidth: 495
        Layout.minimumWidth: 0
        implicitHeight: view.columns === 2 ? 425 : 340
        RowLayout {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 14 }
            Readout {
                text: view.flat || !view.position ? qsTr("Ground track") :
                      view.follow ? qsTr("Following %1").arg(view.station.name) : qsTr("Observer view")
                font.bold:true; font.pixelSize:16
            }
            App.MissionAction {
                visible:!view.flat && !!view.position
                text:view.follow ? qsTr("Centre on site") : qsTr("Follow station")
                onClicked:view.follow=!view.follow
            }
            App.MissionAction {
                text: view.flat ? qsTr("Globe") : qsTr("Flat map")
                onClicked: view.flat = !view.flat
            }
        }
        OrbitGlobe {
            anchors { fill: parent; topMargin: 52; bottomMargin: 36 }
            visible: !view.flat
            observer: view.dataSet?.observer || null
            overview: true
            followStation: view.follow
            accent: view.tint
            sample: view.position
            selected: view.position ? {track:view.position.track, pass:[]} : null
        }
        GroundMap {
            anchors { fill: parent; topMargin: 62; bottomMargin: 38; leftMargin: 12; rightMargin: 12 }
            visible: view.flat
            observer: view.dataSet?.observer || null
            sample: view.position
            accent: view.tint
            selected: view.position ? {track:view.position.track, pass:[]} : null
        }
        Readout {
            anchors { left: parent.left; bottom: parent.bottom; right: parent.right; margins: 14 }
            color: App.Palette.muted
            font.pixelSize: 13
            text: view.dataSet?.place || qsTr("No location")
        }
    }
    App.MissionPanel {
        Layout.fillWidth: true
        Layout.preferredWidth: 345
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignTop
        implicitHeight: Math.max(425, info.implicitHeight + 36)
        ColumnLayout {
            id: info
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 18 }
            spacing: 11
            Flow {
                Layout.fillWidth: true
                spacing: 7
                Repeater {
                    model: view.dataSet?.stations || []
                    App.MissionAction {
                        required property int index
                        required property var modelData
                        text: modelData.name
                        selected: view.station?.name === modelData.name
                        onClicked: view.selectStation(index)
                    }
                }
            }
            Readout {
                text: view.station?.name || qsTr("No station data")
                font.pixelSize: 28; font.bold: true
            }
            Readout {
                text: !view.position ? qsTr("Position unavailable · check orbital data") :
                      view.position.el > 0 ? qsTr("Above the geometric horizon") : qsTr("Below the geometric horizon")
                color: view.position ? view.tint : App.Palette.warning
                font.bold: true
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: App.Palette.line }
            GridLayout {
                visible: !!view.position
                columns: 2; rowSpacing: 9; columnSpacing: 15
                Readout { text: qsTr("Bearing"); color: App.Palette.muted }
                Readout { text: qsTr("Elevation"); color: App.Palette.muted }
                Readout { text: view.position ? view.position.az.toFixed(1)+"°" : ""; font.pixelSize: 21; font.bold: true }
                Readout { text: view.position ? view.position.el.toFixed(1)+"°" : ""; font.pixelSize: 21; font.bold: true }
            }
            Readout {
                visible: !!view.position
                text: view.position ? qsTr("Slant range   %1").arg(view.formatDistance(view.position.slant,0)) : ""
            }
            Readout {
                visible: !!view.position
                text: (view.position?.sunlit ? qsTr("Station sunlit") : qsTr("Station in shadow")) +
                      (view.position?.skyDark ? qsTr(" · Dark sky") : qsTr(" · Bright sky"))
            }
            Readout { text: qsTr("Visibility unconfirmed"); color: App.Palette.warning }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: App.Palette.line }
            Readout {
                text: view.station ? qsTr("Element epoch   %1\nAge   %2 h").arg(view.station.epoch).arg(view.station.ageHours.toFixed(1)) : ""
                color: App.Palette.muted; font.pixelSize: 13
            }
        }
    }
}
