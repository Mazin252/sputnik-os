import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.ui

// Label, or live window thumbnails for running apps, above the hovered dock icon.
PopupWindow {
    id: pop
    required property var dock
    property var target: null
    property bool armed: false
    readonly property bool shown: visible
    readonly property var wins: target?.wins ?? []
    readonly property bool thumbs: wins.length > 0
    anchor.window: dock
    anchor.rect.x: target ? target.mapToItem(null, target.width / 2, 0).x - width / 2 : 0
    anchor.rect.y: target ? target.mapToItem(null, 0, 0).y - height - 18 : 0
    visible: armed && target !== null && !Panels.context && Panels.open === ""
    color: "transparent"
    implicitWidth: thumbs ? strip.implicitWidth + 20 : lab.implicitWidth + 26
    implicitHeight: thumbs ? strip.implicitHeight + 20 : 32
    function arm() { hide.stop(); if (!armed) show.restart() }
    function leave() { show.stop(); hide.restart() }
    Timer { id: show; interval: 420; onTriggered: pop.armed = true }
    Timer { id: hide; interval: 180; onTriggered: if (!hh.hovered) pop.armed = false }
    Item {
        anchors.fill: parent
        HoverHandler { id: hh; onHoveredChanged: if (!hovered) hide.restart() }
        Glass { anchors.fill: parent; radius: 14; strength: 1.5; strongLine: true }
        T { id: lab; visible: !pop.thumbs; anchors.centerIn: parent; text: pop.target?.label ?? ""; size: 12; weight: 560 }
        Row {
            id: strip
            visible: pop.thumbs
            anchors.centerIn: parent
            spacing: 10
            Repeater {
                model: pop.thumbs && pop.armed ? pop.wins.slice(0, 4) : []
                Column {
                    required property var modelData
                    spacing: 6
                    Row {
                        width: 190; height: 18; spacing: 4
                        T { width: 164; height: 18; text: modelData.title; size: 11; weight: 540 }
                        Btn { size: 20; iconSize: 12; icon: "close"; round: true; kind: "danger"; onClicked: Hypr.close(modelData) }
                    }
                    Rectangle {
                        width: 190; height: 112; radius: 9; color: Theme.alpha(Theme.background, 0.5); clip: true
                        border.width: tt.hot ? 2 : 0; border.color: Theme.accent
                        ScreencopyView { id: sc; anchors.centerIn: parent; captureSource: modelData.wayland; constraintSize: Qt.size(186, 108); live: false }
                        AppIcon { anchors.centerIn: parent; visible: !sc.hasContent; size: 46; name: pop.target?.iconName ?? ""; opacity: Hypr.isHidden(modelData) ? 0.55 : 1 }
                        Tap { id: tt; anchors.fill: parent; onClicked: { pop.armed = false; Hypr.focus(modelData) } }
                    }
                }
            }
        }
    }
}
