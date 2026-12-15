import QtQuick
import QtQuick.Controls
import MissionControl 1.0
Window {
    id: root
    property bool wallpaperMode: false
    visible: !wallpaperMode
    width: 1500; height: 700
    minimumWidth: wallpaperMode ? 0 : 720
    minimumHeight: wallpaperMode ? 0 : 450
    title: "OMANOVA   /   Living Desktop     •     1  Mission Control     2  Living Sky     3  Orbital     /     H  Help"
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
    readonly property bool wide: width/height>1.57
    function skyState(){
        if(!valid)return "Sky data unavailable"
        let alt=dataFrame.chart?.sunAltitude
        return alt>0?"Daylight":alt>-6?"Civil twilight":alt>-12?"Nautical twilight":alt>-18?"Astronomical twilight":"Dark sky"
    }
    readonly property var cfg: scene.options
    readonly property int mode: previewStyle>=0?previewStyle:(cfg.style??0)
    readonly property int density: previewDensity>=0?previewDensity:(cfg.density??1)
    readonly property real unit: Math.max(.66,Math.min(height/850,width/1450))
    readonly property bool narrow: width<height*1.4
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
    readonly property real globe: Math.min(height*(mode===2?1.03:.81),width*(mode===2?.65:.52))
    readonly property bool tall: height>width
    property double now: Date.now()
    Timer { running:root.visible&&!scene.suspended&&!root.sample;interval:1000;repeat:true;onTriggered:root.now=Date.now() }
    function until(date){
        let s=Math.floor((Date.parse(date)-(sample?Date.parse(dataFrame.generated):now))/1000)
        if(!Number.isFinite(s)||s<0)return ""
        return (Math.floor(s/3600)+"").padStart(2,"0")+":"+(""+Math.floor(s%3600/60)).padStart(2,"0")+":"+(""+s%60).padStart(2,"0")
    }
    component Type: Text {
        color: root.ink; font.family:"DejaVu Sans";font.pixelSize:Math.round(18*root.unit)
        textFormat:Text.PlainText; elide:Text.ElideRight
        style:Text.Raised;styleColor:"#88010a16"
    }
    component Mono: Type {font.family:"DejaVu Sans Mono";font.pixelSize:Math.round(15*root.unit);font.letterSpacing:1.1;color:"#afc9dd"}
    component Rule: Rectangle {color:root.accent;opacity:.38;height:1}
    Rectangle {
        anchors.fill:parent
        gradient:Gradient { GradientStop {position:0;color:"#010613"} GradientStop {position:.55;color:"#0a1c33"} GradientStop {position:1;color:"#010614"} }
    }
    Canvas {
        id: field;anchors.fill:parent; visible:root.mode!==1
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        onPaint:{
            let c=getContext("2d"); c.reset()
            let seed=841
            function rand(){seed=seed*16807%2147483647;return seed/2147483647}
            for(let i=0;i<width*height/480;i++){
                let x=rand()*width,y=rand()*height,r=rand()
                c.fillStyle=Qt.rgba(.74,.88,1,.13+rand()*.58)
                let s=(r>.993?2.4:r>.9?1.28:.74)*root.unit
                c.fillRect(x,y,s,s)
                if(r>.996){
                    c.fillStyle="#4279ad88"; c.fillRect(x-4*s,y,.5+s*8,s*.4);c.fillRect(x,y-4*s,s*.4,s*8)
                }
            }
        }
    }
    Image {
        visible:root.mode!==1
        anchors.fill:parent
        source:"qrc:/assets/dusk.png"
        sourceClipRect:Qt.rect(0,0,2172,430)
        fillMode:Image.PreserveAspectCrop
        opacity:.32
    }
    MissionScene {
        id:scene;objectName:"missionScene"
        style:root.mode;accent:root.accent
        facing:root.previewFacing>=0?root.previewFacing:((root.cfg.direction??4)*45)
        lines:root.previewLines>=0?root.previewLines===1:(root.cfg.lines??1)===1
        atmosphere:(root.cfg.atmosphere??1)===1
        overlay:root.previewOverlay>=0?root.previewOverlay:root.defaultOverlay===4?(root.mode===2?0:1):root.defaultOverlay
        width:root.mode===1?root.width:root.globe
        height:root.mode===1?root.height:width
        x:root.mode===1?0:root.tall?(root.width-width)/2:root.width*(style===2?.70:root.wide?.735:.693)-width/2
        y:root.mode===1?0:(root.height-height)/2-(root.mode===0?root.height*.028:0)
    }
    // The azimuthal chart is regenerated only when a new observing frame arrives.
    Canvas {
        id:radar
        visible:root.mode===0&&!root.tall&&root.density>0
        width:Math.min(root.width*.285,root.height*.44);height:width
        x:root.pad;y:root.height*.475-height/2
        property var snapshot:root.dataFrame
        property color hue:root.accent
        property int filterMode:scene.overlay
        property bool linesEnabled:scene.lines
        onVisibleChanged:requestPaint()
        onSnapshotChanged:requestPaint()
        onHueChanged:requestPaint()
        onFilterModeChanged:requestPaint()
        onLinesEnabledChanged:requestPaint()
        onWidthChanged:requestPaint()
        onPaint:{
            const c=getContext("2d");c.reset()
            let R=width*.45
            c.translate(width*.5,width*.5)
            function circle(x,y,r,fill){c.beginPath();c.arc(x,y,r,0,Math.PI*2);if(fill)c.fill();else c.stroke()}
            function ray(x,y,X,Y){c.beginPath();c.moveTo(x,y);c.lineTo(X,Y);c.stroke()}
            function pt(o){let a=o.az*Math.PI/180,r=R*(1-o.el/90);return [-Math.sin(a)*r,-Math.cos(a)*r]}
            c.fillStyle="#db071629";circle(0,0,R,true)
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
                c.fillStyle="#deefff";circle(p[0],p[1],Math.max(.48,1.65-star.mag*.24)*root.unit,true)
            }
            if(linesEnabled)for(let l of (snapshot.chart?.lines||[])){
                let a=map[l.a],b=map[l.b];if(a&&b){c.globalAlpha=.33;ray(a[0],a[1],b[0],b[1])}
            }
            c.globalAlpha=1;c.fillStyle="#ffbd76"
            for(let body of (snapshot.chart?.objects||[])){
                if(body.clear){let p=pt(body);circle(p[0],p[1],3*root.unit,true)}
            }
            c.font=Math.round(13*root.unit)+"px monospace";c.textAlign="center"
            if(filterMode)for(let sat of (snapshot.stations||[])){
                if(!sat.clear||(filterMode===2&&sat.id!==25544)||(filterMode===3&&sat.id!==48274))continue
                let p=pt(sat);c.fillStyle=hue;circle(p[0],p[1],4*root.unit,true)
                c.fillText(sat.id===25544?"ISS":"CSS",p[0],p[1]-9*root.unit)
            }
            c.fillStyle="#dcefff";c.fillText("N",0,-R-6);c.fillText("S",0,R+15);c.fillText("E",-R-9,4);c.fillText("W",R+9,4)
        }
    }
    Rectangle {
        anchors.fill:parent; visible:root.mode===1
        gradient:Gradient {GradientStop{position:0;color:"#ab010613"}GradientStop{position:.29;color:"transparent"}GradientStop{position:.86;color:"transparent"}GradientStop{position:1;color:"#bb010613"}}
    }
    Row {
        x:root.pad;y:root.height*.078;spacing:13*unit
        Image {source:"qrc:/assets/logo.svg";width:52*unit;height:40*unit;fillMode:Image.PreserveAspectFit}
        Column {
            Type { text:"OMANOVA";font.letterSpacing:4*unit;font.pixelSize:21*unit;font.bold:true }
            Mono {text:root.styleName.toUpperCase();color:root.accent;font.pixelSize:12*unit;font.letterSpacing:2.1*unit}
        }
    }
    Column {
        anchors.right:parent.right;anchors.rightMargin:root.pad;y:root.height*.078;spacing:3*unit
        Mono {anchors.right:parent.right;text:scene.paused?"PAUSED":root.sample?"NASHVILLE   /   SAMPLE":!root.valid?"DATA UNAVAILABLE":root.dataFrame.zone; color:root.sample?"#ffd199":root.accent}
        Mono {anchors.right:parent.right;text:root.valid?root.dataFrame.utcClock?.slice(0,5)+"   UTC":"MARKERS WITHHELD"}
    }
    Column {
        x:root.pad
        y:root.mode===0&&radar.visible?radar.y+radar.height+9*unit:root.mode===1||root.tall?root.height*.19:root.height*.38
        width:root.tall?root.width*.87:root.width*.41
        spacing:5*unit
        Mono {text:root.mode===1?["NORTH","NORTH EAST","EAST","SOUTH EAST","SOUTH","SOUTH WEST","WEST","NORTH WEST"][scene.facing/45]+"   /   "+scene.facing+"°":radar.visible?"LOCAL SKY    /    EAST LEFT":"OBSERVING TIME";color:root.accent}
        Type {
            text:root.valid?root.dataFrame.localClock?.slice(0,5):"— — : — —"
            font.pixelSize:(radar.visible?47:root.mode===1||root.tall?59:88)*unit
            font.weight:Font.Light; font.letterSpacing:-2
        }
        Mono {visible:!radar.visible&&root.valid;text:root.sample?"MON   09 NOV   2026":(root.dataFrame.localDate||"").toUpperCase()}
    }
    Mono {
        x:root.pad;y:root.height*.182;visible:radar.visible; color:root.accent
        text:"01     /     ZENITH"
    }
    Column {
        visible:root.mode===0 && root.wide && root.density>0 && scene.overlay!==0
        x:radar.x+radar.width+root.width*.039
        y:root.height*.29
        width:Math.max(1,scene.x-x+scene.width*.044)
        spacing:12*unit
        Mono {width:parent.width;text:root.skyState().toUpperCase();color:root.accent}
        Rule {width:parent.width}
        Type {width:parent.width;text:root.selectedName;font.pixelSize:46*unit;font.weight:Font.DemiBold}
        Mono {width:parent.width;text:!root.station?"POSITION UNKNOWN":root.station.clear?"ABOVE SKYLINE":"BELOW SKYLINE";color:root.station?.clear?root.accent:"#ffbf78"}
        Type {width:parent.width;text:root.station?Math.round(root.station.az)+"° az   /   "+Math.round(root.station.el)+"° alt":"Elements unavailable";font.pixelSize:21*unit}
        Type {width:parent.width;visible:root.events;text:root.inPass?"Pass in progress":root.until(root.pass?.start)?"T−"+root.until(root.pass.start):"No upcoming pass";color:root.accent}
        Mono {width:parent.width;visible:root.density===2;text:"SOLAR WIND    "+(root.cards.wind||"—")}
    }
    Mono {
        visible:root.mode===0&&root.density>0&&root.wide&&scene.overlay!==0
        x:scene.x+scene.width*.04;y:root.height*.096;color:root.accent;text:"02     /     GROUND TRACK"
    }
    Row {
        visible:root.events&&root.mode!==1
        x:root.pad;y:root.height*.86
        property var rows: [
            [root.inPass?"CURRENT PASS":"NEXT PASS",root.pass?.value||"No prediction"],
            ["FORECAST",root.cards.weather?.value||"Unavailable"],
            ["MOON",root.valid?Math.round(root.dataFrame.moon?.fraction*100)+"% illuminated":"Unavailable"],
            [(root.cards.launch?.start?"LAUNCH  /  "+root.cards.launch.value:"LAUNCH"),root.until(root.cards.launch?.start)?"T−"+root.until(root.cards.launch.start):"No schedule"],
            ["AURORA",root.cards.aurora||"Unknown"]
        ]
        Repeater {
            model:parent.rows.slice(0,root.tall?2:root.mode===2&&root.density<2?2:root.narrow?3:root.density===2?5:4)
            delegate:Column {
                required property var modelData
                width:(root.width-2*root.pad)/(root.tall?2:root.narrow?3:root.density===2?5:4);spacing:6*unit
                Rule {width:parent.width*.94}
                Mono {width:parent.width*.94;text:modelData[0];color:root.accent;font.pixelSize:13*unit;font.letterSpacing:2}
                Type {width:parent.width*.94;text:modelData[1];font.pixelSize:20*unit}
            }
        }
    }
    Mono {
        x:root.pad;y:root.height*.955;width:root.width-root.pad*2
        text:(root.sample?"SIMULATION   /   ":"")+(root.mode===1?"Calculated sky   ·   illustrated backdrop": "Earth imagery   /   NASA   ·   rotating viewpoint")+(root.valid?"   ·   visibility unconfirmed":"   ·   no current sky data")
        font.pixelSize:12*unit
    }
    Mono {
        visible:root.events&&root.mode===1; x:root.pad;y:root.height*.91
        color:root.accent;text:(root.pass?.value||"No current prediction")+"   /   "+root.skyState()
    }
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
            text:"1  Mission Control     2  Living Sky     3  Orbital     ← →  Direction\nD  Density     S  Satellites     C  Lines     Space  Pause     H  Help     Esc  Exit"
            font.pixelSize:Math.min(18,root.width/57)
        }
    }
}
