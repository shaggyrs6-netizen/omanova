import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../qml/Omanova" as App
import "Exposure.js" as E

ColumnLayout {
    id:page
    required property var studio
    readonly property var book:studio.book
    readonly property var p:book.shot
    readonly property var mode:E.modes[p.mode]
    readonly property var profile:App.PhotoGuideData.content?.profiles?.[book.device-1]
    readonly property var guide:App.PhotoGuideData.content?.targets?.[mode[5]]
    readonly property int span:(studio.end-studio.start)*300
    readonly property real total:E.elapsed(p)
    readonly property bool narrow:width<815
    spacing:12
    component Metric:ColumnLayout {
        property string heading
        property string value
        Layout.fillWidth:true;Layout.preferredWidth:140
        Caption{text:parent.heading;muted:true;font.pixelSize:13}
        Caption{text:parent.value;font.bold:true;font.pixelSize:page.width>990?24:19;color:App.Palette.accent;Layout.fillWidth:true}
    }
    component Selector:ColumnLayout{
        property string title
        property alias model:box.model
        property alias current:box.currentIndex
        signal choose(int index)
        Layout.fillWidth:true;Layout.preferredWidth:180
        Caption{text:parent.title;muted:true;font.pixelSize:14}
        StudioChoice {id:box;Layout.fillWidth:true;Accessible.name:parent.title;onActivated:i=>parent.choose(i)}
    }
    App.MissionPanel {
        Layout.fillWidth:true;Layout.preferredHeight:top.implicitHeight+26
        GridLayout {
            id:top;anchors.fill:parent;anchors.margins:13
            columns:page.narrow?2:4;columnSpacing:12
            Selector{title:"Photography mode";model:E.modes.map(v=>v[0]);current:p.mode;onChoose:i=>book.preset(i,[3,4,5,6,7,8,9].includes(i)?1:0)}
            Selector{title:"Device";model:E.devices;current:book.device;onChoose:i=>book.device=i}
            Selector{title:"Mount";model:E.mounts;current:p.mount;onChoose:i=>book.preset(p.mode,i)}
            Selector{title:"Optics";model:studio.allKits.map(k=>k.name);current:studio.camera;onChoose:i=>studio.camera=i}
        }
    }
    GridLayout {
        Layout.fillWidth:true;Layout.fillHeight:true;columns:page.narrow?1:2;columnSpacing:14;rowSpacing:10
        App.MissionPanel {
            Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredWidth:52
            Layout.minimumHeight:settings.implicitHeight+34
            ColumnLayout {
                id:settings;anchors.fill:parent;anchors.margins:17;spacing:9
                RowLayout {
                    Caption{text:"EXPOSURE ASSISTANT";font.bold:true;font.letterSpacing:1.7;color:App.Palette.accent;font.pixelSize:13;Layout.fillWidth:true}
                    App.MissionAction{text:"Reset";onClicked:book.preset(p.mode,p.mount)}
                }
                Caption{text:book.label;font.pixelSize:26;font.bold:true;Layout.fillWidth:true}
                Caption{text:p.mode?"Technique practice · separate from the target window":studio.noWindow?"No confirmed window · practice only":studio.times+" "+studio.zone+"   ·   "+studio.duration+" available";muted:true;Layout.fillWidth:true}
                GridLayout {
                    columns:2;Layout.fillWidth:true;columnSpacing:12;rowSpacing:10
                    Selector{title:"Shutter";model:E.shutter.map(E.seconds);current:E.shutter.indexOf(p.seconds);onChoose:i=>book.modify("seconds",E.shutter[i])}
                    Selector{title:"Sensitivity";model:E.iso.map(v=>"ISO "+v);current:E.iso.indexOf(p.iso);onChoose:i=>book.modify("iso",E.iso[i])}
                    Selector{title:"Aperture";model:E.stops.map(v=>"ƒ/"+v);current:E.stops.indexOf(p.stop);onChoose:i=>book.modify("stop",E.stops[i])}
                    Selector{title:"Between frames";model:["None","1 s","2 s","3 s","5 s","10 s"];current:[0,1,2,3,5,10].indexOf(p.gap);onChoose:i=>book.modify("gap",[0,1,2,3,5,10][i])}
                }
                RowLayout {
                    Caption {text:"Frames";Layout.fillWidth:true}
                    App.MissionAction {text:"−";Accessible.name:"Fewer frames";onClicked:book.modify("count",Math.max(1,p.count-10))}
                    TextField {
                        id:count;Layout.preferredWidth:74;implicitHeight:40;horizontalAlignment:Text.AlignHCenter;text:String(p.count)
                        color:App.Palette.ink;selectedTextColor:App.Palette.background;selectionColor:App.Palette.accent
                        background:Rectangle {radius:6;color:App.Palette.field;border.color:count.activeFocus?App.Palette.accent:App.Palette.border}
                        validator:IntValidator{bottom:1;top:9999}
                        Accessible.name:"Frame count"
                        onTextEdited:if(acceptableInput)book.modify("count",Number(text))
                        onActiveFocusChanged:if(!activeFocus)text=Qt.binding(()=>String(p.count))
                    }
                    App.MissionAction {text:"+";Accessible.name:"More frames";onClicked:book.modify("count",Math.min(9999,p.count+10))}
                    App.MissionAction {text:"Fit time";visible:p.mode===0 && page.width>440;enabled:!studio.noWindow && p.seconds<=page.span
                        onClicked:book.modify("count",Math.min(9999,Math.floor((page.span+p.gap)/(p.seconds+p.gap))))}
                }
                Rectangle {Layout.fillWidth:true;implicitHeight:1;color:App.Palette.line}
                RowLayout {
                    Metric {heading:"Integration";value:E.duration(p.seconds*p.count)}
                    Metric {heading:"With gaps";value:E.duration(page.total)}
                }
                Caption {
                    Layout.fillWidth:true;font.pixelSize:14
                    text:E.recipeWarning(p,studio.kit,studio.target,page.span)
                    color:page.total>page.span || p.mode || p.mount!==0?App.Palette.warning:App.Palette.muted
                }
            }
        }
        App.MissionPanel {
            Layout.fillWidth:true;Layout.preferredWidth:48;Layout.fillHeight:true;Layout.minimumHeight:advice.implicitHeight+34
            ColumnLayout{
                id:advice;anchors.fill:parent;anchors.margins:17;spacing:9
                Rectangle {
                    Layout.fillWidth:true;Layout.preferredHeight:88;Layout.fillHeight:true;clip:true;radius:8;color:"#061325"
                    Image {anchors.fill:parent;fillMode:Image.PreserveAspectCrop;opacity:.69;visible:!p.mode
                        source:p.mode?"":studio.useArt?"orion-art.png":"file://"+studio.dir+"/"+studio.target.id+".jpg"}
                    App.MissionIcon {visible:p.mode!==0;size:60;anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter;color:App.Palette.accent
                        name:["stars","nightlight","planet","stars","satellite_alt","flare","orbit","landscape","rocket_launch","wb_twilight"][p.mode]}
                    Caption {x:14;anchors.verticalCenter:parent.verticalCenter;color:"white";font.bold:true;font.pixelSize:21;text:book.device?E.devices[book.device]:"Test frame";style:Text.Outline;styleColor:"#050c12"}
                }
                Caption {text:book.device?"Phone setup":"Exposure check";font.bold:true;font.pixelSize:19}
                Caption {text:book.device?(profile?.[guide?.mode||"manual"]||"Select a phone profile"):mode[6];Layout.fillWidth:true}
                Caption {text:book.device?"Subject guide":"Stacking";font.bold:true;color:App.Palette.accent}
                Caption {text:book.device?(guide?.setup||mode[6]):(studio.targetIndex && !p.mode?"Align on stars. Discard visibly trailed frames, then stack the sharp ones.":mode[7]);Layout.fillWidth:true}
                Caption {
                    Layout.fillWidth:true;muted:true;font.pixelSize:14
                    text:book.device?"Use the phone guide if shutter or ISO is locked. Optics and manual settings are examples.":p.mode===0?
                        !studio.kit.pixels?"Add horizontal pixels in a camera profile for image scale.":E.scale(studio.kit).toFixed(2)+"″/px   ·   "+E.limit(studio.kit,studio.target.dec).toFixed(2)+" s to drift 2 px untracked. Check at 100%.":
                        "Example settings only. Confirm optics, framing and actual conditions before capture."
                }
                App.MissionAction {text:"Camera profiles";onClicked:profiles.open()}
            }
        }
    }
    RowLayout {
        Layout.fillWidth:true
        Caption {visible:page.width>670;Layout.fillWidth:true;muted:true;text:book.pending?"Field Mode has a separate run in progress.":"Test settings only · no camera commands";font.pixelSize:14}
        App.MissionAction{text:"Save plan";onClicked:book.queue()}
        App.MissionAction{text:book.pending?"Resume field":"Open Field Mode";primary:true;onClicked:book.prepare(null)}
    }
    Profiles {id:profiles;studio:page.studio}
}
