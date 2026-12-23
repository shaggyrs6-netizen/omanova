import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../qml/Omanova" as App
import "History.js" as H

Item {
    id:universe
    signal openLog(string key)
    signal recordTarget(string name)
    property var photos:({})
    function attach(id,url) {
        const links=Object.assign({},photos)
        if(url)links[id]=url
        else delete links[id]
        photos=links
        savedPhotos.setText(JSON.stringify(links))
    }
    signal findTarget(string key)
    signal addTarget(string key)
    readonly property string dir:Quickshell.env("OMASKY_LOG_STATE")
    property int tab:0
    property string place:""
    property string year:live?"":"2026"
    property var entries:[]
    property var items:[]
    property bool live:false
    property var profiles:[]
    property var demoPins:[]
    readonly property var sites:H.mappable(profiles)
    readonly property var pins:live?sites.map(p=>p.name):demoPins
    readonly property var locations:H.unique(pins.concat(log.map(e=>e.place)))
    property var favourites:[]
    property string selected:""
    property string filter:"All"
    property string group:"Messier"
    property string targetKey:"M31"
    property bool starsOnly:false
    property string notice:""
    readonly property bool slim:width<990
    readonly property int size:slim?14:17
    readonly property int titleSize:slim?21:27
    readonly property int gap:slim?10:16
    readonly property color cyan:App.Palette.accent
    readonly property color ink:App.Palette.ink
    readonly property color muted:App.Palette.muted
    readonly property color gold:App.Palette.observingMode==="red"?App.Palette.warning:"#ffcd67"
    readonly property var log:H.history(entries,items)
    readonly property var rows:H.scope(log,place,year)
    readonly property var stats:H.summary(rows)
    readonly property var badges:H.awards(rows,photos)
    readonly property var journal:rows.filter(e=>!starsOnly||favourites.includes(e.id))
    readonly property var current:journal.find(e=>e.id===selected)||journal[0]||null
    readonly property var collection:items.filter(t=>t.group===group)
    readonly property var seen:H.unique(rows.map(e=>e.key))
    readonly property var filtered:collection.filter(t=>filter==="All"||(filter==="Seen")===seen.includes(t.key))
    readonly property var target:filtered.find(t=>t.key===targetKey)||filtered[0]||null
    readonly property var sighting:rows.filter(e=>e.key===target?.key).slice(-1)[0]||null
    function dateLabel(s,fmt){return s?Qt.formatDate(new Date(s+"T12:00:00"),fmt||"d MMM yyyy"):""}
    function jump(e){if(!e)return;starsOnly=false;selected=e.id;tab=2}
    function inspect(key){
        const t=items.find(t=>t.key===key)
        if(!t)return
        group=t.group;filter="All";targetKey=key;tab=1
    }
    function favourite(e){
        favourites=favourites.includes(e.id)?favourites.filter(id=>id!==e.id):favourites.concat([e.id])
        saveStars.setText(JSON.stringify(favourites))
    }
    function saveReview(){
        if(!sheet.item)return
        const name="My-Universe-"+(year||"All-years")+"-"+Date.now()+".png"
        sheet.item.grabToImage(r=>tell(r.saveToFile(dir+"/"+name)?("Review saved in "+dir):"Export failed"))
    }
    function tell(text){notice=text;timeout.restart()}
    function showPatches(){gallery.open()}
    function choosePlace(){places.open()}
    function chooseYear(){years.open()}
    FileView {
        path:universe.live?Quickshell.env("OMANOVA_PASSPORT"):universe.dir+"/passport.json"
        onLoaded:{const data=JSON.parse(text());universe.items=data.items;universe.demoPins=data.sites}
    }
    readonly property bool journalReady:!live||journalInit.ready
    // FileView cannot follow a file created later in a missing directory.
    // The log tool uses the same lock as the editor and never replaces an existing log.
    Process {
        id:journalInit
        readonly property string tool:Quickshell.env("OMASKY_LOG_TOOL")
        property bool ready:false
        command:[tool+"/.venv/bin/python",tool+"/observatory/observing-log/observing_log.py",universe.dir,"init"]
        environment:({"OPENBLAS_NUM_THREADS":"1"})
        Component.onCompleted:if(universe.live && universe.dir && tool)running=true
        onExited:code=>{
            ready=code===0
            if(!ready)universe.tell("Observing log unavailable")
        }
    }
    FileView {
        path:universe.journalReady?universe.dir+"/observations.json":""
        watchChanges:true
        onFileChanged:reload()
        printErrors:false
        onLoaded:{
            try {universe.entries=H.records(JSON.parse(text()))}
            catch(error){universe.entries=[];universe.tell("Unable to read the observing log")}
        }
        onLoadFailed:error=>{universe.entries=[];universe.tell("Observing log unavailable")}
    }
    FileView {
        id:savedPhotos;path:universe.dir+"/universe-photos.json";printErrors:false;atomicWrites:true
        onLoaded:universe.photos=JSON.parse(text())
        onSaveFailed:universe.tell("Could not save the image link")
    }
    FileView {
        id:saveStars;path:universe.dir+"/universe-stars.json";printErrors:false;atomicWrites:true
        onLoaded:universe.favourites=JSON.parse(text())
        onSaveFailed:universe.tell("Could not save favourites")
    }
    component Select:Menu {
        implicitWidth:196
        background:Rectangle {color:App.Palette.surface;border.color:App.Palette.border;radius:8}
    }
    component Option:MenuItem {
        implicitHeight:38
        contentItem:Text {text:parent.text;color:universe.ink;verticalAlignment:Text.AlignVCenter;font.pixelSize:16;textFormat:Text.PlainText}
        background:Rectangle {color:parent.highlighted?App.Palette.hover:"transparent"}
    }
    Select {
        id:places;x:universe.width-375;y:0
        Repeater {model:["All locations"].concat(universe.locations)
            Option {required property string modelData;required property int index;text:modelData;onTriggered:{universe.place=index?text:"";universe.selected=""}}
        }
    }
    Select {
        id:years;x:universe.width-218;y:0
        Repeater {model:["All years"].concat(H.unique(universe.log.map(e=>e.date.slice(0,4))))
            Option {required property string modelData;required property int index;text:modelData;onTriggered:{universe.year=index?text:"";universe.selected=""}}
        }
    }
    ColumnLayout {
        anchors.fill:parent;anchors.leftMargin:universe.gap;anchors.rightMargin:universe.gap;anchors.bottomMargin:universe.gap;spacing:12
        RowLayout {
            spacing:9
            Repeater {
                model:["Overview","Astronomy Passport","My Journey"]
                App.MissionAction {
                    required property int index;required property string modelData
                    text:modelData;selected:universe.tab===index;onClicked:universe.tab=index
                }
            }
            Item {Layout.fillWidth:true}
            App.MissionAction {visible:universe.tab===0;text:universe.slim?"Save PNG":"Save review as PNG";onClicked:universe.saveReview()}
            App.MissionAction {visible:universe.tab===2;text:universe.starsOnly?"★ Favourites":"☆ Favourites";selected:universe.starsOnly;onClicked:universe.starsOnly=!universe.starsOnly}
        }
        ScrollView {
            id:scroll;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;contentWidth:availableWidth
            ScrollBar.horizontal.policy:ScrollBar.AlwaysOff
            Loader {
                id:sheet
                width:scroll.availableWidth;height:Math.max(scroll.availableHeight,universe.tab===1?596:554)
                active:!!universe.items.length
                sourceComponent:[overview,passport,journey][universe.tab]
            }
        }
    }
    onTabChanged:scroll.contentItem.contentY=0
    Component {id:overview;Overview {modelRoot:universe;onViewBadges:universe.showPatches()}}
    Component {id:passport;Passport {modelRoot:universe;onViewBadges:universe.showPatches()}}
    Component {id:journey;Journey {modelRoot:universe;onViewBadges:universe.showPatches()}}
    Popup {
        id:gallery
        property bool exporting:false
        closePolicy:exporting?Popup.NoAutoClose:Popup.CloseOnEscape|Popup.CloseOnPressOutside
        parent:Overlay.overlay;anchors.centerIn:parent;modal:true;focus:true
        width:Math.min(1060,parent.width-48);height:Math.min(820,parent.height-50);padding:18
        background:Rectangle {color:App.Palette.background;radius:14;border.color:App.Palette.border}
        contentItem:ColumnLayout {
            RowLayout {
                Text {text:"Mission patches   ·   "+universe.badges.filter(b=>b.earned).length+" / "+universe.badges.length;color:universe.ink;font.bold:true;font.pixelSize:universe.titleSize;Layout.fillWidth:true}
                App.MissionAction {text:"Close";enabled:!gallery.exporting;onClicked:gallery.close()}
            }
            GridView {
                id:awards;interactive:!gallery.exporting;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;model:universe.badges
                cellWidth:width/(width>880?4:3);cellHeight:248
                ScrollBar.vertical:ScrollBar {}
                delegate:Button {
                    id:award;required property var modelData
                    width:awards.cellWidth-10;height:awards.cellHeight-10
                    Accessible.name:modelData.name+" "+modelData.rule
                    background:Rectangle {radius:10;color:App.Palette.field;border.color:award.hovered||award.visualFocus?universe.cyan:App.Palette.line}
                    contentItem:ColumnLayout {
                        spacing:3
                        Item {
                            Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:0
                            Patch {
                                id:badge
                                anchors.centerIn:parent
                                width:Math.min(parent.width,parent.height);height:width
                                number:award.modelData.id
                                opacity:award.modelData.earned?1:.33
                            }
                        }
                        Text {Layout.alignment:Qt.AlignHCenter;text:award.modelData.name;color:universe.ink;font.bold:true;font.pixelSize:16}
                        Text {Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.Wrap;text:award.modelData.rule;color:universe.muted;font.pixelSize:13}
                        Text {Layout.alignment:Qt.AlignHCenter;text:award.modelData.earned?"Save patch PNG":award.modelData.count+" / "+award.modelData.goal;color:universe.cyan;font.pixelSize:14}
                    }
                    onClicked:{
                        if(!modelData.earned||gallery.exporting)return
                        const name=modelData.name.replace(/ /g,"-")+".png"
                        // Keep the image in the scene until the asynchronous grab finishes.
                        gallery.exporting=true
                        const started=badge.status===Image.Ready && badge.grabToImage(result=>{
                            const saved=result.saveToFile(universe.dir+"/"+name)
                            gallery.exporting=false
                            gallery.close()
                            universe.tell(saved?"Saved "+name+" in "+universe.dir:"Patch export failed")
                        },Qt.size(306,306))
                        if(!started){
                            gallery.exporting=false
                            gallery.close()
                            universe.tell("Patch image unavailable. Try again.")
                        }
                    }
                }
            }
        }
    }
    Timer {id:timeout;interval:4200;onTriggered:universe.notice=""}
    Rectangle {
        anchors.bottom:parent.bottom;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottomMargin:30
        width:msg.implicitWidth+32;height:46;visible:!!universe.notice;color:App.Palette.field;border.color:universe.cyan;radius:8
        Text {id:msg;text:universe.notice;color:universe.ink;anchors.centerIn:parent;font.pixelSize:16}
    }
}
