import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../qml/Omanova" as App
import "History.js" as H
ColumnLayout {
    id:book
    required property var modelRoot
    readonly property var u:modelRoot
    signal viewBadges()
    readonly property var item:u.target
    readonly property var visit:u.sighting
    readonly property int count:u.collection.filter(t=>u.seen.includes(t.key)).length
    readonly property real ratio:count/Math.max(1,u.collection.length)
    readonly property int which:!item?0:item.kind==="Galaxy"?2:item.group==="Messier"?4:
        item.group==="Satellites"?1:item.group==="Lunar phases"?5:item.key==="Mars"?3:
        item.key==="Saturn"?10:item.key==="Comet"?11:0
    readonly property var award:u.badges[which]
    readonly property bool compact:width<850
    spacing:u.gap
    component Panel:Rectangle {radius:11;color:App.Palette.field;border.color:App.Palette.border;clip:true}
    component TextLine:Text {textFormat:Text.PlainText;color:u.ink;font.pixelSize:u.size;elide:Text.ElideRight}
    Panel {
        Layout.fillWidth:true;Layout.preferredHeight:Math.max(108,Math.min(book.height*.19,165))
        Canvas {
            anchors.fill:parent
            onWidthChanged:requestPaint()
            onHeightChanged:requestPaint()
            onPaint:{
                let c=getContext("2d");c.reset()
                c.strokeStyle="#194d91b8";c.lineWidth=.9
                for(let i=0;i<60;i++){
                    c.beginPath()
                    for(let j=0;j<420;j++){
                        const t=j/419
                        c.lineTo(width*t,height*(.5+.39*Math.sin(t*17+i*.16)*Math.cos(t*6+i*.06)))
                    }
                    c.stroke()
                }
            }
        }
        RowLayout {
            anchors.fill:parent;anchors.margins:u.gap;spacing:u.slim?18:30
            Rectangle {
                visible:!book.compact;Layout.preferredHeight:parent.height*.86;Layout.preferredWidth:Layout.preferredHeight
                color:"transparent";radius:width/2;border.color:u.gold
                Rectangle {anchors.centerIn:parent;width:parent.width*1.19;height:parent.height*.52;color:"transparent";border.color:u.gold;radius:height/2;rotation:-35}
                TextLine {anchors.centerIn:parent;font.pixelSize:parent.width*.48;color:u.gold;text:"✦"}
            }
            Rectangle {visible:!book.compact;Layout.fillHeight:true;Layout.preferredWidth:1;color:u.gold}
            ColumnLayout {
                Layout.fillWidth:true;spacing:8
                TextLine {Layout.fillWidth:true;font.pixelSize:u.slim?23:34;font.bold:true;text:u.group+(u.group==="Messier"?" collection":"")}
                TextLine {text:book.count+" of "+u.collection.length+" observed";font.pixelSize:u.size+2}
                RowLayout {
                    Rectangle {
                        Layout.fillWidth:true;Layout.maximumWidth:490;Layout.preferredHeight:9;radius:5;color:App.Palette.line
                        Rectangle {height:parent.height;radius:5;color:u.cyan;width:parent.width*book.ratio}
                    }
                    TextLine {text:Math.round(book.ratio*100)+"%"}
                }
            }
            Rectangle {
                visible:book.width>690
                Layout.preferredWidth:Math.min(book.width*.25,324);Layout.preferredHeight:u.slim?51:70;Layout.rightMargin:12
                rotation:-9;radius:6;border.width:3;border.color:u.gold;color:"#95071224"
                TextLine {
                    anchors.fill:parent;anchors.margins:8;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter
                    font.pixelSize:u.slim?17:24;font.bold:true;color:u.gold;fontSizeMode:Text.Fit;minimumPixelSize:12
                    text:book.visit?(book.item.key+"   •   "+u.dateLabel(book.visit.date)).toUpperCase():"✦   TO DISCOVER"
                }
            }
        }
    }
    RowLayout {
        Layout.fillHeight:true;Layout.fillWidth:true;spacing:u.gap
        Panel {
            Layout.fillHeight:true;Layout.fillWidth:true;Layout.preferredWidth:650
            ColumnLayout {
                anchors.fill:parent;anchors.margins:u.gap;spacing:12
                RowLayout {
                    App.MissionAction {
                        text:u.group+"  ▾";onClicked:groups.open()
                        Menu {
                            id:groups;implicitWidth:205
                            background:Rectangle {color:App.Palette.surface;radius:9;border.color:App.Palette.border}
                            Repeater {
                                model:H.unique(u.items.map(t=>t.group))
                                MenuItem {
                                    required property string modelData
                                    text:modelData
                                    background:Rectangle {color:parent.highlighted?App.Palette.hover:"transparent"}
                                    contentItem:TextLine {text:parent.text}
                                    onTriggered:{u.group=modelData;u.filter="All";u.targetKey="";cards.positionViewAtBeginning()}
                                }
                            }
                        }
                    }
                    Item {Layout.fillWidth:true}
                    Repeater {
                        model:["All","Seen","Unseen"]
                        App.MissionAction {
                            required property string modelData
                            text:modelData;selected:u.filter===modelData
                            leftPadding:book.compact?6:14;rightPadding:leftPadding
                            onClicked:{u.filter=modelData;cards.positionViewAtBeginning()}
                        }
                    }
                }
                GridView {
                    id:cards;Layout.fillHeight:true;Layout.fillWidth:true;clip:true
                    cellWidth:(width-7)/(width<490?2:3)
                    cellHeight:Math.floor(height/2)
                    model:u.filtered;boundsBehavior:Flickable.StopAtBounds
                    ScrollBar.vertical:ScrollBar {}
                    Component.onCompleted:Qt.callLater(()=>{if(book.item)positionViewAtIndex(u.filtered.indexOf(book.item),GridView.Contain)})
                    TextLine {visible:!cards.count;anchors.centerIn:parent;text:"No matches. Try All."}
                    delegate:Button {
                        id:card;required property var modelData
                        readonly property bool found:u.seen.includes(modelData.key)
                        readonly property bool activeCard:book.item?.key===modelData.key
                        width:cards.cellWidth-9;height:cards.cellHeight-9;padding:3
                        Accessible.name:modelData.key+" "+modelData.name+(found?", seen":", unseen")
                        background:Rectangle {color:App.Palette.field;border.color:card.activeCard||card.visualFocus||card.hovered?u.cyan:App.Palette.line;border.width:card.activeCard?3:1;radius:10}
                        onClicked:u.targetKey=modelData.key
                        ToolTip.visible:hovered&&modelData.art<0
                        ToolTip.text:modelData.name+" · "+(modelData.sky||modelData.group)
                        contentItem:Picture {
                            subject:card.modelData;dimmed:!card.found
                            Rectangle {anchors.fill:parent;gradient:Gradient {GradientStop {position:.33;color:"transparent"}GradientStop {position:1;color:"#fe040b16"}}}
                            Rectangle {
                                anchors.top:parent.top;anchors.right:parent.right;anchors.margins:11
                                width:24;height:24;radius:12;color:card.found?u.cyan:"#60000000";border.color:card.found?u.cyan:"white"
                                TextLine {anchors.centerIn:parent;text:card.found?"✓":"";color:"#04101b";font.bold:true}
                            }
                            Column {
                                anchors.bottom:parent.bottom;anchors.left:parent.left;anchors.right:parent.right;anchors.margins:12
                                TextLine {visible:card.modelData.group==="Messier";color:"white";font.bold:true;font.pixelSize:u.titleSize;text:card.modelData.key}
                                TextLine {width:parent.width;color:"white";font.pixelSize:u.size+1;text:card.modelData.name}
                            }
                        }
                    }
                }
            }
        }
        Panel {
            Layout.fillHeight:true;Layout.fillWidth:true;Layout.preferredWidth:310;Layout.minimumWidth:book.compact?235:285
            ColumnLayout {
                anchors.fill:parent;anchors.margins:u.gap;spacing:u.slim?6:10
                visible:!!book.item
                Button {
                    Layout.fillHeight:true;Layout.fillWidth:true;Layout.minimumHeight:40;Layout.minimumWidth:0
                    background:Rectangle {color:"transparent";border.color:parent.visualFocus?u.cyan:"transparent"}
                    contentItem:Patch {number:book.which;opacity:book.award.earned?1:.43}
                    Accessible.name:"All mission patches";onClicked:book.viewBadges()
                }
                TextLine {Layout.fillWidth:true;font.pixelSize:u.titleSize+2;font.bold:true;text:book.award.name}
                TextLine {color:u.cyan;font.bold:true;text:book.award.earned?"Earned "+u.dateLabel(book.award.earned.date):book.award.count+" / "+book.award.goal+" towards this patch"}
                TextLine {Layout.fillWidth:true;wrapMode:Text.Wrap;text:book.award.rule}
                Rectangle {Layout.fillWidth:true;Layout.preferredHeight:1;color:App.Palette.border}
                TextLine {Layout.fillWidth:true;wrapMode:Text.Wrap;font.bold:true;font.pixelSize:u.size+3;text:book.item?(book.item.group==="Messier"?book.item.key+" · ":"")+book.item.name:""}
                TextLine {Layout.fillWidth:true;text:book.visit?(book.visit.first?"First seen ":"Seen ")+u.dateLabel(book.visit.date):"Unseen in this selection"}
                TextLine {Layout.fillWidth:true;color:u.muted;text:book.visit?[book.visit.kit,book.visit.place].filter(Boolean).join(" · "):book.item?.sky||book.item?.kind||""}
                App.MissionAction {Layout.fillWidth:true;primary:true;visible:!!book.visit;text:"View observation";onClicked:u.jump(book.visit)}
                App.MissionAction {Layout.fillWidth:true;primary:true;visible:!book.visit&&book.item?.ra!=null;text:"Find in Sky Finder";onClicked:u.findTarget(book.item.key)}
                App.MissionAction {Layout.fillWidth:true;visible:!book.visit&&book.item?.ra!=null;text:"Add to My Night";onClicked:u.addTarget(book.item.key)}
                App.MissionAction {Layout.fillWidth:true;visible:!book.visit&&!!book.item;text:"Log sighting";onClicked:u.recordTarget(book.item.key)}
            }
        }
    }
}
