import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    readonly property bool tall: height > 190
    function menuItems() { return [{ text: qsTr("Update now"), icon: "refresh", run: () => Weather.refresh() }, { text: qsTr("Weather settings"), icon: "settings", run: () => Actions.app("settings", "widgets") }] }
    // no data: say so
    Row {
        visible: Weather.info === null
        anchors { fill: parent; margins: 22 }
        spacing: 18
        Icon { name: Weather.enabled ? "cloud_off" : "partly_cloudy_day"; size: 54; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 4
            T { anchors.left: parent.left; text: Weather.enabled ? (Weather.busy ? qsTr("Loading weather…") : qsTr("Weather unavailable")) : qsTr("Weather"); size: 18; weight: 620 }
            T { anchors.left: parent.left; text: Weather.enabled ? (Weather.error === "offline" ? qsTr("No internet connection") : Weather.error || Weather.place) : qsTr("Choose a place to see the forecast"); size: 13; dim: true }
            Btn { anchors.left: parent.left; text: Weather.enabled ? qsTr("Try again") : qsTr("Choose place"); kind: "fill"; size: 30; onClicked: Weather.enabled ? Weather.refresh() : Actions.app("settings", "widgets") }
        }
    }
    Item {
        visible: Weather.info !== null
        anchors { fill: parent; leftMargin: 20; rightMargin: 22 }
        Icon { id: wi; name: Weather.icon; size: 70; color: /sunny|partly|clear/.test(Weather.icon) ? "#ffd27a" : "#e3ecfa"; anchors { left: parent.left; verticalCenter: parent.verticalCenter; verticalCenterOffset: root.tall ? -40 : 0 } }
        Column {
            anchors { left: wi.right; leftMargin: 20; verticalCenter: wi.verticalCenter }
            spacing: 2
            T { anchors.left: parent.left; text: qsTr("Weather"); size: 18; weight: 600 }
            T { anchors.left: parent.left; text: Weather.summary; size: 14; dim: true }
            T { anchors.left: parent.left; text: Weather.updated; size: 11; dim: true; color: Weather.info && Date.now() - Weather.info.at > 3 * 3600e3 ? Theme.warning : Theme.text2 }
        }
        Column {
            anchors { right: parent.right; verticalCenter: wi.verticalCenter } spacing: 1
            Row { anchors.right: parent.right; spacing: 4
                Icon { name: "location_on"; size: 14; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                T { text: Weather.place; size: 13; weight: 520; width: Math.min(implicitWidth, 130) } }
            T { anchors.right: parent.right; text: Weather.info ? Weather.temp(Weather.info.t) + (Config.d.celsius ? "C" : "F") : ""; size: 36; weight: 560 }
            T { anchors.right: parent.right; text: Weather.info ? qsTr("H: %1   L: %2").arg(Weather.temp(Weather.info.hi)).arg(Weather.temp(Weather.info.lo)) : ""; size: 13; dim: true }
        }
        Row {
            visible: root.tall
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 16 }
            Repeater { model: Weather.info?.days ?? []
                Column { required property var modelData; width: parent.width / 5; spacing: 3
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: Time.fmt(new Date(modelData.date), "ddd"); size: 12; dim: true }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.glyph(modelData.code, true); size: 22 }
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.temp(modelData.hi); size: 13; weight: 580 } } }
        }
    }
}
