import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Exposure.js" as E
import "Plan.js" as P

Item {
    id:field
    required property var studio
    readonly property var book:studio.book
    readonly property var row:book.pending
    readonly property var p:row?.shot
    readonly property int tick:row?Math.min(studio.last,row.start+Math.floor(book.elapsed/300)):0
    readonly property var sample:row && studio.matches(row) && row.interval!=="Practice only"?studio.nightData.targets.find(t=>t.id===row.target)?.samples[tick]:null
    readonly property int remaining:row?Math.max(0,row.minutes*60-book.elapsed):0
    readonly property color accent:"#ff7e73"
    readonly property color ink:"#ffada1"
    readonly property color muted:"#d98077"
    readonly property color edge:"#763d39"
    readonly property var checklist:["Equipment assembled","Battery & storage checked","Alignment complete","Focus confirmed","Test exposure reviewed","Sequence started","Calibration frames checked"]
    implicitHeight:width<795?1130:620
    onVisibleChanged:if(!visible)cover.close()
    function clock(value){
        const v=Math.ceil(value)
        return [Math.floor(v/3600),Math.floor(v%3600/60),v%60].map(n=>String(n).padStart(2,"0")).join(":")
    }
    component Red:Caption {color:field.ink;font.pixelSize:17}
    component RedButton:Button {
        id:control
        property bool solid:false
        implicitHeight:49
        leftPadding:16;rightPadding:16
        contentItem:Red {text:control.text;font.bold:true;horizontalAlignment:Text.AlignHCenter;color:!control.enabled?field.muted:control.solid?"#270404":field.ink}
        background:Rectangle {radius:9;border.width:control.visualFocus?3:1;border.color:control.visualFocus?field.ink:field.edge
            color:control.solid?field.accent:control.hovered?"#471918":"#291011"}
    }
    Popup {
        id:cover;parent:Overlay.overlay
        width:parent.width;height:parent.height
        modal:true;focus:true;padding:8;closePolicy:Popup.CloseOnEscape
        background:Rectangle {color:"#0d0405"}
        contentItem:ScrollView {
            id:immersive;clip:true;contentWidth:availableWidth
            Loader {width:immersive.availableWidth;height:Math.max(immersive.availableHeight,field.implicitHeight);sourceComponent:cover.visible?dashboard:null}
        }
    }
    Loader {anchors.fill:parent;sourceComponent:cover.visible?null:dashboard}
    Component {
        id:dashboard
        Rectangle {
            id:surface
            radius:14;color:"#100506";border.color:field.edge
            readonly property bool narrow:width<795
            ColumnLayout {
                anchors.fill:parent;anchors.margins:surface.narrow?10:22;spacing:14
                RowLayout{
                    Layout.fillWidth:true
                    Red {text:"FIELD MODE   /   PRACTICE";font.pixelSize:surface.narrow?13:16;font.bold:true;font.letterSpacing:1.6;Layout.fillWidth:true}
                    RedButton {text:cover.visible?"Exit focus":"Focus view";onClicked:if(cover.visible)cover.close();else cover.open()}
                }
                GridLayout {
                    Layout.fillWidth:true;Layout.fillHeight:true;columns:surface.narrow?1:2;columnSpacing:20;rowSpacing:14
                    Rectangle {
                        Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredWidth:56;Layout.minimumHeight:478
                        color:"#1b090a";radius:12;border.color:field.edge
                        ColumnLayout {
                            anchors.fill:parent;anchors.margins:16;spacing:7
                            Red {text:field.row?.name??book.label;font.bold:true;font.pixelSize:32;Layout.fillWidth:true}
                            Red {text:field.row?(field.row.device?E.devices[field.row.device]:field.row.kit)+"   ·   "+E.seconds(field.p.seconds)+"   ·   ISO "+field.p.iso+"   ·   ƒ/"+field.p.stop:"Open the exposure plan to prepare your sequence.";color:field.muted;Layout.fillWidth:true}
                            Red {
                                visible:!!field.row && !field.p.mode
                                text:field.sample?studio.stamp(field.tick)+" "+studio.zone+"   ·   "+Math.round(field.sample.az)+"° azimuth   ·   "+Math.round(field.sample.alt)+"° up":""
                                Layout.fillWidth:true;font.bold:true
                            }
                            Red {text:book.progress?.complete?"SEQUENCE COMPLETE":book.running?(book.progress?.gap?"BETWEEN FRAMES":"TIMING EXPOSURES"):book.elapsed?"PAUSED":"READY"
                                color:field.accent;font.bold:true;font.letterSpacing:2;font.pixelSize:14;Layout.alignment:Qt.AlignHCenter}
                            Red {text:field.clock(book.progress?.left??E.elapsed(book.shot));font.family:"monospace";font.pixelSize:Math.min(76,parent.width/5.1);font.bold:true;Layout.alignment:Qt.AlignHCenter}
                            Red {text:"Sequence remaining   ·   "+book.speed+"×";color:field.muted;Layout.alignment:Qt.AlignHCenter}
                            Rectangle {
                                Layout.fillWidth:true;implicitHeight:9;radius:5;color:field.edge
                                Rectangle {height:parent.height;width:parent.width*(field.row?book.elapsed/E.elapsed(field.p):0);color:field.accent;radius:5}
                            }
                            Red {text:(book.progress?.frames??0)+" / "+(field.p?.count??book.shot.count)+" practice frames";font.bold:true;font.pixelSize:21}
                            Red {Layout.fillWidth:true;color:field.muted;text:!field.row?"No connected camera":!field.sample?"Practice timer only · no event prediction":field.remaining?E.duration(field.remaining)+" in planned window   ·   "+(!Number.isFinite(field.sample.cloud)?"Cloud unknown":field.sample.cloud>30?"Cloud warning":field.sample.alt<=field.sample.horizon?"Below skyline":field.sample.cloud+"% cloud"):"Planned imaging window ended"}
                            RowLayout {
                                RedButton {
                                    Layout.fillWidth:true;solid:true
                                    text:!field.row?"Prepare":book.running?"Pause":book.progress?.complete?"Log run":book.elapsed?"Resume":"Start"
                                    onClicked:{
                                        if(!field.row)book.prepare(null)
                                        else if(book.running)book.pause()
                                        else if(book.progress?.complete){cover.close();book.finish()}
                                        else book.play()
                                    }
                                }
                                RedButton {text:"Finish";visible:!!field.row&&!book.progress?.complete;onClicked:{cover.close();book.finish()}}
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth:true;Layout.preferredWidth:44;Layout.fillHeight:true
                        spacing:5
                        Red {text:"Setup checklist";font.bold:true;font.pixelSize:22}
                        Repeater {
                            model:field.checklist
                            RedButton {
                                required property int index
                                required property string modelData
                                readonly property bool marked:field.row?.checks.includes(index)??false
                                text:modelData;Accessible.name:(marked?"Checked ":"Unchecked ")+modelData
                                Layout.fillWidth:true;implicitHeight:42
                                contentItem:Red {text:(parent.marked?"✓    ":"○    ")+parent.text;color:parent.marked?field.accent:field.ink;font.pixelSize:16}
                                onClicked:{if(!field.row)book.prepare(null);book.check(index)}
                            }
                        }
                        RowLayout {
                            RedButton {text:book.speed===1?"Use 10×":"Use 1×";enabled:!book.running;onClicked:book.speed=book.speed===1?10:1}
                            RedButton {Layout.fillWidth:true;text:book.sound?"Chime on":"Chime off";onClicked:{book.sound=!book.sound;book.persist()}}
                        }
                        Red {text:"Practice only. Pause before closing. An interrupted run reopens paused at its last checkpoint.";font.pixelSize:14;color:field.muted;Layout.fillWidth:true}
                    }
                }
            }
        }
    }
}
