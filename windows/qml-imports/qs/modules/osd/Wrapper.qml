pragma ComponentBehavior: Bound

import QtQuick
import Hyprstack.Config
import qs.components
import qs.services

Item {
    id: root

    required property ScreenState screenState

    readonly property bool shouldBeActive: screenState.osd && Config.osd.enabled
    property bool hovered
    property real offsetScale: shouldBeActive ? 0 : 1
    readonly property real visualOffsetScale: offsetScale

    property real volume: 0
    property bool muted: false

    function show(): void {
        if (!Config.osd.enabled)
            return;
        screenState.osd = true;
        timer.restart();
    }

    Component.onCompleted: {
        volume = Audio.volume;
        muted = Audio.muted;
    }

    visible: offsetScale < 1
    implicitWidth: content.item ? content.item.implicitWidth : 60
    implicitHeight: content.item ? content.item.implicitHeight : 180
    width: implicitWidth
    height: implicitHeight
    x: parent ? parent.width - width - 24 + (width + 24) * visualOffsetScale : 0
    y: parent ? (parent.height - height) / 2 : 0
    opacity: 1 - offsetScale

    Behavior on offsetScale {
        Anim { bounded: true }
    }

    Connections {
        function onMutedChanged(): void {
            root.muted = Audio.muted;
            root.show();
        }

        function onVolumeChanged(): void {
            root.volume = Audio.volume;
            root.show();
        }

        target: Audio
    }

    Timer {
        id: timer

        interval: Config.osd.hideDelay
        onTriggered: {
            if (!root.hovered)
                root.screenState.osd = false;
        }
    }

    HoverHandler {
        onHoveredChanged: root.hovered = hovered
    }

    Loader {
        id: content

        anchors.fill: parent
        asynchronous: false
        active: root.shouldBeActive || root.visible

        sourceComponent: Content {
            screenState: root.screenState
            volume: root.volume
            muted: root.muted
        }
    }
}
