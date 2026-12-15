import QtQuick
import QtQuick.Shapes
import MissionControl 1.0

Item {
    id: layerRoot
    required property MissionScene sourceScene
    readonly property bool sky: sourceScene.style === 1
    readonly property var tracks: sourceScene.tracks
    clip: true
    // Keep two permanent delegates. Only their transforms and paths change.
    Repeater {
        model: 2
        delegate: Item {
            id: lane
            required property int index
            anchors.fill: parent
            readonly property var track: layerRoot.tracks[index] ?? ({})
            readonly property color ink: index ? "#ffbc76" : sourceScene.accent
            readonly property real weight: layerRoot.sky ? Math.max(1,height/760) : Math.max(1,Math.min(2.7,width*.001526))
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: lane.ink
                    strokeWidth: lane.weight
                    fillColor: "transparent"
                    PathSvg { path: lane.track.past || "" }
                }
                ShapePath {
                    strokeColor: lane.ink
                    strokeWidth: lane.weight
                    fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine
                    dashPattern: layerRoot.sky ? [1,3] : [4,2]
                    PathSvg { path: lane.track.future || "" }
                }
            }
            Rectangle {
                visible: !!lane.track.home
                x: (lane.track.home?.x ?? 0)-9
                y: (lane.track.home?.y ?? 0)-9
                width:18; height:18; radius:9
                color:"transparent";border.color:lane.ink
                Rectangle {anchors.centerIn:parent;width:8;height:8;radius:4;color:"white"}
            }
            Item {
                visible: !!lane.track.point
                opacity: lane.track.opacity ?? 1
                transform: Translate {
                    x: lane.track.point?.x ?? 0
                    y: lane.track.point?.y ?? 0
                }
                StationIcon {
                    id: icon
                    stationId: lane.index
                    ink: lane.ink
                    width: 64 * (layerRoot.sky ? Math.max(.58,Math.min(1.5,lane.height/1030)) : Math.max(.65,Math.min(1.4,lane.width*.436/310)))
                    height:width
                    x:-width/2;y:-height/2
                    smooth:true
                }
                Rectangle {
                    x: Math.min(icon.width*.33,lane.width-(lane.track.point?.x ?? 0)-width)
                    y: Math.max(-height-7,-(lane.track.point?.y ?? 0))
                    width: label.implicitWidth+12;height:label.implicitHeight+5
                    color:"#50010a17";radius:4
                    layer.enabled:true;layer.smooth:true
                    Text {
                        id:label;anchors.centerIn:parent
                        text:(lane.index?"TIANGONG":"ISS")+(layerRoot.sky?"   "+(sourceScene.briefing.localClock||"").slice(0,5):"")
                        font.family:"DejaVu Sans";font.weight:Font.DemiBold
                        font.pixelSize:layerRoot.sky?Math.max(12,Math.floor(lane.height/62)):14
                        color:layerRoot.sky?"white":lane.ink
                    }
                }
            }
        }
    }
}
