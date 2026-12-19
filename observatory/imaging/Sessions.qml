import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import "../../qml/Omanova" as App
import "Exposure.js" as E

Item {
    id:history
    required property var studio
    readonly property var book:studio.book
    readonly property var row:book.active
    property int photo:0
    property bool gallery:false
    readonly property var images:book.records.reduce((list,r)=>list.concat(r.photos.map(url=>({url,name:r.name,kit:r.kit,shot:r.shot}))),[])
    readonly property bool narrow:width<800
    implicitHeight:gallery?Math.max(400,tiles.implicitHeight+120):(row?details.implicitHeight+40:450)+(narrow?196:0)+48
    function selectSession(i){
        photo=0
        book.selected=i
        gallery=false
    }
    function actual(url){return typeof url==="string" && url.startsWith("file:///")?url:""}
    // Resolve saved backdrops against this installation after an upgrade.
    function backdrop(r) {
        if (!r?.image) return ""
        return r.image.endsWith("/orion-art.png") ? Qt.resolvedUrl("orion-art.png").toString() : studio.surveyUrl(r.target)
    }
    function thumb(r){return actual(r.photos?.[0] || backdrop(r))}
    function displayName(url){return decodeURIComponent(url.split("/").pop())}
    function compare(index){
        pair.first=index;pair.second=(index+1)%images.length
        pair.open()
    }
    FileDialog {
        id:dialog
        title:"Link local photos to this practice session"
        fileMode:FileDialog.OpenFiles
        options:FileDialog.DontUseNativeDialog
        nameFilters:["Photos (*.jpg *.jpeg *.png *.webp *.JPG *.JPEG *.PNG *.WEBP)"]
        currentFolder:"file://"+Quickshell.env("OMANOVA_PHOTO_FOLDER")
        onAccepted:{
            const next=row.photos.slice()
            for(let f of selectedFiles){
                let url=history.actual(f.toString())
                if(url && !next.includes(url))next.push(url)
            }
            book.amend({photos:next})
            history.photo=Math.max(0,next.length-1)
        }
    }
    component Photo:Item {
        id:picture
        property string url
        Rectangle {anchors.fill:parent;color:"#050b14";radius:8}
        Image {
            id:media;anchors.fill:parent
            source:history.actual(picture.url)
            fillMode:Image.PreserveAspectFit
            sourceSize:Qt.size(1600,1100)
            asynchronous:true;autoTransform:true
        }
        Caption {
            visible:!picture.url || media.status===Image.Error
            anchors.centerIn:parent;width:parent.width-24;horizontalAlignment:Text.AlignHCenter;color:"#adbed3"
            text:picture.url?"File moved or unavailable":"No linked photo"
        }
    }
    Popup {
        id:pair
        parent:Overlay.overlay
        anchors.centerIn:parent;modal:true;focus:true;padding:14
        width:parent.width-32;height:parent.height-32
        property int first:0
        property int second:1
        background:Rectangle {color:App.Palette.background;border.color:App.Palette.border;radius:12}
        contentItem:ColumnLayout {
            RowLayout {
                Caption {text:"Compare photos";font.pixelSize:21;font.bold:true;Layout.fillWidth:true}
                App.MissionAction {text:"Done";onClicked:pair.close()}
            }
            GridLayout {
                columns:pair.width>760?2:1
                Layout.fillWidth:true;Layout.fillHeight:true
                Repeater {
                    model:pair.visible?2:0
                    ColumnLayout {
                        required property int index
                        readonly property var image:history.images[index?pair.second:pair.first]
                        Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredWidth:1;Layout.preferredHeight:1
                        StudioChoice {
                            Layout.fillWidth:true
                            model:history.images.map(i=>i.name+" · "+history.displayName(i.url))
                            currentIndex:parent.index?pair.second:pair.first
                            Accessible.name:parent.index?"Second photo":"First photo"
                            onActivated:i=>{if(parent.index)pair.second=i;else pair.first=i}
                        }
                        Photo {Layout.fillWidth:true;Layout.fillHeight:true;url:parent.image?.url??""}
                        Caption {text:parent.image?parent.image.kit+"    ·    "+E.seconds(parent.image.shot.seconds)+"    ·    ISO "+parent.image.shot.iso:"";Layout.fillWidth:true}
                    }
                }
            }
        }
    }
    ColumnLayout{
        anchors.fill:parent;spacing:10
        RowLayout {
            Layout.fillWidth:true
            App.MissionAction {text:"Sessions  "+book.records.length;selected:!history.gallery;onClicked:history.gallery=false}
            App.MissionAction {text:"Photos  "+history.images.length;selected:history.gallery;onClicked:history.gallery=true}
            Item {Layout.fillWidth:true}
            App.MissionAction {visible:history.width>470;text:"Compare";enabled:history.images.length>=2;onClicked:history.compare(0)}
        }
        ColumnLayout {
            visible:history.gallery;Layout.fillWidth:true;Layout.fillHeight:true
            Caption {Layout.fillWidth:true;text:history.images.length?"Select a photo to compare. Files stay in their original folders.":"Link photos from a saved session to build your gallery.";muted:true}
            GridLayout {
                id:tiles;Layout.fillWidth:true;columns:Math.max(1,Math.floor(history.width/295));rowSpacing:12;columnSpacing:12
                Repeater {
                    model:history.gallery?history.images:[]
                    App.MissionPanel {
                        required property var modelData
                        required property int index
                        Layout.fillWidth:true;Layout.preferredWidth:history.width/tiles.columns-12;Layout.preferredHeight:250
                        ColumnLayout{
                            anchors.fill:parent;anchors.margins:10
                            Photo {Layout.fillWidth:true;Layout.fillHeight:true;url:parent.parent.modelData.url}
                            Caption {text:parent.parent.modelData.name; font.bold:true}
                            Caption {text:history.displayName(parent.parent.modelData.url);muted:true;elide:Text.ElideMiddle;maximumLineCount:1;Layout.fillWidth:true}
                        }
                        Button {
                            anchors.fill:parent;Accessible.name:"View "+history.displayName(parent.modelData.url)
                            background:Rectangle{color:"transparent";border.width:parent.activeFocus?2:0;border.color:App.Palette.accent;radius:12}
                            onClicked:if(history.images.length>=2)history.compare(parent.index);else history.selectSession(book.records.findIndex(r=>r.photos.includes(parent.modelData.url)))
                        }
                    }
                }
            }
            Item{Layout.fillHeight:true}
        }
        GridLayout {
            visible:!history.gallery;columns:history.narrow?1:2;columnSpacing:14;rowSpacing:12
            Layout.fillWidth:true;Layout.fillHeight:true
            App.MissionPanel {
                visible:book.records.length>0
                Layout.fillWidth:history.narrow;Layout.preferredWidth:Math.max(264,history.width*.29)
                Layout.fillHeight:!history.narrow;Layout.preferredHeight:history.narrow?180:1
                ListView {
                    anchors.fill:parent;anchors.margins:10;clip:true
                    model:book.records;spacing:8
                    ScrollBar.vertical:ScrollBar{}
                    delegate:Button {
                        id:card;required property int index;required property var modelData
                        width:ListView.view.width-8;height:108
                        Accessible.name:modelData.name+" "+modelData.status
                        background:Rectangle {
                            radius:9;color:card.index===book.selected?App.Palette.shade:App.Palette.field
                            border.color:card.index===book.selected||card.visualFocus?App.Palette.accent:App.Palette.line
                            border.width:card.visualFocus?3:1
                        }
                        contentItem:ColumnLayout {
                            Caption{text:card.modelData.name;font.bold:true;font.pixelSize:18}
                            Caption{text:card.modelData.interval+"  ·  "+card.modelData.status;font.pixelSize:14;color:App.Palette.accent}
                            Caption{text:card.modelData.kit+"  ·  "+card.modelData.photos.length+" photos";font.pixelSize:13;muted:true;Layout.fillWidth:true;elide:Text.ElideRight;maximumLineCount:1}
                        }
                        onClicked:history.selectSession(index)
                    }
                }
            }
            App.MissionPanel {
                Layout.fillHeight:true;Layout.fillWidth:true
                ColumnLayout {
                    visible:!history.row;anchors.centerIn:parent;width:parent.width-36;spacing:18
                    App.MissionIcon {name:"photo_camera";size:62;color:App.Palette.accent;Layout.alignment:Qt.AlignHCenter}
                    Caption {text:"Your first imaging session";font.bold:true;font.pixelSize:23;horizontalAlignment:Text.AlignHCenter;Layout.fillWidth:true}
                    Caption {text:"Save a plan from Exposure or finish a practice run. Add notes and link original and processed photos here.";muted:true;horizontalAlignment:Text.AlignHCenter;Layout.fillWidth:true}
                    App.MissionAction {text:"Plan an exposure";primary:true;Layout.alignment:Qt.AlignHCenter;onClicked:studio.tab=3}
                }
                ColumnLayout {
                    id:details;visible:!!history.row;anchors.fill:parent;anchors.margins:18;spacing:10
                    Caption {text:row?row.site+"   /   "+row.date:"";Layout.fillWidth:true;elide:Text.ElideRight;maximumLineCount:1;font.bold:true;color:App.Palette.accent;font.pixelSize:13;font.letterSpacing:1}
                    Caption {text:history.row?.name??"";font.bold:true;font.pixelSize:26}
                    Caption {text:history.row?row.kit+"   ·   "+E.devices[row.device]+"   ·   "+E.mounts[row.shot.mount]+(row.shot.mode?"":"   ·   "+row.angle+"°"):"";muted:true;Layout.fillWidth:true}
                    Caption {text:history.row?E.seconds(row.shot.seconds)+"   ·   ISO "+row.shot.iso+"   ·   ƒ/"+row.shot.stop+"   ·   "+(["Planned","Practice","Review"].includes(row.status)?row.shot.count+" planned":row.frames+" / "+row.shot.count+" practice")+" frames   ·   "+E.duration(row.shot.seconds*(["Planned","Practice","Review"].includes(row.status)?row.shot.count:row.frames)):"";Layout.fillWidth:true}
                    Caption {visible:!!row && !row.shot.mode;text:row?row.interval+" "+(row.zone||"")+"   ·   Cloud "+(row.info.cloud===null?"unknown":row.info.cloud+"%")+"   ·   Moon "+row.info.moon+"° away":"";Layout.fillWidth:true;muted:true}
                    Photo {Layout.fillHeight:true;Layout.minimumHeight:138;Layout.fillWidth:true;url:row?.photos[history.photo]||history.backdrop(row)}
                    Caption {text:row?.photos.length?history.displayName(row.photos[history.photo]||""):"Preview only · no linked photo";muted:true;font.pixelSize:13;Layout.fillWidth:true;elide:Text.ElideMiddle;maximumLineCount:1}
                    Flow {
                        Layout.fillWidth:true;Layout.preferredHeight:childrenRect.height;spacing:6
                        App.MissionAction{text:"Link photos";onClicked:dialog.open()}
                        App.MissionAction{visible:row?.photos.length>1;text:"Next photo";onClicked:history.photo=(history.photo+1)%row.photos.length}
                        App.MissionAction{visible:!!row?.photos.length;text:"Unlink";onClicked:{book.amend({photos:row.photos.filter((_,i)=>i!==history.photo)});history.photo=0}}
                    }
                    ScrollView {
                        Layout.preferredHeight:78;Layout.fillWidth:true;clip:true
                        TextArea {
                            id:notes
                            placeholderText:"Notes on focus, sky or processing…"
                            placeholderTextColor:App.Palette.muted;color:App.Palette.ink
                            Accessible.name:"Session notes";wrapMode:TextEdit.Wrap;font.pixelSize:16
                            background:Rectangle {color:App.Palette.field;radius:7;border.color:notes.activeFocus?App.Palette.accent:App.Palette.border}
                            property var recordId:history.row?.id
                            onRecordIdChanged:text=history.row?.notes??""
                            Component.onCompleted:text=history.row?.notes??""
                            onTextChanged:if(activeFocus && history.row && recordId===history.row.id && text!==history.row.notes)book.amend({notes:text})
                        }
                    }
                    Flow {
                        Layout.fillWidth:true;Layout.preferredHeight:childrenRect.height;spacing:8
                        App.MissionAction{text:"Load setup";onClicked:{if(studio.restore(JSON.stringify(row))){book.shot=row.shot;book.device=row.device;studio.tab=3}}}
                        App.MissionAction{text:book.pending?"Resume field":"Practise";primary:true;onClicked:book.prepare(row)}
                    }
                }
            }
        }
    }
}
