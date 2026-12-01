import "." as App
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ActionButton {
    id: button

    property string targetName: ""
    property string targetKind: ""
    property bool solar: false
    property bool general: false
    property string timing: ""
    property string status: ""
    readonly property string guideKey: PhotoGuideData.keyFor(targetKind, targetName, solar)

    visible: (general && !!PhotoGuideData.content) || !!guideKey
    text: general ? qsTr("Phone photography guide") : guideKey === "solar" ? qsTr("Solar photo safety") : qsTr("How to photograph this")
    Accessible.name: targetName ? qsTr("%1 · %2").arg(text).arg(targetName) : text
    onClicked: {
        if (!panel.active) panel.active = true
        panel.item.open()
    }

    Loader {
        id: panel
        active: false
        sourceComponent: Popup {
            id: guide
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: Math.max(0, Math.min(parent.width - 20, 640))
            height: Math.max(0, Math.min(parent.height - 20, heading.implicitHeight + body.implicitHeight + 43))
            padding: 14
            modal: true
            focus: true
            closePolicy: Popup.CloseOnEscape
            readonly property var catalogue: PhotoGuideData.content
            readonly property var targetKeys: Object.keys(catalogue.targets)
            readonly property string key: button.general ? targetKeys[targetPicker.currentIndex] : button.guideKey
            readonly property var recipe: catalogue.targets[key]
            readonly property var camera: catalogue.profiles[phonePicker.currentIndex]
            onOpened: closeButton.forceActiveFocus()
            onClosed: if (button.visible) button.forceActiveFocus()

            background: Rectangle { color: App.Palette.surface; border.color: App.Palette.border; radius: 10 }

            ColumnLayout {
                anchors.fill: parent
                spacing: 8
                RowLayout {
                    id: heading
                    Layout.fillWidth: true
                    GuideText { text: qsTr("Phone photography"); font.pixelSize: 22; font.bold: true }
                    ActionButton { id: closeButton; text: qsTr("Close"); onClicked: guide.close() }
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    clip: true
                    ColumnLayout {
                        id: body
                        width: parent.width
                        spacing: 10
                        GuidePicker {
                            id: targetPicker
                            visible: button.general
                            Layout.fillWidth: true
                            model: guide.targetKeys.map(key => guide.catalogue.targets[key].title)
                            Accessible.name: qsTr("Photography subject")
                        }
                        GuideText {
                            text: button.targetName || guide.recipe?.title || ""
                            color: App.Palette.accent
                            font.bold: true
                        }
                        GuideText { visible: !!text; text: button.status; color: App.Palette.warning }
                        GuideText { visible: !!text; text: button.timing }
                        GuidePicker {
                            id: phonePicker
                            visible: guide.key !== "solar"
                            Layout.fillWidth: true
                            model: guide.catalogue.profiles.map(profile => profile.name)
                            Accessible.name: qsTr("Phone camera type")
                        }
                        GuideText { text: guide.recipe?.setup || "" }
                        GuideText {
                            visible: guide.key !== "solar"
                            text: (guide.recipe?.mode === "night" ? guide.camera?.night : guide.camera?.manual) || ""
                        }
                        GuideText { visible: !!text; text: guide.recipe?.start || "" }
                        GuideText { text: guide.recipe?.expect || ""; color: App.Palette.muted }
                        GuideText {
                            visible: guide.key !== "solar"
                            text: qsTr("Starting settings only. Camera controls vary by model. Check a test frame at full size.")
                            color: App.Palette.muted
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            ActionButton {
                                visible: guide.key !== "solar" && !!guide.camera?.url
                                text: qsTr("Phone camera instructions")
                                onClicked: Qt.openUrlExternally(guide.camera.url)
                            }
                            ActionButton {
                                text: guide.key === "solar" ? qsTr("NASA solar safety") : qsTr("NASA photography guide")
                                onClicked: Qt.openUrlExternally(guide.recipe?.url || guide.catalogue.reference)
                            }
                        }
                    }
                }
            }
            component GuidePicker: ComboBox {
                id: picker
                implicitHeight: 42
                palette.base: App.Palette.field
                palette.button: App.Palette.button
                palette.window: App.Palette.surface
                palette.text: App.Palette.ink
                palette.buttonText: App.Palette.ink
                palette.windowText: App.Palette.ink
                palette.highlight: App.Palette.hover
                palette.highlightedText: App.Palette.ink
                background: Rectangle {
                    radius: 6
                    color: App.Palette.button
                    border.color: picker.activeFocus ? App.Palette.accent : App.Palette.border
                }
            }
            component GuideText: Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: App.Palette.ink
                font.pixelSize: 15
            }
        }
    }
}
