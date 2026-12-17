pragma ComponentBehavior: Bound

import QtQuick
import Hyprstack.Config
import qs.components

Item {
    id: root

    required property ScreenState screenState
    property real topMargin: 56

    readonly property bool shouldBeActive: screenState.sidebar
    property real offsetScale: shouldBeActive ? 0 : 1
    readonly property real visualOffsetScale: offsetScale

    visible: offsetScale < 1
    implicitWidth: content.item ? content.item.implicitWidth : 380 * Tokens.scale
    implicitHeight: content.item ? content.item.implicitHeight : 520 * Tokens.scale
    width: implicitWidth
    height: implicitHeight
    x: parent ? parent.width - width - 24 + (width + 24 + 12) * visualOffsetScale : 0
    y: topMargin
    opacity: 1 - offsetScale

    Behavior on offsetScale {
        Anim { bounded: true }
    }

    Loader {
        id: content

        active: root.shouldBeActive || root.visible

        sourceComponent: Content {
            screenState: root.screenState
        }
    }
}
