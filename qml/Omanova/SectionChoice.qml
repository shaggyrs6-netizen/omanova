import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "." as App

Button {
    id: choice
    required property string symbol
    required property string heading
    required property string description
    required property bool current
    Layout.fillWidth:true
    implicitHeight:Math.max(68,copy.implicitHeight+20)
    leftPadding:10;rightPadding:10
    hoverEnabled:true
    focusPolicy:Qt.StrongFocus
    Accessible.name:heading
    Accessible.description:description
    Accessible.selected:current
    background:Rectangle {
        radius:9
        color:choice.current ? (App.Palette.themed?App.Palette.button:"#12313e") :
              choice.hovered ? App.Palette.hover : "transparent"
        border.width:choice.visualFocus?3:1
        border.color:choice.current || choice.visualFocus ? App.Palette.accent:"transparent"
    }
    contentItem:RowLayout {
        spacing:10
        Text {
            visible:choice.width>188
            text:choice.symbol;font.family:"Material Symbols Outlined";font.pixelSize:22
            color:choice.current?App.Palette.accent:App.Palette.muted
        }
        ColumnLayout {
            id:copy;spacing:4
            component Line: Text {
                Layout.fillWidth:true;Layout.minimumWidth:0
                wrapMode:Text.Wrap;textFormat:Text.PlainText
            }
            Line {text:choice.heading;font.bold:true;font.pixelSize:15;color:choice.current?App.Palette.accent:App.Palette.ink}
            Line {text:choice.description;color:App.Palette.muted;font.pixelSize:13}
        }
    }
}
