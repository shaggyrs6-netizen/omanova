import "../qml/Omanova" as App
import "../qml/Omanova/Navigation.js" as Navigation
import "../qml/Omanova/ObservationDraft.js" as ObservationDraft
import ".." as Core
import "./trips" as TripsPages
import "./observing-log" as LogPages
import "./follow" as FollowPages
import "./equipment" as EquipmentPages
import "./calendar" as CalendarPages
import "./offline" as OfflinePages
import "./week" as Week
import "./universe" as Universe
import "./watch" as Watch
import "./imaging" as Imaging
import "./my_night" as MyNightPages
import "./field" as FinderPages
import "./final_sky" as FinalSkyPages
import "./planets" as PlanetsPages
import "./dark-sites" as SitesPages
import "./aurora" as AuroraPages
import "./trains" as TrainsPages
import "./satellites" as SatellitesPages
import "./plumes" as PlumesPages
import "./eclipses" as EclipsesPages
import "./comets" as CometsPages
import "./meteors" as MeteorsPages
import "./moon" as MoonPages
import "./orbit" as OrbitPages
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shell
    property Core.SkyState stateModel: Core.SkyState { id: sky;applyEquipmentProfile:true }
    readonly property bool settingsTrial: Quickshell.env("OMASKY_SETTINGS_PREVIEW") === "1" && stateModel.fixture
    readonly property bool designTrial: settingsTrial && Quickshell.env("OMANOVA_DESIGN_TRIAL")==="1"
    readonly property bool sessionTrial: settingsTrial && Quickshell.env("OMANOVA_SESSION_TRIAL")==="1"
    readonly property bool universeTrial: settingsTrial && Quickshell.env("OMANOVA_UNIVERSE")==="1"
    readonly property bool weekCopy: Quickshell.env("OMANOVA_WEEK_COPY")==="1"
    readonly property bool weekLive: !sky.fixture && Quickshell.env("OMANOVA_WEEK_LIVE")==="1"
    readonly property bool weekTrial: (settingsTrial || weekCopy) && !!Quickshell.env("OMANOVA_WEEK")
    readonly property bool watchTrial: settingsTrial && !!Quickshell.env("OMANOVA_WATCH_REPLAY")
    readonly property bool watchEnabled: watchTrial || (!sky.fixture && !!Quickshell.env("OMANOVA_WATCH_LIVE"))
    readonly property bool imagingTrial: settingsTrial && !!Quickshell.env("OMANOVA_IMAGING_PREVIEW")
    property bool compactOpen: false
    property string weekHint:""
    signal openWeek()
    property Core.MissionControlState wallpaper: Core.MissionControlState {}

    LazyLoader {
        active: (shell.settingsTrial || shell.weekCopy) && shell.compactOpen
        FloatingWindow {
            title: qsTr("OMANOVA · Compact panel preview")
            color: App.Palette.background
            implicitWidth: 610
            implicitHeight: 440
            minimumSize: Qt.size(360, 360)
            onVisibleChanged: if (!visible) shell.compactOpen = false
            Shortcut { sequence: "Escape"; onActivated: shell.compactOpen = false }
            Core.SkyPanel {
                id: compact
                anchors.fill: parent
                anchors.margins: 0
                sky: shell.stateModel
                weekHint:shell.weekHint
                onOpenWeek:{shell.compactOpen=false;shell.openWeek()}
            }
            IpcHandler {
                target: "omasky-settings-compact-preview"
                function tab(index: int): void { compact.tabIndex = index }
                function capture():void {if(shell.settingsTrial)compact.grabToImage(r=>r.saveToFile(shell.stateModel.directory+"/compact-theme.png"))}
            }
        }
    }

    FloatingWindow {
        id: window
        title: shell.universeTrial ? "OMANOVA · My Universe 0.7.0 preview" : shell.weekTrial ? "OMANOVA · The Week Ahead 0.6.0 preview" : shell.watchTrial ? "OMANOVA · Orbital Watch 0.5.0 preview" : shell.imagingTrial ? "OMANOVA · Imaging Studio 0.4.0 preview" : shell.designTrial ? "OMANOVA · Mission Control 0.2.0 preview" : shell.sessionTrial ? "OMANOVA · Plan My Night preview" : "OMANOVA Observatory · " + (shell.settingsTrial ? (Quickshell.env("OMANOVA_THEME_TRIAL")==="1" ? "Theme preview" : "Settings preview") : sky.fixture ? "Fixture preview" : "Live data")
        color: (ui.pageId === "overview" || ui.pageId === "orbit") && !App.Palette.themed ? "#060e19" : App.Palette.background
        implicitWidth: shell.watchTrial || shell.imagingTrial ? 1450 : 1100
        implicitHeight: shell.watchTrial || shell.imagingTrial ? 910 : 760
        minimumSize: shell.weekTrial ? Qt.size(720,580) : shell.watchTrial ? Qt.size(640, 520) : Qt.size(360, 400)
        onVisibleChanged: if (!visible) Qt.quit()
        Shortcut {
            sequence:"Ctrl+K"
            enabled:!shell.compactOpen && !sessionLoader.active
            onActivated:rail.openTools()
        }
        Shortcut {
            sequence: "Ctrl+F"
            enabled: ui.extendedPages && !shell.compactOpen && !sessionLoader.active
            onActivated: {
                ui.navigate("sky-finder")
                Qt.callLater(() => { if (finderLoader.visible) finderLoader.item?.focusSearch() })
            }
        }
        Instantiator {
            model: Navigation.groups
            delegate: Shortcut {
                required property int index
                required property var modelData
                sequence: "Ctrl+" + (index+1)
                enabled: !shell.compactOpen && !sessionLoader.active
                onActivated: {
                    const pages = Navigation.sectionPages(modelData.id, ui.extendedPages)
                    if (pages.length) ui.navigate(pages[0].id)
                }
            }
        }
        Shortcut {
            sequence: "Ctrl+D"
            enabled:!sessionLoader.active
            onActivated: if(!App.Palette.save.running) {
                const modes = ["normal", "dim", "red"]
                App.Palette.setObserving(modes[(modes.indexOf(App.Palette.observingMode)+1)%3])
            }
        }

        Rectangle {
            id: ui
            Connections {target:shell;function onOpenWeek(){ui.navigate("week")}}
            visible: !sessionLoader.active
            anchors.fill: parent
            color: window.color
            readonly property var skyModel: sky
            readonly property color surface: App.Palette.surface
            readonly property color ink: App.Palette.ink
            readonly property color muted: App.Palette.muted
            readonly property color line: App.Palette.line
            readonly property color accent: App.Palette.accent
            readonly property color violet: App.Palette.violet
            readonly property color amber: App.Palette.warning
            readonly property string uiFont: "sans-serif"
            property string selectedEventId: ""
            property var logDraftRequest: null
            property int logDraftSequence: 0
            readonly property var selectedEvent: sky.events.find(row => row.id === selectedEventId) || sky.featured
            readonly property var event: pageId !== "conditions" ? selectedEvent :
                windowMatchesNight(sky.bestWindow(selectedEvent)) ? selectedEvent :
                nightModel.current && nightModel.source === "active"
                    ? sky.events.find(row => windowMatchesNight(sky.bestWindow(row))) ?? null : null
            readonly property bool staleOrbit: event?.confidence === "Stale orbit"
            readonly property var viewing: sky.bestWindow(event)
            readonly property var forecast: viewing ? viewing.conditions : null
            readonly property var hours: forecast ? forecast.hours : []
            readonly property string verdict: !forecast ? "UNKNOWN" :
                forecast.label === "Favourable" ? "GO" : forecast.label === "Poor" ? "NO GO" :
                forecast.label === "Mixed" ? "CAUTION" : "UNKNOWN"
            readonly property color verdictColor: verdict === "GO" ? App.Palette.good : verdict === "UNKNOWN" ? muted : amber
            readonly property int gutter: width < 620 ? 16 : 30
            readonly property real contentHeight: scroll.contentHeight
            readonly property var screenItem: screenLoader.item
            readonly property bool extendedPages: !sky.fixture || shell.settingsTrial
            readonly property var tabs: Navigation.available(extendedPages).sort((a,b) => a.legacy-b.legacy).map(p => p.label)
            property bool panorama: false
            readonly property bool imagingEnabled: shell.imagingTrial || (!sky.fixture && !!Quickshell.env("OMANOVA_IMAGING_STATE"))
            readonly property bool weekTrial:shell.weekTrial || shell.weekLive
            readonly property bool universeTrial:shell.universeTrial || shell.weekLive
            property string pageId: shell.universeTrial ? "universe" : shell.weekTrial ? "week" : shell.watchTrial ? "watchlist" : shell.imagingTrial ? "imaging" : shell.settingsTrial && !shell.designTrial ? "settings" : "overview"
            readonly property int screenIndex: Navigation.page(pageId)?.legacy ?? 0
            readonly property string sectionId: Navigation.section(pageId)
            readonly property var sectionPages: Navigation.sectionPages(sectionId, extendedPages)
            readonly property bool atlas: ["star-chart","sky-finder","sky-view","polar"].includes(pageId)
            readonly property var astronomyPages: ["moon","planets","comets","meteors","eclipses","aurora"]
            readonly property bool astronomy: astronomyPages.includes(pageId)
            readonly property bool tracking: ["orbit","live-orbit","transits","watchlist"].includes(pageId)
            readonly property var shortcuts: Navigation.strip(pageId,extendedPages)
            readonly property var remaining: sectionPages.filter(p=>!shortcuts.includes(p.id))
            readonly property bool missions: ["following","trains","plumes"].includes(pageId)
            readonly property bool showingPlanets: pageId === "planets"
            readonly property bool ownScroll: pageId==="universe" || pageId==="week" || (shell.watchEnabled && pageId==="watchlist") || ["imaging", "planets", "trips", "following", "equipment", "calendar", "offline", "my-night", "sites", "sky-finder", "log", "star-chart", "live-orbit", "polar", "transits"].includes(pageId)
            NightContext { id: nightModel; skyModel: sky }
            function windowMatchesNight(window) {
                return nightModel.current && nightModel.source === "active" && !!window &&
                    Date.parse(window.end.time) > Date.parse(nightModel.dataSet.start) &&
                    Date.parse(window.start.time) < Date.parse(nightModel.dataSet.end)
            }
            readonly property bool showPassConditions: windowMatchesNight(viewing)
            property var orbitTarget: null
            property real scrub: -1
            readonly property real riseTime: event ? Date.parse(event.start) : 0
            readonly property real passSeconds: event ? (Date.parse(event.end) - riseTime) / 1000 : 0
            readonly property real firstLook: viewing ? (Date.parse(viewing.start.time) - riseTime) / 1000 : 0
            readonly property real scrubTime: riseTime + (scrub < 0 ? firstLook : scrub) * 1000
            readonly property var predicted: pageId === "sky-view" ? positionAt(scrubTime) : null
            readonly property string eventId: event ? event.id : ""
            readonly property bool snapshotStale: sky.snapshotStale
            onEventIdChanged: scrub = -1

            function clock(time, seconds) {
                return time ? Qt.formatDateTime(new Date(time), seconds ? "HH:mm:ss" : "HH:mm") : "—"
            }
            function peakText() {
                return viewing ? Math.round(viewing.peak.el) + "° " + viewing.peak.direction : "—"
            }
            function positionAt(time) {
                if (!event || !event.path.length) return null
                const path = event.path
                const index = path.findIndex(point => Date.parse(point.time) >= time)
                if (index <= 0) return index === 0 ? path[0] : path[path.length - 1]
                const a = path[index - 1], b = path[index]
                const start = Date.parse(a.time), end = Date.parse(b.time)
                const part = end === start ? 0 : (time - start) / (end - start)
                const turn = ((b.az - a.az + 540) % 360) - 180
                return { az: (a.az + part * turn + 360) % 360, el: a.el + part * (b.el - a.el) }
            }
            function aggregate(key, minimum) {
                if (!hours.length || hours.some(row => typeof row[key] !== "number")) return null
                const values = hours.map(row => row[key])
                return minimum ? Math.min(...values) : Math.max(...values)
            }
            function metric(value, suffix) {
                return value === null ? "Unavailable" : value + suffix
            }
            function navigate(id) {
                if (!(id==="universe" && universeTrial) && !(id==="week" && weekTrial) && !(id==="imaging" && imagingEnabled) && !Navigation.available(extendedPages).some(p => p.id === id)) return false
                if (extraPages.visible) extraPages.close()
                nightPicker.editing = false
                panorama = false
                if (pageId !== id) {
                    pageId = id
                    scroll.contentItem.contentY = 0
                }
                return true
            }
            function changeScreen(index) { return navigate(Navigation.fromLegacy(index)) }
            function addToNight(kind,key) {
                if (!myNightLoader.item) return
                myNightLoader.item.add(kind,key)
                navigate("my-night")
            }
            function startObservation(selected) {
                const draft = ObservationDraft.make(selected, selected?.place ?? sky.data?.place?.name ?? "", new Date(), ++logDraftSequence)
                if (!draft) return false
                logDraftRequest = draft
                return navigate("log")
            }
            function bearingName(direction) {
                return ({N:"north", NNE:"north-northeast", NE:"northeast", ENE:"east-northeast",
                    E:"east", ESE:"east-southeast", SE:"southeast", SSE:"south-southeast",
                    S:"south", SSW:"south-southwest", SW:"southwest", WSW:"west-southwest",
                    W:"west", WNW:"west-northwest", NW:"northwest", NNW:"north-northwest"})[direction] || direction
            }

            component Copy: Text {
                color: ui.ink
                font.family: ui.uiFont
                font.pixelSize: 15
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
            component Tag: Copy {
                color: ui.muted
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }
            component Title: Copy {
                font.pixelSize: ui.width < 500 ? 26 : 32
                font.weight: Font.DemiBold
            }
            component Rule: Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: ui.line
            }
            component Action: Button {
                id: action
                hoverEnabled: true
                focusPolicy: Qt.StrongFocus
                implicitHeight: 42
                leftPadding: 13
                rightPadding: 13
                contentItem: Copy {
                    text: action.text
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 14
                }
                background: Rectangle {
                    radius: 6
                    color: action.down ? App.Palette.surface : action.hovered ? App.Palette.surface : ui.surface
                    border.color: action.visualFocus ? ui.accent : ui.line
                }
            }
            component Readout: ColumnLayout {
                property string caption
                property string value
                property color tint: ui.ink
                spacing: 3
                Tag { Layout.fillWidth: true; text: parent.caption }
                Copy { Layout.fillWidth: true; text: parent.value; color: parent.tint; font.pixelSize: 19; font.weight: Font.DemiBold }
            }
            component Fact: RowLayout {
                property string caption
                property string value
                spacing: 12
                Copy { Layout.fillWidth: true; text: parent.caption; color: ui.muted; font.pixelSize: 14 }
                Copy { text: parent.value; font.pixelSize: 14; font.weight: Font.DemiBold }
            }
            component CloudLayer: RowLayout {
                id: layer
                property string caption
                property var amount: null
                spacing: 8
                Copy { Layout.preferredWidth: 42; text: layer.caption; font.pixelSize: 14 }
                ProgressBar {
                    id: meter
                    Layout.fillWidth: true
                    from: 0; to: 100
                    value: layer.amount ?? 0
                    Accessible.name: layer.caption + " cloud cover"
                    Accessible.description: layer.amount === null ? "Unavailable" : layer.amount + " percent"
                    background: Rectangle { implicitHeight: 7; radius: 3; color: App.Palette.line }
                    contentItem: Item {
                        Rectangle {
                            width: meter.visualPosition * parent.width
                            height: parent.height
                            radius: 3
                            color: ui.violet
                        }
                    }
                }
                Copy { text: layer.amount === null ? "—" : layer.amount + "%"; Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight }
            }
            component Scope: App.MissionPanel {
                instrument:true
                id: scope
                property string label
                property var marker: null
                implicitHeight: ui.width < 620 ? 320 : 395
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Tag { Layout.fillWidth: true; text: scope.label }
                        Tag { text: "TRUE NORTH UP" }
                    }
                    InstrumentPlot {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        path: ui.event ? ui.event.path : []
                        viewing: ui.viewing
                        position: scope.marker
                        accent: ui.accent
                        violet: ui.violet
                    }
                    Copy {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        color: ui.muted
                        text: "Solid · potential viewing window     Dashed · geometric path" +
                            (!App.Palette.themed && App.Palette.observingMode==="normal" ? "     Illustrative stars" : "")
                        font.pixelSize: 12
                    }
                }
            }

            function showHorizon() {
                navigate("overview")
                panorama = true
                scroll.contentItem.contentY = 0
            }
            MissionBar {
                id: rail
                host: ui
                height: parent.height
                panorama: ui.panorama
                onChoose: key => {
                    if (key === "session") sessionLoader.active = true
                    else if (key === "panorama") ui.showHorizon()
                    else {
                        ui.navigate(key)
                        if (key === "trips" && tripsLoader.item) tripsLoader.item.showHorizon()
                    }
                }
            }
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: rail.width
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: width < 500 ? 8 : 22
                    Layout.rightMargin: Layout.leftMargin
                    Layout.preferredHeight: 73
                    spacing: 8
                    Copy {
                        id: missionTitle
                        Accessible.role:Accessible.Heading
                        text: ui.pageId==="universe" ? "My Universe" : ui.pageId==="week" ? "The Week Ahead" : shell.watchEnabled && ui.pageId==="watchlist" ? "Orbital Watch" : ui.pageId==="imaging" ? "Imaging Studio" : ui.panorama ? "Horizon View" : ui.atlas ? "Sky Atlas" : ui.astronomy ? "Astronomy" : ui.tracking ? "Orbit" : ui.missions ? "Launches" : ui.pageId==="equipment" ? "Equipment" : ui.pageId==="trips" ? "Trip Planner" : ui.pageId === "overview" ? "Tonight" : Navigation.page(ui.pageId)?.label || ""
                        font.pixelSize: ui.width < 760 ? 18 : 28
                        font.bold: true
                        Layout.preferredWidth: Math.ceil(titleMetrics.width)+6
                        Layout.maximumWidth: Math.max(ui.pageId==="overview" ? 140 : 242,ui.width-690)
                        TextMetrics { id:titleMetrics; font:missionTitle.font; text:missionTitle.text }
                        Layout.minimumWidth: 0
                        maximumLineCount: 1; elide: Text.ElideRight
                    }
                    Tag {
                        text: ui.pageId==="universe" ? (shell.universeTrial?"Sample data":"Local log") : shell.weekCopy ? "Private copy" : sky.fixture ? "Sample" : sky.runtimeStatus
                        padding: 6
                        Rectangle { anchors.fill:parent; color:"transparent"; border.color:ui.line; radius:6 }
                        color: ui.snapshotStale || (ui.pageId!=="universe" && !!sky.orbitalStatus) ? ui.amber : ui.muted
                        visible: ui.width > 690
                        Layout.maximumWidth: 180
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillWidth:true }
                    Copy {
                        visible:!shell.weekTrial && ((shell.imagingTrial && ui.pageId==="imaging") || (shell.watchTrial && ui.pageId==="watchlist")) && ui.width>765
                        text:shell.watchTrial ? "Nashville    ·    19–20 Dec 2026    /    Replay" : "Nashville demo    ·    Sat 19 Dec    ·    19:30 CST"
                        color:ui.muted; font.pixelSize:15
                    }
                    Copy {
                        visible:ui.astronomy && ui.width>=700
                        text:sky.fixture ? "Nashville sample   ·   Local times" : "Active site   ·   Desktop time"
                        font.pixelSize:14; color:ui.muted
                    }
                    App.ActionButton {
                        visible: (["overview","conditions","sky-finder","my-night"].includes(ui.pageId) || (ui.pageId==="imaging" && !shell.imagingTrial) || (shell.watchEnabled && !shell.watchTrial && ui.pageId==="watchlist"))
                        Layout.maximumWidth: Math.min(330,ui.width*0.34)
                        text: ui.width < 640 ? "Night ▾" : nightModel.current ?
                            (sky.fixture && nightModel.source === "active" ? sky.data?.place?.name : nightModel.dataSet.placeName)
                            + "  ▾    " + Qt.formatDate(new Date(nightModel.dataSet.night+"T12:00:00"),"ddd d MMM") + "  ▾" : "Night & location ▾"
                        Accessible.name: "Night and location"
                        onClicked: { if (nightPicker.visible) nightPicker.editing=false; else nightPicker.beginEdit() }
                        contentItem: Text { text: parent.text; textFormat: Text.PlainText; elide: Text.ElideMiddle; verticalAlignment: Text.AlignVCenter; color: ui.muted; font.pixelSize:14 }
                        background: Rectangle { radius: 6; color: parent.hovered ? App.Palette.hover : "transparent"; border.color: parent.visualFocus ? ui.accent : "transparent" }
                    }
                    Copy {
                        visible: ui.width > 810 && nightModel.current && (["overview","conditions","sky-finder","my-night"].includes(ui.pageId) || (ui.pageId==="imaging" && !shell.imagingTrial) || (shell.watchEnabled && !shell.watchTrial && ui.pageId==="watchlist"))
                        text: nightModel.current ? nightModel.currentTime : ""
                        font.family: "monospace"; font.pixelSize: 15
                    }
                    App.MissionAction {
                        visible:ui.pageId==="universe";text:(universeLoader.item?.place||"All locations")+"  ▾"
                        onClicked:universeLoader.item.choosePlace()
                    }
                    App.MissionAction {
                        visible:ui.pageId==="universe";text:(universeLoader.item?.year||"All years")+"  ▾"
                        onClicked:universeLoader.item.chooseYear()
                    }
                    App.MissionAction {
                        visible:ui.pageId==="week"
                        text:weekLoader.item?.siteLabel??"Mt Juliet, TN"
                        onClicked:weekLoader.item.changeSite()
                    }
                    App.MissionAction {visible:ui.pageId==="week";text:"‹";Accessible.name:"Previous week";enabled:weekLoader.item?.week>0;onClicked:weekLoader.item.shift(-1)}
                    Copy {visible:ui.pageId==="week";text:weekLoader.item?.range??"";font.pixelSize:15}
                    App.MissionAction {visible:ui.pageId==="week";text:"›";Accessible.name:"Next week";enabled:weekLoader.item?.week<2;onClicked:weekLoader.item.shift(1)}
                    App.ActionButton {
                        visible: ui.extendedPages
                        text: "search"; Accessible.name: "Search Sky Finder"
                        implicitWidth: 40
                        contentItem: App.MissionIcon { name: "search";size: 22; color: ui.ink }
                        background: Rectangle { radius: 6; color: parent.visualFocus || parent.hovered ? App.Palette.hover : "transparent" }
                        onClicked: { ui.navigate("sky-finder"); Qt.callLater(()=>finderLoader.item?.focusSearch()) }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 22; Layout.rightMargin: Layout.leftMargin
                    visible: ui.pageId !== "overview" && ui.pageId !== "imaging" && ui.pageId !== "week" && ui.pageId !== "universe"
                    readonly property bool useMenu: width < threshold && ui.sectionPages.length>1
                    readonly property int threshold:ui.astronomy || ui.sectionId==="plan" ? 790 : ui.sectionId==="settings" || ui.sectionId==="tonight" ? 420 : 710
                    id: sectionBar
                    Layout.topMargin: 0
                    Layout.bottomMargin: 12
                    RowLayout {
                        visible: !sectionBar.useMenu
                        Layout.fillWidth: true
                        spacing: 7
                        Repeater {
                            model: ui.shortcuts.length>1 ? ui.shortcuts : []
                            App.MissionAction {
                                required property string modelData
                                text: shell.watchEnabled && modelData==="watchlist" ? "Orbital Watch" : Navigation.shortLabel(modelData)
                                selected: ui.pageId===modelData
                                onClicked: { ui.navigate(modelData); if (modelData==="trips" && tripsLoader.item) tripsLoader.item.tab=0 }
                            }
                        }
                        App.MissionAction {
                            visible:ui.remaining.length>0
                            text: ui.atlas || ui.astronomy ? "More sky  ▾" : "More tools  ▾"
                            onClicked: extraPages.open()
                            Menu {
                                id: extraPages
                                y:parent.height
                                width:222
                                background:Rectangle {color:App.Palette.surface;radius:9;border.color:ui.line}
                                Repeater {
                                    model:ui.remaining
                                    MenuItem {
                                        required property var modelData
                                        text:modelData.label
                                        implicitHeight:42
                                        onTriggered:{ const key=modelData.id; extraPages.close(); ui.navigate(key) }
                                        contentItem:Copy {text:parent.text;padding:9}
                                        background:Rectangle {color:parent.highlighted ? App.Palette.hover : "transparent"}
                                    }
                                }
                            }
                        }
                        Item {Layout.fillWidth:true}
                    }
                    ComboBox {
                        id: pageChoice
                        visible: sectionBar.useMenu
                        Layout.fillWidth: true
                        Layout.minimumWidth: 100
                        implicitHeight: 42
                        model: shell.watchEnabled ? ui.sectionPages.map(p=>p.id==="watchlist"?Object.assign({},p,{label:"Orbital Watch"}):p) : ui.sectionPages
                        textRole: "label"
                        currentIndex: ui.sectionPages.findIndex(p => p.id === ui.pageId)
                        Accessible.name: "Page in current section"
                        onActivated: ui.navigate(ui.sectionPages[currentIndex].id)
                        palette.base: App.Palette.field; palette.button: App.Palette.button
                        palette.text: App.Palette.ink; palette.buttonText: App.Palette.ink
                        palette.window: App.Palette.surface; palette.windowText: App.Palette.ink
                        palette.highlight: App.Palette.hover; palette.highlightedText: App.Palette.ink
                        background: Rectangle {radius:6;color:App.Palette.button;border.width:pageChoice.activeFocus?3:1;border.color:pageChoice.activeFocus?ui.accent:App.Palette.border}
                    }
                    App.ActionButton {
                        visible:shell.designTrial && ui.pageId==="settings" && sectionBar.width>580
                        text:"Compact preview"
                        onClicked:shell.compactOpen=true
                    }
                    App.ActionButton {
                        id: displayChoice
                        text: ui.width < 500 ? App.Palette.observingMode : qsTr("Display: %1").arg(App.Palette.observingMode)
                        Accessible.description: "Choose normal, dim or red. Shortcut Ctrl+D cycles display mode."
                        enabled: !App.Palette.save.running
                        onClicked: displayMenu.open()
                        Menu {
                            id: displayMenu
                            y: displayChoice.height
                            background: Rectangle { color: App.Palette.surface; border.color: App.Palette.border; radius: 6 }
                            Repeater {
                                model: ["normal", "dim", "red"]
                                MenuItem {
                                    required property string modelData
                                    text: modelData
                                    onTriggered: App.Palette.setObserving(modelData)
                                    contentItem: Copy { text: parent.text; padding: 10; color: App.Palette.ink }
                                    background: Rectangle { color: parent.highlighted ? App.Palette.hover : App.Palette.surface }
                                }
                            }
                        }
                    }
                }
                NightSelection {
                    id: nightPicker
                    Layout.fillWidth: true
                    Layout.leftMargin: ui.gutter
                    Layout.rightMargin: ui.gutter
                    Layout.bottomMargin: 4
                    visible: editing
                    context: nightModel
                }
                Loader {
                    id:universeLoader
                    active:ui.universeTrial
                    visible:ui.pageId==="universe"
                    Layout.fillWidth:true; Layout.fillHeight:true
                    sourceComponent:Component {
                        Universe.UniversePage {
                            live:shell.weekLive
                            profiles:live ? (sky.data?.settings?.profiles||[]) : []
                            onRecordTarget:name=>ui.startObservation({name:name,place:universeLoader.item.place||(shell.weekLive?sky.data?.place?.name:"Home")})
                            onOpenLog:key=>{
                                ui.navigate("log")
                                const log=logLoader.item?.logPage
                                if(log&&!log.dirty){log.composing=false;log.selectedId=key}
                            }
                            onFindTarget:key=>{ui.navigate("sky-finder");Qt.callLater(()=>finderLoader.item?.findPassport(key))}
                            onAddTarget:key=>ui.addToNight("target",key)
                        }
                    }
                }
                Loader {
                    id:weekLoader
                    active:ui.weekTrial
                    visible:ui.pageId==="week"
                    Layout.fillWidth:true
                    Layout.fillHeight:true
                    sourceComponent:Component {
                        Week.WeekPage {
                            id:weekView
                            Connections {
                                target:nightModel
                                function onTripRevisionChanged(){weekView.recalculate()}
                            }
                            onCompactRequested:shell.compactOpen=true
                            onHintChanged:shell.weekHint=hint
                            onOpenTool:(tool,item,source)=>{
                                if(item.pass){
                                    ui.selectedEventId=item.pass.passId
                                    ui.orbitTarget={station:item.id,rise:item.pass.rise,time:item.pass.peak}
                                }
                                if(shell.weekLive||shell.weekCopy||tool==="my-night"||tool==="sky-finder"){
                                    nightModel.select(source,item.date)
                                    if(tool==="my-night"&&myNightLoader.item)
                                        myNightLoader.item.selected=item.id==="ISS"?"r:25544":item.id==="Tiangong"?"r:48274":"t:"+item.id
                                }
                                ui.navigate(tool)
                                if(tool==="trips"&&shell.weekLive) Qt.callLater(()=>tripsLoader.item?.draftNight(item.date))
                                if(tool==="imaging") Qt.callLater(()=>imagingLoader.item?.weekFrame(item))
                            }
                        }
                    }
                }
                Loader {
                    id: watchLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: shell.watchEnabled && ui.pageId==="watchlist"
                    active: visible || !!item
                    sourceComponent: Component {
                        ScrollView {
                            id: watchScroll
                            clip: true
                            contentWidth: availableWidth
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            Watch.WatchPage {
                                live: !shell.watchTrial; skyModel: sky; context: nightModel
                                width: watchScroll.availableWidth
                                height: Math.max(watchScroll.availableHeight,width<820?625:530)
                            }
                        }
                    }
                }
                Loader {
                    id: imagingLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: ui.pageId==="imaging"
                    active: ui.imagingEnabled && (visible || !!item)
                    sourceComponent: Component { Imaging.Studio {live:!shell.imagingTrial; context:nightModel; skyModel:sky} }
                }
                ScrollView {
                    id: scroll
                    visible: !ui.ownScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    Loader {
                        id: screenLoader
                        onLoaded: Qt.callLater(() => { if (ui.pageId === "overview") scroll.contentItem.contentY = scroll.contentItem.originY })
                        width: scroll.availableWidth
                        sourceComponent: ui.ownScroll ? null : ({overview:overview, "sky-view":skyView, conditions:conditions, events:eventsView, orbit:orbitView, moon:moonView, meteors:meteorView, comets:cometView, eclipses:eclipseView, plumes:plumeView, watchlist:watchlistView, trains:trainView, aurora:auroraView, "regional-sites":darkSitesView, settings:settingsView})[ui.pageId] || null
                    }
                }
                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    id: tripsLoader
                    visible: ui.pageId === "trips"
                    active: visible
                    sourceComponent: Component { TripsPages.TripPage {} }
                }
                Loader {
                    id: logLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: ui.pageId === "log"
                    active: visible || !!item
                    sourceComponent: Component {
                        ScrollView {
                            id: logScroll
                            property alias logPage: observationLog
                            contentWidth: availableWidth
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            LogPages.ObservingLogPage {
                                id: observationLog
                                width: logScroll.availableWidth
                                draftRequest: ui.logDraftRequest
                            }
                        }
                    }
                }
                Loader {
                    id: followingLoader
                    Layout.fillWidth:true;Layout.fillHeight:true
                    visible:ui.pageId === "following"
                    // Retain monitoring when another Observatory tab is selected.
                    active: !sky.fixture || ui.pageId === "following" || !!item
                    sourceComponent:Component { FollowPages.FollowPage {} }
                }
                Loader {
                    id: equipmentLoader
                    Layout.fillWidth:true;Layout.fillHeight:true
                    visible:ui.pageId === "equipment";active:visible
                    sourceComponent:Component {EquipmentPages.EquipmentPage {}}
                }
                Loader {
                    id: calendarLoader
                    Layout.fillWidth:true;Layout.fillHeight:true
                    visible:ui.pageId === "calendar";active:visible
                    sourceComponent:Component {CalendarPages.CalendarPage {}}
                }
                Loader {
                    id: offlineLoader
                    Layout.fillWidth:true;Layout.fillHeight:true
                    visible:ui.pageId === "offline";active:visible
                    sourceComponent:Component {OfflinePages.OfflinePage {}}
                }
                Loader {
                    id: myNightLoader
                    Layout.fillWidth:true;Layout.fillHeight:true
                    visible:ui.pageId === "my-night";active:ui.extendedPages
                    sourceComponent:Component {MyNightPages.MyNightPage {onPlanSession: sessionLoader.active=true;sky:ui.skyModel;nightContext:nightModel;onOpenEquipment:ui.navigate("equipment");onRecordObservation:selected=>ui.startObservation(selected)}}
                }
                Loader {Layout.fillWidth:true;Layout.fillHeight:true;visible:ui.pageId === "sites";active:visible;sourceComponent:Component {FinderPages.FieldPage {section:"sites";skyModel:sky}}}
                Loader {id:finderLoader;Layout.fillWidth:true;Layout.fillHeight:true;visible:ui.pageId === "sky-finder";active:visible;sourceComponent:Component {FinderPages.FieldPage {section:"finder";skyModel:sky;nightContext:nightModel;canAddToNight:ui.extendedPages;onOpenEquipment:ui.navigate("equipment");onAddToNight:key=>ui.addToNight("target",key)}}}
                Loader {
                    id: finalSkyLoader
                    Layout.fillWidth:true;Layout.fillHeight:true
                    visible:["star-chart","live-orbit","polar","transits"].includes(ui.pageId);active:visible
                    sourceComponent:Component { FinalSkyPages.FinalSkyPage {skyModel:sky;onOpenDownloads:ui.navigate("settings");nightEditor:myNightLoader.item;onOpenMyNight:ui.navigate("my-night");onOpenEquipment:ui.navigate("equipment");section:({"star-chart":"chart","live-orbit":"live",polar:"polar",transits:"transits"})[ui.pageId] || "chart"} }
                }
                Loader {
                    id: planetLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: ui.showingPlanets
                    active: visible
                    sourceComponent: Component { PlanetsPages.PlanetPage {} }
                }
            }

            Component {
                id: darkSitesView
                SitesPages.DarkSitesPage { formatDistance: sky.formatDistance }
            }

            Component {
                id: auroraView
                AuroraPages.AuroraPage {}
            }

            Component {
                id: trainView
                TrainsPages.TrainPage {}
            }

            Component {
                id: watchlistView
                SatellitesPages.WatchlistPage {}
            }

            Component {
                id: plumeView
                PlumesPages.PlumePage {}
            }

            Component {
                id: settingsView
                Core.SettingsPage {
                    sky: shell.stateModel
                    updateDraftBlocked:logLoader.item?.logPage?.dirty || false
                    wallpaper: shell.wallpaper
                    onOpenCompact: shell.compactOpen = true
                }
            }

            Component {
                id: eclipseView
                EclipsesPages.EclipsePage {}
            }

            Component {
                id: cometView
                CometsPages.CometPage {}
            }

            Component {
                id: meteorView
                MeteorsPages.MeteorPage {}
            }

            Component {
                id: moonView
                MoonPages.MoonPage { formatDistance: sky.formatDistance }
            }

            Component {
                id: orbitView
                OrbitPages.OrbitPage { formatDistance: sky.formatDistance; initialTarget: ui.orbitTarget; onTargetConsumed: ui.orbitTarget = null }
            }

            Component {
                id: eventsView
                Core.UnifiedEventsPage {
                    sky: ui.skyModel
                    canAddToNight:ui.extendedPages
                    onAddToNight:key=>ui.addToNight("event",key)
                    onRecordObservation: selected => ui.startObservation(selected)
                    onInspect: function(selected) {
                        if (selected.station_id) ui.selectedEventId = selected.station_id
                        ui.changeScreen(selected.kind === "launch" ? 10 : selected.page)
                    }
                }
            }

            Component {
                id: overview
                TonightPage {
                    weekHint:shell.weekHint
                    sky: ui.skyModel
                    panorama: ui.panorama
                    onShowHorizon: ui.showHorizon()
                    onPlan: sessionLoader.active=true
                    onNavigate: key=>ui.navigate(key)
                    night: nightModel
                    canAddToNight:ui.extendedPages
                    onAddToNight:key=>ui.addToNight("event",key)
                    onRecordObservation: selected => ui.startObservation(selected)
                    onInspect: function(selected) {
                        if (selected.station_id) ui.selectedEventId = selected.station_id
                        ui.changeScreen(selected.page)
                    }
                    onOpenOrbit: target => { ui.orbitTarget = target; ui.navigate("orbit") }
                    onOpenEvents: ui.navigate("events")
                    onOpenSettings: ui.navigate("settings")
                }
            }

            Component {
                id: skyView
                ColumnLayout {
                    spacing: 13
                    Copy {
                        Layout.leftMargin:22; Layout.rightMargin:22; Layout.fillWidth:true
                        text:ui.event ? ui.event.name+"   /   "+Qt.formatDateTime(new Date(ui.event.start),"ddd d MMM · HH:mm")+" local   ·   Pass from your active location" : "No station track available"
                        color:ui.muted
                    }
                    GridLayout {
                        columns: width < 600 ? 1 : 2
                        Layout.fillWidth: true
                        Layout.leftMargin: 22; Layout.rightMargin: 22
                        rowSpacing: 18; columnSpacing: 12
                        Scope { Layout.fillWidth: true; Layout.preferredWidth: 470; label: ui.event?.name || "Local sky"; marker: ui.predicted }
                        App.InstrumentCard {
                            radius:13; border.color:ui.line
                            Layout.fillWidth: true
                            Layout.preferredWidth: 290
                            spacing: 9
                            Tag { Layout.fillWidth: true; text: "PREDICTED POSITION" }
                            Copy { Layout.fillWidth: true; text: ui.event ? ui.clock(ui.scrubTime, true) : "—"; font.pixelSize: 36; color: ui.accent }
                            Copy { Layout.fillWidth: true; text: ui.predicted
                                    ? (Math.round(ui.predicted.az) % 360) + "° true · " + Math.round(ui.predicted.el) + "° elevation" : "No track available" }
                            Copy { Layout.fillWidth: true; color: ui.muted; text: ui.snapshotStale ? "Data stale · Geometric path only" :
                                    ui.staleOrbit ? "Stale orbital elements · Geometric path only" :
                                    !ui.viewing ? "Viewing window unavailable" :
                                    ui.scrubTime >= Date.parse(ui.viewing.start.time) && ui.scrubTime <= Date.parse(ui.viewing.end.time)
                                    ? "Inside potential viewing window" : "Outside potential viewing window" }
                            Repeater {
                                model: ui.viewing ? [ui.viewing.start, ui.viewing.peak, ui.viewing.end] : []
                                delegate: ColumnLayout {
                                    id: milestone
                                    required property var modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Rule {}
                                    Fact { Layout.fillWidth: true; caption: ["01 · First look", "02 · Viewing peak", "03 · Last look"][milestone.index]
                                        value: ui.clock(milestone.modelData.time, true) + " · " + milestone.modelData.direction }
                                }
                            }
                        }
                    }
                    App.InstrumentCard {
                            radius:13; border.color:ui.line
                        Layout.fillWidth: true
                        Layout.leftMargin: 22; Layout.rightMargin: 22; Layout.bottomMargin: 22
                        Copy { text: "Scrub predicted pass" }
                        App.PassSlider {
                            Layout.fillWidth: true
                            from: 0; to: Math.max(1, ui.passSeconds)
                            value: ui.scrub < 0 ? ui.firstLook : ui.scrub
                            stepSize: 1
                            enabled: !!ui.event
                            onMoved: ui.scrub = value
                            Accessible.name: "Scrub predicted pass"
                            palette.highlight: ui.accent
                        }
                        Fact { Layout.fillWidth: true; caption: ui.event ? ui.clock(ui.event.start) + " rise" : "—"
                            value: ui.event ? ui.clock(ui.event.end) + " set" : "—" }
                    }
                }
            }

            Component {
                id: conditions
                ColumnLayout {
                    spacing: 12

                    WholeNightConditions {
                        Layout.leftMargin: 22
                        Layout.rightMargin: 22
                        context: nightModel
                    }
                    Copy {
                        Layout.leftMargin:22;Layout.rightMargin:22
                        text:qsTr("Station viewing window"); font.pixelSize:20; font.bold:true
                    }
                    Copy {
                        Layout.leftMargin:22;Layout.rightMargin:22
                        visible: !ui.showPassConditions
                        text: nightModel.source === "active"
                            ? qsTr("No station viewing window for this night.")
                            : qsTr("Station conditions use the active location.")
                        color: ui.muted
                    }
                    App.MissionPanel {
                        visible: ui.showPassConditions

                        Layout.fillWidth: true
                        Layout.leftMargin: 22; Layout.rightMargin: 22
                        implicitHeight: verdictText.implicitHeight + 28
                        Rectangle { width: 2; height: parent.height; color: ui.verdictColor }
                        ColumnLayout {
                            id: verdictText
                            width: parent.width - 30
                            x: 15; y: 14
                            spacing: 6
                            Tag { Layout.fillWidth: true; text: (ui.event?.name ? ui.event.name+"  ·  " : "") + ui.verdict + (sky.fixture ? " · SAMPLE FORECAST" : " · VIEWING CONDITIONS"); color: ui.verdictColor }
                            Copy { Layout.fillWidth: true; text: ui.snapshotStale ? "Data stale · Refresh or check the worker."
                                : ui.staleOrbit ? "Orbital elements are too old for a viewing recommendation."
                                : ui.forecast ? ui.forecast.reason : "No forecast for a viewing window";
                                font.pixelSize: 22; font.weight: Font.DemiBold }
                            Copy { Layout.fillWidth: true; color: ui.muted; text: ui.viewing
                                ? ui.clock(ui.viewing.start.time) + "–" + ui.clock(ui.viewing.end.time) + " local"
                                    + (ui.forecast?.fetched ? (sky.fixture ? " · Sample forecast " : " · Forecast fetched ") + ui.clock(ui.forecast.fetched) : "")
                                : "Forecast unavailable" }
                        }
                    }
                    GridLayout {
                        visible: ui.showPassConditions
                        columns: width < 580 ? 1 : 2
                        Layout.fillWidth: true
                        Layout.leftMargin: 22; Layout.rightMargin: 22
                        rowSpacing: 12; columnSpacing: 12
                        App.InstrumentCard {
                            radius:13; border.color:ui.line
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            spacing: 9
                            Tag { Layout.fillWidth: true; text: "CLOUD PROFILE · HIGHEST FORECAST VALUES" }
                            Copy { Layout.fillWidth: true; text: ui.metric(ui.aggregate("cloud_cover", false), "% total");
                                font.pixelSize: 28; font.weight: Font.DemiBold }
                            CloudLayer { Layout.fillWidth: true; caption: "High"; amount: ui.aggregate("cloud_cover_high", false) }
                            CloudLayer { Layout.fillWidth: true; caption: "Mid"; amount: ui.aggregate("cloud_cover_mid", false) }
                            CloudLayer { Layout.fillWidth: true; caption: "Low"; amount: ui.aggregate("cloud_cover_low", false) }
                        }
                        App.InstrumentCard {
                            radius:13; border.color:ui.line
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            spacing: 10
                            Tag {text:"VIEWING WINDOW"}
                            Fact { Layout.fillWidth: true; caption: "Sky darkness"; value: !ui.viewing ? "Unavailable" : ui.viewing.peak.sky_dark ? "Dark enough" : "Too bright" }
                            Rule {}
                            Fact { Layout.fillWidth: true; caption: "Visibility · lowest"; value: {
                                const metres = ui.aggregate("visibility", true)
                                return metres === null ? "Unavailable" : sky.formatDistance(metres / 1000, 1)
                            } }
                            Rule {}
                            Fact { Layout.fillWidth: true; caption: "Precipitation · highest"; value: ui.metric(ui.aggregate("precipitation", false), " mm") }
                            Rule {}
                            Fact { Layout.fillWidth: true; caption: "Wind · highest"; value: ui.metric(ui.aggregate("wind_speed_10m", false), " km/h") }
                            Rule {}
                            Fact { Layout.fillWidth: true; caption: "Dew risk"; value: {
                                const age = sky.now - Date.parse(ui.forecast?.fetched)
                                return ui.snapshotStale || !(age >= 0 && age < 21600000) ? "Unknown" : ui.forecast?.dewRisk || "Unknown"
                            } }
                            Copy { Layout.fillWidth: true; color: ui.muted; text: "Estimated from forecast air temperature and dew point at 2 m. Optics may cool faster than the air." }
                        }
                    }
                    OpticalConditions {
                        Layout.fillWidth: true
                        Layout.leftMargin: 22
                        Layout.rightMargin: 22
                        visible: extraWeather.checked && nightModel.weatherCurrent
                        hours: nightModel.weatherCurrent ? nightModel.dataSet.hours : []
                        weatherEnabled: sky.data?.settings?.weather === true
                        fixture: sky.fixture
                        distanceLabel: metres => sky.formatDistance(metres / 1000, 1)
                    }
                    CheckBox {
                        id: extraWeather
                        Layout.leftMargin: 22
                        visible: nightModel.weatherCurrent
                        text: qsTr("Show atmospheric details")
                        palette.windowText: ui.ink
                        palette.text: ui.ink
                    }
                    App.InstrumentCard {
                            radius:13; border.color:ui.line
                        Layout.leftMargin:22;Layout.rightMargin:22
                        visible:ui.showPassConditions && ui.hours.length>0
                        Tag {text:qsTr("FORECAST HOURS · LOCAL TIME")}
                        Flow {
                            Layout.fillWidth:true;spacing:12
                            Repeater {
                                model:ui.hours
                                Copy {required property var modelData
                                    text:ui.clock(modelData.time)+"  ·  "+(Number.isFinite(modelData.cloud_cover)?modelData.cloud_cover+"% cloud":qsTr("Cloud unknown"))
                                }
                            }
                        }
                    }
                    App.ActionButton {
                        Layout.leftMargin:22
                        visible:ui.extendedPages&&!sky.fixture&&!ui.hours.length
                        text:qsTr("Weather download settings");onClicked:ui.navigate("settings")
                    }
                    App.InstrumentCard {
                            radius:13; border.color:ui.line
                        visible: !sky.fixture
                        Layout.fillWidth: true
                        Layout.leftMargin: 22; Layout.rightMargin: 22
                        spacing: 5
                        Tag { text: "OBSERVING ALERTS" }
                        Copy {
                            Layout.fillWidth: true
                            color: ui.muted
                            text: "Opt-in alerts use your event types, lead time, quiet hours and weather threshold in Settings. The worker must be running; uncertain local visibility never triggers an alert."
                        }
                        Action {
                            enabled: !!sky.data
                            text: sky.data?.settings?.alerts === true ? "Turn observing alerts off" : "Enable observing alerts"
                            onClicked: sky.run(["alerts", sky.data?.settings?.alerts === true ? "off" : "on"])
                        }
                        Copy {
                            Layout.fillWidth: true
                            visible: !!sky.message
                            text: sky.message
                            color: ui.muted
                        }
                    }
                    Copy { Layout.fillWidth: true; Layout.leftMargin: 22; Layout.rightMargin: 22; Layout.bottomMargin: 22;
                        text: (sky.fixture ? "Sample area forecast." : "Area forecast.") + " Local cloud and obstructions may differ."; color: ui.muted; font.pixelSize: 13 }
                }
            }
        }

        Loader {
            id: sessionLoader
            anchors.fill: parent
            active: false
            focus: active
            property int previousVisibility: Window.Windowed
            sourceComponent: Component {
                MyNightPages.SessionView {
                    context: nightModel
                    onLeave: {
                        sessionLoader.active=false
                        ui.navigate("my-night")
                        myNightLoader.item?.request("view")
                    }
                    onPicksAdded:myNightLoader.item?.request("view")
                    onFieldChangedByUser: on => {
                        if (on) {
                            sessionLoader.previousVisibility = sessionLoader.Window.window.visibility
                            sessionLoader.Window.window.showFullScreen()
                        } else sessionLoader.Window.window.visibility = sessionLoader.previousVisibility
                    }
                }
            }
        }
        Timer {
            interval:200;repeat:true;running:shell.sessionTrial
            onTriggered:if(nightModel.contextKey){stop();ui.navigate("my-night");sessionLoader.active=true}
        }
        IpcHandler {
            target: "omasky-observatory-preview"
            function theme(mode: string): string {
                if(!shell.settingsTrial || Quickshell.env("OMANOVA_THEME_TRIAL")!=="1")return ""
                if(["light","dark","desktop","file"].includes(mode))App.Palette.sample(mode)
                if(mode==="toggle")App.Palette.toggle()
                return JSON.stringify({follow:App.Palette.follow,themed:App.Palette.themed,missing:App.Palette.missing,background:String(App.Palette.background),ink:String(App.Palette.ink),error:App.Palette.error})
            }
            function observingDisplay(mode:string):void {if(shell.settingsTrial)App.Palette.setObserving(mode)}
            function screen(index: int): void { ui.changeScreen(index) }
            function sampleObservation(): bool {
                if(!sky.fixture) return false
                return ui.startObservation({name:"SIMULATED · ISS observation",assessment:"Sample exercise only",kind:"station"})
            }
            function navigate(id: string): bool { return ui.navigate(id) }
            function sampleNight(source: string, night: string): bool {
                return sky.fixture && nightModel.select(source, night)
            }
            function sampleNightState(): string {
                if (!sky.fixture) return ""
                return JSON.stringify({current:nightModel.current, source:nightModel.source, night:nightModel.dataSet?.night,
                    zone:nightModel.dataSet?.zone, hours:nightModel.dataSet?.hours?.length, weather:nightModel.weatherCurrent,
                    stationWindow:ui.showPassConditions, error:nightModel.error})
            }
            function freshness(): string {
                return JSON.stringify({stale:sky.snapshotStale, planningStale:sky.plannerStale, next:sky.nextOpportunity?.id||null, verdict:ui.verdict, picks:ui.pageId==="overview"?(ui.screenItem?.picks?.length??0):null, mismatch:sky.runtimeMismatch})
            }
            function universeStatus(): string {
                const u=universeLoader.item
                return JSON.stringify({live:!!u?.live,targets:u?.items.length,sites:u?.pins.length,entries:u?.log.length,objects:u?.stats.objects.length,earned:u?.badges.filter(b=>b.earned).length})
            }
            function weekStatus(): string {
                const w=weekLoader.item
                return JSON.stringify({live:shell.weekLive,ready:!!w?.current,nights:w?.rows?.length??0,sites:w?.sites?.length??0})
            }
            function navigation(): string { return JSON.stringify({page:ui.pageId, section:ui.sectionId, pages:Navigation.available(ui.extendedPages), status:sky.runtimeStatus, installed:sky.installedRuntime, running:sky.data?.runtime, nightReady:!!nightModel.dataSet, nightError:nightModel.error}) }
            function fixtureSize(width:int, height:int):void { if(sky.fixture){window.implicitWidth=Math.max(360,width);window.implicitHeight=Math.max(400,height)} }
            function planets(section: int): string {
                ui.changeScreen(7)
                const page = planetLoader.item
                if (!page) return ""
                if (section >= 0 && section <= 2) page.section = section
                return JSON.stringify({ planets: page.dataSet?.highlights.length ?? 0,
                    pairings: page.dataSet?.pairings.length ?? 0, fixture: page.dataSet?.fixture,
                    section: page.section, width: page.width, height: page.height })
            }
            function settings(): string {
                if (ui.tabs.length <= 16) return ""
                ui.changeScreen(16)
                return JSON.stringify({ place: sky.data?.place?.name, online: sky.data?.settings?.online,
                    weather: sky.data?.settings?.weather, profileCount: sky.data?.settings?.profiles.length,
                    distanceUnit: sky.useMiles ? "mi" : "km",
                    busy: sky.settingsWorker.running, message: sky.message })
            }
            function compactPreview(show: bool): void {
                if (shell.settingsTrial) shell.compactOpen = show
            }
            function observingLog(): string {
                ui.changeScreen(15)
                const page = logLoader.item?.logPage
                return JSON.stringify({ ready: page?.ready, count: page?.entries.length, failed: page?.failed })
            }
            function darkSites(dropIn: bool): string {
                ui.changeScreen(14)
                const page = ui.screenItem
                if (!page) return ""
                page.dropInOnly = dropIn
                return JSON.stringify({ count: page.visibleSites.length, checked: page.catalog?.checked })
            }
            function aurora(): string {
                ui.changeScreen(13)
                const page = ui.screenItem
                return JSON.stringify({ fixture: page?.catalog?.fixture, verdict: page?.verdict,
                    valid: page?.current?.valid, nights: page?.catalog?.nights.length, error: page?.loadError })
            }
            function trains(): string {
                ui.changeScreen(12)
                const page = ui.screenItem
                return JSON.stringify({ fixture: page?.catalog?.fixture, recent: page?.catalog?.recentAvailable,
                    batches: page?.catalog?.batches.map(item => ({ name: item.name, members: item.members,
                        windows: page.activeWindows(item).length })) })
            }
            function orbitalWatch(): string {
                const w=watchLoader.item?.contentChildren[0]
                return JSON.stringify({ready:!!w?.dataSet,live:w?.live,objects:w?.objects.length,
                    passes:w?.all.length,alerts:w?.alerts.length,desktop:w?.desktopAlerts,
                    weather:!!w?.dataSet?.weatherFetched,night:w?.dataSet?.date,
                    horizon:w?.dataSet?.horizon,mode:w?.clockLabel})
            }
            function watchlist(): string {
                ui.changeScreen(11)
                const page = ui.screenItem
                return JSON.stringify({ fixture: page?.catalog?.fixture, usable: page?.catalog?.targets.filter(t => t.usable).length,
                    windows: page?.visibleWindows.length, error: page?.catalog?.error })
            }
            function plumes(): string {
                ui.changeScreen(10)
                const page = ui.screenItem
                return JSON.stringify({ fixture: page?.catalog?.fixture, fresh: page?.fresh,
                    count: page?.catalog?.launches.length, candidates: page?.candidates })
            }
            function eclipses(): string {
                ui.changeScreen(9)
                const catalog = ui.screenItem?.catalog
                return JSON.stringify({ solar: catalog?.solar.length, lunar: catalog?.lunar.length,
                    fixture: catalog?.fixture })
            }
            function comets(): string {
                ui.changeScreen(8)
                const catalog = ui.screenItem?.catalog
                return JSON.stringify({ available: ui.screenItem?.available, fixture: catalog?.fixture,
                    until: catalog?.until, windows: catalog?.targets.map(target => target.windows.length) })
            }
            function meteors(): string {
                ui.changeScreen(6)
                return JSON.stringify(ui.screenItem?.catalog?.showers.map(
                    shower => ({ name: shower.name, windows: shower.windows.length })) ?? [])
            }
            function moon(): string {
                ui.changeScreen(5)
                return ui.screenItem ? JSON.stringify(ui.screenItem.summary()) : ""
            }
            function orbit(index: int, sample: int): string {
                ui.changeScreen(4)
                const page = ui.screenItem
                if (!page || index < 0 || index > 1) return ""
                page.stationIndex = index
                if (sample >= 0 && page.selected)
                    page.sampleIndex = Math.min(sample, page.selected.pass.length - 1)
                return JSON.stringify({ name: page.station?.name, points: page.selected?.track.length,
                    sample: page.sample?.time, status: page.status() })
            }
            function list(mode: int): string {
                ui.changeScreen(3)
                const page = ui.screenItem
                if (!page || mode < 0 || mode > 2) return ""
                page.stationDetail = true
                page.mode = mode
                return page.summary()
            }
            function scrub(seconds: int): void { ui.scrub = Math.max(0, Math.min(ui.passSeconds, seconds)) }
            function summary(): string {
                return JSON.stringify({ planned: sky.plannedEvents.length, next: sky.nextOpportunity?.name, plannerStale: sky.plannerStale, screen: ui.screenIndex, event: ui.event?.name, verdict: ui.verdict,
                    alerts: sky.data?.settings?.alerts === true, fixture: sky.fixture, generated: sky.data?.generated, stale: ui.snapshotStale,
                    width: ui.width, height: ui.height, contentHeight: ui.contentHeight, time: ui.clock(ui.scrubTime, true), position: ui.predicted })
            }
            function wallpaperStatus(): string {
                return JSON.stringify({busy:shell.wallpaper.busy,state:shell.wallpaper.state,
                                       error:shell.wallpaper.error})
            }
            function wallpaperFixture(action: string): string {
                if (!shell.settingsTrial) return ""
                if (action !== "read") shell.wallpaper.request(action)
                return wallpaperStatus()
            }
            function capture(name: string): void {
                if (sky.fixture && ["overview", "sky", "conditions", "events", "settings"].includes(name))
                    ui.grabToImage(result => result.saveToFile(sky.directory + "/" + name + ".png"))
            }
            function close(): void { Qt.quit() }
        }
    }
}
