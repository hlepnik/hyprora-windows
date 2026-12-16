// Windows adapter for qs.services.Tiling.  Hyprland does not exist on
// Windows, so tiling-specific features stay at their upstream defaults and
// the bar keeps drawing the desktop frame border.
pragma Singleton

import QtQuick
import Quickshell
import qs.utils

Singleton {
    id: root

    property bool desktopFrame: true
    property bool gaps: true
    property int gapsIn: 5
    property int gapsOut: 10
    property int focusBorderWidth: 1
    property string focusBorderColor: "primary"
    property bool focusBorderGradient: false
    property string focusBorderGradientEndColor: "secondary"
    property int focusBorderGradientAngle: 45
    readonly property var baseBorderColorRoles: ["primary", "secondary", "tertiary", "error", "success", "onSurface", "outline",
        ...Array.from({length: 16}, (_, i) => `term${i}`)]
    readonly property var borderColorChoices: [
        {role: "primary", label: "Theme accent"},
        {role: "secondary", label: "Secondary"}, {role: "tertiary", label: "Tertiary"},
        ...Array.from({length: 6}, (_, i) => ({role: `term${i + 1}`, label: `ANSI ${i + 1}`})),
        {role: "onSurface", label: "Text"}
    ]
    readonly property var borderColorRoles: borderColorChoices.map(choice => choice.role)
    property int windowRounding: 15
    property bool focusOnHover: true
    property int focusHoverDelay: 200
    property bool edgeScroll: true
    property bool autoscroll: true
    property bool loaded: true
    property var hoverState: ({visible: false})

    function validBorderRole(role: var): bool {
        return typeof role === "string" && (baseBorderColorRoles.includes(role) || /^palette_[A-Za-z][A-Za-z0-9_]{0,95}$/.test(role));
    }
}
