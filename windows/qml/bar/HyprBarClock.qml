// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Layouts

// Bar clock, ported from shell/modules/bar/components/Clock.qml with the
// default BarClockConfig (background=false, showDate=false, showIcon=true,
// showSeconds=false). Colour is m3tertiary; the time uses body.small scaled
// by 1.1 (int(12 * 1.1) = 13pt). The live value comes from the Windows local
// clock (24-hour HH:MM). Opening the dashboard on click is deferred, so the
// clock is non-interactive.
Item {
    id: root

    readonly property int padding: 4 // background=false -> padding.extraSmall
    property date now: new Date()

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: Theme.barInnerWidth

    Accessible.role: Accessible.StaticText
    Accessible.name: "Clock " + timeText.text

    Timer {
        interval: 250
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    RowLayout {
        id: layout

        anchors.centerIn: parent
        spacing: 8 // Tokens.spacing.small

        HyprBarIcon {
            Layout.alignment: Qt.AlignVCenter
            text: "calendar_month"
            color: Theme.tertiary
            font.pointSize: 15 // icon.small
        }

        HyprBarText {
            id: timeText

            Layout.alignment: Qt.AlignVCenter
            text: {
                const d = root.now;
                const hh = ("0" + d.getHours()).slice(-2);
                const mm = ("0" + d.getMinutes()).slice(-2);
                return hh + ":" + mm;
            }
            color: Theme.tertiary
            font.pointSize: 13 // int(body.small 12pt * 1.1)
        }
    }
}
