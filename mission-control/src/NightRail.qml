import QtQuick

Item {
    id: rail
    required property var frame
    required property color ink
    required property real unit
    readonly property var axis: frame.axis || ({})
    readonly property real start: Date.parse(axis.start)
    readonly property real span: Date.parse(axis.end) - start
    function xAt(value) {return (Date.parse(value)-start)*width/span}
    readonly property real cursor: span>0?xAt(frame.generated):0
    readonly property var ticks: {
        let result=[], occupied=[]
        if(!(span>0))return []
        for(let event of (axis.ticks||[]).slice().sort((a,b)=>b.label.length-a.label.length)){
            const x=xAt(event.time)
            const distance=unit*(event.label?92:60)
            if(!event.label&&Math.abs(x-cursor)<unit*42)continue
            if(occupied.some(o=>Math.abs(o.x-x)<(o.distance+distance)/2))continue
            result.push(event)
            occupied.push({x,distance})
        }
        return result
    }
    Rectangle {
        width:parent.width;height:Math.max(1.5,1.5*rail.unit);anchors.verticalCenter:parent.verticalCenter
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0;color:"#ffc27b"}
            GradientStop {position:.29;color:"#eeccce"}
            GradientStop {position:.68;color:"#adc3f5"}
            GradientStop {position:1;color:"#76acdf"}
        }
    }
    component Caption: Text {
        color:"#edf7ff";font.family:"Noto Sans";font.pixelSize:Math.max(11,16*rail.unit)
        anchors.horizontalCenter:parent.horizontalCenter
        style:Text.Outline;styleColor:"#99000a16"
    }
    Repeater {
        model:rail.ticks
        delegate:Item {
            id:tick
            required property var modelData
            x:rail.xAt(modelData.time);y:rail.height/2
            Rectangle { width:1.6*rail.unit;height:16*rail.unit;y:-height/2;color:"white" }
            Column {
                anchors.horizontalCenter:parent.horizontalCenter; y:11*rail.unit
                Caption {text:tick.modelData.label.toUpperCase();font.weight:Font.DemiBold;visible:!!text; font.pixelSize:Math.max(10,14*rail.unit)}
                Caption {text:tick.modelData.clock}
            }
            Canvas {
                width:36*rail.unit;height:width;anchors.horizontalCenter:parent.horizontalCenter;y:-height-3*rail.unit
                visible:!!tick.modelData.label&&tick.modelData.label!=="Midnight"&&Math.abs(tick.x-rail.cursor)>70*rail.unit
                onPaint:{
                    let c=getContext('2d');c.reset();c.scale(width/36,height/36);c.lineWidth=2
                    c.strokeStyle="#ffbd70";c.beginPath()
                    if(tick.modelData.label.startsWith("Sun")){
                        c.arc(18,29,10,Math.PI,2*Math.PI)
                        c.moveTo(1,29);c.lineTo(35,29)
                        for(let i=0;i<5;i++){
                            let a=i*Math.PI/6+Math.PI/6
                            c.moveTo(18-14*Math.cos(a),29-14*Math.sin(a));c.lineTo(18-18*Math.cos(a),29-18*Math.sin(a))
                        }
                    }else{
                        c.strokeStyle="#daeaff"
                        c.moveTo(21,4);c.bezierCurveTo(-4,6,7,43,29,26);c.bezierCurveTo(15,27,12,10,21,4)
                    }
                    c.stroke()
                }
            }
        }
    }
    Item {
        x:rail.cursor;y:rail.height/2
        Rectangle {width:2*rail.unit;height:22*rail.unit;color:rail.ink;y:-height}
        Rectangle {width:12*rail.unit;height:width;radius:width;color:rail.ink;x:-width/2;y:x}
        Caption {y:-48*rail.unit;text:rail.frame.localClock?.slice(0,5)||"";color:rail.ink;font.bold:true;font.pixelSize:19*rail.unit}
    }
}
