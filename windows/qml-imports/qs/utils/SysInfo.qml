// Windows adapter for qs.utils.SysInfo.  Uses QSysInfo-backed values on
// Windows and keeps the upstream default logo (the Hyprstack mark) so the
// bar's OsIcon renders Logo.qml.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string osName: "Windows"
    property string osPrettyName: "Windows"
    property string osId: "windows"
    property var osIdLike: []
    property string osLogo: ""
    property bool isDefaultLogo: true

    property int refCount: 0
    property string uptime: ""
    property string uptimeShort: ""
    readonly property string user: WindowsInfo.env("USERNAME") || WindowsInfo.env("USER") || ""
    readonly property string wm: "Hyprora"
    readonly property string shell: "hyprora"
    property string kernel: ""
    property string hostname: WindowsInfo.env("COMPUTERNAME") || ""
    property string firmware: ""
    property string boardVendor: ""
    property string boardName: ""
    readonly property string device: hostname
}
