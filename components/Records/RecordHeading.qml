import QtQuick
import QtQuick.Layouts
import Yasb.Common
import ".."

RowLayout {
    id: heading

    required property BackdropPopup panel
    required property color cardColor
    required property color accentColor
    required property color textColor
    required property font titleFont
    required property string glyph
    property alias title: label.text
    readonly property alias dragHandle: label

    Layout.fillWidth: true
    Rectangle {
        visible: heading.glyph !== ""
        implicitWidth: 32
        implicitHeight: 32
        radius: 11
        color: heading.cardColor
        Text {
            anchors.centerIn: parent
            text: heading.glyph
            font.family: heading.panel.theme.popup.iconFont.family
            font.pixelSize: 20
            color: heading.accentColor
        }
    }
    Text {
        id: label
        Layout.fillWidth: true
        elide: Text.ElideRight
        textFormat: Text.PlainText
        color: heading.textColor
        font: heading.titleFont
    }
    PopupPinButton {
        panelWindow: heading.panel
        Layout.preferredWidth: 30
        Layout.preferredHeight: 30
    }
}
