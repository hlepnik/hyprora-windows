// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

// Full-screen transparent overlay that hosts ported Hyprstack drawers and
// popouts outside the 60 DIP bar window.  The native window region is the
// union of the maskRects computed from visible panels; everything else is
// click-through.  (Upstream keeps bar, drawers and popouts on one layer
// surface with input regions; Windows uses a separate topmost tool window
// with a native window region because the bar window geometry is fixed by
// the P1.2 contract.)

import QtQuick
import Hyprora.Ui
import Hyprstack.Config
import qs.services
import qs.modules.session as Session

OverlayWindow {
    id: overlay

    property var shellScreen: null
    property var screenState: null

    color: "transparent"

    readonly property alias sessionPanel: session

    maskRects: {
        const rects = [];
        // Session drawer (upstream Drawers/Panels.qml: right edge, vertically
        // centred, slides in from the right).
        if (session.visible && session.offsetScale < 1 && session.width > 0 && session.height > 0) {
            const margin = 16;
            rects.push(Qt.rect(session.x - margin, session.y - margin,
                               session.width + margin * 2, session.height + margin * 2));
        }
        return rects;
    }

    Item {
        id: contentRoot
        anchors.fill: parent

        Session.Wrapper {
            id: session

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            screenState: overlay.screenState
            sidebarVisible: false
        }
    }

    Component.onCompleted: prepareForShow()
}
