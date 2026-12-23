import QtQuick
Image {
    property int number:0
    source:"art/patches.png"
    readonly property int cx:[231,588,937,1296,232,583,934,1295,230,586,933,1291][number]
    readonly property int cy:[188,188,187,187,504,504,503,503,816,818,815,819][number]
    sourceClipRect:Qt.rect(cx-153,cy-153,306,306)
    fillMode:Image.PreserveAspectFit
    mipmap:true
}
