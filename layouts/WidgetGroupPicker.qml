pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes

ComboBox {
    id: picker

    required property Theme theme
    required property real panelHeight

    component Glyph: Text {
        font.family: picker.theme.popup.iconFont.family
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    Layout.preferredWidth: 112
    implicitHeight: 34
    leftPadding: 11
    rightPadding: 31
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true

    background: Rectangle {
        radius: 12
        color: picker.down ? picker.theme.colors.controlPressed
            : picker.hovered ? picker.theme.colors.controlHover : picker.theme.colors.background
        border.width: picker.visualFocus ? 2 : 1
        border.color: picker.visualFocus || picker.popup.visible ? picker.theme.colors.accent
            : picker.theme.colors.cardBorder
    }

    contentItem: Text {
        text: picker.displayText
        font: picker.font
        color: picker.enabled ? picker.theme.colors.text : picker.theme.colors.textDisabled
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }

    indicator: Glyph {
        x: picker.width - width - 8
        y: (picker.height - height) / 2
        width: 18
        height: 18
        text: picker.popup.visible ? "\ue5ce" : "\ue5cf"
        color: picker.popup.visible ? picker.theme.colors.accent : picker.theme.colors.textSecondary
    }

    delegate: ItemDelegate {
        id: option

        required property int index
        readonly property bool selected: index === picker.currentIndex
        width: ListView.view.width
        implicitHeight: groupPopup.optionHeight
        leftPadding: 8
        rightPadding: 7
        topPadding: 0
        bottomPadding: 0
        text: picker.textAt(index)
        font: picker.font
        highlighted: index === picker.highlightedIndex
        hoverEnabled: true
        Accessible.name: text

        background: Rectangle {
            radius: 8
            color: option.selected ? picker.theme.colors.accent
                : option.down ? picker.theme.colors.controlPressed
                : option.highlighted || option.hovered ? picker.theme.colors.controlHover : picker.theme.colors.card
            border.width: option.selected && (option.highlighted || option.hovered) ? 1 : 0
            border.color: picker.theme.colors.textOnAccent
        }

        contentItem: RowLayout {
            spacing: 3
            Text {
                Layout.fillWidth: true
                text: option.text
                elide: Text.ElideRight
                font: option.font
                color: option.selected ? picker.theme.colors.textOnAccent : picker.theme.colors.text
            }
            Glyph {
                visible: option.selected
                text: "\ue86c"
                color: picker.theme.colors.textOnAccent
            }
        }
    }

    popup: Popup {
        id: groupPopup

        readonly property int optionHeight: 30
        popupType: Popup.Window
        width: picker.width
        leftPadding: 4
        rightPadding: 4
        topPadding: 4
        bottomPadding: 4
        implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onAboutToShow: {
            const bottom = picker.mapToItem(null, 0, picker.height).y
            y = bottom + implicitHeight + 4 > picker.panelHeight ? -implicitHeight - 4 : picker.height + 4
        }

        background: Rectangle {
            radius: 12
            color: picker.theme.colors.card
            border.width: 1
            border.color: picker.theme.colors.cardBorder
        }

        contentItem: ListView {
            implicitHeight: picker.count * groupPopup.optionHeight + Math.max(0, picker.count - 1) * spacing
            spacing: 2
            model: picker.delegateModel
            currentIndex: picker.highlightedIndex
            interactive: false
            clip: true
        }
    }
}
