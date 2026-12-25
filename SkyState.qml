import "./qml/Omanova/Tonight.js" as Tonight
import QtQuick
import Quickshell
import Quickshell.Io
import "./qml/Omanova/Equipment.js" as Equipment

QtObject {
    id: root
    readonly property string overridePath: Quickshell.env("OMASKY_STATE")
    readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")
    readonly property string directory: overridePath || (dataHome + "/omasky")
    readonly property string runtime: Quickshell.env("OMASKY_RUNTIME") || (directory + "/runtime")
    property bool applyEquipmentProfile:false
    property var equipmentBase: null
    property var equipmentFraming: null
    property bool equipmentBaseInvalid: false
    property bool equipmentFramingInvalid: false
    readonly property var equipmentProfile: Equipment.withFraming(equipmentBase, equipmentFraming)
    readonly property bool equipmentInvalid: equipmentBaseInvalid || equipmentFramingInvalid ||
        (!!equipmentProfile && !Equipment.validProfile(equipmentProfile))
    readonly property string equipmentState: Quickshell.env("OMANOVA_EQUIPMENT_STATE")
    readonly property string equipmentDirectory: equipmentState || dataHome+"/omanova-equipment"
    property FileView equipmentFile: FileView {
        path: root.equipmentDirectory + "/profile.json"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {root.equipmentBase=JSON.parse(text());root.equipmentBaseInvalid=false}
            catch(e) {root.equipmentBaseInvalid=true}
        }
        onLoadFailed: {root.equipmentBase=null;root.equipmentBaseInvalid=false}
    }
    property FileView framingFile: FileView {
        path: root.equipmentDirectory + "/framing.json"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {root.equipmentFraming=JSON.parse(text());root.equipmentFramingInvalid=false}
            catch(e) {root.equipmentFramingInvalid=true}
        }
        onLoadFailed: {root.equipmentFraming=null;root.equipmentFramingInvalid=false}
    }
    readonly property string equipmentRuntime: Quickshell.env("OMANOVA_EQUIPMENT_RUNTIME")
    readonly property bool changingSetup: setupWriter.running
    property string setupError: ""
    property string setupPayload: ""

    function selectEquipmentSetup(name) {
        if (!equipmentState || !equipmentRuntime || equipmentInvalid || changingSetup)
            return false
        setupError = ""
        setupPayload = JSON.stringify({name: name}) + "\n"
        setupWriter.stdinEnabled = true
        setupWriter.running = true
        return true
    }

    property Process setupProcess: Process {
        id: setupWriter
        command: [root.equipmentRuntime + "/.venv/bin/python",
                  root.equipmentRuntime + "/observatory/equipment/equipment.py",
                  "--state", root.equipmentState, "select_setup"]
        environment: ({"OPENBLAS_NUM_THREADS": "1"})
        onStarted: { write(root.setupPayload); stdinEnabled = false }
        onExited: function(code) {
            root.equipmentFile.reload()
            root.framingFile.reload()
            if (code !== 0) root.setupError = "Could not switch observing setup. Try again."
        }
    }

    function equipmentMatches(row){return !equipmentInvalid&&Equipment.evaluate(row,equipmentProfile)}
    property var planning: null
    readonly property bool plannerStale: !planning || snapshotStale || planning.location_id !== data?.place?.id ||
        (!fixture && (!Number.isFinite(Date.parse(planning.generated)) || now - Date.parse(planning.generated) > 180000 || now < Date.parse(planning.generated)))
    readonly property var nightOutlook: Tonight.nightOutlook(data,
        plannerStale ? null : planning.night, now, snapshotStale)
    function assessPlanned(row) {
        let result = Object.assign({}, row)
        if (plannerStale || (row.valid_until && now > Date.parse(row.valid_until))) {
            result.visibility = "stale"; result.assessment = "Data stale"; result.recommended = false
        }
        if (row.conditions.fetched && (!Number.isFinite(Date.parse(row.conditions.fetched)) || now < Date.parse(row.conditions.fetched) || now - Date.parse(row.conditions.fetched) >= 21600000)) {
            result.conditions = { label: "Uncertain", reason: "Forecast expired", hours: [] }
            result.assessment = result.visibility === "possible" ? "Potential viewing · weather uncertain" : result.assessment
            result.recommended = false
        }
        return result
    }
    readonly property var plannedEvents: (planning?.events || []).filter(row => Date.parse(row.end) > now).map(row => assessPlanned(row))
    readonly property var nextOpportunity: plannerStale ? null : plannedEvents.filter(row => row.recommended && (!applyEquipmentProfile||equipmentMatches(row)) &&
        (data?.settings?.observing?.interests || []).includes(row.kind)).sort((a,b) => b.score-a.score || Date.parse(a.start)-Date.parse(b.start))[0] || null
    property FileView plannerFile: FileView {
        path: root.directory + "/planner.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { const value = JSON.parse(text()); if (Array.isArray(value.events)) root.planning = value } catch(e) {} }
    }
    property var data: null
    property string message: ""
    property double wallTime: Date.now()
    readonly property bool fixture: data ? data.demo === true : Quickshell.env("OMASKY_FIXTURE") === "1"
    readonly property double now: data && fixture ? Date.parse(data.generated) : wallTime
    readonly property var events: data ? data.events.filter(event => Date.parse(event.end) > now) : []
    readonly property var candidate: data ? data.candidates.find(item => Date.parse(item.end) > now) : null
    readonly property var featured: candidate ? events.find(event => event.id === candidate.id) : null
    readonly property bool useMiles: data?.settings?.distance_unit === "mi"
    readonly property bool snapshotStale: !fixture && !!data &&
        (!Number.isFinite(Date.parse(data.generated)) || now - Date.parse(data.generated) > 180000 || now < Date.parse(data.generated))
    readonly property string orbitalStatus: fixture ? "" : Tonight.orbitStatus(data, now)
    readonly property string runtimeStatus: Tonight.runtimeStatus(data, now, fixture)
    property var installedRuntime: null
    readonly property var runningRuntime: data?.runtime || null
    readonly property bool runtimeMismatch: Tonight.sameBuild(installedRuntime, runningRuntime) === false
    property string runtimeHelp: ""
    property string pendingInput: ""

    function feedStatus(weather) {
        return Tonight.downloadStatus(data, now, snapshotStale, weather,
            stamp => Qt.formatDateTime(new Date(stamp), "ddd HH:mm"))
    }
    readonly property var orbitHealth: feedStatus(false)
    readonly property var weatherHealth: feedStatus(true)

    function supports(command) {
        return root.runtimeHelp.split(/[\s,{}]+/).includes(command)
    }

    function formatDistance(km, digits) {
        if (!Number.isFinite(km)) return "—"
        const distance = root.useMiles ? km / 1.609344 : km
        return distance.toLocaleString(Qt.locale(), 'f', digits) + (root.useMiles ? " mi" : " km")
    }

    function bestWindow(event) {
        if (!event || root.snapshotStale || event.confidence === "Stale orbit") return null
        const window = candidate && candidate.id === event.id
            ? event.windows.find(item => item.start.time === candidate.start)
            : event.windows.find(item => Date.parse(item.end.time) > now)
        if (!window) return null
        const conditions = window.conditions
        if (conditions.fetched && now - Date.parse(conditions.fetched) >= 21600000)
            return Object.assign({}, window, {
                conditions: { label: "Uncertain", reason: "Forecast expired", hours: [] }
            })
        return window
    }

    readonly property var nextIss: Tonight.nextIss(events, now, snapshotStale, data?.settings?.observing, !nextOpportunity && !featured)

    function countdown(when) {
        const minutes = Math.max(0, Math.ceil((Date.parse(when) - now) / 60000))
        if (!minutes) return "now"
        if (minutes < 60) return minutes + "m"
        if (minutes >= 2880) return Math.floor(minutes / 1440) + "d"
        return Math.floor(minutes / 60) + "h " + (minutes % 60) + "m"
    }

    function reload() { snapshot.reload() }

    function run(args, input) {
        if (worker.running) return
        if (["distance-unit", "launches", "aurora", "save-stdin", "temporary-stdin"].includes(args[0]) &&
                !root.supports(args[0])) {
            root.message = "Update the OMANOVA runtime before changing this setting."
            return
        }
        message = "Updating…"
        root.pendingInput = input === undefined ? "" : JSON.stringify(input) + "\n"
        worker.command = [runtime + "/.venv/bin/python", runtime + "/worker.py", "--state", directory]
            .concat(fixture ? ["--fixture"] : [], args)
        worker.running = true
    }

    property Process capabilityProbe: Process {
        running: true
        command: [root.runtime + "/.venv/bin/python", root.runtime + "/worker.py", "--help"]
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        stdout: StdioCollector { id: helpOutput }
        onExited: function(code) {
            root.runtimeHelp = code === 0 ? helpOutput.text : ""
            if(root.supports("runtime-info")) identityProbe.running=true
        }
    }

    function refreshRuntimeStatus() {
        root.reload()
        if(!capabilityProbe.running) capabilityProbe.running=true
    }
    property Process identityProbe: Process {
        command: [root.runtime+"/.venv/bin/python", root.runtime+"/worker.py", "runtime-info"]
        environment: ({"OPENBLAS_NUM_THREADS":"1"})
        stdout: StdioCollector {id: identityOutput}
        onExited: function(code) {
            try {root.installedRuntime=code===0?JSON.parse(identityOutput.text):null}
            catch(e){root.installedRuntime=null}
        }
    }
    property FileView snapshotFile: FileView {
        id: snapshot
        path: root.directory + "/snapshot.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (parsed && parsed.schema_version === 1 && Array.isArray(parsed.events) &&
                    Array.isArray(parsed.candidates) && parsed.settings) {
                    root.wallTime = Date.now()
                    root.data = parsed
                }
            } catch (error) {
                // Keep the last valid snapshot.
            }
        }
    }
    property Timer clock: Timer {
        running: true
        repeat: true
        interval: 15000
        onTriggered: {
            root.wallTime = Date.now()
            if (!root.data) root.reload()
            if (!root.planning) plannerFile.reload()
        }
    }
    property Process planningRefresh: Process {
        command: [root.runtime + "/.venv/bin/python", root.runtime + "/planner.py", "--state", root.directory].concat(root.fixture ? ["--fixture"] : [])
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        onExited: plannerFile.reload()
    }
    property Process settingsWorker: Process {
        id: worker
        stdinEnabled: true
        onStarted: {
            if (root.pendingInput) {
                write(root.pendingInput)
                root.pendingInput = ""
            }
        }
        environment: ({ "OPENBLAS_NUM_THREADS": "1" })
        stderr: StdioCollector { id: diagnostic }
        onExited: function(code) {
            root.message = code === 0 ? "Updated" : (diagnostic.text.trim().slice(0, 220) || "OMANOVA worker failed")
            root.reload()
            if (code === 0 && root.supports("preferences-stdin") && !planningRefresh.running) planningRefresh.running = true
        }
        onRunningChanged: {
            if (!running) Qt.callLater(() => {
                if (!running && root.message === "Updating…")
                    root.message = "Worker could not start. Check the local Python environment."
                if (!running) root.pendingInput = ""
            })
        }
    }
}
