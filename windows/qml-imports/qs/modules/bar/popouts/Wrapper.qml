// Windows adapter stub for qs.modules.bar.popouts.Wrapper.
// Upstream this item hosts the popout stack (tray menu, status popouts,
// window previews).  The Windows port does not render popouts yet; the bar
// only binds its bookkeeping properties, so they are provided here with an
// idle state.  `hovered` is read by Bar.qml as `popouts.parent.hovered`.
import QtQuick

Item {
    id: root

    property var screen: null
    property bool flowClipped: false
    property bool hasCurrent: false
    property string currentName: ""
    property real currentCenter: 0
    property bool isDetached: false
    property string detachedMode: ""
    property int trayRevision: 0
    property var trayItem: null
    property bool hovered: false

    visible: false

    function close(): void {
        hasCurrent = false;
        currentName = "";
    }
}
