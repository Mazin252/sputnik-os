import QtQuick
import qs.common
import qs.ui

// The favourite programs, one click away. The list is the launchpad's "Favorites".
Item {
    id: root
    property var host
    readonly property var apps: Apps.inGroup("favorites")
    readonly property real cell: 78
    readonly property int cols: Math.max(1, Math.floor((width - 24) / cell))
    function menuItems() { return [{ text: qsTr("Choose in the launchpad"), icon: "grid_view", run: () => Panels.show("launchpad") }] }
    Grid {
        anchors.centerIn: parent
        columns: Math.min(root.cols, Math.max(1, root.apps.length))
        Repeater { model: root.apps.slice(0, root.cols * Math.max(1, Math.floor((root.height - 12) / 100)))
            Item { id: a; required property var modelData; width: root.cell; height: 100
                AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 12; size: 52; name: a.modelData.icon; scale: at.pressed ? 0.9 : at.hot ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: Motion.hover * 1.4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } } }
                T { y: 70; width: parent.width - 4; horizontalAlignment: Text.AlignHCenter; text: Apps.title(a.modelData); size: 11.5 }
                Tap { id: at; anchors.fill: parent; onClicked: Apps.launch(a.modelData) } } }
    }
    T { visible: !root.apps.length; anchors.centerIn: parent; text: qsTr("Right-click a program in the launchpad to add it"); dim: true }
}
