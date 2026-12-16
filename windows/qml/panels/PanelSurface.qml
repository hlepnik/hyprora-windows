// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import Quickshell
import qs.services
import qs.modules.bar
import qs.modules.bar.popouts as BarPopouts

// Root surface of a single Hyprora panel window (module Hyprora.Ui).
//
// Hosts the original Hyprstack bar (windows/qml-imports/qs/modules/bar/
// BarWrapper.qml + Bar.qml) without visual changes.  This file is only the
// Windows host: it maps the PanelWindow's QScreen to the Quickshell
// ShellScreen wrapper, supplies the ScreenState created by the Windows
// ShellState adapter, and drives the bar's pointer interaction.
//
// P1 scope is the bar strip itself: pointer hover, workspace clicks (handled
// by the original Workspaces.qml) and workspace scrolling (the same
// BarWrapper.handleWheel path the upstream Interactions.qml uses).  Popouts
// and drawers need a full-screen, click-through layer surface; this window is
// only as tall as the bar, so BarPopouts.Wrapper keeps idle bookkeeping and
// draws nothing yet.
//
// stackingProgress is driven by Hypr.stackingProgress.  Hyprland does not
// exist on Windows, so the Hypr adapter keeps stacking=false (top bar) by
// default; toggleStacking() is only a manual geometry check kept from P1.2.
PanelWindow {
    id: root

    heightLogical: 60            // upstream Tokens contentWidth at top (40 + 10*2)
    stackingHeightLogical: 40    // upstream stacking contentWidth (40)
    stackingProgress: Hypr.stackingProgress
    color: "transparent"

    readonly property var shellScreen: WindowsInfo.screenFor(root.screen)
    readonly property var screenState: ShellState.forScreen(shellScreen)

    // Exposed for diagnostics and the manual acceptance harness.
    readonly property alias bar: barWrapper.content
    readonly property bool simulatedStacking: Hypr.stacking

    function toggleStacking(): void {
        Hypr.stacking = !Hypr.stacking;
        Hypr.stackingProgress = Hypr.stacking ? 1 : 0;
    }

    function syncPopouts(): void {
        if (root.shellScreen)
            ShellState.registerPopouts(root.shellScreen, popoutsHost);
    }

    onShellScreenChanged: syncPopouts()
    Component.onCompleted: syncPopouts()

    // Upstream paints the bar as the top band of the full-screen desktop
    // frame (`ContentWindow.qml`: BlobGroup/DesktopFrame with
    // `Colours.tPalette.m3surface`).  That frame is outside the P1 bar
    // window, so the same opaque surface colour is painted here.  Within the
    // bar height the frame is a plain full-width band; its rounded inner
    // corners begin below the 60 DIP edge.
    Rectangle {
        anchors.fill: parent
        color: Colours.tPalette.m3surface
    }

    Item {
        id: host

        anchors.fill: parent
        // Read by Bar.qml as `popouts.parent.hovered`.
        property bool hovered: false

        // Mirrors the bar branch of the upstream Interactions.qml: it only
        // owns wheel forwarding and the hover/leave bookkeeping.  Input still
        // reaches the original MouseArea/StateLayer children; these handlers
        // are passive.
        HoverHandler {
            id: barHover

            onHoveredChanged: {
                host.hovered = hovered;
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

            // WheelEvent exposes the position as x/y in the handler's parent.
            onWheel: event => barWrapper.handleWheel(event.x, event.angleDelta)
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

        BarWrapper {
            id: barWrapper

            screen: root.shellScreen
            screenState: root.screenState
            popouts: popoutsHost
            fullscreen: false
        }
    }

    // The upstream power button opens the session drawer.  The session drawer
    // is outside the P1 bar scope, so the Windows adapter asks the shell to
    // shut down gracefully instead of leaving the prototype without an exit.
    Connections {
        target: ShellState

        function onExitRequested(): void {
            root.requestClose();
        }
    }
}

