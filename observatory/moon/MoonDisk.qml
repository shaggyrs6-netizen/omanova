import "../../qml/Omanova" as App
import QtQuick
import "../../mission-control/src/Lunar.js" as Lunar

Canvas {
    id: disk
    readonly property url texture: Qt.resolvedUrl("../../mission-control/assets/lunar-nearside.jpg")
    readonly property string mode: App.Palette.observingMode
    onModeChanged: requestPaint()
    Component.onCompleted: if (visible) loadImage(texture)
    onVisibleChanged: if (visible && !isImageLoaded(texture)) loadImage(texture)
    onImageLoaded: requestPaint()
    property real fraction: 0
    property bool waxing: true
    Accessible.name: "Moon phase, " + (fraction > 0 && fraction < 0.01
        ? "less than 1" : Math.round(fraction * 100)) + " percent illuminated"
    onFractionChanged: requestPaint()
    onWaxingChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const x = width / 2, y = height / 2, r = Math.min(width, height) * 0.445
        if (r < 3) return
        if (mode === "normal" && r>16) {
            const halo=ctx.createRadialGradient(x,y,r*.9,x,y,r*1.12)
            halo.addColorStop(0,"#415c7898");halo.addColorStop(1,"transparent")
            ctx.fillStyle=halo;ctx.fillRect(0,0,width,height)
        }
        Lunar.paint(ctx, isImageLoaded(texture) ? texture : null, x, y, r, fraction, waxing, mode)
    }
}
