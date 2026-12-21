import QtQuick
import "../../qml/Omanova" as App
import "PlanWeek.js" as P
Canvas {
    id:graph
    required property var row
    property bool strip:false
    property bool selected:false
    property int hoverTick:-1
    readonly property color teal:App.Palette.accent
    readonly property color ink:App.Palette.ink
    readonly property color gold:App.Palette.warning
    readonly property int inset:strip?0:width<780?112:155
    readonly property int edge:strip?0:42
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    onRowChanged:requestPaint()
    onSelectedChanged:requestPaint()
    onTealChanged:requestPaint()
    onHoverTickChanged:requestPaint()
    onPaint:{
        const c=getContext("2d");c.reset()
        if(!row||width<100||height<10)return
        const count=row.flags.length
        const step=(width-inset-edge)/count, x=i=>inset+i*step
        const size=width<780?12:14
        const muted=App.Palette.muted, red=App.Palette.observingMode==="red"
        function box(i,j,y,h,color,alpha){
            c.fillStyle=color;c.globalAlpha=alpha;c.fillRect(Math.round(x(i)),y,Math.round(x(j))-Math.round(x(i)),h);c.globalAlpha=1
        }
        function line(i,y,y2,color,alpha){
            c.strokeStyle=color;c.globalAlpha=alpha;c.beginPath();c.moveTo(x(i),y);c.lineTo(x(i),y2);c.stroke();c.globalAlpha=1
        }
        function label(s,u,v,color,align,bold){
            c.font=(bold?"bold ":"")+size+"px sans-serif";c.textAlign=align;c.fillStyle=color;c.fillText(s,u,v)
        }
        if(strip){
            box(0,count,0,height,red?"#331313":"#142841",1)
            for(let i=0;i<count;i++){
                if(!row.dark[i]||row.moon[i])box(i,i+1,0,height,gold,row.dark[i]?.16:.38)
                if(row.clouds[i]>30)box(i,i+1,0,height,muted,row.clouds[i]*.003)
                if(row.flags[i]){
                    const fade=Math.min(1,(i-row.start+2)/8,(row.end-i+1)/8)
                    box(i,i+1,0,height,teal,.32+.48*Math.max(0,fade))
                }
            }
            for(let i=0;i<=count;i+=count/6)line(i,0,height,muted,.48)
            if(!row.known||row.status==="Provisional"){
                c.setLineDash([5,4]);c.strokeStyle=muted;c.strokeRect(1,1,width-2,height-2);c.setLineDash([])
            }
            if(!row.known||row.status==="Unconfirmed"){
                c.fillStyle=App.Palette.field;c.fillRect(3,3,width-6,height-6)
                label(!row.known?"Forecast pending":"Visibility unconfirmed",width/2,height/2+5,ink,"center",false)
            }else if(selected&&row.length){
                box(row.start,row.end,1,height-2,teal,1)
                const room=step*row.length>125
                const backwards=x(row.end)>width-130
                label(P.span(row),room?x((row.start+row.end)/2):backwards?x(row.start)-8:x(row.end)+8,height/2+5,room?App.Palette.background:ink,room?"center":backwards?"right":"left",true)
            }
            return
        }
        const base=height-29, band=Math.min(26,height*.11), high=Math.max(48+2*band,base-height*.37)
        const y=h=>base-Math.max(0,h)/90*(base-high)
        for(let i=0;i<count;i++){
            box(i,i+1,33,band,row.dark[i]?(red?"#4e2020":"#20395b"):gold,row.dark[i]?.74:.72)
            if(row.moon[i])box(i,i+1,33+band-4,4,gold,.85)
            if(row.clouds[i]!=null)box(i,i+1,39+band,band,muted,.2+row.clouds[i]*.003)
        }
        label("Darkness",1,37+band/2,ink,"left")
        label("Cloud cover",1,44+band*1.5,ink,"left")
        if(!row.known)label("Forecast pending",inset+10,44+band*1.5,muted,"left")
        label(row.special?"Pass":row.id==="Meteors"?"Skyline":"Altitude",1,high+12,ink,"left")
        for(let h of [0,45,90]){
            c.fillStyle=App.Palette.line;c.fillRect(inset,y(h),x(count)-inset,1)
            label(h+"°",inset-10,y(h)+4,muted,"right")
        }
        for(let i=0;i<=count;i+=count/6){
            label(P.labelAt(row,Math.round(i)),x(i),20,ink,"center")
            c.setLineDash([4,5]);line(i,26,base,muted,.6);c.setLineDash([])
        }
        for(let which of ["alt","horizon"]){
            c.beginPath()
            for(let i=0;i<=count;i++){
                if(i===0)c.moveTo(x(i),y(row[which][i]))
                else c.lineTo(x(i),y(row[which][i]))
            }
            c.strokeStyle=which==="alt"?teal:gold;c.lineWidth=which==="alt"?2:1;c.stroke()
            c.lineTo(x(count),base);c.lineTo(x(0),base);c.closePath()
            c.fillStyle=which==="alt"?teal:App.Palette.background;c.globalAlpha=which==="alt"?.15:.85;c.fill();c.globalAlpha=1
        }
        if(row.length){
            box(row.start,row.end,30,base-30,teal,.12)
            for(let i of [row.start,row.end]){
                line(i,30,base+5,teal,.9)
                label(P.labelAt(row,Math.round(i)),x(i),base+23,teal,row.length*step>65?"center":i===row.start?"right":"left",true)
            }
        }
        if(hoverTick>=0)line(hoverTick,27,base,ink,1)
    }
    HoverHandler {
        enabled:!graph.strip
        onPointChanged:graph.hoverTick=Math.min(graph.row.flags.length,Math.round((point.position.x-graph.inset)*graph.row.flags.length/(graph.width-graph.inset-graph.edge)))
        onHoveredChanged:if(!hovered)graph.hoverTick=-1
    }
}
