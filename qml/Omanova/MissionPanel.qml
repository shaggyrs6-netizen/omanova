import QtQuick
import "." as App

Rectangle {
    property bool instrument: false
    radius: 13
    color: App.Palette.themed ? App.Palette.surface : instrument ? "#091421" : "#0d1929"
    border.color: App.Palette.themed ? App.Palette.border : "#263e56"
    Rectangle { x: 18; width: 40; height: 2; color: App.Palette.accent }
}
