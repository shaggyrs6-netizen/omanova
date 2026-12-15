import QtQuick
// Keep the camera fixed on the painted vista. Only optical effects animate.
Item {
    id: vista
    required property real seconds
    clip:true
    property real aspect: image.sourceSize.width/Math.max(1,image.sourceSize.height)
    Image {
        id:image; anchors.verticalCenter:parent.verticalCenter
        source:"qrc:/assets/sunrise.png"
        width:Math.max(vista.width,vista.height*vista.aspect);height:width/vista.aspect
        x:(vista.width-width)*.697
        smooth:true
    }
    Item {
        x:image.x+image.width*.697
        y:image.y+image.height*.403
        Canvas {
            anchors.centerIn:parent
            width:Math.min(810,image.height*.55);height:width
            opacity:.52+.29*Math.sin(vista.seconds*.44)+.1*Math.sin(vista.seconds*1.3)
            onPaint:{
                let c=getContext("2d");c.reset()
                let r=width/2;c.translate(r,r)
                let g=c.createRadialGradient(0,0,0,0,0,r)
                g.addColorStop(0,"#ffffef");g.addColorStop(.09,"#ceffcb79");g.addColorStop(.38,"#36ff8230");g.addColorStop(1,"transparent")
                c.fillStyle=g;c.fillRect(-r,-r,2*r,2*r)
                for(let i=0;i<19;i++){
                    c.rotate(.331);let s=.28+.21*Math.cos(i*27)
                    c.beginPath();c.moveTo(-3,0);c.lineTo(0,s*r);c.lineTo(3,0);c.closePath();c.fill()
                }
            }
        }
        // Small specular reflections around the sun's glitter path.
        Repeater {
            model:32
            Rectangle {
                required property int index
                property real t:vista.seconds*(.3+index%7*.07)+index*7.4
                x:image.width*(.046+.057*Math.sin(index*79.2)+.002*Math.sin(t))
                y:image.height*(.145+.046*Math.cos(index*29.16))
                color:"#fff6ce"
                width:image.width*(.001+index%5*.0007);height:Math.max(1,image.height*.0012)
                opacity:.64*Math.pow(Math.max(0,Math.sin(t)),8)
                radius:height/2
            }
        }
    }
}
