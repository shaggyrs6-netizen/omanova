import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../qml/Omanova" as App
Popup {
    id:editor
    required property var studio
    anchors.centerIn:Overlay.overlay
    parent:Overlay.overlay
    modal:true;focus:true; padding:20
    width:Math.min(480,parent.width-16);height:Math.min(486,parent.height-16)
    background:Rectangle {color:App.Palette.surface;radius:12;border.color:App.Palette.border}
    component Entry:TextField {
        Layout.fillWidth:true;implicitHeight:42;color:App.Palette.ink;placeholderTextColor:App.Palette.muted
        background:Rectangle{color:App.Palette.field;radius:7;border.color:parent.activeFocus?App.Palette.accent:App.Palette.border}
    }
    contentItem:ScrollView{
        id:area;clip:true;contentWidth:availableWidth
        ColumnLayout {
            width:area.availableWidth;spacing:10
            Caption{text:"Add camera setup";font.pixelSize:23;font.bold:true}
            Caption{text:studio.live?"Saved locally in Imaging Studio. Use effective focal length including any reducer.":"Saved in this preview only. Use effective focal length including any reducer.";Layout.fillWidth:true;muted:true}
            Entry {id:title;placeholderText:"Setup name";maximumLength:36;Accessible.name:placeholderText}
            GridLayout{
                columns:2;Layout.fillWidth:true
                Caption{text:"Sensor width (mm)"} Entry{id:w;text:"22.3";Accessible.name:"Sensor width"}
                Caption{text:"Height (mm)"} Entry{id:h;text:"14.9";Accessible.name:"Sensor height"}
                Caption{text:"Focal length (mm)"} Entry{id:f;text:"400";Accessible.name:"Focal length"}
                Caption{text:"Horizontal pixels"} Entry{id:px;text:"6000";Accessible.name:"Horizontal resolution"}
            }
            Caption {text:"Use a unique name, positive dimensions and a diagonal field of 6° or less for this survey.";Layout.fillWidth:true;muted:true;font.pixelSize:13}
            RowLayout{
                App.MissionAction{text:"Cancel";onClicked:editor.close()}
                App.MissionAction {
                    text:"Save & select";primary:true
                    enabled:title.text.trim()!=="" && !studio.allKits.some(k=>k.name===title.text.trim()) &&
                        +w.text>=1 && +h.text>=1 && +f.text>=1 && +f.text<=10000 && Math.hypot(+w.text,+h.text)/+f.text<=.1048 &&
                        Number.isInteger(+px.text) && +px.text>=100 && +px.text<=100000
                    onClicked:{
                        const k={name:title.text.trim(),w:+w.text,h:+h.text,f:+f.text,pixels:+px.text}
                        studio.book.kits=[...studio.book.kits,k]
                        studio.book.persist()
                        studio.camera=studio.allKits.length-1
                        title.clear();editor.close()
                    }
                }
            }
        }
    }
}
