import "./qml/Omanova" as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

App.MissionPanel {
    id: card
    required property var event
    required property var sky
    property bool hero: false
    property bool whyOpen: false
    function timeRange() {
        const start=new Date(card.event.start), end=new Date(card.event.end)
        const sameMinute=Qt.formatDateTime(start,"yyyy-MM-dd HH:mm")===Qt.formatDateTime(end,"yyyy-MM-dd HH:mm")
        const fmt=sameMinute?"HH:mm:ss":"HH:mm"
        const sameDate=start.toDateString()===end.toDateString()
        return Qt.formatDateTime(start,"ddd d MMM · "+fmt)+" – "+Qt.formatDateTime(end,sameDate?fmt:"ddd d MMM · "+fmt)
    }
    property bool canAddToNight: false
    signal addToNight(string key)
    signal inspect(var selected)
    signal recordObservation(var selected)
    Layout.fillWidth: true
    implicitHeight: content.implicitHeight + 32
    property bool timeline:false
    component Copy: Text {
        Layout.fillWidth: true; color: App.Palette.ink; font.pixelSize: 14
        wrapMode: Text.Wrap; textFormat: Text.PlainText
    }
    ColumnLayout {
        id: content
        anchors.fill: parent; anchors.margins: 16; spacing: 9
        App.MissionHeading {
            visible:card.timeline
            symbol:({station:"satellite_alt",launch:"rocket_launch",moon:"nightlight",meteor:"flare",planet:"public",comet:"blur_on",aurora:"nightlight"})[card.event.kind] || "stars"
            label:card.event.kind || "Event"
            title:card.event.name
        }
        Copy {visible:!card.timeline; text: (card.hero ? qsTr("NEXT OPPORTUNITY · ") : "") + (card.event.kind || "").toUpperCase(); color: App.Palette.accent; font.pixelSize: 12 }
        Copy { visible:!card.timeline; text: card.event.name; font.pixelSize: card.hero ? 32 : 22; font.bold: true }
        Copy {
            text: card.sky.countdown(card.event.start) + " · " + card.timeRange()
            color: App.Palette.accent; font.pixelSize: card.hero ? 23 : 16
        }
        Copy { text: card.event.assessment; color: card.event.conditions.label === "Poor" || card.event.visibility !== "possible" ? App.Palette.warning : App.Palette.muted }
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                Copy { text: card.event.look.direction ? qsTr("Suggested look %1 · %2 · %3° true · %4° up").arg(Qt.formatDateTime(new Date(card.event.look.time || card.event.start), "ddd HH:mm")).arg(card.event.look.direction).arg(Math.round(card.event.look.az)).arg(Math.round(card.event.look.el)) : qsTr("Viewing direction unconfirmed") }
                Copy { text: card.event.reason || ""; color: App.Palette.muted }
                Copy { text: card.event.conditions.reason || "Forecast coverage unknown"; color: App.Palette.muted }
            }
            Compass {
                visible: card.hero && Number.isFinite(card.event.look?.az) && Number.isFinite(card.event.look?.el)
                Layout.preferredWidth: card.width < 500 ? 110 : 180
                Layout.preferredHeight: Layout.preferredWidth
                points: visible ? [{ az: card.event.look.az, el: card.event.look.el, visible: true }] : []
            }
        }
        Copy { visible: !!card.event.safety; text: card.event.safety || ""; color: App.Palette.warning; font.bold: true }
        Copy {
            visible: card.whyOpen
            text: qsTr("Ranking: timing %1 · height %2 · weather %3 · rarity %4 · brief window %5. %6")
                .arg((card.event.score_parts?.time || 0) + (card.event.score_parts?.happeningNow || 0)).arg(card.event.score_parts?.elevation || 0)
                .arg(card.event.score_parts?.weather || 0).arg(card.event.score_parts?.rarity || 0).arg(card.event.score_parts?.briefWindow || 0)
                .arg(qsTr("Only your selected interests and suitable geometry qualify; this is not a sighting probability."))
            color: App.Palette.muted; font.pixelSize: 12
        }
        Flow {
            Layout.fillWidth: true;spacing:8
            App.MissionAction {primary:card.timeline;text:qsTr("Explore details");onClicked:card.inspect(card.event)}
            App.PhotoGuideButton {
                targetName: card.event.name
                targetKind: card.event.kind
                solar: card.event.kind === "eclipse" && !!card.event.safety
                status: card.event.visibility === "stale" || card.sky.plannerStale
                    ? qsTr("Prediction is stale. Recheck before using pass timing or direction.")
                    : card.event.assessment || ""
                timing: !solar && card.event.visibility === "possible" && !card.sky.plannerStale &&
                    card.event.look?.direction && card.event.look.el > 0
                    ? card.timeRange() + " · " + qsTr("Look %1 · %2° true · %3° up around %4")
                         .arg(card.event.look.direction).arg(Math.round(card.event.look.az))
                         .arg(Math.round(card.event.look.el))
                         .arg(Qt.formatDateTime(new Date(card.event.look.time || card.event.start), "HH:mm"))
                    : ""
            }
            App.ActionButton {visible:card.canAddToNight;text:qsTr("Add to My Night");onClicked:card.addToNight(card.event.id)}
            App.ActionButton {text:qsTr("I saw it");onClicked:card.recordObservation(card.event)}
            App.ActionButton {text:card.whyOpen?qsTr("Hide reasoning"):qsTr("Why this pick?");onClicked:card.whyOpen=!card.whyOpen}
            App.ActionButton {text:qsTr("Source");visible:!!card.event.source;onClicked:if(/^https:\/\//.test(card.event.source))Qt.openUrlExternally(card.event.source)}
        }
    }
}
