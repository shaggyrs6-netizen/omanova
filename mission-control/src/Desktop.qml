import QtQuick
import QtQuick.Controls
import MissionControl 1.0
Window {
    id: root
    property bool wallpaperMode: false
    visible: !wallpaperMode
    width: 1596; height: 668
    minimumWidth: wallpaperMode ? 0 : 720
    minimumHeight: wallpaperMode ? 0 : 450
    title: "OMANOVA   /   Living Desktop   /   Smooth motion     •     1  Mission Control     2  Living Sky     3  Orbital     /     H  Help"
    color: "#02070f"
    property int previewStyle: -1
    property int previewFacing: -1
    property int previewDensity: -1
    property bool help: false
    readonly property bool controlsShown: !wallpaperMode && (help || stripHover.hovered || welcome.running)
    Timer { id: welcome; running: !root.wallpaperMode && !Qt.application.arguments.includes("--capture"); interval: 5000 }
    property int previewOverlay: -1
    property int previewLines: -1
    readonly property int defaultOverlay: cfg.overlay??4
    readonly property bool inPass: !!pass?.end && !until(pass.start) && !!until(pass.end)
    readonly property var station: (dataFrame.stations||[]).find(s=>s.id===(useCss?48274:25544))
    readonly property string selectedName: useCss?"Tiangong":"ISS"
    readonly property bool wide: width/height>1.71
    function skyState(){
        if(!valid)return "Sky data unavailable"
        let alt=dataFrame.chart?.sunAltitude
        return alt>0?"Daylight":alt>-6?"Civil twilight":alt>-12?"Nautical twilight":alt>-18?"Astronomical twilight":"Dark sky"
    }
    readonly property var cfg: scene.options
    readonly property int mode: previewStyle>=0?previewStyle:(cfg.style??0)
    readonly property int density: previewDensity>=0?previewDensity:(cfg.density??1)
    readonly property real unit: Math.max(.66,Math.min(height/850,width/1450))
    readonly property int pad: Math.max(25,width*.044)
    readonly property color ink: "#eff8ff"
    readonly property color requestedAccent: cfg.palette===1?(cfg.themeColor||"#70ecfa"):cfg.palette===2?(cfg.custom||"#ffaf78"):"#70ecfa"
    readonly property color accent: {
        let c=requestedAccent
        if(.2126*c.r+.7152*c.g+.0722*c.b<.54)
            return Qt.rgba(.56+.44*c.r,.56+.44*c.g,.56+.44*c.b,1)
        return c
    }
    readonly property var dataFrame: scene.briefing
    readonly property bool sample: dataFrame.mode==="sample"
    readonly property bool valid: !!dataFrame.generated
    readonly property var cards: dataFrame.cards||({})
    readonly property bool useCss: scene.overlay===3||(scene.overlay!==2&&scene.selection===1)
    readonly property var pass: cards.passes?.[useCss?"48274":"25544"]
    readonly property bool events: (cfg.events??1)===1 && density>0
    readonly property string styleName: ["Mission Control","Living Sky","Orbital"][mode]
    readonly property bool cinematic: mode===2 && scene.overlay===0
    readonly property bool tall: height>width
    readonly property int left: mode===0 ? width*.023 : mode===1 ? width*.079 : width*.04
    readonly property string clock: valid ? (dataFrame.localClock||"").slice(0,5) : "— : —"
    readonly property bool technical: mode===0 || (mode===2 && !cinematic)
    readonly property real diameter: Math.min(width*.65,height*1.52)
    property double now: Date.now()
    Timer { running:root.visible&&!scene.suspended&&!root.sample;interval:1000;repeat:true;onTriggered:root.now=Date.now() }
    function until(date){
        let s=Math.floor((Date.parse(date)-(sample?Date.parse(dataFrame.generated):now))/1000)
        if(!Number.isFinite(s)||s<0)return ""
        return (Math.floor(s/3600)+"").padStart(2,"0")+":"+(""+Math.floor(s%3600/60)).padStart(2,"0")+":"+(""+s%60).padStart(2,"0")
    }
    component Type: Text {
        color: root.ink; font.family:"Noto Sans";font.pixelSize:Math.round(18*root.unit)
        textFormat:Text.PlainText; elide:Text.ElideRight
        style:Text.Raised;styleColor:"#88010a16"
    }
    component Mono: Type {font.family:"DejaVu Sans Mono";font.pixelSize:Math.round(15*root.unit);font.letterSpacing:1.1;color:"#afc9dd"}
    component Rule: Rectangle {color:root.accent;opacity:.38;height:1}
    Image {
        visible:root.technical
        anchors.fill:parent
        source:"qrc:/assets/cosmos.png"
        fillMode:Image.PreserveAspectCrop
    }
    Loader {
        active:root.cinematic
        anchors.fill:parent
        sourceComponent:Sunrise { seconds:scene.elapsed }
    }
    Loader {
        id: earth
        active:root.technical && scene.shaderAvailable && GraphicsInfo.api!==GraphicsInfo.Software
        x:scene.x;y:scene.y;width:scene.width;height:scene.height
        sourceComponent: ShaderEffect {
            readonly property var sun:root.dataFrame.sunlight||[0,0,1]
            property real longitude:scene.longitude
            property vector3d solar:Qt.vector3d(sun[0],sun[1],sun[2])
            property real demo:root.sample?1:0
            property real glow:root.valid && scene.atmosphere?1:0
            property var daylight:Image {source:"qrc:/assets/earth.jpg";visible:false}
            property var night:Image {source:"qrc:/assets/night-3600.jpg";visible:false}
            fragmentShader:"qrc:/earth.frag.qsb"
        }
    }
    MissionScene {
        id:scene;objectName:"missionScene"
        style:root.mode;accent:root.accent
        accelerated:earth.active && !!earth.item && earth.item.status!==ShaderEffect.Error
        facing:root.previewFacing>=0?root.previewFacing:((root.cfg.direction??(root.sample?3:4))*45)
        lines:root.previewLines>=0?root.previewLines===1:(root.cfg.lines??1)===1
        atmosphere:(root.cfg.atmosphere??1)===1
        overlay:root.previewOverlay>=0?root.previewOverlay:root.defaultOverlay===4?(root.mode===2?0:1):root.defaultOverlay
        width:root.cinematic?1:root.mode===1?root.width:root.tall?root.width:root.diameter
        height:root.mode===1?root.height:width
        x:root.mode===1?0:root.tall?0:root.width*.686-width/2
        y:root.mode===1?0:root.tall?root.height*.52-height/2:root.height*.062-height*.064
    }
    StationOverlay { id: moving; sourceScene: scene; x:scene.x; y:scene.y; width:scene.width; height:scene.height }
    // The azimuthal chart is regenerated only when a new observing frame arrives.
    Canvas {
        id:radar
        visible:root.mode===0&&!root.tall&&root.density>0
        width:root.width*(root.wide?.18:.245);height:width
        x:root.width*.022;y:root.height*(root.wide?.46:.403)-height/2
        property var snapshot:root.dataFrame
        property color hue:root.accent
        Repeater {
            model: 2
            delegate: Item {
                required property int index
                readonly property var dot: moving.tracks[index]?.radar
                visible: !!dot
                x: radar.width*(.5+.45*(dot?.x ?? 0))
                y: radar.height*(.5+.45*(dot?.y ?? 0))
                layer.enabled: visible
                layer.smooth: true
                width: 48*root.unit; height: 32*root.unit
                transform: Translate { x:-24*root.unit; y:-26*root.unit }
                Rectangle {
                    anchors.horizontalCenter:parent.horizontalCenter
                    y:22*root.unit;width:8*root.unit;height:width;radius:width/2;color:radar.hue
                }
                Text {
                    anchors.horizontalCenter:parent.horizontalCenter
                    font.family:"monospace";font.pixelSize:Math.round(13*root.unit)
                    text:index?"CSS":"ISS";color:radar.hue
                }
            }
        }
        property bool linesEnabled:scene.lines
        onVisibleChanged:requestPaint()
        onSnapshotChanged:requestPaint()
        onHueChanged:requestPaint()
        onLinesEnabledChanged:requestPaint()
        onWidthChanged:requestPaint()
        onPaint:{
            const c=getContext("2d");c.reset()
            let R=width*.45
            c.translate(width*.5,width*.5)
            function circle(x,y,r,fill){c.beginPath();c.arc(x,y,r,0,Math.PI*2);if(fill)c.fill();else c.stroke()}
            function ray(x,y,X,Y){c.beginPath();c.moveTo(x,y);c.lineTo(X,Y);c.stroke()}
            function pt(o){let a=o.az*Math.PI/180,r=R*(1-o.el/90);return [-Math.sin(a)*r,-Math.cos(a)*r]}
            c.fillStyle="#77071629";circle(0,0,R,true);c.strokeStyle=hue;c.lineWidth=1.5*root.unit;circle(0,0,R,false);c.lineWidth=1
            c.strokeStyle=hue;c.globalAlpha=.35
            for(let j=1;j<=3;j++)circle(0,0,j*R/3,false)
            for(let k=0;k<120;k++){
                let a=k*Math.PI/60,s=Math.sin(a),t=Math.cos(a)
                ray(R*s,R*t,(R+(k%5?3:7))*s,(R+(k%5?3:7))*t)
                if(k%10===0)ray(0,0,R*s,R*t)
            }
            let map={}
            c.globalAlpha=1
            for(let star of (snapshot.chart?.stars||[])){
                if(!star.clear)continue
                let p=pt(star);map[star.id]=p
                c.fillStyle="#deefff";circle(p[0],p[1],Math.max(.5,1.9-star.mag*.27)*root.unit,true)
            }
            if(linesEnabled)for(let l of (snapshot.chart?.lines||[])){
                let a=map[l.a],b=map[l.b];if(a&&b){c.globalAlpha=.5;ray(a[0],a[1],b[0],b[1])}
            }
            c.globalAlpha=1;c.fillStyle="#ffbd76"
            for(let body of (snapshot.chart?.objects||[])){
                if(body.clear){let p=pt(body);circle(p[0],p[1],3*root.unit,true)}
            }
            c.fillStyle="#dcefff";c.font="bold "+Math.round(15*root.unit)+"px sans-serif"
            c.fillText("N",0,-R-5*root.unit);c.fillText("S",0,R+14*root.unit)
            c.fillText("E",-R-10*root.unit,5);c.fillText("W",R+10*root.unit,5)
        }
    }
    Rectangle {
        visible:root.technical || root.mode===1
        width:root.width;height:root.height*.32;anchors.bottom:parent.bottom
        gradient:Gradient {
            GradientStop {position:0;color:"transparent"}
            GradientStop {position:.56;color:root.technical?"#cc01050c":"#11020912"}
            GradientStop {position:1;color:root.technical?"#fa01050c":"#66020912"}
        }
    }
    Row {
        id:brand
        x:root.left;y:root.height*(root.mode===1?.095:.066);spacing:16*unit
        Image {source:"qrc:/assets/logo.svg";width:(root.mode===0?71:44)*unit;height:width*.77;fillMode:Image.PreserveAspectFit}
        Rectangle {visible:root.mode===0;width:1;height:54*unit;color:"#77bcdaeb"}
        Column {
            anchors.verticalCenter:parent.verticalCenter
            Type {
                text:root.mode===1?"OMANOVA   /   LIVING SKY":"OMANOVA"
                font.letterSpacing:root.mode===0?7*unit:4*unit
                font.pixelSize:(root.mode===0?28:15)*unit
            }
            Type {visible:root.mode===0;text:"MISSION CONTROL";font.letterSpacing:5*unit;font.pixelSize:14*unit;color:"#dbe6f2"}
        }
    }
    Column {
        x:brand.x+(root.mode===1?60*unit:0);y:brand.y+brand.height+4*unit
        visible:root.mode!==0
        Type {
            text:root.clock;font.pixelSize:(root.mode===1?64:88)*unit
            font.weight:Font.Thin; font.letterSpacing:-2*unit
        }
        Type {
            text:root.mode===1?["NORTH","NORTH EAST","EAST","SOUTH EAST","SOUTH","SOUTH WEST","WEST","NORTH WEST"][scene.facing/45]+"   "+scene.facing+"°":"ORBITAL"
            font.pixelSize:14*unit; font.letterSpacing:4*unit; color:"#d6e0eb"
        }
    }
    Row {
        visible:root.mode===0;spacing:11*unit
        anchors.right:parent.right;anchors.rightMargin:root.left;y:brand.y
        Type {text:root.clock;font.pixelSize:38*unit}
        Type {text:root.dataFrame.zoneShort||"";font.letterSpacing:2*unit;anchors.verticalCenter:parent.verticalCenter}
    }
    StationSketch {
        visible:stationBlock.visible&&!root.wide
        width:root.width*.119;height:width*.45
        x:root.width*.026;y:stationBlock.y+(stationBlock.height-height)*.5
        ink:root.accent;css:root.useCss
    }
    Rectangle {
        visible:stationBlock.visible
        x:stationBlock.x-17*unit;y:stationBlock.y;width:1;height:stationBlock.height
        color:"#80b5c2d1"
    }
    Column {
        id:stationBlock
        visible:root.mode===0&&!root.tall&&scene.overlay!==0&&root.density>0
        x:root.wide?radar.x+radar.width+root.width*.017:root.width*.171
        y:root.wide?root.height*.312:radar.y+radar.height+root.height*.022
        width:root.width*(root.wide?.18:.221)
        spacing:7*unit
        StationSketch { visible:root.wide; width:Math.min(parent.width*.66,235*unit);height:width*.43;ink:root.accent;css:root.useCss }
        Type {text:root.selectedName;font.pixelSize:(root.useCss?28:39)*unit;font.weight:Font.DemiBold}
        Type {
            text:root.station?Math.round(root.station.az)+"° "+["N","NE","E","SE","S","SW","W","NW"][Math.round(root.station.az/45)%8]+"   /   "+Math.abs(Math.round(root.station.el))+"° "+(root.station.el>=0?"UP":"DOWN"):"No current position"
            font.pixelSize:20*unit
        }
        Type {
            visible:root.events
            color:root.accent;font.pixelSize:17*unit;font.letterSpacing:1*unit
            text:root.inPass?"PASS IN PROGRESS":root.until(root.pass?.start)?"T−"+root.until(root.pass.start):root.station?(root.station.clear?"ABOVE SKYLINE":"BELOW SKYLINE"):"NO PREDICTION"
        }
        Row {
            visible:root.events&&root.inPass;spacing:3*unit
            readonly property real progress:root.inPass?((root.sample?Date.parse(root.dataFrame.generated):root.now)-Date.parse(root.pass.start))/(Date.parse(root.pass.end)-Date.parse(root.pass.start)):0
            Repeater {model:10;Rectangle {required property int index;width:18*unit;height:6*unit;color:root.accent;opacity:index<parent.progress*10?1:.23}}
        }
    }
    NightRail {
        visible:root.mode===0&&root.events&&root.valid&&!!root.dataFrame.axis
        x:Math.max(root.width*.05,43*unit);width:root.width-2*x;height:116*unit;y:root.height*.878-height/2
        frame:root.dataFrame;ink:root.accent;unit:root.unit
    }
    Type {
        visible:root.density===2&&root.valid; x:root.width*.05;y:root.height*(root.mode===0?.787:.82)
        width:root.width*.90; font.pixelSize:15*unit
        text:[root.skyState(),root.cards.weather?.value,Math.round((root.dataFrame.moon?.fraction||0)*100)+"% Moon",root.cards.aurora,root.cards.wind,root.events&&root.until(root.cards.launch?.start)?root.cards.launch.value+"  T−"+root.until(root.cards.launch.start):"",root.dataFrame.utcClock?.slice(0,5)+" UTC"].filter(Boolean).join("     /     ")
    }
    Type {
        visible:scene.paused||root.sample||!root.valid||root.density===2
        anchors.right:parent.right;anchors.rightMargin:root.width*.025
        y:root.mode===0?root.height*.96:root.height*.055
        text:scene.paused?"PAUSED":root.sample?"NASHVILLE    /    SAMPLE":!root.valid?"SKY DATA UNAVAILABLE":root.mode===2?"ARTISTIC VIEW":"CALCULATED    /    VISIBILITY UNCERTAIN"
        color:"#b6c9db";font.pixelSize:Math.max(10,11*unit);font.letterSpacing:1.4
    }
    Shortcut {enabled:!root.wallpaperMode;sequence:"F";onActivated:root.visibility===Window.FullScreen?root.showNormal():root.showFullScreen()}
    Shortcut {enabled:!root.wallpaperMode;sequence:"S";onActivated:root.previewOverlay=(scene.overlay+1)%4}
    Shortcut {enabled:!root.wallpaperMode;sequence:"C";onActivated:root.previewLines=scene.lines?0:1}
    Shortcut {enabled:!root.wallpaperMode;sequence:"Space";onActivated:scene.paused=!scene.paused}
    Shortcut {enabled:!root.wallpaperMode;sequence:"1";onActivated:root.previewStyle=0}
    Shortcut {enabled:!root.wallpaperMode;sequence:"2";onActivated:root.previewStyle=1}
    Shortcut {enabled:!root.wallpaperMode;sequence:"3";onActivated:root.previewStyle=2}
    Shortcut {enabled:!root.wallpaperMode;sequence:"Left";onActivated:root.previewFacing=(scene.facing+315)%360}
    Shortcut {enabled:!root.wallpaperMode;sequence:"Right";onActivated:root.previewFacing=(scene.facing+45)%360}
    Shortcut {enabled:!root.wallpaperMode;sequence:"D";onActivated:root.previewDensity=(root.density+1)%3}
    Shortcut {enabled:!root.wallpaperMode;sequence:"H";onActivated:root.help=!root.help}
    Shortcut {enabled:!root.wallpaperMode;sequence:"Escape";onActivated:root.close()}
    Item {
        visible:!root.wallpaperMode&&!Qt.application.arguments.includes("--capture")
        anchors.horizontalCenter: parent.horizontalCenter; y:0
        width: Math.min(root.width,660); height:78
        HoverHandler {id:stripHover}
        Rectangle {
            anchors.horizontalCenter:parent.horizontalCenter;y:6
            color:"#88d2ebff";radius:2;width:46;height:3
        }
        Row {
            visible:root.controlsShown
            anchors.centerIn:parent;spacing:6
            Repeater {
                model:["Mission Control","Living Sky","Orbital","‹","›","Details","Help"]
                delegate:Button {
                    required property int index
                    required property string modelData
                    text:modelData
                    Accessible.name:index===3?"Turn left":index===4?"Turn right":text
                    implicitHeight:37;implicitWidth:Math.max(40,contentItem.implicitWidth+22)
                    onClicked:{
                        if(index<3)root.previewStyle=index
                        else if(index<5){root.previewStyle=1;root.previewFacing=(scene.facing+(index===3?315:45))%360}
                        else if(index===5)root.previewDensity=(root.density+1)%3
                        else root.help=!root.help
                    }
                    contentItem:Text {text:parent.text;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter;color:root.ink}
                    background:Rectangle {radius:8;color:parent.hovered?"#224057":"#061321";border.color:parent.visualFocus||parent.index===root.mode?root.accent:"#345370"}
                }
            }
        }
    }
    Rectangle {
        visible:!root.wallpaperMode&&root.help
        anchors.centerIn:parent;width:parent.width*.85;height:92;radius:12;color:"#ee021329";border.color:root.accent
        Type {
            anchors.centerIn:parent
            horizontalAlignment:Text.AlignHCenter
            text:"1  Mission Control     2  Living Sky     3  Orbital     ← →  Direction\nF  Full screen    D  Density     S  Satellites     C  Lines     Space  Pause     H  Help     Esc  Exit"
            font.pixelSize:Math.min(18,root.width/68)
        }
    }
}
