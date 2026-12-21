pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import "../../layouts/scartoni.felidbar" as Addon
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar as Bars
import Yasb.Themes
import "MoonPhase.js" as MoonPhase
import "../../components"
import "../../themes/ColorSchemes"

Label {
    id: clock

    component Settings: QtObject {
        required property Theme theme

        readonly property string timePattern: {
            const mode = ColorSchemes.options.clockFormat
            const twelveHour = mode === "12h" || (mode === "auto"
                && Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, "").includes("h"))
            return twelveHour ? "h:mm AP" : "HH:mm"
        }
        property string format: "ddd, dd MMM " + timePattern
        property string alternateFormat: "dddd, dd MMM " + timePattern
        property string locale: ColorSchemes.localeName
        property var timeZones: []
        // The clock's text takes the bar's font, each part unless set here
        property font font
        property color accentColor: theme.colors.accent
        property color currentTimeColor: (theme as Themes.FelidbarTheme)?.clockAccent ?? accentColor
        property color todayTextColor: theme.colors.textOnAccent
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryColor: theme.colors.textSecondary
        property color popupCardColor: theme.colors.card
        property color holidayColor: theme.colors.warning
        property color currentDayColor: theme.colors.success
        property color reminderColor: theme.colors.critical
        property real popupRadius: 28
        property real popupGap: theme.popup.gap
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 18
        popupTitleFont.weight: Font.DemiBold
    }

    required property Bars.BarBase bar
    readonly property bool showText: bar.widgetText.Clock
    property string formattedTime: ""
    readonly property bool showWeatherDivider: {
        if (clock.bar.pillFormat === true && clock.bar.weatherLinked === false)
            return false
        const widgets = (clock.bar as Layouts.TopBarServices)?.widgetPreview?.[1]
            ?? (clock.bar as Bars.Bar)?.centerSlot.widgets ?? []
        for (let index = 1; index < widgets.length; ++index) {
            if (widgets[index].name === "Clock" && widgets[index - 1].name === "Weather")
                return true
        }
        return false
    }
    readonly property int dividerInset: showWeatherDivider ? 7 : 0

    readonly property ReminderStore reminderStore: ReminderStore {}
    readonly property bool showHolidays: ColorSchemes.options.showHolidays
    readonly property int holidayYear: showHolidays && calendar.visible ? calendar.year : 0
    onHolidayYearChanged: if (holidayYear) Addon.Holidays.load(holidayYear)
    onShowHolidaysChanged: if (!showHolidays) calendar.holidaysExpanded = false

    readonly property Theme theme: bar.theme
    function filledText(fill: color): color {
        return surfaceText(settings.todayTextColor, fill)
    }

    function surfaceText(ink: color, fill: color): color {
        return (theme as Themes.FelidbarTheme)?.readableText(ink, fill) ?? ink
    }

    readonly property Settings settings: Settings {
        theme: clock.theme
        onLocaleChanged: clock.refresh()
    }

    property bool showAlternate: false
    property int timeZoneIndex: 0
    property bool keyboardActivation: false

    readonly property string activeFormat: bar.compactLabels ? (showAlternate ? "dd MMM" : settings.timePattern)
        : showAlternate ? settings.alternateFormat : settings.format
    readonly property string timeZone: settings.timeZones.length > 0
        ? settings.timeZones[timeZoneIndex % settings.timeZones.length] : ""
    readonly property string edge: bar.edge

    function nextTick(): int {
        const time = new Date()
        if (activeFormat.includes("s"))
            return 1000 - time.getMilliseconds()
        return 60000 - time.getSeconds() * 1000 - time.getMilliseconds()
    }

    function currentCivilDay(): date {
        const datePart = zones.format(timeZone, "yyyy-M-d", "C")
        const [year, month, day] = datePart.split("-").map(Number)
        const date = new Date(year, month - 1, day, 12)
        return Number.isNaN(date.getTime()) ? new Date() : date
    }

    function isoWeek(date: date): int {
        // The Thursday determines the ISO week-year; UTC avoids daylight-saving shifts.
        const thursday = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
        thursday.setUTCDate(thursday.getUTCDate() + 4 - (thursday.getUTCDay() || 7))
        return Math.floor((thursday.getTime() - Date.UTC(thursday.getUTCFullYear(), 0, 1)) / 604800000) + 1
    }

    function refresh() {
        const verticalFormat = showAlternate ? "dd\nMM" : settings.timePattern.replace(":", "\n").replace(" AP", "\nAP")
        formattedTime = zones.format(timeZone, bar.vertical ? verticalFormat : activeFormat, settings.locale)
        if (calendar.visible)
            calendar.refreshNow()
        tick.interval = nextTick()
        tick.restart()
    }

    function toggleFormat() {
        showAlternate = !showAlternate
    }

    function nextTimeZone() {
        if (settings.timeZones.length > 1)
            timeZoneIndex = (timeZoneIndex + 1) % settings.timeZones.length
    }

    function toggleCalendar() {
        if (calendar.visible) {
            calendar.close()
            return
        }
        calendar.refreshNow()
        calendar.showToday()
        reminderStore.load()
        calendar.holidaysExpanded = false
        calendar.daysActive = true
        calendarLoader.active = true
        calendar.view.contentY = 0
        placePopup()
        calendar.open()
    }

    function restoreBarActivation() {
        if (keyboardActivation && clock.Window.window)
            clock.Window.window.flags |= Qt.WindowDoesNotAcceptFocus
        keyboardActivation = false
    }

    function placePopup() {
        if (calendar.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const center = bar.mapToGlobal(bar.width / 2, bar.height / 2)
        // Center along the bar while keeping the clock as the click anchor.
        calendar.horizontalOffset = bar.vertical ? 0 : center.x - start.x - width / 2
        calendar.verticalOffset = bar.vertical ? center.y - start.y - height / 2 : 0
        calendar.place(clock, edge, settings.popupGap, "center")
    }

    color: clockHover.color
    text: showText ? formattedTime : "\ue935"
    font: showText ? clock.settings.font : theme.bar.iconFont
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: bar.vertical ? Text.AlignHCenter : Text.AlignLeft
    leftPadding: bar.vertical ? 0 : (showText ? 22 : 0) + dividerInset
    topPadding: bar.vertical ? dividerInset : 0
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("format.dotSeparated")
        .arg(ColorSchemes.translate("calendar.calendar")).arg(formattedTime)
    Accessible.expanded: calendar.visible
    Accessible.onPressAction: toggleCalendar()
    Keys.onReturnPressed: toggleCalendar()
    Keys.onEnterPressed: toggleCalendar()
    Keys.onSpacePressed: toggleCalendar()

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: clock.bar.vertical ? 0 : clock.dividerInset
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        visible: clock.activeFocus && clock.Window.active
        color: "transparent"
        radius: height / 2
        border.color: clock.theme.colors.text
        border.width: 1
    }

    Rectangle {
        anchors.left: clock.bar.vertical ? undefined : parent.left
        anchors.horizontalCenter: clock.bar.vertical ? parent.horizontalCenter : undefined
        anchors.top: clock.bar.vertical ? parent.top : undefined
        anchors.verticalCenter: clock.bar.vertical ? undefined : parent.verticalCenter
        visible: clock.showWeatherDivider
        width: clock.bar.vertical ? 16 : 1
        height: clock.bar.vertical ? 1 : 16
        color: Qt.alpha(clock.settings.accentColor, 0.30)
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: clock.dividerInset
        anchors.verticalCenter: parent.verticalCenter
        text: "\ue935"
        visible: !clock.bar.vertical && clock.showText
        color: clockHover.color
        font: clock.theme.bar.iconFont
        Accessible.ignored: true

        BarIconHover {
            id: clockHover
            theme: clock.theme
            baseColor: clock.settings.accentColor
            hovered: clockArea.containsMouse
        }
    }

    Component.onCompleted: refresh()
    onActiveFormatChanged: refresh()
    onTimeZoneChanged: refresh()
    Component.onDestruction: {
        restoreBarActivation()
        calendar.hide()
    }

    TimeZones {
        id: zones
    }

    Timer {
        id: tick

        onTriggered: clock.refresh()
    }

    Connections {
        target: clock.Window.window
        function onVisibleChanged() {
            if (!clock.Window.window?.visible)
                calendar.hide()
        }
        function onActiveChanged() {
            if (!clock.Window.active)
                clock.restoreBarActivation()
        }
        function onXChanged() { if (calendar.visible) clock.placePopup() }
        function onYChanged() { if (calendar.visible) clock.placePopup() }
    }

    Connections {
        target: clock.bar
        function onWidthChanged() { if (calendar.visible) clock.placePopup() }
        function onHeightChanged() { if (calendar.visible) clock.placePopup() }
    }

    MouseArea {
        id: clockArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                clock.toggleCalendar()
            else if (mouse.button === Qt.MiddleButton)
                clock.nextTimeZone()
            else
                clock.toggleFormat()
        }
    }

    BarInfoToolTip {
        id: calendarTip

        property date today: new Date()
        property var nextReminder: null
        readonly property string holiday: clock.showHolidays ? Addon.Holidays.nameOn(today) : ""
        readonly property string moonPhase: MoonPhase.forDate(today)
        readonly property string alternateZone: clock.settings.timeZones.find(zone => zone !== "" && zone !== clock.timeZone) ?? ""

        bar: clock.bar
        anchorItem: clockArea
        hoverRequested: clockArea.containsMouse && !clockArea.pressed && !calendar.visible
        horizontalPadding: 10
        verticalPadding: 8
        text: ColorSchemes.translate("calendar.calendar")
        onAboutToShow: {
            today = clock.currentCivilDay()
            if (clock.showHolidays)
                Addon.Holidays.load(today.getFullYear())
            if (!clock.reminderStore.load()) {
                nextReminder = null
                return
            }
            const now = zones.format(clock.timeZone, "yyyy-MM-dd HH:mm", "C")
                || Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm")
            nextReminder = clock.reminderStore.entries.filter(entry => !entry.done && `${entry.date} ${entry.time}` >= now)
                .sort((a, b) => `${a.date} ${a.time}`.localeCompare(`${b.date} ${b.time}`))[0] ?? null
        }

        contentItem: ColumnLayout {
            spacing: 4

            PopupText {
                text: calendarTip.text
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: Math.max(34, dayNumber.implicitWidth + 12)
                    Layout.preferredHeight: Math.max(34, dayNumber.implicitHeight + 4)
                    radius: 11
                    color: Qt.tint(clock.settings.popupColor, Qt.alpha(clock.settings.currentTimeColor, 0.18))

                    PopupText {
                        id: dayNumber

                        anchors.centerIn: parent
                        text: ColorSchemes.locale.toString(calendarTip.today, "d")
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        color: clock.surfaceText(clock.settings.currentTimeColor, parent.color)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    PopupText {
                        Layout.fillWidth: true
                        text: ColorSchemes.locale.toString(calendarTip.today, "MMMM yyyy")
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("format.dotSeparated")
                            .arg(ColorSchemes.locale.standaloneDayName(calendarTip.today.getDay() || 7))
                            .arg(ColorSchemes.translate("calendar.isoWeek").arg(clock.isoWeek(calendarTip.today)))
                        font: clock.settings.popupSmallFont
                        color: clock.settings.popupSecondaryColor
                        elide: Text.ElideRight
                    }
                }
            }

            BarInfoBadge {
                theme: clock.theme
                glyph: "\ue51c"
                tone: clock.settings.currentTimeColor
                text: ColorSchemes.translate("calendar.moon." + calendarTip.moonPhase)
            }

            BarInfoBadge {
                theme: clock.theme
                visible: !!calendarTip.holiday
                glyph: "\ue153"
                tone: clock.settings.holidayColor
                text: calendarTip.holiday
            }

            PopupText {
                Layout.fillWidth: true
                visible: calendarTip.alternateZone !== ""
                text: visible ? ColorSchemes.translate("format.dotSeparated")
                    .arg(calendarTip.alternateZone.split("/").pop().replace(/_/g, " "))
                    .arg(zones.format(calendarTip.alternateZone, clock.settings.timePattern, clock.settings.locale)) : ""
                font: clock.settings.popupSmallFont
                color: clock.settings.popupSecondaryColor
                elide: Text.ElideRight
            }

            PopupText {
                Layout.fillWidth: true
                visible: text !== ""
                text: calendarTip.nextReminder?.title ?? clock.reminderStore.error
                elide: Text.ElideRight
                font.weight: calendarTip.nextReminder ? Font.DemiBold : Font.Normal
            }

            PopupText {
                Layout.fillWidth: true
                visible: !!calendarTip.nextReminder
                text: calendarTip.nextReminder ? ColorSchemes.translate("format.dotSeparated")
                    .arg(ColorSchemes.locale.toString(clock.reminderStore.readDate(calendarTip.nextReminder.date),
                        ColorSchemes.translate("calendar.weekdayDateFormat"))).arg(calendarTip.nextReminder.time) : ""
                font: clock.settings.popupSmallFont
                color: clock.settings.popupSecondaryColor
                elide: Text.ElideRight
            }
        }
    }

    HoverHandler { id: triggerHover }

    Hotkey {
        keys: "ctrl+alt+shift+b"
        onActivated: {
            const window = clock.Window.window
            if (!window)
                return
            // The normal bar does not take focus away from the foreground app.
            if (!clock.keyboardActivation) {
                clock.keyboardActivation = true
                window.flags |= Qt.WindowDoesNotAcceptFocus
                window.flags &= ~Qt.WindowDoesNotAcceptFocus
            }
            window.requestActivate()
            clock.forceActiveFocus(Qt.ShortcutFocusReason)
            verifyKeyboardActivation.restart()
        }
    }

    Timer {
        id: verifyKeyboardActivation
        interval: 400
        onTriggered: {
            if (!clock.Window.active)
                clock.restoreBarActivation()
        }
    }

    component PopupText: Text {
        textFormat: Text.PlainText
        color: clock.settings.popupTextColor
        font: clock.settings.popupFont
    }

    component CalendarButton: Button {
        id: control

        property color tone: clock.settings.accentColor
        property bool filled: false
        property string leadingGlyph: ""
        property string trailingGlyph: ""
        readonly property color fill: !enabled ? clock.settings.popupCardColor : filled ? tone
            : Qt.tint(clock.settings.popupColor, Qt.alpha(tone, down ? 0.29 : hovered ? 0.24 : 0.13))
        readonly property color ink: !enabled ? clock.theme.colors.textDisabled
            : filled ? clock.filledText(fill) : clock.surfaceText(tone, fill)

        implicitWidth: Math.max(34, implicitContentWidth + leftPadding + rightPadding)
        implicitHeight: 34
        leftPadding: 10
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        font: clock.settings.popupFont
        HoverHandler { cursorShape: Qt.PointingHandCursor }

        contentItem: Item {
            implicitWidth: buttonContents.implicitWidth
            implicitHeight: buttonContents.implicitHeight

            Row {
                id: buttonContents
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: control.leadingGlyph !== ""
                    text: control.leadingGlyph
                    font.family: clock.theme.popup.iconFont.family
                    font.pixelSize: 14
                    color: control.ink
                    Accessible.ignored: true
                }

                PopupText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: control.text
                    font: control.font
                    color: control.ink
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: control.trailingGlyph !== ""
                    text: control.trailingGlyph
                    font.family: clock.theme.popup.iconFont.family
                    font.pixelSize: 14
                    color: control.ink
                }
            }
        }
        background: Rectangle {
            radius: control.down ? 10 : height / 2
            color: control.fill
            border.width: control.visualFocus ? 1 : 0
            border.color: control.filled ? clock.filledText(control.tone) : control.tone
            Behavior on radius { NumberAnimation { duration: 120 } }
        }
    }

    component ReminderField: TextField {
        id: field

        required property string caption
        Layout.fillWidth: true
        implicitHeight: 50
        leftPadding: 10
        rightPadding: 10
        topPadding: 16
        bottomPadding: 0
        font: clock.settings.popupFont
        color: clock.settings.popupTextColor
        placeholderTextColor: clock.settings.popupSecondaryColor
        selectByMouse: true
        PopupText {
            x: 10
            y: 5
            text: field.caption
            font.pixelSize: 11
            color: field.activeFocus ? clock.settings.accentColor : clock.settings.popupSecondaryColor
        }
        background: Rectangle {
            radius: 12
            color: clock.settings.popupColor
            border.width: field.activeFocus ? 1 : 0
            border.color: clock.settings.accentColor
        }
    }

    component ReminderMenuItem: MenuItem {
        id: action

        property color tone: clock.settings.popupTextColor

        implicitHeight: 34
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0

        contentItem: PopupText {
            text: action.text
            color: action.tone
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 10
            color: action.highlighted ? clock.theme.colors.controlHover : "transparent"
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    MovableBackdropPopup {
        id: calendar
        readonly property CalendarView view: calendarLoader.item as CalendarView
        dragHandle: view?.handle ?? null
        Component.onCompleted: Qt.callLater(() => {
            hoverPreview = (clock.bar as Layouts.PopupWatchingBar)?.watchPopup(calendar, () => clock.toggleCalendar(),
                () => triggerHover.hovered, () => panelHover.hovered, null) ?? null
        })
        property Layouts.PopupHoverPreview hoverPreview
        property real reveal: 0
        property string currentTime: ""
        property date today: new Date()
        property date selected: new Date()
        property int month: today.getMonth()
        property int year: today.getFullYear()
        property bool holidaysExpanded: false
        readonly property bool remindersExpanded: !holidaysExpanded
        property bool editingReminder: false
        property var pendingRemoval: null
        property string editingId: ""

        readonly property var locale: clock.settings.locale ? Qt.locale(clock.settings.locale) : Qt.locale()
        readonly property int leadingDays: (new Date(year, month, 1, 12).getDay() - locale.firstDayOfWeek + 7) % 7
        readonly property int monthDays: new Date(year, month + 1, 0, 12).getDate()
        readonly property int weekCount: Math.ceil((leadingDays + monthDays) / 7)
        property bool daysActive: false
        readonly property var monthHolidays: daysActive && holidaysExpanded ? Addon.Holidays.inMonth(year, month) : []
        readonly property string selectedHoliday: clock.showHolidays ? Addon.Holidays.nameOn(selected) : ""
        readonly property string selectedMoonPhase: MoonPhase.forDate(selected)
        readonly property var reminders: daysActive && remindersExpanded ? clock.reminderStore.forDate(clock.reminderStore.dateKey(selected)) : []
        readonly property date reminderDate: Date.fromLocaleDateString(Qt.locale("C"), view?.dateInput.text ?? "", "dd/MM/yyyy")
        readonly property bool validReminder: !!view && view.titleInput.text.trim() !== ""
            && clock.reminderStore.validTime(view.timeInput.text) && Qt.formatDate(reminderDate, "dd/MM/yyyy") === view.dateInput.text
            && view.dateInput.text !== ""

        onRemindersChanged: {
            reminderMenu.close()
            pendingRemoval = null
        }
        onRemindersExpandedChanged: {
            if (!remindersExpanded) {
                reminderMenu.close()
                pendingRemoval = null
            }
        }

        function openReminderMenu(button: Item, entry: var) {
            if (reminderMenu.visible && reminderMenu.entry.id === entry.id) {
                reminderMenu.close()
                return
            }
            const top = button.mapToItem(surface, button.width, 0)
            const below = top.y + button.height + 4
            const bottom = surface.height - reminderMenu.implicitHeight - 8
            reminderMenu.entry = entry
            reminderMenu.x = Math.max(8, Math.min(top.x - reminderMenu.implicitWidth,
                surface.width - reminderMenu.implicitWidth - 8))
            reminderMenu.y = Math.max(8, below <= bottom ? below : top.y - reminderMenu.implicitHeight - 4)
            reminderMenu.open()
        }

        function showLowerContent() {
            if (visible)
                view.contentY = Math.max(0, view.contentHeight - view.height)
        }

        function openReminder(entry: var) {
            reminderMenu.close()
            pendingRemoval = null
            if (hoverPreview?.openedByHover) {
                hoverPreview.dismissForClick(calendar)
                clock.placePopup()
                open()
            }
            holidaysExpanded = false
            editingId = entry?.id ?? ""
            view.titleInput.text = entry?.title ?? ""
            view.dateInput.text = Qt.formatDate(entry ? clock.reminderStore.readDate(entry.date) : selected, "dd/MM/yyyy")
            view.timeInput.text = entry?.time ?? "09:00"
            editingReminder = true
            Qt.callLater(() => {
                if (visible && editingReminder) {
                    showLowerContent()
                    view.titleInput.forceActiveFocus()
                    view.titleInput.cursorPosition = view.titleInput.length
                }
            })
        }

        function saveReminder() {
            if (!validReminder)
                return
            const key = clock.reminderStore.dateKey(reminderDate)
            if (clock.reminderStore.save(editingId, view.titleInput.text.trim(), key, view.timeInput.text)) {
                // Preserve the civil date when moving from the typed field to the local month grid.
                const [year, month, day] = key.split("-").map(Number)
                const date = new Date(2000, 0, 1, 12)
                date.setFullYear(year, month - 1, day)
                selectDate(date)
                closeReminderEditor()
            }
        }

        function closeReminderEditor() {
            editingReminder = false
            editingId = ""
        }

        function refreshNow() {
            const date = clock.currentCivilDay()
            currentTime = zones.format(clock.timeZone, clock.settings.timePattern, clock.settings.locale)
            if (!isToday(date)) {
                const followedToday = isToday(selected)
                today = date
                if (followedToday)
                    showToday()
            }
        }

        function showMonth(offset: int) {
            const shown = new Date(year, month + offset, 1)
            month = shown.getMonth()
            year = shown.getFullYear()
            selected = new Date(year, month, 1, 12)
        }

        function selectDate(date: date) {
            const localDate = new Date(date.getTime())
            localDate.setHours(12, 0, 0, 0)
            selected = localDate
            month = selected.getMonth()
            year = selected.getFullYear()
        }

        function showToday() {
            selectDate(today)
        }

        function isToday(date: date): bool {
            return date.getFullYear() === today.getFullYear()
                && date.getMonth() === today.getMonth()
                && date.getDate() === today.getDate()
        }

        objectName: "calendar"
        title: ColorSchemes.translate("calendar.calendar")
        width: Math.min(360, clock.Screen.width - 16)
        height: Math.min(view?.contentHeight ?? 0, clock.Screen.desktopAvailableHeight - 24
            - (clock.edge === "top" || clock.edge === "bottom" ? clock.bar.height : 0))
        anchor: clock
        font: clock.settings.popupFont
        theme: clock.theme
        backdropItem: surface
        enter: NumberAnimation { target: calendar; property: "reveal"; to: 1; duration: clock.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: calendar; property: "reveal"; to: 0; duration: clock.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                reminderMenu.close()
                pendingRemoval = null
                closeReminderEditor()
                daysActive = false
            }
        }
        onHeightChanged: { if (visible) clock.placePopup() }
        onWidthChanged: { if (visible) clock.placePopup() }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }
            anchors.fill: parent
            radius: (clock.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? clock.settings.popupRadius
            border.width: (clock.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: clock.theme.popup.border
            color: ColorSchemes.popupSurface(clock.settings.popupColor)
            clip: true
            opacity: calendar.reveal
            scale: 0.85 + calendar.reveal * 0.15
            transformOrigin: clock.edge === "bottom" ? Item.Bottom : Item.Top

            Menu {
                id: reminderMenu

                property var entry: null

                popupType: Popup.Item
                focus: true
                padding: 6
                spacing: 2
                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                background: Rectangle {
                    implicitWidth: 144
                    radius: 16
                    color: clock.settings.popupCardColor
                    border.width: (clock.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: clock.theme.colors.cardBorder
                }

                ReminderMenuItem {
                    text: ColorSchemes.translate("common.edit")
                    onTriggered: calendar.openReminder(reminderMenu.entry)
                }
                ReminderMenuItem {
                    text: ColorSchemes.translate("common.delete")
                    tone: clock.settings.reminderColor
                    onTriggered: {
                        calendar.pendingRemoval = reminderMenu.entry
                        reminderMenu.close()
                        Qt.callLater(calendar.showLowerContent)
                    }
                }
            }

            PanelContentLoader {
                id: calendarLoader
                anchors.fill: parent
                panelVisible: calendar.visible
                sourceComponent: CalendarView {}
            }

            component CalendarView: Flickable {
                id: calendarScroll
                readonly property alias handle: clockCard
                readonly property alias titleInput: titleField
                readonly property alias dateInput: dateField
                readonly property alias timeInput: timeField
                contentWidth: width
                contentHeight: popupContent.implicitHeight + 24
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                onContentYChanged: reminderMenu.close()
                ScrollBar.vertical: ThemedScrollBar { ink: clock.settings.popupSecondaryColor }

                ColumnLayout {
                    id: popupContent
                    x: 12
                    y: 12
                    width: calendarScroll.width - 24
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Rectangle {
                            implicitWidth: 38
                            implicitHeight: 38
                            radius: 13
                            color: Qt.tint(clock.settings.popupColor, Qt.alpha(clock.settings.accentColor, 0.15))
                            Text {
                                anchors.centerIn: parent
                                text: "\ue935"
                                font.family: clock.theme.popup.iconFont.family
                                font.pixelSize: 22
                                color: clock.surfaceText(clock.settings.accentColor, parent.color)
                                Accessible.ignored: true
                            }
                        }
                        Item {
                            id: clockCard
                            Layout.fillWidth: true
                            implicitHeight: heading.implicitHeight + subheading.implicitHeight
                            PopupText {
                                id: heading
                                text: ColorSchemes.translate("calendar.calendar")
                                font: clock.settings.popupTitleFont
                            }
                            RowLayout {
                                id: subheading
                                anchors.top: heading.bottom
                                width: parent.width
                                PopupText {
                                    text: calendar.currentTime
                                    color: clock.surfaceText(clock.settings.currentTimeColor, clock.settings.popupColor)
                                    font.weight: Font.DemiBold
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    text: "·  " + calendar.locale.toString(calendar.today, ColorSchemes.translate("calendar.shortToday"))
                                    font: clock.settings.popupSmallFont
                                    color: clock.settings.popupSecondaryColor
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        CalendarButton {
                            implicitWidth: 68
                            text: ColorSchemes.translate("common.today")
                            Accessible.name: ColorSchemes.translate("calendar.backToToday")
                            onClicked: calendar.showToday()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: monthPanel.implicitHeight + 20
                        radius: 20
                        color: clock.settings.popupCardColor

                        ColumnLayout {
                            id: monthPanel
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                CalendarButton {
                                    text: "\ue5cb"
                                    leftPadding: 7
                                    rightPadding: 7
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 20
                                    Accessible.name: ColorSchemes.translate("common.previousMonth")
                                    onClicked: calendar.showMonth(-1)
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    readonly property string monthName: calendar.locale.standaloneMonthName(calendar.month)
                                    text: ColorSchemes.translate("calendar.monthYear").arg(monthName.charAt(0).toUpperCase() + monthName.slice(1)).arg(calendar.year)
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }
                                CalendarButton {
                                    text: "\ue5cc"
                                    leftPadding: 7
                                    rightPadding: 7
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 20
                                    Accessible.name: ColorSchemes.translate("common.nextMonth")
                                    onClicked: calendar.showMonth(1)
                                }
                            }

                            DayOfWeekRow {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 20
                                Layout.topMargin: 3
                                locale: calendar.locale
                                spacing: grid.columnSpacing

                                delegate: PopupText {
                                    required property string shortName
                                    text: shortName.charAt(0).toUpperCase() + shortName.slice(1).replace(/\.$/, "")
                                    color: clock.settings.popupSecondaryColor
                                    font: clock.settings.popupSmallFont
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter

                                }
                            }

                            GridLayout {
                                id: grid

                                Layout.fillWidth: true
                                columns: 7
                                uniformCellWidths: true
                                columnSpacing: 2
                                rowSpacing: 2

                                Repeater {
                                    model: calendar.daysActive ? calendar.weekCount * 7 : 0

                                    delegate: Button {
                                        id: day
                                        required property int index
                                        readonly property date date: new Date(calendar.year, calendar.month, index + 1 - calendar.leadingDays, 12)
                                        readonly property bool inMonth: date.getMonth() === calendar.month
                                        readonly property bool today: calendar.isToday(date)
                                        readonly property bool selectedDay: date.getTime() === calendar.selected.getTime()
                                        readonly property string holiday: inMonth && clock.showHolidays ? Addon.Holidays.nameOn(date) : ""
                                        readonly property bool hasReminder: inMonth
                                            && (clock.reminderStore.pendingDays[clock.reminderStore.dateKey(date)] ?? false)
                                        readonly property color selectionTone: holiday ? clock.settings.holidayColor : today
                                            ? clock.settings.currentDayColor : clock.settings.accentColor
                                        readonly property color selectionInk: clock.filledText(selectionTone)

                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        implicitHeight: 32
                                        text: date.getDate()
                                        font: clock.settings.popupFont
                                        leftPadding: 0
                                        rightPadding: 0
                                        topPadding: 0
                                        bottomPadding: 0
                                        Accessible.name: calendar.locale.toString(date, ColorSchemes.translate("calendar.weekdayDateFormat"))
                                            + (today ? ColorSchemes.translate("calendar.todaySuffix") : "") + (holiday ? `, ${holiday}` : "")
                                            + (hasReminder ? ColorSchemes.translate("calendar.remindersSuffix") : "")
                                        Accessible.selected: selectedDay
                                        onClicked: {
                                            calendar.holidaysExpanded = false
                                            calendar.selectDate(date)
                                        }
                                        HoverHandler { cursorShape: Qt.PointingHandCursor }

                                        contentItem: PopupText {
                                            text: day.text
                                            color: day.selectedDay ? day.selectionInk
                                                : day.holiday ? clock.surfaceText(clock.settings.holidayColor, clock.settings.popupCardColor) : clock.settings.popupTextColor
                                            opacity: day.inMonth ? 1 : 0.40
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            bottomPadding: day.holiday || day.hasReminder ? 4 : 0
                                        }
                                        background: Item {
                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: Math.min(parent.width, day.selectedDay ? 34 : 32)
                                                height: parent.height
                                                radius: day.down ? 8 : day.selectedDay ? 11 : height / 2
                                                color: day.selectedDay ? day.selectionTone
                                                    : day.down ? clock.theme.colors.controlPressed
                                                    : day.hovered ? clock.theme.colors.controlHover : "transparent"
                                                border.width: day.visualFocus ? 2 : day.today && !day.selectedDay ? 1 : 0
                                                border.color: day.selectedDay ? day.selectionInk
                                                    : day.visualFocus ? clock.settings.popupTextColor : day.selectionTone
                                            }
                                            Row {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.bottom: parent.bottom
                                                anchors.bottomMargin: 2
                                                spacing: 3

                                                Rectangle {
                                                    visible: !!day.holiday
                                                    width: 4
                                                    height: width
                                                    radius: width / 2
                                                    color: day.selectedDay ? day.selectionInk : clock.settings.holidayColor
                                                }
                                                Rectangle {
                                                    visible: day.hasReminder
                                                    width: 6
                                                    height: 3
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    radius: height / 2
                                                    color: day.selectedDay ? day.selectionInk : clock.settings.reminderColor
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !calendar.editingReminder
                        PopupText {
                            Layout.fillWidth: true
                            readonly property string dateText: calendar.locale.toString(calendar.selected, ColorSchemes.translate("calendar.weekdayDateFormat"))
                            text: calendar.holidaysExpanded ? ColorSchemes.translate("calendar.holidayList")
                                : dateText.charAt(0).toUpperCase() + dateText.slice(1)
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                        }
                        PopupText {
                            Layout.maximumWidth: 128
                            visible: calendar.holidaysExpanded || calendar.reminders.length > 0
                            text: calendar.holidaysExpanded ? Qt.locale().nativeTerritoryName || Addon.Holidays.country : calendar.reminders.length === 1
                                ? ColorSchemes.translate("calendar.oneReminder") : ColorSchemes.translate("calendar.reminderCount").arg(calendar.reminders.length)
                            font: clock.settings.popupSmallFont
                            color: clock.settings.popupSecondaryColor
                            elide: Text.ElideRight
                        }
                    }
                    RowLayout {
                        visible: calendar.remindersExpanded && !calendar.editingReminder
                        Layout.fillWidth: true
                        Text {
                            text: "\ue51c"
                            font.family: clock.theme.popup.iconFont.family
                            font.pixelSize: 15
                            color: clock.settings.accentColor
                        }
                        PopupText {
                            text: ColorSchemes.translate("calendar.moon." + calendar.selectedMoonPhase)
                            font: clock.settings.popupSmallFont
                            color: clock.settings.popupSecondaryColor
                        }
                        PopupText {
                            Layout.fillWidth: true
                            visible: !!calendar.selectedHoliday
                            text: calendar.selectedHoliday
                            color: clock.surfaceText(clock.settings.holidayColor, clock.settings.popupColor)
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                    PopupText {
                        visible: calendar.remindersExpanded && !calendar.editingReminder && !calendar.reminders.length && !clock.reminderStore.error
                        text: ColorSchemes.translate("calendar.noRemindersOnThisDay")
                        color: clock.settings.popupSecondaryColor
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                    }

                    ListView {
                        id: reminderList
                        visible: calendar.remindersExpanded && !calendar.editingReminder && count > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(count, 3) * 34 + Math.max(0, Math.min(count, 3) - 1) * spacing
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ThemedScrollBar { ink: clock.settings.popupSecondaryColor }
                        onContentYChanged: reminderMenu.close()
                        onModelChanged: positionViewAtBeginning()
                        model: calendar.reminders

                        delegate: RowLayout {
                            id: reminderRow
                            required property var modelData
                            width: reminderList.width
                            height: 34
                            spacing: 4

                            CalendarButton {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                tone: clock.settings.reminderColor
                                Accessible.name: ColorSchemes.translate("calendar.editReminderWithTitle").arg(reminderRow.modelData.title)
                                onClicked: calendar.openReminder(reminderRow.modelData)

                                contentItem: RowLayout {
                                    spacing: 8
                                    Rectangle {
                                        implicitWidth: 54
                                        implicitHeight: 24
                                        radius: 9
                                        color: Qt.alpha(clock.settings.accentColor, 0.16)
                                        PopupText {
                                            anchors.centerIn: parent
                                            text: reminderRow.modelData.time
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                    PopupText {
                                        Layout.fillWidth: true
                                        text: reminderRow.modelData.title
                                        elide: Text.ElideRight
                                        font.strikeout: reminderRow.modelData.done
                                    }
                                }
                            }
                            CalendarButton {
                                text: reminderRow.modelData.done ? "\ue668" : "\ue836"
                                font.family: clock.theme.popup.iconFont.family
                                tone: clock.settings.currentDayColor
                                filled: reminderRow.modelData.done
                                Accessible.name: reminderRow.modelData.done
                                    ? ColorSchemes.translate("calendar.reopenReminder") : ColorSchemes.translate("calendar.markReminderAsDone")
                                onClicked: clock.reminderStore.setDone(reminderRow.modelData.id, !reminderRow.modelData.done)
                            }
                            CalendarButton {
                                id: reminderActions
                                text: "\ue5d3"
                                font.family: clock.theme.popup.iconFont.family
                                tone: clock.settings.popupSecondaryColor
                                Accessible.name: ColorSchemes.translate("calendar.reminderActions").arg(reminderRow.modelData.title)
                                onClicked: calendar.openReminderMenu(reminderActions, reminderRow.modelData)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: calendar.pendingRemoval !== null

                        PopupText {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("common.deleteConfirmation").arg(calendar.pendingRemoval?.title ?? "")
                            textFormat: Text.PlainText
                            color: clock.settings.reminderColor
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        CalendarButton {
                            text: ColorSchemes.translate("common.cancel")
                            onClicked: calendar.pendingRemoval = null
                        }
                        CalendarButton {
                            text: ColorSchemes.translate("common.delete")
                            tone: clock.settings.reminderColor
                            filled: true
                            onClicked: {
                                if (clock.reminderStore.remove(calendar.pendingRemoval.id))
                                    calendar.pendingRemoval = null
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: calendar.editingReminder
                        implicitHeight: reminderForm.implicitHeight + 20
                        radius: 18
                        color: clock.settings.popupCardColor

                        ColumnLayout {
                            id: reminderForm
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            PopupText {
                                text: calendar.editingId === "" ? ColorSchemes.translate("calendar.newReminder") : ColorSchemes.translate("calendar.editReminder")
                                font: clock.settings.popupTitleFont
                            }
                            ReminderField {
                                id: titleField
                                caption: ColorSchemes.translate("common.title")
                                Accessible.name: caption
                                maximumLength: 160
                                onAccepted: calendar.saveReminder()
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                ReminderField {
                                    id: dateField
                                    caption: ColorSchemes.translate("calendar.dateLabel")
                                    placeholderText: ColorSchemes.translate("calendar.ddMmYyyy")
                                    Accessible.name: ColorSchemes.translate("calendar.reminderDateDayMonthAndYear")
                                    maximumLength: 10
                                    onAccepted: calendar.saveReminder()
                                }
                                ReminderField {
                                    id: timeField
                                    caption: ColorSchemes.translate("calendar.timeLabel")
                                    placeholderText: ColorSchemes.translate("format.hourMinutePlaceholder")
                                    Accessible.name: ColorSchemes.translate("calendar.reminderTime")
                                    maximumLength: 5
                                    onAccepted: calendar.saveReminder()
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                CalendarButton {
                                    Layout.fillWidth: true
                                    leadingGlyph: "\ue5cd"
                                    text: ColorSchemes.translate("common.cancel")
                                    onClicked: calendar.closeReminderEditor()
                                }
                                CalendarButton {
                                    Layout.fillWidth: true
                                    leadingGlyph: "\ue5ca"
                                    text: ColorSchemes.translate("common.save")
                                    tone: clock.settings.currentDayColor
                                    filled: true
                                    enabled: calendar.validReminder
                                    onClicked: calendar.saveReminder()
                                }
                            }
                        }
                    }

                    PopupText {
                        Layout.fillWidth: true
                        visible: calendar.remindersExpanded && clock.reminderStore.error !== ""
                        text: clock.reminderStore.error
                        color: clock.settings.reminderColor
                        wrapMode: Text.WordWrap
                    }

                    PopupText {
                        visible: calendar.holidaysExpanded && calendar.monthHolidays.length === 0
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: ColorSchemes.translate(Addon.Holidays.pending[calendar.year] ? "calendar.loadingHolidays"
                            : Addon.Holidays.years[calendar.year] ? "calendar.noHolidaysThisMonth" : "calendar.holidaysUnavailable")
                        color: clock.settings.popupSecondaryColor
                        font: clock.settings.popupSmallFont
                    }

                    Repeater {
                        model: calendar.monthHolidays

                        delegate: CalendarButton {
                            id: holidayRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: Math.max(34, implicitContentHeight + 10)
                            tone: clock.settings.holidayColor
                            Accessible.name: ColorSchemes.translate("calendar.day")
                                .arg(modelData.day).arg(modelData.name).arg(ColorSchemes.translate("holiday.scopeNational"))
                            contentItem: RowLayout {
                                spacing: 8

                                PopupText {
                                    Layout.preferredWidth: 24
                                    horizontalAlignment: Text.AlignHCenter
                                    text: holidayRow.modelData.day
                                    color: holidayRow.ink
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    text: holidayRow.modelData.name
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                                PopupText {
                                    text: ColorSchemes.translate("holiday.scopeNational")
                                    color: clock.settings.popupSecondaryColor
                                    font: clock.settings.popupSmallFont
                                }
                            }
                            onClicked: {
                                calendar.selectDate(new Date(calendar.year, calendar.month, modelData.day, 12))
                                calendar.holidaysExpanded = false
                            }
                        }
                    }

                    RowLayout {
                        visible: !calendar.editingReminder
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 8
                        CalendarButton {
                            visible: clock.showHolidays
                            Layout.fillWidth: true
                            tone: clock.settings.holidayColor
                            text: ColorSchemes.translate("calendar.holidayList")
                            trailingGlyph: calendar.holidaysExpanded ? "\ue5ce" : "\ue5cf"
                            Accessible.expanded: calendar.holidaysExpanded
                            Accessible.name: ColorSchemes.translate(calendar.holidaysExpanded
                                ? "calendar.hideThisMonthsHolidays" : "calendar.showThisMonthsHolidays")
                            onClicked: {
                                calendar.holidaysExpanded = !calendar.holidaysExpanded
                                Qt.callLater(calendar.showLowerContent)
                            }
                        }
                        CalendarButton {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("calendar.newReminder")
                            leadingGlyph: "\ue145"
                            filled: true
                            enabled: clock.reminderStore.readable
                            onClicked: calendar.openReminder(null)
                        }
                    }
                }
            }
        }
    }
}
