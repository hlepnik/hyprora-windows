pragma ComponentBehavior: Bound

import QtQuick
import Hyprstack.Config
import qs.components

Item {
    id: root

    required property ScreenState screenState
    property real bottomMargin: 24

    readonly property bool shouldBeActive: screenState.launcher && Config.launcher.enabled
    property real offsetScale: shouldBeActive ? 0 : 1
    readonly property real visualOffsetScale: offsetScale
    readonly property alias contentItem: content.item

    function focusSearch(): void {
        if (content.item)
            content.item.focusSearch();
    }

    visible: offsetScale < 1
    implicitWidth: content.item ? content.item.implicitWidth : 630 * Tokens.scale
    implicitHeight: content.item ? content.item.implicitHeight : 0
    width: implicitWidth
    height: implicitHeight
    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? parent.height - height - bottomMargin + (height + 5) * visualOffsetScale : 0
    opacity: 1 - offsetScale

    onShouldBeActiveChanged: {
        if (shouldBeActive)
            Qt.callLater(() => root.focusSearch());
    }

    Behavior on offsetScale {
        Anim { bounded: true }
    }

    Loader {
        id: content

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        active: root.shouldBeActive || root.visible

        sourceComponent: Content {
            screenState: root.screenState
            maxHeight: root.parent ? root.parent.height - 100 : 600
        }
    }
}
