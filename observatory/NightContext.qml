import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    required property var skyModel
    property var selection: ({source: "active", night: ""})
    property var dataSet: null
    property string error: ""
    property string pending: ""
    property int serial: 0
    property int sentSerial: -1
    property int tripRevision: 0
    readonly property string source: selection.source
    readonly property string requestedNight: selection.night
    readonly property string inputKey: JSON.stringify([source, requestedNight, skyModel.data?.place?.id,
                                                       skyModel.data?.settings?.weather === true, source === "active" ? 0 : tripRevision])
    readonly property bool current: !!dataSet &&
        skyModel.now >= Date.parse(dataSet.generated) && skyModel.now - Date.parse(dataSet.generated) < 1800000
    readonly property string contextKey: current
        ? JSON.stringify([source, dataSet.night, dataSet.location_id, dataSet.placeName, dataSet.zone,
                           source === "active" ? 0 : tripRevision]) : ""
    readonly property bool weatherCurrent: current && skyModel.data?.settings?.weather === true &&
        skyModel.now >= Date.parse(dataSet.weatherFetched) && skyModel.now - Date.parse(dataSet.weatherFetched) < 21600000

    function select(source, night) {
        if (!["active", "trip-home", "trip-destination"].includes(source)) return false
        if (night && (!/^\d{4}-\d{2}-\d{2}$/.test(night) ||
            !Number.isFinite(Date.parse(night + "T12:00:00Z")) ||
            new Date(night + "T12:00:00Z").toISOString().slice(0, 10) !== night ||
            night < "2000-01-01" || night > "2050-12-31")) return false
        if (source !== root.source || night !== requestedNight) selection = {source, night}
        else refresh()
        return true
    }
    function refresh() {
        if (job.running || !skyModel.data || (source === "active" && !skyModel.data.place)) return
        error = ""
        sentSerial = serial
        pending = JSON.stringify(selection) + "\n"
        job.stdinEnabled = true
        job.running = true
    }
    readonly property string currentTime: {
        if (!current) return ""
        const local = new Date(skyModel.now + dataSet.nowOffset*60000)
        return local.toISOString().slice(11,16) + " " + dataSet.nowZone
    }
    function clock(value) {
        const instant = Date.parse(value)
        if (!current || !Number.isFinite(instant)) return "—"
        const hours = dataSet.hours
        const hour = hours.find(row => Date.parse(row.time) <= instant && instant < Date.parse(row.time) + 3600000) ?? hours[0]
        if (!hour) return "—"
        const local = new Date(instant + hour.utcOffsetMinutes * 60000)
        return String(local.getUTCHours()).padStart(2, "0") + ":" +
            String(local.getUTCMinutes()).padStart(2, "0")
    }

    onInputKeyChanged: { serial++; dataSet = null; error = ""; refresh() }
    Component.onCompleted: refresh()
    property Process job: Process {
        command: [root.skyModel.runtime + "/.venv/bin/python", root.skyModel.runtime + "/observatory/night_context.py",
                  "--state", root.skyModel.directory, "--selection"]
        environment: ({"OPENBLAS_NUM_THREADS": "1"})
        stdinEnabled: true
        onStarted: { write(root.pending); stdinEnabled = false }
        stdout: StdioCollector { id: output }
        onExited: code => {
            if (root.sentSerial !== root.serial) { Qt.callLater(root.refresh); return }
            if (code === 0) {
                try {
                    if (!root.skyModel.fixture) root.skyModel.wallTime = Date.now()
                    root.dataSet = JSON.parse(output.text)
                    return
                } catch (error) {}
            }
            root.dataSet = null
            root.error = qsTr("Night details unavailable. Check the selected location and local astronomy data.")
        }
    }
    property FileView tripFile: FileView {
        path: Quickshell.env("OMANOVA_TRIP_STATE") ? Quickshell.env("OMANOVA_TRIP_STATE") + "/trip.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: { root.tripRevision++; reload() }
    }
    property Timer timer: Timer { interval: 300000; repeat: true; running: true; onTriggered: root.refresh() }
}
