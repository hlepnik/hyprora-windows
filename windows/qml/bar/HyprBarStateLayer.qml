// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Shapes

// Circular state layer ported from shell/components/StateLayer.qml. Used by
// the bar's notification and power buttons, where upstream sizes the layer
// independently of the parent item and centres it on the icon. Hover tint is
// 0.08 (Anim DefaultEffects); the press ripple expands over
// expressiveSlowEffects * 2 with the standard curve and fades out over
// SlowEffects.
MouseArea {
    id: root

    property bool disabled: false
    property bool showHoverBackground: true
    property color stateColor: Theme.text
    property real hoverOpacity: 0.08
    property real pressOpacity: 0.12
    property real rippleOpacity: 0.10
    property real cornerRadius: width / 2

    readonly property real stateOpacity: {
        if (!enabled)
            return 0;
        if (pressed)
            return pressOpacity;
        return containsMouse && showHoverBackground ? hoverOpacity : 0;
    }

    property real pressX: width / 2
    property real pressY: height / 2
    property real circleRadius: 0

    readonly property real endRadius: {
        const d1 = pressX * pressX + pressY * pressY;
        const d2 = (width - pressX) * (width - pressX) + pressY * pressY;
        const d3 = pressX * pressX + (height - pressY) * (height - pressY);
        const d4 = (width - pressX) * (width - pressX)
                 + (height - pressY) * (height - pressY);
        return Math.sqrt(Math.max(d1, d2, d3, d4)) * 1.3;
    }

    function clampRadius() {
        return Math.max(0, Math.min(cornerRadius, width / 2, height / 2));
    }

    function press(x, y) {
        pressX = x;
        pressY = y;
        rippleSequence.stop();
        circleRadius = 0;
        ripple.opacity = rippleOpacity;
        rippleSequence.restart();
    }

    enabled: !disabled
    hoverEnabled: !disabled
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
    preventStealing: true

    onPressed: event => press(event.x, event.y)

    // Hover / press backing plate.
    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: root.stateColor
        opacity: root.stateOpacity
        antialiasing: true

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveDefaultEffects
            }
        }
    }

    // Radial ripple clipped to the rounded shape.
    Shape {
        id: ripple
        anchors.fill: parent
        opacity: 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: root.stateColor

            fillGradient: RadialGradient {
                centerX: root.pressX
                centerY: root.pressY
                centerRadius: Math.max(root.circleRadius, 0.001)
                focalX: root.pressX
                focalY: root.pressY

                GradientStop {
                    position: 0.0
                    color: Qt.rgba(root.stateColor.r, root.stateColor.g,
                                   root.stateColor.b, 1.0)
                }
                GradientStop {
                    position: Math.max(0.01, Math.min(0.99,
                        1.0 - 0.2 * root.endRadius / Math.max(root.circleRadius, 0.001)))
                    color: Qt.rgba(root.stateColor.r, root.stateColor.g,
                                   root.stateColor.b, 1.0)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.rgba(root.stateColor.r, root.stateColor.g,
                                   root.stateColor.b,
                                   Math.max(0.0, Math.min(1.0,
                                       (root.circleRadius / Math.max(root.endRadius, 0.001) - 0.9) / 0.1)))
                }
            }

            startX: root.clampRadius()
            startY: 0
            PathLine {
                x: root.width - root.clampRadius()
                y: 0
            }
            PathArc {
                relativeX: root.clampRadius()
                relativeY: root.clampRadius()
                radiusX: root.clampRadius()
                radiusY: root.clampRadius()
            }
            PathLine {
                x: root.width
                y: root.height - root.clampRadius()
            }
            PathArc {
                relativeX: -root.clampRadius()
                relativeY: root.clampRadius()
                radiusX: root.clampRadius()
                radiusY: root.clampRadius()
            }
            PathLine {
                x: root.clampRadius()
                y: root.height
            }
            PathArc {
                relativeX: -root.clampRadius()
                relativeY: -root.clampRadius()
                radiusX: root.clampRadius()
                radiusY: root.clampRadius()
            }
            PathLine {
                x: 0
                y: root.clampRadius()
            }
            PathArc {
                x: root.clampRadius()
                y: 0
                radiusX: root.clampRadius()
                radiusY: root.clampRadius()
            }
        }
    }

    SequentialAnimation {
        id: rippleSequence

        NumberAnimation {
            target: root
            property: "circleRadius"
            from: 0
            to: root.endRadius
            duration: Theme.durationSlowEffects * 2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveStandard
        }
        NumberAnimation {
            target: ripple
            property: "opacity"
            to: 0
            duration: Theme.durationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveSlowEffects
        }
    }
}
