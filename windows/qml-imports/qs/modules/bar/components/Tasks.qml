// Windows adapter stub for qs.modules.bar.components.Tasks.
// The upstream taskbar groups a compositor's windows per application via the
// Hyprland toplevel model.  The Windows port does not group taskbar windows
// yet; the bar always instantiates this item, so it exposes the same surface
// with an empty group list and stays hidden (the bar's own visibility binding
// checks groups.length > 0).
import QtQuick
import Hyprstack.Config

Item {
    id: root

    property bool showTasks: Config.bar.showTasks
    property var screen: null
    property var popouts: null
    property real maxWidth: 0
    readonly property var groups: []
    readonly property int groupCount: 0

    implicitWidth: 0
    implicitHeight: 0
    visible: false

    function contains(point: point): bool {
        return false;
    }
}
