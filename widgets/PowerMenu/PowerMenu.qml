pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"

Item {
    id: powerMenu

    component PopupIcons: QtObject {
        property string energy
        property string clock
        property string user
        property string lock
        property string signout
        property string sleep
        property string hibernate
        property string restart
        property string shutdown
        property string forceRestart
        property string forceShutdown
    }

    component Settings: QtObject {
        required property Theme theme

        property string icon: "\uf8c7"
        property int iconSize: theme.bar.iconFont.pixelSize
        // The buttons, in order, each with its action's icon from popupIcons. Actions: lock, signout, sleep, hibernate,
        // restart, shutdown, force_restart, force_shutdown
        property var buttons: [
            { action: "lock", label: ColorSchemes.translate("common.lock") },
            { action: "signout", label: ColorSchemes.translate("common.signOut") },
            { action: "sleep", label: ColorSchemes.translate("common.sleep") },
            { action: "hibernate", label: ColorSchemes.translate("power.hibernate") },
            { action: "restart", label: ColorSchemes.translate("common.restart") },
            { action: "shutdown", label: ColorSchemes.translate("common.shutDown") }
        ]
        // Your picture, name, email and account type above the buttons
        property bool showUser: true
        property int avatarSize: 48
        property bool showUptime: true
        property int popupWidth: 328
        // The icon on the bar takes the theme's text colour unless the widget file sets it
        property color textColor: theme.colors.critical
        property color menuColor: theme.colors.text
        property color profileColor: theme.colors.accent
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // Profile details, action labels and uptime use the popup font family.
        property font userNameFont
        userNameFont.family: theme.popup.font.family
        userNameFont.pixelSize: 13
        userNameFont.weight: 600
        property font emailFont
        emailFont.family: theme.popup.font.family
        emailFont.pixelSize: 13
        emailFont.weight: 600
        property int buttonIconSize: 23
        property font buttonFont
        buttonFont.family: theme.popup.font.family
        buttonFont.pixelSize: 17
        buttonFont.weight: 600
        property font uptimeFont
        uptimeFont.family: theme.popup.font.family
        uptimeFont.pixelSize: 13
        readonly property PopupIcons popupIcons: PopupIcons {
            energy: "\uea0b"
            clock: "\ue8b5"
            // In place of your picture while there is none
            user: "\uf20b"
            lock: "\ue899"
            signout: "\ue9ba"
            sleep: "\uf159"
            hibernate: "\ue213"
            restart: "\uf053"
            shutdown: "\uf8c7"
            forceRestart: restart
            forceShutdown: shutdown
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool triggerHighlighted: powerButton.containsMouse || popup.visible
    readonly property Settings settings: Settings {
        theme: powerMenu.theme
    }

    implicitWidth: Math.max(34, settings.iconSize)
    implicitHeight: bar.vertical ? Math.max(34, settings.iconSize) : settings.iconSize
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("power.powerMenu")
    Accessible.expanded: popup.visible
    Accessible.onPressAction: open(true)
    Keys.onReturnPressed: open(true)
    Keys.onEnterPressed: open(true)
    Keys.onSpacePressed: open(true)

    function open(keyboard: bool) {
        if (popup.visible) {
            popup.close()
            return
        }
        power.refresh()
        placePopup()
        popup.open()
        if (keyboard)
            actions.itemAt(0)?.actionButton.forceActiveFocus(Qt.TabFocusReason)
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const screen = powerMenu.Screen
        const origin = mapToGlobal(0, 0)
        const gap = theme.popup.gap
        const margin = 8
        const edge = bar.edge
        const x = edge === "left" ? origin.x + width + gap
            : edge === "right" ? origin.x - popup.width - gap : origin.x + width - popup.width
        const y = edge === "bottom" ? origin.y - popup.height - gap
            : edge === "top" ? origin.y + height + gap : origin.y + height - popup.height
        popup.x = Math.round(Math.max(screen.virtualX + margin,
            Math.min(x, screen.virtualX + screen.width - popup.width - margin)))
        popup.y = Math.round(Math.max(screen.virtualY + margin,
            Math.min(y, screen.virtualY + screen.height - popup.height - margin)))
    }

    Component.onDestruction: {
        popup.pendingAction = ""
        popup.hide()
    }

    // force_restart reads popupIcons.forceRestart
    function buttonIcon(action: string): string {
        return settings.popupIcons[action.replace(/_(\w)/g, (match, letter) => letter.toUpperCase())] ?? ""
    }

    function isCritical(action: string): bool {
        return ["restart", "shutdown", "force_restart", "force_shutdown"].includes(action)
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return ColorSchemes.translate("power.uptimeDH").arg(days).arg(hours)
        if (hours > 0)
            return ColorSchemes.translate("power.uptimeHMin").arg(hours).arg(minutes)
        return ColorSchemes.translate("power.uptimeMin").arg(minutes)
    }

    PowerSession {
        id: power
    }

    User {
        id: userProfile
    }

    Rectangle {
        readonly property int sideInset: powerMenu.bar.pillFormat === true ? 6 : 4
        readonly property real outerRadius: powerMenu.bar.pillFormat === true ? radius
            : Math.min(radius, Math.max(0, powerMenu.bar.radius - sideInset))

        anchors.centerIn: parent
        width: powerMenu.bar.vertical ? Math.max(0, parent.width - 2 * sideInset) : parent.width
        height: powerMenu.bar.vertical ? parent.height : Math.max(0, parent.height - 2 * sideInset)
        radius: Math.min(width, height) / 2
        topRightRadius: powerMenu.bar.vertical ? radius : outerRadius
        bottomLeftRadius: powerMenu.bar.vertical ? outerRadius : radius
        bottomRightRadius: outerRadius
        color: powerMenu.triggerHighlighted ? powerMenu.settings.textColor
            : Qt.alpha(powerMenu.settings.textColor, 0.13)
        Behavior on color { ColorAnimation { duration: 125 } }
    }

    function solidTone(base: color, tone: color, amount: real): color {
        return Qt.tint(Qt.rgba(base.r, base.g, base.b, 1), Qt.alpha(tone, amount))
    }

    function accessibleTone(value: color, against: color, toward: color): color {
        return (theme as Themes.FelidbarTheme)?.adjustContrast(value, against, toward) ?? value
    }

    function revealAction(action: Item) {
        const top = action.mapToItem(panel, 0, 0).y
        if (top < viewport.contentY)
            viewport.contentY = top
        else if (top + action.height > viewport.contentY + viewport.height)
            viewport.contentY = Math.min(viewport.contentHeight - viewport.height,
                top + action.height - viewport.height)
    }

    Text {
        id: powerIcon

        anchors.centerIn: parent
        text: powerMenu.settings.icon
        color: powerMenu.triggerHighlighted
            ? ((powerMenu.theme as Themes.FelidbarTheme)?.contrastingText(powerMenu.settings.textColor)
                ?? powerMenu.theme.colors.textOnAccent)
            : powerMenu.settings.textColor
        font.family: powerMenu.settings.iconFont.family
        font.weight: powerMenu.settings.iconFont.weight
        font.variableAxes: powerMenu.settings.iconFont.variableAxes
        font.pixelSize: powerMenu.settings.iconSize

        Behavior on color { ColorAnimation { duration: 125 } }
    }

    MouseArea {
        id: powerButton
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: powerMenu.open(false)
    }

    BarInfoToolTip {
        bar: powerMenu.bar
        anchorItem: powerIcon
        hoverRequested: powerButton.containsMouse && !powerButton.pressed && !popup.visible
        tonalDetail: true
        onAboutToShow: power.refresh()
        text: ColorSchemes.translate("power.powerMenu")
        detail: powerMenu.uptimeText(power.uptime)
    }

    component Glyph: Text {
        font.family: powerMenu.settings.popupIconFont.family
        font.weight: powerMenu.settings.popupIconFont.weight
        font.variableAxes: powerMenu.settings.popupIconFont.variableAxes
        Accessible.ignored: true
    }

    Connections {
        target: powerMenu.Window.window
        function onXChanged() { if (popup.visible) powerMenu.placePopup() }
        function onYChanged() { if (popup.visible) powerMenu.placePopup() }
        function onVisibleChanged() {
            if (!powerMenu.Window.window?.visible) {
                popup.pendingAction = ""
                popup.hide()
            }
        }
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading

        property real reveal: 0
        property string pendingAction: ""

        title: ColorSchemes.translate("common.power")
        width: Math.min(powerMenu.settings.popupWidth, powerMenu.Screen.width - 16)
        height: Math.min(panel.implicitHeight + 2 * viewport.anchors.margins,
            Math.max(1, powerMenu.Screen.desktopAvailableHeight - 64))
        anchor: powerMenu
        theme: powerMenu.theme
        font: powerMenu.settings.buttonFont
        backdropItem: null
        enter: NumberAnimation {
            target: popup
            property: "reveal"
            to: 1
            duration: powerMenu.theme.popup.openDuration
            easing.type: Easing.OutCubic
        }
        exit: NumberAnimation {
            target: popup
            property: "reveal"
            to: 0
            duration: powerMenu.theme.popup.closeDuration
            easing.type: Easing.InCubic
        }
        onHeightChanged: { if (visible) powerMenu.placePopup() }
        onVisibleChanged: {
            if (visible)
                return
            reveal = 0
            viewport.contentY = 0
            const action = pendingAction
            pendingAction = ""
            if (action)
                power.run(action)
        }

        Rectangle {
            id: surface
            readonly property color cardColor: powerMenu.theme.colors.card
            readonly property color secondaryInk: powerMenu.accessibleTone(
                powerMenu.theme.colors.textSecondary, color, powerMenu.settings.menuColor)
            anchors.fill: parent
            radius: (powerMenu.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 24
            border.width: (powerMenu.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: powerMenu.theme.popup.border
            color: ColorSchemes.popupSurface(powerMenu.solidTone(
                powerMenu.theme.popup.background, powerMenu.settings.profileColor, 0.035))
            scale: 0.97 + 0.03 * popup.reveal
            transformOrigin: powerMenu.bar.edge === "bottom" ? Item.BottomRight : Item.TopRight

            Flickable {
                id: viewport

                anchors.fill: parent
                anchors.margins: 14
                clip: true
                contentWidth: width
                contentHeight: panel.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: panel
                width: viewport.width - (viewport.contentHeight > viewport.height ? 8 : 0)
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 11

                    Rectangle {
                        visible: powerMenu.settings.showUser
                        Layout.preferredWidth: powerMenu.settings.avatarSize
                        Layout.preferredHeight: powerMenu.settings.avatarSize
                        radius: width / 2
                        color: powerMenu.solidTone(surface.cardColor, powerMenu.settings.profileColor, 0.23)
                        antialiasing: true

                        Glyph {
                            anchors.centerIn: parent
                            visible: picture.status !== Image.Ready
                            text: powerMenu.settings.popupIcons.user
                            color: powerMenu.accessibleTone(powerMenu.settings.profileColor,
                                parent.color, powerMenu.settings.menuColor)
                            font.pixelSize: Math.round(powerMenu.settings.avatarSize * 0.60)
                        }
                        Image {
                            id: picture
                            anchors.fill: parent
                            anchors.margins: 2
                            source: popup.visible && powerMenu.settings.showUser ? userProfile.picture : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: status === Image.Ready
                            layer.enabled: visible
                            layer.smooth: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: avatarMask
                                // Keep fractional alpha from the antialiased mask.
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }
                        }
                        Rectangle {
                            id: avatarMask
                            anchors.fill: picture
                            radius: width / 2
                            visible: false
                            antialiasing: true
                            layer.enabled: picture.visible
                            layer.smooth: true
                            layer.textureSize: Qt.size(width * 2, height * 2)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            id: panelHeading
                            Layout.fillWidth: true
                            text: popup.title
                            elide: Text.ElideRight
                            font.family: powerMenu.theme.popup.font.family
                            font.pixelSize: 21
                            font.weight: Font.DemiBold
                            color: powerMenu.settings.menuColor
                            Accessible.role: Accessible.Heading
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: powerMenu.settings.showUser
                            text: [userProfile.name || ColorSchemes.translate("power.windowsAccount"),
                                userProfile.accountType].filter(Boolean).join(" · ")
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font: powerMenu.settings.userNameFont
                            color: surface.secondaryInk
                        }
                        Text {
                            visible: powerMenu.settings.showUser && text !== ""
                            Layout.fillWidth: true
                            text: userProfile.email
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font: powerMenu.settings.emailFont
                            color: surface.secondaryInk
                        }
                    }

                    Rectangle {
                        implicitWidth: 36
                        implicitHeight: 36
                        radius: 14
                        color: powerMenu.solidTone(surface.cardColor, powerMenu.settings.profileColor, 0.15)

                        Glyph {
                            anchors.centerIn: parent
                            text: powerMenu.settings.popupIcons.energy
                            color: powerMenu.accessibleTone(powerMenu.settings.profileColor,
                                parent.color, powerMenu.settings.menuColor)
                            font.pixelSize: 22
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Repeater {
                        id: actions
                        model: powerMenu.settings.buttons

                        delegate: ColumnLayout {
                            id: actionRow
                            required property var modelData
                            required property int index
                            readonly property alias actionButton: powerAction
                            readonly property bool critical: powerMenu.isCritical(modelData.action)
                            readonly property color tone: critical ? powerMenu.theme.colors.critical : powerMenu.theme.colors.accent
                            readonly property bool firstInGroup: index === 0
                                || critical !== powerMenu.isCritical(powerMenu.settings.buttons[index - 1].action)
                            readonly property bool lastInGroup: index === powerMenu.settings.buttons.length - 1
                                || critical !== powerMenu.isCritical(powerMenu.settings.buttons[index + 1].action)
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                visible: actionRow.firstInGroup
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                Layout.topMargin: actionRow.index === 0 ? 0 : 9
                                Layout.bottomMargin: 5
                                text: actionRow.critical ? popup.title : ColorSchemes.translate("power.session")
                                font.family: powerMenu.theme.popup.font.family
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: 0.7
                                color: surface.secondaryInk
                                Accessible.role: Accessible.Heading
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: powerAction.implicitHeight + topInset + bottomInset
                                readonly property int topInset: actionRow.firstInGroup ? 7 : 2
                                readonly property int bottomInset: actionRow.lastInGroup ? 7 : 2
                                topLeftRadius: actionRow.firstInGroup ? 17 : 0
                                topRightRadius: topLeftRadius
                                bottomLeftRadius: actionRow.lastInGroup ? 17 : 0
                                bottomRightRadius: bottomLeftRadius
                                color: surface.cardColor

                                Button {
                                    id: powerAction
                                    objectName: `power-${actionRow.modelData.action}`
                                    anchors.fill: parent
                                    anchors.leftMargin: 7
                                    anchors.rightMargin: 7
                                    anchors.topMargin: parent.topInset
                                    anchors.bottomMargin: parent.bottomInset
                                    implicitHeight: 44
                                    leftPadding: 8
                                    rightPadding: 10
                                    topPadding: 0
                                    bottomPadding: 0
                                    text: actionRow.modelData.label ?? actionRow.modelData.action
                                    font: powerMenu.settings.buttonFont
                                    enabled: !popup.closing
                                    onClicked: {
                                        popup.pendingAction = actionRow.modelData.action
                                        popup.close()
                                    }
                                    Keys.onReturnPressed: event => { if (enabled && !event.isAutoRepeat) clicked() }
                                    Keys.onEnterPressed: event => { if (enabled && !event.isAutoRepeat) clicked() }
                                    Keys.onLeftPressed: actions.itemAt(actionRow.index - 1)?.actionButton.forceActiveFocus(Qt.BacktabFocusReason)
                                    Keys.onRightPressed: actions.itemAt(actionRow.index + 1)?.actionButton.forceActiveFocus(Qt.TabFocusReason)
                                    Keys.onUpPressed: actions.itemAt(actionRow.index - 1)?.actionButton.forceActiveFocus(Qt.BacktabFocusReason)
                                    Keys.onDownPressed: actions.itemAt(actionRow.index + 1)?.actionButton.forceActiveFocus(Qt.TabFocusReason)
                                    onActiveFocusChanged: {
                                        if (activeFocus && viewport.contentHeight > viewport.height)
                                            powerMenu.revealAction(powerAction)
                                    }
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }

                                    background: Rectangle {
                                        id: actionSurface
                                        radius: powerAction.down ? 10 : 13
                                        color: powerMenu.solidTone(surface.cardColor,
                                            powerAction.hovered || powerAction.down ? actionRow.tone : powerMenu.settings.menuColor,
                                            powerAction.down ? 0.18 : powerAction.hovered ? 0.12 : 0.055)
                                        border.width: powerAction.visualFocus ? 1 : 0
                                        border.color: powerMenu.settings.menuColor
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                        Behavior on radius { NumberAnimation { duration: 120 } }
                                    }

                                    contentItem: RowLayout {
                                        spacing: 10
                                        Rectangle {
                                            id: iconChip
                                            implicitWidth: 32
                                            implicitHeight: 32
                                            radius: 11
                                            color: powerMenu.solidTone(actionSurface.color, actionRow.tone, 0.14)

                                            Glyph {
                                                anchors.centerIn: parent
                                                text: powerMenu.buttonIcon(actionRow.modelData.action)
                                                font.pixelSize: powerMenu.settings.buttonIconSize
                                                color: powerMenu.accessibleTone(actionRow.tone,
                                                    iconChip.color, powerMenu.settings.menuColor)
                                            }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: powerAction.text
                                            textFormat: Text.PlainText
                                            font: powerAction.font
                                            color: powerMenu.settings.menuColor
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: uptimeCard
                    Layout.fillWidth: true
                    visible: powerMenu.settings.showUptime
                    Layout.topMargin: 2
                    implicitHeight: 35
                    radius: 13
                    color: powerMenu.solidTone(powerMenu.theme.colors.card, powerMenu.settings.profileColor, 0.04)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 15
                        anchors.rightMargin: 15
                        spacing: 10
                        Glyph {
                            Layout.preferredWidth: 20
                            horizontalAlignment: Text.AlignHCenter
                            text: powerMenu.settings.popupIcons.clock
                            font.pixelSize: 18
                            color: powerMenu.settings.profileColor
                        }
                        Text {
                            Layout.fillWidth: true
                            text: powerMenu.uptimeText(power.uptime)
                            font: powerMenu.settings.uptimeFont
                            color: powerMenu.accessibleTone(powerMenu.theme.colors.textSecondary,
                                uptimeCard.color, powerMenu.settings.menuColor)
                            elide: Text.ElideRight
                        }
                    }
                }
            }
            }
        }
    }
}
