import QtQuick
import QtQuick.Layouts
import "../../qml/Omanova" as App

ColumnLayout {
    id: timeline
    required property string origin
    required property var windows
    readonly property double start:Date.parse(origin)
    visible:Number.isFinite(start) && windows.length>0
    spacing:7
    function fraction(value) {
        return Math.max(0,Math.min(1,(Date.parse(value)-start)/86400000))
    }
    Text {
        text:qsTr("Local windows  ·  24 hours")
        color:App.Palette.muted; font.pixelSize:14
    }
    Rectangle {
        id: bar
        Layout.fillWidth:true;implicitHeight:14;radius:4;color:App.Palette.button
        Repeater {
            model:timeline.windows
            Rectangle {
                required property var modelData
                height:bar.height; radius:3
                x:bar.width*timeline.fraction(modelData.start)
                width:Math.max(0,bar.width*timeline.fraction(modelData.end)-x)
                color:App.Palette.accent
            }
        }
    }
    RowLayout {
        Layout.fillWidth:true
        Repeater {
            model:timeline.visible ? 5 : 0
            Text {
                required property int index
                Layout.fillWidth:true;Layout.preferredWidth:1
                horizontalAlignment:index===0 ? Text.AlignLeft:index===4?Text.AlignRight:Text.AlignHCenter
                text:Qt.formatDateTime(new Date(timeline.start+index*21600000),"HH:mm")
                font.pixelSize:12;color:App.Palette.muted
            }
        }
    }
}
