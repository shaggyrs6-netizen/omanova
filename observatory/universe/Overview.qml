import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../qml/Omanova" as App
ColumnLayout {
    id:page
    required property var modelRoot
    readonly property var u:modelRoot
    signal viewBadges()
    property bool expanded:false
    spacing:u.gap
    component Heading:Text {color:u.ink;font.pixelSize:u.titleSize;font.bold:true}
    component Caption:Text {color:u.muted;font.pixelSize:u.size;elide:Text.ElideRight;textFormat:Text.PlainText}
    component Panel:Rectangle {color:"#060f1d";radius:12;border.color:App.Palette.border;clip:true}
    Item {
        id:sky;Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredHeight:page.height*.53;clip:true
        Image {anchors.fill:parent;source:"art/atlas.png";sourceClipRect:Qt.rect(0,0,1586,493);fillMode:Image.PreserveAspectCrop}
        Rectangle {anchors.fill:parent;gradient:Gradient {orientation:Gradient.Horizontal;GradientStop{position:0;color:"#071424"} GradientStop{position:.24;color:"#dc071424"}GradientStop{position:.6;color:"#38041324"}}}
        Canvas {
            visible:!page.expanded
            anchors.fill:parent;onWidthChanged:requestPaint();onHeightChanged:requestPaint()
            onPaint:{
                const c=getContext("2d");c.reset()
                c.strokeStyle="#52719aaf";c.lineWidth=1
                for(let x=.28;x<1.1;x+=.095){
                    c.beginPath();c.moveTo(x*width,0);c.quadraticCurveTo((x-.04)*width,height*.53,(x-.055)*width,height);c.stroke()
                }
                for(let y=-.1;y<1.2;y+=.22){
                    c.beginPath();c.moveTo(width*.27,y*height);c.quadraticCurveTo(width*.65,(y+.24)*height,width,(y-.02)*height);c.stroke()
                }
                const stars=[[.55,.14],[.595,.34],[.69,.26],[.705,.55],[.665,.57],[.63,.6],[.58,.87],[.723,.86]]
                c.strokeStyle="#b3c8dcf5";c.lineWidth=1.5;c.beginPath()
                for(const k of [0,1,2,3,4,5,6,7,3])c.lineTo(width*stars[k][0],height*stars[k][1])
                c.moveTo(width*.595,height*.34);c.lineTo(width*.63,height*.6);c.stroke()
                stars.forEach(([x,y],i)=>{
                    const a=x*width,b=y*height,r=i===1||i===7?24:14
                    const g=c.createRadialGradient(a,b,0,a,b,r)
                    g.addColorStop(0,"white");g.addColorStop(.18,i===1?"#ffb472":"#afceff");g.addColorStop(1,"transparent")
                    c.fillStyle=g;c.fillRect(a-r,b-r,r*2,r*2)
                    c.fillStyle="#dfffffff";c.fillRect(a-.6,b-r,1.2,2*r);c.fillRect(a-r,b-.6,2*r,1.2)
                })
            }
        }
        Rectangle {
            visible:page.expanded
            x:parent.width*.35;y:parent.height*.06;width:parent.width*.62;height:parent.height*.82
            color:"#da040d1f";border.color:App.Palette.border;radius:8
            Canvas {
                anchors.fill:parent
                onWidthChanged:requestPaint();onHeightChanged:requestPaint()
                onPaint:{
                    let c=getContext("2d");c.reset()
                    c.strokeStyle="#455b85af";c.lineWidth=1
                    for(let i=0;i<=6;i++){
                        const x=width*(.016+.968*i/6)
                        c.beginPath();c.moveTo(x,0);c.lineTo(x,height);c.stroke()
                    }
                    for(let j=0;j<=6;j++){
                        const y=height*(.049+.963*j/6)
                        c.beginPath();c.moveTo(0,y);c.lineTo(width,y);c.stroke()
                    }
                }
            }
        }
        Repeater {
            model:page.expanded?u.items.filter(t=>t.ra!=null).map(t=>[t.key,.96-t.ra/24*.60,.1+(90-t.dec)/180*.73]):
                [["M31",.39,.17],["M13",.49,.53],["M51",.82,.44],["M42",.66,.727],["M45",.856,.145],["M57",.415,.83],["M81",.91,.64]]
            Button {
                id:point;required property var modelData
                x:sky.width*modelData[1]-width/2;y:sky.height*modelData[2]-height/2
                width:page.expanded?15:36;height:width
                Accessible.name:modelData[0];hoverEnabled:true
                ToolTip.visible:hovered||visualFocus;ToolTip.text:modelData[0]+" · "+(u.seen.includes(modelData[0])?"Seen":"To discover")
                background:Rectangle {anchors.centerIn:parent;width:point.hovered||point.visualFocus?18:page.expanded?9:14;height:width;radius:width/2;color:u.seen.includes(point.modelData[0])?u.cyan:"#80051525";border.color:u.cyan;border.width:2}
                contentItem:Item {}
                onClicked:u.inspect(modelData[0])
                Caption {visible:!page.expanded&&["M42","M45"].includes(point.modelData[0]);text:"──  "+point.modelData[0];x:30;y:0;color:"white";font.bold:true}
            }
        }
        Column {
            x:u.slim?20:32;anchors.verticalCenter:parent.verticalCenter;spacing:u.slim?10:17
            Caption {text:"★   YOUR SKY   /   "+(u.year||"ALL YEARS");color:u.cyan;font.bold:true;font.letterSpacing:2}
            Column {
                spacing:-6
                Heading {text:u.stats.objects.length;font.pixelSize:Math.min(sky.height*.265,sky.width*.10);color:"#f3f7ff"}
                Heading {text:u.stats.objects.length===1?"object seen":"objects seen";font.pixelSize:Math.min(sky.height*.095,sky.width*.033);color:"#f3f7ff"}
            }
            Caption {text:u.stats.nights+(u.stats.nights===1?" night":" nights")+"    ·    "+u.stats.sites.length+(u.stats.sites.length===1?" location":" locations");color:"white";font.pixelSize:u.size+2}
            App.MissionAction {primary:true;text:page.expanded?"Show highlights":"Explore sky map";onClicked:page.expanded=!page.expanded}
        }
        Caption {anchors.bottom:parent.bottom;anchors.right:parent.right;anchors.margins:18;color:"white";text:page.expanded?"Messier · RA / Dec    ·    Select a point":"●  Seen       ○  To discover"}
    }
    RowLayout {
        Layout.preferredHeight:page.height*.44;Layout.fillHeight:true;spacing:u.gap
        Panel {
            Layout.fillWidth:true;Layout.preferredWidth:550;Layout.fillHeight:true
            ColumnLayout {
                anchors.fill:parent;anchors.margins:u.gap;spacing:14
                Heading {text:u.rows.length?"Recent discoveries":"Explore the passport"}
                RowLayout {
                    spacing:10;Layout.fillHeight:true;Layout.fillWidth:true
                    Repeater {
                        model:u.rows.length?u.stats.objects.slice(0,3):u.items.slice(0,3).map(t=>Object.assign({},t,{title:t.name}))
                        Button {
                            id:obj;required property var modelData
                            Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredWidth:150;Layout.minimumWidth:0;padding:0
                            Accessible.name:modelData.title
                            onClicked:modelData.id?u.jump(modelData):u.inspect(modelData.key)
                            background:Rectangle {color:"transparent";border.color:obj.visualFocus||obj.hovered?u.cyan:"transparent";radius:6}
                            contentItem:ColumnLayout {
                                spacing:7
                                Picture {subject:obj.modelData;Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:0}
                                Caption {Layout.fillWidth:true;text:obj.modelData.title;color:u.ink;font.bold:true}
                                Caption {Layout.fillWidth:true;text:obj.modelData.id?u.dateLabel(obj.modelData.date,"d MMM"):obj.modelData.key+"  ·  View target"}
                            }
                        }
                    }

                }
            }
        }
        Panel {
            Layout.fillWidth:true;Layout.preferredWidth:465;Layout.fillHeight:true
            ColumnLayout {
                anchors.fill:parent;anchors.margins:u.gap;spacing:10
                RowLayout {
                    Heading {text:"Mission patches";Layout.fillWidth:true}
                    App.MissionAction {text:"View all  ›";onClicked:page.viewBadges()}
                }
                RowLayout {
                    Layout.fillHeight:true;Layout.fillWidth:true;spacing:5
                    Repeater {
                        model:u.badges.slice(0,3)
                        Button {
                            id:patch;required property var modelData
                            Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumWidth:0;Layout.preferredWidth:160;padding:0
                            Accessible.name:modelData.name
                            onClicked:page.viewBadges()
                            background:Rectangle {color:"transparent";border.color:patch.visualFocus||patch.hovered?u.cyan:"transparent";radius:7}
                            contentItem:ColumnLayout {
                                Patch {number:patch.modelData.id;Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumWidth:0;Layout.minimumHeight:0;opacity:patch.modelData.earned?1:.34}
                                Caption {text:patch.modelData.name;color:u.ink;font.bold:true;Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter}
                            }
                        }
                    }
                }
            }
        }
    }
}
