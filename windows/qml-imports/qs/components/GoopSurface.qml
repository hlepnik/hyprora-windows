// Windows adapter for the upstream Hyprstack.Blobs.GoopSurface used by
// ActiveIndicator.  The liquid/goop renderer is an optional upstream visual
// preset that is disabled by default; this item keeps the exact property and
// method surface consumed by the original QML and reports `goopy: false`, so
// the original active indicator uses its non-liquid animated capsule.
import QtQuick

Item {
    id: root

    property color paintColor: "transparent"
    property real cornerRadius: 0
    property real topLeftRadius: cornerRadius
    property real topRightRadius: cornerRadius
    property real bottomLeftRadius: cornerRadius
    property real bottomRightRadius: cornerRadius
    property bool panelOpen: false
    property bool automaticOpening: false
    property bool preserveHost: false
    property bool trackPulseMotion: false
    property bool stableField: false
    property string anchorEdge: "top"
    property var hoverTarget: null
    property real geometryRevision: 0
    property real externalProgress: 1.0

    readonly property bool goopy: false

    function pulse(): void {}
    function clear(): void {}
}
