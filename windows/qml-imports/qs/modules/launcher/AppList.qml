pragma ComponentBehavior: Bound

import QtQuick
import Hyprstack.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services
import qs.modules.launcher.items
import qs.modules.launcher.services

StyledListView {
    id: root

    required property SearchBar search
    required property ScreenState screenState

    property string displayText

    function syncDisplayText(): void {
        displayText = search.text;
    }

    model: Apps.search(displayText)
    spacing: Tokens.spacing.small
    orientation: Qt.Vertical
    clip: true
    implicitHeight: count > 0
        ? (Tokens.sizes.launcher.itemHeight + spacing) * Math.min(Config.launcher.maxShown, count) - spacing
        : 48 * Tokens.scale

    onCountChanged: {
        if (count === 0)
            currentIndex = -1;
        else if (currentIndex < 0 || currentIndex >= count)
            currentIndex = 0;
    }

    preferredHighlightBegin: 0
    preferredHighlightEnd: height
    highlightRangeMode: ListView.ApplyRange
    highlightFollowsCurrentItem: false
    highlight: StyledRect {
        radius: Tokens.rounding.large
        color: Colours.palette.m3onSurface
        opacity: 0.08
        y: root.currentItem?.y ?? 0
        implicitWidth: root.width
        implicitHeight: root.currentItem?.implicitHeight ?? 0
        Behavior on y { Anim {} }
    }

    delegate: AppItem {
        screenState: root.screenState
    }

    StyledScrollBar.vertical: StyledScrollBar {
        flickable: root
    }

    Connections {
        function onTextChanged() {
            root.syncDisplayText();
        }

        target: root.search
    }
}
