import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../qml/Omanova" as App
import "Plan.js" as Plan
import "Exposure.js" as E
Popup {
    id:queue
    required property var studio
    anchors.centerIn:parent;parent:Overlay.overlay
    modal:true;focus:true;padding:20
    width:Math.min(parent.width-12,640);height:Math.min(parent.height-12,558)
    background:Rectangle{radius:12;color:App.Palette.surface;border.color:App.Palette.border}
    readonly property var slots: visible?Plan.sequence(studio.nightData.targets,studio.field,
        [4,6,9,12][lengthChoice.currentIndex],studio.start,studio.end):[]
    function addPlans(){
        const b=studio.book
        const plans=slots.map((w,i)=>{
            const t=studio.nightData.targets[w.index]
            const shot=E.defaults(0,b.shot.mount,studio.kit,t)
            shot.count=Math.min(9999,Math.floor(((w.end-w.start)*300+shot.gap)/(shot.seconds+shot.gap)))
            return Object.assign({},b.make(),{name:t.name,target:t.id,id:Date.now()*10+i,
                status:"Planned",start:w.start,end:w.end,interval:studio.stamp(w.start)+" – "+studio.stamp(w.end),
                minutes:(w.end-w.start)*5,shot,device:0,info:Plan.describe(t.samples,w.start,w.end),
                image:"file://"+studio.dir+"/"+t.id+".jpg",survey:true})
        })
        b.records=plans.concat(b.records)
        b.selected=0
        b.persist()
        close();studio.tab=5;studio.notice="Imaging sequence saved"
    }
    contentItem:ScrollView{
        id:sc;clip:true;contentWidth:availableWidth
        ColumnLayout {
            width:sc.availableWidth;spacing:12
            Caption {text:"Plan multiple targets";font.bold:true;font.pixelSize:24}
            Caption {text:studio.times+" "+studio.zone+"   ·   "+(studio.kit?.name??"");Layout.fillWidth:true;color:App.Palette.accent}
            Caption {text:"Uses the selected start and end, with at least 10 minutes to change targets. Includes tight crops and moonlit options for review. Each target gets its own starting camera settings.";muted:true;Layout.fillWidth:true}
            RowLayout {
                Caption{text:"Time per target";Layout.fillWidth:true}
                StudioChoice {id:lengthChoice;model:["20 min","30 min","45 min","60 min"];currentIndex:1;Accessible.name:"Time per target"}
            }
            Repeater {
                model:queue.slots
                App.MissionPanel {
                    required property var modelData
                    readonly property var target:studio.nightData.targets[modelData.index]
                    readonly property var summary:Plan.describe(target.samples,modelData.start,modelData.end)
                    Layout.fillWidth:true;implicitHeight:74
                    ColumnLayout {
                        anchors.fill:parent;anchors.margins:10
                        Caption {text:studio.stamp(parent.parent.modelData.start)+" – "+studio.stamp(parent.parent.modelData.end)+"   ·   "+parent.parent.target.name;font.bold:true;Layout.fillWidth:true}
                        Caption {text:parent.parent.summary.peak+"° up   ·   Moon "+parent.parent.summary.moon+"° away"+(parent.parent.modelData.tight?"   ·   Tight crop":"");muted:true;Layout.fillWidth:true;font.pixelSize:14}
                    }
                }
            }
            Caption {visible:queue.slots.length===0;text:"No complete block fits. Try a shorter duration or a wider time window.";Layout.fillWidth:true}
            RowLayout{
                App.MissionAction {text:"Back";onClicked:queue.close()}
                App.MissionAction {text:"Save to My Sessions";enabled:queue.slots.length>0;primary:true;onClicked:queue.addPlans()}
            }
        }
    }
}
