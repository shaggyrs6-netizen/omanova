import "../qml/Omanova" as App
import "../qml/Omanova/Tonight.js" as Tonight
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

App.InstrumentCard {
    id: card
    radius:13; border.color:App.Palette.line
    required property var context
    readonly property var night: context.current ? context.dataSet : null
    readonly property var hours: night?.hours ?? []
    readonly property var columns: [qsTr("Hour"), qsTr("Sky light"), qsTr("Moon"),
        qsTr("Cloud"), qsTr("Low"), qsTr("Mid"), qsTr("High"), qsTr("Seeing est."),
        qsTr("Transparency est."), qsTr("Dew risk")]
    readonly property var weights: [1.0, 1.15, .9, .65, .55, .55, .55, 1.2, 1.45, .85]
    readonly property real tableWidth: Math.max(825, grid.width)

    function percent(hour, key) {
        return context.weatherCurrent && Number.isFinite(hour[key]) ? Math.round(hour[key]) + "%" : "—"
    }
    function cells(hour, lowCloud) {
        const light = lowCloud ? qsTr("Dark · low cloud") : hour.light === "dark" ? qsTr("Dark") :
            hour.light === "twilight" ? qsTr("Twilight") : qsTr("Daylight")
        const seeing = hour.seeing === "Higher turbulence risk" ? qsTr("Higher risk") :
            hour.seeing === "Moderate turbulence risk" ? qsTr("Moderate risk") :
            hour.seeing === "Lower turbulence risk" ? qsTr("Lower risk") : "—"
        return [hour.label + " " + (hour.zoneAbbr ?? ""), light, hour.moonUp ? qsTr("Up") : qsTr("Below"),
            percent(hour, "cloud"), percent(hour, "cloudLow"), percent(hour, "cloudMid"), percent(hour, "cloudHigh"),
            context.weatherCurrent ? seeing : "—", context.weatherCurrent ? hour.transparency || "—" : "—",
            context.weatherCurrent ? hour.dewRisk || "—" : "—"]
    }

    component Caption: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.pixelSize: 14
        color: App.Palette.muted
    }
    RowLayout {
        Layout.fillWidth:true
        Caption {text:"Whole night";font.pixelSize:21;font.bold:true;color:App.Palette.ink}
        App.MissionAction {
            id:tableToggle
            checkable:true;selected:checked
            text:checked ? "Hide table" : "Hourly table"
            enabled:!!card.hours.length
        }
    }
    Caption {
        text: card.night ? qsTr("Sunset %1 · sunrise %2").arg(card.night.sunsetLabel || "—").arg(card.night.sunriseLabel || "—")
                         : card.context.error || qsTr("Calculating the selected night…")
    }
    NightProfile {
        Layout.fillWidth:true; visible:!!card.hours.length
        hours:card.hours; weatherCurrent:card.context.weatherCurrent
        now:card.context.skyModel.now
    }
    Caption {
        visible: !!card.night
        text: !card.context.weatherCurrent && card.night?.weatherFetched
            ? qsTr("Cached forecast expired or weather is off. Weather values are hidden.")
            : card.night?.weatherNote || ""
    }
    Caption {
        visible: !!card.night && tableToggle.checked
        text: qsTr("Cloud layers are percentages. Seeing and transparency are estimates. A dash means unknown.")
    }

    Flickable {
        id: grid
        Layout.fillWidth: true
        visible: tableToggle.checked && !!card.hours.length
        implicitHeight: table.implicitHeight + (contentWidth > width ? 12 : 0)
        contentWidth: card.tableWidth
        contentHeight: height
        clip: true
        flickableDirection: Flickable.HorizontalFlick
        ScrollBar.horizontal: ScrollBar { policy: grid.contentWidth > grid.width ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff }
        Column {
            id: table
            width: grid.contentWidth
            spacing: 1
            Repeater {
                model: [{ values: card.columns, header: true, lowCloud: false }].concat(card.hours.map(hour => {
                    const lowCloud = Tonight.isDarkLowCloud(hour, card.context.weatherCurrent)
                    return { values: card.cells(hour, lowCloud), header: false, lowCloud }
                }))
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: table.width
                    height: line.implicitHeight + 8
                    color: modelData.header ? App.Palette.button : index % 2 ? App.Palette.field : App.Palette.surface
                    Rectangle {
                        visible: row.modelData.lowCloud
                        width: 3
                        height: parent.height
                        color: App.Palette.good
                    }
                    Accessible.role: Accessible.StaticText
                    Accessible.name: modelData.header ? qsTr("Whole-night table headings")
                        : card.columns.map((name, i) => name + " " + modelData.values[i]).join(", ")
                    Row {
                        id: line
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: row.modelData.values
                            Text {
                                required property string modelData
                                required property int index
                                width: row.width * card.weights[index] / 8.85
                                leftPadding: 5
                                rightPadding: 4
                                text: modelData
                                color: row.modelData.header ? App.Palette.accent : App.Palette.ink
                                font.bold: row.modelData.header || (row.modelData.lowCloud && index === 1)
                                font.pixelSize: 13
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                            }
                        }
                    }
                }
            }
        }
    }
}
