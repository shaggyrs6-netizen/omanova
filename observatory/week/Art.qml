import QtQuick
import "../moon" as Moon
import "../../qml/Omanova" as App
Item {
    id: art
    property int index:0
    property real fraction:.55
    property bool waxing:true
    clip:true
    Image {
        anchors.fill:parent
        visible:art.index!==11
        source:art.index===9?"../imaging/orion-art.png":art.index===10?"../imaging/survey/M31.jpg":"art/sky.png"
        sourceClipRect:art.index>=9?Qt.rect(0,0,0,0):Qt.rect(512*(art.index%3)+2,[2,343,662][Math.floor(art.index/3)],508,[336,313,359][Math.floor(art.index/3)])
        fillMode:Image.PreserveAspectCrop
        mipmap:true
    }
    Moon.MoonDisk {visible:art.index===11;anchors.centerIn:parent;height:Math.min(parent.width,parent.height)*.98;width:height;fraction:art.fraction;waxing:art.waxing}
    Rectangle {anchors.fill:parent;color:App.Palette.observingMode==="red"?"#dc360202":App.Palette.observingMode==="dim"?"#99000000":"transparent"}
}
