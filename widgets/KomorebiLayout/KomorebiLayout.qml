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
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

// Ported from the YASB 2 widget named komorebi_active_layout.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }
    readonly property Preferences.PreferenceFile viewPreference: Preferences.PreferenceFile {
        path: Addon.Storage.file("KomorebiLayout/komorebi-layout-view.txt")
        accepts: mode => mode === "list" || mode === "blocks"
        onSettled: Qt.callLater(root.commitView)
    }
    property string requestedView: ""
    readonly property bool listMode: (requestedView || viewPreference.text.trim()) === "list"

    component Settings: QtObject {
        required property Theme theme

        property int menuWidth: 300
        property color menuColor: theme.popup.background
        property color accentColor: theme.colors.accent
        property color textColor: theme.colors.text
        property color onAccentColor: theme.colors.textOnAccent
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
        property font labelFont
        labelFont.family: theme.popup.font.family
        labelFont.pixelSize: 10
        labelFont.weight: Font.DemiBold
        labelFont.letterSpacing: 1.4
    }

    KomorebiWorkspacesModel {
        id: komorebi
        screenName: root.bar.screenName
    }

    // A command can complete without a native event. The next event supersedes its snapshot.
    property var snapshot: null
    readonly property bool connected: komorebi.connected
    readonly property var nativeWorkspace: komorebi.workspaces.find(ws => ws.active) ?? null
    Connections {
        target: komorebi
        function onDataChanged() {
            root.snapshot = null
            stateQuery.obsolete = true
        }
    }

    Timer {
        interval: 3000
        running: !root.connected
        onTriggered: stateQuery.refresh()
    }

    KomorebiCommand {
        id: stateQuery
        args: ["state"]
        property bool obsolete: false
        property bool queued: false
        function refresh() {
            if (running) {
                queued = true
                return
            }
            queued = false
            obsolete = false
            run()
        }
        onRunningChanged: if (!running && queued) Qt.callLater(refresh)
        onFinished: {
            if (!obsolete && !queued)
                root.snapshot = data
        }
        onFailed: root.snapshot = null
        command: komorebi.connected ? [executable, ...args] : [
            "powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("../../integrations/ReadKomorebiState.ps1").toString()),
            executable
        ]
        format: "json"
        encoding: "utf-8"
        timeout: 2500
    }

    KomorebiCommand {
        id: layoutCommand
        onFinished: stateQuery.refresh()
    }

    KomorebiCommand {
        id: monocleCommand
        args: ["toggle-monocle"]
        onFinished: stateQuery.refresh()
    }

    KomorebiCommand {
        id: pauseCommand
        args: ["toggle-pause"]
        onFinished: stateQuery.refresh()
    }

    KomorebiCommand {
        id: tilingCommand
        args: ["toggle-tiling"]
        onFinished: stateQuery.refresh()
    }

    property bool commandFailed: false
    readonly property bool busy: configQuery.running || serviceCommand.running
    readonly property bool online: connected || !!snapshot?.monitors
    readonly property bool stopped: !online && !!snapshot
    readonly property string activeName: layoutOptions.model.find(option => layoutKey(option[0]) === activeLayoutKey)?.[1] ?? layoutName
    readonly property string statusLabel: online ? activeName
        : ColorSchemes.translate(stopped ? "komorebi.stopped" : "komorebi.unavailable")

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
        onFinished: code => {
            root.commandFailed = code !== 0
            stateQuery.refresh()
        }
        onFailed: {
            root.commandFailed = true
            stateQuery.refresh()
        }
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

    readonly property var workspace: {
        const monitors = snapshot?.monitors
        if (!monitors)
            return nativeWorkspace
        const monitor = monitors.elements?.[komorebi.monitorIndex] ?? monitors.elements?.[monitors.focused]
        const workspaces = monitor?.workspaces
        return workspaces?.elements?.[workspaces.focused] ?? nativeWorkspace
    }
    readonly property string layoutName: {
        const layout = workspace?.layout
        return typeof layout === "string" ? layout : layout?.Default ?? (layout ? "Custom" : "")
    }
    readonly property string activeLayoutKey: layoutKey(layoutName)
    readonly property bool paused: snapshot?.is_paused ?? komorebi.paused
    readonly property bool monocle: workspace?.monocle ?? !!workspace?.monocle_container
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
        stateQuery.refresh()
        viewPreference.refresh()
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

    function setListMode(useList: bool) {
        if (listMode === useList)
            return
        requestedView = useList ? "list" : "blocks"
        commitView()
    }

    function commitView() {
        if (!requestedView || viewPreference.state === "saving" || viewPreference.state === "checking")
            return
        if (requestedView !== viewPreference.text.trim() && viewPreference.writable)
            viewPreference.save(requestedView)
        requestedView = ""
    }

    implicitWidth: Math.ceil(content.implicitWidth)
    implicitHeight: bar.vertical ? 20 + sideLabel.implicitHeight : 26

    component MenuGlyph: Text {
        font.family: root.theme.popup.iconFont.family
        font.weight: root.theme.popup.iconFont.weight
        font.variableAxes: root.theme.popup.iconFont.variableAxes
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    component MenuButton: Button {
        id: button

        property string glyph: ""
        property bool chosen: false
        property bool block: false
        property bool primary: false
        property bool shortcuts: false
        property var diagram: []
        property string trailingGlyph: chosen ? "\ue668" : ""
        readonly property bool filled: chosen && primary
        readonly property color ink: filled ? root.settings.onAccentColor : shortcuts ? root.settings.accentColor : root.settings.textColor
        readonly property color glyphInk: filled ? root.settings.onAccentColor : root.settings.accentColor

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: block ? 50 : shortcuts ? 30 : primary ? 27 : root.listMode ? 26 : 28
        leftPadding: block ? 0 : 12
        rightPadding: block ? 0 : 10
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.48
        font: root.settings.rowFont
        Accessible.checkable: true
        Accessible.checked: chosen
        Accessible.name: text

        ToolTip {
            id: hint
            parent: button
            visible: button.hovered && (button.block || caption.truncated) && layoutMenu.visible
            delay: 400
            text: button.text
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
            radius: button.block ? 14 : button.filled || button.shortcuts ? height / 2 : 9
            color: button.filled
                ? Qt.tint(root.settings.accentColor, Qt.alpha(button.ink, button.down ? 0.20 : button.hovered ? 0.11 : 0))
                : button.hovered || button.down ? root.settings.hoverColor
                : button.chosen || button.shortcuts ? root.settings.selectedColor : root.settings.cardColor
            border.width: button.visualFocus ? 1 : 0
            border.color: button.glyphInk
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        contentItem: RowLayout {
            spacing: 9

            Item {
                visible: button.primary
                Layout.fillWidth: button.block
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                Item {
                    anchors.centerIn: parent
                    width: 24
                    height: 18
                    scale: button.block ? 28 / 24 : 20 / 24
                    Repeater {
                        model: button.diagram
                        delegate: Rectangle {
                            required property int index
                            required property var modelData
                            x: modelData[0]
                            y: modelData[1]
                            width: modelData[2]
                            height: modelData[3]
                            radius: 1.5
                            color: button.glyphInk
                            opacity: index === 0 ? 1 : 0.56
                        }
                    }
                }
            }

            MenuGlyph {
                visible: button.glyph !== ""
                Layout.preferredWidth: 16
                text: button.glyph
                color: button.glyphInk
            }

            Text {
                id: caption
                visible: !button.block
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: button.text
                textFormat: Text.PlainText
                color: button.ink
                font.family: button.font.family
                font.pixelSize: button.font.pixelSize
                font.weight: button.filled || button.shortcuts ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                visible: button.filled && !button.block
                implicitHeight: 19
                implicitWidth: badge.implicitWidth + 18
                radius: height / 2
                color: Qt.alpha(button.ink, 0.14)
                Text {
                    id: badge
                    anchors.centerIn: parent
                    text: ColorSchemes.translate("komorebi.active")
                    font.family: button.font.family
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: button.ink
                }
            }
            MenuGlyph {
                visible: !button.primary && button.trailingGlyph !== ""
                Layout.preferredWidth: 16
                text: button.trailingGlyph
                font.pixelSize: button.shortcuts ? 19 : 15
                color: button.glyphInk
            }
        }
    }

    component Section: RowLayout {
        required property string title
        Layout.fillWidth: true
        Layout.preferredHeight: 16
        spacing: 7
        Text {
            text: parent.title
            font.family: root.settings.rowFont.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: root.settings.secondaryTextColor
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Qt.alpha(root.settings.secondaryTextColor, 0.18)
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
        Layout.preferredWidth: operation === "reload" ? 107 : 82
        Layout.minimumWidth: 0
        implicitHeight: 32
        enabled: !root.busy && (operation === "start" ? root.stopped : root.online)
        opacity: enabled ? 1 : 0.56
        padding: 0
        onClicked: root.manage(operation)
        background: Rectangle {
            radius: action.down ? 8 : 13
            color: action.enabled ? action.fill : root.settings.cardColor
            border.width: action.visualFocus ? 1 : 0
            border.color: action.ink
        }
        contentItem: Item {
            Row {
                anchors.centerIn: parent
                spacing: 4
                MenuGlyph {
                    anchors.verticalCenter: parent.verticalCenter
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
        padding: 10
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

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 3
                Layout.preferredHeight: 40
                spacing: 6

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 2

                    Text {
                        text: ColorSchemes.translate("komorebi.komorebi")
                        color: root.settings.accentColor
                        font: root.settings.labelFont
                    }

                    Text {
                        id: headerTitle
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        readonly property string heading: ColorSchemes.translate("komorebi.activeLayout")
                        text: !root.online ? root.statusLabel : root.listMode ? heading
                            : fullTitle.advanceWidth <= width ? fullTitle.text : root.activeName
                        TextMetrics {
                            id: fullTitle
                            font: root.settings.titleFont
                            text: headerTitle.heading + ": " + root.activeName
                        }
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

                Rectangle {
                    implicitWidth: viewOptions.implicitWidth + 6
                    implicitHeight: viewOptions.implicitHeight + 6
                    radius: height / 2
                    color: root.settings.cardColor

                    Row {
                        id: viewOptions
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: [ColorSchemes.translate("common.list"), ColorSchemes.translate("komorebi.gridView")]

                            delegate: Button {
                                id: viewOption
                                required property int index
                                required property string modelData
                                readonly property bool useList: index === 0
                                readonly property bool selected: root.listMode === useList

                                text: modelData
                                font: root.settings.rowFont
                                implicitWidth: 59
                                implicitHeight: 26
                                leftPadding: 0
                                rightPadding: 0
                                topPadding: 0
                                bottomPadding: 0
                                Accessible.role: Accessible.RadioButton
                                Accessible.checkable: true
                                Accessible.checked: selected
                                onClicked: root.setListMode(useList)
                                HoverHandler { cursorShape: Qt.PointingHandCursor }

                                contentItem: Text {
                                    text: viewOption.text
                                    font: viewOption.font
                                    color: viewOption.selected ? root.settings.onAccentColor : root.settings.textColor
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    radius: height / 2
                                    color: viewOption.selected ? root.settings.accentColor
                                        : viewOption.hovered ? root.settings.hoverColor : "transparent"
                                    border.width: viewOption.visualFocus ? 1 : 0
                                    border.color: viewOption.selected ? root.settings.onAccentColor : root.settings.accentColor
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                            }
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                enabled: root.online && !root.busy
                columns: root.listMode ? 1 : 4
                columnSpacing: 4
                rowSpacing: root.listMode ? 2 : 4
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

                    delegate: MenuButton {
                        required property var modelData
                        diagram: modelData[2]
                        text: modelData[1]
                        chosen: root.activeLayoutKey === root.layoutKey(modelData[0])
                        block: !root.listMode
                        primary: true

                        onClicked: root.chooseLayout(modelData[0])
                    }
                }
            }

            Section { title: ColorSchemes.translate("komorebi.modes") }

            ColumnLayout {
                Layout.fillWidth: true
                enabled: root.online && !root.busy
                spacing: 2

                MenuButton {
                    glyph: "\ue8ec"
                    text: ColorSchemes.translate("komorebi.toggleTiling")
                    chosen: root.tiling
                    onClicked: {
                        tilingCommand.run()
                        layoutMenu.close()
                    }
                }

                MenuButton {
                    glyph: "\ue5d0"
                    text: ColorSchemes.translate("komorebi.toggleMonocleMode")
                    chosen: root.monocle
                    onClicked: {
                        monocleCommand.run()
                        layoutMenu.close()
                    }
                }

                MenuButton {
                    glyph: root.paused ? "\ue037" : "\ue034"
                    text: root.paused ? ColorSchemes.translate("komorebi.resumeKomorebi") : ColorSchemes.translate("komorebi.pauseKomorebi")
                    chosen: root.paused
                    onClicked: {
                        pauseCommand.run()
                        layoutMenu.close()
                    }
                }
            }

            MenuButton {
                shortcuts: true
                text: ColorSchemes.translate("komorebi.whkdHotkeys")
                trailingGlyph: "\ue5cc"
                Accessible.checkable: false
                onClicked: {
                    layoutMenu.openShortcutsAfterClose = true
                    layoutMenu.close()
                }
            }

            Section { title: ColorSchemes.translate("gettingStarted.komorebi") }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                ServiceButton { operation: "start"; glyph: "\ue037"; text: ColorSchemes.translate("komorebi.start") }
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
