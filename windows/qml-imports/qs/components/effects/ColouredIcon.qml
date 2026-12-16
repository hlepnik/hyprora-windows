// Windows adapter for qs.components.effects.ColouredIcon.  The upstream type
// takes an icon name resolved by Quickshell.iconPath; on Windows the Icons
// adapter returns either a real file path/URL or a "symbol:" prefixed
// Material Symbols name, and both forms are rendered here.
import QtQuick
import QtQuick.Effects
import Hyprstack.Config
import qs.components

Item {
    id: root

    property var source
    property int implicitSize: 16
    property color colour: "white"

    readonly property string sourceText: String(source ?? "")
    readonly property bool isSymbol: sourceText.startsWith("symbol:")

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Loader {
        anchors.fill: parent
        sourceComponent: root.isSymbol ? symbolIcon : imageIcon
    }

    Component {
        id: symbolIcon

        MaterialIcon {
            anchors.centerIn: parent
            text: root.sourceText.slice(7)
            color: root.colour
            fill: 1
            fontStyle: Tokens.font.icon.size(root.implicitSize * 0.75).build()
        }
    }

    Component {
        id: imageIcon

        Image {
            anchors.fill: parent
            source: root.sourceText
            fillMode: Image.PreserveAspectFit
            sourceSize.width: root.implicitSize * 2
            sourceSize.height: root.implicitSize * 2
            visible: status === Image.Ready

            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: root.colour
            }
        }
    }
}
