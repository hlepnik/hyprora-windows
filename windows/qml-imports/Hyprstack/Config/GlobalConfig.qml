pragma Singleton

import QtQuick

// Windows adapter for the global (non-per-screen) halves of the upstream
// Hyprstack configuration used by the ported bar components. Defaults mirror
// barconfig.hpp (CONFIG_GLOBAL_* defaults) and appearanceconfig defaults.
QtObject {
    id: root

    readonly property QtObject appearance: QtObject {
        readonly property QtObject anim: QtObject {
            property string shellPreset: "default"
        }
        readonly property QtObject transparency: QtObject {
            property bool enabled: false
            property real base: 1.0
            property real layers: 1.0
        }
        readonly property QtObject font: QtObject {
            property real scale: 1.0
        }
    }

    readonly property QtObject bar: QtObject {
        readonly property QtObject workspaces: QtObject {
            property var ignoredTags: ["hide_in_bar", "xwl_popup"]
            readonly property QtObject workspaceIcons: QtObject {
                property var values: []
            }
            readonly property QtObject specialWorkspaceIcons: QtObject {
                property var values: [
                    { name: "special", icon: "star" },
                    { name: "music", icon: "music_cast" },
                    { name: "todo", icon: "checklist" },
                    { name: "sysmon", icon: "monitor_heart" }
                ]
            }
            readonly property QtObject windowIcons: QtObject {
                property var values: [
                    { regex: "steam(_app_(default|[0-9]+))?", flags: "", icon: "sports_esports" }
                ]
            }
        }
        readonly property QtObject tray: QtObject {
            property var hiddenIcons: []
            readonly property QtObject iconSubs: QtObject {
                property var values: []
            }
        }
    }

    readonly property QtObject services: QtObject {
        property int clockFormat: ClockFormat.Auto
        property real maxVolume: 1.0
        property real audioIncrement: 0.05
        property int sensorUnits: TemperatureUnit.Auto
        property int dataUnits: DataUnit.Binary
        property bool smartScheme: true
    }

    readonly property QtObject paths: QtObject {
        // Empty means the Windows default: <Pictures>/Wallpapers (see
        // qs.utils.Paths); an explicit path or HYPRSTACK_WALLPAPERS_DIR wins.
        property string wallpaperDir: ""
    }

    readonly property QtObject general: QtObject {
        property string language: "ru_RU"
    }
}
