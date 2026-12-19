import QtQuick
import QtQuick.Controls
import Quickshell
import "../../qml/Omanova" as App
import "../orbit" as Orbit
import "Watch.js" as W

FloatingWindow {
    id: desk
    required property var watch
    title:"OMANOVA · Mission Control · Orbital Watch"
    color:"#040b18";implicitWidth:1320;implicitHeight:790;minimumSize:Qt.size(680,490)
    property real turn:0
    property bool moving:true
    property bool paths:true
    readonly property real lon:watch.facing+turn
    readonly property real u:Math.min(width/1260,height/760)
    Timer {running:desk.visible&&desk.moving;repeat:true;interval:50;onTriggered:desk.turn+=.045}
    onVisibleChanged:if(!visible)watch.showDesk=false
    Shortcut {sequence:"Escape";onActivated:watch.showDesk=false}
    Image {anchors.fill:parent;source:"../../mission-control/assets/cosmos.png";fillMode:Image.PreserveAspectCrop}
    component Type:Text {color:"#f1f7ff";textFormat:Text.PlainText;font.pixelSize:Math.max(14,18*desk.u)}
    component Mono: Type {font.family:"monospace";font.letterSpacing:1.5;color:"#73efef";font.pixelSize:Math.max(12,16*desk.u)}
    Item {
        id:world
        width:Math.min(parent.width*.715,parent.height*1.02);height:width
        anchors.centerIn:parent;anchors.horizontalCenterOffset:parent.width*.145
        ShaderEffect {
            id:disc;anchors.fill:parent
            visible:GraphicsInfo.api!==GraphicsInfo.Software&&status!==ShaderEffect.Error
            property real longitude:desk.lon
            property vector3d solar:Qt.vector3d(.58,-.78,.23)
            property real demo:1
            property real glow:1
            property var daylight:Image{visible:false;source:"../../mission-control/assets/earth.jpg"}
            property var night:Image{visible:false;source:"../../mission-control/assets/night-3600.jpg"}
            fragmentShader:"earth.frag.qsb"
        }
        Orbit.OrbitGlobe {anchors.fill:parent;visible:!disc.visible;hideObserver:true;observer:({lon:desk.lon,lat:20})}
        TrackLayer {
            id:track;anchors.fill:parent;longitude:desk.lon;latitude:20;radius:width*(disc.visible?.436:.455)
            home:watch.dataSet?.site??({lat:0,lon:0})
            objects:desk.paths?watch.layers:[];choice:watch.current?.id??0;seconds:watch.seconds
            onPicked:n=>watch.selectId(n)
            onTurn:d=>{desk.moving=false;desk.turn+=d}
        }
    }
    Column {
        x:desk.width*.04;y:desk.height*.06;spacing:6*desk.u
        Row {
            spacing:14*desk.u
            Image {source:"../../assets/omanova-logo.svg";width:64*desk.u;height:width*.78}
            Column {
                Type {text:"OMANOVA";font.letterSpacing:6*desk.u;font.pixelSize:28*desk.u;font.bold:true}
                Mono {text:"MISSION CONTROL"}
            }
        }
        Item {height:14*desk.u;width:1}
        Mono {text:"ORBITAL WATCH   /   "+watch.clockLabel}
        Type {text:watch.current?.name??"";font.pixelSize:Math.min(40,435/Math.max(1,text.length))*desk.u;font.bold:true}
        Type {text:"NORAD "+(watch.current?.id??0)+"   ·   "+Math.round(watch.marker[2])+" km"}
        SkyScope {
            width:280*desk.u;height:width
            rows:watch.all.filter(r=>watch.layers.some(o=>o.id===r.id))
            choice:watch.current?.id??0;seconds:watch.seconds
            onIdentified:n=>watch.selectId(n)
        }
        Mono {text:watch.here?W.bearing(watch.here):"OUTSIDE VIEWING WINDOW"}
        Type {width:desk.width*.31;elide:Text.ElideRight;text:track.far&&desk.paths?"Far side of Earth":watch.siteLabel+"   /   "+watch.day(watch.seconds)}
        Type {text:watch.stamp(watch.seconds)+" "+watch.zone(watch.seconds);font.pixelSize:34*desk.u}
    }
    Row {
        x:desk.width*.04;anchors.bottom:parent.bottom;anchors.bottomMargin:desk.height*.04;spacing:6
        App.MissionAction {text:desk.paths?"Hide tracks":"Show tracks";onClicked:desk.paths=!desk.paths}
        App.MissionAction {text:desk.moving?"Stop spin":"Rotate";onClicked:desk.moving=!desk.moving}
        App.MissionAction {text:"Centre";onClicked:{desk.moving=false;desk.turn=watch.marker[0]-watch.facing}}
        App.MissionAction {text:watch.playing?"Pause":"Play";onClicked:{watch.realTime=false;watch.playing=!watch.playing}}
        App.MissionAction {text:"Close";onClicked:watch.showDesk=false}
    }
}
