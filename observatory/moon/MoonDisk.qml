import "../../qml/Omanova" as App
import QtQuick

Canvas {
    id: disk
        Connections { target: App.Palette; function onResolvedChanged() { disk.requestPaint() } function onFollowChanged() { disk.requestPaint() } }
    property real fraction: 0
    property bool waxing: true
    Accessible.name: "Moon phase diagram, " + (fraction > 0 && fraction < 0.01
        ? "less than 1" : Math.round(fraction * 100)) + " percent illuminated"
    onFractionChanged: requestPaint()
    onWaxingChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const x = width / 2, y = height / 2, r = Math.min(width, height) * 0.42
        if (r < 3) return
        if (!App.Palette.themed && r>16) {
            const halo=ctx.createRadialGradient(x,y,r*.9,x,y,r*1.19)
            halo.addColorStop(0,"#4676a4");halo.addColorStop(1,"transparent")
            ctx.fillStyle=halo;ctx.fillRect(0,0,width,height)
        }
        ctx.beginPath()
        ctx.arc(x, y, r, 0, Math.PI * 2)
        ctx.fillStyle = App.Palette.themed ? App.Palette.field : "#172840"
        ctx.strokeStyle = App.Palette.muted
        ctx.lineWidth = 1.5
        ctx.fill()
        ctx.stroke()

        // Stylised surface shading keeps the disk readable near new Moon.
        function surface(fill) {
            ctx.fillStyle = fill
            if(r>20){
                ctx.save()
                for(let i=0;i<145;i++){
                    const d=r*.9*Math.sqrt((i+.5)/145)
                    const px=x+Math.sin(i*2.4)*d,py=y+Math.cos(i*2.4)*d
                    const cr=r*(.008+.004*(i%7))
                    ctx.globalAlpha=.10;ctx.fillStyle=App.Palette.ink
                    ctx.beginPath();ctx.arc(px,py+cr*.2,cr,0,Math.PI*2);ctx.fill()
                    ctx.globalAlpha=.18;ctx.fillStyle=App.Palette.field
                    ctx.beginPath();ctx.arc(px,py,cr,0,Math.PI*2);ctx.fill()
                }
                ctx.restore()
            }
            for (const [dx, dy, size] of [[-0.32, -0.27, 0.22], [0.13, -0.4, 0.12],
                    [0.36, -0.05, 0.18], [-0.19, 0.23, 0.16], [0.2, 0.42, 0.11],
                    [-0.4, 0.42, 0.07]]) {
                ctx.beginPath()
                ctx.arc(x + dx * r, y + dy * r, size * r, 0, Math.PI * 2)
                ctx.fill()
            }
        }
        surface(App.Palette.themed ? App.Palette.surface : "#21344f")
        const side = waxing ? 1 : -1
        const terminator = 1 - 2 * Math.max(0, Math.min(1, fraction))
        ctx.beginPath()
        for (let i = 0; i <= 120; i++) {
            const vertical = (i / 60 - 1) * r
            const horizontal = Math.sqrt(Math.max(0, r * r - vertical * vertical))
            const edge = x + side * horizontal
            if (i === 0) ctx.moveTo(edge, y + vertical)
            else ctx.lineTo(edge, y + vertical)
        }
        for (let i = 120; i >= 0; i--) {
            const vertical = (i / 60 - 1) * r
            const horizontal = Math.sqrt(Math.max(0, r * r - vertical * vertical))
            ctx.lineTo(x + side * terminator * horizontal, y + vertical)
        }
        ctx.closePath()
        const light = ctx.createRadialGradient(x - r * 0.2, y - r * 0.25, r * 0.1, x, y, r)
        light.addColorStop(0, App.Palette.ink)
        light.addColorStop(1, App.Palette.muted)
        ctx.fillStyle = light
        ctx.fill()
        ctx.save()
        ctx.clip()
        surface(App.Palette.muted)
        ctx.restore()
    }
}
