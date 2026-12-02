// Une pastille par bureau virtuel Windows (pilotée par le registre, voir VirtualDesktops.cs).
// Pastille active = primaire de la palette ; clic = bascule, molette = suivant/précédent, clic droit = menu de fermeture.
import QtQuick
import qs.components
import qs.components.controls
import qs.config
import qs.services

Item {
    id: root
    objectName: "dockDesktops"
    readonly property var info: Bridge.virtualDesktops || ({})
    readonly property int count: info.count || 0
    readonly property int current: info.current || 0
    property bool menuOpen: false
    property bool vertical: false
    property real wheelAcc: 0
    // Clic droit sur un point : Dock.qml ouvre le menu partagé du dock (kind « desktop ») ancré sur ce point. Absent avec un seul bureau.
    signal menuRequested(Item anchor, var data)
    visible: (Bridge.settings.desktopIndicator ?? true) && count > 0
    // Keep the indicator's layout footprint independent from the animated active-pill width.
    // This prevents the dock window from resizing/reflowing on every workspace switch.
    readonly property real horizontalCellWidth: Appearance.px(30)
    readonly property real verticalCellHeight: Appearance.px(30)
    implicitWidth: visible ? (vertical
        ? Appearance.px(42)
        : count * horizontalCellWidth + Appearance.px(8) + addButton.implicitWidth + Appearance.px(4)) : 0
    implicitHeight: visible ? (vertical
        ? count * verticalCellHeight + Appearance.px(8) + addButton.implicitHeight + Appearance.px(4)
        : Appearance.px(40)) : 0 : 0
    Accessible.name: qsTr("Bureaux virtuels")

    // Caelestia-style grouped workspace capsule instead of isolated dots on the bar.
    Rectangle {
        objectName: "desktopIndicatorSurface"
        anchors.fill: parent
        radius: Appearance.rounding.full
        color: Colours.palette.m3surfaceContainer
        border.width: 1
        border.color: Colours.palette.m3outlineVariant
        antialiasing: true
    }

    // « + » = Win+Ctrl+D sur geste utilisateur (VirtualDesktops.CreateNew) ; Windows crée le bureau et y bascule.
    IconButton {
        id: addButton
        objectName: "dockDesktopAdd"
        anchors.right: root.vertical ? undefined : parent.right
        anchors.bottom: root.vertical ? parent.bottom : undefined
        anchors.top: undefined
        anchors.horizontalCenter: root.vertical ? parent.horizontalCenter : undefined
        anchors.rightMargin: Appearance.px(2)
        anchors.bottomMargin: Appearance.px(2)
        anchors.verticalCenter: root.vertical ? undefined : parent.verticalCenter
        implicitWidth: Appearance.px(36)
        implicitHeight: Appearance.px(36)
        icon: "add"
        type: IconButton.Text
        Accessible.name: qsTr("Nouveau bureau")
        onClicked: Bridge.action("desktopNew", {})
        HoverHandler {
            id: addHover
        }
        ShellToolTip {
            visible: addHover.hovered
            delay: 400
            text: qsTr("Nouveau bureau")
        }
    }
    Grid {
        id: pills
        columns: root.vertical ? 1 : Math.max(1, root.count)
        rows: root.vertical ? Math.max(1, root.count) : 1
        anchors.verticalCenter: root.vertical ? undefined : parent.verticalCenter
        anchors.left: root.vertical ? undefined : parent.left
        anchors.horizontalCenter: root.vertical ? parent.horizontalCenter : undefined
        anchors.top: root.vertical ? parent.top : undefined
        spacing: Appearance.px(2)
        Repeater {
            model: root.count
            delegate: Item {
                id: cell
                required property int index
                readonly property bool active: index === root.current
                width: root.vertical ? Appearance.px(42) : root.horizontalCellWidth
                height: root.vertical ? root.verticalCellHeight : root.implicitHeight
                Rectangle {
                    id: pill
                    anchors.centerIn: parent
                    height: root.vertical ? (cell.active ? Appearance.px(22) : Appearance.px(9)) : Appearance.px(9)
                    radius: Appearance.px(5)
                    width: root.vertical ? Appearance.px(9) : (cell.active ? Appearance.px(22) : Appearance.px(9))
                    color: cell.active ? Colours.palette.m3primary : Colours.palette.m3outline
                    opacity: cell.active ? 1 : 0.72
                    Behavior on opacity {
                        enabled: !Appearance.reducedEffects
                        NumberAnimation { duration: Appearance.anim.durations.small }
                    }
                    Behavior on height {
                        enabled: !Appearance.reducedEffects
                        Anim { duration: Appearance.anim.durations.small }
                    }
                    Behavior on width {
                        enabled: !Appearance.reducedEffects
                        Anim {
                            duration: Appearance.anim.durations.small
                        }
                    }
                    Behavior on color {
                        enabled: !Appearance.reducedEffects
                        ColorAnimation {
                            duration: Appearance.anim.durations.small
                        }
                    }
                }
                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: Bridge.action("desktopSwitch", {
                        index: cell.index
                    })
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    enabled: root.count > 1
                    onTapped: root.menuRequested(cell, {
                        index: cell.index,
                        name: (root.info.names && root.info.names[cell.index]) || "",
                        canClose: true
                    })
                }
                ShellToolTip {
                    visible: hover.hovered && !root.menuOpen
                    delay: 400
                    text: (root.info.names && root.info.names[cell.index]) || qsTr("Bureau %1").arg(cell.index + 1)
                }
            }
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            root.wheelAcc += event.angleDelta.y;
            if (Math.abs(root.wheelAcc) >= 120) {
                Bridge.action("desktopSwitch", {
                    relative: root.wheelAcc > 0 ? -1 : 1
                });
                root.wheelAcc = 0;
            }
        }
    }
}
