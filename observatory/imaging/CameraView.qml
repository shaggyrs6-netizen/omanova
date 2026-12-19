import QtQuick
import QtQuick.Controls
import "../../qml/Omanova" as App

Item {
    id: view
    required property var studio
    property bool overview: false
    property bool magnified: false
    clip: true
    readonly property bool art: studio.target.id==="M42" && !studio.survey
    readonly property real radians: studio.angle * Math.PI / 180
    readonly property real co: Math.abs(Math.cos(radians))
    readonly property real si: Math.abs(Math.sin(radians))
    // The local DSS cutouts use a square six-degree TAN projection.
    readonly property real span: 2*Math.tan(Math.PI/60)
    readonly property real rw: studio.kit.w / studio.kit.f
    readonly property real rh: studio.kit.h / studio.kit.f
    readonly property real scalePx: Math.min(width*.91/(co*rw+si*rh),height*.92/(co*rh+si*rw),
                 Math.max(width,height)/.067)*(magnified ? 1.45 : 1)
    readonly property color frameColor: overview ? "#73faff" : "#ffffff"
    Rectangle { anchors.fill:parent; color:"#030a15" }

    Image {
        id: photo
        source: view.art ? "orion-art.png" : "file://"+studio.dir+"/"+studio.target.id+".jpg"
        width: view.art ? Math.max(view.width/.884,view.height*1.5/.93) : view.scalePx*view.span
        height: width*(view.art ? 2/3 : 1)
        x:view.width/2-width*(view.art ? .442 : .5)
        y:view.height/2-height*(view.art ? .465 : .5)
        fillMode: Image.Stretch
        smooth: true
        mipmap: true
        opacity: App.Palette.observingMode==="normal" ? 1 : .25
        onStatusChanged: if(status===Image.Error) studio.notice="Survey cutout unavailable"
    }
    Canvas {
        id: guides
        anchors.fill:parent
        property real unit:view.art ? photo.width/.088 : view.scalePx
        property bool artistic:view.art
        property string targetId:studio.target.id
        property bool outlines:studio.outline
        onUnitChanged:requestPaint()
        onArtisticChanged:requestPaint()
        onTargetIdChanged:requestPaint()
        onOutlinesChanged:requestPaint()
        onPaint:{
            const c=getContext("2d");c.reset()
            const cx=width/2,cy=height/2
            if(view.overview){
                c.beginPath()
                for(let x=cx%84;x<width;x+=84){c.moveTo(x,0);c.lineTo(x,height)}
                for(let y=cy%84;y<height;y+=84){c.moveTo(0,y);c.lineTo(width,y)}
                c.strokeStyle="rgba(62,142,189,0.29)";c.lineWidth=.5;c.stroke()
                c.beginPath();c.moveTo(cx-12,cy);c.lineTo(cx+12,cy);c.moveTo(cx,cy-12);c.lineTo(cx,cy+12)
                c.strokeStyle="#8cfbff";c.lineWidth=1.3;c.stroke()
                function annotate(x,y,dx,dy,title){
                    if(y<19 || y>height-20)return
                    let tx=x+dx,ty=Math.max(22,y+dy)
                    c.beginPath();c.moveTo(x,y);c.lineTo(tx,ty);c.strokeStyle="#efefff";c.lineWidth=1;c.stroke()
                    c.beginPath();c.arc(x,y,2.8,0,Math.PI*2);c.fillStyle="white";c.fill()
                    c.textAlign=dx>0?"left":"right";c.font="bold 16px sans-serif"
                    c.lineWidth=3;c.strokeStyle="#091020";c.strokeText(title,tx+(dx>0?5:-5),ty+5)
                    c.fillText(title,tx+(dx>0?5:-5),ty+5)
                }
                annotate(cx+10,cy+9,54,-25,targetId)
                if(targetId==="M42"){
                    annotate(cx-unit*(artistic?.0048:.00072),cy-unit*(artistic?.0053:.0048),-51,-23,"M43")
                    annotate(cx-unit*(artistic?.0074:.0002),cy-unit*(artistic?.0155:.0105),-37,-30,"NGC 1977")
                }
            }
            if(outlines && !artistic){
                c.beginPath();c.arc(cx,cy,unit*Math.tan(studio.target.extent*Math.PI/360),0,Math.PI*2)
                c.setLineDash([5,5]);c.strokeStyle="#ffd185";c.lineWidth=1.6;c.stroke()
            }
        }
    }
    Rectangle {
        id: rect
        anchors.centerIn:parent
        width:view.scalePx*view.rw;height:view.scalePx*view.rh
        rotation:-studio.angle
        border.width:2;border.color:view.frameColor;color:"transparent";antialiasing:true
        Repeater {
            model:4
            Item {
                required property int index
                x:index%2?rect.width:0;y:index>=2?rect.height:0
                Rectangle {visible:!view.overview; x:-5;y:-5;width:10;height:10;color:"#091223";border.width:2;border.color:"white"}
                Rectangle { visible:view.overview;x:index%2?-27:8;y:index>=2?-10:8;width:19;height:2;color:view.frameColor }
                Rectangle { visible:view.overview;x:index%2?-10:8;y:index>=2?-27:8;width:2;height:19;color:view.frameColor }
            }
        }
        Repeater {
            model:studio.grid && !view.overview ? 4:0
            Rectangle {
                required property int index
                x:index<2?(index+1)*rect.width/3:0
                y:index<2?0:(index-1)*rect.height/3
                width:index<2?1:rect.width;height:index<2?rect.height:1
                color:"#78ffffff"
            }
        }
    }
    MouseArea {
        anchors.fill:parent
        enabled:!view.overview
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real origin
        function bearing(mx,my){return Math.atan2(height/2-my,mx-width/2)*180/Math.PI}
        onPressed: e=>origin=bearing(e.x,e.y)-studio.angle
        onPositionChanged:e=>{
            if(pressed && Math.hypot(e.x-width/2,e.y-height/2)>16)
                studio.angle=Math.round((bearing(e.x,e.y)-origin+540)%360-180)
        }
    }
    Text {
        anchors {left:parent.left;bottom:parent.bottom;margins:12}
        text:view.art?"Illustration  ·  M42":"DSS2 colour  ·  CDS HiPS2FITS  ·  N ↑  E ←"
        color:"#d4e7fc";font.pixelSize:12;style:Text.Outline;styleColor:"#050e1a"
    }
    App.MissionAction {
        visible: !view.overview
        anchors { left:parent.left;top:parent.top;margins:12 }
        text:view.magnified?"Fit frame":"Zoom in"
        onClicked:view.magnified=!view.magnified
    }
}
