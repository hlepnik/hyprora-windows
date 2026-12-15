// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

// Root surface of a single Hyprora panel window (module Hyprora.Ui).
// P1 panel: overlay only, no work-area reservation. The window keeps the
// 40 DIP geometry from PanelWindow; the visual shell floats inside it.
PanelWindow {
    id: root

    heightLogical: 40
    color: "transparent"

    // Hovering the only interactive control reveals an in-bar hint in the
    // status group (the window is too short for an external tooltip surface).
    readonly property bool exitHovered: exitButton.hovered

    Item {
        id: stage
        anchors.fill: parent

        // Soft drop shadow: a dark capsule blurred inside the same 40 DIP
        // window, visible around the rounded shell and below its bottom edge.
        Rectangle {
            id: shadowSource
            x: Theme.panelInsetX
            y: Theme.panelInsetY + 2
            width: stage.width - Theme.panelInsetX * 2
            height: Theme.panelHeight - 2
            radius: height / 2
            color: Theme.shadow
            opacity: 0.9
            antialiasing: true
        }

        MultiEffect {
            anchors.fill: parent
            source: shadowSource
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 0.55
            blurMax: 8
            saturation: 0
        }

        // Outer capsule: the floating panel shell.
        HyprSurface {
            id: shell
            x: Theme.panelInsetX
            y: Theme.panelInsetY
            width: stage.width - Theme.panelInsetX * 2
            height: Theme.panelHeight
            radius: height / 2
            color: Theme.alpha(Theme.surfaceLow, 0.97)
            border.width: 1
            border.color: Theme.alpha(Theme.outlineVariant, 0.42)
            topHighlight: true
            highlightColor: Theme.alpha(Theme.text, 0.07)

            // ---------------------------------------------------------
            // Left group: Hyprstack mark, product name, Windows edition.
            // ---------------------------------------------------------
            HyprSurface {
                id: brandGroup
                anchors.left: parent.left
                anchors.leftMargin: Theme.groupInset
                anchors.verticalCenter: parent.verticalCenter
                width: brandRow.implicitWidth + 20
                height: Theme.groupHeight
                radius: height / 2
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.alpha(Theme.text, 0.05)
                topHighlight: false

                RowLayout {
                    id: brandRow
                    anchors.centerIn: parent
                    spacing: 7

                    HyprLogo {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        Layout.alignment: Qt.AlignVCenter
                    }
                    HyprText {
                        text: "Hyprora"
                        color: Theme.text
                        font.pixelSize: 14
                        font.letterSpacing: 0.15
                        weightValue: 600
                        Layout.alignment: Qt.AlignVCenter
                    }
                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 12
                        Layout.leftMargin: 1
                        Layout.rightMargin: 1
                        Layout.alignment: Qt.AlignVCenter
                        color: Theme.alpha(Theme.outlineVariant, 0.6)
                    }
                    HyprChip {
                        text: "Windows"
                        textPixelSize: 11
                        letterSpacing: 0.2
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }

            // ---------------------------------------------------------
            // Centre group: desktop label, mirroring ActiveWindow.qml's
            // fallback ("desktop_windows" + "Desktop") when no window is
            // tracked. Non-interactive; real window tracking is a later stage.
            // ---------------------------------------------------------
            HyprSurface {
                id: desktopGroup
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: desktopRow.implicitWidth + 24
                height: Theme.groupHeight
                radius: height / 2
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Theme.alpha(Theme.text, 0.05)
                topHighlight: false

                RowLayout {
                    id: desktopRow
                    anchors.centerIn: parent
                    spacing: 6

                    HyprIcon {
                        text: "desktop_windows"
                        glyphSize: 15
                        fill: 1
                        weightValue: 500
                        grade: -20
                        color: Theme.primary
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        Layout.alignment: Qt.AlignVCenter
                    }
                    HyprText {
                        text: "Desktop"
                        color: Theme.primary
                        font.pixelSize: 13
                        font.letterSpacing: 1.3
                        weightValue: 500
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }

            // ---------------------------------------------------------
            // Right status group: real P1 mode ("Overlay"), replaced by an
            // in-bar exit hint while the exit button is hovered.
            // ---------------------------------------------------------
            HyprSurface {
                id: statusGroup
                anchors.right: exitButton.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(overlayRow.implicitWidth, exitHint.implicitWidth) + 20
                height: Theme.groupHeight
                radius: height / 2
                color: root.exitHovered ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                border.width: 1
                border.color: root.exitHovered
                              ? Theme.alpha(Theme.error, 0.35)
                              : Theme.alpha(Theme.text, 0.05)
                topHighlight: false

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationDefaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.curveDefaultEffects
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: Theme.durationDefaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.curveDefaultEffects
                    }
                }

                RowLayout {
                    id: overlayRow
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    opacity: root.exitHovered ? 0 : 1

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.curveFastEffects
                        }
                    }

                    HyprIcon {
                        text: "layers"
                        glyphSize: 14
                        fill: 1
                        weightValue: 500
                        grade: -20
                        color: Theme.secondary
                        Layout.preferredWidth: 15
                        Layout.preferredHeight: 15
                        Layout.alignment: Qt.AlignVCenter
                    }
                    HyprText {
                        text: "Overlay"
                        color: Theme.secondary
                        font.pixelSize: 11
                        font.letterSpacing: 0.4
                        weightValue: 600
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                HyprText {
                    id: exitHint
                    anchors.left: parent.left
                    anchors.leftMargin: root.exitHovered ? 10 : 13
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Exit Hyprora"
                    color: Theme.text
                    font.pixelSize: 11
                    font.letterSpacing: 0.3
                    weightValue: 500
                    opacity: root.exitHovered ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durationDefaultEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.curveDefaultEffects
                        }
                    }
                    Behavior on anchors.leftMargin {
                        NumberAnimation {
                            duration: Theme.durationDefaultEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.curveDefaultEffects
                        }
                    }
                }
            }

            // ---------------------------------------------------------
            // Exit: the only interactive control in P1.
            // Hit area covers the acceptance point (1898, 20) at 1920 px.
            // ---------------------------------------------------------
            HyprIconButton {
                id: exitButton
                anchors.right: parent.right
                anchors.rightMargin: 2
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.exitButtonSize
                height: Theme.exitButtonSize
                icon: "power_settings_new"
                iconColor: Theme.error
                hoverIconColor: Qt.lighter(Theme.error, 1.14)
                iconSize: 18
                fill: 0
                weightValue: 600
                grade: -25
                accessibleName: "Exit Hyprora"
                onClicked: root.requestClose()
            }
        }
    }
}
