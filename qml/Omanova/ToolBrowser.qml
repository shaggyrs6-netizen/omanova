import "." as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

GridLayout {
    id: browser
    required property var entries
    required property string heading
    required property Component detail
    property bool mission: false
    property string symbol: ""
    property var label: row => row.name
    property var subtitle: row => ""
    property string selection: ""
    function key(row) { return JSON.stringify([row.id ?? "", label(row), subtitle(row)]) }
    readonly property int selectedIndex: Math.max(0, entries.findIndex(row => key(row) === selection))
    readonly property var selectedRow: entries[selectedIndex] ?? null
    visible: entries.length > 0
    Layout.fillWidth: true
    Layout.leftMargin: mission ? 22 : 18
    Layout.rightMargin: mission ? 22 : 18
    columns: width >= (mission?660:720) ? 2 : 1
    rowSpacing: 10
    columnSpacing: 12
    App.InstrumentCard {
        radius:browser.mission ? 13 : 5
        border.color:browser.mission || App.Palette.themed ? App.Palette.line : "#315b70"
        Layout.preferredWidth: browser.mission ? 315 : 270
        Layout.minimumWidth:browser.mission && browser.columns===2 ? 238 : 0
        RowLayout {
            Layout.fillWidth: true
            Text {visible:browser.mission;text:browser.symbol;font.family:"Material Symbols Outlined";font.pixelSize:21;color:App.Palette.accent}
            Text { Layout.fillWidth:true; text:browser.heading; color:App.Palette.ink; font.bold:true; font.pixelSize:18; wrapMode:Text.Wrap }
            Text { text:String(browser.entries.length); color:App.Palette.muted }
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, browser.columns === 2 ? 350 : 155)
            clip:true; spacing:4; model:browser.entries
            ScrollBar.vertical: ScrollBar {}
            delegate: Button {
                id: choice
                required property int index
                required property var modelData
                width:list.width
                implicitHeight:Math.max(42, contentItem.implicitHeight + 16)
                leftPadding:10; rightPadding:10
                readonly property bool current:index===browser.selectedIndex
                Accessible.name:[browser.label(modelData),browser.subtitle(modelData)].filter(Boolean).join(" · ")
                Accessible.selected:current
                onClicked:browser.selection=browser.key(modelData)
                background:Rectangle {
                    radius:browser.mission?9:5; color:choice.current || (browser.mission && choice.hovered)?App.Palette.hover:App.Palette.field
                    border.width:choice.visualFocus ? 3 : 1
                    border.color:choice.activeFocus||choice.current?App.Palette.accent:App.Palette.line
                }
                contentItem:ColumnLayout {
                    spacing:2
                    Text { Layout.fillWidth:true; text:browser.label(choice.modelData); color:browser.mission && choice.current ? App.Palette.accent : App.Palette.ink; font.bold:true; wrapMode:Text.Wrap; textFormat:Text.PlainText }
                    Text { Layout.fillWidth:true; text:browser.subtitle(choice.modelData); visible:!!text; color:App.Palette.muted; wrapMode:Text.Wrap; textFormat:Text.PlainText }
                }
            }
        }
    }
    ColumnLayout {
        Layout.fillWidth:true; Layout.minimumWidth:0; Layout.preferredWidth:650; Layout.alignment:Qt.AlignTop
        Repeater { model:browser.selectedRow?[browser.selectedRow]:[]; delegate:browser.detail }
    }
}
