pragma ComponentBehavior: Bound

import QtQuick
import Hyprstack.Config
import qs.components

Item {
    id: root

    required property ScreenState screenState
    property real topMargin: 24

    readonly property bool shouldBeActive: screenState.dashboard && Config.dashboard.enabled
    property real offsetScale: shouldBeActive ? 0 : 1
    readonly property real visualOffsetScale: offsetScale

    visible: offsetScale < 1
    implicitWidth: content.item ? content.item.implicitWidth : 760 * Tokens.scale
    implicitHeight: content.item ? content.item.implicitHeight : 470 * Tokens.scale
    width: implicitWidth
    height: implicitHeight
    x: parent ? (parent.width - width) / 2 : 0
    y: topMargin - (height + 5) * visualOffsetScale
    opacity: 1 - offsetScale

    Behavior on offsetScale {
        Anim { bounded: true }
    }

    Loader {
        id: content

        anchors.horizontalCenter: parent.horizontalCenter
        active: root.shouldBeActive || root.visible

        sourceComponent: Content {
            screenState: root.screenState
        }
    }
}
