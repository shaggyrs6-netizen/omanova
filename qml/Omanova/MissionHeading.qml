import QtQuick
import QtQuick.Layouts
import "." as App

RowLayout {
    id: head
    property string symbol
    property string label
    property string title
    property string detail
    Layout.fillWidth:true
    spacing:15
    Rectangle {
        visible: head.width>320
        Layout.preferredWidth:66;Layout.preferredHeight:66
        radius:33
        color:App.Palette.field
        border.color:App.Palette.border
        Rectangle {
            anchors.centerIn:parent; width:54;height:54;radius:27
            color:App.Palette.hover
            Text {
                anchors.centerIn:parent
                font.family:"Material Symbols Outlined";font.pixelSize:33
                color:App.Palette.accent;text:head.symbol;textFormat:Text.PlainText
            }
        }
    }
    ColumnLayout {
        Layout.fillWidth:true;Layout.minimumWidth:0;spacing:4
        component Line:Text {
            Layout.fillWidth:true;Layout.minimumWidth:0
            textFormat:Text.PlainText;wrapMode:Text.Wrap
        }
        Line {visible:!!text;text:head.label.toUpperCase();font.letterSpacing:1.2;font.pixelSize:12;color:App.Palette.accent;font.bold:true}
        Line {text:head.title;font.bold:true;font.pixelSize:head.width<425?19:22;color:App.Palette.ink;Accessible.role:Accessible.Heading}
        Line {visible:!!text;text:head.detail;color:App.Palette.muted;font.pixelSize:14}
    }
}
