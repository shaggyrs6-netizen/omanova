import "." as App
import QtQuick

Rectangle {
    id: panel
    property string appearance: "atlas"
    property bool emphasis: false
    readonly property bool useDesignColours: !App.Palette.themed && App.Palette.observingMode === "normal"
    readonly property color highlight: !useDesignColours ? App.Palette.accent :
        appearance === "field" ? "#ffc982" : appearance === "mission" ? "#70edeb" : "#c7b6ff"

    radius: appearance === "mission" ? 13 : 12
    color: !useDesignColours ? App.Palette.surface :
        appearance === "field" ? (emphasis ? "#32252e" : "#201a2b") :
        appearance === "mission" ? "#0d1929" : "#171a30"
    border.color: emphasis ? highlight : !useDesignColours ? App.Palette.line :
        appearance === "field" ? "#57405c" : appearance === "mission" ? "#263e56" : "#3d4166"
    Rectangle {
        visible: panel.useDesignColours && panel.appearance === "mission"
        width: Math.min(40, parent.width / 5)
        height: 2
        x: 18
        color: panel.highlight
    }
}
