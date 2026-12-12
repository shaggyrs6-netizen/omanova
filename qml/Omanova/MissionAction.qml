import QtQuick
import "." as App

App.ActionButton {
    id: action
    property bool selected: false
    property bool primary: false
    implicitHeight: 40
    leftPadding: 13
    rightPadding: 13
    Accessible.description: selected ? qsTr("Selected") : ""
    contentItem: Text {
        text: action.text
        textFormat: Text.PlainText
        font.pixelSize: 14
        font.weight: action.primary || action.selected ? Font.DemiBold : Font.Normal
        color: !action.enabled ? App.Palette.muted : action.primary ? App.Palette.background :
               action.selected ? App.Palette.accent : App.Palette.ink
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
        radius: 9
        color: action.primary && action.enabled ? (action.hovered ? App.Palette.ink : App.Palette.accent) :
               action.hovered || action.down ? App.Palette.hover : action.selected ?
               (App.Palette.themed ? App.Palette.button : "#12313e") : App.Palette.field
        border.color: action.visualFocus ? (action.primary ? App.Palette.ink : App.Palette.accent) :
                      action.selected ? App.Palette.accent : App.Palette.line
        border.width: action.visualFocus ? 3 : 1
    }
}
