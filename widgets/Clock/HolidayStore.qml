import QtQuick
import Yasb
import "../../layouts/scartoni.felidbar" as Addon
import "../../themes/ColorSchemes"
import "Holidays.js" as Holidays

QtObject {
    id: store

    required property int year
    required property bool active
    required property bool panelOpen
    readonly property bool enabled: ColorSchemes.options.showHolidays
    property var region: ({ code: "", label: "" })
    readonly property string key: enabled && region.code && year >= 1000 && year <= 9999 ? `${region.code}-${year}` : ""
    readonly property var entries: !key ? [] : region.code === "BR" ? Holidays.forYear(year, region.local)
        : loadedKey === key ? remote : []
    readonly property bool unavailable: enabled && (!key || (failed && !entries.length))
    property string loadedKey: ""
    property var remote: []
    property var request: null
    property bool failed: false
    property double retryAt: 0

    function name(item: var): string {
        if (!item)
            return ""
        return item.nameKey ? ColorSchemes.translate(item.nameKey)
            : ColorSchemes.language === "en" ? item.name : item.localName || item.name
    }

    function onDate(date: date): var {
        return entries.find(item => item.month === date.getMonth() && item.day === date.getDate()) ?? null
    }

    function stop() {
        const previous = request
        request = null
        timeout.stop()
        previous?.abort()
    }

    Component.onDestruction: stop()
    onKeyChanged: {
        stop()
        failed = false
        retryAt = 0
        if (active)
            Qt.callLater(load)
    }
    onActiveChanged: if (active) Qt.callLater(refreshRegion)
    onPanelOpenChanged: if (panelOpen) Qt.callLater(refreshRegion)
    onEnabledChanged: if (enabled && active) Qt.callLater(refreshRegion)

    // A second WeatherForecast could start a feed when Weather is hidden.
    function refreshRegion() {
        if (!active || !enabled)
            return
        const path = "%LOCALAPPDATA%/YASB/services/weather/locations.json"
        let place = null
        try {
            const saved = FileStore.exists(path) ? JSON.parse(FileStore.read(path)).weather : null
            if (Number.isFinite(saved?.latitude) && Number.isFinite(saved?.longitude))
                place = saved
        } catch (error) {
            // The service may be updating the file. Retry on the next opening.
            return
        }
        region = Holidays.region(place, Qt.locale())
        load()
    }

    readonly property Timer timeout: Timer {
        interval: 10000
        onTriggered: {
            store.stop()
            store.failed = true
        }
    }

    function load() {
        if (!active || !key || region.code === "BR" || request || Date.now() < retryAt)
            return
        const path = Addon.Storage.file(`Clock/holidays/${key}.json`)
        const code = region.code
        const targetYear = year
        const now = Date.now()
        if (FileStore.exists(path)) {
            try {
                const cache = JSON.parse(FileStore.read(path))
                const parsed = Holidays.parse(cache.data, code, targetYear)
                if (parsed) {
                    remote = parsed
                    loadedKey = key
                    if (cache.saved <= now && now - cache.saved < 30 * 86400000) {
                        retryAt = cache.saved + 30 * 86400000
                        return
                    }
                }
            } catch (error) {
                // A damaged cache is replaced only after a valid response.
            }
        }
        if (!panelOpen)
            return
        retryAt = now + 300000
        const xhr = new XMLHttpRequest()
        request = xhr
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || request !== xhr)
                return
            request = null
            timeout.stop()
            failed = true
            if (xhr.status !== 200)
                return
            try {
                const data = JSON.parse(xhr.responseText)
                const parsed = Holidays.parse(data, code, targetYear)
                if (!parsed)
                    return
                remote = parsed
                loadedKey = key
                failed = false
                const saved = Date.now()
                retryAt = saved + 30 * 86400000
                if (path)
                    FileStore.write(path, JSON.stringify({ saved, data }))
            } catch (error) {
                failed = true
            }
        }
        xhr.open("GET", `https://date.nager.at/api/v3/PublicHolidays/${targetYear}/${code}`)
        timeout.restart()
        xhr.send()
    }
}
