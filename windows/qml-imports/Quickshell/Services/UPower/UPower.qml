// Windows adapter for Quickshell.Services.UPower.UPower.  Battery state comes
// from the Win32 GetSystemPowerStatus poller in WindowsInfo.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property QtObject displayDevice: QtObject {
        readonly property bool isLaptopBattery: WindowsInfo.hasBattery
        readonly property real percentage: WindowsInfo.batteryPercent
        readonly property int state: {
            if (WindowsInfo.batteryCharging)
                return UPowerDeviceState.Charging;
            if (WindowsInfo.onBattery)
                return UPowerDeviceState.Discharging;
            return UPowerDeviceState.FullyCharged;
        }
        readonly property int timeToEmpty: WindowsInfo.onBattery ? WindowsInfo.batteryLifeTime : 0
        readonly property int timeToFull: 0
    }
    readonly property bool onBattery: WindowsInfo.onBattery
}
