pragma Singleton

import QtQuick
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: preferences

    readonly property list<string> defaultOrder: ["cpu", "ram", "gpu", "disk", "network"]
    readonly property list<int> intervals: [0, 2000, 5000, 10000, 30000]
    readonly property Preferences.PreferenceFile storage: Preferences.PreferenceFile {
        path: Addon.Storage.file("HardwareMonitor/hardware-monitor-indicators.json")
        accepts: saved => preferences.validOptions(saved)
    }
    readonly property var options: load(JSON.parse(storage.text || "{}"))
    readonly property var order: options.order
    readonly property var indicators: options.indicators
    readonly property bool saveFailed: rejectedSave || storage.failedState !== ""
    property bool rejectedSave: false

    function defaults(): var {
        return {
            order: Array.from(defaultOrder),
            indicators: { cpu: true, ram: true, gpu: true, disk: true, network: false },
            disk: "", adapter: "", unit: "auto", interval: 0,
            cpuMetric: "usage", gpuMetric: "usage"
        }
    }

    function validOptions(saved: var): bool {
        if (!saved || typeof saved !== "object" || Array.isArray(saved))
            return false
        const visibility = saved.indicators ?? saved
        return typeof visibility === "object" && !Array.isArray(visibility)
            && defaultOrder.every(key => visibility[key] === undefined || typeof visibility[key] === "boolean")
            && (saved.order === undefined || (Array.isArray(saved.order) && saved.order.every(key => typeof key === "string")))
            && ["disk", "adapter", "unit", "cpuMetric", "gpuMetric"].every(
                key => saved[key] === undefined || typeof saved[key] === "string")
            && (saved.interval === undefined || Number.isFinite(saved.interval))
    }

    function load(saved: var): var {
        const result = defaults()
        const visibility = saved.indicators ?? saved
        for (const key of defaultOrder)
            if (typeof visibility[key] === "boolean")
                result.indicators[key] = visibility[key]
        if (Array.isArray(saved.order)) {
            const known = saved.order.filter(key => result.order.includes(key))
            result.order = Array.from(new Set([...known, ...result.order]))
        }
        if (typeof saved.disk === "string")
            result.disk = saved.disk
        if (typeof saved.adapter === "string")
            result.adapter = saved.adapter
        if (["auto", "KB", "MB", "bits"].includes(saved.unit))
            result.unit = saved.unit
        if (Array.from(intervals).includes(saved.interval))
            result.interval = saved.interval
        if (saved.cpuMetric === "temperature")
            result.cpuMetric = saved.cpuMetric
        if (saved.gpuMetric === "temperature")
            result.gpuMetric = saved.gpuMetric
        return result
    }

    function setShown(key: string, shown: bool) {
        change("indicators", Object.assign({}, indicators, { [key]: shown }))
    }

    function move(index: int, delta: int) {
        const next = order.slice()
        const target = index + delta
        if (target < 0 || target >= next.length)
            return
        const [key] = next.splice(index, 1)
        next.splice(target, 0, key)
        change("order", next)
    }

    function change(key: string, value: var) {
        save(Object.assign({}, options, { [key]: value }))
    }

    function save(next: var) {
        rejectedSave = !storage.save(JSON.stringify(next, null, 2))
    }
}
