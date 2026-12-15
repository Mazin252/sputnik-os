import QtQuick
import qs.common
import qs.ui

// Widget gallery at the bottom of the screen while the desktop is being edited: the real widgets, small, with real data.
Glass {
    id: root
    required property var desk
    property string kind: "all"
    readonly property bool shown: desk.edit
    visible: opacity > 0
    opacity: shown ? 1 : 0
    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height - height - (shown ? 100 : 60)
    width: Math.min(parent.width - 80, 1280); height: 222; radius: 26; strength: 1.6; own: Config.d.opPopup; strongLine: true
    Behavior on opacity { NumberAnimation { duration: Motion.popupIn } }
    Behavior on y { NumberAnimation { duration: Motion.popupIn * 1.5; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
    MouseArea { anchors.fill: parent }
    Row { x: 18; y: 12; spacing: 6; width: parent.width - 36; LayoutMirroring.enabled: Lang.rtl
        T { text: qsTr("Widget gallery"); size: 15; weight: 640; rightPadding: 12; leftPadding: 12; anchors.verticalCenter: parent.verticalCenter }
        Repeater { model: Widgets.kinds; Btn { required property var modelData; size: 30; kind: "fill"; text: modelData[1]; checked: root.kind === modelData[0]; onClicked: { root.kind = modelData[0]; lv.contentX = lv.originX } } } }
    ListView {
        id: lv
        anchors { fill: parent; topMargin: 52; leftMargin: 14; rightMargin: 14; bottomMargin: 12 }
        orientation: ListView.Horizontal; layoutDirection: Lang.rtl ? Qt.RightToLeft : Qt.LeftToRight
        spacing: 10; clip: true; boundsBehavior: Flickable.StopAtBounds
        model: root.shown ? Widgets.catalog.filter(c => root.kind === "all" || Widgets.kindOf[c.type] === root.kind) : []
        WheelHandler { onWheel: e => lv.contentX = Math.max(lv.originX, Math.min(lv.originX + Math.max(0, lv.contentWidth - lv.width), lv.contentX - (e.angleDelta.y + e.angleDelta.x))) }
        delegate: Rectangle {
            id: card
            required property var modelData
            readonly property int count: Widgets.current.filter(w => w.type === modelData.type).length
            width: 196; height: lv.height; radius: 16
            color: at.hot ? Theme.hover : Theme.fill; border.width: 1; border.color: at.hot ? Theme.accent : Theme.alpha(Theme.line, 0.25)
            Behavior on border.color { ColorAnimation { duration: Motion.hover } }
            Item { id: box; x: 10; y: 10; width: parent.width - 20; height: parent.height - 44; clip: true
                readonly property real k: Math.min(width / card.modelData.w, height / card.modelData.h)
                Glass { width: card.modelData.w * box.k; height: card.modelData.h * box.k; anchors.centerIn: parent; radius: 20 * box.k
                    Loader { width: card.modelData.w; height: card.modelData.h; scale: box.k; transformOrigin: Item.TopLeft; enabled: false; asynchronous: true
                        source: "widgets/Wg" + card.modelData.type.split("-").map(s => s[0].toUpperCase() + s.slice(1)).join("") + ".qml" } } }
            T { anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 9 } width: parent.width - 50; text: card.modelData.name; size: 12.5; weight: 560 }
            Rectangle { anchors { right: parent.right; bottom: parent.bottom; margins: 8 } width: 22; height: 22; radius: 11; color: card.count ? Theme.alpha(Theme.success, 0.9) : Theme.accent; Icon { anchors.centerIn: parent; name: card.count ? "check" : "add"; size: 15; color: card.count ? "#fff" : Theme.accentInk } }
            Tap { id: at; anchors.fill: parent; onClicked: Widgets.add(card.modelData.type) }
        }
    }
}
