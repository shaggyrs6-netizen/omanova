import QtQuick
import "../moon" as Moon
Rectangle {
    id:photo
    required property var subject
    readonly property int art:subject?.art??-1
    property bool dimmed:false
    readonly property bool lunar:subject?.group==="Lunar phases"
    property int phase:["New Moon","Waxing crescent","First quarter","Waxing gibbous","Full Moon","Waning gibbous","Last quarter","Waning crescent"].indexOf(subject?.key??"")
    color:"#030d1a";clip:true
    Image {
        anchors.fill:parent
        visible:!photo.lunar
        source:photo.art<0?"art/atlas.png":"art/subjects.png"
        sourceClipRect:photo.art<0?Qt.rect(0,1,1586,492):Qt.rect(384*(photo.art%4)+2,[2,323,642][Math.floor(photo.art/4)],380,photo.art>=8?378:315)
        fillMode: Image.PreserveAspectCrop
        mipmap:true
        opacity:photo.dimmed?.47:1
    }
    Moon.MoonDisk {visible:photo.lunar;anchors.centerIn:parent;width:Math.min(parent.width,parent.height)*.87;height:width;fraction:[0,.16,.5,.84,1,.84,.5,.16][photo.phase]??0;waxing:photo.phase<5}
    Text {
        visible:photo.art<0&&!photo.lunar
        anchors.centerIn:parent;anchors.verticalCenterOffset:-parent.height*.09
        color:photo.dimmed?"#a3b4cb":"#96edf6"
        text:photo.subject?.group==="Messier"?photo.subject.key:"✧"
        font.pixelSize:Math.min(58,parent.height*.31,parent.width*.31)
    }
}
