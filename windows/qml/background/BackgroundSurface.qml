// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

// Windows equivalent of the upstream per-screen background layer
// (`modules/background/Background.qml`): one click-through window per screen
// parked behind normal windows, hosting the original two-layer
// `qs.modules.background.Wallpaper` component.  The upstream Visualiser and
// DesktopClock overlays are not part of the P1 port (both default to disabled
// in the upstream config).

import QtQuick
import Quickshell
import Hyprora.Ui
import Hyprstack.Config
import qs.modules.background

BackgroundWindow {
    id: win

    property var shellScreen: WindowsInfo.screenFor(win.targetScreen ?? win.screen)
    color: Config.background.wallpaperEnabled ? "black" : "transparent"

    Item {
        id: behindClock

        anchors.fill: parent

        Loader {
            id: wallpaper

            asynchronous: true

            anchors.fill: parent
            active: Config.background.enabled && Config.background.wallpaperEnabled

            sourceComponent: Wallpaper {}
        }
    }

    Component.onCompleted: win.prepareForShow()
}
