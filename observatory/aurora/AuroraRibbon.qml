import QtQuick
import QtQuick.Layouts
import "../../qml/Omanova" as App

// Static illustration only. The NOAA model and its freshness are reported separately.
Canvas {
    id: ribbon
    Layout.fillWidth:true
    Layout.preferredHeight:96
    property bool fullColour:App.Palette.observingMode==="normal"
    property color accent:App.Palette.accent
    onAccentChanged:requestPaint()
    onFullColourChanged:requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    Accessible.ignored:true
    onPaint:{
        const c=getContext("2d")
        c.reset()
        c.fillStyle=fullColour?"#061021":App.Palette.background
        c.fillRect(0,0,width,height)
        for(let i=1;i<=width/4;i++){
            c.globalAlpha=.3+.55*Math.sin(i*11)**2
            c.fillStyle=fullColour?"#d5eeff":accent
            c.fillRect((i*137.32)%width,(i*i*91.43)%height,1.3,1.3)
        }
        for(let j=0;j<3;j++){
            for(let x=0;x<width;x+=2){
                const a=9*x/width+j*.72
                const y=height*(.64+.18*Math.sin(a)+.05*Math.cos(4*a))
                const h=y*(.6+.27*Math.sin(a*2)+.08*Math.cos(x*7))
                const g=c.createLinearGradient(0,y-h,0,y)
                g.addColorStop(0,"transparent")
                g.addColorStop(.68,fullColour?["#9376ff","#238bcf","#2be495"][j]:accent)
                g.addColorStop(.94,fullColour?"#93ffcc":accent)
                g.addColorStop(1,"transparent")
                c.save()
                c.globalAlpha=.35+.26*Math.cos(a*2.7)+.08*Math.sin(x*5)
                c.fillStyle=g;c.fillRect(x,y-h,2.25,h);c.restore()
            }
        }
        c.globalAlpha=1
    }
}
