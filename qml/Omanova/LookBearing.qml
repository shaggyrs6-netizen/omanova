import QtQuick
import QtQuick.Layouts
import "." as App

Rectangle {
    id: root
    required property var point
    required property string label
    readonly property real bearing: point?.azimuth ?? 0
    Layout.fillWidth:true
    implicitHeight:body.implicitHeight+20
    radius:10;color:App.Palette.field
    RowLayout {
        id:body
        anchors {left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;margins:12}
        spacing:14
        Rectangle {
            Layout.preferredWidth:44;Layout.preferredHeight:44
            radius:22;color:"transparent";border.color:App.Palette.border
            Text {
                anchors.centerIn:parent
                text:"navigation";font.family:"Material Symbols Outlined";font.pixelSize:27
                rotation:root.bearing;color:App.Palette.accent
            }
        }
        ColumnLayout {
            Layout.fillWidth:true;spacing:3
            Text {Layout.fillWidth:true;text:root.label;wrapMode:Text.Wrap;textFormat:Text.PlainText;font.pixelSize:14;color:App.Palette.muted}
            Text {
                Layout.fillWidth:true;wrapMode:Text.Wrap;textFormat:Text.PlainText;font.pixelSize:18;font.bold:true;color:App.Palette.ink
                text:root.point ? root.point.direction+"  ·  "+root.bearing+"° true  ·  "+root.point.altitude+"° up" : "—"
            }
        }
    }
}
