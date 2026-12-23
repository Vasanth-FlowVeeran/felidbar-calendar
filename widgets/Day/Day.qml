pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts/scartoni.felidbar" as Addon
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar as Bars
import Yasb.Themes
import "MoonPhase.js" as MoonPhase
import "../../components"
import "../../components/Agenda"
import "../../themes/ColorSchemes"

Item {
    id: clock

    component Settings: QtObject {
        required property Theme theme

        readonly property string timePattern: {
            const mode = ColorSchemes.options.clockFormat
            const twelveHour = mode === "12h" || (mode === "auto"
                && Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, "").includes("h"))
            return twelveHour ? "h:mm AP" : "HH:mm"
        }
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
    readonly property string shortDate: vertical || showAlternate || bar.compactLabels ? "" : dateStamp
    property string dateStamp: ""
    property bool forecastOpen: false
    readonly property bool vertical: bar.vertical
    readonly property int gap: vertical ? 6 : 8
    implicitWidth: vertical ? Math.max(sky.implicitWidth, timeLabel.implicitWidth)
        : sky.implicitWidth + gap + 1 + gap + timeLabel.implicitWidth
    implicitHeight: vertical ? sky.implicitHeight + gap + 1 + gap + timeLabel.implicitHeight
        : Math.max(sky.implicitHeight, timeLabel.implicitHeight)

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

    readonly property string activeFormat: showAlternate
        ? (bar.compactLabels ? "dd MMM" : settings.alternateFormat) : settings.timePattern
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
        dateStamp = zones.format(timeZone, "ddd dd", settings.locale).replace(/\./g, "").toUpperCase()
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
        showPage(false, true)
    }

    function showPage(forecast: bool, toggle = false) {
        if (toggle && calendar.visible && forecastOpen === forecast) {
            calendar.close()
            return
        }
        const opening = !calendar.visible
        if (calendarTip.visible || sky.tipVisible)
            calendarTip.presenter?.close()
        reminderMenu.close()
        forecastOpen = forecast
        if (forecast) {
            weatherLoader.active = true
            weatherLoader.item.reset()
        } else {
            calendarLoader.active = true
            if (opening || !calendar.daysActive) {
                calendar.refreshNow()
                calendar.showToday()
                reminderStore.load()
                calendar.holidaysExpanded = false
                calendar.daysActive = true
                calendar.view.contentY = 0
            }
        }
        if (opening) {
            placePopup()
            calendar.open()
        }
    }

    function restoreBarActivation() {
        if (keyboardActivation && clock.Window.window)
            clock.Window.window.flags |= Qt.WindowDoesNotAcceptFocus
        keyboardActivation = false
    }

    function placePopup() {
        if (calendar.pinned || calendar.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const center = bar.mapToGlobal(bar.width / 2, bar.height / 2)
        // Center along the bar while keeping the clock as the click anchor.
        calendar.horizontalOffset = bar.vertical ? 0 : center.x - start.x - width / 2
        calendar.verticalOffset = bar.vertical ? center.y - start.y - height / 2 : 0
        calendar.placeOnMonitor(clock, edge, settings.popupGap, "center")
    }

    WeatherStrip {
        id: sky
        bar: clock.bar
        panel: calendar
        anchorItem: clock
        selected: clock.forecastOpen
        width: clock.vertical ? parent.width : implicitWidth
        height: clock.vertical ? implicitHeight : parent.height
        onRequested: clock.showPage(true, true)
        onBackRequested: clock.showPage(false)
    }

    Rectangle {
        id: divider
        x: clock.vertical ? (parent.width - width) / 2 : sky.width + clock.gap
        y: clock.vertical ? sky.height + clock.gap : (parent.height - height) / 2
        width: clock.vertical ? 16 : 1
        height: clock.vertical ? 1 : 16
        color: Qt.alpha(clock.settings.accentColor, 0.30)
    }

    Label {
        id: timeLabel
        x: clock.vertical ? 0 : divider.x + 1 + clock.gap
        y: clock.vertical ? divider.y + 1 + clock.gap : 0
        width: clock.vertical ? parent.width : implicitWidth
        height: clock.vertical ? implicitHeight : parent.height
        rightPadding: dateLabel.visible ? dateLabel.implicitWidth + 7 : 0
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: clock.vertical ? Text.AlignHCenter : Text.AlignLeft
        text: clock.showText ? clock.formattedTime : "\ue935"
        font: clock.showText ? clock.settings.font : clock.theme.bar.iconFont
        color: clockHover.color
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: ColorSchemes.translate("calendar.calendar") + " · " + clock.formattedTime + " " + clock.shortDate
        Accessible.expanded: calendar.visible && !clock.forecastOpen
        Accessible.onPressAction: clock.toggleCalendar()
        Keys.onReturnPressed: clock.toggleCalendar()
        Keys.onEnterPressed: clock.toggleCalendar()
        Keys.onSpacePressed: clock.toggleCalendar()

        BarIconHover {
            id: clockHover
            theme: clock.theme
            baseColor: clock.settings.accentColor
            hovered: clockArea.containsMouse
        }
        Text {
            id: dateLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: clock.shortDate
            visible: clock.showText && text !== ""
            font.family: timeLabel.font.family
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: timeLabel.color
            Accessible.ignored: true
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            color: "transparent"
            visible: timeLabel.activeFocus && timeLabel.Window.active
            border.color: clock.theme.colors.text
            radius: 8
        }
        MouseArea {
            id: clockArea

            anchors.fill: parent
            anchors.leftMargin: clock.vertical ? 0 : -clock.gap
            anchors.topMargin: clock.vertical ? -clock.gap : 0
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
    }

    Component.onCompleted: refresh()
    onActiveFormatChanged: refresh()
    onVerticalChanged: if (zones && tick) refresh()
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

    BarInfoToolTip {
        id: calendarTip

        property date today: new Date()
        property var nextReminder: null
        readonly property var upcoming: visible ? Feeds.next : null
        readonly property string holiday: clock.showHolidays ? Addon.Holidays.nameOn(today) : ""
        readonly property string moonPhase: MoonPhase.forDate(today)
        readonly property string alternateZone: clock.settings.timeZones.find(zone => zone !== "" && zone !== clock.timeZone) ?? ""

        bar: clock.bar
        anchorItem: clock
        width: Math.min(264, clock.Screen.width - 16)
        hoverRequested: clockArea.containsMouse && !clockArea.pressed && !calendar.visible
        horizontalPadding: 10
        verticalPadding: 8
        text: ColorSchemes.translate("calendar.calendar")
        onAboutToShow: {
            today = clock.currentCivilDay()
            Feeds.open(today.getFullYear(), today.getMonth())
            if (clock.showHolidays)
                Addon.Holidays.load(today.getFullYear())
            if (!clock.reminderStore.load()) {
                nextReminder = null
                return
            }
            const now = zones.format(clock.timeZone, "yyyy-MM-dd HH:mm", "C")
                || Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm")
            let next = null
            for (const entry of clock.reminderStore.entries) {
                if (entry.done || `${entry.date} ${entry.time}` < now)
                    continue
                if (!next || entry.date < next.date || (entry.date === next.date && entry.time < next.time))
                    next = entry
            }
            nextReminder = next
        }

        contentItem: ColumnLayout {
            spacing: 4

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
                visible: !!calendarTip.upcoming
                text: visible ? ColorSchemes.translate("agenda.next").arg(clock.eventTime(calendarTip.upcoming, true))
                    .arg(calendarTip.upcoming.title || ColorSchemes.translate("agenda.untitled")) : ""
                color: clock.settings.accentColor
                font: clock.settings.popupSmallFont
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            PopupText {
                Layout.fillWidth: true
                visible: !!calendarTip.nextReminder
                text: ColorSchemes.translate("day.nextReminder")
                font: clock.settings.popupSmallFont
                color: clock.settings.accentColor
            }
            PopupText {
                Layout.fillWidth: true
                text: calendarTip.nextReminder?.title ?? (clock.reminderStore.error || ColorSchemes.translate("calendar.noUpcomingReminders"))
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
            timeLabel.forceActiveFocus(Qt.ShortcutFocusReason)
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

    function eventTime(event: var, withDate: bool): string {
        const start = new Date(event.start)
        const time = event.allDay ? ColorSchemes.translate("agenda.allDay")
            : Qt.formatTime(start, settings.timePattern)
        return withDate ? ColorSchemes.locale.toString(start, "dd MMM") + " · " + time : time
    }

    function feedColor(index: int): color {
        return [settings.accentColor, settings.currentDayColor, settings.holidayColor, settings.reminderColor][index]
    }

    component SubscriptionForm: ColumnLayout {
        id: subscriptions
        property string removing: ""
        spacing: 8
        RowLayout {
            PopupText {
                Layout.fillWidth: true
                text: ColorSchemes.translate("agenda.title")
                font: clock.settings.popupTitleFont
                elide: Text.ElideRight
            }
            CalendarButton {
                leadingGlyph: "\ue5d5"
                Accessible.name: ColorSchemes.translate("agenda.refresh")
                enabled: !Feeds.pending && Feeds.sources.some(c => c.visible)
                onClicked: Feeds.refresh(true)
            }
            CalendarButton {
                leadingGlyph: "\ue5cd"
                Accessible.name: ColorSchemes.translate("calendar.calendar")
                onClicked: calendar.manageFeeds = false
            }
        }
        Repeater {
            model: Feeds.sources
            delegate: RowLayout {
                id: sourceRow
                required property var modelData
                readonly property bool confirm: subscriptions.removing === modelData.id
                Rectangle {
                    implicitWidth: 10
                    implicitHeight: 10
                    radius: 5
                    color: clock.feedColor(sourceRow.modelData.color)
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    PopupText {
                        Layout.fillWidth: true
                        text: sourceRow.confirm ? ColorSchemes.translate("common.deleteConfirmation").arg(sourceRow.modelData.name)
                            : sourceRow.modelData.name
                        wrapMode: Text.Wrap
                    }
                    PopupText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: !sourceRow.modelData.visible ? ColorSchemes.translate("agenda.hidden")
                            : Feeds.pending === sourceRow.modelData.id ? ColorSchemes.translate("agenda.syncing")
                            : Feeds.failures[sourceRow.modelData.id] ? ColorSchemes.translate("agenda.failed") : ""
                        font: clock.settings.popupSmallFont
                        color: clock.settings.popupSecondaryColor
                        wrapMode: Text.Wrap
                    }
                }
                CalendarButton {
                    leadingGlyph: sourceRow.confirm ? "\ue5cd" : sourceRow.modelData.visible ? "\ue8f4" : "\ue8f5"
                    Accessible.name: ColorSchemes.translate(sourceRow.confirm ? "common.cancel"
                        : sourceRow.modelData.visible ? "agenda.hide" : "agenda.show") + " " + sourceRow.modelData.name
                    onClicked: {
                        if (sourceRow.confirm) subscriptions.removing = ""
                        else Feeds.change(sourceRow.modelData.id, false)
                    }
                }
                CalendarButton {
                    leadingGlyph: sourceRow.confirm ? "\ue5ca" : "\ue872"
                    tone: clock.settings.reminderColor
                    filled: sourceRow.confirm
                    Accessible.name: ColorSchemes.translate("common.delete") + " " + sourceRow.modelData.name
                    onClicked: {
                        const id = sourceRow.modelData.id
                        if (!sourceRow.confirm) subscriptions.removing = id
                        else {
                            subscriptions.removing = ""
                            Feeds.change(id, true)
                        }
                    }
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            visible: Feeds.sources.length < 8
            implicitHeight: form.implicitHeight + 20
            radius: 18
            color: clock.settings.popupCardColor
            ColumnLayout {
                id: form
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8
                ReminderField {
                    id: feedName
                    caption: ColorSchemes.translate("agenda.name")
                    Accessible.name: caption
                    maximumLength: 48
                }
                ReminderField {
                    id: feedUrl
                    caption: ColorSchemes.translate("agenda.address")
                    Accessible.name: caption
                    echoMode: TextInput.Password
                    maximumLength: 4096
                }
                PopupText {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate("agenda.privacy")
                    color: clock.settings.popupSecondaryColor
                    font: clock.settings.popupSmallFont
                    wrapMode: Text.Wrap
                }
                CalendarButton {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate("agenda.add")
                    enabled: !!feedName.text.trim() && !!feedUrl.text.trim()
                    filled: true
                    onClicked: {
                        if (Feeds.add(feedName.text, feedUrl.text)) {
                            feedName.clear()
                            feedUrl.clear()
                        }
                    }
                }
            }
        }
        PopupText {
            Layout.fillWidth: true
            visible: !!Feeds.errorKey
            text: Feeds.errorKey ? ColorSchemes.translate(Feeds.errorKey) : ""
            color: clock.settings.reminderColor
            wrapMode: Text.Wrap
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
        dragHandle: clock.forecastOpen ? weatherView?.handle ?? null : view?.handle ?? null
        readonly property Item weatherView: weatherLoader.item
        property real reveal: 0
        property string currentTime: ""
        property date today: new Date()
        property date selected: new Date()
        property int month: today.getMonth()
        property int year: today.getFullYear()
        property bool holidaysExpanded: false
        property bool manageFeeds: false
        readonly property int feedMonth: daysActive ? year * 12 + month : -1
        onFeedMonthChanged: if (feedMonth >= 0) Feeds.open(year, month)
        onManageFeedsChanged: if (view) view.contentY = 0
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
        title: ColorSchemes.translate("day.title")
        width: Math.min(360, clock.Screen.width - 16)
        height: Math.min(clock.forecastOpen ? weatherView?.implicitHeight ?? 0 : view?.contentHeight ?? 0,
            calendar.monitorHeight - 24 - (clock.edge === "top" || clock.edge === "bottom" ? clock.bar.height : 0))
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
                manageFeeds = false
            }
        }
        onHeightChanged: { if (visible) clock.placePopup() }
        onWidthChanged: { if (visible) clock.placePopup() }

        PanelSurface {
            id: surface
            anchors.fill: parent
            radius: (clock.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? clock.settings.popupRadius
            border.width: (clock.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: clock.theme.popup.border
            color: ColorSchemes.popupSurface(clock.settings.popupColor)
            clip: true
            progress: calendar.reveal
            barEdge: clock.edge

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
                id: weatherLoader
                anchors.fill: parent
                visible: clock.forecastOpen
                panelVisible: calendar.visible && visible
                sourceComponent: sky.page
            }

            PanelContentLoader {
                id: calendarLoader
                anchors.fill: parent
                visible: !clock.forecastOpen
                panelVisible: calendar.visible && visible
                retain: calendar.visible && calendar.daysActive
                sourceComponent: CalendarView {}
            }

            component CalendarView: Flickable {
                id: calendarScroll
                readonly property alias handle: clockCard
                readonly property alias titleInput: titleField
                readonly property alias dateInput: dateField
                readonly property alias timeInput: timeField
                contentWidth: width
                contentHeight: (calendar.manageFeeds ? manager.implicitHeight : popupContent.implicitHeight) + 24
                Loader {
                    id: manager
                    x: 12
                    y: 12
                    width: calendarScroll.width - 24
                    active: calendar.manageFeeds
                    sourceComponent: SubscriptionForm {}
                }
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                onContentYChanged: reminderMenu.close()
                ScrollBar.vertical: ThemedScrollBar { ink: clock.settings.popupSecondaryColor }

                ColumnLayout {
                    id: popupContent
                    visible: !calendar.manageFeeds
                    x: 12
                    y: 12
                    width: calendarScroll.width - 24
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 47
                        spacing: 8
                        Item {
                            id: clockCard
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            RowLayout {
                                anchors.fill: parent
                                spacing: 14
                                PopupText {
                                    text: calendar.currentTime
                                    color: clock.surfaceText(clock.settings.currentTimeColor, clock.settings.popupColor)
                                    font.pixelSize: text.length > 5 ? 25 : 36
                                    font.weight: Font.DemiBold
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    PopupText {
                                        Layout.fillWidth: true
                                        readonly property string weekday: calendar.locale.toString(calendar.today, "dddd")
                                        text: weekday.charAt(0).toUpperCase() + weekday.slice(1)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    PopupText {
                                        Layout.fillWidth: true
                                        text: calendar.locale.toString(calendar.today, ColorSchemes.translate("day.date"))
                                        color: clock.settings.popupSecondaryColor
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                        CalendarButton {
                            leadingGlyph: "\ue878"
                            Accessible.name: ColorSchemes.translate("agenda.title")
                            ToolTip.visible: hovered || visualFocus
                            ToolTip.text: Accessible.name
                            onClicked: calendar.manageFeeds = true
                        }
                        PopupPinButton { panelWindow: calendar }
                    }

                    Loader {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 94
                        objectName: "weatherCard"
                        sourceComponent: sky.summary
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

                                PopupText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    readonly property string monthName: calendar.locale.standaloneMonthName(calendar.month)
                                    text: ColorSchemes.translate("calendar.monthYear").arg(monthName.charAt(0).toUpperCase() + monthName.slice(1)).arg(calendar.year)
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                }
                                CalendarButton {
                                    text: ColorSchemes.translate("common.today")
                                    Accessible.name: ColorSchemes.translate("calendar.backToToday")
                                    onClicked: calendar.showToday()
                                }
                                CalendarButton {
                                    text: "\ue5cb"
                                    leftPadding: 7
                                    rightPadding: 7
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 20
                                    Accessible.name: ColorSchemes.translate("common.previousMonth")
                                    onClicked: calendar.showMonth(-1)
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
                                        readonly property var eventColors: inMonth ? Feeds.colorsFor(clock.reminderStore.dateKey(date)) : []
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
                                            bottomPadding: day.holiday || day.hasReminder || day.eventColors.length ? 4 : 0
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
                                                Repeater {
                                                    model: day.eventColors
                                                    delegate: Rectangle {
                                                        required property int modelData
                                                        width: 4
                                                        height: 4
                                                        radius: 2
                                                        color: day.selectedDay ? day.selectionInk : clock.feedColor(modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Repeater {
                        model: calendar.daysActive && !calendar.editingReminder && calendar.remindersExpanded
                            ? Feeds.events(clock.reminderStore.dateKey(calendar.selected)) : []
                        delegate: Rectangle {
                            id: meeting
                            required property var modelData
                            readonly property var event: modelData.event
                            Layout.fillWidth: true
                            implicitHeight: eventInfo.implicitHeight + 16
                            radius: 14
                            color: clock.settings.popupCardColor
                            RowLayout {
                                id: eventInfo
                                anchors.fill: parent
                                anchors.margins: 8
                                Rectangle {
                                    Layout.fillHeight: true
                                    implicitWidth: 4
                                    radius: 2
                                    color: clock.feedColor(meeting.modelData.color)
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    PopupText {
                                        Layout.fillWidth: true
                                        text: meeting.event.title || ColorSchemes.translate("agenda.untitled")
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 3
                                        elide: Text.ElideRight
                                    }
                                    PopupText {
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate("format.dotSeparated")
                                            .arg(clock.eventTime(meeting.event, false)).arg(meeting.modelData.name)
                                        font: clock.settings.popupSmallFont
                                        color: clock.settings.popupSecondaryColor
                                        elide: Text.ElideRight
                                    }
                                }
                                CalendarButton {
                                    visible: !!meeting.event.link
                                    text: ColorSchemes.translate("agenda.join")
                                    filled: true
                                    onClicked: Qt.openUrlExternally(meeting.event.link)
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: !calendar.editingReminder
                        PopupText {
                            Layout.fillWidth: true
                            text: calendar.holidaysExpanded ? ColorSchemes.translate("calendar.holidayList")
                                : calendar.isToday(calendar.selected) ? (calendar.reminders.length > 1
                                    ? ColorSchemes.translate("calendar.reminders").arg(calendar.reminders.length)
                                    : ColorSchemes.translate("day.reminders"))
                                : calendar.locale.toString(calendar.selected, ColorSchemes.translate("calendar.shortToday"))
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: !calendar.holidaysExpanded
                            text: "\ue51c"
                            font.family: clock.theme.popup.iconFont.family
                            font.pixelSize: 15
                            color: clock.settings.accentColor
                        }
                        PopupText {
                            Layout.maximumWidth: 164
                            text: calendar.holidaysExpanded ? Qt.locale().nativeTerritoryName || Addon.Holidays.country
                                : ColorSchemes.translate("calendar.moon." + calendar.selectedMoonPhase)
                            font: clock.settings.popupSmallFont
                            color: clock.settings.popupSecondaryColor
                            elide: Text.ElideRight
                        }
                    }
                    PopupText {
                        Layout.fillWidth: true
                        visible: calendar.remindersExpanded && !calendar.editingReminder && !!calendar.selectedHoliday
                        text: calendar.selectedHoliday
                        color: clock.surfaceText(clock.settings.holidayColor, clock.settings.popupColor)
                        wrapMode: Text.Wrap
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
