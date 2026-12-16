// Windows adapter for qs.services.Colours.  The upstream service derives the
// palette from the wallpaper/scheme files; the Windows port currently fixes
// the theme to the upstream Kanagawa Wave dark scheme shipped with Hyprstack.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config

Singleton {
    id: root

    property bool showPreview: false
    property string scheme: "Kanagawa"
    property string flavour: "wave"
    property string accent: "default"
    property bool light: false
    property bool currentLight: false
    property bool previewLight: false
    property var palette: M3Palette {}
    readonly property var tPalette: palette
    readonly property var transparency: ({
        enabled: false,
        base: 1.0,
        layers: 1.0
    })
    property real wallLuminance: 0.0

    function getLuminance(c: color): real {
        if (c.r == 0 && c.g == 0 && c.b == 0)
            return 0;
        return Math.sqrt(0.299 * (c.r ** 2) + 0.587 * (c.g ** 2) + 0.114 * (c.b ** 2));
    }

    function layer(c: color, layer: var): color {
        if (!transparency.enabled)
            return c;
        return c;
    }

    function on(c: color): color {
        if (c.hslLightness < 0.5)
            return Qt.hsla(c.hslHue, c.hslSaturation, 0.9, 1);
        return Qt.hsla(c.hslHue, c.hslSaturation, 0.1, 1);
    }

    function colourForRole(role: string, target = current): color {
        if (role.startsWith("palette_"))
            return target.sourceColours?.[role] ?? target.m3primary;
        return target[role.startsWith("term") ? role : `m3${role}`] ?? target.m3primary;
    }

    function labelForRole(role: string): string {
        if (role.startsWith("palette_"))
            return role.slice(8).replace(/([a-z])([A-Z])/g, "$1 $2").replace(/_/g, " ")
                .replace(/^./, character => character.toUpperCase());
        if (role.startsWith("term"))
            return `ANSI ${role.slice(4)}`;
        return role;
    }

    // Upstream exposes named palettes; the Windows adapter keeps a single
    // current palette (and an alias for preview code paths).
    readonly property var current: palette

    component M3Palette: QtObject {
        property var sourceColours: ({})
        readonly property color m3primary_paletteKeyColor: "#7e9cd8"
        readonly property color m3secondary_paletteKeyColor: "#957fb8"
        readonly property color m3tertiary_paletteKeyColor: "#68ad99"
        readonly property color m3neutral_paletteKeyColor: "#1f1f28"
        readonly property color m3neutral_variant_paletteKeyColor: "#54546d"
        readonly property color m3background: "#1f1f28"
        readonly property color m3onBackground: "#dcd7ba"
        readonly property color m3surface: "#1f1f28"
        readonly property color m3surfaceDim: "#181820"
        readonly property color m3surfaceBright: "#363646"
        readonly property color m3surfaceContainerLowest: "#16161d"
        readonly property color m3surfaceContainerLow: "#1a1a22"
        readonly property color m3surfaceContainer: "#2a2a37"
        readonly property color m3surfaceContainerHigh: "#363646"
        readonly property color m3surfaceContainerHighest: "#54546d"
        readonly property color m3onSurface: "#dcd7ba"
        readonly property color m3surfaceVariant: "#363646"
        readonly property color m3onSurfaceVariant: "#c8c093"
        readonly property color m3inverseSurface: "#dcd7ba"
        readonly property color m3inverseOnSurface: "#1f1f28"
        readonly property color m3outline: "#727169"
        readonly property color m3outlineVariant: "#54546d"
        readonly property color m3shadow: "#16161d"
        readonly property color m3scrim: "#16161d"
        readonly property color m3surfaceTint: "#7e9cd8"
        readonly property color m3primary: "#7e9cd8"
        readonly property color m3onPrimary: "#16161d"
        readonly property color m3primaryContainer: "#2d4f67"
        readonly property color m3onPrimaryContainer: "#dcd7ba"
        readonly property color m3inversePrimary: "#2d4f67"
        readonly property color m3secondary: "#957fb8"
        readonly property color m3onSecondary: "#16161d"
        readonly property color m3secondaryContainer: "#252535"
        readonly property color m3onSecondaryContainer: "#b8b4d0"
        readonly property color m3tertiary: "#68ad99"
        readonly property color m3onTertiary: "#16161d"
        readonly property color m3tertiaryContainer: "#2b3328"
        readonly property color m3onTertiaryContainer: "#dcd7ba"
        readonly property color m3error: "#e46876"
        readonly property color m3onError: "#16161d"
        readonly property color m3errorContainer: "#43242b"
        readonly property color m3onErrorContainer: "#dcd7ba"
        readonly property color m3success: "#98bb6c"
        readonly property color m3onSuccess: "#16161d"
        readonly property color m3successContainer: "#2b3328"
        readonly property color m3onSuccessContainer: "#dcd7ba"
        readonly property color m3primaryFixed: "#9cabca"
        readonly property color m3primaryFixedDim: "#7e9cd8"
        readonly property color m3onPrimaryFixed: "#16161d"
        readonly property color m3onPrimaryFixedVariant: "#223249"
        readonly property color m3secondaryFixed: "#b8b4d0"
        readonly property color m3secondaryFixedDim: "#957fb8"
        readonly property color m3onSecondaryFixed: "#16161d"
        readonly property color m3onSecondaryFixedVariant: "#252535"
        readonly property color m3tertiaryFixed: "#a3d4d5"
        readonly property color m3tertiaryFixedDim: "#68ad99"
        readonly property color m3onTertiaryFixed: "#16161d"
        readonly property color m3onTertiaryFixedVariant: "#2b3328"
        readonly property color term0: "#16161d"
        readonly property color term1: "#c34043"
        readonly property color term2: "#76946a"
        readonly property color term3: "#c0a36e"
        readonly property color term4: "#7e9cd8"
        readonly property color term5: "#957fb8"
        readonly property color term6: "#6a9589"
        readonly property color term7: "#c8c093"
        readonly property color term8: "#727169"
        readonly property color term9: "#e82424"
        readonly property color term10: "#98bb6c"
        readonly property color term11: "#e6c384"
        readonly property color term12: "#7fb4ca"
        readonly property color term13: "#938aa9"
        readonly property color term14: "#68ad99"
        readonly property color term15: "#dcd7ba"
    }
}
