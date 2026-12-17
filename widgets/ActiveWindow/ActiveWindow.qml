import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"

Item {
    id: activeWindow

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool compact: bar.vertical || bar.compactWindow
    property bool titleVisible: !compact
    onCompactChanged: titleVisible = !compact

    readonly property bool shown: tracker.hasWindow
    readonly property string shortTitle: {
        const characters = Array.from(tracker.text)
        return characters.length > 32 ? characters.slice(0, 32).join("") + "..." : tracker.text
    }

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: shown ? (bar.vertical && windowIcon.visible ? 18 : row.implicitHeight) : 0
    visible: shown

    ActiveWindowTracker {
        id: tracker

        screenName: activeWindow.bar.screenName
        label: "{win[title]}"
        noWindowLabel: ""
        monitorExclusive: false
    }

    Row {
        id: row

        anchors.horizontalCenter: activeWindow.bar.vertical ? parent.horizontalCenter : undefined
        height: parent.height
        spacing: activeWindow.titleVisible ? 6 : 0

        Image {
            id: windowIcon

            width: 13
            height: 13
            anchors.verticalCenter: parent.verticalCenter
            // Align the app icon optically with the title's visible text.
            anchors.verticalCenterOffset: activeWindow.titleVisible ? 1 : 0
            source: tracker.icon
            sourceSize: Qt.size(width, height)
            visible: tracker.icon !== ""
            opacity: windowArea.containsMouse ? 0.78 : 1

            Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        }

        Label {
            visible: activeWindow.titleVisible
            anchors.verticalCenter: parent.verticalCenter
            // The title's ink sits below the app icon inside the pill.
            anchors.verticalCenterOffset: activeWindow.bar.pillFormat === true ? -1 : 0
            text: activeWindow.shortTitle
            textFormat: Text.PlainText
            color: titleHover.color
            font: activeWindow.theme.bar.font

            BarIconHover {
                id: titleHover
                theme: activeWindow.theme
                baseColor: activeWindow.theme.colors.accent
                hovered: windowArea.containsMouse
            }
        }
    }

    MouseArea {
        id: windowArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: activeWindow.titleVisible = !activeWindow.titleVisible
    }

    BarInfoToolTip {
        bar: activeWindow.bar
        anchorItem: windowIcon.visible ? windowIcon : activeWindow
        hoverRequested: windowArea.containsMouse && !windowArea.pressed && text !== ""
            && (!activeWindow.titleVisible || activeWindow.shortTitle !== text)
        maximumWidth: 440
        wrapTitle: true
        iconSource: tracker.icon
        badgeGlyph: "\ue8c6"
        text: tracker.text
    }
}
