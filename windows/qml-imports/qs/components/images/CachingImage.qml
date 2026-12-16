import QtQuick
import Quickshell
import Hyprstack.Images

Image {
    id: root

    property string path

    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    source: IUtils.urlForPath(path, fillMode)
    sourceSize: {
        // Windows QsWindow exposes the real QQuickWindow; read its DPR so
        // cached wallpapers are decoded at the physical pixel size.
        const win = QsWindow.window;
        const dpr = win ? win.devicePixelRatio : 1;
        return Qt.size(width * dpr, height * dpr);
    }
}
