pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
    readonly property var content: {
        try {
            return JSON.parse(file.text())
        } catch (error) {
            return null
        }
    }
    readonly property FileView file: FileView {
        path: Qt.resolvedUrl("phone-photo-guide.json").toString()
        blockLoading: true
    }

    function keyFor(kind, name, solar) {
        if (solar || name === "Sun" || (kind === "eclipse" && /\bsolar\b/i.test(name))) return "solar"
        const key = content?.aliases?.[kind] || kind
        return content?.targets?.[key] ? key : ""
    }
}
