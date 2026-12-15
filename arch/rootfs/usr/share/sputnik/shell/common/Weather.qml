pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Real weather from Open-Meteo (no account, no key). Off until the user picks a place; cached; never invented.
Singleton {
    id: root
    readonly property bool enabled: Config.d.weatherEnabled && Config.d.weatherPlace !== ""
    property var info: null          // { t, code, hi, lo, day, days: [{date, code, hi, lo}], at, place }
    property string error: ""
    property bool busy: false
    readonly property string place: Config.d.weatherPlace
    readonly property string summary: info ? describe(info.code) : ""
    readonly property string icon: info ? glyph(info.code, info.day) : "cloud_off"
    readonly property string updated: info ? qsTr("Updated ") + Time.fmt(new Date(info.at), "HH:mm") : ""
    function temp(c) { return c === undefined || c === null ? "–" : Math.round(Config.d.celsius ? c : c * 9 / 5 + 32) + "°" }
    function describe(c) { return c === 0 ? qsTr("Clear") : c <= 2 ? qsTr("Partly cloudy") : c === 3 ? qsTr("Overcast") : c <= 48 ? qsTr("Fog") : c <= 57 ? qsTr("Drizzle") : c <= 67 ? qsTr("Rain") : c <= 77 ? qsTr("Snow") : c <= 82 ? qsTr("Showers") : c <= 86 ? qsTr("Snow showers") : qsTr("Thunderstorm") }
    function glyph(c, day) { return c === 0 ? (day ? "sunny" : "clear_night") : c <= 2 ? (day ? "partly_cloudy_day" : "partly_cloudy_night") : c === 3 ? "cloud" : c <= 48 ? "foggy" : c <= 67 ? "rainy" : c <= 77 ? "weather_snowy" : c <= 82 ? "rainy" : c <= 86 ? "weather_snowy" : "thunderstorm" }
    function get(url, ok, fail) {
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => { if (x.readyState !== 4) return; if (x.status === 200) { try { ok(JSON.parse(x.responseText)) } catch (e) { fail("bad answer") } } else fail(x.status ? "HTTP " + x.status : "offline") }
        x.open("GET", url); x.send()
    }
    function refresh() {
        if (!enabled || busy) return
        busy = true
        get(`https://api.open-meteo.com/v1/forecast?latitude=${Config.d.weatherLat}&longitude=${Config.d.weatherLon}&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=5`, j => {
            busy = false; error = ""
            info = { t: j.current.temperature_2m, code: j.current.weather_code, day: j.current.is_day === 1, hi: j.daily.temperature_2m_max[0], lo: j.daily.temperature_2m_min[0],
                days: j.daily.time.map((d, i) => ({ date: d, code: j.daily.weather_code[i], hi: j.daily.temperature_2m_max[i], lo: j.daily.temperature_2m_min[i] })), at: Date.now(), place: Config.d.weatherPlace }
            file.setText(JSON.stringify(info))
        }, e => { busy = false; error = e })
    }
    function find(q, cb) { get("https://geocoding-api.open-meteo.com/v1/search?count=6&name=" + encodeURIComponent(q), j => cb(j.results ?? []), e => cb([])) }
    onEnabledChanged: refresh()
    onPlaceChanged: { if (info && info.place !== place) info = null; refresh() }
    FileView { id: file; path: Config.cacheDir + "/weather.json"; printErrors: false; blockLoading: true; onLoaded: { try { const d = JSON.parse(text()); if (d.place === Config.d.weatherPlace) root.info = d } catch (e) {} } }
    Timer { interval: 30 * 60000; repeat: true; running: root.enabled; triggeredOnStart: true; onTriggered: if (!root.info || Date.now() - root.info.at > 25 * 60000) root.refresh() }
}
