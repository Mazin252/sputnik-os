import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    readonly property string style: host ? host.cfg("style", "bold") : "bold"
    function menuItems() { return [["bold", qsTr("Bold")], ["thin", qsTr("Thin")], ["stacked", qsTr("Stacked")], ["mono", qsTr("Mono")]].map(s => ({ text: s[1], icon: "text_fields", on: style === s[0], run: () => host.setCfg("style", s[0]) })) }
    Column {
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: -6
        Text {
            text: root.style === "stacked" ? Time.hm.replace(":", "\n") : Time.hm
            color: "#ffffff"
            font.family: root.style === "mono" ? Theme.mono : Theme.font
            font.weight: root.style === "thin" ? 200 : root.style === "stacked" ? 800 : 700
            font.pixelSize: root.style === "stacked" ? root.height * 0.46 : root.height * 0.62
            font.letterSpacing: -2
            lineHeight: 0.82
            style: Text.Raised; styleColor: "#50000814"
            font.features: { "tnum": 1 }
        }
        Text { text: Time.fmt(Time.now, "dddd, d MMMM"); color: "#e6eefc"; font.family: Theme.font; font.pixelSize: root.height * 0.13; font.weight: 500; style: Text.Raised; styleColor: "#50000814"; leftPadding: 4 }
    }
}
