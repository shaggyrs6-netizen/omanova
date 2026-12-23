import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../qml/Omanova" as App
import "../qml/Omanova/Navigation.js" as Nav

Rectangle {
    id: bar
    required property var host
    required property bool panorama
    signal choose(string key)
    property bool folded: false
    readonly property bool compact: folded || host.width < 940
    width: compact ? 60 : 184
    color: App.Palette.themed ? App.Palette.surface : "#091423"
    Rectangle { anchors.right: parent.right; height: parent.height; width: 1; color: host.line }
    component Entry: Button {
        id: button
        property string glyph
        property bool chosen: false
        width: list.width
        height: 44
        hoverEnabled: true
        ToolTip.visible: hovered && bar.compact
        ToolTip.text: text
        Accessible.name: text
        Accessible.description: chosen ? "Selected" : ""
        Accessible.selected:chosen
        onVisualFocusChanged: if (visualFocus) {
            if (y<railScroll.contentY) railScroll.contentY=y
            else if (y+height>railScroll.contentY+railScroll.height)
                railScroll.contentY=y+height-railScroll.height
        }
        background: Rectangle {
            radius: 8
            color: button.chosen ? (App.Palette.themed ? App.Palette.button : "#12313e") :
                button.hovered ? App.Palette.hover : "transparent"
            border.color: button.visualFocus ? bar.host.accent : "transparent"
            border.width: 2
            Rectangle {
                visible:button.chosen
                anchors.verticalCenter:parent.verticalCenter
                width:3;height:20;radius:2;color:bar.host.accent
            }
        }
        contentItem: Row {
            spacing: 10
            leftPadding: bar.compact ? 0 : 6
            App.MissionIcon {
                width: bar.compact ? parent.width : 22
                height: parent.height
                name: button.glyph
                size: 20
                color: button.chosen ? bar.host.accent : bar.host.muted
            }
            Text {
                height: parent.height
                visible: !bar.compact
                verticalAlignment: Text.AlignVCenter
                text: button.text
                color: button.chosen ? bar.host.accent : bar.host.ink
                font.pixelSize: 15
                font.weight: Font.Medium
            }
        }
    }
    Button {
        id: brand
        height: 72; width: parent.width
        Accessible.name:bar.host.width<940 ? "All tools" : bar.compact ? "Expand navigation" : "Collapse navigation"
        onClicked: {if(bar.host.width<940)tools.open();else bar.folded = !bar.folded}
        background: Rectangle { color: parent.visualFocus || parent.hovered ? App.Palette.hover : "transparent" }
        contentItem: Row {
            leftPadding: 8; spacing: 7
            Image { width: 36; height: parent.height; fillMode: Image.PreserveAspectFit; source: "../assets/omanova-logo.svg"; visible: App.Palette.observingMode === "normal" }
            Text { text: "◎"; font.pixelSize: 28; color: bar.host.accent; visible: App.Palette.observingMode !== "normal"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: "OMANOVA"; visible: !bar.compact; font.bold: true; font.letterSpacing: 2; font.pixelSize: 17; color: bar.host.ink; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Flickable {
        id:railScroll
        anchors { top: brand.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; topMargin: 7 }
        clip: true
        contentHeight: list.height
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        Column {
            id: list
            x: bar.compact ? 6 : 12
            width: bar.width - 2*x
            Repeater {
                model: [["overview","Tonight","dashboard"],["week","The Week Ahead","event"],["panorama","Horizon View","panorama"],["conditions","Conditions","partly_cloudy_night"],["star-chart","Sky Atlas","stars"],["moon","Astronomy","planet"],["orbit","Orbit","public"],["following","Launches","rocket_launch"],["events","Events","event"],["","OBSERVING",""],["my-night","My Night","checklist"],["imaging","Imaging","photo_camera"],["trips","My Horizon","landscape"],["equipment","Equipment","camera"],["universe","My Universe","public"],["log","Observing log","book"]]
                Entry {
                    required property var modelData
                    readonly property string key: modelData[0]
                    height: key ? 42 : 32
                    enabled: !!key
                    visible: key==="universe" ? bar.host.universeTrial : key==="week" ? bar.host.weekTrial : key==="imaging" ? bar.host.imagingEnabled : !Nav.page(key)?.extended || bar.host.extendedPages
                    text: key ? modelData[1] : ""; glyph: modelData[2]
                    chosen: bar.panorama ? key === "panorama" : (key==="moon" && bar.host.astronomy) || (key==="star-chart" && bar.host.atlas) || (key==="following" && bar.host.missions) || (key==="orbit" && bar.host.tracking) || bar.host.pageId === key
                    onClicked: bar.choose(key)
                    Text { visible: !parent.key && !bar.compact; x: 13; anchors.verticalCenter: parent.verticalCenter; text:"OBSERVING"; font.letterSpacing: 1.5; font.pixelSize: 11; color: bar.host.muted }
                }
            }
            Item { height: Math.max(8, bar.height - (bar.host.universeTrial ? 42 : 0) - 79 - 536 - 142 - (bar.host.weekTrial ? 42 : 0) - (bar.host.imagingEnabled ? 42 : 0)) }
            Entry { text: "All tools"; glyph: "apps"; onClicked: tools.open() }
            Entry { text: "Field Mode"; glyph: "nightlight"; visible: bar.host.extendedPages; onClicked: bar.choose("session") }
            Entry { text: "Settings"; glyph: "settings"; chosen: bar.host.pageId === "settings"; visible: bar.host.extendedPages; onClicked: bar.choose("settings") }
        }
    }
    function openTools() { tools.open() }
    Popup {
        id: tools
        x: bar.width; y: 8
        width: Math.min(600,bar.host.width-bar.width-6)
        height: bar.height-16; modal: true; focus: true
        background: Rectangle { color: App.Palette.surface; border.color: bar.host.line; radius: 12 }
        contentItem: ScrollView {
            clip: true
            contentWidth: availableWidth
            Column {
                width: parent.width
                Repeater {
                    model: Nav.groups
                    Column {
                        required property var modelData
                        width: tools.availableWidth
                        Text { padding: 10; text: parent.modelData.label;Accessible.role:Accessible.Heading; color: bar.host.accent; font.bold: true }
                        Flow {
                            width: parent.width; spacing: 6
                            Repeater {
                                model: Nav.sectionPages(parent.parent.modelData.id, bar.host.extendedPages)
                                App.ActionButton {
                                    required property var modelData
                                    text: modelData.label
                                    onClicked: { tools.close(); bar.choose(modelData.id) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
