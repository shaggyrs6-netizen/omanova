import QtQuick
import Quickshell.Io

Item {
    id: feed
    required property var watch
    property string requested:""
    property string error:""
    property string input:""
    readonly property var night:watch.context
    readonly property var sky:watch.skyModel
    readonly property string siteKey:watch.live&&night.current?night.contextKey:""
    readonly property string key:siteKey?JSON.stringify([siteKey,night.tripRevision,sky.snapshotStale,
        sky.data?.orbit_fetched,sky.data?.weather_fetched,sky.data?.settings?.weather,
        sky.data?.settings?.online,night.dataSet.weatherFetched]):""
    readonly property bool needed:watch.visible||watch.showDesk||watch.alerts.length>0
    readonly property bool busy:job.running
    onSiteKeyChanged:if(watch.live){
        watch.alerts=[];watch.sent=[];watch.pinned=[];watch.mode=0;watch.filter=0
        watch.resetData()
        watch.restoreId=0;watch.restoreAt=0;watch.realTime=false;watch.following=false
    }
    onKeyChanged:if(watch.live){watch.resetData();error="";Qt.callLater(refresh)}
    onNeededChanged:if(needed&&watch.live)Qt.callLater(refresh)
    Component.onCompleted:if(watch.live)Qt.callLater(refresh)
    function refresh(){
        if(!key||!needed||busy)return
        requested=key
        error=""
        input=JSON.stringify({source:night.source,night:night.dataSet.night,stale:sky.snapshotStale})+"\n"
        job.stdinEnabled=true
        job.running=true
    }
    Timer {interval:600000;repeat:true;running:feed.watch.live&&feed.needed;onTriggered:feed.refresh()}
    Process {
        id:job
        command:feed.watch.live?[feed.sky.runtime+"/.venv/bin/python",feed.sky.runtime+"/observatory/watch/live.py"]:[]
        environment:({"OPENBLAS_NUM_THREADS":"1","PYTHONDONTWRITEBYTECODE":"1"})
        stdout:StdioCollector {id:result}
        onStarted:{write(feed.input);stdinEnabled=false}
        onExited:code=>{
            if(feed.requested!==feed.key){Qt.callLater(feed.refresh);return}
            try {
                if(code!==0)throw Error()
                const d=JSON.parse(result.text)
                if(!d.objects.length){
                    feed.watch.resetData()
                    feed.error=(d.status||"No fresh orbital data for this night")+" · Check Downloads or choose a nearer night."
                }else feed.watch.accept(d)
            }catch(e){
                feed.watch.resetData()
                feed.error="Could not calculate this night. Check location, terrain and orbital downloads, or choose a nearer date."
            }
        }
    }
}
