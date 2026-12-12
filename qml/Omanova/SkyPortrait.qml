import QtQuick
import QtQuick.Layouts
import "." as App

// Identity artwork only. Positions and viewing directions come from the page data.
RowLayout {
    id: root
    required property string subject
    required property string title
    required property string caption
    property string detail: ""
    property var diagram: null
    onDiagramChanged:art.requestPaint()
    Layout.fillWidth:true
    spacing:14
    Canvas {
        id: art
        visible:root.width>325 && (!["solar","lunar"].includes(kind) || !!root.diagram)
        Layout.preferredWidth:112;Layout.preferredHeight:106
        property string kind:root.subject
        property color tint:App.Palette.accent
        property bool normal:App.Palette.observingMode==="normal"
        onNormalChanged:requestPaint()
        onTintChanged:requestPaint()
        onKindChanged:requestPaint()
        Accessible.name:qsTr("Illustration of %1").arg(root.title)
        onPaint:{
            const c=getContext("2d")
            c.reset()
            c.translate(width/2,height/2)
            function disk(x,y,r,fill){
                c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.fillStyle=fill;c.fill()
            }
            function haze(x,y,r,color){
                const g=c.createRadialGradient(x,y,0,x,y,r)
                g.addColorStop(0,color);g.addColorStop(1,"transparent")
                disk(x,y,r,g)
            }
            const hues={Mercury:"#d9c4ab",Venus:"#ffdf97",Mars:"#fb865a",Jupiter:"#efbc93",Saturn:"#f9d893",solar:"#ffbd47",lunar:"#cbd7e5"}
            const hue=normal?(hues[kind]||"#94eafa"):tint
            c.globalAlpha=.45;haze(0,0,52,hue);c.globalAlpha=1
            if(kind==="comet"||kind==="meteors"){
                c.rotate(-.67)
                const comet=kind==="comet"
                for(const [x,y,len,w] of (comet?[[ -32,0,94,18],[-32,0,92,3]]:[[-24,-22,64,1.4],[-42,-7,45,1],[-30,9,86,2],[5,25,35,1.4]])){
                    const tail=c.createLinearGradient(x,y,x+len,y)
                    tail.addColorStop(0,hue);tail.addColorStop(1,"transparent")
                    c.fillStyle=tail;c.beginPath();c.moveTo(x,y);c.lineTo(x+len,y-w);c.lineTo(x+len,y+w);c.fill()
                    haze(x,y,comet?19:7,hue);disk(x,y,comet?4:1.6,normal?"white":tint)
                }
                return
            }
            if(kind==="solar"){
                for(let i=0;i<90;i++){
                    c.rotate(Math.PI/45);c.fillStyle=hue;c.globalAlpha=.25;c.fillRect(0,30,1,6+7*Math.sin(i*13))
                }
                c.globalAlpha=1;disk(0,0,34,hue)
                if (root.diagram) {
                    c.save();c.clip()
                    disk(-34*root.diagram.offset,0,34*root.diagram.radius,normal?"#061120":App.Palette.background)
                    c.restore()
                }
                return
            }
            const ring=kind==="Saturn", r=ring?27:37
            c.rotate(ring?-.35:-.17)
            function rings(front){
                for(let i=0;i<7;i++){
                    c.save();c.scale(1,.28);c.strokeStyle=hue;c.globalAlpha=.55+.4*Math.cos(i*3)
                    c.lineWidth=2;c.beginPath();c.arc(0,0,40+2*i,front?0:Math.PI,front?Math.PI:2*Math.PI);c.stroke();c.restore()
                }
            }
            if(ring)rings(false)
            disk(0,0,r,hue);c.save();c.clip()
            if(ring||kind==="Jupiter"||kind==="Venus"){
                for(let i=-r;i<r;i+=2){
                    c.fillStyle=(i%8===0)?App.Palette.background:App.Palette.ink
                    c.globalAlpha=.21+.18*Math.cos(i*.38)
                    c.fillRect(-r,i,2*r,kind==="Venus"?1:3)
                }
                if(kind==="Jupiter"&&normal){c.globalAlpha=.82;c.fillStyle="#b45531";c.beginPath();c.ellipse(1,6,19,9);c.fill()}
            }else{
                for(let i=0;i<60;i++){
                    c.globalAlpha=.14;disk(r*Math.sin(i*35),r*Math.cos(i*8),2+i%6,App.Palette.background)
                }
            }
            c.globalAlpha=1
            const shade=c.createRadialGradient(-r*.42,-r*.52,0,0,0,r*1.12)
            shade.addColorStop(0,"transparent");shade.addColorStop(.52,"#2500091a");shade.addColorStop(1,"#f0000716")
            disk(0,0,r,shade);c.restore()
            if(kind==="lunar" && root.diagram){
                const d=root.diagram
                c.save();c.beginPath();c.arc(0,0,r,0,2*Math.PI);c.clip()
                const shadow=c.createRadialGradient(-r*d.offset,0,0,-r*d.offset,0,r*d.penumbra)
                shadow.addColorStop(0,normal?"#702f20":App.Palette.field)
                shadow.addColorStop(d.radius/d.penumbra,normal?"#b85637":App.Palette.field)
                shadow.addColorStop(d.radius/d.penumbra+.025,normal?"#97555154":App.Palette.muted)
                shadow.addColorStop(1,"transparent")
                c.fillStyle=shadow;c.fillRect(-r,-r,2*r,2*r);c.restore()
            }
            if(ring)rings(true)
        }
    }
    ColumnLayout {
        Layout.fillWidth:true; Layout.minimumWidth:0; spacing:5
        component Line:Text {
            Layout.fillWidth:true; textFormat:Text.PlainText; wrapMode:Text.Wrap
            color:App.Palette.ink; font.pixelSize:14
        }
        Line {text:root.caption;color:App.Palette.accent;font.letterSpacing:1;font.pixelSize:12;font.bold:true}
        Line {text:root.title;font.pixelSize:23;font.bold:true}
        Line {text:root.detail;visible:!!text;color:App.Palette.muted}
    }
}
