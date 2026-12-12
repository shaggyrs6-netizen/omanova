.pragma library

function delta(az, center) {
    return ((az - center + 540) % 360) - 180
}

function at(path, ms) {
    if (!path.length || ms < Date.parse(path[0].time)) return null
    const index = path.findIndex(p=>Date.parse(p.time)>=ms)
    if (index<0) return null
    if (index===0) return path[0]
    const a=path[index-1], b=path[index]
    const part=(ms-Date.parse(a.time))/(Date.parse(b.time)-Date.parse(a.time))
    return {az:(a.az+delta(b.az,a.az)*part+360)%360, el:a.el+(b.el-a.el)*part}
}

function bearing(degrees) {
    return ["N","NNE","NE","ENE","E","ESE","SE","SSE","S","SSW","SW","WSW","W","WNW","NW","NNW"][Math.round(degrees/22.5+16)%16]
}
