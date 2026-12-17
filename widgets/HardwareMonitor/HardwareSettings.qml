pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes
import "../../themes" as Themes
import "../../components" as Shared
import "../../themes/ColorSchemes"
import "../Drives/drives-logic.js" as DriveLogic

ColumnLayout {
    id: editor

    required property Theme theme
    required property Flickable settingsViewport
    readonly property var options: IndicatorPreferences.options
    readonly property string unavailable: ColorSchemes.translate("common.unavailable")
    readonly property var metricChoices: [
        { label: ColorSchemes.translate("hardware.metricUsage"), value: "usage" },
        { label: ColorSchemes.translate("weather.temperature"), value: "temperature" }
    ]
    readonly property bool gpuAvailable: HardwareInventory.gpuAvailable || (gpuProbe.item?.available ?? false)
    readonly property var availableIndicators: IndicatorPreferences.order.filter(key => key !== "gpu" || gpuAvailable)
    readonly property var shownIndicators: {
        const shown = availableIndicators.filter(key => IndicatorPreferences.indicators[key])
        return shown.length ? shown : ["cpu"]
    }
    property string indicatorMessage: ""
    spacing: 7
    Component.onCompleted: HardwareInventory.refreshChoices()

    function toggleIndicator(key: string): void {
        const shown = shownIndicators.includes(key)
        indicatorMessage = ""
        if (shown && shownIndicators.length === 1) {
            indicatorMessage = ColorSchemes.translate("hardware.keepOneIndicator")
            return
        }
        IndicatorPreferences.setShown(key, !shown)
    }

    function optionsWithSaved(choices: var, saved: string, missing: string): var {
        return saved && !choices.some(choice => choice.value === saved)
            ? [...choices, { label: missing, value: saved }] : choices
    }

    Loader {
        id: gpuProbe
        visible: false
        active: HardwareInventory.monitors.length === 0
        sourceComponent: GpuMonitor {}
    }

    Connections {
        target: editor.Window.window
        function onActiveFocusItemChanged() {
            const focused = editor.Window.window.activeFocusItem
            for (let item = focused; item; item = item.parent) {
                if (item !== editor)
                    continue
                const viewport = editor.settingsViewport
                const top = focused.mapToItem(viewport, 0, 0).y
                const delta = top < 0 ? top : Math.max(0, top + focused.height - viewport.height)
                if (delta)
                    viewport.contentY = Math.max(0, Math.min(viewport.contentHeight - viewport.height, viewport.contentY + delta))
                break
            }
        }
    }

    component SettingsText: Text {
        color: editor.theme.colors.text
        font: editor.theme.popup.font
        textFormat: Text.PlainText
    }

    component SettingsButton: Button {
        id: button

        property bool selected: false
        implicitHeight: 34
        implicitWidth: Math.max(34, implicitContentWidth + leftPadding + rightPadding)
        leftPadding: 8
        rightPadding: 8
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.6

        contentItem: SettingsText {
            text: button.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: height / 2
            color: button.selected ? Qt.tint(editor.theme.colors.card, Qt.alpha(editor.theme.colors.accent, 0.18))
                : button.hovered || button.down ? editor.theme.colors.controlHover : editor.theme.colors.card
            border.width: button.visualFocus ? 1 : 0
            border.color: editor.theme.colors.accent
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component SettingsIcon: Text {
        font.family: editor.theme.popup.iconFont.family
        font.variableAxes: editor.theme.popup.iconFont.variableAxes
        font.pixelSize: 16
        color: editor.theme.colors.text
        Accessible.ignored: true
    }

    component SettingsChoice: ColumnLayout {
        id: choice

        required property string label
        required property var choices
        required property var value
        readonly property int preferredIndex: choices.findIndex(option => option.value === value)
        signal chosen(var value)
        Layout.fillWidth: true
        spacing: 3

        SettingsText {
            Layout.fillWidth: true
            text: choice.label
            wrapMode: Text.Wrap
            color: editor.theme.colors.textSecondary
        }

        ComboBox {
            id: picker
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: 34
            model: choice.choices
            textRole: "label"
            valueRole: "value"
            currentIndex: choice.preferredIndex
            displayText: choice.choices[choice.preferredIndex]?.label ?? ""
            Accessible.name: choice.label
            font: editor.theme.popup.font
            palette.text: editor.theme.colors.text
            palette.buttonText: editor.theme.colors.text
            palette.windowText: editor.theme.colors.text
            palette.window: editor.theme.popup.background
            palette.base: editor.theme.popup.background
            palette.highlight: editor.theme.colors.accent
            palette.highlightedText: editor.theme.colors.textOnAccent
            onActivated: {
                choice.chosen(currentValue)
                currentIndex = Qt.binding(() => choice.preferredIndex)
            }
            background: Rectangle {
                radius: height / 2
                color: picker.hovered ? editor.theme.colors.controlHover : editor.theme.colors.card
                border.width: picker.visualFocus ? 1 : 0
                border.color: editor.theme.colors.accent
            }
            popup: Popup {
                id: optionsPopup

                readonly property int optionHeight: 34
                readonly property int gap: 4

                // Keep the settings window active when moving between selectors.
                popupType: Popup.Item
                width: picker.width
                padding: 4
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                onAboutToShow: {
                    picker.currentIndex = Qt.binding(() => choice.preferredIndex)
                    const top = picker.mapToItem(null, 0, 0).y
                    const above = Math.max(0, top - gap)
                    const below = Math.max(0, editor.Window.height - top - picker.height - gap)
                    const desiredHeight = picker.count * optionHeight + topPadding + bottomPadding
                    const openAbove = desiredHeight > below && above > below
                    height = Math.min(desiredHeight, openAbove ? above : below)
                    y = openAbove ? -height - gap : picker.height + gap
                }

                Connections {
                    target: editor.Window.window
                    function onActiveChanged() {
                        if (!editor.Window.window.active)
                            optionsPopup.close()
                    }
                }

                background: Rectangle {
                    radius: 15
                    color: editor.theme.colors.card
                    border.width: (editor.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: editor.theme.popup.border
                }

                contentItem: ListView {
                    model: picker.delegateModel
                    currentIndex: picker.highlightedIndex
                    clip: true
                    ScrollBar.vertical: ScrollBar {}
                }
            }
            delegate: ItemDelegate {
                id: optionRow
                required property int index

                width: picker.popup.availableWidth
                implicitHeight: optionsPopup.optionHeight
                leftPadding: 10
                rightPadding: 10
                topPadding: 0
                bottomPadding: 0
                highlighted: picker.highlightedIndex === index
                text: picker.textAt(index)
                font: picker.font

                contentItem: SettingsText {
                    text: optionRow.text
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                    color: optionRow.index === picker.currentIndex ? editor.theme.colors.accent : editor.theme.colors.text
                }
                background: Rectangle {
                    radius: 10
                    color: optionRow.highlighted || optionRow.hovered ? editor.theme.colors.controlHover : "transparent"
                }
            }
        }
    }

    SettingsText {
        Layout.fillWidth: true
        text: ColorSchemes.translate("hardware.barIndicators")
        font.weight: Font.DemiBold
    }

    ColumnLayout {
        id: indicatorEditor
        Layout.fillWidth: true
        spacing: 6

        readonly property int cardHeight: 48
        readonly property real stride: cardHeight + spacing
        property int sourceIndex: -1
        property real pressY: 0
        property real pointerY: 0
        property real startScrollY: 0
        readonly property int targetIndex: sourceIndex < 0 ? -1
            : Math.max(0, Math.min(indicatorRows.count - 1, sourceIndex
                + Math.round((pointerY - pressY + editor.settingsViewport.contentY - startScrollY) / stride)))
        onVisibleChanged: {
            if (!visible)
                sourceIndex = -1
        }

        function moveWithKeys(index: int, step: int): void {
            const target = index + step
            if (target < 0 || target >= indicatorRows.count)
                return
            const key = IndicatorPreferences.order[index]
            IndicatorPreferences.move(index, step)
            Qt.callLater(() => {
                if (editor.visible) {
                    const row = IndicatorPreferences.order.indexOf(key)
                    indicatorRows.itemAt(row)?.reorderButton.forceActiveFocus(Qt.TabFocusReason)
                }
            })
        }

        Shared.DragAutoScroll {
            target: editor.settingsViewport
            dragging: indicatorEditor.sourceIndex >= 0
            pointerY: indicatorEditor.pointerY
        }

        Repeater {
            id: indicatorRows
            model: IndicatorPreferences.order

            delegate: Rectangle {
                id: settingRow
                required property string modelData
                required property int index
                readonly property string label: HardwareInventory.indicatorTitles[modelData]
                readonly property bool shown: editor.shownIndicators.includes(modelData)
                property alias reorderButton: reorder
                Layout.fillWidth: true
                implicitHeight: indicatorEditor.cardHeight
                z: indicatorEditor.sourceIndex === index ? 1 : 0
                radius: 14
                color: shown ? Qt.tint(editor.theme.colors.card, Qt.alpha(editor.theme.colors.accent, 0.09))
                    : editor.theme.colors.card

                transform: Translate {
                    y: {
                        const source = indicatorEditor.sourceIndex
                        const target = indicatorEditor.targetIndex
                        const stride = indicatorEditor.stride
                        if (source < 0)
                            return 0
                        if (source === settingRow.index)
                            return (target - source) * stride
                        if (source < settingRow.index && settingRow.index <= target)
                            return -stride
                        if (target <= settingRow.index && settingRow.index < source)
                            return stride
                        return 0
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 4

                    SettingsButton {
                        id: indicatorToggle
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        enabled: editor.availableIndicators.includes(settingRow.modelData)
                        Accessible.role: Accessible.CheckBox
                        Accessible.checkable: true
                        Accessible.checked: settingRow.shown
                        Accessible.name: ColorSchemes.translate("hardware.showIndicator").arg(settingRow.label)
                        Accessible.description: enabled ? "" : editor.unavailable
                        onClicked: editor.toggleIndicator(settingRow.modelData)

                        background: Rectangle {
                            radius: 12
                            color: indicatorToggle.hovered || indicatorToggle.down
                                ? editor.theme.colors.controlHover : "transparent"
                            border.width: indicatorToggle.visualFocus ? 1 : 0
                            border.color: editor.theme.colors.accent
                        }
                        contentItem: RowLayout {
                            spacing: 8
                            Rectangle {
                                implicitWidth: 34
                                implicitHeight: 34
                                radius: height / 2
                                color: settingRow.shown ? editor.theme.colors.accent : editor.theme.colors.control

                                SettingsIcon {
                                    anchors.centerIn: parent
                                    text: settingRow.shown ? "\ue834" : "\ue835"
                                    color: settingRow.shown ? editor.theme.colors.textOnAccent : editor.theme.colors.text
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                SettingsText {
                                    Layout.fillWidth: true
                                    text: settingRow.label
                                    elide: Text.ElideRight
                                }
                                SettingsText {
                                    Layout.fillWidth: true
                                    text: indicatorToggle.enabled ? ColorSchemes.translate(settingRow.shown
                                        ? "hardware.indicatorVisible" : "hardware.indicatorHidden") : editor.unavailable
                                    color: editor.theme.colors.textSecondary
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    SettingsButton {
                        id: reorder
                        selected: indicatorEditor.sourceIndex === settingRow.index
                        Accessible.name: ColorSchemes.translate("hardware.reorderIndicator").arg(settingRow.label)
                        Accessible.description: ColorSchemes.translate("hardware.reorderIndicatorKeys")
                        Keys.onUpPressed: indicatorEditor.moveWithKeys(settingRow.index, -1)
                        Keys.onDownPressed: indicatorEditor.moveWithKeys(settingRow.index, 1)
                        contentItem: SettingsIcon {
                            text: "\ue945"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        MouseArea {
                            anchors.fill: parent
                            preventStealing: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: mouse => {
                                editor.settingsViewport.cancelFlick()
                                indicatorEditor.pressY = mapToItem(editor.settingsViewport, mouse.x, mouse.y).y
                                indicatorEditor.pointerY = indicatorEditor.pressY
                                indicatorEditor.startScrollY = editor.settingsViewport.contentY
                            }
                            onPositionChanged: mouse => {
                                if (!pressed)
                                    return
                                indicatorEditor.pointerY = mapToItem(editor.settingsViewport, mouse.x, mouse.y).y
                                if (indicatorEditor.sourceIndex < 0
                                    && Math.abs(indicatorEditor.pointerY - indicatorEditor.pressY) >= Qt.styleHints.startDragDistance)
                                    indicatorEditor.sourceIndex = settingRow.index
                            }
                            onReleased: {
                                const source = indicatorEditor.sourceIndex
                                const target = indicatorEditor.targetIndex
                                indicatorEditor.sourceIndex = -1
                                if (source >= 0 && target !== source)
                                    IndicatorPreferences.move(source, target - source)
                            }
                            onCanceled: indicatorEditor.sourceIndex = -1
                        }
                    }
                }
            }
        }
    }

    SettingsText {
        Layout.fillWidth: true
        visible: text !== ""
        text: editor.indicatorMessage || (IndicatorPreferences.saveFailed
            ? ColorSchemes.translate("hardware.indicatorSaveFailed") : "")
        wrapMode: Text.Wrap
        color: editor.theme.colors.warning
        Accessible.role: Accessible.AlertMessage
        Accessible.name: text
    }

    SettingsChoice {
        label: ColorSchemes.translate("hardware.cpuBarMetric")
        value: editor.options.cpuMetric
        choices: editor.metricChoices
        onChosen: value => IndicatorPreferences.change("cpuMetric", value)
    }

    SettingsChoice {
        label: ColorSchemes.translate("hardware.gpuBarMetric")
        value: editor.options.gpuMetric
        choices: editor.metricChoices
        onChosen: value => IndicatorPreferences.change("gpuMetric", value)
    }

    SettingsChoice {
        label: ColorSchemes.translate("hardware.mainDisk")
        value: editor.options.disk
        choices: editor.optionsWithSaved([
            { label: ColorSchemes.translate("hardware.systemDisk"), value: "" },
            ...DriveLogic.join(HardwareInventory.windowsDisks, []).map(disk => ({
                label: `#${disk.number} ${disk.model} ${disk.volumes.map(volume => volume.letter + ":").join(" ")}`.trim(),
                value: HardwareInventory.diskKey(disk)
            }))
        ], value, editor.unavailable)
        onChosen: value => IndicatorPreferences.change("disk", value)
    }

    SettingsChoice {
        label: ColorSchemes.translate("hardware.adapter")
        value: editor.options.adapter
        choices: editor.optionsWithSaved([
            { label: ColorSchemes.translate("hardware.autoAdapter"), value: "" },
            ...HardwareInventory.adapterNames.map(name => ({ label: name, value: name }))
        ], value, `${value} · ${editor.unavailable}`)
        onChosen: value => IndicatorPreferences.change("adapter", value)
    }

    SettingsChoice {
        label: ColorSchemes.translate("hardware.speedUnit")
        value: editor.options.unit
        choices: [
            { label: ColorSchemes.translate("hardware.automatic"), value: "auto" },
            { label: "KB/s", value: "KB" },
            { label: "MB/s", value: "MB" },
            { label: ColorSchemes.translate("hardware.bits"), value: "bits" }
        ]
        onChosen: value => IndicatorPreferences.change("unit", value)
    }

    SettingsChoice {
        label: ColorSchemes.translate("hardware.refreshInterval")
        value: editor.options.interval
        choices: Array.from(IndicatorPreferences.intervals, value => ({
            label: value ? `${value / 1000} s` : ColorSchemes.translate("hardware.defaultInterval"),
            value: value
        }))
        onChosen: value => IndicatorPreferences.change("interval", value)
    }

    SettingsText {
        Layout.fillWidth: true
        text: ColorSchemes.translate("hardware.refreshHint")
        wrapMode: Text.Wrap
        color: editor.theme.colors.textSecondary
    }

    SettingsButton {
        Layout.fillWidth: true
        text: ColorSchemes.translate("hardware.restoreDefaults")
        onClicked: {
            editor.indicatorMessage = ""
            IndicatorPreferences.save(IndicatorPreferences.defaults())
        }
    }
}
