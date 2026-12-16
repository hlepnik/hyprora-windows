// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import Quickshell
import Hyprstack.Blobs
import Hyprstack.Config
import qs.components
import qs.services
import qs.modules.bar
import qs.modules.bar.popouts as BarPopouts
import qs.modules.session as Session

// Root surface of a single Hyprora shell window (module Hyprora.Ui).
//
// Upstream Hyprstack draws the whole shell in one full-screen layer surface
// (`modules/drawers/ContentWindow.qml`): a transparent window whose only
// painted background is the SDF desktop frame (`BlobGroup` + `DesktopFrame`,
// a `BlobInvertedRect` rendered by blob.frag) and whose input region is the
// frame band plus the currently open panels/popouts.  The Windows port uses
// the same composition: a full-screen transparent topmost OverlayWindow with
// the original BlobGroup/BlobInvertedRect frame geometry, the original
// BarWrapper/Bar, and a native window region (`maskFullScreen` minus the
// rounded desktop hole) so clicks inside the frame reach the desktop while
// the frame band and open panels stay interactive.
//
// The 60 DIP PanelWindow class is kept untouched (and still unit-tested); the
// actual shell window is full-screen because the frame, popouts and drawers
// need the whole surface, exactly like the upstream layer surface.
OverlayWindow {
    id: root

    color: "transparent"

    // PanelManager passes the QScreen as `targetScreen`; OverlayWindow sizes
    // itself to that screen's geometry in logical pixels.
    readonly property var qscreen: root.targetScreen ?? root.screen
    readonly property var shellScreen: WindowsInfo.screenFor(root.qscreen)
    readonly property var screenState: ShellState.forScreen(shellScreen)

    // Exposed for diagnostics and the manual acceptance harness.
    readonly property alias bar: barWrapper.content
    readonly property alias panelsHost: interactionWrapper
    readonly property bool simulatedStacking: Hypr.stacking

    // Mirrors the geometry inputs of the upstream ContentWindow.qml.
    readonly property bool hasFullscreen: Hypr.hasFullscreen(Hypr.monitorFor(root.shellScreen)?.activeWorkspace)
    property real fsTransitionProg: hasFullscreen ? 1 : 0

    Behavior on fsTransitionProg {
        Anim {}
    }

    onHasFullscreenChanged: {
        if (root.screenState) {
            root.screenState.launcher = false;
            root.screenState.session = false;
            root.screenState.dashboard = false;
            root.screenState.sidebar = false;
        }
        popoutsHost.close();
    }
    // SDF joins are not exact; upstream offsets the inner hole by 2px to make
    // sure nothing of the frame shows through at fullscreen.
    readonly property real sdfBorderOffset: 2 * fsTransitionProg
    property color surfaceColour: Colours.tPalette.m3surface
    // Upstream ContentWindow: Effects.shadowOpacity (0.35) * (1 - fsTransitionProg)
    // with Effects.uiShadows (default true, size 18).
    readonly property real shadowOpacity: 0.35 * (1 - fsTransitionProg)
    readonly property real borderThickness: (Tiling.desktopFrame ? Config.border.thickness * Tokens.scale : 0)
        * (1 - fsTransitionProg) * (1 - Hypr.stackingProgress)
    readonly property real borderRounding: (Tiling.desktopFrame ? Config.border.rounding * Tokens.scale : 0)
        * (1 - fsTransitionProg) * (1 - Hypr.stackingProgress)

    // Input region: the whole screen minus the rounded desktop hole, plus the
    // rectangles of every open panel/popout (they sit inside the hole, so they
    // are added after the hole is subtracted).
    maskFullScreen: true
    maskSubtractRects: {
        if (!Tiling.desktopFrame || root.width <= 0 || root.height <= 0)
            return [];
        const thickness = Math.max(0, root.borderThickness - root.sdfBorderOffset);
        const top = Math.max(0, barWrapper.topInset - root.sdfBorderOffset);
        const bottom = Math.max(0, barWrapper.bottomInset - root.sdfBorderOffset);
        const holeWidth = root.width - thickness * 2;
        const holeHeight = root.height - top - bottom;
        if (holeWidth <= 0 || holeHeight <= 0)
            return [];
        // At fullscreen (fsTransitionProg == 1, bar height 0) thickness, top
        // and bottom all reach 0, so the hole is the whole screen and the
        // native region becomes empty: the overlay hides and stops rendering
        // or intercepting input.  During the Behavioral Anim the frame and
        // bar smoothly shrink/expand around the transition, like upstream.
        return [{
            x: thickness,
            y: top,
            width: holeWidth,
            height: holeHeight,
            radius: root.borderRounding
        }];
    }
    maskRects: {
        const rects = [];
        // Session drawer (upstream Drawers/Panels.qml: right edge, vertically
        // centred, slides in from the right).
        if (session.visible && session.offsetScale < 1 && session.width > 0 && session.height > 0) {
            rects.push(Qt.rect(session.x - 2, session.y - 2,
                               session.width + 4, session.height + 4));
        }
        return rects;
    }

    Behavior on surfaceColour {
        CAnim {}
    }

    function toggleStacking(): void {
        // stackingProgress follows stacking through its Behavior in Hypr.qml,
        // so assigning it directly would skip the 420 ms OutCubic transition.
        Hypr.stacking = !Hypr.stacking;
    }

    function syncPopouts(): void {
        if (root.shellScreen)
            ShellState.registerPopouts(root.shellScreen, popoutsHost);
    }

    onShellScreenChanged: syncPopouts()
    Component.onCompleted: {
        ShellState.shellRoot = root;
        syncPopouts();
        root.prepareForShow();
    }

    Item {
        id: backgroundLayer
        anchors.fill: parent
        opacity: root.surfaceColour.a

        BlobGroup {
            id: blobGroup

            color: root.surfaceColour
            smoothing: Config.border.smoothing * Tokens.scale
            shadowColor: Qt.alpha(Colours.palette.m3shadow, Math.max(0, root.shadowOpacity))
            shadowSize: 18 * Tokens.scale
            shadowOffset: 2 * Tokens.scale
        }

        // Upstream `DesktopFrame`: the item extends 50px past the viewport so
        // the outer rounded corners are off-screen; the inner hole is inset by
        // the border thickness (sides) and the bar insets (top/bottom).
        BlobInvertedRect {
            id: desktopFrame

            anchors.fill: parent
            anchors.margins: -50
            radius: root.borderRounding
            borderLeft: root.borderThickness - anchors.margins - root.sdfBorderOffset
            borderRight: root.borderThickness - anchors.margins - root.sdfBorderOffset
            borderTop: barWrapper.topInset - anchors.margins - root.sdfBorderOffset
            borderBottom: barWrapper.bottomInset - anchors.margins - root.sdfBorderOffset
            group: blobGroup
        }
    }

    Item {
        id: interactionWrapper
        anchors.fill: parent

        // Read by Bar.qml as `popouts.parent.hovered`.
        property bool hovered: false

        BarWrapper {
            id: barWrapper

            anchors.left: parent.left
            anchors.right: parent.right

            screen: root.shellScreen
            screenState: root.screenState
            popouts: popoutsHost
            fullscreen: root.hasFullscreen

            HoverHandler {
                id: barHover

                onHoveredChanged: {
                    interactionWrapper.hovered = hovered;
                    if (hovered) {
                        barWrapper.isHovered = true;
                        popoutLeaveTimer.stop();
                    } else {
                        popoutLeaveTimer.restart();
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

                // WheelEvent exposes the position as x/y in the handler's
                // parent (the bar), matching the upstream Interactions.qml
                // call into BarWrapper.handleWheel().
                onWheel: event => barWrapper.handleWheel(event.x, event.angleDelta)
            }
        }

        Timer {
            id: popoutLeaveTimer

            // Same 160 ms grace period as the upstream popoutLeaveTimer.
            interval: 160
            onTriggered: {
                if (barHover.hovered)
                    return;
                barWrapper.isHovered = false;
                popoutsHost.close();
            }
        }

        BarPopouts.Wrapper {
            id: popoutsHost

            screen: root.shellScreen
        }

        // Session drawer (upstream Drawers/Panels.qml: right edge, vertically
        // centred).  Power.qml toggles `screenState.session`, exactly as in
        // the original.
        Session.Wrapper {
            id: session

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            screenState: root.screenState
            sidebarVisible: false
        }
    }
}
