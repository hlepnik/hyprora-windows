// Windows adapter for Quickshell.Widgets.IconImage: an icon-sized Image.
import QtQuick

Item {
    id: root

    property int implicitSize: 16
    property alias source: image.source
    property alias asynchronous: image.asynchronous
    property alias status: image.status
    property alias fillMode: image.fillMode
    property alias cache: image.cache

    implicitWidth: implicitSize
    implicitHeight: implicitSize
    visible: image.status === Image.Ready

    Image {
        id: image

        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        sourceSize.width: root.implicitSize
        sourceSize.height: root.implicitSize
    }
}
