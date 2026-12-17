pragma ComponentBehavior: Bound

import QtQuick
import Hyprstack.Config
import qs.components
import qs.services

Item {
    id: root

    required property PopoutState popouts
    readonly property var currentPopout: content.children.find(c => c.shouldBeActive) ?? null
    readonly property Item current: currentPopout?.item ?? null

    readonly property bool flowing: false
    property size readySize: Qt.size(0,0)
    function captureSize(): void {
        const p = currentPopout;
        if (!p?.item || !p.ready || p.implicitWidth <= 0 || p.implicitHeight <= 0)
            return;
        readySize = Qt.size(p.implicitWidth + Tokens.padding.large * 2, p.implicitHeight + Tokens.padding.large * 2);
    }
    onCurrentPopoutChanged: Qt.callLater(captureSize)
    implicitWidth: currentPopout ? currentPopout.implicitWidth + Tokens.padding.large * 2 : 0
    implicitHeight: currentPopout ? currentPopout.implicitHeight + Tokens.padding.large * 2 : 0

    Item {
        id: content
        anchors.fill: parent
        anchors.margins: Tokens.padding.large

        Popout {
            name: "vpn"
            sourceComponent: VpnQuickActions { popouts: root.popouts }
        }

        Popout {
            name: "notifications"
            sourceComponent: NotificationQuickActions { popouts: root.popouts }
        }

        Popout {
            name: "battery"
            sourceComponent: Battery {}
        }

        Popout {
            name: "lockstatus"
            sourceComponent: LockStatus {}
        }
    }

    component Popout: Loader {
        id: popout

        required property string name
        readonly property bool shouldBeActive: root.popouts.currentName === name
        property bool ready: true

        anchors.centerIn: parent
        opacity: 0
        active: false

        PopoutContentReveal {
            target: popout.item
            active: root.flowing && popout.shouldBeActive
            revision: 0
        }

        states: State {
            name: "active"
            when: popout.shouldBeActive

            PropertyChanges {
                popout.active: true
                popout.opacity: 1
            }
        }

        transitions: [
            Transition {
                from: "active"
                to: ""

                SequentialAnimation {
                    Anim {
                        property: "opacity"
                        type: Anim.DefaultEffects
                        duration: Tokens.anim.durations.expressiveDefaultEffects
                    }
                    PropertyAction { property: "active" }
                }
            },
            Transition {
                from: ""
                to: "active"

                SequentialAnimation {
                    PropertyAction { property: "active" }
                    Anim {
                        property: "opacity"
                        type: Anim.SlowEffects
                        duration: Tokens.anim.durations.expressiveSlowEffects
                    }
                }
            }
        ]
    }
}
