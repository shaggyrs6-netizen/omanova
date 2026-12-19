import QtQuick
import QtQuick.Controls
import "../../qml/Omanova" as App
ComboBox {
    id:choice
    implicitHeight:40
    implicitWidth:170
    palette.window:App.Palette.surface
    palette.button:App.Palette.field
    palette.highlight:App.Palette.hover
    background: Rectangle {color:App.Palette.field;radius:7;border.color:choice.activeFocus?App.Palette.accent:App.Palette.border}
    contentItem: Text {text:choice.displayText;font.pixelSize:15;color:App.Palette.ink;leftPadding:5;rightPadding:23;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
    indicator: Text {text:"⌄";color:App.Palette.accent;x:choice.width-24;y:6;font.pixelSize:18}
    delegate:ItemDelegate{
        required property string modelData
        width:choice.width
        contentItem:Text{text:modelData;elide:Text.ElideRight;color:App.Palette.ink;font.pixelSize:15}
        background:Rectangle{color:parent.hovered?App.Palette.hover:App.Palette.surface}
    }
}
