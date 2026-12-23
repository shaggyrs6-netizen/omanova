import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Dialogs as Dialogs
import "../../qml/Omanova" as App
import "History.js" as H
ColumnLayout {
    id:page
    required property var modelRoot
    readonly property var u:modelRoot
    signal viewBadges()
    Dialogs.FileDialog {
        id:photoPicker
        property string entryId
        title:"Link a local photo to this observation"
        nameFilters:["Photos (*.jpg *.jpeg *.png *.webp *.JPG *.JPEG *.PNG)"]
        onAccepted:{
            if(selectedFile.toString().startsWith("file:///"))u.attach(entryId,selectedFile.toString())
            else u.tell("Choose a local photograph")
        }
    }
    readonly property var e:u.current
    property bool wide:false
    property real zoom:1
    readonly property var positions:[[.495,.51],[.30,.27],[.34,.72],[.62,.20],[.82,.62],[.70,.70],[.45,.82],[.91,.39]]
    spacing:u.gap
    function scaleBy(factor){
        const x=(map.contentX+map.width/2)/map.contentWidth
        const y=(map.contentY+map.height/2)/map.contentHeight
        zoom=Math.min(3,Math.max(1,zoom*factor))
        map.contentX=Math.max(0,Math.min(map.contentWidth-map.width,x*map.contentWidth-map.width/2))
        map.contentY=Math.max(0,Math.min(map.contentHeight-map.height,y*map.contentHeight-map.height/2))
    }
    component Txt:Text {color:u.ink;font.pixelSize:u.size;elide:Text.ElideRight;textFormat:Text.PlainText}
    component Title:Txt {font.pixelSize:u.titleSize;font.bold:true}
    component Panel:Rectangle {color:App.Palette.field;radius:10;border.color:App.Palette.border;clip:true}
    Item {
        id:region;Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredHeight:page.height*.42;clip:true
        Flickable {
            id:map;anchors.fill:parent;clip:true;contentWidth:width*page.zoom;contentHeight:height*page.zoom;boundsBehavior:Flickable.StopAtBounds
            Image {
                x:u.live&&!page.wide?map.width*.30:0
                width:map.contentWidth-x;height:map.contentHeight
                source:u.live?"../../mission-control/assets/earth.jpg":"art/atlas.png"
                sourceClipRect:u.live?Qt.rect(0,0,0,0):Qt.rect(0,498,1586,494);fillMode:Image.Stretch
                Rectangle {anchors.fill:parent;color:"#3610243a"}
                Txt {visible:!u.live;x:parent.width*.796;y:parent.height*.37;text:"Knoxville";color:"white";font.bold:true;style:Text.Outline;styleColor:"#061829"}
                Txt {visible:page.wide&&!u.live;x:parent.width*.15;y:parent.height*.21;text:"Nashville";color:"white";font.bold:true;style:Text.Outline;styleColor:"#061829"}
                Rectangle {
                    anchors.fill:parent;visible:!page.wide
                    gradient:Gradient {orientation:Gradient.Horizontal;GradientStop{position:0;color:"#fa07121f"}GradientStop{position:.23;color:"#d5081626"}GradientStop{position:.57;color:"transparent"}}
                }
                Repeater {
                    model:u.pins
                    Button {
                        id:marker
                        required property string modelData
                        required property int index
                        readonly property var entries:u.journal.filter(row=>row.place===modelData)
                        readonly property bool activeSite:(page.e?.place||u.place||u.pins[0])===modelData
                        visible:u.live||entries.length>0;z:activeSite?3:1
                        x:parent.width*(u.live?u.sites[index].x:page.positions[index][0])-width/2
                        y:parent.height*(u.live?u.sites[index].y:page.positions[index][1])-height*.78
                        width:activeSite?50:39;height:width
                        Accessible.name:modelData+" · "+entries.length+" observations"
                        background:Item {}
                        contentItem:Item {}
                        Rectangle {
                            anchors.centerIn:parent;width:parent.width*.53;height:width
                            rotation:45;radius:width*.48;color:marker.activeSite?u.cyan:u.gold
                            border.color:marker.visualFocus?"white":"transparent";border.width:3
                            Rectangle {anchors.bottom:parent.bottom;anchors.right:parent.right;width:parent.width/2;height:width;color:parent.color}
                            Rectangle {anchors.centerIn:parent;color:"#061729";width:parent.width*.44;height:width;radius:width/2}
                        }
                        Rectangle {
                            visible:marker.activeSite||marker.hovered||marker.visualFocus||page.wide
                            anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.top
                            width:pinName.implicitWidth+20;height:30;radius:7;color:"#e5091727";border.color:marker.activeSite?u.cyan:App.Palette.border
                            Txt {id:pinName;anchors.centerIn:parent;text:marker.modelData;font.bold:true;color:"white"}
                        }
                        onClicked:{if(entries.length)u.selected=entries[0].id;else {u.place=modelData;u.selected="";u.starsOnly=false;}page.wide=false;page.zoom=1;map.contentX=0;map.contentY=0}
                    }
                }
            }
        }
        Column {
            visible:!page.wide;x:u.slim?20:34;anchors.verticalCenter:parent.verticalCenter;spacing:u.slim?9:17
            Txt {text:"OBSERVING HISTORY";color:u.cyan;font.bold:true;font.letterSpacing:2}
            Title {text:u.stats.nights+(u.stats.nights===1?" night":" nights");font.pixelSize:u.slim?36:53;color:"white"}
            Txt {text:u.live?u.pins.length+" saved · "+u.stats.sites.length+" visited":u.stats.sites.length+" locations    ·    "+u.stats.objects.length+" objects";font.pixelSize:u.size+2;color:"white"}
            App.MissionAction {text:"View full map   ↗";onClicked:page.wide=true}
        }
        App.MissionAction {visible:page.wide;x:12;y:12;text:"Back to journal";onClicked:{page.wide=false;page.zoom=1;map.contentX=0;map.contentY=0}}
        Column {
            anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.margins:15;spacing:5
            App.MissionAction {text:"+";Accessible.name:"Zoom in";enabled:page.zoom<3;onClicked:{page.wide=true;page.scaleBy(1.5)}}
            App.MissionAction {text:"−";Accessible.name:"Zoom out";enabled:page.zoom>1;onClicked:page.scaleBy(1/1.5)}
        }
        Txt {anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.rightMargin:74;anchors.bottomMargin:12;text:u.live?"Saved locations · offline map":"Illustrative map";color:"white";font.pixelSize:13;style:Text.Outline;styleColor:"#061425"}
    }
    RowLayout {
        visible:!page.wide;Layout.fillHeight:true;Layout.preferredHeight:page.height*.55;spacing:u.gap
        Panel {
            Layout.fillHeight:true;Layout.fillWidth:true;Layout.preferredWidth:335
            ColumnLayout {
                anchors.fill:parent;anchors.margins:u.gap;spacing:12
                Title {text:"Night by night"}
                Txt {
                    Layout.fillWidth:true;visible:!u.journal.length
                    wrapMode:Text.Wrap;color:u.muted
                    text:u.starsOnly?"Star an observation to see it here.":u.log.length?"Try another year or location.":"Choose a target in the passport and log your first sighting. Your nights will appear here."
                }
                ListView {
                    id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true
                    model:u.journal;spacing:9
                    currentIndex:page.e?u.journal.findIndex(row=>row.id===page.e.id):-1
                    highlightMoveDuration:0
                    ScrollBar.vertical:ScrollBar {}
                    delegate:Item {
                        id:entry;required property var modelData
                        width:list.width-10;height:Math.max(76,(list.height-19)/3)
                        readonly property bool chosen:modelData.id===page.e?.id
                        Rectangle {x:8;width:1;height:parent.height+10;color:App.Palette.border}
                        Rectangle {width:14;height:14;x:1;anchors.verticalCenter:parent.verticalCenter;radius:7;color:entry.chosen?u.cyan:App.Palette.field;border.color:u.cyan}
                        Button {
                            anchors.fill:parent;anchors.leftMargin:25;padding:8
                            Accessible.name:entry.modelData.title+" "+entry.modelData.date
                            background:Rectangle {radius:10;color:entry.chosen?App.Palette.button:App.Palette.field;border.width:entry.chosen?2:1;border.color:entry.chosen||parent.hovered||parent.visualFocus?u.cyan:App.Palette.line}
                            contentItem:RowLayout {
                                spacing:12
                                Picture {subject:entry.modelData;Layout.preferredHeight:parent.height;Layout.preferredWidth:Math.min(parent.height,parent.width*.29);visible:page.width>770}
                                ColumnLayout {
                                    Layout.fillWidth:true
                                    Txt {Layout.fillWidth:true;text:u.dateLabel(entry.modelData.date);font.bold:true;font.pixelSize:u.size+2}
                                    Txt {Layout.fillWidth:true;text:entry.modelData.place+" · "+entry.modelData.title;color:u.muted;font.pixelSize:u.size-1}
                                }
                                Txt {visible:!u.slim;text:"›";font.pixelSize:24}
                            }
                            onClicked:u.selected=entry.modelData.id
                        }
                    }
                }
            }
        }
        Panel {
            Layout.fillHeight:true;Layout.fillWidth:true;Layout.preferredWidth:665
            Column {
                visible:!page.e;anchors.centerIn:parent;spacing:14
                Title {text:u.starsOnly?"No favourites here":"No observations here";font.pixelSize:u.size}
                App.MissionAction {text:u.starsOnly?"Show all observations":"Explore the passport";onClicked:{if(u.starsOnly)u.starsOnly=false;else u.tab=1}}
            }
            GridLayout {
                visible:!!page.e;columns:2
                anchors.fill:parent;anchors.margins:u.gap;columnSpacing:u.gap
                Picture {
                    Layout.fillHeight:true;Layout.preferredWidth:parent.width*(page.width<760?.37:.49);Layout.minimumWidth:0;Layout.rowSpan:2
                    subject:page.e
                    Image {
                        anchors.fill:parent;fillMode:Image.PreserveAspectFit
                        source:u.photos[page.e?.id]||""
                        sourceSize.width:1200;asynchronous:true
                        visible:status===Image.Ready
                        Rectangle {anchors.fill:parent;color:"#020a16";z:-1}
                    }
                    App.MissionAction {
                        anchors.right:parent.right;anchors.top:parent.top;anchors.margins:8
                        text:u.favourites.includes(page.e?.id)?"★":"☆"
                        Accessible.name:"Toggle favourite"
                        contentItem:Txt {text:parent.text;color:u.gold;font.pixelSize:24}
                        onClicked:u.favourite(page.e)
                    }
                }
                ColumnLayout {
                    Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumWidth:0;spacing:u.slim?5:12
                    Title {Layout.fillWidth:true;wrapMode:Text.Wrap;text:page.e?.title??"";font.pixelSize:u.titleSize+3;maximumLineCount:2}
                    Txt {Layout.fillWidth:true;text:page.e?u.dateLabel(page.e.date)+"   ·   "+page.e.place:""}
                    RowLayout {
                        ColumnLayout {
                            Layout.fillWidth:true
                            Txt {visible:!!page.e?.first;Layout.fillWidth:true;text:"★  First sighting";color:u.gold;font.bold:true}
                            Txt {Layout.fillWidth:true;text:page.e?.kit||"Kit unspecified"}
                        }
                        Patch {visible:!u.slim&&!!page.e?.first&&!!u.badges[number]?.earned;Layout.preferredHeight:95;Layout.preferredWidth:95;number:page.e?.kind==="Galaxy"?2:page.e?.key==="ISS"?1:page.e?.key==="Saturn"?10:0}
                    }
                    Txt {Layout.fillWidth:true;wrapMode:Text.Wrap;maximumLineCount:4;text:page.e?.notes??"";font.italic:true;font.pixelSize:u.size+1}
                    Item {Layout.fillHeight:true}
                    Flow {
                        Layout.fillWidth:true;Layout.preferredHeight:childrenRect.height;spacing:6
                        App.MissionAction {text:u.slim?"Log entry":"Open log entry   ↗";onClicked:u.openLog(page.e.id)}
                        App.MissionAction {
                            text:u.photos[page.e?.id]?"Unlink photo":"Link photo"
                            onClicked:{
                                if(u.photos[page.e.id])u.attach(page.e.id,"")
                                else {photoPicker.entryId=page.e.id;photoPicker.open()}
                            }
                        }
                    }
                }
            }
        }
    }
}
