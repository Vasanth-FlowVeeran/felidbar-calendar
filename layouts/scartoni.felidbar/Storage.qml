pragma Singleton

import QtQml
import Yasb
import Yasb.Common

// DataFolder derives its namespace from the directory declaring it.
QtObject {
    readonly property DataFolder folder: DataFolder {}
    readonly property string configOutput: folder.file("config.yaml")
    readonly property bool exportOnly: configOutput !== "config.yaml"

    function saveConfig(text: string): bool {
        return configOutput !== "" && text !== "" && FileStore.write(configOutput, text)
    }

    function file(relative: string): string {
        return folder.file(relative)
    }
}
