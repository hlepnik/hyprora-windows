pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Hyprstack.Config
import qs.components
import qs.components.controls
import qs.components.containers
import qs.services

Item {
    id: root

    required property ScreenState screenState

    implicitWidth: 380 * Tokens.scale
    implicitHeight: 520 * Tokens.scale

    StyledRect {
        anchors.fill: parent
        radius: Tokens.rounding.extraLarge
        color: Colours.palette.m3surfaceContainer
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true

            MaterialIcon {
                text: Notifs.dnd ? "notifications_paused" : "notifications"
                color: Colours.palette.m3primary
                font: Tokens.font.icon.large
            }

            StyledText {
                text: "Notifications"
                font: Tokens.font.title.large
                Layout.fillWidth: true
            }

            IconButton {
                icon: "close"
                type: IconButton.Text
                onClicked: root.screenState.sidebar = false
            }
        }

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                text: "Do not disturb"
                font: Tokens.font.body.medium
                Layout.fillWidth: true
            }

            StyledSwitch {
                checked: Notifs.dnd
                onToggled: Notifs.dnd = checked
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            TextButton {
                text: "Mark all as read"
                enabled: Notifs.unreadCount > 0
                onClicked: Notifs.markAllRead()
            }

            TextButton {
                text: "Clear all"
                enabled: Notifs.list.length > 0
                onClicked: Notifs.clearAll()
            }
        }

        StyledListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Tokens.spacing.small
            model: Notifs.list

            delegate: StyledRect {
                required property var modelData

                width: ListView.view ? ListView.view.width : 300
                height: 68
                radius: Tokens.rounding.large
                color: Colours.layer(Colours.palette.m3surface, 2)

                Column {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        text: (modelData?.appName || modelData?.summary || "Notification")
                        font: Tokens.font.body.medium
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    StyledText {
                        text: (modelData?.summary || modelData?.body || "")
                        font: Tokens.font.body.small
                        color: Colours.palette.m3outline
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }
            }

            StyledText {
                anchors.centerIn: parent
                visible: Notifs.list.length === 0
                text: "No notifications"
                color: Colours.palette.m3outline
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: "Windows toast/notification-history capture is not available in this port yet. No synthetic notifications are shown."
            font: Tokens.font.body.small
            color: Colours.palette.m3outline
            wrapMode: Text.WordWrap
        }
    }
}
