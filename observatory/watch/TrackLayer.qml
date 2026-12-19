import QtQuick
import "Watch.js" as Watch

Canvas {
    id: layer
    required property real longitude
    required property real latitude
    required property real radius
    required property var objects
    required property int choice
    required property real seconds
    property var home: ({lon:-86.7816,lat:36.1627})
    property color accent:"#60f3ee"
    property color secondary:"#ffc16e"
    property var paths: []
    property bool far:false
    signal picked(int number)
    signal turn(real degrees)
    onLongitudeChanged:requestPaint()
    onLatitudeChanged:requestPaint()
    onObjectsChanged:requestPaint()
    onSecondsChanged:requestPaint()
    onRadiusChanged:requestPaint()
    onChoiceChanged:requestPaint()
    onAccentChanged:requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    function project(lon,lat) {
        const r=Math.PI/180,d=(lon-longitude)*r,phi=lat*r,k=latitude*r
        const z=Math.cos(phi)*Math.cos(d)
        return [width/2+radius*Math.cos(phi)*Math.sin(d),height/2-radius*(Math.cos(k)*Math.sin(phi)-Math.sin(k)*z),Math.cos(k)*z+Math.sin(k)*Math.sin(phi)>=0]
    }
    onPaint:{
        const c=getContext("2d")
        c.reset()
        let hits=[],markers=[],hidden=false
        const first=Math.floor(seconds/60)
        for(const obj of objects){
            const active=obj.id===choice, hue=active?accent:secondary
            let last=null
            c.beginPath()
            for(let i=first+2;i<first+99;i++){
                const a=obj.track[i],p=project(a[0],a[1])
                if(!p[2]){last=null;continue}
                if(last){
                    c.lineTo(p[0],p[1])
                    hits.push([last,p,obj.id])
                }else c.moveTo(p[0],p[1])
                last=p
            }
            c.globalAlpha=active?1:.78
            c.strokeStyle=hue;c.lineWidth=active?2.6:1.6
            c.setLineDash(active?[]:[6,4]);c.stroke()
            const pt=Watch.ground(obj,seconds),v=project(pt[0],pt[1])
            if(v[2])markers.push([v,obj,hue,active])
            else if(active)hidden=true
        }
        far=hidden
        c.globalAlpha=1;c.setLineDash([])
        const base=project(home.lon,home.lat)
        if(base[2]){
            c.fillStyle="#ffffff";c.strokeStyle="#001827";c.lineWidth=2
            c.beginPath();c.moveTo(base[0],base[1]-6);c.lineTo(base[0]+6,base[1]);c.lineTo(base[0],base[1]+6);c.lineTo(base[0]-6,base[1]);c.closePath();c.fill();c.stroke()
        }
        let labels=[]
        for(const [p,obj,hue,active] of markers.reverse()){
            hits.push([p,p,obj.id])
            const x=p[0],y=p[1]
            c.fillStyle=hue;c.strokeStyle="#00111e";c.lineWidth=2
            c.beginPath();c.arc(x,y,active?6:4,0,Math.PI*2);c.fill();c.stroke()
            if(active){c.beginPath();c.arc(x,y,11,0,Math.PI*2);c.strokeStyle=hue;c.lineWidth=1;c.stroke()}
            c.font="bold 14px sans-serif"
            const w=c.measureText(obj.name).width+14
            const left=Math.min(width-w-4,Math.max(4,x+13))
            let top=y-32
            for(let i=0;i<8;i++){
                if(!labels.some(r=>left<r[0]+r[2]&&left+w>r[0]&&Math.abs(r[1]-top)<26))break
                top+=28
            }
            if(top<0)top=2
            if(top>height-23)continue
            labels.push([left,top,w]); c.fillStyle="#e806111f";c.fillRect(left,top,w,23)
            c.fillStyle=hue;c.fillText(obj.name,left+7,top+16)
        }
        paths=hits
    }
    MouseArea {
        anchors.fill:parent
        cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
        property real at:0
        property bool moved:false
        onPressed:m=>{at=m.x;moved=false}
        onPositionChanged:m=>{
            if(pressed&&Math.abs(m.x-at)>2){moved=true;layer.turn((at-m.x)*.34);at=m.x}
        }
        onClicked:m=>{
            if(moved)return
            let near=13,id=-1
            for(const [a,b,n] of layer.paths){
                const x=b[0]-a[0],y=b[1]-a[1]
                const u=Math.min(1,Math.max(0,((m.x-a[0])*x+(m.y-a[1])*y)/(x*x+y*y||1)))
                const d=Math.hypot(m.x-a[0]-x*u,m.y-a[1]-y*u)
                if(d<near){near=d;id=n}
            }
            if(id!==-1)layer.picked(id)
        }
    }
}
