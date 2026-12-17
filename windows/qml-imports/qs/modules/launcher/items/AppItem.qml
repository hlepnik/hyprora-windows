import QtQuick
import Quickshell.Widgets
import Hyprstack.Config
import qs.components
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property var modelData
    required property ScreenState screenState

    implicitHeight: Tokens.sizes.launcher.itemHeight
    width: ListView.view ? ListView.view.width : implicitWidth

    StateLayer {
        anchors.fill: parent
        radius: Tokens.rounding.large
        onClicked: {
            Apps.launch(root.modelData);
            root.screenState.launcher = false;
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.topMargin: Tokens.padding.small
        anchors.bottomMargin: Tokens.padding.small

        IconImage {
            id: icon

            asynchronous: true
            source: Apps.iconSource(root.modelData)
            implicitSize: parent.height * 0.8
            anchors.verticalCenter: parent.verticalCenter
            visible: status === Image.Ready
        }

        MaterialIcon {
            id: fallbackIcon

            anchors.centerIn: icon
            visible: !icon.visible
            text: "apps"
            font: Tokens.font.icon.medium
            color: Colours.palette.m3onSurfaceVariant
        }

        Item {
            id: textBox

            anchors.left: icon.right
            anchors.leftMargin: Tokens.spacing.medium
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: name.implicitHeight + comment.implicitHeight

            StyledText {
                id: name

                text: root.modelData?.name ?? ""
                font: Tokens.font.body.medium
                elide: Text.ElideRight
                width: parent.width
            }

            StyledText {
                id: comment

                anchors.top: name.bottom
                text: (root.modelData?.comment || root.modelData?.genericName || root.modelData?.exec || "") ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.m3outline
                elide: Text.ElideRight
                width: parent.width
            }
        }
    }
}
