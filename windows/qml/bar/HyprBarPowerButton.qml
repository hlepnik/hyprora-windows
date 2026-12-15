// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Power button, ported from shell/modules/bar/components/Power.qml: layout
// width icon.implicitHeight + 8, centred circular StateLayer of the same
// diameter, m3error "power_settings_new" at icon.small Bold weight. Upstream
// toggles the session menu; in this prototype the click exits Hyprora, which
// is the real panel close action used by the P1 acceptance harness.
Item {
    id: root

    signal clicked()

    // At least 32 DIP so the P1 exit target at (1898, 20) on the right edge
    // stays inside the power button's hit area.
    readonly property real layerSize: Math.max(32, icon.implicitHeight + 8)

    implicitWidth: Math.max(32, icon.implicitHeight + 8)
    implicitHeight: icon.implicitHeight

    Accessible.role: Accessible.Button
    Accessible.name: "Exit Hyprora"

    HyprBarStateLayer {
        anchors.centerIn: parent
        width: root.layerSize
        height: root.layerSize
        stateColor: Theme.text
        cornerRadius: width / 2
        onClicked: root.clicked()
    }

    HyprBarIcon {
        id: icon

        anchors.centerIn: parent
        text: "power_settings_new"
        color: Theme.error
        weightValue: 700 // icon.small weight(Font.Bold)
        font.pointSize: 15
    }
}
