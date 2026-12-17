pragma Singleton

import QtQuick

// Windows adapter for the upstream Hyprstack Config root. Values mirror the
// defaults shipped in distribution/defaults/hyprstack/shell.json and the
// upstream C++ config nodes (barconfig.hpp, borderconfig.hpp, ...).
QtObject {
    id: root

    readonly property QtObject bar: QtObject {
        readonly property QtObject entries: QtObject {
            property var values: [
                { id: "logo", enabled: true },
                { id: "workspaces", enabled: true },
                { id: "spacer", enabled: true },
                { id: "activeWindow", enabled: true },
                { id: "spacer", enabled: true },
                { id: "tray", enabled: true },
                { id: "clock", enabled: true },
                { id: "statusIcons", enabled: true },
                { id: "power", enabled: true }
            ]
        }
        readonly property QtObject statusIcons: QtObject {
            property var values: [
                { id: "lockStatus", enabled: true },
                { id: "audio", enabled: false },
                { id: "microphone", enabled: false },
                { id: "kbLayout", enabled: false },
                { id: "network", enabled: true },
                { id: "bluetooth", enabled: true },
                { id: "battery", enabled: true }
            ]
        }
        readonly property QtObject workspaces: QtObject {
            property bool perMonitor: true
            property int shown: 5
            property bool activeIndicator: true
            property bool occupiedBg: false
            property bool showUnoccupied: true
            property bool showWindows: true
            property bool showWindowsOnSpecialWorkspaces: true
            property int maxWindowIcons: 5
            property bool activeTrail: true
            property int displayType: BarWorkspaceDisplay.Shapes
            property int specialDisplayType: BarWorkspaceDisplay.Icons
            property string label: "  "
            property string occupiedLabel: "󰮯"
            property string activeLabel: "󰮯"
            property int capitalisation: BarWorkspaceCapitalisation.Preserve
        }
        readonly property QtObject activeWindow: QtObject {
            property bool compact: false
            property bool showOnHover: true
        }
        readonly property QtObject tray: QtObject {
            property bool background: false
            property bool recolour: false
            property bool compact: false
        }
        readonly property QtObject clock: QtObject {
            property bool background: false
            property bool showDate: false
            property bool showIcon: true
            property bool showSeconds: false
        }
        readonly property QtObject popouts: QtObject {
            property bool activeWindow: true
            property bool notifications: true
            property bool statusIcons: true
            property bool tray: true
            property bool vpn: true
        }
        readonly property QtObject scrollActions: QtObject {
            property bool workspaces: true
        }
        property bool persistent: true
        property bool showOnHover: true
        property int dragThreshold: 20
        property bool showNotifications: true
        property bool showTasks: true
        property var excludedScreens: []
    }

    readonly property QtObject border: QtObject {
        property int thickness: 10
        property int rounding: 25
        property int smoothing: 20
        readonly property int minThickness: 2
    }

    readonly property QtObject sidebar: QtObject {
        property bool enabled: true
        property bool showOnHover: false
        property int minHoverThreshold: 200
        property int dragThreshold: 80
    }

    readonly property QtObject dashboard: QtObject {
        property bool enabled: true
        property bool showOnHover: false
        property int dragThreshold: 40
        property bool atBottom: false
        property bool showDashboard: true
        property bool showMedia: false
        property bool showPerformance: true
        property bool showWeather: false
    }

    readonly property QtObject services: QtObject {
        property int clockFormat: ClockFormat.Auto
        property real maxVolume: 1.0
        property real audioIncrement: 0.05
        property int sensorUnits: TemperatureUnit.Auto
        property int dataUnits: DataUnit.Binary
    }

    readonly property QtObject general: QtObject {
        property string language: "ru_RU"
        property real sessionGifSpeed: 0.7
    }

    // Upstream sessionconfig.hpp defaults: the session drawer (power button)
    // commands use the same names on Windows; SessionManager maps them to
    // the native Win32 session actions.
    readonly property QtObject session: QtObject {
        property bool enabled: true
        property int dragThreshold: 30
        property bool vimKeybinds: false
        readonly property QtObject icons: QtObject {
            property string logout: "logout"
            property string shutdown: "power_settings_new"
            property string hibernate: "downloading"
            property string reboot: "cached"
        }
        readonly property QtObject commands: QtObject {
            property var logout: ["logout"]
            property var shutdown: ["poweroff"]
            property var hibernate: ["hibernate"]
            property var reboot: ["reboot"]
        }
    }

    readonly property QtObject osd: QtObject {
        property bool enabled: true
        property int side: 1 // Right
        property bool showOnHover: false
        property int hideDelay: 2000
        // Brightness and microphone capture are not exposed by the Windows
        // APIs used in this port; keep the OSD to real audio state only.
        property bool enableBrightness: false
        property bool enableMicrophone: false
    }

    readonly property QtObject launcher: QtObject {
        property bool enabled: true
        property bool showOnHover: false
        property int maxShown: 7
        property int dragThreshold: 50
        property string actionPrefix: ">"
        property string specialPrefix: "@"
        property bool vimKeybinds: false
        property var favouriteApps: []
        property var hiddenApps: []
    }

    readonly property QtObject background: QtObject {
        property bool enabled: true
        property bool wallpaperEnabled: true
        readonly property QtObject desktopClock: QtObject {
            property bool enabled: false
            property real scale: 1.0
            property string position: "bottom-right"
            property bool invertColors: false
            readonly property QtObject background: QtObject {
                property bool enabled: false
                property real opacity: 0.7
                property bool blur: true
            }
            readonly property QtObject shadow: QtObject {
                property bool enabled: true
                property real opacity: 0.7
                property real blur: 0.4
            }
        }
        readonly property QtObject visualiser: QtObject {
            property bool enabled: false
            property bool autoHide: true
            property bool blur: false
            property real rounding: 1
            property real spacing: 1
        }
    }

    readonly property QtObject paths: QtObject {
        // Bundled from the read-only upstream shell/assets (see CMakeLists).
        property string sessionGif: "qrc:/assets/kurukuru.gif"
        property string home: ""
    }
}
