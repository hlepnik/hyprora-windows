pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Hyprstack.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge
    readonly property alias searchField: search
    readonly property alias appList: list

    function focusSearch(): void {
        search.forceActiveFocus();
    }

    implicitWidth: 600 * Tokens.scale + padding * 2
    implicitHeight: Math.min(listWrapper.implicitHeight + search.implicitHeight + padding * 2,
        maxHeight > 0 ? maxHeight : 600 * Tokens.scale)

    StyledRect {
        anchors.fill: parent
        radius: root.rounding
        color: Colours.palette.m3surfaceContainer
    }

    Item {
        id: listWrapper

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding
        anchors.topMargin: root.padding
        implicitHeight: list.implicitHeight + root.padding

        AppList {
            id: list

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: root.padding
            screenState: root.screenState
            search: search
            displayText: search.text
        }

        StyledText {
            anchors.centerIn: parent
            visible: list.count === 0
            text: "No applications found"
            color: Colours.palette.m3outline
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding

        placeholderText: "Search applications"
        text: ""

        onAccepted: {
            const currentItem = list.currentItem;
            if (currentItem && currentItem.modelData) {
                Apps.launch(currentItem.modelData);
                root.screenState.launcher = false;
            }
        }

        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onEscapePressed: root.screenState.launcher = false

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherChanged(): void {
                if (root.screenState.launcher)
                    search.forceActiveFocus();
                else
                    search.text = "";
            }

            target: root.screenState
        }
    }
}
