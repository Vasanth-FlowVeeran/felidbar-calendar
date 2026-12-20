pragma ComponentBehavior: Bound

// Todo: tasks on the bar, split into Open and Completed. Right-click a task, or use its ... button, to edit it, set its
// date or priority, or delete it.
import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../components/Records"
import "../../themes/ColorSchemes"

Item {
    id: root

    component Icons: QtObject {
        property string todo
        property string previous
        property string next
    }

    component Settings: QtObject {
        required property Theme theme

        // Use an explicit tasks file, or leave this empty to use the widget's DataFolder.
        property string file: ""
        // Text beside the icon when the count is shown; {open} uses a localized task label by default
        property string label: "{open}"
        property bool hideEmptyLabel: true
        // A toast once a day for tasks due today or tomorrow
        property bool reminders: true
        property bool tooltip: true
        // Keys that open the popup, such as "alt+shift+t"; "" for none
        property string hotkey: ""
        // How a due date other than yesterday, today or tomorrow is shown
        property string dateFormat: "d MMM"
        property string createdDateFormat: "d MMM, HH:mm"
        property string dateLocale: ColorSchemes.localeName
        property color textColor: theme.colors.accent
        property color overdueColor: theme.colors.warning
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: 20
        readonly property Icons icons: Icons {
            todo: "\ue6b1"
            previous: "\ue5cb"
            next: "\ue5cc"
        }
        property int popupWidth: panelStyle.panelWidth
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color cardColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.10))
        property color taskCardColor: theme.colors.controlHover
        property color tonalColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.20))
        property color accentColor: theme.colors.accent
        // The Open and Completed buttons: the one that is on, and the other under the pointer
        property color viewHoverColor: Qt.tint(tonalColor, Qt.alpha(accentColor, 0.06))
        property color todayColor: theme.colors.accent
        property color onAccentColor: theme.colors.textOnAccent
        property color highColor: theme.colors.critical
        property color lowColor: theme.colors.warning
        readonly property bool lightSurface: 0.21 * popupColor.r + 0.72 * popupColor.g + 0.07 * popupColor.b > 0.5
        readonly property color overdueInk: lightSurface ? Qt.tint(overdueColor, Qt.alpha(popupTextColor, 0.70)) : overdueColor
        property int dateWidth: 100
        property real popupRadius: panelStyle.panelRadius
        property real popupGap: theme.popup.gap
        // Where the popup opens, in pixels from the screen's top and right edges; -1 for next to the widget
        property int popupTop: -1
        property int popupRight: -1
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: panelStyle.titleSize
        popupTitleFont.weight: 700
        property font groupFont
        groupFont.family: theme.popup.font.family
        groupFont.pixelSize: 13
        groupFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 12
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int menuWidth: 190
        property color menuColor: popupColor
        property color menuBorderColor: theme.colors.cardBorder
        property color menuTextColor: theme.colors.text
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    component FelidButton: Button {
        id: viewButton

        property bool primary: false
        property bool textOnly: false
        property string leadingGlyph: ""
        property color fillColor: root.settings.accentColor
        readonly property bool emphasized: checked || primary
        readonly property color labelColor: !enabled ? root.settings.popupTertiaryTextColor
            : emphasized ? root.settings.onAccentColor
            : textOnly ? root.settings.accentColor : root.settings.popupTextColor

        leftPadding: 16
        rightPadding: 16
        topPadding: 7
        bottomPadding: 7
        implicitHeight: 42
        font: root.settings.popupFont

        background: Rectangle {
            radius: viewButton.down ? 12 : height / 2
            color: !viewButton.enabled ? root.settings.cardColor
                : viewButton.emphasized ? Qt.tint(viewButton.fillColor, Qt.alpha(root.settings.onAccentColor, viewButton.hovered ? 0.12 : 0))
                : viewButton.textOnly ? (viewButton.hovered ? root.settings.cardColor : "transparent")
                : viewButton.hovered ? root.settings.viewHoverColor : root.settings.tonalColor
            border.width: viewButton.visualFocus ? 2 : 0
            border.color: viewButton.emphasized ? root.settings.onAccentColor : root.settings.accentColor
            Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        contentItem: Item {
            implicitWidth: actionLabel.implicitWidth
            implicitHeight: actionLabel.implicitHeight
            Row {
                id: actionLabel
                anchors.centerIn: parent
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: viewButton.leadingGlyph !== ""
                    text: viewButton.leadingGlyph
                    font.family: root.theme.popup.iconFont.family
                    font.pixelSize: 16
                    color: viewButton.labelColor
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: viewButton.text
                    textFormat: Text.PlainText
                    font: viewButton.font
                    color: viewButton.labelColor
                }
            }
        }
    }

    // A menu in the widget's look; it's drawn in the popup, so it can't show where it was last
    component WidgetMenu: RecordMenu {
        settings: root.settings
        outlineColor: root.settings.menuBorderColor
        palette.active.text: root.settings.menuTextColor
        palette.inactive.text: root.settings.menuTextColor
    }

    component TaskChip: Button {
        id: chip
        required property string glyph
        required property color tone
        required property RecordMenu options
        readonly property color ink: root.settings.lightSurface
            ? Qt.tint(tone, Qt.alpha(root.settings.popupTextColor, 0.56)) : tone
        Layout.fillWidth: true
        Layout.maximumWidth: 138
        Layout.minimumWidth: 0
        Layout.preferredHeight: 32
        horizontalPadding: 8
        verticalPadding: 0
        onClicked: options.openInPanel(surface, chip, 0, height + 4, -4)
        background: Rectangle {
            radius: height / 2
            color: Qt.alpha(chip.tone, chip.hovered || chip.options.visible ? 0.23 : 0.13)
            border.width: chip.visualFocus ? 1 : 0
            border.color: chip.ink
        }
        contentItem: RowLayout {
            spacing: 4
            Text {
                text: chip.glyph
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 17
                color: chip.ink
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: chip.text
                font: root.settings.groupFont
                color: chip.ink
            }
            Text {
                text: "\ue5cf"
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 16
                color: chip.ink
            }
        }
    }

    component CancelButton: FelidButton {
        text: ColorSchemes.translate("common.cancel")
    }

    component TaskTab: Button {
        id: segment

        required property int count
        required property string leadingGlyph
        readonly property color ink: checked ? root.settings.onAccentColor : root.settings.popupSecondaryTextColor
        Accessible.name: text + " " + count
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: panelStyle.tabHeight
        leftPadding: 9
        rightPadding: 8
        topPadding: 0
        bottomPadding: 0
        checkable: true
        autoExclusive: true

        contentItem: RowLayout {
            spacing: 5
            Text {
                text: segment.leadingGlyph
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 16
                color: segment.ink
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: segment.text
                font: root.settings.groupFont
                color: segment.ink
            }
            Rectangle {
                implicitHeight: 20
                implicitWidth: Math.max(22, countText.implicitWidth + 10)
                radius: height / 2
                color: Qt.alpha(segment.ink, segment.checked ? 0.14 : 0.09)
                Text {
                    id: countText
                    anchors.centerIn: parent
                    text: segment.count
                    color: segment.ink
                    font: root.settings.groupFont
                }
            }
        }

        background: Rectangle {
            radius: segment.down ? 10 : height / 2
            color: segment.checked ? root.settings.accentColor
                : segment.hovered ? root.settings.tonalColor : "transparent"
            border.width: segment.visualFocus ? 1 : 0
            border.color: segment.checked ? root.settings.onAccentColor : root.settings.accentColor
            Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    component FelidMenuItem: RecordMenu.Entry {
        settings: root.settings
    }

    component FelidMenuDivider: RecordMenu.Divider {
        accentColor: root.settings.accentColor
    }

    component TaskSubmenu: WidgetMenu {
        id: submenu

        calendarSurface: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

        ItemDelegate {
            id: backAction

            text: submenu.title
            implicitHeight: 34
            leftPadding: 12
            rightPadding: 12
            Accessible.name: ColorSchemes.translate("tasks.backFrom").arg(text)
            onClicked: {
                taskMenu.open()
                submenu.close()
            }

            contentItem: RowLayout {
                spacing: 5
                Text {
                    text: "\ue5cb"
                    color: root.settings.accentColor
                    font.family: root.theme.popup.iconFont.family
                    font.pixelSize: 14
                }
                Text {
                    Layout.fillWidth: true
                    text: backAction.text
                    textFormat: Text.PlainText
                    color: root.settings.accentColor
                    font: root.settings.groupFont
                }
            }

            background: Rectangle {
                radius: 10
                color: backAction.hovered || backAction.visualFocus
                    ? root.settings.tonalColor : root.settings.cardColor
            }
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property int openCount: TodoStore.openCount
    readonly property int overdueCount: TodoStore.overdueCount
    readonly property bool configuredCount: bar.widgetText.Todo
    property bool showCount: configuredCount
    onConfiguredCountChanged: showCount = configuredCount
    property string editingUid: ""
    property string editDraft: ""
    onEditingUidChanged: if (editingUid === "") editDraft = ""
    property bool pickingNew: false
    readonly property bool boardVisible: !pickingNew && pickingUid === ""
    readonly property bool taskOptionsVisible: !!(taskMenu?.visible || dueMenu?.visible || priorityMenu?.visible
        || newDueMenu?.visible || newPriorityMenu?.visible)
    property string pendingDeleteUid: ""
    property string pendingDeleteText: ""
    property bool pendingClearDone: false
    // The task whose date the calendar sets, or "" while the tasks show
    property string pickingUid: ""
    property string pickingDue: ""
    property string pickingText: ""
    property int pickerMonth: 0
    property int pickerYear: 0

    TextEdit {
        id: copyBuffer
        visible: false
        textFormat: TextEdit.PlainText
    }
    // Tasks opened to show all of their text
    NotesAndTasksPanelMetrics { id: panelStyle; panelHeight: 520 + popup.composerExtra }

    function dueLabel(due: string): string {
        if (due === TodoStore.today)
            return ColorSchemes.translate("common.today")
        if (due === TodoStore.tomorrow)
            return ColorSchemes.translate("tasks.tomorrow")
        if (due === TodoStore.yesterday)
            return ColorSchemes.translate("tasks.yesterday")
        return Qt.locale(settings.dateLocale).toString(TodoStore.toDate(due), settings.dateFormat)
    }

    function createdLabel(ms: real): string {
        return Qt.locale(settings.dateLocale).toString(new Date(ms), settings.createdDateFormat)
    }

    function singleLine(text: string): string {
        return text.replace(/\s+/g, " ")
    }

    function copyTask(uid: string) {
        const task = TodoStore.task(uid)
        if (!task)
            return
        copyBuffer.text = task.text
        copyBuffer.selectAll()
        copyBuffer.copy()
    }

    function groupTitle(group: string): string {
        return group === "overdue" ? ColorSchemes.translate("tasks.overdue") : group === "today" ? ColorSchemes.translate("common.today")
            : group === "upcoming" ? ColorSchemes.translate("tasks.upcoming") : ColorSchemes.translate("tasks.noDueDate")
    }

    property var submittedTask: null

    function saveEditor() {
        const text = editDraft.trim()
        if (editingUid === "" || text === "")
            return
        const uid = editingUid
        submittedTask = { uid: uid, text: text }
        TodoStore.setText(uid, text)
        if (TodoStore.save()) {
            submittedTask = null
            editingUid = ""
        }
    }

    Connections {
        target: TodoStore
        function onSaved() {
            const submitted = root.submittedTask
            root.submittedTask = null
            if (submitted && root.editingUid === submitted.uid && root.editDraft.trim() === submitted.text)
                root.editingUid = ""
        }
    }

    function confirmDelete(uid: string) {
        const task = TodoStore.task(uid)
        if (task === null)
            return
        pendingDeleteText = task.text
        pendingDeleteUid = uid
    }

    function dismissDelete() {
        pendingDeleteUid = ""
        pendingDeleteText = ""
        pendingClearDone = false
    }

    function deleteConfirmed() {
        const uid = pendingDeleteUid
        const clearDone = pendingClearDone
        if (clearDone || uid === editingUid)
            editingUid = ""
        dismissDelete()
        if (clearDone)
            TodoStore.clearDone()
        else if (uid !== "")
            TodoStore.remove(uid)
    }

    // Opens the task's menu at x, y in anchor, or above aboveY when it doesn't fit below; again for the same task closes it
    function openMenu(uid: string, anchor: Item, x: real, y: real, aboveY: real) {
        const toggled = taskOptionsVisible && taskMenu.uid === uid
        closeTaskMenus()
        if (toggled)
            return
        const t = TodoStore.task(uid)
        if (t === null)
            return
        taskMenu.uid = uid
        dueToday.checked = t.due === TodoStore.today
        dueTomorrow.checked = t.due === TodoStore.tomorrow
        duePick.checked = t.due !== "" && !dueToday.checked && !dueTomorrow.checked
        dueNone.checked = t.due === ""
        priorityHigh.checked = t.priority === 2
        priorityLow.checked = t.priority === 1
        priorityNone.checked = t.priority === 0
        taskMenu.openInPanel(surface, anchor, x, y, aboveY)
    }

    function closeTaskMenus() {
        newDueMenu?.close()
        newPriorityMenu?.close()
        dueMenu?.close()
        priorityMenu?.close()
        taskMenu?.close()
    }

    // Shows the calendar for a task, on the month of its date or this month
    function openPicker(uid: string) {
        const t = uid ? TodoStore.task(uid) : popup.view.quickField
        if (t === null)
            return
        dismissDelete()
        editingUid = ""
        pickingDue = t.due
        pickingText = singleLine(t.text) || ColorSchemes.translate("tasks.addATask")
        const shown = TodoStore.toDate(pickingDue !== "" ? pickingDue : TodoStore.today)
        pickerMonth = shown.getMonth()
        pickerYear = shown.getFullYear()
        pickingNew = !uid
        pickingUid = uid
    }

    function pickDate(year: int, month: int, day: int) {
        const due = TodoStore.dateKey(new Date(year, month, day))
        if (pickingNew)
            popup.view.quickField.due = due
        else
            TodoStore.setDue(pickingUid, due)
        finishPicker()
    }

    function finishPicker() {
        pickingUid = ""
        if (pickingNew) {
            pickingNew = false
            popup.view.quickField.forceActiveFocus()
        }
    }

    function shiftPickerMonth(step: int) {
        const d = new Date(pickerYear, pickerMonth + step, 1)
        pickerMonth = d.getMonth()
        pickerYear = d.getFullYear()
    }

    function placePopup() {
        panelStyle.place(popup, root)
    }

    function togglePopup() {
        contentLoader.active = true
        panelStyle.toggle(popup, root)
    }

    function openEditor(uid: string) {
        const task = TodoStore.task(uid)
        if (task === null || editingUid === uid)
            return
        closeTaskMenus()
        dismissDelete()
        submittedTask = null
        editingUid = ""
        editDraft = task.text
        editingUid = uid
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight + sideLabel.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("tasks.tasksOpen").arg(openCount)
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onCompleted: {
        TodoStore.reminders = settings.reminders
        TodoStore.use(settings.file)
    }
    Component.onDestruction: popup.hide()

    Connections {
        target: root.settings
        function onFileChanged() { TodoStore.use(root.settings.file) }
        function onRemindersChanged() { TodoStore.reminders = root.settings.reminders }
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    Row {
        id: row

        anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
        height: parent.height - sideLabel.implicitHeight
        spacing: 6

        Text {
            id: taskIcon

            anchors.verticalCenter: parent.verticalCenter
            text: root.settings.icons.todo
            textFormat: Text.PlainText
            color: taskHover.color
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize

            BarIconHover {
                id: taskHover
                theme: root.theme
                baseColor: root.settings.textColor
                hovered: area.containsMouse
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.bar.vertical && root.showCount && text !== "" && !(root.settings.hideEmptyLabel && root.openCount === 0)
            text: root.settings.label === "{open}"
                ? (root.openCount === 1 ? ColorSchemes.translate("tasks.value1Task") : ColorSchemes.translate("tasks.count").arg(root.openCount))
                : root.settings.label.replace("{open}", root.openCount).replace("{overdue}", root.overdueCount)
            textFormat: Text.PlainText
            color: taskHover.color
            font: root.settings.font
        }
    }

    SideBarLabel {
        id: sideLabel
        text: root.bar.vertical && root.showCount && (!root.settings.hideEmptyLabel || root.openCount > 0)
            ? String(root.openCount) : ""
        labelFont: root.settings.font
        ink: taskHover.color
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.togglePopup()
            else
                root.showCount = !root.showCount
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: taskIcon
        hoverRequested: root.settings.tooltip && area.containsMouse && !area.pressed && !popup.visible
        tonalDetail: true
        badgeTone: root.overdueCount > 0 ? root.settings.overdueColor : root.settings.accentColor
        text: ColorSchemes.translate("tasks.title")
        detail: root.overdueCount > 0 ? ColorSchemes.translate("tasks.openOverdue").arg(root.openCount).arg(root.overdueCount)
            : ColorSchemes.translate("tasks.openCount").arg(root.openCount)
    }

    component InlineTaskEditor: ColumnLayout {
        spacing: panelStyle.gap

        ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: 66
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }

            TextArea {
                id: editField

                text: root.editDraft
                onTextChanged: {
                    if (root.editingUid !== "" && text !== root.editDraft)
                        root.editDraft = text
                }
                font: root.settings.popupFont
                color: root.settings.popupTextColor
                selectionColor: root.settings.accentColor
                selectedTextColor: root.settings.onAccentColor
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                leftPadding: 10
                rightPadding: 10
                topPadding: 7
                bottomPadding: 7
                Accessible.name: ColorSchemes.translate("tasks.editTaskText")

                background: Rectangle {
                    radius: panelStyle.cardRadius
                    color: root.settings.taskCardColor
                    border.width: editField.activeFocus ? 1 : 0
                    border.color: root.settings.accentColor
                }

                Component.onCompleted: Qt.callLater(() => {
                    if (visible) {
                        forceActiveFocus()
                        cursorPosition = length
                    }
                })
                Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
                Keys.onEscapePressed: root.editingUid = ""
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: panelStyle.gap

            CancelButton {
                Layout.preferredHeight: panelStyle.tabHeight
                onClicked: root.editingUid = ""
            }
            FelidButton {
                Layout.preferredHeight: panelStyle.tabHeight
                primary: true
                text: ColorSchemes.translate("common.save")
                enabled: root.editDraft.trim() !== ""
                onClicked: root.saveEditor()
            }
        }
    }

    // Both views share the task actions and the context menu.
    Component {
        id: taskRow
        TaskRow {
            controller: root
            metrics: panelStyle
            menu: taskMenu
            editor: inlineEditor
        }
    }

    Component {
        id: inlineEditor
        InlineTaskEditor {}
    }

    component EmptyTasks: Text {
        width: parent.width
        topPadding: 30
        bottomPadding: 25
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        color: root.settings.popupSecondaryTextColor
        font: root.settings.popupFont
    }

    component CompletedHeader: Control {
        visible: TodoStore.doneCount > 0
        height: visible ? implicitHeight : 0
        leftPadding: 16
        rightPadding: 8
        topPadding: 4
        bottomPadding: 4

        contentItem: RowLayout {
            Text {
                Layout.fillWidth: true
                text: ColorSchemes.translate("tasks.completedCount").arg(TodoStore.doneCount)
                textFormat: Text.PlainText
                color: root.settings.popupSecondaryTextColor
                font: root.settings.groupFont
            }

            FelidButton {
                text: ColorSchemes.translate("common.clearAll")
                font: root.settings.smallFont
                onClicked: {
                    root.dismissDelete()
                    root.pendingClearDone = true
                }
            }
        }
    }

    component TaskList: ListView {
        property string emptyText

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        delegate: taskRow
        // A menu belongs to the row it opened from, which may scroll away
        onMovementStarted: root.closeTaskMenus()
        ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }

        EmptyTasks {
            visible: parent.count === 0
            text: parent.emptyText
        }
    }

    HoverHandler { id: triggerHover }

    Timer {
        id: draftExpiry
        interval: 10 * 60 * 1000
        onTriggered: {
            if (!popup.visible) {
                root.editingUid = ""
                popup.view?.quickField.resetInput()
            }
        }
    }

    MovableBackdropPopup {
        id: popup
        readonly property TasksView view: contentLoader.item as TasksView
        // Drive both heights together so the task list keeps its viewport during expansion.
        property int composerExtra: view?.quickField.expanded ? 44 : 0
        Behavior on composerExtra {
            enabled: popup.visible
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
        dragHandle: view?.heading ?? null
        property Layouts.PopupHoverPreview hoverPreview
        Component.onCompleted: Qt.callLater(() => {
            hoverPreview = (root.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => root.togglePopup(),
                () => triggerHover.hovered, () => panelHover.hovered, null) ?? null
        })

        property real reveal: 0

        title: ColorSchemes.translate("tasks.title")
        width: panelStyle.fitWidth(root.Screen.width, root.settings.popupWidth)
        height: panelStyle.fitHeight(root.Screen.desktopAvailableHeight, root.edge, root.bar.height, root.settings.popupGap)
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onHeightChanged: { if (visible) root.placePopup() }
        onVisibleChanged: {
            if (visible) {
                draftExpiry.stop()
                if (root.editingUid && !TodoStore.task(root.editingUid))
                    root.editingUid = ""
                return
            }
            reveal = 0
            const task = root.editingUid ? TodoStore.task(root.editingUid) : null
            if (!task || task.text === root.editDraft)
                root.editingUid = ""
            root.submittedTask = null
            if (root.editingUid || view?.quickField.length)
                draftExpiry.restart()
            else if (view)
                view.quickField.resetInput()
            root.pickingNew = false
            root.pickingUid = ""
            root.dismissDelete()
            // The menus are drawn in the popup and would show again with it
            root.closeTaskMenus()
        }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }
            Item {
                anchors.fill: parent
                z: 1
                visible: root.boardVisible && !!popup.view?.quickField.expanded
                    && !popup.view.quickField.text.trim() && !root.taskOptionsVisible
                PointHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onActiveChanged: {
                        if (!active)
                            return
                        const field = popup.view.quickField
                        const form = field.parent
                        if (!form.contains(form.mapFromItem(surface, point.position)))
                            Qt.callLater(field.resetInput)
                    }
                }
            }

            anchors.fill: parent
            radius: (root.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? root.settings.popupRadius
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
            color: ColorSchemes.popupSurface(root.settings.popupColor)
            opacity: popup.reveal
            scale: 0.95 + popup.reveal * 0.05
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            Timer {
                interval: 10000
                running: contentLoader.active && !popup.visible && !draftExpiry.running
                onTriggered: contentLoader.active = false
            }

            Loader {
                id: contentLoader
                anchors.fill: parent
                anchors.margins: panelStyle.margin
                active: false
                sourceComponent: TasksView {}
            }

            component TasksView: ColumnLayout {
                readonly property alias heading: headerTitle
                readonly property alias quickField: quickTask
                spacing: panelStyle.gap

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: panelStyle.headerHeight
                    spacing: panelStyle.gap

                    Rectangle {
                        implicitWidth: 32
                        implicitHeight: 32
                        radius: 11
                        color: root.settings.cardColor
                        Text {
                            anchors.centerIn: parent
                            text: root.settings.icons.todo
                            font.family: root.theme.popup.iconFont.family
                            font.pixelSize: 20
                            color: root.settings.accentColor
                        }
                    }

                    Text {
                        id: headerTitle
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: ColorSchemes.translate("tasks.title")
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    PopupPinButton {
                        panelWindow: popup
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: TodoStore.error !== "" || TodoStore.status !== ""
                    text: TodoStore.error ? TodoStore.error + "\n" + ColorSchemes.translate("storage.retry")
                        : TodoStore.status
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.settings.highColor
                    font: root.settings.smallFont
                    activeFocusOnTab: TodoStore.error !== ""
                    Accessible.name: text
                    Accessible.role: TodoStore.error ? Accessible.Button : Accessible.StaticText
                    Accessible.onPressAction: TodoStore.retry()
                    Keys.onReturnPressed: TodoStore.retry()
                    Keys.onSpacePressed: TodoStore.retry()
                    TapHandler { enabled: TodoStore.error !== ""; onTapped: TodoStore.retry() }
                }

                // The calendar for a task's date, in place of the tasks while it shows
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.boardVisible
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        text: ColorSchemes.translate("tasks.dueDateFor").arg(root.pickingText)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.smallFont
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        ToolButton {
                            text: root.settings.icons.previous
                            font.family: root.settings.popupIconFont.family
                            font.pixelSize: 12
                            Accessible.name: ColorSchemes.translate("common.previousMonth")
                            onClicked: root.shiftPickerMonth(-1)
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: grid.title
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.groupFont
                        }

                        ToolButton {
                            text: root.settings.icons.next
                            font.family: root.settings.popupIconFont.family
                            font.pixelSize: 12
                            Accessible.name: ColorSchemes.translate("common.nextMonth")
                            onClicked: root.shiftPickerMonth(1)
                        }
                    }

                    DayOfWeekRow {
                        Layout.fillWidth: true
                        locale: grid.locale

                        delegate: Text {
                            required property var model

                            horizontalAlignment: Text.AlignHCenter
                            text: model.shortName
                            textFormat: Text.PlainText
                            color: root.settings.popupTertiaryTextColor
                            font: root.settings.smallFont
                        }
                    }

                    MonthGrid {
                        id: grid

                        Layout.fillWidth: true
                        month: root.pickerMonth
                        year: root.pickerYear
                        locale: ColorSchemes.locale

                        delegate: Item {
                            id: day

                            required property var model
                            readonly property bool selected:
                                TodoStore.dateKey(new Date(model.year, model.month, model.day)) === root.pickingDue
                            readonly property bool inMonth: model.month === grid.month

                            implicitWidth: 36
                            implicitHeight: 32
                            Accessible.role: Accessible.Button
                            Accessible.name: grid.locale.toString(model.date, Locale.LongFormat)
                            Accessible.onPressAction: root.pickDate(model.year, model.month, model.day)

                            Rectangle {
                                anchors.centerIn: parent
                                width: 30
                                height: 30
                                radius: 15
                                color: day.selected ? root.settings.todayColor
                                    : dayArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                                border.width: day.model.today && !day.selected ? 1 : 0
                                border.color: root.settings.todayColor
                            }

                            Text {
                                anchors.centerIn: parent
                                text: day.model.day
                                textFormat: Text.PlainText
                                color: day.selected ? root.settings.onAccentColor
                                    : day.inMonth ? root.settings.popupTextColor : root.settings.popupTertiaryTextColor
                                font: root.settings.popupFont
                            }

                            MouseArea {
                                id: dayArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.pickDate(day.model.year, day.model.month, day.model.day)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Item {
                            Layout.fillWidth: true
                        }

                        CancelButton {
                            onClicked: root.finishPicker()
                        }
                    }
                }

                // Open and Completed: one of the two buttons is always on
                Rectangle {
                    id: tabs

                    readonly property int currentIndex: openTab.checked ? 0 : 1
                    onCurrentIndexChanged: {
                        root.closeTaskMenus()
                        root.dismissDelete()
                        root.editingUid = ""
                    }

                    visible: root.boardVisible
                    Layout.fillWidth: true
                    Layout.preferredHeight: panelStyle.tabHeight + 6
                    radius: height / 2
                    color: Qt.tint(root.settings.popupColor, Qt.alpha(root.settings.accentColor, 0.065))

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        uniformCellSizes: true
                        spacing: 2

                        TaskTab {
                            id: openTab
                            leadingGlyph: root.settings.icons.todo
                            text: ColorSchemes.translate("tasks.openTab")
                            count: TodoStore.openCount
                            checked: true
                        }

                        TaskTab {
                            leadingGlyph: "\ue5ca"
                            text: ColorSchemes.translate("tasks.completedTab")
                            count: TodoStore.doneCount
                        }
                    }
                }

                // Open tasks under a heading for each group
                TaskList {
                    id: openList
                    visible: root.boardVisible && tabs.currentIndex === 0
                    model: TodoStore.openTasks
                    emptyText: ColorSchemes.translate("tasks.youreAllCaughtUpAddA")
                    section.property: "group"
                    section.delegate: Item {
                        id: sectionHeading

                        required property string section
                        readonly property color tone: section === "overdue" ? root.settings.overdueInk
                            : section === "today" ? root.settings.todayColor : root.settings.popupSecondaryTextColor

                        width: ListView.view.width
                        implicitHeight: 22

                        RowLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 3
                            anchors.rightMargin: 3
                            anchors.bottomMargin: 5
                            spacing: 7

                            Rectangle {
                                implicitWidth: 5
                                implicitHeight: 5
                                radius: 2.5
                                color: sectionHeading.tone
                            }
                            Text {
                                text: root.groupTitle(sectionHeading.section)
                                textFormat: Text.PlainText
                                color: sectionHeading.tone
                                font: root.settings.groupFont
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: Qt.alpha(sectionHeading.tone, 0.22)
                            }
                        }
                    }
                }

                TaskList {
                    visible: root.boardVisible && tabs.currentIndex === 1
                    model: TodoStore.doneTasks
                    emptyText: ColorSchemes.translate("tasks.completedTasksWillAppearHere")
                    header: CompletedHeader {
                        width: ListView.view.width
                        rightPadding: 16
                    }
                }

                RowLayout {

                    visible: root.boardVisible && root.pendingDeleteUid !== ""
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("common.deleteConfirmation").arg(root.singleLine(root.pendingDeleteText))
                        textFormat: Text.PlainText
                        color: root.settings.highColor
                        font: root.settings.popupFont
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    FelidButton {
                        text: ColorSchemes.translate("common.cancel")
                        onClicked: root.dismissDelete()
                    }
                    FelidButton {
                        text: ColorSchemes.translate("common.delete")
                        primary: true
                        fillColor: root.settings.highColor
                        onClicked: root.deleteConfirmed()
                    }
                }
                Rectangle {
                    visible: root.boardVisible
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Qt.alpha(root.settings.popupSecondaryTextColor, 0.18)
                }

                Rectangle {
                    id: composer
                    Layout.fillWidth: true
                    implicitHeight: panelStyle.controlHeight + 2 + popup.composerExtra
                    visible: root.boardVisible
                    radius: 19
                    color: quickTask.expanded ? root.settings.tonalColor : root.settings.cardColor
                    Keys.onShortcutOverride: event => event.accepted = quickTask.expanded && event.key === Qt.Key_Escape
                    Keys.onEscapePressed: event => {
                        event.accepted = quickTask.expanded
                        if (event.accepted)
                            quickTask.resetInput()
                    }

                    TextField {
                        id: quickTask
                        property bool expanded: false
                        property string due: ""
                        property int priority: 0
                        onActiveFocusChanged: if (activeFocus) expanded = true
                        onPressed: expanded = true
                        function resetInput() {
                            text = ""
                            due = ""
                            priority = 0
                            focus = false
                            expanded = false
                        }

                        function submit() {
                            const title = text.trim()
                            if (!title) {
                                forceActiveFocus()
                                return
                            }
                            const uid = TodoStore.add(title, due, priority)
                            resetInput()
                            openTab.checked = true
                            Qt.callLater(() => {
                                for (let i = 0; i < openList.count; ++i) {
                                    if (TodoStore.openTasks.get(i).uid === uid) {
                                        openList.positionViewAtIndex(i, ListView.Contain)
                                        break
                                    }
                                }
                            })
                        }

                        width: parent.width
                        height: panelStyle.controlHeight + 2
                        leftPadding: 14
                        rightPadding: expanded ? 14 : addTaskButton.width + panelStyle.cardPadding
                        topPadding: 0
                        bottomPadding: 0
                        verticalAlignment: TextInput.AlignVCenter
                        placeholderText: ColorSchemes.translate("tasks.addATask")
                        placeholderTextColor: root.settings.popupSecondaryTextColor
                        color: root.settings.popupTextColor
                        selectionColor: root.settings.accentColor
                        selectedTextColor: root.settings.onAccentColor
                        font: root.settings.popupFont
                        Accessible.name: placeholderText
                        onAccepted: submit()

                        background: Item {}
                    }

                    RowLayout {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: addTaskButton.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: addTaskButton.verticalCenter
                        spacing: 8
                        visible: quickTask.expanded && composer.height >= 72
                        TaskChip {
                            glyph: "\ue935"
                            options: newDueMenu
                            text: quickTask.due ? root.dueLabel(quickTask.due) : ColorSchemes.translate("tasks.dueDate")
                            tone: root.settings.accentColor
                            Accessible.name: ColorSchemes.translate("tasks.dueDate") + ": " + (quickTask.due || ColorSchemes.translate("tasks.noDueDate"))
                        }
                        TaskChip {
                            glyph: "\ue153"
                            options: newPriorityMenu
                            text: ColorSchemes.translate(quickTask.priority === 2 ? "tasks.highPriorityShort"
                                : quickTask.priority === 1 ? "tasks.lowPriorityShort" : "tasks.priority")
                            tone: quickTask.priority === 2 ? root.settings.highColor
                                : quickTask.priority === 1 ? root.settings.lowColor : root.settings.accentColor
                            Accessible.name: ColorSchemes.translate(quickTask.priority === 2 ? "tasks.highPriority"
                                : quickTask.priority === 1 ? "tasks.lowPriority" : "tasks.noPriority")
                        }
                    }

                    FelidButton {
                        id: addTaskButton
                        anchors.right: parent.right
                        anchors.rightMargin: quickTask.expanded ? 10 : 4
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: quickTask.expanded ? 9 : 4
                        width: height
                        height: quickTask.expanded ? 34 : 30
                        leftPadding: 0
                        rightPadding: 0
                        primary: true
                        leadingGlyph: "\ue145"
                        Accessible.name: ColorSchemes.translate("tasks.addTask")
                        onClicked: quickTask.submit()

                        background: Rectangle {
                            radius: addTaskButton.down ? 8 : 11
                            color: Qt.tint(root.settings.accentColor, Qt.alpha(root.settings.onAccentColor,
                                addTaskButton.hovered ? 0.12 : 0))
                            border.width: addTaskButton.visualFocus ? 2 : 0
                            border.color: root.settings.onAccentColor
                        }
                    }
                }
            }

            WidgetMenu {
                id: newDueMenu
                calendarSurface: true
                function choose(date: string) {
                    popup.view.quickField.due = date
                    popup.view.quickField.forceActiveFocus()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.today")
                    showsSelection: true
                    selected: popup.view?.quickField.due === TodoStore.today
                    onTriggered: newDueMenu.choose(TodoStore.today)
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("tasks.tomorrow")
                    showsSelection: true
                    selected: popup.view?.quickField.due === TodoStore.tomorrow
                    onTriggered: newDueMenu.choose(TodoStore.tomorrow)
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("tasks.chooseDate")
                    showsSelection: true
                    selected: !!popup.view?.quickField.due && popup.view.quickField.due !== TodoStore.today
                        && popup.view.quickField.due !== TodoStore.tomorrow
                    onTriggered: root.openPicker("")
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("tasks.noDueDate")
                    showsSelection: true
                    selected: !popup.view?.quickField.due
                    onTriggered: newDueMenu.choose("")
                }
            }

            WidgetMenu {
                id: newPriorityMenu
                calendarSurface: true
                function choose(value: int) {
                    popup.view.quickField.priority = value
                    popup.view.quickField.forceActiveFocus()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("tasks.highPriority")
                    labelColor: root.settings.highColor
                    showsSelection: true
                    selected: popup.view?.quickField.priority === 2
                    onTriggered: newPriorityMenu.choose(2)
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("tasks.lowPriority")
                    labelColor: root.settings.lowColor
                    showsSelection: true
                    selected: popup.view?.quickField.priority === 1
                    onTriggered: newPriorityMenu.choose(1)
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("tasks.noPriority")
                    showsSelection: true
                    selected: popup.view?.quickField.priority === 0
                    onTriggered: newPriorityMenu.choose(0)
                }
            }

            WidgetMenu {
                id: taskMenu
                calendarSurface: true

                property string uid

                cascade: false
                delegate: FelidMenuItem {}
                // A press on the button that opened it is left to the button, which closes it again
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                FelidMenuItem {
                    text: ColorSchemes.translate("common.edit")
                    onTriggered: root.openEditor(taskMenu.uid)
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    onTriggered: {
                        const uid = taskMenu.uid
                        taskMenu.close()
                        root.copyTask(uid)
                    }
                }
                FelidMenuDivider {}

                TaskSubmenu {
                    id: dueMenu

                    title: ColorSchemes.translate("tasks.dueDate")

                    function applyDate(due: string) {
                        const uid = taskMenu.uid
                        dismiss()
                        TodoStore.setDue(uid, due)
                    }

                    FelidMenuItem {
                        id: dueToday

                        text: ColorSchemes.translate("common.today")
                        checkable: true
                        onTriggered: dueMenu.applyDate(TodoStore.today)
                    }
                    FelidMenuItem {
                        id: dueTomorrow

                        text: ColorSchemes.translate("tasks.tomorrow")
                        checkable: true
                        onTriggered: dueMenu.applyDate(TodoStore.tomorrow)
                    }
                    FelidMenuItem {
                        id: duePick

                        text: ColorSchemes.translate("tasks.chooseDate")
                        checkable: true
                        onTriggered: {
                            const uid = taskMenu.uid
                            dueMenu.dismiss()
                            root.openPicker(uid)
                        }
                    }
                    FelidMenuItem {
                        id: dueNone

                        text: ColorSchemes.translate("tasks.noDueDate")
                        checkable: true
                        onTriggered: dueMenu.applyDate("")
                    }
                }

                TaskSubmenu {
                    id: priorityMenu

                    title: ColorSchemes.translate("tasks.priority")

                    function applyPriority(priority: int) {
                        const uid = taskMenu.uid
                        dismiss()
                        TodoStore.setPriority(uid, priority)
                    }

                    FelidMenuItem {
                        id: priorityHigh

                        text: ColorSchemes.translate("tasks.highPriority")
                        labelColor: root.settings.highColor
                        checkable: true
                        onTriggered: priorityMenu.applyPriority(2)
                    }
                    FelidMenuItem {
                        id: priorityLow

                        text: ColorSchemes.translate("tasks.lowPriority")
                        labelColor: root.settings.lowColor
                        checkable: true
                        onTriggered: priorityMenu.applyPriority(1)
                    }
                    FelidMenuItem {
                        id: priorityNone

                        text: ColorSchemes.translate("tasks.noPriority")
                        checkable: true
                        onTriggered: priorityMenu.applyPriority(0)
                    }
                }

                FelidMenuDivider {}
                // The menu's parent is a button in the task's row, so it closes before the row goes
                FelidMenuItem {
                    labelColor: root.settings.highColor
                    text: ColorSchemes.translate("common.delete")
                    onTriggered: {
                        const uid = taskMenu.uid
                        taskMenu.close()
                        root.confirmDelete(uid)
                    }
                }

            }

            Rectangle {
                anchors.fill: parent
                visible: root.pendingClearDone
                z: 20
                radius: root.settings.popupRadius
                color: Qt.alpha(root.settings.popupColor, 0.88)

                MouseArea {
                    anchors.fill: parent
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 52
                    height: confirmation.implicitHeight + 36
                    radius: root.settings.popupRadius
                    color: root.settings.tonalColor

                    ColumnLayout {
                        id: confirmation
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12

                        Text {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("tasks.deleteCompletedTasks")
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font.family: root.settings.popupTitleFont.family
                            font.pixelSize: 24
                            font.weight: 600
                            wrapMode: Text.Wrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("tasks.allCompletedTasksWillBeRemoved")
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            color: root.settings.popupSecondaryTextColor
                            font: root.settings.popupFont
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            spacing: 10
                            uniformCellSizes: true

                            FelidButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("common.cancel")
                                textOnly: true
                                onClicked: root.dismissDelete()
                            }

                            FelidButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("common.delete")
                                primary: true
                                fillColor: root.settings.highColor
                                onClicked: root.deleteConfirmed()
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 12
                    visible: root.boardVisible
                    color: "transparent"
                }
            }
        }
    }
}
