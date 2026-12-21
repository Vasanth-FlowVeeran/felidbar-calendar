import QtQuick
import QtQuick.Templates as Templates
import Yasb

GraphicsMemory {
    id: graphics
    required property Templates.Popup popup

    // Qt reparents the content during hide. Keep the actual popup window until it releases its scene graph.
    function trackWindow() {
        const target = popup.contentItem?.Window.window
        if (target && target !== popup.parent?.Window.window)
            window = target
    }

    readonly property Connections events: Connections {
        target: graphics.popup
        function onOpened() { graphics.trackWindow() }
        function onAboutToHide() { graphics.trackWindow() }
    }
}
