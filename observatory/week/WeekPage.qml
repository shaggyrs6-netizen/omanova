import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../qml/Omanova" as App
import "PlanWeek.js" as P
import "../moon" as Moon

Item {
    id: page
    signal compactRequested()
    readonly property string hint:site?"The Week Ahead    ·    "+(best<0?"Forecast pending":rows[best].day+"  /  "+rows[best].title+"    "+P.span(rows[best])):""
    signal openTool(string tool,var item,string source)
    readonly property string dir:Quickshell.env("OMANOVA_WEEK")
    property var sites:[]
    readonly property bool live:Quickshell.env("OMANOVA_WEEK_LIVE")==="1"
    readonly property bool copied:live||Quickshell.env("OMANOVA_WEEK_COPY")==="1"
    property double clock:Date.now()
    Timer {running:page.copied;repeat:true;interval:30000;onTriggered:page.clock=Date.now()}
    readonly property string zone:current?.zone??"CST"
    property int week:copied?0:1
    property int siteIndex:0
    property int destination:1
    property int mode:copied?0:4
    property int selected:3
    property int tab:0
    property bool calculated:copied
    property bool weatherOff:false
    property string comparison:""
    property bool miles:true
    readonly property var site:sites[siteIndex]
    readonly property var rows:site?P.week(site,week,mode,calculated,weatherOff,clock):[]
    readonly property int best:P.best(rows)
    readonly property var current:rows[selected]
    readonly property string siteLabel:copied?(site?.name??"Loading…"):siteIndex===0?"Mt Juliet, TN":site?.name??""
    readonly property string range:copied?(rows.length?rows[0].long.split(" ").slice(1).join(" ")+" – "+rows[6].long.split(" ").slice(1).join(" "):""):["14–20 Dec","21–27 Dec","28 Dec – 3 Jan"][week]
    readonly property int dest:destination
    readonly property var sides:current&&sites.length>1?[0,dest].map(i=>P.opportunity(sites[i],week*7+selected,comparison||current.id,calculated,weatherOff,clock)):[]
    readonly property int difference:sides.length?sides[1].length-sides[0].length:0
    readonly property bool compareOK:sides.length===2&&sides.every(r=>r.known&&r.complete!==false&&!r.special)
    readonly property bool slim:width<950
    readonly property int pad:slim?12:18
    readonly property int big:width>1200?24:20
    readonly property int body:width>1200?17:15
    readonly property color accent:App.Palette.accent
    readonly property color ink:App.Palette.ink
    readonly property color muted:App.Palette.muted
    readonly property color panel:App.Palette.themed?App.Palette.surface:"#0b1728"
    readonly property bool normal:App.Palette.observingMode==="normal"&&!App.Palette.themed
    function shift(n){week=Math.min(2,Math.max(0,week+n));resetPick()}
    function resetPick(){selected=best<0?0:best;comparison=""}
    function changeSite(){siteMenu.open()}
    PickMenu {
        id:siteMenu;x:Math.max(0,page.width-width-180);y:0
        Repeater {model:page.sites;Choice{required property int index;required property var modelData;text:page.copied?modelData.name:index===0?"Home · Mt Juliet":modelData.name;onTriggered:{page.siteIndex=index;if(index)page.destination=index;page.resetPick()}}}
    }
    function choose(n){selected=n;comparison=""}
    function quality(q){
        if(!normal)return accent
        return ({"Excellent":"#74f2ca","Good":"#8fe6bf","Poor":"#ff949c","Fair":"#ffd17e","Provisional":"#ffd17e"})[q]||muted
    }
    function cloud(r){return r.known&&r.cloud!=null?r.cloud+"%":"—"}
    function note(r){
        if(r.status==="Expired")return "Data expired · reopen the Observatory"
        if(r.status==="No terrain")return "Saved terrain unavailable · no recommendation"
        if(r.launch)return r.launch.label+" · local visibility unconfirmed"
        if(copied&&r.special&&!r.scheduled)return "No verified event · see the briefing for updates"
        if(copied&&!r.length&&r.geo.length&&!r.special)return (r.known&&r.complete?"Conditions poor":"Weather unknown")+" · sky only "+P.labelAt(r,r.geo.start)+"–"+P.labelAt(r,r.geo.end)
        if(copied&&r.pass&&!r.length)return r.pass.label+" · "+(r.known?"Conditions poor":"Weather unknown")
        if(!r.known)return r.special?"Awaiting event data":"Forecast pending · geometry only"
        if(r.special&&!r.scheduled)return "Outside the sample prediction range"
        if(r.id==="Launch")return "Webcast only · local visibility unconfirmed"
        if(r.id==="Aurora")return "Activity uncertain · check nearer the time"
        if(!r.length)return !r.geo.length?"Below your skyline or outside darkness":"No clear interval in this forecast"
        return P.when(r)+"   ·   "+P.elapsed(r)+(r.special?" window":" above your skyline")
    }
    function imageable(r){return ["M42","M31","M45"].includes(r.id)}
    function targetTool(r){return imageable(r)?"imaging":r.id==="Launch"?"events":r.id==="Aurora"?"aurora":r.id==="Meteors"?"meteors":r.special?"orbit":r.id==="Moon"?"moon":"planets"}
    function details(r){return imageable(r)?"Imaging Studio":r.id==="Launch"?"Events":r.id==="Aurora"?"Aurora":r.id==="Meteors"?"Meteors":r.special?"Orbit":r.id==="Moon"?"Moon":"Planets"}
    function tool(r){
        if(imageable(r)&&!copied){
            const location=sites.find(s=>s.name===r.site), k=week*7+selected
            const frames={}
            for(const id of ["M42","M31","M45"]){
                const obj=P.opportunity(location,k,id,calculated,weatherOff,clock)
                frames[id]=Object.assign({},obj,{labels:obj.alt.map((_,i)=>P.time(i)),separation:location.nights[k].tracks[id].map(v=>v[3])})
            }
            r=Object.assign({},r,{frames:frames})
        }
        openTool(targetTool(r),r,r.source||(r.site==="Home"?"trip-home":"trip-destination"))
    }
    function plan(r){actions.showPlan(r)}
    property bool reloadPending:false
    property bool loaded:false
    property string problem:""
    Process {
        id:compute
        readonly property string runtime:Quickshell.env("OMASKY_RUNTIME")
        command:[runtime+"/.venv/bin/python",runtime+"/observatory/week/copied.py"]
        environment:({"OPENBLAS_NUM_THREADS":"1","PYTHONDONTWRITEBYTECODE":"1"})
        onExited:code=>{
            if(page.reloadPending){
                page.reloadPending=false
                Qt.callLater(page.recalculate)
                return
            }
            if(code===0){
                page.problem=""
                if(page.loaded) weekly.reload()
                else page.loaded=true
            }else{
                page.problem="Week unavailable. Check your active location and saved horizon."
                page.sites=[]
            }
        }
    }
    function recalculate(){
        if(!live)return
        if(compute.running)reloadPending=true
        else compute.running=true
    }
    function forecastStamp(spot) {
        if(weatherOff)return "Weather off"
        if(!spot?.fetchedLocal)return "No current forecast"
        const age=clock-Date.parse(spot.fetched)
        return age>=0&&age<21600000 ? "Fetched "+spot.fetchedLocal : "Forecast expired"
    }
    Component.onCompleted:recalculate()
    Timer {running:page.live;repeat:true;interval:600000;onTriggered:page.recalculate()}
    FileView {id:weekly;path:page.live&&!page.loaded?"":page.dir+"/week.json";printErrors:false;onLoaded:{
        const data=JSON.parse(text())
        // Calculation can start after the page clock. Read the clock again
        // before publishing the new rows or choosing the first best night.
        page.clock=Date.now()
        const first=!page.site
        if(!first && (page.siteIndex>=data.length || data[page.siteIndex].name!==page.site.name))page.siteIndex=0
        if(page.destination>=data.length)page.destination=1
        if(data.length<2&&page.tab===2)page.tab=0
        page.sites=data
        if(first&&page.copied){page.miles=data[0].miles;page.resetPick()}
    }}
    component Txt:Text {font.pixelSize:page.body;color:page.ink;textFormat:Text.PlainText;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter}
    component Soft:Txt {color:page.muted;font.pixelSize:page.body-2}
    component Title:Txt {font.bold:true;font.pixelSize:page.big}
    component Tag:Txt {font.pixelSize:14;font.bold:true;font.letterSpacing:1.6;color:page.accent}
    component Box:Rectangle {color:page.panel;border.color:App.Palette.border;radius:11;clip:true}
    component Btn:App.MissionAction {implicitHeight:page.slim?34:40;leftPadding:page.slim?9:15;rightPadding:leftPadding}
    component PickMenu:Menu {
        implicitWidth:224
        background:Box{}
        delegate:MenuItem {
            implicitHeight:38
            background:Rectangle {radius:6;color:parent.highlighted?App.Palette.hover:page.panel}
            contentItem:Txt {text:parent.text}
        }
    }
    component Choice:MenuItem {
        implicitHeight:38
        background:Rectangle {radius:6;color:parent.highlighted?App.Palette.hover:page.panel}
        contentItem:Txt {text:parent.text}
    }
    component Shade:Rectangle {
        anchors.fill:parent
        gradient:Gradient {GradientStop{position:0;color:"transparent"} GradientStop{position:1;color:page.panel}}
    }
    ColumnLayout {
        anchors.fill:parent;anchors.leftMargin:page.pad;anchors.rightMargin:page.pad;anchors.bottomMargin:10;spacing:10
        RowLayout {
            Layout.fillWidth:true;spacing:7
            Repeater {
                model:["Overview","Timeline","Compare locations"]
                Btn {required property int index;required property string modelData;enabled:index!==2||page.sites.length>1;text:page.width<765&&index===2?"Compare":modelData;selected:page.tab===index;onClicked:page.tab=index}
            }
            Item {Layout.fillWidth:true}
            Btn {enabled:!!page.current;text:page.width<780?"Tools ▾":"Briefing & export ▾";onClicked:actions.openTools()}
            Btn {
                text:P.modes[page.mode]+"  ▾";onClicked:profiles.open()
                PickMenu {id:profiles;Repeater {model:P.modes;Choice {required property int index;required property string modelData;text:modelData;onTriggered:{page.mode=index;page.resetPick()}}}}
            }
        }
        Txt {visible:!page.current;Layout.fillWidth:true;text:page.problem||"Calculating local observing windows…"}
        Btn {visible:!!page.problem;text:"Retry";onClicked:page.recalculate()}
        ScrollView {
            id:scroll
            Layout.fillWidth:true;Layout.fillHeight:true;clip:true;contentWidth:availableWidth
            ScrollBar.horizontal.policy:ScrollBar.AlwaysOff
            Loader {
                id:sheet;width:scroll.availableWidth;height:Math.max(scroll.availableHeight,page.tab===2?560:page.tab===1?545:565)
                active:!!page.current
                sourceComponent:[overview,timeline,compare][page.tab]
            }
        }
        RowLayout {
            Soft {Layout.fillWidth:true;text:page.copied&&page.site?(page.live?"Updated  ·  ":"Private copy  ·  ")+Qt.formatDateTime(new Date(page.site.snapshot),"HH:mm")+" PC time  ·  "+(page.weatherOff?"Weather off":page.site.fetched?"Cached weather":"Weather unavailable")+"  ·  "+page.site.timezone:(page.calculated?"Calculated sky":"Illustrative sky")+"   ·   "+(page.weatherOff?"Weather off":"Sample forecasts and events")+"   ·   All times CST"}
            Soft {visible:page.best>=0;text:page.best>=0?"★  "+page.rows[page.best].day+"   ·   "+page.rows[page.best].short:"";color:page.accent}
        }
    }
    onTabChanged:if(scroll.contentItem)scroll.contentItem.contentY=0
    Component {
        id:overview
        ColumnLayout {
            spacing:12
            Box {
                Layout.fillWidth:true;Layout.preferredHeight:Math.max(184,Math.min(265,parent.height*.32))
                Art {anchors.right:parent.right;anchors.top:parent.top;anchors.bottom:parent.bottom;width:parent.width*.68;index:page.current.image;waxing:page.current.waxing;fraction:page.current.phase/100}
                Rectangle {
                    anchors.fill:parent
                    gradient:Gradient {orientation:Gradient.Horizontal;GradientStop{position:0;color:page.panel}GradientStop{position:.34;color:page.panel}GradientStop{position:.71;color:"transparent"}}
                }
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:page.pad;anchors.leftMargin:page.slim?18:28;spacing:page.height>750?8:3
                    Tag {text:(page.best===page.selected?"★   BEST NIGHT":page.current.status.toUpperCase())+"    /    "+page.current.day.toUpperCase()}
                    Title {font.pixelSize:Math.min(page.slim?34:46,parent.height*.23);text:page.current.title}
                    Txt {font.pixelSize:page.body+2;Layout.fillWidth:true;text:page.note(page.current)}
                    RowLayout {
                        App.MissionIcon {name:"cloud";color:page.ink;size:22}
                        Txt {text:page.cloud(page.current)+" cloud    ·  "}
                        App.MissionIcon {name:"nightlight";color:page.ink;size:20}
                        Txt {text:page.current.length&&page.current.id!=="Moon"?(page.current.moonUp?"Moon above horizon":"Moon below horizon"):page.current.phase+"% illuminated"}
                    }
                    Item {Layout.fillHeight:true;Layout.maximumHeight:18}
                    RowLayout {
                        Btn {text:"Plan this night";primary:true;onClicked:page.plan(page.current)}
                        Btn {text:page.details(page.current)+"   ↗";onClicked:page.tool(page.current)}
                    }
                }
            }
            RowLayout {
                Layout.fillWidth:true;Layout.preferredHeight:Math.max(155,Math.min(240,parent.height*.29));Layout.maximumHeight:Layout.preferredHeight;spacing:page.slim?5:10
                Repeater {
                    model:page.rows
                    Button {
                        id:card
                        required property var modelData
                        required property int index
                        Layout.fillWidth:true;Layout.fillHeight:true;Layout.maximumHeight:parent.height;Layout.preferredWidth:100;Layout.minimumWidth:0
                        padding:0;Accessible.name:modelData.day+" "+modelData.status+" "+modelData.short
                        onClicked:page.choose(index)
                        background:Box {color:card.hovered?App.Palette.hover:page.panel;border.width:card.index===page.selected||card.visualFocus?2:1;border.color:card.index===page.selected||card.visualFocus?page.accent:App.Palette.border}
                        contentItem:ColumnLayout {
                            anchors.fill:parent;anchors.margins:3;spacing:3
                            RowLayout {
                                Layout.leftMargin:page.slim?4:10;Layout.rightMargin:6;Layout.topMargin:6
                                Txt {Layout.fillWidth:true;text:card.modelData.day;font.bold:true;font.pixelSize:page.body+1}
                                Txt {visible:card.index===page.best;text:"★";color:page.accent}
                            }
                            Art {Layout.fillHeight:true;Layout.fillWidth:true;index:card.modelData.image;waxing:card.modelData.waxing;fraction:card.modelData.phase/100;Shade{}}
                            ColumnLayout {
                                Layout.fillWidth:true;Layout.leftMargin:page.slim?4:10;Layout.bottomMargin:7;spacing:3
                                Txt {Layout.fillWidth:true;text:card.modelData.status;color:page.quality(text);font.bold:true;font.pixelSize:page.slim?13:page.body+1}
                                RowLayout {
                                    App.MissionIcon {name:"cloud";size:18;color:page.ink}
                                    Txt {text:page.cloud(card.modelData)}
                                    Item {Layout.fillWidth:true}
                                    Moon.MoonDisk {visible:page.calculated;Layout.preferredWidth:18;Layout.preferredHeight:18;fraction:card.modelData.phase/100;waxing:card.modelData.waxing}
                                    Item {width:3}

                                }
                                Txt {Layout.fillWidth:true;text:card.modelData.short;font.pixelSize:page.body-1}
                            }
                        }
                    }
                }
            }
            Box {
                Layout.fillWidth:true;Layout.fillHeight:true
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:page.pad;spacing:0
                    RowLayout {
                        Title {Layout.fillWidth:true;text:page.current.long.slice(0,-4)+"   ·   Observing window";font.pixelSize:page.big-2}
                        Soft {text:plot.hoverTick>=0?P.labelAt(page.current,plot.hoverTick)+"   ·   "+(page.current.clouds[plot.hoverTick]!=null?page.current.clouds[plot.hoverTick]+"% cloud":"No forecast"):"Times in "+page.zone}
                    }
                    NightChart {id:plot;Layout.fillWidth:true;Layout.fillHeight:true;row:page.current}
                }
            }
        }
    }
    Component {
        id:timeline
        ColumnLayout {
            spacing:12
            Box {
                Layout.fillWidth:true;Layout.fillHeight:true
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:page.pad;spacing:3
                    RowLayout {
                        Title {Layout.fillWidth:true;text:"Seven nights";font.pixelSize:page.big+3}
                        Soft {text:"Times in "+page.zone}
                    }
                    RowLayout {
                        Layout.fillWidth:true;Layout.preferredHeight:24
                        Item {Layout.preferredWidth:page.slim?130:195;Layout.maximumWidth:Layout.preferredWidth}
                        Item {
                            Layout.fillWidth:true;Layout.rightMargin:34
                            Repeater {model:7;Txt {required property int index;text:P.labelAt(page.current,Math.round(index*page.current.flags.length/6));font.pixelSize:page.body-1;x:index*parent.width/6-width/2;anchors.verticalCenter:parent.verticalCenter}}
                        }
                    }
                    Repeater {
                        model:page.rows
                        Button {
                            id:line
                            required property var modelData
                            required property int index
                            Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredHeight:55;padding:0
                            Accessible.name:modelData.day+" "+modelData.title+" "+P.span(modelData)
                            background:Rectangle {radius:8;color:line.hovered?App.Palette.hover:"transparent";border.color:line.index===page.selected||line.visualFocus?page.accent:App.Palette.line}
                            onClicked:page.choose(index)
                            contentItem:RowLayout {
                                anchors.fill:parent
                                Item {
                                    Layout.preferredWidth:page.slim?130:195;Layout.maximumWidth:Layout.preferredWidth;Layout.fillHeight:true
                                    RowLayout {
                                        anchors.fill:parent;anchors.leftMargin:7;anchors.rightMargin:12;spacing:9
                                        Art {visible:!page.slim;Layout.preferredWidth:Math.min(56,line.height-6);Layout.preferredHeight:width;index:line.modelData.image;waxing:line.modelData.waxing;fraction:line.modelData.phase/100}
                                        ColumnLayout {
                                            Layout.fillWidth:true;spacing:1
                                            Txt {text:line.modelData.day;font.bold:true}
                                            Soft {text:line.modelData.short;Layout.fillWidth:true}
                                        }
                                        Txt {visible:line.index===page.best;color:page.accent;text:"★"}
                                    }
                                }
                                NightChart {Layout.fillWidth:true;Layout.rightMargin:34;Layout.preferredHeight:Math.min(36,line.height*.65);strip:true;selected:page.selected===line.index;row:line.modelData}
                            }
                        }
                    }
                    RowLayout {
                        Layout.topMargin:8;spacing:10
                        Txt {text:"Key";font.bold:true}
                        Repeater {
                            model:["Best window","Cloud","Moonlight","Provisional"]
                            RowLayout {required property string modelData;required property int index
                                Rectangle {width:22;height:13;radius:3;color:[page.accent,page.muted,App.Palette.warning,"transparent"][parent.index];border.color:page.muted}
                                Soft {text:parent.modelData}
                            }
                        }
                    }
                }
            }
            Box {
                Layout.fillWidth:true;Layout.preferredHeight:Math.max(130,Math.min(parent.height*.27,222));Layout.maximumHeight:Layout.preferredHeight
                RowLayout {
                    anchors.fill:parent;spacing:page.pad
                    Art {visible:page.width>820;Layout.preferredWidth:page.width*.25;Layout.maximumWidth:page.width*.25;Layout.fillHeight:true;index:page.current.image;waxing:page.current.waxing;fraction:page.current.phase/100}
                    ColumnLayout {
                        Layout.leftMargin:page.slim?10:0;Layout.fillWidth:true;spacing:6
                        Tag {text:page.current.day.toUpperCase()+"    /    SELECTED"}
                        Title {text:page.current.title;font.pixelSize:page.big+4}
                        Txt {text:page.current.length?P.when(page.current)+" "+page.zone+"   ·   "+P.elapsed(page.current):page.note(page.current);Layout.fillWidth:true}
                        Soft {text:page.cloud(page.current)+" cloud    ·    "+(page.current.length&&page.current.id!=="Moon"?(page.current.moonUp?"Moon above horizon":"Moon below horizon"):page.current.status)}
                    }
                    ColumnLayout {
                        Layout.rightMargin:page.pad;Layout.maximumWidth:222;spacing:10
                        Btn {text:"Plan this night";Layout.fillWidth:true;primary:true;onClicked:page.plan(page.current)}
                        Btn {Layout.fillWidth:true;text:"Add to calendar";enabled:!!page.current.length;onClicked:actions.exportRows("ics",[page.current])}
                    }
                }
            }
        }
    }
    Component {
        id:compare
        ColumnLayout {
            spacing:12
            Box {
                Layout.fillWidth:true;Layout.preferredHeight:55
                RowLayout {
                    anchors.fill:parent;anchors.margins:8
                    Btn {text:"‹";Accessible.name:"Previous night";onClicked:page.selected=(page.selected+6)%7}
                    Btn {text:page.current.long;onClicked:dates.open()
                        PickMenu {id:dates;Repeater{model:page.rows;Choice{required property int index;required property var modelData;text:modelData.long;onTriggered:page.selected=index}}}
                    }
                    Btn {text:"›";Accessible.name:"Next night";onClicked:page.selected=(page.selected+1)%7}
                    Btn {text:page.sides[0].title+"   ▾";onClicked:subjects.open()
                        PickMenu {id:subjects;Repeater{model:P.choices;Choice{required property string modelData;text:P.names[modelData];onTriggered:page.comparison=modelData}}}
                    }
                    Item {Layout.fillWidth:true}
                    Btn {text:page.miles?"Miles":"km";onClicked:page.miles=!page.miles}
                    Soft {visible:!page.slim;text:page.copied?"Site local times":"All times CST  "}
                }
            }
            RowLayout {
                Layout.fillHeight:true;Layout.fillWidth:true;spacing:12
                Repeater {
                    model:page.sides
                    Box {
                        id:side
                        required property int index
                        required property var modelData
                        readonly property var spot:page.sites[index?page.dest:0]
                        readonly property bool winner:page.compareOK&&(index?page.difference>0:page.difference<0)
                        Layout.fillHeight:true;Layout.fillWidth:true;Layout.preferredWidth:500;Layout.minimumWidth:0
                        border.color:winner?page.accent:App.Palette.border;border.width:winner?2:1
                        ColumnLayout {
                            anchors.fill:parent;anchors.margins:3;spacing:0
                            Art {
                                Layout.fillWidth:true;Layout.fillHeight:true;index:side.index?(page.dest===1?7:8):6
                                Rectangle {anchors.fill:parent;gradient:Gradient{GradientStop{position:0;color:"transparent"}GradientStop{position:.55;color:"transparent"}GradientStop{position:1;color:page.panel}}}
                                Txt {anchors.centerIn:parent;anchors.verticalCenterOffset:-parent.height*.1;text:"⌜   ⌝\n⌞   ⌟";font.pixelSize:19;color:page.accent}
                                ColumnLayout {
                                    anchors.left:parent.left;anchors.leftMargin:page.pad;anchors.bottom:parent.bottom;anchors.bottomMargin:10
                                    Title {font.pixelSize:page.big+8;text:side.spot.name}
                                    Soft {visible:page.copied;color:page.ink;text:page.forecastStamp(side.spot)}
                                    Txt {text:!side.index?(page.copied?"⚐   "+side.spot.timezone:"⚐   Mt Juliet, TN"):Math.round(P.distance(page.sites[0],side.spot)*(page.miles?1:1.609344))+(page.miles?" mi":" km")+" away   ·   Straight line"}
                                }
                                Btn {visible:side.index===1;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:10;text:"Destination ▾";onClicked:destMenu.open()
                                    PickMenu{id:destMenu;Repeater{model:page.sites.slice(1).map(s=>s.name);Choice{required property int index;required property string modelData;text:modelData;onTriggered:page.destination=index+1}}}
                                }
                            }
                            Repeater {
                                model:[["cloud","Cloud cover",page.cloud(side.modelData)],["nightlight",page.copied?"Skyline":"Sky darkness",page.copied?side.spot.mask:"Bortle "+side.spot.bortle],["landscape",page.copied?side.modelData.zone:"Clear window",!side.modelData.length&&side.modelData.geo.length&&page.copied?"Sky "+P.labelAt(side.modelData,side.modelData.geo.start)+"–"+P.labelAt(side.modelData,side.modelData.geo.end):P.span(side.modelData)],["schedule","Usable time",P.elapsed(side.modelData)]]
                                ColumnLayout {
                                    required property var modelData
                                    Layout.fillWidth:true;Layout.leftMargin:page.pad;Layout.rightMargin:page.pad;spacing:0
                                    Rectangle {Layout.fillWidth:true;height:1;color:App.Palette.line}
                                    RowLayout {
                                        Layout.preferredHeight:page.slim?36:45
                                        App.MissionIcon {visible:!page.slim;name:modelData[0];size:22;color:page.ink}
                                        Txt {text:modelData[1];Layout.fillWidth:true}
                                        Txt {text:modelData[2];font.bold:true;color:side.winner?page.accent:page.ink}
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Box {
                Layout.fillWidth:true;Layout.preferredHeight:page.slim?116:98
                RowLayout {
                    anchors.fill:parent;anchors.margins:page.pad;spacing:12
                    App.MissionIcon {visible:!page.slim;name:"landscape";size:40;color:page.accent}
                    ColumnLayout {
                        Layout.fillWidth:true
                        Title {Layout.fillWidth:true;wrapMode:Text.Wrap;font.pixelSize:page.big-2;text:!page.compareOK?"Check again closer to the night":!page.sides[0].length&&!page.sides[1].length?"No clear window at either site":!page.difference?"No extra time away from home":(page.difference>0?page.sites[page.dest].name:page.sites[0].name)+" gives you "+P.duration(Math.abs(page.difference))+" more"}
                        Soft {Layout.fillWidth:true;wrapMode:Text.Wrap;text:!page.compareOK?"No reliable travel recommendation.":page.copied?"Same target and date · times local to each site. Check conditions before travelling.":page.difference>0?"Darker site and a longer window. Sky darkness is estimated.":"Sample sky darkness is estimated. Check conditions before travelling."}
                    }
                    Btn {primary:true;enabled:page.compareOK&&page.sides[page.difference>0?1:0].length>0;text:page.difference>0?"Plan at "+page.sites[page.dest].name:"Plan at "+page.sites[0].name;onClicked:page.plan(page.sides[page.difference>0?1:0])}
                    Btn {text:"Trip Planner ↗";onClicked:actions.trip(page.sides[1])}
                }
            }
        }
    }
    WeekActions {id:actions;weekPage:page}
}
