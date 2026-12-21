// Windows Script Host has no JSON.stringify. ASCII escapes preserve labels across console code pages.
function quote(value) {
    return '"' + String(value == null ? "" : value).replace(/[\x00-\x1f"\\\x7f-\uffff]/g, function (c) {
        return "\\u" + ("000" + c.charCodeAt(0).toString(16)).slice(-4);
    }) + '"';
}

function query(provider, statement, visit) {
    var rows = new Enumerator(provider.ExecQuery(statement, "WQL", 48));
    for (; !rows.atEnd(); rows.moveNext())
        visit(rows.item());
}

function readAdapters() {
    var names = [];
    query(GetObject("winmgmts:root\\StandardCimv2"),
        "SELECT Name FROM MSFT_NetAdapter WHERE Hidden = FALSE AND InterfaceOperationalStatus = 1",
        function (adapter) { names.push(quote(adapter.Name)); });
    WScript.StdOut.WriteLine("[" + names.sort().join(",") + "]");
}

function readDisks() {
    var storage = GetObject("winmgmts:root\\Microsoft\\Windows\\Storage");
    var disks = [], volumes = [], letters = {}, known = {};
    var media = { 3: "HDD", 4: "SSD", 5: "SCM" };
    var bus = ["Unknown", "SCSI", "ATAPI", "ATA", "1394", "SSA", "Fibre Channel", "USB", "RAID",
        "iSCSI", "SAS", "SATA", "SD", "MMC", "Unknown", "File Backed Virtual", "Storage Spaces", "NVMe", "SCM", "UFS"];
    var health = ["Healthy", "Warning", "Unhealthy"];
    query(storage, "SELECT DeviceId,UniqueId,FriendlyName,MediaType,BusType,HealthStatus,Size FROM MSFT_PhysicalDisk", function (d) {
        if (!/^\d+$/.test(d.DeviceId))
            return;
        var number = Number(d.DeviceId);
        known[number] = true;
        disks.push('{"number":' + number + ',"uniqueId":' + quote(String(d.UniqueId || "").replace(/^\s+|\s+$/g, ""))
            + ',"model":' + quote(String(d.FriendlyName || "").replace(/^\s+|\s+$/g, ""))
            + ',"mediaType":' + quote(media[d.MediaType] || "Unspecified") + ',"busType":' + quote(bus[d.BusType] || "Unknown")
            + ',"health":' + quote(health[d.HealthStatus] || "Unknown") + ',"size":' + Number(d.Size) + '}');
    });
    query(storage, "SELECT DriveLetter,DiskNumber FROM MSFT_Partition", function (partition) {
        if (partition.DriveLetter)
            letters[String.fromCharCode(partition.DriveLetter)] = partition.DiskNumber;
    });
    query(GetObject("winmgmts:root\\cimv2"), "SELECT DeviceID,VolumeName,Size,FreeSpace FROM Win32_LogicalDisk WHERE DriveType = 3", function (v) {
        var letter = v.DeviceID.charAt(0), disk = letters[letter];
        if (known[disk])
            volumes.push('{"letter":' + quote(letter) + ',"label":' + quote(v.VolumeName) + ',"size":' + Number(v.Size)
                + ',"free":' + Number(v.FreeSpace) + ',"disk":' + disk + '}');
    });
    WScript.StdOut.WriteLine('{"disks":[' + disks.join(",") + '],"volumes":[' + volumes.join(",") + ']}');
}

if (WScript.Arguments(0) === "adapters")
    readAdapters();
else
    readDisks();
