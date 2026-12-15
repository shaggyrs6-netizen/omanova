import QtQuick
Canvas {
    id: drawing
    required property color ink
    required property bool css
    onCssChanged:requestPaint()
    onInkChanged:requestPaint()
    onWidthChanged:requestPaint()
    onPaint: {
        let c=getContext("2d");c.reset();c.scale(width/230,height/100)
        c.translate(115,50);c.rotate(.062);c.transform(1,0,-.17,1,0,0)
        c.strokeStyle=ink;c.fillStyle=Qt.rgba(ink.r,ink.g,ink.b,.18);c.lineWidth=1.25
        function box(x,y,w,h){c.fillRect(x,y,w,h);c.strokeRect(x,y,w,h)}
        function line(x,y,X,Y){c.beginPath();c.moveTo(x,y);c.lineTo(X,Y);c.stroke()}
        box(-94,-3,188,6)
        for(let sign of [-1,1]){
            c.save();c.scale(sign,1)
            for(let i=0;i<(css?2:4);i++){
                let x=45+i*14
                for(let j of [-1,1]){
                    let y=j===1?5:-39
                    box(x,y,11,34)
                    c.lineWidth=.48
                    for(let k=1;k<10;k++)line(x,y+k*3.4,x+11,y+k*3.4)
                    line(x+5.5,y,x+5.5,y+34)
                    c.lineWidth=1.25
                }
            }
            box(14,-7,24,14);box(24,-9,4,18)
            for(let k=30;k<87;k+=6)line(k,-3,k+3,3)
            if(!css){box(20,10,15,14);box(20,-24,15,14)}
            c.restore()
        }
        box(-6,-30,12,60);box(-12,-10,24,20)
        for(let v of [-28,-21,-15,12,17,24])box(-8,v,16,3)
        line(0,-30,0,-41);line(-9,-41,9,-41)
    }
}
