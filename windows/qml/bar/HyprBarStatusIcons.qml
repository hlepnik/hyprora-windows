// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Layouts

// Status cluster, ported from shell/modules/bar/components/StatusIcons.qml.
// Geometry, padding (12 DIP each side), spacing (6 DIP internally, 2 DIP extra
// margin for audio/microphone), colours (m3secondary), typography (mono.medium
// 14pt keyboard layout, icon.medium 18pt filled audio/mic, icon.small 15pt
// network/bluetooth) and the GroupBackground surfaceContainer capsule follow
// the upstream component.
//
// System data is static sample data matching the recorded demo (keyboard
// layout "us", speaker, microphone, Wi-Fi, Bluetooth; battery and lock status
// hidden via local config as in the demo). Real audio/network/Bluetooth
// integration is deferred; see P1.2_VISUAL_COMPARISON.md.
Item {
    id: root

    property color colour: Theme.secondary
    property bool stacking: false
    readonly property int spacing: 6 // Tokens.spacing.medium / 2

    // Demo-observed status set (BarStatusIconConfig order minus battery/lock).
    readonly property var entries: [
        { id: "kbLayout", kind: "mono", glyph: "us", pointSize: 14, fill: 0, margin: 3 },
        { id: "audio", kind: "icon", glyph: "volume_up", pointSize: 18, fill: 1, margin: 2 },
        { id: "microphone", kind: "icon", glyph: "mic", pointSize: 18, fill: 1, margin: 2 },
        { id: "network", kind: "icon", glyph: "wifi", pointSize: 15, fill: 0, margin: 3 },
        { id: "bluetooth", kind: "icon", glyph: "bluetooth", pointSize: 15, fill: 0, margin: 3 }
    ]

    implicitWidth: iconColumn.implicitWidth + 24 // Tokens.padding.medium * 2
    implicitHeight: Theme.barInnerWidth

    clip: true

    // GroupBackground: surfaceContainer capsule, 2*scale inset while stacking.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Math.max(0, root.height - (root.stacking ? 2 * Theme.barScale * 2 : 0))
        z: -1
        radius: height / 2
        color: Theme.surfaceContainer
        antialiasing: true
    }

    RowLayout {
        id: iconColumn

        anchors.centerIn: parent
        spacing: 0

        Repeater {
            model: root.entries.length

            HyprBarStatusEntry {
                required property int index
                readonly property var entry: root.entries[index]

                glyph: entry.glyph
                kind: entry.kind
                pointSize: entry.pointSize
                fill: entry.fill
                weightValue: entry.weight !== undefined ? entry.weight : 400
                colour: root.colour
                margin: entry.margin
                first: index === 0
                last: index === root.entries.length - 1
            }
        }
    }
}
