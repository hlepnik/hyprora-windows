// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Bar OS mark, ported from shell/modules/bar/components/OsIcon.qml.
// The layout footprint is round(body.large.pointSize * 1.2) = 19 DIP while the
// Hyprstack logo itself is round(body.large.pointSize * 1.6) = 26 DIP,
// centred inside. Clicking the launcher is deferred in this prototype, so the
// mark is intentionally non-interactive.
Item {
    id: root

    implicitWidth: Math.round(16 * 1.2)
    implicitHeight: Math.round(16 * 1.2)

    HyprLogo {
        anchors.centerIn: parent
        width: Math.round(16 * 1.6)
        height: width
        topColour: Theme.primary
        bottomColour: Theme.text
    }
}
