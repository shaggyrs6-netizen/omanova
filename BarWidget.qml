import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

Ui.BarWidget {
    id: root
    readonly property bool opened: popup.opened
    readonly property bool popoutSwitchClosing: popup.popoutSwitchClosing
    readonly property var iss: skyState.nextIss
    readonly property var opportunity: iss ? null : skyState.nextOpportunity
    readonly property var stationCandidate: iss?.event || skyState.featured
    readonly property string pauseDetail: (skyState.data?.orbitalPause?.paused && skyState.data?.settings?.online
        ? " · Orbital refresh paused · Resume in Settings → Downloads"
        : skyState.orbitHealth.warning ? " · Orbits: " + skyState.orbitHealth.text : "")
        + (skyState.weatherHealth.warning ? " · Weather: " + skyState.weatherHealth.text : "")
    readonly property bool stationWanted: !skyState.data?.settings?.observing || skyState.data.settings.observing.interests.includes("station")
    readonly property var station: iss ? iss.event : stationWanted && (skyState.bestWindow(stationCandidate)?.peak?.el || 0) >= (skyState.data?.settings?.observing?.minimum_elevation ?? 10) ? stationCandidate : null
    readonly property var viewing: station ? (iss?.window || skyState.bestWindow(station)) : null
    readonly property string condition: iss ? iss.label : viewing ? viewing.conditions.label : ""
    readonly property string glyph: condition === "Favourable" ? "●" : condition === "Mixed" ? "◐" : "◌"
    readonly property string countdown: viewing ? skyState.countdown(viewing.start.time) : ""
    readonly property var nightOutlook: skyState.nightOutlook
    readonly property string idleStatus: (skyState.fixture ? qsTr("Sample · ") : "") + nightOutlook.label
    implicitWidth: vertical ? barSize : label.implicitWidth + Style.space(14)
    implicitHeight: vertical && (root.opportunity || root.station) && !skyState.snapshotStale ? Style.space(47) : barSize

    function openFallback() { skyState.reload(); popup.open() }
    function open() {
        if (skyState.fixture) {
            openFallback()
            return
        }
        popup.close()
        if (!launcher.running) launcher.running = true
    }
    function close() { popup.close() }
    function closeForPopoutSwitch() { popup.closeForPopoutSwitch() }

    SkyState { id: skyState }
    Process {
        id: launcher
        command: ["/usr/bin/bash", skyState.runtime + "/launch-observatory"]
        onExited: function(code) {
            if (code !== 0) root.openFallback()
        }
    }
    ShellIpc {
        target: "io.github.shaggyrs6-netizen.omanova"
        function compact(): bool {
            root.openFallback()
            return root.opened
        }
    }
    Ui.WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        Accessible.role: Accessible.Button
        Accessible.name: label.text
        Accessible.description: tooltipText
        Accessible.onPressAction: root.open()
        labelVisible: false
        hasVisualContent: true
        tooltipText: (root.opportunity ? "OMANOVA · " + root.opportunity.name + " · " + root.opportunity.assessment + " · " + root.opportunity.reason : (skyState.snapshotStale ? "OMANOVA · Data stale. Refresh or check the worker."
            : root.viewing ? ("OMANOVA · " + (root.station.source_id === 25544 ? "ISS" : "Tiangong") + " · " + (root.condition === "Favourable" ? "Favourable" : root.condition === "Mixed" ? "Mixed" : root.condition === "Poor" ? "Poor visibility" : "Weather uncertain"))
            : "OMANOVA · " + root.idleStatus + " · " + root.nightOutlook.detail)) + root.pauseDetail + " · Click for Observatory · Middle-click for compact panel"
        onPressed: function(mouseButton) {
            if (mouseButton === Qt.LeftButton) root.open()
            else if (mouseButton === Qt.MiddleButton)
                root.opened ? root.close() : root.openFallback()
        }

        Text {
            id: label
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: root.opportunity ? (root.vertical ? root.opportunity.kind + "\n" : "●  ")
                    + (root.vertical ? "" : root.opportunity.name.slice(0, 22) + " ") + skyState.countdown(root.opportunity.start)
                : root.viewing
                ? (root.vertical ? (root.station.name === "ISS" ? "ISS" : "CSS") + "\n" + root.countdown
                        + (root.condition === "Poor" ? "\nPoor" : "")
                   : root.glyph + "  " + root.station.name + " " + root.countdown
                        + (root.condition === "Poor" ? " · Poor visibility" : ""))
                : root.vertical ? root.nightOutlook.shortLabel : root.glyph + "  " + root.idleStatus
            horizontalAlignment: Text.AlignHCenter
            color: root.bar ? root.bar.barForeground : Commons.Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
        }
    }

    Ui.Panel {
        id: popup
        moduleName: root.moduleName
        manageIpc: false
        Ui.KeyboardPanel {
            id: card
            anchorItem: button
            bar: root.bar
            owner: root
            open: popup.opened && root.bar !== null
            focusTarget: loadedContent
            contentWidth: fittedContentWidth(Style.space(610))
            contentHeight: fittedContentHeight(Style.space(440), Style.space(440))
            content: Ui.PanelKeyCatcher {
                onCloseRequested: root.close()
                SkyPanel {
                    anchors.fill: parent
                    sky: skyState
                }
            }
        }
    }
}
