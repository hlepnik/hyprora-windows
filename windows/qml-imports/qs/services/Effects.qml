pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool blurEnabled: true
    property bool windowShadows: true
    property bool uiShadows: true
    property int shadowSize: 18
    property real shadowOpacity: 0.35
    property int blurVariant: 0
    property int blurSize: 8
    property int blurPasses: 2
    property bool proportionalBlur: false
    property bool windowWobble: false
    property real wobbleIntensity: 0.2
    property int wobbleStiffness: 200
    property int wobbleDamping: 12
    property bool motionBlur: false
    property int motionBlurSamples: 7

    readonly property bool effectiveBlurEnabled: blurEnabled
    readonly property bool uiShadowsEnabled: uiShadows && shadowSize > 0 && shadowOpacity > 0
}
