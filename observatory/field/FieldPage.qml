import "../../qml/Omanova" as App
import "../trips" as Trips
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
Item {
 id:root
 signal addToNight(string key)
 signal openEquipment()
 property string framingId:""
 property bool canAddToNight:false
 property var skyModel:null
 property var nightContext: null
 property string requestContextKey: ""
 readonly property string sharedKey: nightContext?.contextKey ?? ""
 onSharedKeyChanged: {
  if (!nightContext) return
  dataSet = null
  cachedResult = false
  result = sharedKey ? "" : qsTr("Waiting for the selected night…")
  Qt.callLater(syncNight)
 }
 function syncNight() {
  if (!sharedKey || job.running) return
  source = nightContext.source
  night.text = nightContext.dataSet.night
  request()
 }
 readonly property bool useMiles:skyModel?skyModel.useMiles:Quickshell.env("OMANOVA_DISTANCE_MI")==="1"
 property string section:"sites"
 property string source:"active"
 property var dataSet:null
 property string result:""
 property string pending:""
 property var catalogueRows: []
 property bool bestFirst: true
 property bool includeFaint: false
 // Curated by visual prominence. Integrated magnitude alone is a poor guide for diffuse targets.
 readonly property var easierTargetIds: ["M31", "M42", "M45", "M13", "M4", "M7", "M8", "M22",
    "M34", "M35", "M36", "M37", "M38", "M41", "M44", "M46", "M47", "NGC869", "NGC884"]
 property bool nightOptions: false
 property bool cachedResult: false
 property string detailsId: ""
 property string skylineId: ""
 readonly property bool finderMode: section === "finder"
 readonly property var finderRows: dataSet?.rows ?? catalogueRows
 // Calculation freshness uses wall time. Only sample observing windows use the demonstration clock.
 readonly property double observingTime: skyModel?.fixture && Quickshell.env("OMANOVA_DESIGN_TRIAL")==="1" ? skyModel.now : clock
 readonly property bool pastNight: !!dataSet && Date.parse(dataSet.nightEnd) <= observingTime
 property bool nearby:true
 property bool detailsOpen:false
 property int pageNumber:0
 property bool instrumentsOpen:false
 property bool instrumentsLoaded:false
 function showInstruments() {
  instrumentsLoaded=true
  instrumentsOpen=true
  Qt.callLater(() => {
   if (instrumentsOpen) scroll.contentItem.contentY=instruments.y
  })
 }
 property var instrumentTarget:null
 property string handoffRequest:""
 property string handoffResult:""
 property string handoffTarget:""
 function openStellarium(key) {
  if (handoff.running) return
  handoffTarget=key
  if (Quickshell.env("OMASKY_FIXTURE")==="1") {
   handoffResult="Sample only · would centre Stellarium on "+key+"."
   return
  }
  handoffRequest=JSON.stringify({action:"stellarium",target:key})+"\n"
  handoffResult="Contacting local Stellarium…"
  handoff.stdinEnabled=true
  handoff.running=true
 }
 readonly property int pageSize:12
 function finderMatches(row,query) {
  const term=query.trim().toLowerCase().replace(/’/g,"'").replace(/\s+/g," ")
  if(!term)return true
  const designation=term.match(/^(m|messier|ngc|ic)\s*0*(\d+)$/)
  if(designation) {
   const prefix=designation[1]==="messier"?"M":designation[1].toUpperCase()
   return row.id===prefix+designation[2] || row.name.toUpperCase().includes(prefix+" "+designation[2]+" ·")
  }
  return [row.id,row.name,row.type,row.constellation||"",row.constellationName||""].some(value=>value.toLowerCase().replace(/’/g,"'").includes(term))
 }
 function windowScore(window) {
  const elevation = window.event.look.el / 90
  const seconds = (Date.parse(window.event.end) - Date.parse(window.event.start)) / 1000
  return elevation * ((window.moonFreeSeconds ?? 0) * 2 + seconds)
 }
 function windowFor(row) {
  const windows = row.windows ?? []
  return windows.filter(window => root.pastNight || Date.parse(window.event.end) > root.observingTime)
   .sort((a, b) => root.windowScore(b) - root.windowScore(a))[0] ?? null
 }
 function ranking(row) {
  const windows = row.windows ?? []
  return Math.max(0, ...windows.filter(window =>
   !window.profileExcluded && (root.pastNight || Date.parse(window.event.end) > root.observingTime)).map(root.windowScore))
 }
 readonly property var shownRows: {
  if (!finderMode) return (dataSet?.rows ?? []).filter(row => !nearby || row.distanceKm <= 500)
  const rows = finderRows.filter(row => finderMatches(row, search.text))
  if (search.text.trim() || !bestFirst || !dataSet || old) return rows
  const ranked = rows.map(row => ({row, score: ranking(row),
    easier: row.kind === "landmark" || easierTargetIds.includes(row.id)}))
    .filter(entry => entry.score > 0 && (includeFaint || entry.easier))
  ranked.sort((a, b) => Number(b.easier) - Number(a.easier) ||
    b.score - a.score || a.row.name.localeCompare(b.row.name))
  return ranked.map(entry => entry.row)
 }
 readonly property var pageRows: finderMode ? shownRows.slice(pageNumber * pageSize, (pageNumber + 1) * pageSize) : shownRows
 property double clock:Date.now()
 readonly property string fieldState:Quickshell.env("OMANOVA_FIELD_STATE")
 readonly property string runtime:Quickshell.env("OMANOVA_FIELD_RUNTIME")
 readonly property bool old: !!dataSet && !(
  clock >= Date.parse(dataSet.generated) && clock - Date.parse(dataSet.generated) < 7200000)
 function focusSearch() {
  scroll.contentItem.contentY = 0
  search.forceActiveFocus(Qt.ShortcutFocusReason)
  search.selectAll()
 }
 function acceptResult(value) {
  if (value.source !== source || (finderMode && night.text && value.night !== night.text)) return
  clock = Date.now()
  dataSet = value
  if (value.night) night.text = value.night
  if (pageNumber * pageSize >= shownRows.length) pageNumber = 0
 }
 function request() {
  if (job.running || (nightContext && !sharedKey)) return
  requestContextKey = sharedKey
  const sameNight = dataSet?.source === source && dataSet?.night === night.text
  if (!finderMode || !sameNight) {
   dataSet = null
   pageNumber = 0
   detailsId = skylineId = framingId = ""
  }
  cachedResult = false
  if (finderMode) dataSet = null
  pending = JSON.stringify({source, night: night.text, stream: finderMode}) + "\n"
  result = qsTr("Calculating local viewing windows…")
  job.stdinEnabled = true
  job.running = true
 }
 Component.onCompleted: {
  if (finderMode) catalogueJob.running = true
  if (nightContext) syncNight(); else request()
 }
 Timer { interval: 30000; repeat: true; running: true; onTriggered: root.clock = Date.now() }
 FileView {
  id: file
  path: root.finderMode ? "" : root.fieldState + "/sites.json"
  printErrors: false
  onLoaded: {
   if (root.finderMode) return
   try { root.acceptResult(JSON.parse(text())) }
   catch (error) { root.result = qsTr("Could not read site results.") }
  }
 }
 Process {
  id: catalogueJob
  command: [root.runtime + "/.venv/bin/python", root.runtime + "/observatory/field/field.py", "--state", root.fieldState, "catalogue"]
  environment: ({OPENBLAS_NUM_THREADS: "1"})
  stdout: StdioCollector { id: catalogueOutput }
  onExited: code => {
   if (code !== 0) return
   try { root.catalogueRows = JSON.parse(catalogueOutput.text) }
   catch (error) { root.catalogueRows = [] }
  }
 }
 Process {
  id: job
  command: [root.runtime + "/.venv/bin/python", root.runtime + "/observatory/field/field.py", "--state", root.fieldState]
   .concat(Quickshell.env("OMASKY_FIXTURE") === "1" ? ["--fixture"] : []).concat([root.section])
  environment: ({OPENBLAS_NUM_THREADS: "1"})
  stdinEnabled: true
  onStarted: { write(root.pending); root.pending = ""; stdinEnabled = false }
  stderr: StdioCollector { id: errors }
  stdout: SplitParser {
   onRead: line => {
    if (!root.finderMode || root.requestContextKey !== root.sharedKey) return
    try {
     const response = JSON.parse(line)
     root.acceptResult(response.data)
     root.cachedResult = response.cached
     root.result = response.cached ? qsTr("Saved windows · refreshing locally…") : ""
    } catch (error) { root.result = qsTr("Could not read viewing windows.") }
   }
  }
  onExited: code => {
   if (root.nightContext && root.requestContextKey !== root.sharedKey) {
    Qt.callLater(root.syncNight)
    return
   }
   if (code === 0) {
    if (!root.finderMode) {
     root.result = qsTr("Updated locally.")
     file.reload()
    }
   } else {
    if (root.finderMode) { root.dataSet = null; root.cachedResult = false }
    root.result = errors.text.trim() || qsTr("Local viewing windows unavailable.")
   }
  }
 }
 Process {
  id:handoff
  command:[root.runtime+"/.venv/bin/python",root.runtime+"/observatory/field/instruments.py"]
  onStarted:{write(root.handoffRequest);root.handoffRequest="";stdinEnabled=false}
  stdout:StdioCollector {id:handoffOutput}
  onExited:function(code) {
   try {root.handoffResult=code===0 ? JSON.parse(handoffOutput.text).message : "Stellarium handoff failed."}
   catch (error) {root.handoffResult="Stellarium handoff failed."}
  }
 }
 component Copy:Text {Layout.fillWidth:true;wrapMode:Text.Wrap;textFormat:Text.PlainText;color:App.Palette.ink;font.pixelSize:14}
 component Action:Button {id:b;implicitHeight:40;leftPadding:12;rightPadding:12;enabled:!job.running
  contentItem:Text {text:b.text;textFormat:Text.PlainText;color:b.enabled?App.Palette.ink:App.Palette.muted;font.pixelSize:14;verticalAlignment:Text.AlignVCenter}
  background:Rectangle {radius:6;color:b.hovered?App.Palette.hover:App.Palette.button;border.width:b.visualFocus?3:1;border.color:b.activeFocus?App.Palette.accent:App.Palette.border}
 }
 ScrollView {id:scroll;anchors.fill:parent;clip:true;contentWidth:availableWidth
  ColumnLayout {width:scroll.availableWidth;spacing:14
   App.InstrumentCard {Layout.fillWidth:true;Layout.leftMargin:22;Layout.rightMargin:22;Layout.topMargin:root.finderMode?0:18;spacing:9
    radius:13; border.color:App.Palette.line
    App.PageHeader {visible:!root.finderMode;eyebrow:root.section==="sites"?"PLAN":"SKY";title:root.section==="sites"?"Destination Sites":"Sky Finder"}
    Flow {visible:root.section==="finder";Layout.fillWidth:true;spacing:10
     TextField {
      id: search
      selectionColor: App.Palette.accent; selectedTextColor: App.Palette.background
      onTextChanged: { root.pageNumber = 0; root.detailsId = root.skylineId = root.framingId = "" }
      width:Math.max(100,parent.width-(text.length && parent.width>450 ? 132 : 0));implicitHeight:44;maximumLength:80
      leftPadding:44; font.pixelSize:15
      Text { x:12; anchors.verticalCenter:parent.verticalCenter;text:"search";font.family:"Material Symbols Outlined";font.pixelSize:22;color:App.Palette.accent }
      placeholderText:"Search name, M / NGC / IC number, or constellation"
      Accessible.name:"Search Sky Finder targets"; Accessible.description:"Ctrl+F focuses search"
      color:App.Palette.ink;placeholderTextColor:App.Palette.muted;selectByMouse:true
      background:Rectangle {radius:6;color:App.Palette.field;border.width:search.activeFocus?3:1;border.color:search.activeFocus?App.Palette.accent:App.Palette.border}
     }
     App.ActionButton {visible:search.text.length>0;text:"Clear search";onClicked:{search.clear();search.forceActiveFocus()}}
     App.ActionButton {
      visible: !root.nightContext
      text: root.nightOptions ? qsTr("Hide night & location") : qsTr("Night & location")
      onClicked: root.nightOptions = !root.nightOptions
     }
    }
    Flow {
     visible: root.finderMode
     Layout.fillWidth: true
     spacing: 8
     App.MissionAction {selected:root.bestFirst; text:qsTr("Best tonight")
      onClicked: { root.bestFirst = true; root.pageNumber = 0; search.clear() } }
     App.MissionAction {selected:!root.bestFirst; text:qsTr("All targets")
      onClicked: { root.bestFirst = false; root.pageNumber = 0; search.clear() } }
     App.MissionAction {
      selected:root.includeFaint
      visible: root.bestFirst && !search.text.trim()
      text: root.includeFaint ? qsTr("Hide faint targets") : qsTr("Include faint targets")
      onClicked: { root.includeFaint = !root.includeFaint; root.pageNumber = 0 }
     }
    }
    Copy {visible:!root.finderMode;text:root.section==="sites"?"A curated starting list near your active or Trip Planner location. Distance is straight-line, not driving distance or permission to access the site.":"Find clusters, nebulae, galaxies and constellation landmarks. The finder uses your saved horizon to estimate viewing windows. Brightness and weather stay unconfirmed.";color:App.Palette.muted}
    Flow {visible:!root.finderMode || root.nightOptions;Layout.fillWidth:true;spacing:10
     Repeater {model:[{key:"active",label:"Active location"},{key:"trip-home",label:"Trip Home"},{key:"trip-destination",label:"Trip destination"}]
      Action {required property var modelData;text:(root.source===modelData.key?"● ":"")+modelData.label;onClicked:{if(root.source===modelData.key)return;root.instrumentTarget=null;root.source=modelData.key;night.text="";root.request()}}}
     Action {visible:root.section==="sites";text:root.nearby?"Within 500 km · show all":"All curated sites · show within 500 km";onClicked:root.nearby=!root.nearby}
    }
    Flow {visible:root.finderMode && root.nightOptions;Layout.fillWidth:true;spacing:10
     TextField {id:night;Accessible.name:qsTr("Observing night, year month day");onAccepted:root.request();width:170;implicitHeight:40;placeholderText:"YYYY-MM-DD";maximumLength:10;color:App.Palette.ink;placeholderTextColor:App.Palette.muted;selectByMouse:true;enabled:!job.running;background:Rectangle {radius:6;color:App.Palette.field;border.color:App.Palette.border}}
     Action {text:"Calculate this night locally";onClicked:root.request()}
    }
    Copy {
     visible: root.finderMode && root.finderRows.length > 0
     text: search.text.trim() ? (root.shownRows.length === 1 ? qsTr("1 match") : qsTr("%1 matches").arg(root.shownRows.length))
                             : qsTr("%1 targets shown").arg(root.shownRows.length)
     color: App.Palette.accent
    }
    Copy {
     visible: root.finderMode && root.finderRows.length > 0 && !root.shownRows.length
     text: search.text.trim() ? qsTr("No matches. Try Beehive, M44, NGC 7000 or IC 5070.")
      : root.bestFirst && !root.includeFaint ? qsTr("No usable windows for easier targets. Try including faint targets or open All targets.")
      : qsTr("No usable windows for this night and equipment. All targets are still available.")
     color: App.Palette.muted
    }
    Copy {
     visible: root.finderMode && !!root.dataSet
     text: qsTr("%1 · %2 · %3 h dark · %4 h Moon-free dark").arg(root.dataSet?.night || "").arg(root.dataSet?.zone || "")
       .arg(root.dataSet?.darkness?.darkHours ?? 0).arg(root.dataSet?.darkness?.moonFreeHours ?? 0)
     color: App.Palette.muted
    }
    Copy { visible: root.old; text: qsTr("Viewing times are stale. Recalculate before using them."); color: App.Palette.warning }
    Copy {
     visible: !!root.result
     text: root.result
    Accessible.name: text
     color: App.Palette.muted
    }
   }
   RowLayout {
    visible:root.section==="finder"&&root.shownRows.length>root.pageSize
    Layout.leftMargin:22
    App.MissionAction {text:"←  Previous";enabled:root.pageNumber>0;onClicked:{root.framingId="";root.pageNumber--}}
    Copy {text:(root.pageNumber+1)+" / "+Math.ceil(root.shownRows.length/root.pageSize);Layout.fillWidth:false}
    App.MissionAction {text:"Next  →";enabled:(root.pageNumber+1)*root.pageSize<root.shownRows.length;onClicked:{root.framingId="";root.pageNumber++}}
   }
   GridLayout {
    Layout.fillWidth:true;Layout.leftMargin:22;Layout.rightMargin:22
    columns:width>=(root.finderMode?805:920) && !root.framingId && !root.detailsId && !root.skylineId ? 2 : 1;rowSpacing:12;columnSpacing:12
   Repeater {id:cards;model:root.pageRows
    App.MissionPanel {id:card;readonly property var firstWindow: root.finderMode ? root.windowFor(modelData) : null;required property var modelData;readonly property var framing:overlay.item;Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.alignment:Qt.AlignTop;implicitHeight:body.implicitHeight+28;border.color:App.Palette.line
     ColumnLayout {id:body;anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:14;spacing:8
      RowLayout {
       Layout.fillWidth:true
       Copy {text:card.modelData.name;font.pixelSize:20;font.bold:true}
       Copy {
        visible:root.finderMode
        Layout.fillWidth:false; font.family:"Material Symbols Outlined"; font.pixelSize:25; color:App.Palette.accent
        text:card.modelData.kind==="landmark"?"star":/galaxy/i.test(card.modelData.type||"")?"orbit":/cluster/i.test(card.modelData.type||"")?"grain":"blur_on"
       }
      }
      Copy {visible:root.section==="sites";text:(card.modelData.area||"")+" · "+(root.useMiles?((card.modelData.distanceKm||0)/1.609344).toFixed(0)+" mi":(card.modelData.distanceKm||0).toFixed(0)+" km")+" straight-line";color:App.Palette.accent}
      Copy {visible:root.section==="sites";text:card.modelData.darkness||""}
      Copy {visible:root.section==="sites";text:card.modelData.access||"";color:App.Palette.warning}
      Copy {visible:root.section==="sites";text:"Evidence checked: "+(card.modelData.checked||"")+(card.modelData.evidenceOld?" · older than 90 days; recheck":" · recheck access before travelling");color:App.Palette.muted}
      Action {visible:root.section==="sites";text:"Official site/access guidance";onClicked:Qt.openUrlExternally(card.modelData.source)}
      Copy {
       visible: root.finderMode
       text: [card.modelData.type, card.modelData.constellationName || card.modelData.constellation].filter(Boolean).join(" · ")
       color: App.Palette.muted
      }
      Copy {
       visible: root.finderMode
       text: !root.dataSet ? qsTr("Catalogue entry · viewing time unavailable")
        : root.old ? qsTr("Viewing time stale")
        : card.firstWindow ? (root.pastNight ? qsTr("Past window · ") : "") + (card.firstWindow.rangeLabel || card.firstWindow.when)
         : qsTr("No remaining window this night")
       color: card.firstWindow && !root.old ? App.Palette.accent : App.Palette.muted
       font.bold: !!card.firstWindow && !root.old
      }
      Copy {
       visible: root.finderMode && !!card.firstWindow && !root.old
       text: card.firstWindow
        ? qsTr("%1 · %2° up around %3 · geometry only").arg(card.firstWindow.event.look.direction)
          .arg(card.firstWindow.event.look.el).arg(card.firstWindow.peakLabel || card.firstWindow.lookWhen)
        : ""
      }
      Copy {
       visible: root.finderMode && !!card.firstWindow?.profileExcluded && !root.old
       text: qsTr("Inspect only · outside your equipment or sky preferences")
       color: App.Palette.warning
       font.bold: true
      }
      Copy {visible:root.section==="sites" || root.detailsId===card.modelData.id;text:card.modelData.hint||"";color:App.Palette.muted}
      Flow {
       visible: root.finderMode
       Layout.fillWidth: true
       spacing: 6
       App.MissionAction {
        primary:true
        visible: root.canAddToNight && (!root.nightContext || !!root.sharedKey)
        text: qsTr("Add to My Night")
        Accessible.name: qsTr("Add %1 to My Night").arg(card.modelData.name)
        onClicked: root.addToNight(card.modelData.id)
       }
       App.MissionAction {
        visible: !!card.firstWindow && !root.old && !!root.dataSet?.skyline
        text: root.skylineId === card.modelData.id ? qsTr("Hide skyline") : qsTr("View skyline")
        onClicked: root.skylineId = root.skylineId === card.modelData.id ? "" : card.modelData.id
       }
       App.MissionAction {
        text: root.detailsId === card.modelData.id ? qsTr("Hide details") : qsTr("Details")
        onClicked: root.detailsId = root.detailsId === card.modelData.id ? "" : card.modelData.id
       }
      }
      Loader {
       Layout.fillWidth: true
       id: skylinePreview
       visible: root.skylineId === card.modelData.id && !!card.firstWindow && !root.old
       active: visible
       onLoaded: Qt.callLater(() => {
        if (!skylinePreview.visible) return
        const flick = scroll.contentItem
        const top = skylinePreview.mapToItem(flick.contentItem, 0, 0).y
        const bottom = top + skylinePreview.height
        if (bottom > flick.contentY + flick.height)
         flick.contentY = Math.max(flick.contentY, Math.min(top - 12, bottom - flick.height + 12))
       })
       sourceComponent: ColumnLayout {
        Copy {
         text: card.firstWindow ? qsTr("Skyline at %1 · window also accounts for darkness and a 20° minimum")
          .arg(card.firstWindow.peakLabel || card.firstWindow.lookWhen) : ""
         color: App.Palette.muted
        }
        Trips.HorizonChart {
         Layout.fillWidth: true
         Layout.preferredHeight: 165
         below: false
         sectors: root.dataSet?.skyline?.sectors ?? []
         terrain: root.dataSet?.skyline?.terrain ?? []
         Accessible.name: qsTr("Saved skyline and target position at the suggested viewing time")
         sky: {
          const look = card.firstWindow?.event?.look
          if (!look) return null
          const target = {name: card.modelData.name, az: look.az, el: look.el, status: "clear"}
          return {selected: target, objects: [], targets: [], stars: []}
         }
        }
       }
      }
      App.PhotoGuideButton {
       readonly property var upcoming: card.modelData.windows?.find(window =>
        Date.parse(window.event.end) > (root.dataSet?.fixture ? Date.parse(root.dataSet.generated) : root.clock))
       targetKind: root.finderMode && root.detailsId === card.modelData.id ? card.modelData.kind : ""
       targetName: card.modelData.name
       status: root.old && !root.dataSet?.fixture ? qsTr("Calculation is stale. Recheck this target.")
        : card.modelData.status || ""
       timing: upcoming && (!root.old || root.dataSet?.fixture)
        ? upcoming.when + " · " + root.dataSet.zone + "\n" +
          qsTr("Look %1 · %2° true · %3° up around %4").arg(upcoming.event.look.direction)
           .arg(upcoming.event.look.az).arg(upcoming.event.look.el).arg(upcoming.lookWhen)
        : ""
      }
      Action {
       visible:root.finderMode&&root.detailsId===card.modelData.id&&root.canAddToNight&&!!card.modelData.extent
       text:root.framingId===card.modelData.id?"Hide field-of-view overlay":"Show field-of-view overlay"
       onClicked:root.framingId=root.framingId===card.modelData.id?"":card.modelData.id
      }
      Action {
       visible:root.finderMode&&root.detailsId===card.modelData.id&&root.instrumentsOpen&&root.source==="active"&&card.modelData.kind==="deep-sky"&&Quickshell.env("OMASKY_FIXTURE")!=="1"
       text:root.instrumentTarget?.id===card.modelData.id?"Selected for Go To":"Select for Go To"
       onClicked:{root.instrumentTarget=card.modelData;root.showInstruments()}
      }
      Action {
       visible:root.finderMode&&root.detailsId===card.modelData.id&&/^M[0-9]+$/.test(card.modelData.id)
       text:"Open in Stellarium"
       Accessible.name:"Open "+card.modelData.id+" in Stellarium"
       enabled:!handoff.running
       onClicked:root.openStellarium(card.modelData.id)
      }
      Copy {
       visible:root.handoffTarget===card.modelData.id&&!!root.handoffResult
       text:root.handoffResult;color:App.Palette.accent
      }
      Loader {
       id:overlay
       Layout.fillWidth:true;visible:root.framingId===card.modelData.id && root.detailsId===card.modelData.id;active:visible
       sourceComponent:Component {
        App.FieldOfView {
         skyModel:root.skyModel
         extentDeg:card.modelData.extent
         onOpenEquipment:root.openEquipment()
        }
       }
      }
      Repeater {model:root.finderMode && root.detailsId===card.modelData.id && !root.old ? card.modelData.windows||[] : []
       ColumnLayout {required property var modelData;Layout.fillWidth:true;spacing:6
        Copy {text:(root.observingTime>Date.parse(modelData.event.end)?"Ended window · ":"")+(modelData.when||modelData.event.start+" — "+modelData.event.end);font.bold:true}
        Copy {text:"Look "+modelData.event.look.direction+" · "+modelData.event.look.az+"° azimuth · "+modelData.event.look.el+"° up · "+(modelData.lookWhen||modelData.event.look.time)}
        Canvas {id:compass;property var aim:parent.modelData.event.look;Layout.preferredWidth:210;Layout.preferredHeight:145
         onAimChanged:requestPaint();onWidthChanged:requestPaint();onHeightChanged:requestPaint()
         onPaint:{let c=getContext("2d"),x=width/2,y=height/2,r=height/2-18;c.reset();c.strokeStyle=App.Palette.border;c.lineWidth=1;c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.stroke();c.fillStyle=App.Palette.muted;c.font="12px sans-serif";c.fillText("N",x-4,y-r-4);c.fillText("S",x-4,y+r+13);c.fillText("E",x+r+6,y+4);c.fillText("W",x-r-16,y+4);let angle=aim.az*Math.PI/180,rr=r*(90-aim.el)/90;c.fillStyle=App.Palette.accent;c.beginPath();c.arc(x+rr*Math.sin(angle),y-rr*Math.cos(angle),5,0,Math.PI*2);c.fill()}
         Connections {target:App.Palette;function onObservingModeChanged(){compass.requestPaint()}}
        }
        Copy {text:"Single-target compass at that suggested time; not a simultaneous whole-sky map. Moon "+modelData.moonAltitude+"° up · "+modelData.moonPercent+"% illuminated.";color:App.Palette.muted}
        Copy {text:modelData.equipment.join("\n")+(modelData.profileExcluded?"\nExcluded by current Equipment and Sky preferences · inspect only":"");color:modelData.profileExcluded?App.Palette.warning:App.Palette.muted}
       }
      }
     }
    }
   }
   }
   App.InstrumentCard {
    visible: root.finderMode || !!root.dataSet
    Layout.margins: 18
    Flow {
     Layout.fillWidth: true
     spacing: 8
     App.ActionButton {
      visible: root.finderMode
      text: root.instrumentsOpen ? qsTr("Hide observing instruments") : qsTr("Observing instruments")
      onClicked: { if (root.instrumentsOpen) root.instrumentsOpen = false; else root.showInstruments() }
     }
     App.ActionButton {
      visible: !!root.dataSet
      text: root.detailsOpen ? qsTr("Hide estimate details") : qsTr("How this is estimated")
      onClicked: root.detailsOpen = !root.detailsOpen
     }
    }
    Copy {
     visible: root.detailsOpen && root.finderMode
     text: qsTr("Best tonight shows easier targets first, then ranks usable windows by skyline clearance time, Moon-free time and altitude. Brightness and weather remain unconfirmed.")
     color: App.Palette.muted
    }
    Copy { visible: root.detailsOpen && !!root.dataSet; text: root.dataSet?.limits || ""; color: App.Palette.muted }
   }
   Loader {
    id: instruments
    active: root.instrumentsLoaded && root.finderMode
    visible: root.instrumentsOpen
    Layout.fillWidth: true
    Layout.leftMargin: 18
    Layout.rightMargin: 18
    sourceComponent: InstrumentTools {
     runtime: root.runtime
     siteSource: root.source
     sample: Quickshell.env("OMASKY_FIXTURE") === "1"
     targetId: root.instrumentTarget?.id || ""
     targetName: root.instrumentTarget?.name || ""
    }
   }
   Copy {Layout.margins:24;visible:root.section==="sites"&&!!root.dataSet&&!(root.dataSet.rows||[]).some(r=>!root.nearby||r.distanceKm<=500);text:"No curated sites within this range. Show all examples or use official local park guidance; absence is not a claim that no dark sites exist.";color:App.Palette.warning}
  }
 }
 IpcHandler {
  target: "omanova-field-"+root.section
  function summary():string {
   return JSON.stringify({section:root.section,source:root.source,rows:root.dataSet?.rows?.length,
    cached:root.cachedResult,searchFocused:search.activeFocus,matches:root.shownRows.length,catalogue:root.finderRows.length,busy:job.running,old:root.old,message:root.result,
    night:root.dataSet?.night,zone:root.dataSet?.zone})
  }
  function sampleSearch(query:string):string {
   if(root.section!=="finder"||Quickshell.env("OMASKY_FIXTURE")!=="1")return ""
   search.text=query
   return JSON.stringify(root.shownRows.map(row=>row.id))
  }
  function sampleSkyline(key:string):bool {
   if (Quickshell.env("OMASKY_FIXTURE")!=="1" || root.old ||
       !root.dataSet?.skyline || !root.pageRows.some(row => row.id===key && root.windowFor(row))) return false
   root.skylineId=key
   return true
  }
  function sampleFraming(key:string):bool {
   if(Quickshell.env("OMASKY_FIXTURE")!=="1"||!root.shownRows.some(row=>row.id===key&&row.extent))return false
   root.detailsId=key
   root.framingId=key
   return true
  }
  function sampleFramingState():string {
   if(Quickshell.env("OMASKY_FIXTURE")!=="1")return ""
   const panel=cards.itemAt(root.pageRows.findIndex(row=>row.id===root.framingId))?.framing
   return panel ? JSON.stringify(Object.assign({}, panel.comparison, {field:panel.fieldDeg, setup:panel.activeName, width:panel.activeSetup?.widthDeg, height:panel.activeSetup?.heightDeg})) : ""
  }
  function sampleSelectSetup(name:string):bool {
   if(Quickshell.env("OMASKY_FIXTURE")!=="1")return false
   const panel=cards.itemAt(root.pageRows.findIndex(row=>row.id===root.framingId))?.framing
   return panel?.selectSetup(name || null) ?? false
  }
  function sampleCaptureFraming():void {
   if(Quickshell.env("OMASKY_FIXTURE")!=="1")return
   cards.itemAt(root.pageRows.findIndex(row=>row.id===root.framingId))?.framing?.grabToImage(r=>r.saveToFile(root.fieldState+"/framing.png"))
  }
  function sampleAdd(key:string):bool {
   if(Quickshell.env("OMASKY_FIXTURE")!=="1"||!root.canAddToNight||
      !root.shownRows.some(row=>row.id===key))return false
   root.addToNight(key)
   return true
  }
 }
}
