// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// System tray slot, ported from shell/modules/bar/components/Tray.qml.
// The recorded demo has no tray items, so the tray contributes zero width and
// stays invisible while its layout slot is preserved (the upstream
// EntryWrapper keeps the even 12 DIP layout gap on both sides). Real Windows
// notification-area icons are deferred.
Item {
    id: root

    implicitWidth: 0
    implicitHeight: Theme.barInnerWidth
    visible: false
}
