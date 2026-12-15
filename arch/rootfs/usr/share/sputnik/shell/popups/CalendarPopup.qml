import QtQuick
import qs.common
import qs.ui

Popup {
    name: "calendar"
    pw: 390
    ph: 356 + (Weather.info ? 130 : 0)
    anchors.top: true
    margins.top: 10
    content: Item {
        CalendarView { id: cv; anchors.left: parent.left; anchors.leftMargin: 16; y: 14; width: parent.width - 32; rowH: 42 }
        Card { visible: Weather.info !== null; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 } height: 112
            Icon { id: wi; anchors.left: parent.left; anchors.leftMargin: 18; y: 16; name: Weather.icon; size: 40; color: "#ffc857" }
            T { anchors.left: parent.left; anchors.leftMargin: 72; y: 14; text: Weather.info ? Weather.temp(Weather.info.t) + "  " + Weather.summary : ""; size: 17; weight: 620 }
            T { anchors.left: parent.left; anchors.leftMargin: 72; y: 38; text: Weather.place + " · " + Weather.updated; size: 11; dim: true }
            Row { anchors.left: parent.left; anchors.leftMargin: 14; y: 66; width: parent.width - 28
                Repeater { model: (Weather.info?.days ?? []).slice(0, 5); Row { required property var modelData; width: parent.width / 5; spacing: 4; Icon { name: Weather.glyph(modelData.code, true); size: 18; anchors.verticalCenter: parent.verticalCenter } T { text: Weather.temp(modelData.hi); size: 12; height: 24 } } } } }
    }
}
