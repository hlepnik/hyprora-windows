// Windows adapter for qs.services.WorkspaceIcons.  Keeps the upstream
// defaults (tinted icons, onPrimary when focused, primary otherwise, 20px).
pragma Singleton

import QtQuick
import Quickshell
import qs.utils

Singleton {
    id: root

    property string mode: "tinted"
    property string activeColour: ""
    property string inactiveColour: ""
    property string activeColourRole: "onPrimary"
    property string inactiveColourRole: "primary"
    readonly property string activeSelection: activeColourRole || activeColour
    readonly property string inactiveSelection: inactiveColourRole || inactiveColour
    readonly property var colourChoices: [
        {role: "onPrimary", label: "On accent"}, ...Tiling.borderColorChoices
    ]
    property int size: 20
    property bool loaded: true

    function validColour(value: string): bool { return !value || /^#[0-9a-fA-F]{6}$/.test(value); }
    function validRole(value: var): bool { return value === "onPrimary" || Tiling.validBorderRole(value); }

    function colour(active: bool): color {
        const role = active ? activeColourRole : inactiveColourRole;
        const legacy = active ? activeColour : inactiveColour;
        return role ? Colours.colourForRole(role, Colours.palette)
            : legacy || Colours.colourForRole(active ? "onPrimary" : "primary", Colours.palette);
    }
}
