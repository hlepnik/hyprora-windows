// Windows adapter for qs.services.Time.  Replaces Quickshell's SystemClock
// with a QML Timer over the system clock; keeps the upstream API and uses
// Qt.locale() formatting through Tr.locale.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.I18n

Singleton {
    id: root

    // Visible clocks that display seconds.
    property int refCount: 0
    property bool recordingActive: false
    property bool enabled: true
    property date date: new Date()
    readonly property int hours: date.getHours()
    readonly property int minutes: date.getMinutes()
    readonly property int seconds: date.getSeconds()

    readonly property string timeStr: format(Units.twelveHourClock ? "hh:mm:A" : "hh:mm")
    readonly property var timeComponents: timeStr.split(":")
    readonly property string hourStr: timeComponents[0] ?? ""
    readonly property string minuteStr: timeComponents[1] ?? ""
    readonly property string amPmStr: timeComponents[2] ?? ""

    function format(fmt: string): string {
        return date.toLocaleString(Tr.locale, fmt);
    }

    Timer {
        id: clock

        interval: 100
        repeat: true
        running: root.enabled
        triggeredOnStart: true

        onTriggered: {
            const now = new Date();
            if (now.getSeconds() !== root.date.getSeconds()
                    || now.getMinutes() !== root.date.getMinutes()
                    || Math.abs(now.getTime() - root.date.getTime()) > 1000)
                root.date = now;
        }
    }
}
