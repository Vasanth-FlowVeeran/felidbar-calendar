import QtQuick
import Yasb.Bar
import "../themes/ColorSchemes"

Rectangle {
    required property BarBase bar
    required property color tone
    required property bool highlighted
    readonly property bool pills: ColorSchemes.options.barFormat === "pills"
    readonly property int sideInset: pills ? 6 : 4
    readonly property real outerRadius: pills ? radius
        : Math.min(radius, Math.max(0, bar.radius - sideInset))

    anchors.centerIn: parent
    width: bar.vertical ? Math.max(0, parent.width - 2 * sideInset) : parent.width
    height: bar.vertical ? parent.height : Math.max(0, parent.height - 2 * sideInset)
    radius: Math.min(width, height) / 2
    topRightRadius: bar.vertical ? radius : outerRadius
    bottomLeftRadius: bar.vertical ? outerRadius : radius
    bottomRightRadius: outerRadius
    color: highlighted ? tone : Qt.alpha(tone, 0.13)
    Behavior on color { ColorAnimation { duration: 125 } }
}
