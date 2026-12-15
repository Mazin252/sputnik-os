pragma Singleton
import Quickshell
import QtQuick

Singleton {
    id: root
    property bool wantSeconds: false
    readonly property date now: clock.date
    readonly property string hm: fmt(now, Config.d.clock24 ? "HH:mm" : "h:mm AP")
    // Dates and times in the interface language. Arabic-Indic digits only when the user asked for them.
    function fmt(d, f) {
        const s = Qt.locale(Lang.locale).toString(d, f)
        return Config.d.arabicDigits ? s : Lang.latinDigits(s)
    }
    SystemClock { id: clock; precision: root.wantSeconds && !Perf.frozen ? SystemClock.Seconds : SystemClock.Minutes }
}
