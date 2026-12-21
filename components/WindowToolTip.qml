import QtQuick
import QtQuick.Controls
import Yasb.Bar
import "../themes" as Themes
import "../themes/ColorSchemes"

ToolTip {
    id: tip
    required property BarBase bar
    property QtObject pending: null
    property QtObject source: null
    readonly property int gap: 6
    parent: bar
    popupType: Popup.Window
    delay: 0
    text: source?.text ?? ""
    font: source?.font ?? bar.theme.popup.font
    width: source?.width ?? 1
    horizontalPadding: source?.horizontalPadding ?? 0
    verticalPadding: source?.verticalPadding ?? 0
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0

    function schedule(owner: QtObject) {
        if (source && owner !== source)
            close()
        pending = owner
        reveal.interval = owner.delay
        reveal.restart()
    }

    function cancel(owner: QtObject) {
        if (pending === owner) {
            reveal.stop()
            pending = null
        }
        if (source === owner)
            close()
    }

    Timer {
        id: reveal
        onTriggered: {
            const owner = tip.pending
            tip.pending = null
            if (!owner?.requested || !owner.anchorItem?.Window.window?.visible)
                return
            // A delayed frame can leave the previous exit transition unfinished.
            tip.detachContent()
            tip.source = owner
            owner.aboutToShow()
            owner.contentItem.parent = slot
            owner.contentItem.anchors.fill = slot
            tip.place()
            tip.open()
        }
    }

    function place() {
        const anchor = source?.anchorItem
        if (!bar || !anchor)
            return
        const origin = bar.mapToGlobal(0, 0)
        const center = anchor.mapToGlobal(anchor.width / 2, anchor.height / 2)
        const screen = bar.Screen
        const left = screen.virtualX + 8
        const right = left + screen.width - 16
        const centeredX = Math.round(Math.max(left, Math.min(center.x - width / 2, right - width)) - origin.x)
        if (source.insidePopup) {
            const below = center.y + anchor.height / 2 + gap
            x = centeredX
            y = Math.round((below + height <= screen.virtualY + screen.height - 8
                ? below : center.y - anchor.height / 2 - height - gap) - origin.y)
            return
        }
        x = bar.edge === "left" ? bar.width + gap
            : bar.edge === "right" ? -width - gap : centeredX
        y = bar.edge === "bottom" ? -height - gap
            : bar.vertical ? Math.round(center.y - origin.y - height / 2) : bar.height + gap
    }

    onWidthChanged: place()
    onHeightChanged: place()
    onSourceChanged: if (!source && visible) close()
    function detachContent() {
        if (source?.contentItem) {
            source.contentItem.anchors.fill = null
            source.contentItem.parent = null
        }
    }
    onClosed: {
        detachContent()
        source = null
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: 90; easing.type: Easing.InCubic }
    }
    background: Rectangle {
        radius: Math.min(width / 2, height / 2, tip.source?.cornerRadius ?? 0)
        color: ColorSchemes.popupSurface(tip.source?.surfaceColor ?? tip.bar.theme.popup.background)
        border.width: (tip.bar.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
        border.color: ColorSchemes.popupSurface(tip.bar.theme.popup.border)
    }
    contentItem: Item {
        id: slot
        implicitHeight: tip.source?.contentItem?.implicitHeight ?? 0
    }

    readonly property PopupGraphics graphics: PopupGraphics { popup: tip }
    onOpened: {
        source?.opened()
        Qt.callLater(place)
    }
}
