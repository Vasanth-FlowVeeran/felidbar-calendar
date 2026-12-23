pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQml.WorkerScript
import Yasb
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: feeds
    readonly property string path: Addon.Storage.file("Clock/calendars.json")
    property string original: FileStore.read(path)
    property var sources: readSources()
    property var results: ({})
    property var failures: ({})
    property var loaded: ({})
    property var checked: ({})
    property var queue: []
    property string pending: ""
    property var request: null
    property string download: ""
    property string errorKey: ""
    property int revision: 0
    property real from: 0
    property real to: 0
    readonly property var next: {
        let first = null
        for (const item of sources) {
            const event = results[item.id]?.next
            if (item.visible && event && (!first || event.start < first.start))
                first = event
        }
        return first
    }
    readonly property TimeZones zones: TimeZones {}
    readonly property Timer timeout: Timer {
        interval: 15000
        onTriggered: feeds.finish(false)
    }
    readonly property Component factory: Component {
        WorkerScript {
            source: Qt.resolvedUrl("CalendarWorker.js")
            onMessage: reply => feeds.receive(reply)
        }
    }
    property var worker: null

    function readSources(): var {
        if (!FileStore.exists(path))
            return []
        try {
            const list = JSON.parse(original)
            if (Array.isArray(list) && list.length <= 8 && list.every(c => c && /^[0-9]+$/.test(c.id)
                    && typeof c.name === "string" && typeof c.url === "string" && valid(c.url)
                    && typeof c.visible === "boolean" && Number.isInteger(c.color) && c.color >= 0 && c.color < 4))
                return list
        } catch (_) {}
        errorKey = "agenda.storage"
        return []
    }

    function valid(value: string): bool {
        return /^(?:(?:https|webcal):\/\/[a-z0-9.-]+(?::\d+)?\/[^\s\\]+|%[A-Z_][A-Z0-9_]*%)$/i.test(value)
    }

    function cache(id: string): string {
        return Addon.Storage.file("Clock/feeds/" + id + ".ics")
    }

    function save(list: var): bool {
        const text = JSON.stringify(list)
        if (errorKey === "agenda.storage" || FileStore.read(path) !== original || !FileStore.write(path, text)) {
            errorKey = "agenda.storage"
            return false
        }
        sources = list
        original = text
        errorKey = ""
        return true
    }

    function add(name: string, address: string): bool {
        const url = address.trim().replace(/^webcal:/i, "https:")
        if (!name.trim() || !valid(url) || sources.length >= 8 || sources.some(c => c.url === url)) {
            errorKey = "agenda.invalid"
            return false
        }
        const id = String(Date.now())
        if (!save([...sources, { id, name: name.trim(), url, color: sources.length % 4, visible: true }]))
            return false
        refresh()
        return true
    }

    function change(id: string, remove: bool) {
        const list = remove ? sources.filter(c => c.id !== id)
            : sources.map(c => c.id === id ? Object.assign({}, c, { visible: !c.visible }) : c)
        if (!save(list))
            return
        if (remove) {
            worker?.sendMessage({ id, remove: true })
            delete results[id]
            delete checked[id]
            delete loaded[id]
            delete failures[id]
            if (FileStore.exists(cache(id)) && !FileStore.write(cache(id), ""))
                errorKey = "agenda.cache"
        }
        if (pending === id)
            finish(false)
        if (!sources.length && worker) {
            worker.destroy()
            worker = null
        }
        if (!remove && list.some(c => c.id === id && c.visible))
            open(new Date(from).getFullYear(), new Date(from).getMonth())
        else
            refresh()
    }

    function open(year: int, month: int) {
        from = new Date(year, month, 1).getTime()
        to = new Date(year, month + 1, 1).getTime()
        revision++
        for (const item of sources) {
            if (!item.visible)
                continue
            if (loaded[item.id])
                index(item.id, "")
            else {
                const text = FileStore.read(cache(item.id))
                if (text)
                    index(item.id, text)
            }
        }
        refresh()
    }

    function index(id: string, text: string) {
        if (!worker)
            worker = factory.createObject(feeds)
        const message = { id, from, to, revision, now: Date.now(), fresh: pending === id && !!download && text === download }
        if (text) {
            const offsets = {}
            const pattern = /;TZID="?\/?([A-Za-z_]+\/[A-Za-z0-9_+/-]+)"?[:;]/g
            let match
            let count = 0
            while ((match = pattern.exec(text)) && count < 32) {
                const zone = match[1]
                if (zone in offsets)
                    continue
                const date = zones.format(zone, "yyyy-MM-dd HH:mm", "C")
                const parts = /^(\d+)-(\d+)-(\d+) (\d+):(\d+)$/.exec(date)
                if (parts) {
                    const there = Date.UTC(+parts[1], +parts[2] - 1, +parts[3], +parts[4], +parts[5])
                    offsets[zone] = Math.round((there - Date.now()) / 900000) * 15
                }
                count++
            }
            message.text = text
            message.offsets = offsets
        }
        worker.sendMessage(message)
    }

    function receive(reply: var) {
        const id = reply.id
        if (!sources.some(c => c.id === id))
            return
        if (!reply.failed) {
            loaded[id] = true
            if (reply.revision === revision)
                results = Object.assign({}, results, { [id]: reply })
            else
                index(id, "")
        }
        if (reply.fresh && id === pending && download) {
            if (!reply.failed && !FileStore.write(cache(id), download))
                errorKey = "agenda.cache"
            finish(!reply.failed)
        }
    }

    function refresh(force = false) {
        const now = Date.now()
        queue = sources.filter(c => c.visible && c.id !== pending
            && (force || (checked[c.id] ?? 0) <= now)).map(c => c.id)
        advance()
    }

    function advance() {
        if (pending || !queue.length)
            return
        const id = queue[0]
        queue = queue.slice(1)
        const item = sources.find(c => c.id === id && c.visible)
        if (!item) {
            advance()
            return
        }
        pending = id
        const address = item.url.startsWith("%") ? Environment.value(item.url.slice(1, -1)) : item.url
        const url = (address || "").replace(/^webcal:/i, "https:")
        if (!valid(url) || !/^https:\/\//i.test(url)) {
            finish(false)
            return
        }
        const xhr = new XMLHttpRequest()
        request = xhr
        xhr.onreadystatechange = () => {
            if (xhr !== feeds.request || xhr.readyState !== XMLHttpRequest.DONE)
                return
            feeds.request = null
            feeds.timeout.stop()
            if (xhr.status !== 200 || !xhr.responseText || xhr.responseText.length > 4194304) {
                feeds.finish(false)
                return
            }
            feeds.download = xhr.responseText
            feeds.index(id, feeds.download)
        }
        try {
            xhr.open("GET", url)
            timeout.restart()
            xhr.send()
        } catch (_) {
            finish(false)
        }
    }

    function finish(ok: bool) {
        timeout.stop()
        const xhr = request
        request = null
        xhr?.abort()
        const id = pending
        if (sources.some(c => c.id === id)) {
            checked[id] = Date.now() + (ok ? 1800000 : 300000)
            failures = Object.assign({}, failures, { [id]: !ok })
        }
        download = ""
        pending = ""
        advance()
    }

    function events(key: string): var {
        const rows = []
        for (const item of sources) {
            if (!item.visible)
                continue
            for (const event of results[item.id]?.days[key] ?? [])
                rows.push({ event, name: item.name, color: item.color })
        }
        return rows.sort((a, b) => a.event.start - b.event.start)
    }

    function colorsFor(key: string): var {
        const colors = []
        for (const item of sources) {
            if (item.visible && results[item.id]?.days[key]?.length && !colors.includes(item.color)) {
                colors.push(item.color)
                if (colors.length === 2)
                    break
            }
        }
        return colors
    }
}
