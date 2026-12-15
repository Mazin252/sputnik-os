import QtQuick

// The Sputnik mark: a five-pointed star. A small vector picture: Qt's shape renderer left a faint line across the star at large sizes.
Image {
    id: root
    property real dim: 24
    property color hi: "#ff5470"
    property color lo: "#d81e3f"
    width: dim; height: dim
    sourceSize: Qt.size(Math.ceil(dim) * 2, Math.ceil(dim) * 2)
    smooth: true; mipmap: true
    readonly property string points: { const p = []; for (let k = 0; k < 10; k++) { const r = (k % 2 ? 0.40 : 1) * 52, a = -Math.PI / 2 + k * Math.PI / 5; p.push((50 + r * Math.cos(a)).toFixed(2) + "," + (54 + r * Math.sin(a)).toFixed(2)) } return p.join(" ") }
    source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="100"><stop offset="0" stop-color="' + hi + '"/><stop offset="1" stop-color="' + lo + '"/></linearGradient></defs><polygon fill="url(#g)" points="' + points + '"/></svg>')
}
