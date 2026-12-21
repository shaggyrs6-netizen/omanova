import QtQuick
import "../../qml/Omanova" as App
import "Plan.js" as Plan

Item {
    id: chart
    required property var studio
    property bool compact: false
    readonly property var samples:studio.target.samples
    readonly property real plot_left:compact?48:(width>710?155:100)
    readonly property real plot_right:width-30
    readonly property real plot_top:compact?10:72
    readonly property real plot_bottom:height-(compact?28:156)
    readonly property real maxAlt:studio.live||studio.nightData?.siteId?.startsWith("week-")?90:studio.target.id==="M42"?60:90
    readonly property int count: samples.length-1
    readonly property real unit:(plot_right-plot_left)/count
    readonly property int from:studio.start
    readonly property int to:studio.end
    function px(i){return plot_left+i*unit}
    Canvas {
        id: graph
        anchors.fill:parent
        property color accent:App.Palette.accent
        property var dataRows:chart.samples
        property int a:chart.from
        property int b:chart.to
        property string mode:App.Palette.observingMode
        onDataRowsChanged:requestPaint()
        onAChanged:requestPaint()
        onBChanged:requestPaint()
        onAccentChanged:requestPaint()
        onModeChanged:requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        onPaint:{
            let c=getContext("2d"); c.reset()
            const l=chart.plot_left,r=chart.plot_right,t=chart.plot_top,bottom=chart.plot_bottom,h=bottom-t
            if(h<=0 || !dataRows?.length)return
            function x(i){return chart.px(i)}
            function y(alt){return bottom-h*alt/chart.maxAlt}
            function line(x1,y1,x2,y2,col,w){
                c.beginPath();c.moveTo(x1,y1);c.lineTo(x2,y2);c.lineWidth=w;c.strokeStyle=col;c.stroke()
            }
            function label(value,xx,yy,align,col,sz){
                c.font=sz+"px sans-serif";c.textAlign=align;c.fillStyle=col;c.fillText(value,xx,yy)
            }
            const text=App.Palette.ink.toString(), muted=App.Palette.muted.toString()
            const ink=accent.toString(), amber=App.Palette.warning.toString()
            const grad=c.createLinearGradient(0,t,0,bottom)
            grad.addColorStop(0,"#091526");grad.addColorStop(.7,"#152949");grad.addColorStop(1,"#43546a")
            c.fillStyle=App.Palette.themed?App.Palette.field.toString():grad
            c.fillRect(l,t,r-l,h)
            if(!chart.compact && !App.Palette.themed){
                for(let i=1;i<320;i++){
                    c.fillStyle="rgba(230,244,255,"+(.12+(i%7)*.06)+")"
                    c.fillRect(l+(i*137.27)%(r-l),t+(i*i*43.18)%h,1.1,1.1)
                }
            }
            for(let j=0;j<=4;j++){
                const a=Math.round(chart.maxAlt*j/4)
                line(l,y(a),r,y(a),App.Palette.line.toString(),1)
                label(a+"°",l-8,y(a)+5,"right",muted,13)
            }
            for(let i=0;i<=chart.count;i+=12*Math.max(1,Math.ceil(chart.count/12*(studio.zone.includes("/")?100:62)/(r-l)))){
                line(x(i),t,x(i),bottom,App.Palette.line.toString(),.65)
                label(studio.stamp(i),x(i),chart.compact?height-6:20,"center",text,13)
            }
            c.save();c.beginPath();c.rect(l,t,r-l,h);c.clip()
            if(!chart.compact){
                c.fillStyle=App.Palette.background.toString()
                c.beginPath();c.moveTo(l,bottom)
                for(let i=0;i<=chart.count;i++)c.lineTo(x(i),y(dataRows[i].horizon)+6)
                c.lineTo(r,bottom);c.closePath();c.fill()
                for(let i=0;i<r-l;i+=6){
                    const base=y(dataRows[Math.min(chart.count,Math.floor(i/chart.unit))].horizon)+11
                    const tree=5+10*Math.abs(Math.sin(i*.17))
                    c.beginPath();c.moveTo(l+i-6,base+2);c.lineTo(l+i,base-tree);c.lineTo(l+i+6,base+2);c.closePath();c.fill()
                }
            }
            c.fillStyle=studio.noWindow?muted:ink;c.globalAlpha=studio.noWindow?.05:.17;c.fillRect(x(a),t,x(b)-x(a),h);c.globalAlpha=1
            let peak=0
            for(let key of ["horizon","alt"]){
                c.beginPath()
                for(let i=0;i<=chart.count;i++){
                    if(dataRows[i].alt>dataRows[peak].alt)peak=i
                    if(!i)c.moveTo(x(i),y(dataRows[i][key]))
                    else c.lineTo(x(i),y(dataRows[i][key]))
                }
                c.setLineDash(key==="alt"?[]:[6,5])
                c.strokeStyle=key==="alt"?ink:amber;c.lineWidth=key==="alt"?3:1.8;c.stroke()
            }
            c.beginPath();c.arc(x(peak),y(dataRows[peak].alt),5,0,Math.PI*2);c.fillStyle=ink;c.fill()
            c.restore()
            if(!chart.compact){
                if(dataRows[peak].alt>=0)label(Math.round(dataRows[peak].alt)+"°",Math.min(r-23,Math.max(l+26,x(peak))),Math.max(t+16,y(dataRows[peak].alt)-13),"center",text,15)
                if (width>640) {
                    label("Altitude",4,t+15,"left",ink,14)
                    label("Skyline",4,t+37,"left",amber,14)
                }
                const names=["Darkness","Horizon","Low cloud","Moon gap"]
                for(let j=0;j<4;j++){
                    let yy=bottom+15+34*j
                    label(names[j],4,yy+17,"left",text,width>600?15:12)
                    for(let i=0;i<chart.count;i++){
                        let s=dataRows[i]
                        let level=[s.dark?1:0,s.alt>s.horizon?1:0,Number.isFinite(s.cloud)?1-s.cloud/100:0,s.moonUp?s.separation/135:1][j]
                        c.fillStyle=j===2 && !Number.isFinite(s.cloud)?muted:(!App.Palette.themed && j===2)?"#70bdff":j===1?amber:ink
                        c.globalAlpha=(.12+.85*Math.min(1,level))*(s.past?.2:i>=a && i<b?1:.48)
                        c.fillRect(x(i),yy,chart.unit+.35,20)
                    }
                    c.globalAlpha=1
                }
            }
            if(!studio.noWindow)for(let i of [a,b])line(x(i),t,x(i),chart.compact?bottom:height-16,ink,1.6)
        }
    }
    Repeater {
        model:chart.compact || studio.noWindow?0:2
        Item {
            id: handle
            required property int index
            readonly property int tick:index?chart.to:chart.from
            x:chart.px(tick)-width/2;y:31;width:64;height:chart.height-40
            Rectangle {
                anchors.horizontalCenter:parent.horizontalCenter
                width:58;height:28;radius:6;color:App.Palette.accent
                Text { anchors.centerIn:parent;text:studio.stamp(handle.tick);font.bold:true;font.pixelSize:studio.zone.includes("/")?10:15;color:App.Palette.background }
            }
            MouseArea {
                anchors.fill:parent
                cursorShape:Qt.SizeHorCursor
                onPositionChanged:e=>{
                    if(!pressed)return
                    const tick=Math.round((mapToItem(chart,e.x,e.y).x-chart.plot_left)/chart.unit)
                    studio.adjust(handle.index,tick)
                }
            }
        }
    }
}
