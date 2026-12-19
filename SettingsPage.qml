import "./qml/Omanova" as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: page
    required property var sky
    property bool compact: false
    property bool updateDraftBlocked:false
    property var wallpaper: null
    readonly property bool trial: Quickshell.env("OMASKY_SETTINGS_PREVIEW") === "1" && sky.fixture
    readonly property var preferences: sky.data?.settings ?? ({ profiles: [], online: false, weather: false })
    readonly property bool busy: sky.settingsWorker.running
    readonly property var orbitalPause: sky.data?.orbitalPause
    readonly property double orbitalResumeTime: Date.parse(orbitalPause?.resumeAfter ?? "")
    readonly property bool orbitalCooldown: Number.isFinite(orbitalResumeTime) && sky.now < orbitalResumeTime
    readonly property int gutter: compact ? 0 : 22
    property int sectionIndex: 1
    readonly property var sections: [
        [qsTr("Location & units"), qsTr("Saved places · distance units")],
        [qsTr("Downloads"), qsTr("Orbit, weather, launches & aurora")],
        [qsTr("Observing preferences"), qsTr("Interests, alerts & watchlist")],
        [qsTr("Appearance"), qsTr("Desktop theme · dim and red modes")],
        [qsTr("Mission Control wallpaper"), qsTr("Wallpaper, startup & power")],
        [qsTr("Updates & runtime"), qsTr("App updates · worker status")]
    ]
    readonly property var sectionIds: compact ? [0,1,2,3,5] : [0,1,2,3,4,5]
    function shows(index) { return sectionIndex === index }
    property var lookupRows: []
    property string lookupMessage: ""
    property string lookupInput: ""
    property bool lookupCooling: false
    Timer { interval: 5000; running: page.lookupCooling; onTriggered: page.lookupCooling = false }
    Process {
        id: lookup
        stdinEnabled: true
        command: [page.sky.runtime + "/.venv/bin/python", page.sky.runtime + "/place_lookup.py"]
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        onStarted: { write(page.lookupInput); page.lookupInput = ""; stdinEnabled = false }
        stdout: StdioCollector { id: lookupOutput }
        onExited: function(code) {
            if (code === 0) {
                try { page.lookupRows = JSON.parse(lookupOutput.text); page.lookupMessage = page.lookupRows.length ? "Select a result to fill the fields, then save or use temporarily." : "No places found." }
                catch (e) { page.lookupMessage = "Lookup unavailable." }
            } else page.lookupMessage = "Lookup unavailable. Use manual coordinates or try again later."
        }
    }
    signal openCompact()
    spacing: 12

    component Copy: Text {
        Layout.fillWidth: true
        color: App.Palette.ink
        font.pixelSize: 14
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
    }
    component Heading: Copy {
        font.pixelSize: 21
        font.bold: true
    }
    component Action: Button {
        id: action
        enabled: !page.busy
        implicitHeight: 40
        leftPadding: 12
        rightPadding: 12
        contentItem: Text {
            text: action.text
            textFormat: Text.PlainText
            color: action.enabled ? App.Palette.ink : App.Palette.muted
            font.pixelSize: 14
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 9
            color: action.down ? App.Palette.button : action.hovered ? App.Palette.hover : App.Palette.button
            border.color: action.visualFocus ? App.Palette.accent : App.Palette.border
        }
    }
    component Field: TextField {
        Layout.fillWidth: true
        Layout.preferredWidth: 0
        color: App.Palette.ink
        placeholderTextColor: App.Palette.muted
        selectionColor: App.Palette.button
        selectedTextColor: App.Palette.ink
        implicitHeight: 40
        Accessible.name: placeholderText
        background: Rectangle {
            color: App.Palette.field
            radius: 8
            border.color: parent.activeFocus ? App.Palette.accent : App.Palette.border
        }
    }
    component Card: App.ViewPanel {
        appearance:"mission"
        Layout.fillWidth: true

    }

    RowLayout {
        visible:page.trial && !page.compact
        Layout.fillWidth:true;Layout.leftMargin:page.gutter;Layout.rightMargin:page.gutter
        Copy {text:qsTr("Sample settings · Saved only in this preview");color:App.Palette.muted}
        App.MissionAction {
            visible:Quickshell.env("OMANOVA_DESIGN_TRIAL")!=="1" || page.width<640
            text:qsTr("Compact preview")
            onClicked:page.openCompact()
        }
    }
    GridLayout {
        id:settingsGrid
        Layout.fillWidth:true;Layout.leftMargin:page.gutter;Layout.rightMargin:page.gutter
        columns:page.compact || width<700 ? 1 : 2
        columnSpacing:12;rowSpacing:12
        App.ViewPanel {
            appearance:"mission"
            Layout.preferredWidth:330;Layout.minimumWidth:settingsGrid.columns===2?255:0;Layout.fillWidth:true;Layout.alignment:Qt.AlignTop
            implicitHeight:sectionList.implicitHeight+20
            ColumnLayout {
                id:sectionList
                anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:10
                spacing:4
                ComboBox {
                    visible:settingsGrid.columns===1;Layout.fillWidth:true
                    model:page.sectionIds.map(i=>page.sections[i][0]);currentIndex:page.sectionIds.indexOf(page.sectionIndex)
                    Accessible.name:qsTr("Settings section")
                    palette.button:App.Palette.button;palette.buttonText:App.Palette.ink
                    palette.base:App.Palette.field;palette.text:App.Palette.ink
                    palette.window:App.Palette.surface;palette.windowText:App.Palette.ink
                    implicitHeight:40
                    background:Rectangle {radius:8;color:App.Palette.field;border.color:parent.visualFocus?App.Palette.accent:App.Palette.line}
                    onActivated:index=>page.sectionIndex=page.sectionIds[index]
                }
                Repeater {
                    model:page.sections
                    App.SectionChoice {
                        required property int index
                        required property var modelData
                        visible:settingsGrid.columns===2
                        heading:modelData[0];description:modelData[1]
                        symbol:["location_on","download","notifications","palette","wallpaper","system_update_alt"][index]
                        current:page.sectionIndex===index
                        onClicked:page.sectionIndex=index
                    }
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth:true;Layout.preferredWidth:660;Layout.minimumWidth:0;Layout.alignment:Qt.AlignTop
            spacing:12
            App.CometExpiry { runtime: page.sky.runtime; visible: !page.compact && page.shows(5) && Number.isFinite(expiry) && expiry - now <= 14 * 86400000 }
            Loader {
                active:!page.compact
                visible:active && page.shows(5)
                Layout.fillWidth:true
                sourceComponent:Component { UpdateCard {sky:page.sky;draftBlocked:page.updateDraftBlocked} }
            }

            App.RuntimeStatus {
                visible:page.shows(5)
                sky: page.sky

            }

            Card {
                visible: page.shows(3)
                implicitHeight: appearanceBody.implicitHeight+32
                ColumnLayout {
                    anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:16
                    id:appearanceBody

                    spacing: 6
                    Heading { text: qsTr("Appearance") }
                    CheckBox {
                        text: qsTr("Follow desktop theme")
                        checked: App.Palette.follow
                        enabled: !App.Palette.save.running
                        palette.windowText: App.Palette.ink; palette.text: App.Palette.ink
                        palette.buttonText: App.Palette.ink; palette.highlight: App.Palette.accent
                        onClicked: App.Palette.toggle()
                    }
                    Copy { text: App.Palette.follow ? qsTr("Follows Omarchy's current colours, including theme changes. Text and status colours retain readable contrast.") : qsTr("Using the Mission Control colours."); color: App.Palette.muted }
                    Flow {Layout.fillWidth:true;spacing:8
                        Repeater {model:["normal","dim","red"]
                            App.MissionAction {required property string modelData; selected:App.Palette.observingMode===modelData;text:modelData+" display";enabled:!App.Palette.save.running;onClicked:App.Palette.setObserving(modelData)}}
                    }
                    Copy {text:"Ctrl+K opens All tools. Ctrl+F opens Sky Finder search. Ctrl+1 to Ctrl+6 open Tonight, Sky, Satellites & launches, Plan, Log and Settings. Ctrl+D cycles normal, dim and red. Dim/red mode affects OMANOVA only. Readable contrast is retained; lower your screen brightness separately if needed. Normal restores your chosen desktop/Observatory theme.";color:App.Palette.muted}
                    Copy { visible: App.Palette.missing; text: qsTr("Desktop colours unavailable or incomplete. Using Observatory colours until they return."); color: App.Palette.warning }
                    Copy { visible: App.Palette.error.length>0; text: App.Palette.error; color: App.Palette.warning }
                    RowLayout {
                        visible: page.trial && Quickshell.env("OMANOVA_THEME_TRIAL")==="1"
                        Action {text: qsTr("Your desktop theme");enabled:App.Palette.follow;onClicked:App.Palette.sample("desktop")}
                        Action {text: qsTr("Sample light");enabled:App.Palette.follow;onClicked:App.Palette.sample("light")}
                        Action {text: qsTr("Sample dark");enabled:App.Palette.follow;onClicked:App.Palette.sample("dark")}
                    }
                    Copy { visible: App.Palette.previewTheme.length>0; text: qsTr("Previewing sample colours. Your desktop theme has not changed.");color:App.Palette.warning }

                }
            }

            Card {
                visible: !page.compact && page.shows(4) && !!page.wallpaper
                implicitHeight: wallpaperSection.implicitHeight+32
                ColumnLayout {
                    anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:16
                    id: wallpaperSection

                    spacing: 6
                    readonly property var state: page.wallpaper?.state
                    readonly property bool waiting: page.wallpaper?.busy ?? false
                    Component.onCompleted: if (visible) page.wallpaper.request("status")
                    onVisibleChanged: if (visible && page.wallpaper) page.wallpaper.request("status")
                    Timer {
                        interval: 3500
                        repeat: true
                        running: wallpaperSection.visible && (page.wallpaper?.configured ?? false)
                        onTriggered: page.wallpaper.request("status")
                    }
                    Heading { text: qsTr("Mission Control wallpaper") }
                    GridLayout {
                        Layout.fillWidth:true;columns:width>=460?2:1;columnSpacing:14;rowSpacing:8
                        Image {
                            source:wallpaperSection.visible?"mission-control/assets/preview-polished.png":""
                            Layout.preferredWidth:Math.min(215,wallpaperSection.width)
                            Layout.preferredHeight:Math.min(215,wallpaperSection.width)*0.6
                            fillMode:Image.PreserveAspectFit;asynchronous:true
                            Accessible.name:qsTr("Mission Control wallpaper preview")
                        }
                        ColumnLayout {
                            Layout.fillWidth:true
                            RowLayout {
                                Layout.fillWidth:true
                                Copy {text:qsTr("Live wallpaper");font.bold:true}
                                App.StateSwitch {
                                    Accessible.name:qsTr("Live wallpaper")
                                    current:wallpaperSection.state?.running===true
                                    enabled:!wallpaperSection.waiting && !!page.wallpaper?.configured &&
                                        (wallpaperSection.state?.available===true || current)
                                    onRequestChange:page.wallpaper.request(current?"normal":"start")
                                }
                            }
                            RowLayout {
                                Layout.fillWidth:true
                                Copy {text:qsTr("Start at login")}
                                App.StateSwitch {
                                    Accessible.name:qsTr("Start at login")
                                    current:wallpaperSection.state?.autostart===true
                                    enabled:!wallpaperSection.waiting && wallpaperSection.state?.startupAvailable===true
                                    onRequestChange:page.wallpaper.request(current?"login-off":"login-on")
                                }
                            }
                        }
                    }
                    Copy {
                        text:wallpaperSection.waiting && page.wallpaper?.action==="setup"?qsTr("Building Mission Control…"):
                            page.wallpaper?.settling?qsTr("Changing wallpaper…"):wallpaperSection.state?.message || ""
                        visible:text.length>0;color:App.Palette.muted
                    }
                    Copy {
                        visible: page.wallpaper?.needsUpgrade === true
                        text: wallpaperSection.state?.running
                            ? qsTr("Use Restore desktop in Mission Control before updating it.")
                            : qsTr("Update Mission Control for the latest wallpaper and login controls.")
                        color: App.Palette.muted
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: wallpaperSection.state?.style !== undefined
                        spacing: 10
                        Copy {text:qsTr("Desktop style and details"); font.bold:true}
                        Repeater {
                            model: [
                                ["style","Desktop style",["Mission Control","Living Sky","Orbital"]],
                                ["density","Information",["Minimal","Standard","Detailed"]],
                                ["direction","Look towards",["North","North east","East","South east","South","South west","West","North west"]],
                                ["overlay","Satellites",["Off","Both stations","ISS only","Tiangong only","Style default"]],
                                ["palette","Accent",["OMANOVA","Desktop theme","Custom"]],
                                ["display","Display",["Primary","All displays"]],
                                ["lines","Constellations",["Off","On"]],
                                ["events","Events",["Off","On"]],
                                ["atmosphere","Illustrative haze",["Off","On"]]
                            ]
                            delegate: GridLayout {
                                id: option
                                required property var modelData
                                readonly property string keyName: modelData[0]
                                readonly property bool displayOption: keyName==="display"
                                readonly property var screens: wallpaperSection.state?.outputs||[]
                                readonly property var identifiers: ["primary","all"].concat(screens)
                                readonly property var value: wallpaperSection.state?.[keyName]
                                Layout.fillWidth:true
                                columns:width>420?2:1
                                visible: (keyName!=="direction" && keyName!=="atmosphere") || wallpaperSection.state?.style===1
                                Copy {text:option.modelData[1];Layout.fillWidth:true}
                                ComboBox {
                                    Layout.preferredWidth:224
                                    enabled:!wallpaperSection.waiting && !(option.displayOption && wallpaperSection.state?.running)
                                    Accessible.name:option.modelData[1]
                                    palette.base:App.Palette.surface
                                    palette.button:App.Palette.button
                                    palette.text:App.Palette.ink
                                    palette.buttonText:App.Palette.ink
                                    palette.window:App.Palette.surface
                                    palette.windowText:App.Palette.ink
                                    palette.highlight:App.Palette.button
                                    model:option.displayOption?option.modelData[2].concat(option.screens):option.modelData[2]
                                    currentIndex:option.displayOption?option.identifiers.indexOf(option.value):(option.value??0)
                                    displayText:currentIndex<0?qsTr("Display unavailable"):currentText
                                    onActivated:index=>page.wallpaper.setPower(option.keyName,option.displayOption?option.identifiers[index]:index)
                                }
                            }
                        }
                        RowLayout {
                            visible:wallpaperSection.state?.palette===2
                            Layout.fillWidth:true
                            TextField {
                                id:customAccent
                                Layout.fillWidth:true;maximumLength:7; Accessible.name:qsTr("Custom accent hex colour")
                                text:wallpaperSection.state?.custom||"#ffa672"
                                color:App.Palette.ink
                                background:Rectangle {color:App.Palette.field;border.color:App.Palette.accent;radius:6}
                            }
                            App.ActionButton {
                                text:qsTr("Apply colour")
                                enabled:!wallpaperSection.waiting && /^#[0-9a-fA-F]{6}$/.test(customAccent.text)
                                onClicked:page.wallpaper.setPower("custom",customAccent.text)
                            }
                        }
                        Copy {text:qsTr("Style default hides tracks in Orbital. Minimal hides event details. To move displays, restore the desktop for this session first.")}
                    }
                    Copy {
                        visible: wallpaperSection.state?.frameRate !== undefined
                        text: qsTr("Wallpaper frame rate")
                    }
                    ComboBox {
                        id: wallpaperRate
                        implicitContentWidthPolicy: ComboBox.WidestText
                        implicitWidth: Math.max(190, implicitContentWidth + leftPadding + rightPadding)
                        visible: wallpaperSection.state?.frameRate !== undefined
                        enabled: !wallpaperSection.waiting
                        Accessible.name: qsTr("Wallpaper frame rate")
                        palette.base: App.Palette.surface
                        palette.button: App.Palette.button
                        palette.text: App.Palette.ink
                        palette.buttonText: App.Palette.ink
                        palette.window: App.Palette.surface
                        palette.windowText: App.Palette.ink
                        palette.highlight: App.Palette.button
                        model: [qsTr("Smooth · 30 fps"), qsTr("Balanced · 15 fps"), qsTr("Battery saver · 5 fps"), qsTr("Still")]
                        readonly property var rates: [30, 15, 5, 0]
                        currentIndex: Math.max(0, rates.indexOf(wallpaperSection.state?.frameRate ?? 30))
                        onActivated: index => page.wallpaper.setPower("frameRate", rates[index])
                    }
                    Copy {
                        visible: wallpaperSection.state?.batteryRate !== undefined
                        text: qsTr("On battery")
                    }
                    ComboBox {
                        id: batteryRate
                        implicitContentWidthPolicy: ComboBox.WidestText
                        implicitWidth: Math.max(190, implicitContentWidth + leftPadding + rightPadding)
                        visible: wallpaperSection.state?.batteryRate !== undefined
                        enabled: !wallpaperSection.waiting
                        Accessible.name: qsTr("Wallpaper frame rate on battery")
                        palette.base: App.Palette.surface
                        palette.button: App.Palette.button
                        palette.text: App.Palette.ink
                        palette.buttonText: App.Palette.ink
                        palette.window: App.Palette.surface
                        palette.windowText: App.Palette.ink
                        palette.highlight: App.Palette.button
                        model: [qsTr("Use my usual setting"), qsTr("Battery saver · 5 fps"), qsTr("Still")]
                        readonly property var rates: [-1, 5, 0]
                        currentIndex: Math.max(0, rates.indexOf(wallpaperSection.state?.batteryRate ?? 5))
                        onActivated: index => page.wallpaper.setPower("batteryRate", rates[index])
                    }
                    Copy {
                        visible: wallpaperSection.state?.frameRate !== undefined
                        text: qsTr("Still stops continuous animation. The sky data still refreshes.")
                        color: App.Palette.muted
                    }
                    Copy {
                        text: qsTr("Turning it off restores your normal wallpaper and disables Mission Control login startup.")
                        color: App.Palette.muted
                    }
                    Action {
                        visible:page.wallpaper?.canSetup===true
                        text:page.wallpaper?.configured?qsTr("Update Mission Control"):qsTr("Set up Mission Control")
                        enabled:!wallpaperSection.waiting
                        onClicked:page.wallpaper.request("setup")
                    }
                    Copy {
                        visible: !!page.wallpaper?.error
                        text: page.wallpaper?.error || ""
                        color: App.Palette.warning
                    }
                }
            }

            Card {
                visible:page.shows(0)
                implicitHeight: placeForm.implicitHeight + 32
                ColumnLayout {
                    id: placeForm
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10
                    Heading { text: qsTr("Observing location") }
                    Copy {
                        text: page.sky.data?.place
                            ? (page.preferences.temporary ? qsTr("Temporary · %1") : qsTr("Active · %1"))
                                .arg(page.sky.data.place.name)
                            : qsTr("No active location")
                        color: App.Palette.accent
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        ComboBox {
                            id: saved
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            model: page.preferences.profiles
                            textRole: "name"
                            Accessible.name: qsTr("Saved locations")
                            palette.base: App.Palette.surface
                            palette.button: App.Palette.button
                            palette.text: App.Palette.ink
                            palette.buttonText: App.Palette.ink
                            palette.window: App.Palette.surface
                            palette.windowText: App.Palette.ink
                            palette.highlight: App.Palette.button
                        }
                        Action {
                            text: qsTr("Use saved")
                            enabled: !page.busy && saved.currentIndex >= 0
                            onClicked: page.sky.run(["use", page.preferences.profiles[saved.currentIndex].id])
                        }
                    }
                    Copy { text: qsTr("Optional city or postcode lookup sends only the text you enter to Open-Meteo/GeoNames when you press Search. It does not read your current coordinates. Place data: GeoNames."); color: App.Palette.muted }
                    RowLayout {
                        Field { id: lookupQuery; placeholderText: qsTr("City or postcode, optionally country"); maximumLength: 120 }
                        Action {
                            text: qsTr("Search online"); enabled: !lookup.running && !page.lookupCooling && !page.sky.fixture && lookupQuery.text.trim().length >= 2
                            onClicked: { page.lookupInput = JSON.stringify(lookupQuery.text.trim()) + "\n"; page.lookupRows = []; page.lookupMessage = "Searching…"; page.lookupCooling = true; lookup.stdinEnabled = true; lookup.running = true }
                        }
                    }
                    Copy { text: page.lookupMessage; visible: text.length > 0 }
                    Repeater {
                        model: page.lookupRows
                        Action {
                            required property var modelData
                            text: modelData.label
                            onClicked: { placeName.text = modelData.name; latitude.text = String(modelData.lat); longitude.text = String(modelData.lon); elevation.text = String(modelData.elevation); page.lookupRows = [] }
                        }
                    }
                    Field { id: placeName; maximumLength: 48; placeholderText: qsTr("Place name") }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: width < 330 ? 1 : 3
                        Field { id: latitude; maximumLength: 18; placeholderText: qsTr("Latitude") }
                        Field { id: longitude; maximumLength: 18; placeholderText: qsTr("Longitude") }
                        Field { id: elevation; maximumLength: 18; placeholderText: qsTr("Elevation m (optional)") }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Action {
                            text: qsTr("Save & use")
                            enabled: !page.busy && page.sky.supports("save-stdin")
                            onClicked: page.sky.run(["save-stdin"], [placeName.text, latitude.text, longitude.text, elevation.text])
                        }
                        Action {
                            text: qsTr("Use temporarily")
                            enabled: !page.busy && page.sky.supports("temporary-stdin")
                            onClicked: page.sky.run(["temporary-stdin"], [placeName.text, latitude.text, longitude.text, elevation.text])
                        }
                    }
                    Copy {
                        visible: !page.sky.supports("save-stdin") || !page.sky.supports("temporary-stdin")
                        text: qsTr("Update the runtime checkout and rerun ./setup-runtime to enter locations privately.")
                        color: App.Palette.warning
                    }
                }
            }

            Card {
                visible:page.shows(0)
                implicitHeight: units.implicitHeight + 32
                ColumnLayout {
                    id: units
                    anchors.fill: parent
                    anchors.margins: 16
                    Heading { text: qsTr("Distance units") }
                    Copy { text: page.sky.useMiles ? qsTr("Showing miles") : qsTr("Showing kilometres"); color: App.Palette.accent }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Action {
                            text: qsTr("Kilometres")
                            enabled: !page.busy && page.sky.useMiles && page.sky.supports("distance-unit")
                            onClicked: page.sky.run(["distance-unit", "km"])
                        }
                        Action {
                            text: qsTr("Miles")
                            enabled: !page.busy && !page.sky.useMiles && page.sky.supports("distance-unit")
                            onClicked: page.sky.run(["distance-unit", "mi"])
                        }
                    }
                    Copy {
                        visible: !page.sky.supports("distance-unit")
                        text: qsTr("Update the runtime checkout and rerun ./setup-runtime, then reopen OMANOVA.")
                        color: App.Palette.warning
                    }
                }
            }

            Card {
                visible:page.shows(1)
                implicitHeight: downloads.implicitHeight + 32
                ColumnLayout {
                    id: downloads
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 9
                    RowLayout {
                        Layout.fillWidth:true
                        Heading {text:qsTr("Downloads")}
                        Action {text:qsTr("Refresh now");onClicked:page.sky.run(["refresh"])}
                    }
                    Copy {text:qsTr("Times are local to this PC. Refresh now checks due downloads and respects provider limits.");color:App.Palette.muted}
                    Copy {
                        visible: page.orbitalPause?.paused === true
                        text: visible ? qsTr("CelesTrak paused · %1 · %2").arg(page.orbitalPause.error).arg(page.orbitalPause.source) : ""
                        color: App.Palette.warning
                        font.bold: true
                    }
                    Copy {
                        visible: page.orbitalPause?.paused === true
                        text: page.orbitalCooldown ?
                            qsTr("Cooldown until %1. Cached passes remain available to inspect.").arg(
                                Qt.formatDateTime(new Date(page.orbitalResumeTime), "ddd d MMM · HH:mm:ss")) :
                            qsTr("Check the provider, then resume manually. Cached passes remain available to inspect.")
                        color: App.Palette.muted
                    }
                    Flow {
                        visible: page.orbitalPause?.paused === true
                        Layout.fillWidth: true
                        spacing: 8
                        Action {
                            text: qsTr("Resume orbital updates")
                            enabled: !!page.preferences.online && !page.busy && !page.sky.fixture &&
                                page.sky.supports("resume-orbits") && Number.isFinite(page.orbitalResumeTime) &&
                                !page.orbitalCooldown
                            onClicked: page.sky.run(["resume-orbits"])
                        }
                        Action {
                            text: qsTr("CelesTrak usage policy")
                            onClicked: Qt.openUrlExternally("https://celestrak.org/usage-policy.php")
                        }
                    }
                    Repeater {
                        model:[
                            {key:"online",label:qsTr("Orbital elements"),detail:qsTr("CelesTrak receives no observing coordinates.")},
                            {key:"weather",label:qsTr("Weather forecast"),detail:qsTr("Open-Meteo receives coordinates rounded to two decimal places.")},
                            {key:"launches",label:qsTr("Launch schedules"),detail:qsTr("Launch schedules and changes. Reopen the Observatory after changing this option.")},
                            {key:"aurora",label:qsTr("Aurora guidance"),detail:qsTr("NOAA forecasts. Reopen the Aurora tab after changing this option.")}
                        ]
                        ColumnLayout {
                            id:sourceRow
                            required property var modelData
                            Layout.fillWidth:true;spacing:12
                            Rectangle {Layout.fillWidth:true;implicitHeight:1;color:App.Palette.line}
                            RowLayout {
                                Layout.fillWidth:true;spacing:10
                                ColumnLayout {
                                    Layout.fillWidth:true;spacing:6
                                    Copy {text:sourceRow.modelData.label;font.bold:true;font.pixelSize:17}
                                    Copy {text:sourceRow.modelData.detail;color:App.Palette.muted}
                                    Copy {
                                        readonly property var health: sourceRow.modelData.key==="online" ? page.sky.orbitHealth :
                                            sourceRow.modelData.key==="weather" ? page.sky.weatherHealth : null
                                        visible: !!health
                                        text: health?.text ?? ""
                                        color: health?.warning ? App.Palette.warning : App.Palette.muted
                                    }
                                }
                                App.StateSwitch {
                                    Accessible.name:sourceRow.modelData.label
                                    current:!!page.preferences[sourceRow.modelData.key]
                                    enabled:!page.busy && (!page.sky.fixture || page.trial) &&
                                        (["online","weather"].includes(sourceRow.modelData.key) || page.sky.supports(sourceRow.modelData.key))
                                    onRequestChange:page.sky.run([sourceRow.modelData.key,current?"off":"on"])
                                }
                            }
                            Item {implicitHeight:3}
                        }
                    }
                }
            }
            Card {
                visible:page.shows(2)
                implicitHeight: observing.implicitHeight + 32
                ObservingPreferences { id: observing; anchors.fill: parent; anchors.margins: 16; sky: page.sky }
            }
        }
    }
    Copy {
        Layout.leftMargin: page.gutter
        Layout.rightMargin: page.gutter
        Layout.bottomMargin: 12
        visible: text.length > 0
        text: page.sky.message
        color: App.Palette.warning
        Accessible.role: Accessible.StaticText
    }
}
