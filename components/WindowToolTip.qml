import QtQuick
import QtQuick.Controls
import Yasb

ToolTip {
    id: tip
    popupType: Popup.Window

    // Keep the popup window attached through hide, even when Qt reparents its content.
    readonly property GraphicsMemory graphics: GraphicsMemory {}
    function trackWindow() {
        const target = contentItem?.Window.window
        if (target && target !== parent?.Window.window)
            graphics.window = target
    }
    onOpened: trackWindow()
    onAboutToHide: trackWindow()
}
