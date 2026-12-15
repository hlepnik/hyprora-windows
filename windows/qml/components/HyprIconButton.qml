// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Circular icon button built from HyprStateLayer and HyprIcon.
Item {
    id: root

    property string icon: ""
    property string accessibleName: ""
    property color iconColor: Theme.error
    property color hoverIconColor: Qt.lighter(Theme.error, 1.14)
    property real iconSize: 18
    property real fill: 0
    property real weightValue: 600
    property real grade: -25

    readonly property alias hovered: layer.containsMouse
    readonly property alias pressed: layer.pressed

    signal clicked()

    implicitWidth: Theme.exitButtonSize
    implicitHeight: Theme.exitButtonSize

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName
    Accessible.onPressAction: root.clicked()

    HyprStateLayer {
        id: layer
        anchors.fill: parent
        cornerRadius: width / 2
        stateColor: Theme.text
        onClicked: root.clicked()
    }

    HyprIcon {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        text: root.icon
        glyphSize: root.iconSize
        fill: root.fill
        weightValue: root.weightValue
        grade: root.grade
        color: layer.containsMouse ? root.hoverIconColor : root.iconColor
        scale: layer.pressed ? 0.9 : 1.0

        Behavior on color {
            ColorAnimation {
                duration: Theme.durationSlowEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveSlowEffects
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.durationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveFastSpatial
            }
        }
    }
}
