import QtQuick
import "../../qml/Omanova" as App
Text {
    property bool muted:false
    textFormat:Text.PlainText
    color:muted?App.Palette.muted:App.Palette.ink
    font.pixelSize:15
    verticalAlignment:Text.AlignVCenter
    wrapMode:Text.WordWrap
}
