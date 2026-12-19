.pragma library
// Illustrative starting points. These are editable trials, never device commands.
var modes = [
    ["Deep sky",30,800,5.6,60,"deep-sky","Check the core for clipping. Shorten the exposure first if the centre loses detail.","Align on stars and stack the sharp frames. For Orion, take a second, shorter sequence for the core."],
    ["Moon",1/250,100,8,40,"moon","Start on the illuminated limb. Use a short exposure and keep bright craters below clipping.","Align on the lunar surface and combine sharp frames. Check the edges for motion."],
    ["Planets",1/125,400,8,300,"planet","Use high magnification and focus on a visible edge. Start with a short exposure to freeze turbulence.","Capture a burst or video if available. Keep the best frames and align on the planet."],
    ["Milky Way",10,3200,2.8,20,"stars","Use a wide lens. Check corners at full size and shorten the shot if stars stretch.","Align the sky separately from a stationary foreground."],
    ["ISS & satellites",2,800,4,25,"station","For a trail, fix the camera on a tripod and frame the predicted path. Begin before the pass.","Minimise gaps between frames. Stack with a lighten blend to join trails."],
    ["Meteor showers",10,1600,2.8,120,"meteor","Use a wide lens away from the radiant. Keep the gaps short and keep shooting.","Select frames containing meteors. Align the stars before combining the trails."],
    ["Star trails",20,400,4,120,"stars","Keep tracking off. Frame the celestial pole and take a continuous sequence.","Use a lighten blend without star alignment. Check for gaps and hot pixels."],
    ["Aurora",2,1600,2.8,30,"aurora","Shorten the exposure for fast curtains. Check the green channel for clipping.","Choose individual frames or build a time lapse. Averaging can blur moving structures."],
    ["Rocket launches",1/500,400,5.6,60,"","For a bright plume start short, then check the highlights. Use a wider view if the path is uncertain.","Choose individual frames from the burst. Launch time alone cannot confirm local visibility."],
    ["Twilight",1/60,100,8,5,"","Meter for the bright sky away from the Sun. Bracket as the light changes.","Compare the bracketed exposures and preserve detail in both sky and foreground."]
]
var devices = ["Camera","iPhone","Google Pixel","Samsung Galaxy","Other Android"]
var mounts = ["Equatorial tracking","Fixed tripod","Alt-az tracking"]
var shutter = [1/2000,1/1000,1/500,1/250,1/125,1/60,1/30,1/15,1/8,1/4,1/2,1,2,3,4,5,8,10,15,20,30,45,60,90,120,180,300]
var iso = [50,100,200,400,800,1600,3200,6400,12800]
var stops = [1.4,1.8,2,2.8,3.5,4,5.6,6.3,8,11,16]
function scale(kit) {
    return 206265 * kit.w / (kit.pixels * kit.f)
}
function limit(kit,dec) {
    return 2*scale(kit)/(15.041*Math.max(.01,Math.cos(dec*Math.PI/180)))
}
function defaults(mode, mount, kit, target) {
    const m=modes[mode]
    let seconds=m[1]
    if(mode===0){
        if(target.id==="M42")seconds=10
        if(mount===2)seconds=Math.min(seconds,8)
        if(mount===1 && !kit.pixels)seconds=1/4
        if(mount===1 && kit.pixels)seconds=shutter.filter(x=>x<=Math.min(seconds,limit(kit,target.dec))).pop() || shutter[0]
    }
    return {mode,mount,seconds,iso:m[2],stop:kit.stop||m[3],count:m[4],gap:mode===2||mode===8?0:1}
}
function seconds(v){
    if(v<1)return "1/"+Math.round(1/v)+" s"
    return v+" s"
}
function duration(v) {
    if(v<1)return Number(v.toFixed(3))+" s"
    v=Math.round(v)
    const h=Math.floor(v/3600),m=Math.floor(v%3600/60),s=v%60
    return [h?h+"h":"",m?m+"m":"",s?s+"s":""].filter(Boolean).join(" ")
}
function elapsed(p) {return p.count*p.seconds + Math.max(0,p.count-1)*p.gap}
function progress(p,seconds) {
    const cycle=p.seconds+p.gap
    const n=Math.min(p.count,Math.floor((seconds+p.gap+1e-8)/cycle))
    return {frames:n, complete:n===p.count, gap:n<p.count && seconds<cycle*n,
            left:Math.max(0,elapsed(p)-seconds)}
}
function recipeWarning(p,kit,target,span) {
    if(p.mode!==0)return "Technique guide · no event or visibility prediction for this subject."
    if(elapsed(p)>span)return "Sequence exceeds this window. Reduce frames or shorten exposures."
    if(p.mount===1 && !kit.pixels)return "Pixel resolution missing. Add a camera profile for a drift estimate."
    if(p.mount===1 && p.seconds>limit(kit,target.dec))return "Star drift may exceed two pixels. Shorten your test exposure."
    if(p.mount===2)return "Check field rotation at the edges. Short exposures can help."
    return "Check focus and inspect the histogram before committing to the sequence."
}
