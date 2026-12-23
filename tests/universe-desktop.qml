import QtQuick
import QtQuick.Controls
import Quickshell
import "../observatory/universe" as Universe

ShellRoot {
    FloatingWindow {
        id:win
        visible:true
        implicitWidth:1340
        implicitHeight:900
        Universe.UniversePage { id:page; anchors.fill:parent; live:true }
        function button(item,name) {
            if(item instanceof Button && item.Accessible.name===name)return item
            for(const child of item.children){
                const result=button(child,name)
                if(result)return result
            }
            return null
        }
        Timer {
            interval:150;repeat:true;running:true
            property int step:Quickshell.env("TEST_EXISTING")==="1"?1:0
            onTriggered:{
                if(!page.items.length)return
                if(step===0){
                    if(page.log.length || !page.journalReady)return
                    console.log("JOURNAL_OPEN")
                    step++
                }else if(step===1 && page.stats.objects.length===1 && page.badges[0].earned){
                    console.log("FIRST_LIGHT")
                    page.showPatches()
                    step++
                }else if(step===2){
                    const award=win.button(page.Overlay.overlay,"First Light Record your first observation")
                    if(award){step++;award.click()}
                }else if(step===3 && page.notice.startsWith("Saved ")){
                    console.log("EXPORTED")
                    Qt.quit()
                }
            }
        }
    }
}
