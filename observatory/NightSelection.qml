import "../qml/Omanova" as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: bar
    required property var context
    property bool editing: false
    property string error: ""
    readonly property var places: [
        { id: "active", label: qsTr("Active location") },
        { id: "trip-home", label: qsTr("Trip Home") },
        { id: "trip-destination", label: qsTr("Trip destination") }
    ]
    spacing: 5

    function beginEdit() {
        site.currentIndex = places.findIndex(place => place.id === context.source)
        date.text = context.requestedNight
        error = ""
        editing = true
    }

    function apply() {
        error = ""
        if (context.select(places[site.currentIndex].id, date.text.trim())) editing = false
        else error = qsTr("Enter a date as YYYY-MM-DD, from 2000 to 2050.")
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8
        Text {
            textFormat: Text.PlainText
            font.pixelSize: 14
            color: App.Palette.ink
            width: Math.min(implicitWidth, parent.width)
            wrapMode: Text.Wrap
            text: bar.context.current
                ? qsTr("%1 · %2 · %3").arg(bar.context.dataSet.night).arg(bar.context.dataSet.placeName).arg(bar.context.dataSet.zone)
                : [bar.context.requestedNight || qsTr("Current night"),
                   bar.places.find(item => item.id === bar.context.source)?.label,
                   bar.context.error || qsTr("Loading…")].filter(Boolean).join(" · ")
            topPadding: 10
        }
        App.ActionButton {
            implicitHeight: 34
            text: bar.editing ? qsTr("Close") : qsTr("Night & location")
            onClicked: {
                if (!bar.editing) { bar.beginEdit(); return }
                bar.editing = !bar.editing
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        visible: bar.editing
        spacing: 8
        ComboBox {
            id: site
            model: bar.places
            textRole: "label"
            Accessible.name: qsTr("Shared observing location")
            implicitWidth: 166
            implicitHeight: 38
            palette.base: App.Palette.field
            palette.button: App.Palette.button
            palette.text: App.Palette.ink
            palette.buttonText: App.Palette.ink
            palette.window: App.Palette.surface
            palette.windowText: App.Palette.ink
            palette.highlight: App.Palette.hover
            palette.highlightedText: App.Palette.ink
            background: Rectangle { radius: 6; color: App.Palette.button; border.color: site.activeFocus ? App.Palette.accent : App.Palette.border }
        }
        TextField {
            id: date
            width: 153
            implicitHeight: 38
            maximumLength: 10
            placeholderText: qsTr("YYYY-MM-DD")
            Accessible.name: qsTr("Night date, or blank to follow the current night")
            color: App.Palette.ink
            placeholderTextColor: App.Palette.muted
            selectByMouse: true
            background: Rectangle { radius: 6; color: App.Palette.field; border.color: date.activeFocus ? App.Palette.accent : App.Palette.border }
            onAccepted: bar.apply()
        }
        App.ActionButton { implicitHeight: 38; text: qsTr("Apply"); onClicked: bar.apply() }
        App.ActionButton { implicitHeight: 38; text: qsTr("Use current night"); onClicked: { date.clear(); bar.apply() } }
    }
    Text {
        Layout.fillWidth: true
        visible: bar.editing
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: bar.error ? App.Palette.warning : App.Palette.muted
        text: bar.error || qsTr("For Tonight, Conditions, Sky Finder and My Night in this window.")
    }
}
