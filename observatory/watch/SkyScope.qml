import QtQuick
import "Watch.js" as W

Canvas {
    id: sky
    required property var rows
    required property real seconds
    required property int choice
    property var marks:[]
    signal identified(int number)
    onSecondsChanged:requestPaint()
    onRowsChanged:requestPaint()
    onChoiceChanged:requestPaint()
    onPaint:{
        const c=getContext("2d"),x=width/2,y=height/2,r=Math.min(x,y)-22
        c.reset()
        if(r<20)return
        c.font="bold 13px sans-serif";c.textAlign="center"
        function pos(p){
            const rad=p[0]*Math.PI/180,d=r*(1-p[1]/90)
            return [x-Math.sin(rad)*d,y-Math.cos(rad)*d]
        }
        function dot(X,Y,R,fill){
            c.beginPath();c.arc(X,Y,R,0,Math.PI*2)
            if(fill)c.fill();else c.stroke()
        }
        c.fillStyle="#d2071426";dot(x,y,r,true)
        c.strokeStyle="#516880";c.lineWidth=1
        for(let i=0;i<4;i++){
            const a=i*Math.PI/4
            c.beginPath();c.moveTo(x-r*Math.cos(a),y-r*Math.sin(a));c.lineTo(x+r*Math.cos(a),y+r*Math.sin(a));c.stroke()
        }
        for(let i=1;i<=3;i++)dot(x,y,r*i/3,false)
        c.fillStyle="#dfefff"
        for(let i=0;i<4;i++){
            const a=i*Math.PI/2
            c.fillText("NESW"[i],x-Math.sin(a)*(r+12),y-Math.cos(a)*(r+12)+5)
        }
        let hits=[]
        for(const row of rows){
            const pt=W.point(row,seconds)
            if(!pt)continue
            const active=row.id===choice
            c.strokeStyle=active?"#6ffff6":"#ffc077";c.fillStyle=c.strokeStyle;c.lineWidth=active?2:1
            c.beginPath()
            for(let i=0;i<row.points.length;i++){
                let v=pos(row.points[i])
                if(i===0)c.moveTo(v[0],v[1]);else c.lineTo(v[0],v[1])
            }
            c.stroke()
            const v=pos(pt);dot(v[0],v[1],active?5:3,true)
            if(active)dot(v[0],v[1],9,false)
            hits.push([v,row.id])
        }
        marks=hits
    }
    MouseArea {
        anchors.fill:parent
        onClicked:m=>{
            let best=16,id
            for(const [p,n] of sky.marks){
                const d=Math.hypot(p[0]-m.x,p[1]-m.y)
                if(d<best){best=d;id=n}
            }
            if(id)sky.identified(id)
        }
    }
}
