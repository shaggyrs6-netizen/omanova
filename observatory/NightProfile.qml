import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../qml/Omanova" as App
import "../qml/Omanova/Tonight.js" as Tonight

ColumnLayout {
    id: profile
    required property var hours
    required property bool weatherCurrent
    required property double now
    property int picked: -1
    readonly property int current: hours.findIndex(h=>Date.parse(h.time)<=now && now<Date.parse(h.time)+3600000)
    readonly property int selected: picked>=0 && picked<hours.length ? picked : current>=0 ? current : Math.max(0,hours.findIndex(h=>h.light==="dark"))
    readonly property var hour: hours[selected]
    readonly property var dark: hours.filter(h=>h.light==="dark")
    readonly property bool colour: App.Palette.observingMode==="normal"
    spacing: 10
    function cloud(h) {
        return weatherCurrent && Number.isFinite(h?.cloud) ? Math.round(h.cloud)+"%" : "—"
    }
    function light(h) {
        return h?.light==="dark" ? "Dark" : h?.light==="twilight" ? "Twilight" : "Daylight"
    }
    onHoursChanged: picked=-1
    component Caption: Text {
        color: App.Palette.muted
        font.pixelSize: 13
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
    }
    GridLayout {
        Layout.fillWidth:true
        columns:width>=600?3:1
        columnSpacing:10
        Repeater {
            model:[
                ["dark_mode","Dark hours",profile.dark.length+" of "+profile.hours.length],
                ["nightlight","Moon-free dark hours",profile.dark.filter(h=>!h.moonUp).length.toString()],
                ["cloud","Dark, Moon down, ≤30% cloud",profile.weatherCurrent && profile.dark.length && profile.dark.filter(h=>!h.moonUp).every(h=>Number.isFinite(h.cloud)) ? String(profile.dark.filter(h=>Tonight.isDarkLowCloud(h,true)).length) : "Unknown"]
            ]
            Rectangle {
                required property var modelData
                Layout.fillWidth:true; Layout.preferredWidth:1
                color:App.Palette.field; radius:10
                implicitHeight:Math.max(71,metrics.implicitHeight+18)
                RowLayout {
                    id:metrics
                    anchors {left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;margins:11}
                    spacing:10
                    Caption {text:modelData[0];font.family:"Material Symbols Outlined";font.pixelSize:26;color:App.Palette.accent}
                    ColumnLayout {
                        Layout.fillWidth:true;spacing:3
                        Caption {Layout.fillWidth:true;text:modelData[1]}
                        Caption {Layout.fillWidth:true;text:modelData[2];font.pixelSize:19;font.bold:true;color:App.Palette.ink}
                    }
                }
            }
        }
    }
    Flickable {
        id:strip
        Layout.fillWidth:true
        implicitHeight:100; contentHeight:100
        contentWidth:Math.max(width,profile.hours.length*34)
        clip:true; boundsBehavior:Flickable.StopAtBounds
        ScrollBar.horizontal:ScrollBar {}
        Row {
            width:strip.contentWidth
            Repeater {
                model:profile.hours
                Button {
                    id:cell
                    required property var modelData
                    required property int index
                    width:strip.contentWidth/Math.max(1,profile.hours.length);height:89
                    property bool active:index===profile.selected
                    property bool good:Tonight.isDarkLowCloud(modelData,profile.weatherCurrent)
                    Accessible.name:[modelData.label,modelData.zoneAbbr,profile.light(modelData),modelData.moonUp?"Moon up":"Moon below","Cloud "+profile.cloud(modelData)].join(" · ")
                    Accessible.selected:active
                    onClicked:profile.picked=index
                    onVisualFocusChanged:if(visualFocus)strip.contentX=Math.max(0,Math.min(strip.contentWidth-strip.width,x-width))
                    background:Rectangle {
                        radius:6; color:cell.active||cell.hovered?App.Palette.hover:App.Palette.field
                        border.width:cell.visualFocus?3:1
                        border.color:cell.active||cell.visualFocus?App.Palette.accent:App.Palette.line
                    }
                    contentItem:Item {
                        Caption { anchors.horizontalCenter:parent.horizontalCenter;y:0;text:cell.modelData.label.slice(0,2);color:App.Palette.ink;font.bold:true }
                        Rectangle {
                            y:21;x:-2;width:parent.width+4;height:10;radius:2
                            color:profile.colour?({daylight:"#eda75a",twilight:"#916bb6",dark:"#456da8"})[cell.modelData.light]:App.Palette.accent
                            opacity:profile.colour?1:cell.modelData.light==="dark"?.32:cell.modelData.light==="twilight"?.65:1
                        }
                        Caption {anchors.horizontalCenter:parent.horizontalCenter;y:36;text:cell.good?"check":cell.modelData.moonUp?"nightlight":"arrow_downward";font.family:"Material Symbols Outlined";font.pixelSize:16;color:cell.good?App.Palette.good:App.Palette.muted}
                        Caption {anchors.horizontalCenter:parent.horizontalCenter;y:57;text:profile.cloud(cell.modelData);font.pixelSize:11;color:App.Palette.ink}
                    }
                }
            }
        }
    }
    Caption {
        Layout.fillWidth:true; color:App.Palette.accent; font.pixelSize:15;font.bold:true
        text:profile.hour ? [profile.hour.label+" "+profile.hour.zoneAbbr,profile.light(profile.hour),profile.hour.moonUp?"Moon up":"Moon below",profile.cloud(profile.hour)==="—"?"Cloud unknown":profile.cloud(profile.hour)+" cloud"].join("   ·   ") : ""
    }
    Caption { Layout.fillWidth:true;text:"Select an hour. ↓ Moon below   ·   ✓ Dark, Moon below and ≤30% cloud   ·   — Cloud unknown" }
}
