pragma Singleton

import QtQuick
import Quickshell

QtObject {
    property int profile: WindowsInfo.powerProfile
    onProfileChanged: if (profile !== WindowsInfo.powerProfile) WindowsInfo.setPowerProfile(profile)
    property int degradationReason: PerformanceDegradationReason.None
}
