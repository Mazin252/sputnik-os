pragma Singleton
import Quickshell
import QtQuick

// Interface language. Texts use qsTr(); the .qm files are loaded by the small native module Sputnik.Native (native/qml).
// If that module cannot be loaded (for example after a partial Qt update) the interface simply stays English.
Singleton {
    id: root
    readonly property string system: (Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "en").slice(0, 2) === "ar" ? "ar" : "en"
    readonly property string code: Config.d.lang === "ar" || Config.d.lang === "en" ? Config.d.lang : system
    readonly property bool rtl: code === "ar" && ready
    readonly property string locale: rtl ? "ar_BH" : "en_GB"
    readonly property bool ready: engine !== null
    property var engine: null
    Component.onCompleted: {
        try { engine = Qt.createQmlObject("import Sputnik.Native; I18n {}", root, "i18n"); engine.language = code }
        catch (e) { console.warn("translations are not available:", e) }
    }
    onCodeChanged: if (engine) engine.language = code
    readonly property var env: ({ LANG: code === "ar" ? "ar_BH.UTF-8" : system === "en" ? (Quickshell.env("LANG") || "en_US.UTF-8") : "en_US.UTF-8", LANGUAGE: code === "ar" ? "ar:en" : "en" })
    function set(l) { Config.d.lang = l; if (l === "ar" && !Config.d.kbLayout.split(",").includes("ara")) Config.d.kbLayout += ",ara" }
    function toggle() { set(code === "ar" ? "en" : "ar") }
    function latinDigits(s) { return s.replace(/[\u0660-\u0669]/g, c => String.fromCharCode(c.charCodeAt(0) - 0x0660 + 48)).replace(/[\u200e\u200f\u061c]/g, "") }
}
