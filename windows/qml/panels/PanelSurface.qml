// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick

// Root surface of a single Hyprora panel window (module Hyprora.Ui).
PanelWindow {
    id: root
    heightLogical: 40
    color: "#111417"

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#1A1E24" }
            GradientStop { position: 1.0; color: "#101216" }
        }

        // Subtle accent stripe on the left edge.
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 3
            color: "#4F8DF7"
        }

        // Hairline separating the panel from the desktop below.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: "#2A303A"
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "Hyprora"
            color: "#ECEEF2"
            font.family: "Segoe UI"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
            renderType: Text.NativeRendering
        }

        MouseArea {
            id: exitButton
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.requestClose()

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: exitButton.pressed
                       ? "#33FFFFFF"
                       : (exitButton.containsMouse ? "#1FFFFFFF" : "transparent")

                Text {
                    anchors.centerIn: parent
                    text: "\u00D7"
                    color: exitButton.containsMouse ? "#F3F5F8" : "#B9C0CB"
                    font.family: "Segoe UI"
                    font.pixelSize: 18
                }
            }
        }
    }
}
