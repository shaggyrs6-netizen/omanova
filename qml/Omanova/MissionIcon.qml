import QtQuick
import "IconPaths.js" as Icons

// Keep the layout box independent of the artwork, including in a collapsed rail.
Item {
    id: icon
    required property string name
    required property color color
    property int size: 22
    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    Image {
        anchors.centerIn: parent
        width: icon.size
        height: icon.size
        sourceSize: Qt.size(icon.size * 2, icon.size * 2)
        // Use the same SVG loader as the logo. Keep the theme colour and
        // fall back to a star for unknown names, leaving blank spacers empty.
        source: {
            if (!icon.name) return ""
            const path = Object.prototype.hasOwnProperty.call(Icons.paths, icon.name)
                       ? Icons.paths[icon.name] : Icons.paths.star
            const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 960 960">'
                      + '<path fill="' + icon.color + '" d="' + path + '"/></svg>'
            return "data:image/svg+xml," + encodeURIComponent(svg)
        }
    }
}
