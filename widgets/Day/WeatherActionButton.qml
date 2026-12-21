pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls

Button {
    id: control
    required property var settings
    property bool emphasized: false

    implicitHeight: 36
    leftPadding: 12
    rightPadding: 12
    topPadding: 0
    bottomPadding: 0
    font: settings.popupFont
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    contentItem: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: control.text
        color: !control.enabled ? control.settings.popupTertiaryTextColor
            : control.emphasized ? control.settings.onAccentColor : control.settings.popupTextColor
        font: control.font
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
        radius: control.down ? 10 : height / 2
        color: !control.enabled ? control.settings.popupCardColor : control.emphasized ? control.settings.accentColor
            : control.down ? control.settings.theme.colors.controlPressed
            : control.hovered ? control.settings.theme.colors.controlHover : control.settings.popupTonalColor
        border.width: control.visualFocus ? 2 : 0
        border.color: control.emphasized ? control.settings.onAccentColor : control.settings.accentColor
        Behavior on radius { NumberAnimation { duration: 140 } }
    }
}
