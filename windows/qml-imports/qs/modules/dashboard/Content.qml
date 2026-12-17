pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Hyprstack.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property ScreenState screenState

    property date now: new Date()
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    function formatUptime(seconds: int): string {
        const d = Math.floor(seconds / 86400);
        const h = Math.floor(seconds / 3600) % 24;
        const m = Math.floor(seconds / 60) % 60;
        if (d > 0) return d + "d " + h + "h " + m + "m";
        if (h > 0) return h + "h " + m + "m";
        return m + "m";
    }

    function powerProfileLabel(p: int): string {
        if (p === 0) return "Power saver";
        if (p === 2) return "Performance";
        return "Balanced";
    }

    implicitWidth: 760 * Tokens.scale
    implicitHeight: 470 * Tokens.scale

    StyledRect {
        anchors.fill: parent
        radius: Tokens.rounding.extraLarge
        color: Colours.palette.m3surfaceContainer
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.large

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: "dashboard"
                color: Colours.palette.m3primary
                font: Tokens.font.icon.large
            }

            StyledText {
                text: "Dashboard"
                font: Tokens.font.title.large
                Layout.fillWidth: true
            }

            StyledText {
                text: Qt.formatDateTime(root.now, "HH:mm:ss")
                font: Tokens.font.title.medium
                color: Colours.palette.m3onSurfaceVariant
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: Tokens.spacing.medium
            rowSpacing: Tokens.spacing.medium

            component StatCard: StyledRect {
                id: card
                property string icon: ""
                property string title: ""
                property string value: ""
                property string detail: ""
                property real progress: 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 120 * Tokens.scale
                radius: Tokens.rounding.large
                color: Colours.layer(Colours.palette.m3surface, 2)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.small

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            text: card.icon
                            color: Colours.palette.m3primary
                            font: Tokens.font.icon.medium
                        }

                        StyledText {
                            text: card.title
                            font: Tokens.font.body.medium
                            Layout.fillWidth: true
                        }

                        StyledText {
                            text: card.value
                            font: Tokens.font.title.medium
                        }
                    }

                    StyledRect {
                        Layout.fillWidth: true
                        implicitHeight: 8 * Tokens.scale
                        radius: Tokens.rounding.full
                        color: Colours.palette.m3surfaceContainerHighest

                        StyledRect {
                            width: parent.width * Math.max(0, Math.min(1, card.progress))
                            height: parent.height
                            radius: parent.radius
                            color: Colours.palette.m3primary
                            Behavior on width { Anim {} }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: card.detail
                        font: Tokens.font.body.small
                        color: Colours.palette.m3outline
                        elide: Text.ElideRight
                    }
                }
            }

            StatCard {
                icon: "memory"
                title: "CPU"
                value: Math.round(WindowsInfo.cpuUsage * 100) + "%"
                progress: WindowsInfo.cpuUsage
                detail: "Real Windows system time sample"
            }

            StatCard {
                icon: "developer_board"
                title: "Memory"
                value: Math.round(WindowsInfo.memoryPercent * 100) + "%"
                progress: WindowsInfo.memoryPercent
                detail: WindowsInfo.memoryUsedMb + " MB / " + WindowsInfo.memoryTotalMb + " MB"
            }

            StatCard {
                icon: "battery_full"
                title: "Battery"
                value: WindowsInfo.hasBattery ? Math.round(WindowsInfo.batteryPercent) + "%" : "AC"
                progress: WindowsInfo.hasBattery ? WindowsInfo.batteryPercent / 100 : 0
                detail: WindowsInfo.hasBattery
                    ? (WindowsInfo.batteryCharging ? "Charging" : (WindowsInfo.onBattery ? "On battery" : "Plugged in"))
                    : "No battery detected • Power profile: " + powerProfileLabel(WindowsInfo.powerProfile)
            }

            StatCard {
                icon: WindowsInfo.muted ? "volume_off" : "volume_up"
                title: "Audio"
                value: (WindowsInfo.muted ? "Muted" : WindowsInfo.volumePercent + "%")
                progress: WindowsInfo.muted ? 0 : WindowsInfo.volumePercent / 100
                detail: WindowsInfo.muted ? "Master output muted" : "Master output volume"
            }

            StatCard {
                icon: "wifi"
                title: "Network"
                value: WindowsInfo.networkConnected ? "Online" : "Offline"
                progress: WindowsInfo.networkConnected ? 1 : 0
                detail: "InternetGetConnectedState"
            }

            StatCard {
                icon: "schedule"
                title: "System"
                value: formatUptime(WindowsInfo.uptimeSeconds)
                progress: 0
                detail: WindowsInfo.activeWindowTitle ? WindowsInfo.activeWindowTitle : "Desktop"
            }
        }
    }
}
