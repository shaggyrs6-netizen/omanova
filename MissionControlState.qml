import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    readonly property string helper: Quickshell.env("OMANOVA_WALLPAPER_HELPER")
    readonly property string setup: Quickshell.env("OMANOVA_WALLPAPER_SETUP")
    property bool configured: Quickshell.env("OMANOVA_WALLPAPER_READY") === "1"
    readonly property bool needsUpgrade: configured && state.available === true && state.style === undefined
    readonly property bool canSetup: setup.length > 0 && (!configured || (needsUpgrade && state.running === false))
    readonly property bool busy: runner.running || settling
    property bool settling: false
    property var state: ({message: configured ? qsTr("Checking wallpaper…") :
                                      canSetup ? qsTr("Setup required · Wallpaper off") : qsTr("Optional Mission Control component is unavailable.")})
    property string error: ""
    property string action: "status"

    property var powerArguments: []

    function setPower(key, rate) {
        if (busy || !configured || !["frameRate", "batteryRate", "style", "density", "palette", "direction", "overlay", "lines", "events", "atmosphere", "display", "custom"].includes(key)) return
        powerArguments = [key, String(rate)]
        request("power")
    }

    function request(name) {
        if ((name === "setup" ? !canSetup : !configured) || runner.running ||
                (settling && name !== "status") ||
                !["status", "start", "normal", "login-on", "login-off", "setup", "power"].includes(name))
            return false
        action = name
        if (name !== "status") error = ""
        runner.running = true
        return true
    }

    property Process worker: Process {
        id: runner
        command: root.action === "setup" ? [root.setup] : root.action.startsWith("login-") ?
                     [root.helper, "startup", root.action.slice(6)] : root.action === "power" ?
                     [root.helper, "power"].concat(root.powerArguments) : [root.helper, root.action]
        environment: ({
            XDG_RUNTIME_DIR: Quickshell.env("OMANOVA_WALLPAPER_RUNTIME"),
            XDG_CONFIG_HOME: Quickshell.env("OMANOVA_WALLPAPER_CONFIG")
        })
        stdout: StdioCollector { id: output }
        onExited: function(code) {
            let value = null
            try { value = JSON.parse(output.text) } catch (_) {}
            if (root.action === "status") {
                root.state = code === 0 && value ? value : {message: qsTr("Wallpaper status unavailable.")}
                root.settling = false
            } else {
                if (root.action === "setup") {
                    if (code === 0 && value?.installed) root.configured = true
                    else {
                        root.error = value?.error || qsTr("Mission Control setup could not finish.")
                        return
                    }
                }
                root.settling = true
                if (code !== 0 || value?.error)
                    root.error = value?.error || qsTr("Wallpaper change could not be verified. If needed, use Restore desktop in the Mission Control window.")
                Qt.callLater(root.request, "status")
            }
        }
    }
}
