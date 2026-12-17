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
import qs.modules.launcher as Launcher
import qs.modules.dashboard as Dashboard
import qs.modules.sidebar as Sidebar
import qs.modules.osd as Osd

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
    readonly property alias popoutsHost: popoutsClip.content
    property point pointerPosition: Qt.point(-1, -1)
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
        function add(x, y, w, h) {
            const left = Math.max(0, Math.floor(x));
            const top = Math.max(0, Math.floor(y));
            const right = Math.min(root.width, Math.ceil(x + w));
            const bottom = Math.min(root.height, Math.ceil(y + h));
            if (right > left && bottom > top)
                rects.push(Qt.rect(left, top, right - left, bottom - top));
        }
        // Session drawer (upstream Drawers/Panels.qml: right edge, vertically
        // centred, slides in from the right).
        if (session.visible && session.offsetScale < 1 && session.width > 0 && session.height > 0)
            add(session.x - 2, session.y - 2, session.width + 4, session.height + 4);
        // Open popout (upstream Regions.qml uses ClipWrapper.reserved).
        if (popoutsClip.visible && popoutsClip.reserved.width > 0 && popoutsClip.reserved.height > 0)
            add(popoutsClip.reserved.x, popoutsClip.reserved.y,
                popoutsClip.reserved.width, popoutsClip.reserved.height);
        // Drawers: their animated geometry is mirrored into the native input
        // region whenever it changes, so closing drawers never block clicks.
        function addItem(item) {
            if (!item || !item.visible || item.width <= 0 || item.height <= 0 || item.opacity <= 0.01)
                return;
            const p = item.mapToItem(interactionWrapper, 0, 0);
            add(p.x, p.y, item.width, item.height);
        }
        root.screenState; // dependency: opening state changes the region
        addItem(launcher);
        addItem(dashboard);
        addItem(sidebar);
        addItem(osd);
        return rects;
    }

    function anyDrawerOpen(): bool {
        return root.screenState && (root.screenState.session || root.screenState.launcher
            || root.screenState.dashboard || root.screenState.sidebar);
    }

    function inItem(item, x, y): bool {
        if (!item || !item.visible || item.width <= 0 || item.height <= 0)
            return false;
        const p = item.mapToItem(interactionWrapper, 0, 0);
        return x >= p.x - 4 && x <= p.x + item.width + 4
            && y >= p.y - 4 && y <= p.y + item.height + 4;
    }

    function updateShellFocus(): void {
        if (!root.screenState)
            return;
        if (anyDrawerOpen()) {
            root.acquireKeyboardFocus();
            if (root.screenState.launcher)
                Qt.callLater(() => {
                    if (root.screenState.launcher)
                        launcher.focusSearch();
                });
        } else {
            root.releaseKeyboardFocus();
        }
    }

    function onGlobalMousePressed(x, y, button): void {
        if (!root.screenState || !anyDrawerOpen())
            return;
        // Clicks on the bar are handled by the bar items themselves.
        const inBar = barWrapper.atBottom ? y >= root.height - barWrapper.contentWidth
            : y <= barWrapper.contentWidth;
        if (inBar)
            return;
        if (inItem(session, x, y) || inItem(launcher, x, y)
                || inItem(dashboard, x, y) || inItem(sidebar, x, y)
                || inItem(osd, x, y) || inPopouts(x, y))
            return;
        ShellState.closeDrawers();
    }

    Connections {
        target: root.screenState
        function onSessionChanged(): void {
            if (root.screenState.session) {
                root.screenState.launcher = false;
                root.screenState.dashboard = false;
                root.screenState.sidebar = false;
            }
            root.updateShellFocus();
        }
        function onLauncherChanged(): void {
            if (root.screenState.launcher) {
                root.screenState.dashboard = false;
                root.screenState.sidebar = false;
                root.screenState.session = false;
            }
            root.updateShellFocus();
        }
        function onDashboardChanged(): void {
            if (root.screenState.dashboard) {
                root.screenState.launcher = false;
                root.screenState.sidebar = false;
                root.screenState.session = false;
                popoutsClip.content.hasCurrent = false;
            }
            root.updateShellFocus();
        }
        function onSidebarChanged(): void {
            if (root.screenState.sidebar) {
                root.screenState.launcher = false;
                root.screenState.dashboard = false;
                root.screenState.session = false;
            }
            root.updateShellFocus();
        }
    }

    Shortcut {
        sequence: "Esc"
        enabled: root.anyDrawerOpen()
        onActivated: {
            ShellState.closeDrawers();
            root.releaseKeyboardFocus();
        }
    }

    function inPopouts(x, y) {
        if (!popoutsClip.visible || popoutsClip.targetHeight <= 0)
            return false;
        const rounding = Config.border.rounding * Tokens.scale;
        return x >= popoutsClip.targetX - rounding && x <= popoutsClip.targetX + popoutsClip.targetWidth + rounding
            && y >= popoutsClip.targetY - rounding && y <= popoutsClip.targetY + popoutsClip.targetHeight + rounding;
    }

    function updatePointer(x, y) {
        pointerPosition = Qt.point(x, y);
        if (root.hasFullscreen)
            return;
        const inBar = barWrapper.atBottom ? y >= root.height - barWrapper.contentWidth
            : y <= barWrapper.contentWidth;
        if (inBar && !root.screenState.dashboard) {
            barWrapper.checkPopout(x, y);
        } else if (!popoutsClip.hovered && !inPopouts(x, y)) {
            const name = popoutsClip.content.currentName;
            if (name && !name.startsWith("traymenu") && popoutsClip.content.hasCurrent) {
                popoutsClip.content.hasCurrent = false;
                barWrapper.closeTray();
            }
        }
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

        // Popout background surface (upstream PanelBg popoutBg).  Drawn in the
        // background layer behind the popout contents and above the frame.
        StyledRect {
            id: popoutBg

            visible: popoutsClip.visible && popoutsClip.content.width > 0 && popoutsClip.content.height > 0
            x: popoutsClip.x + popoutsClip.content.x
            y: popoutsClip.y + popoutsClip.content.y
            width: popoutsClip.content.width
            height: popoutsClip.content.height
            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.m3surface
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
            popouts: popoutsClip.content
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
                if (barHover.hovered || popoutsClip.hovered
                        || root.inPopouts(root.pointerPosition.x, root.pointerPosition.y))
                    return;
                barWrapper.isHovered = false;
                if (!Config.bar.showOnHover)
                    popoutsClip.content.hasCurrent = false;
                else
                    popoutsClip.content.hasCurrent = false;
                barWrapper.closeTray();
            }
        }

        HoverHandler {
            id: surfaceHover

            onHoveredChanged: {
                if (!hovered)
                    popoutLeaveTimer.restart();
            }
            onPointChanged: {
                if (hovered)
                    root.updatePointer(point.position.x, point.position.y);
            }
        }

        BarPopouts.ClipWrapper {
            id: popoutsClip

            z: 3
            screen: root.shellScreen
            borderThickness: root.borderThickness
            atBottom: barWrapper.atBottom
        }

        // Session drawer (upstream Drawers/Panels.qml: right edge, vertically
        // centred).  Power.qml toggles `screenState.session`, exactly as in
        // the original.
        Session.Wrapper {
            id: session

            z: 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            screenState: root.screenState
            sidebarVisible: false
        }

        Launcher.Wrapper {
            id: launcher

            z: 4
            screenState: root.screenState
            bottomMargin: 14 + root.borderThickness
        }

        Dashboard.Wrapper {
            id: dashboard

            z: 4
            screenState: root.screenState
            topMargin: 12 + root.borderThickness
        }

        Sidebar.Wrapper {
            id: sidebar

            z: 4
            screenState: root.screenState
            topMargin: 12 + root.borderThickness
        }

        Osd.Wrapper {
            id: osd

            z: 5
            screenState: root.screenState
        }

        // The original launcher opens with a drag from the bottom edge.
        // Clicking the taskbar logo is an equivalent Windows trigger.
        MouseArea {
            x: 0
            y: 0
            width: 52 * Tokens.scale
            height: 52 * Tokens.scale
            z: 20
            hoverEnabled: false
            onClicked: ShellState.setLauncher(root.screenState, !root.screenState.launcher)
        }
    }
}
