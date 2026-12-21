import QtQuick

Rectangle {
    required property real progress
    required property string barEdge

    opacity: progress
    // Software rendering resamples the entire panel on each scale change.
    scale: GraphicsInfo.api === GraphicsInfo.Software ? 1 : 0.95 + progress * 0.05
    transformOrigin: barEdge === "bottom" ? Item.Bottom : barEdge === "left" ? Item.Left
        : barEdge === "right" ? Item.Right : Item.Top
}
