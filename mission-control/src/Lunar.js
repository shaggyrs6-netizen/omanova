// North-up surface stays fixed. The projected terminator moves, never the texture.
function paint(ctx, image, x, y, r, fraction, waxing, mode) {
    const f = Math.max(0, Math.min(1, fraction))
    const side = waxing ? 1 : -1
    const red = mode === "red"
    const small = r < 17
    ctx.save()
    ctx.beginPath()
    ctx.arc(x, y, r, 0, Math.PI * 2)
    ctx.clip()
    ctx.fillStyle = red ? "#be3c32" : "#dde3ea"
    ctx.fillRect(x-r, y-r, 2*r, 2*r)
    if (image) {
        // The 730px NASA frame has a black margin around the 690px disk.
        ctx.globalAlpha = small ? .58 : 1
        ctx.drawImage(image, 22, 22, 686, 686, x-r, y-r, 2*r, 2*r)
        ctx.globalAlpha = 1
    }
    if (red || mode === "dim") {
        ctx.fillStyle = red ? "#c0950000" : "#830b1220"
        ctx.fillRect(x-r,y-r,2*r,2*r)
    }
    if (f < 1) {
        // Trace the unlit part using the same fractional width on each chord.
        // A few translucent contours soften the edge on the larger disks.
        const layers = small || f === 0 ? 1 : 7
        const spread = Math.min(.045, f, 1-f)
        const steps = Math.max(30, Math.ceil(r))
        ctx.fillStyle = red ? "#150303" : "#061020"
        ctx.globalAlpha = 1-Math.pow(small ? .04 : .115, 1/layers)
        for (let layer=0; layer<layers; ++layer) {
            const edge = 1-2*f + spread*((layer+.5)*2/layers-1)
            ctx.beginPath()
            ctx.moveTo(x-side*(r+1),y-r)
            for (let j=0; j<=steps; ++j) {
                const a = j*Math.PI/steps
                ctx.lineTo(x+side*r*edge*Math.sin(a), y-r*Math.cos(a))
            }
            ctx.lineTo(x-side*(r+1),y+r)
            ctx.closePath()
            ctx.fill()
        }
    }
    ctx.restore()
    ctx.beginPath()
    ctx.arc(x,y,r,0,Math.PI*2)
    ctx.strokeStyle = red ? "#887c2929" : small ? "#806b809c" : "#465a7391"
    ctx.lineWidth = small ? .65 : 1
    ctx.stroke()
}
