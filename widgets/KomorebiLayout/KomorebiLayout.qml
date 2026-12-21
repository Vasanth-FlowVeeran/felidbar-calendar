pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../integrations"
import "../../themes/ColorSchemes"

// Ported from the YASB 2 widget named komorebi_active_layout.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }

    component Settings: QtObject {
        required property Theme theme

        property int menuWidth: 248
        property color menuColor: theme.popup.background
        property color accentColor: theme.colors.accent
        property color textColor: theme.colors.text
        property color hoverColor: theme.colors.controlHover
        property color cardColor: Qt.tint(menuColor, Qt.alpha(accentColor, 0.09))
        property color selectedColor: Qt.tint(cardColor, Qt.alpha(accentColor, 0.22))
        property color secondaryTextColor: theme.colors.textSecondary
        property font rowFont
        rowFont.family: theme.menu.font.family
        rowFont.pixelSize: 13
        property font titleFont
        titleFont.family: theme.popup.font.family
        titleFont.pixelSize: 17
        titleFont.weight: Font.Bold
    }

    KomorebiWorkspacesModel {
        id: komorebi
        screenName: root.bar.screenName
    }

    KomorebiCommand {
        id: versionCheck
        args: ["--version"]
        shell: false
        timeout: 4000
        Component.onCompleted: run()
    }

    KomorebiCommand {
        id: layoutCommand
    }

    KomorebiCommand {
        id: monocleCommand
        args: ["toggle-monocle"]
    }

    KomorebiCommand {
        id: pauseCommand
        args: ["toggle-pause"]
    }

    KomorebiCommand {
        id: tilingCommand
        args: ["toggle-tiling"]
    }

    property bool commandFailed: false
    readonly property bool busy: configQuery.running || serviceCommand.running
    readonly property bool online: komorebi.connected
    readonly property bool installed: online || versionCheck.output.trim() !== ""
    readonly property bool stopped: installed && !online
    readonly property string activeName: layoutOptions.model.find(option => layoutKey(option[0]) === activeLayoutKey)?.[1] ?? layoutName
    readonly property string statusLabel: online ? activeName
        : ColorSchemes.translate("komorebi.stopped")

    // The legacy reload command does not apply a static JSON configuration.
    KomorebiCommand {
        id: configQuery
        args: ["configuration"]
        shell: false
        timeout: 4000
        onFinished: code => {
            const path = String(output ?? "").trim()
            if (code !== 0 || !root.online || !path || !FileStore.exists(path)) {
                root.commandFailed = true
                return
            }
            serviceCommand.args = ["replace-configuration", path]
            serviceCommand.run()
        }
        onFailed: root.commandFailed = true
    }

    KomorebiCommand {
        id: serviceCommand
        shell: false
        timeout: 12000
        onFinished: root.commandFailed = false
        onFailed: root.commandFailed = true
    }

    function manage(action: string) {
        if (busy || (action === "start" ? !stopped : !online))
            return
        commandFailed = false
        if (action === "reload")
            configQuery.run()
        else {
            serviceCommand.args = [action]
            serviceCommand.run()
        }
    }

    readonly property var workspace: komorebi.workspaces.find(ws => ws.active) ?? null
    readonly property string layoutName: workspace?.layout ?? ""
    readonly property string activeLayoutKey: layoutKey(layoutName)
    readonly property bool paused: komorebi.paused
    readonly property bool monocle: workspace?.monocle ?? false
    readonly property bool tiling: workspace?.tile ?? false

    function layoutKey(layout: string): string {
        return layout.toLowerCase().replace(/[-_ ]/g, "")
    }

    function layoutIcon(layout) {
        const name = layoutKey(layout)
        if (name === "bsp")
            return "\ue66b"
        if (name === "columns")
            return "\ue8ec"
        if (name === "rows")
            return "\uf101"
        if (name === "grid")
            return "\ue9b0"
        if (name === "scrolling")
            return "\ue8eb"
        if (name === "verticalstack" || name === "ultrawideverticalstack")
            return "\uf114"
        if (name === "horizontalstack")
            return "\ue8e9"
        if (name === "rightmainverticalstack")
            return "\uf7e4"
        return "\ue66b"
    }

    function chooseLayout(layout) {
        layoutCommand.args = ["change-layout", layout]
        layoutCommand.run()
        layoutMenu.close()
    }

    function openMenu() {
        if (whkdPopup?.visible)
            return
        layoutMenu.open()
    }

    function openWhkdPopup() {
        if (!whkdPopup)
            whkdPopup = shortcutsComponent.createObject(root) as WhkdHotkeysPopup
        if (!whkdPopup || whkdPopup.visible)
            return
        const origin = mapToGlobal(0, 0)
        const gap = theme.popup.gap
        const px = bar.edge === "right" ? origin.x - whkdPopup.width - gap
            : bar.edge === "left" ? origin.x + width + gap : origin.x
        const py = bar.edge === "bottom" ? origin.y - whkdPopup.height - gap
            : bar.edge === "top" ? origin.y + height + gap : origin.y
        whkdPopup.x = Math.round(Math.max(Screen.virtualX + 8,
            Math.min(px, Screen.virtualX + Screen.width - whkdPopup.width - 8)))
        whkdPopup.y = Math.round(Math.max(Screen.virtualY + 8,
            Math.min(py, Screen.virtualY + Math.min(Screen.height, Screen.desktopAvailableHeight) - whkdPopup.height - 8)))
        whkdPopup.open()
    }

    Component.onDestruction: whkdPopup?.hide()

    visible: installed
    implicitWidth: installed ? Math.ceil(content.implicitWidth) : 0
    implicitHeight: !installed ? 0 : bar.vertical ? 20 + sideLabel.implicitHeight : 26

    component MenuGlyph: Text {
        font.family: root.theme.popup.iconFont.family
        font.weight: root.theme.popup.iconFont.weight
        font.variableAxes: root.theme.popup.iconFont.variableAxes
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    component Tile: Button {
        id: button
        property bool chosen: false
        property string hintText: text
        property bool layoutTile: false
        property string glyph: ""
        readonly property color ink: layoutTile && chosen ? root.theme.colors.textOnAccent
            : (root.theme as Themes.FelidbarTheme)?.adjustContrast(root.settings.accentColor,
                surface.color.a > 0 ? surface.color : root.settings.menuColor, root.settings.textColor) ?? root.settings.textColor

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: layoutTile ? 38 : 44
        leftInset: layoutTile ? 4 : 0
        rightInset: leftInset
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.48
        Accessible.checkable: true
        Accessible.checked: chosen
        Accessible.name: hintText

        ToolTip {
            id: hint
            parent: button
            visible: (button.hovered || button.visualFocus) && layoutMenu.visible
            delay: 400
            text: button.hintText
            padding: 6
            horizontalPadding: 9
            contentItem: Text {
                text: hint.text
                font: root.settings.rowFont
                color: root.settings.textColor
            }
            background: Rectangle {
                radius: 9
                color: root.settings.menuColor
                border.color: root.theme.colors.cardBorder
            }
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        background: Rectangle {
            id: surface
            radius: button.down ? 8 : 13
            color: button.chosen
                ? button.layoutTile ? root.settings.accentColor : root.settings.selectedColor
                : button.hovered || button.down ? root.settings.hoverColor
                : button.layoutTile ? "transparent" : root.settings.cardColor
            border.width: button.visualFocus ? 2 : 0
            border.color: button.ink
        }

        contentItem: Item {
            Column {
                anchors.centerIn: parent
                spacing: 1
                MenuGlyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: button.chosen ? "\ue5ca" : button.glyph
                    color: button.ink
                    font.pixelSize: 17
                }
                Text {
                    text: button.text
                    color: button.Accessible.checkable ? root.settings.textColor : button.ink
                    font.family: root.settings.rowFont.family
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    component ServiceButton: Button {
        id: action
        required property string operation
        required property string glyph
        readonly property color tone: operation === "stop" ? root.theme.colors.critical : root.settings.accentColor
        readonly property color fill: Qt.tint(root.settings.menuColor, Qt.alpha(tone, hovered ? 0.23 : 0.14))
        readonly property color ink: !enabled ? root.settings.secondaryTextColor
            : (root.theme as Themes.FelidbarTheme)?.adjustContrast(tone, fill, root.settings.textColor) ?? root.settings.textColor
        Layout.fillWidth: true
        Layout.preferredWidth: implicitContentWidth + 8
        Layout.minimumWidth: 0
        implicitHeight: 30
        enabled: !root.busy && (operation === "start" ? root.stopped : root.online)
        opacity: enabled ? 1 : 0.56
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        onClicked: {
            if (operation === "pause") {
                pauseCommand.run()
                layoutMenu.close()
            } else {
                root.manage(operation)
            }
        }
        background: Rectangle {
            radius: action.down ? 8 : height / 2
            color: action.enabled ? action.fill : root.settings.cardColor
            border.width: action.visualFocus ? 1 : 0
            border.color: action.ink
        }
        contentItem: Item {
            implicitWidth: serviceLabel.implicitWidth
            Row {
                id: serviceLabel
                anchors.centerIn: parent
                spacing: 2
                MenuGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 14
                    text: action.glyph
                    color: action.ink
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: action.text
                    color: action.ink
                    font.family: root.settings.rowFont.family
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    Row {
        id: content
        anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
        height: root.height - sideLabel.implicitHeight
        spacing: 4

        Text {
            id: layoutGlyph

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.activeLayoutKey === "columns" ? 0 : 1
            text: root.layoutIcon(root.layoutName)
            color: layoutHover.color
            font.family: root.theme.bar.iconFont.family
            font.weight: root.theme.bar.iconFont.weight
            font.variableAxes: root.theme.bar.iconFont.variableAxes
            // Columns has a shorter drawing than the other layout glyphs.
            font.pixelSize: root.activeLayoutKey === "columns" ? 20 : 19

            BarIconHover {
                id: layoutHover
                theme: root.theme
                baseColor: root.online ? root.theme.colors.accent : root.theme.colors.textSecondary
                hovered: layoutArea.containsMouse
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.paused && root.bar.widgetText.KomorebiLayout && !root.bar.vertical
            text: ColorSchemes.translate("komorebi.paused")
            textFormat: Text.PlainText
            color: layoutHover.color
            font: root.theme.bar.font
        }
    }

    SideBarLabel {
        id: sideLabel
        text: root.paused && root.bar.vertical && root.bar.widgetText.KomorebiLayout
            ? ColorSchemes.translate("komorebi.paused") : ""
        sideways: true
        labelFont: root.theme.bar.font
        ink: layoutHover.color
    }

    MouseArea {
        id: layoutArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                if (layoutMenu.visible)
                    layoutMenu.close()
                else
                    root.openMenu()
            }
            else if (!root.online || root.busy)
                return
            else if (mouse.button === Qt.MiddleButton)
                monocleCommand.run()
            else
                pauseCommand.run()
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: layoutGlyph
        hoverRequested: layoutArea.containsMouse && !layoutArea.pressed && !layoutMenu.visible && !root.whkdPopup?.visible
        tonalDetail: true
        text: ColorSchemes.translate("komorebi.activeLayout")
        detail: root.statusLabel
    }

    HoverHandler { id: triggerHover }

    Popup {
        id: layoutMenu
        property point dragOffset: Qt.point(0, 0)
        property bool openShortcutsAfterClose: false

        Component.onCompleted: Qt.callLater(() => (root.bar as Layouts.PopupWatchingBar)?.watchCustomPopup(layoutMenu, {
            triggerHovered: Qt.binding(() => triggerHover.hovered),
            popupHovered: Qt.binding(() => panelHover.hovered),
            popupVisible: Qt.binding(() => layoutMenu.visible),
            openPreview: () => root.openMenu(),
            closePreview: () => layoutMenu.close()
        }))
        parent: root
        popupType: Popup.Window
        readonly property PopupGraphics graphics: PopupGraphics { popup: layoutMenu }
        width: root.settings.menuWidth
        height: Math.min(menuContent.implicitHeight + 2 * padding,
            root.Screen.desktopAvailableHeight - (root.bar.vertical ? 0 : root.bar.height) - 16)
        x: layoutMenu.dragOffset.x + (root.bar.edge === "right" ? -width - root.theme.popup.gap
            : root.bar.edge === "left" ? root.width + root.theme.popup.gap : 0)
        y: layoutMenu.dragOffset.y + (root.bar.edge === "bottom" ? -height - root.theme.popup.gap
            : root.bar.edge === "top" ? root.height + root.theme.popup.gap : 0)
        padding: 12
        leftPadding: padding
        rightPadding: padding
        topPadding: padding
        bottomPadding: padding
        margins: 8
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onOpened: {
            viewport.contentY = 0
            contentItem.Window.window?.requestActivate()
        }
        onClosed: {
            dragOffset = Qt.point(0, 0)
            if (openShortcutsAfterClose)
                Qt.callLater(root.openWhkdPopup)
            openShortcutsAfterClose = false
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.theme.menu.openDuration }
        }

        background: Rectangle {
            color: ColorSchemes.popupSurface(root.settings.menuColor)
            radius: (root.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 24
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
        }

        contentItem: Flickable {
            id: viewport
            clip: true
            contentWidth: width
            contentHeight: menuContent.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            HoverHandler { id: panelHover }
            ColumnLayout {
            id: menuContent
            width: viewport.width
            spacing: 4

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.preferredHeight: 37
                spacing: 0

                RowLayout {
                    spacing: 5
                    Rectangle {
                        implicitWidth: 6
                        implicitHeight: 6
                        radius: 3
                        color: !root.online ? root.theme.colors.critical
                            : root.paused ? root.theme.colors.warning : root.theme.colors.success
                    }
                    Text {
                        text: ColorSchemes.translate("gettingStarted.komorebi")
                        color: root.settings.secondaryTextColor
                        font.family: root.settings.rowFont.family
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.statusLabel
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.textColor
                    font: root.settings.titleFont
                    PopupDragArea {
                        onMoved: (dx, dy) => layoutMenu.dragOffset = Qt.point(
                            layoutMenu.dragOffset.x + dx, layoutMenu.dragOffset.y + dy)
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                enabled: root.online && !root.busy
                columns: 4
                columnSpacing: 4
                rowSpacing: 4
                uniformCellWidths: true

                Repeater {
                    id: layoutOptions
                    model: [
                        // Each miniature uses a 24 x 18 coordinate system, primary pane first.
                        ["bsp", ColorSchemes.translate("komorebi.bsp"), [[0,0,12,18],[14,0,10,8],[14,10,10,8]]],
                        ["columns", ColorSchemes.translate("komorebi.columns"), [[0,0,7,18],[9,0,6,18],[17,0,7,18]]],
                        ["rows", ColorSchemes.translate("komorebi.rows"), [[0,0,24,5],[0,7,24,4],[0,13,24,5]]],
                        ["grid", ColorSchemes.translate("komorebi.grid"), [[0,0,11,8],[13,0,11,8],[0,10,11,8],[13,10,11,8]]],
                        ["vertical-stack", ColorSchemes.translate("komorebi.verticalStack"), [[0,0,14,18],[16,0,8,5],[16,7,8,4],[16,13,8,5]]],
                        ["horizontal-stack", ColorSchemes.translate("komorebi.horizontalStack"), [[0,0,24,10],[0,12,7,6],[9,12,6,6],[17,12,7,6]]],
                        ["ultrawide-vertical-stack", ColorSchemes.translate("komorebi.ultrawideVerticalStack"), [[7,0,10,18],[0,0,5,18],[19,0,5,8],[19,10,5,8]]],
                        ["right-main-vertical-stack", ColorSchemes.translate("komorebi.stackMainOnTheRight"), [[10,0,14,18],[0,0,8,5],[0,7,8,4],[0,13,8,5]]]
                    ]

                    delegate: Tile {
                        id: choice
                        required property var modelData
                        layoutTile: true
                        text: modelData[1]
                        chosen: root.activeLayoutKey === root.layoutKey(modelData[0])
                        onClicked: root.chooseLayout(modelData[0])
                        contentItem: Item {
                            Item {
                                anchors.centerIn: parent
                                width: 24
                                height: 18
                                scale: 22 / 24
                                Repeater {
                                    model: choice.modelData[2]
                                    delegate: Rectangle {
                                        required property int index
                                        required property var modelData
                                        x: modelData[0]
                                        y: modelData[1]
                                        width: modelData[2]
                                        height: modelData[3]
                                        radius: 1.5
                                        color: choice.ink
                                        opacity: index === 0 ? 1 : 0.62
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5
                spacing: 4
                Tile {
                    enabled: root.online && !root.busy
                    glyph: "\ue8ec"
                    text: ColorSchemes.translate("komorebi.tiling")
                    chosen: root.tiling
                    onClicked: {
                        tilingCommand.run()
                        layoutMenu.close()
                    }
                }
                Tile {
                    enabled: root.online && !root.busy
                    glyph: "\ue5d0"
                    text: ColorSchemes.translate("komorebi.monocle")
                    chosen: root.monocle
                    onClicked: {
                        monocleCommand.run()
                        layoutMenu.close()
                    }
                }
                Tile {
                    Accessible.checkable: false
                    glyph: "\ue312"
                    text: ColorSchemes.translate("komorebi.whkd")
                    hintText: ColorSchemes.translate("komorebi.whkdHotkeys")
                    onClicked: {
                        layoutMenu.openShortcutsAfterClose = true
                        layoutMenu.close()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5
                spacing: 4
                ServiceButton {
                    operation: root.online ? "pause" : "start"
                    glyph: root.online && !root.paused ? "\ue034" : "\ue037"
                    text: ColorSchemes.translate(!root.online ? "komorebi.start" : root.paused ? "komorebi.resume" : "common.pause")
                }
                ServiceButton { operation: "stop"; glyph: "\ue047"; text: ColorSchemes.translate("komorebi.stop") }
                ServiceButton { operation: "reload"; glyph: "\ue5d5"; text: ColorSchemes.translate("komorebi.reload") }
            }
            Text {
                visible: root.commandFailed
                Layout.fillWidth: true
                text: ColorSchemes.translate("komorebi.commandFailed")
                font: root.settings.rowFont
                color: root.theme.colors.critical
                wrapMode: Text.Wrap
            }
            }
        }
    }

    property WhkdHotkeysPopup whkdPopup: null
    Component {
        id: shortcutsComponent
        WhkdHotkeysPopup {
            id: shortcutsPanel
            property bool returnToLayout: false
            anchor: root
            theme: root.theme
            width: Math.min(448, Math.max(260, root.Screen.width - 16))
            height: Math.min(492, Math.max(245, root.Screen.desktopAvailableHeight * 0.7))
            onBackRequested: {
                returnToLayout = true
                close()
            }
            onVisibleChanged: {
                if (!visible && returnToLayout) {
                    returnToLayout = false
                    Qt.callLater(root.openMenu)
                }
            }
            readonly property Timer unload: Timer {
                interval: 10000
                running: !shortcutsPanel.visible && !shortcutsPanel.busy
                onTriggered: {
                    root.whkdPopup = null
                    shortcutsPanel.destroy()
                }
            }
        }
    }
}
