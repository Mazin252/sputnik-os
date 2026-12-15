# Draws the Sputnik icon theme (original artwork) as SVG. Usage: icons.py <out dir>
import os, sys
OUT = sys.argv[1]
def grad(i, a, b, v=True): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{0 if v else 1}" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
import re
def _hex(c): c = c.lstrip('#'); c = ''.join(x*2 for x in c) if len(c) == 3 else c; return [int(c[i:i+2], 16) for i in (0, 2, 4)]
def mix(a, b, t): x, y = _hex(a), _hex(b); return '#' + ''.join(f'{round(x[i]+(y[i]-x[i])*t):02x}' for i in range(3))
def lum(c): r, g_, b = _hex(c); return (.299*r + .587*g_ + .114*b) / 255
COL = re.compile(r'((?:fill|stroke)=")(#[0-9a-fA-F]{3,8})(")')
def recolour(body, f): return COL.sub(lambda m: m[1] + f(m[2]) + m[3], body)
def ugrad(i, stops, x1=0, y1=8, x2=0, y2=120):
    return (f'<linearGradient id="{i}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
            + ''.join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + '</linearGradient>')
def svg(defs, body): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs>{defs}</defs>{body}</svg>'
RECT = '<rect x="8" y="8" width="112" height="112" rx="29" '
def vivid(a, b): return max((a, b), key=lambda c: max(_hex(c)) - min(_hex(c)))
def tile(a, b, body, extra=''):
    """One application tile in the current style. a, b = its colours from top to bottom; body = the sign on it, drawn in white."""
    light = lum(a) > .85
    if STYLE == 'classic':
        return svg(grad("g",a,b) + grad("hl","#ffffff","#ffffff00") + extra, f'{RECT}fill="url(#g)"/>'
                   f'<rect x="9" y="9" width="110" height="110" rx="28" fill="none" stroke="url(#hl)" stroke-opacity=".34" stroke-width="2"/>{body}')
    if STYLE == 'minimal':
        return svg(extra, f'{RECT}fill="{mix(a, b, .45)}"/><g transform="translate(7.7 7.7) scale(.88)">{body}</g>')
    if STYLE == 'neon':
        c = vivid(a, b); c = mix(c, '#ffffff', .25) if max(_hex(c)) - min(_hex(c)) > 60 else '#9db8ff'
        line = recolour(body, lambda x: c if lum(x) > .55 else mix(x, '#0b0e18', .55))
        glow = recolour(body, lambda x: c)
        return svg(ugrad('n', [(0, '#1a2033', 1), (1, '#090b13', 1)]) + f'<clipPath id="c">{RECT}/></clipPath>' + extra, f'{RECT}fill="url(#n)"/><g clip-path="url(#c)">' +
                   ''.join(f'<g opacity="{o}" stroke="{c}" stroke-width="{w}" stroke-linejoin="round">{glow}</g>' for o, w in ((.10, 16), (.16, 9))) + line + '</g>' +
                   ''.join(f'<rect x="9.5" y="9.5" width="109" height="109" rx="27.5" fill="none" stroke="{c}" stroke-width="{w}" opacity="{o}"/>' for w, o in ((7, .10), (4, .20), (1.8, .95))))
    if STYLE == 'mono':
        grey = lambda x: mix('#3a4356', '#ffffff', min(1, max(0, (lum(x) - .12) / .62)))
        return svg(ugrad('m', [(0, '#49536a', 1), (1, '#232a39', 1)]) + ugrad('r', [(0, '#ffffff', .42), (.5, '#ffffff', .06), (1, '#ffffff', .14)]) + extra,
                   f'{RECT}fill="url(#m)"/><rect x="9" y="9" width="110" height="110" rx="28" fill="none" stroke="url(#r)" stroke-width="2"/>{recolour(body, grey)}')
    # Sputnik Glass: a coloured glass body, light from above on its upper half, a bright rim, the sign floating over its own shadow
    top, deep = mix(a, '#ffffff', 0 if light else .10), mix(b, '#0a1230', 0 if light else .16)
    ink = recolour(body, lambda x: 'url(#w)' if x.lower() in ('#fff', '#ffffff') else x)
    shade = recolour(body, lambda x: '#06102a')
    return svg(ugrad('g', [(0, top, 1), (.5, mix(a, b, .5), 1), (1, deep, 1)]) +
               '<radialGradient id="b" gradientUnits="userSpaceOnUse" cx="64" cy="126" r="78"><stop offset="0" stop-color="' + mix(a, '#ffffff', .35) + '" stop-opacity=".62"/><stop offset="1" stop-color="' + a + '" stop-opacity="0"/></radialGradient>' +
               ugrad('s', [(0, '#ffffff', .42 if not light else .9), (1, '#ffffff', .05)], y1=8, y2=66) + ugrad('r', [(0, '#ffffff', .85), (.35, '#ffffff', .16), (.75, '#ffffff', .05), (1, '#ffffff', .38)]) +
               ugrad('w', [(0, '#ffffff', 1), (.45, '#ffffff', 1), (1, '#cfdcf2', 1)], y1=24, y2=104) + extra,
               # the soft shadow under the tile, in three steps (no filter: Qt and GTK draw those differently)
               ''.join(f'<rect x="{8+i}" y="{11+i*1.6}" width="{112-2*i}" height="112" rx="{29-i*.5}" fill="#020714" opacity=".13"/>' for i in (0, 1, 2)) +
               f'{RECT}fill="url(#g)"/>{RECT}fill="url(#b)"/>'
               '<path d="M8 37a29 29 0 0 1 29-29h54a29 29 0 0 1 29 29v17c-30 12-82 12-112 0z" fill="url(#s)"/>'
               f'<g opacity="{.10 if light else .20}" transform="translate(0 3.5)">{shade}</g><g opacity="{.07 if light else .12}" transform="translate(0 6)">{shade}</g>{ink}'
               '<rect x="9.1" y="9.1" width="109.8" height="109.8" rx="27.9" fill="none" stroke="url(#r)" stroke-width="2.2"/>')
STYLE = 'glass'
def st(d, w=8, c='#fff', extra=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'
import math
def star(cx, cy, R, c='#fff', inner=.40):
    p = []
    for k in range(10):
        r = R if k % 2 == 0 else R*inner; a = -math.pi/2 + k*math.pi/5; p.append(f'{cx+r*math.cos(a):.1f},{cy+r*math.sin(a):.1f}')
    return f'<polygon points="{" ".join(p)}" fill="{c}"/>'
def gear(cx, cy, R, r, teeth=8, c='#fff', hole=None):
    pts = []
    for k in range(teeth):
        a = 2*math.pi*k/teeth
        for da, rr in ((-.30, r), (-.20, R), (.20, R), (.30, r)): pts.append((cx+rr*math.cos(a+da*2*math.pi/teeth*1.6), cy+rr*math.sin(a+da*2*math.pi/teeth*1.6)))
    d = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in pts) + 'Z'
    h = f'M{cx-hole},{cy} a{hole},{hole} 0 1 0 {2*hole},0 a{hole},{hole} 0 1 0 {-2*hole},0Z' if hole else ''
    return f'<path d="{d} {h}" fill="{c}" fill-rule="evenodd" stroke="{c}" stroke-width="4" stroke-linejoin="round"/>'
NOTE = '<path d="M50 88V46l36-8v40" fill="none" stroke="#fff" stroke-width="8" stroke-linejoin="round" stroke-linecap="round"/><ellipse cx="42" cy="88" rx="11" ry="9" fill="#fff"/><ellipse cx="78" cy="79" rx="11" ry="9" fill="#fff"/>'
def draw():
    apps = {
     'sputnik-launchpad': tile('#4b5a78', '#26324c', ''.join(f'<circle cx="{40+24*i}" cy="{40+24*j}" r="6.4" fill="#fff"/>' for i in range(3) for j in range(3))),
     'sputnik-terminal': tile('#34383f', '#15181d', st('M36 48l20 17-20 17', 8) + st('M66 86h26', 8)),
     'sputnik-code': tile('#4a5b7c', '#2a3754', st('M46 44L26 64l20 20M82 44l20 20-20 20', 8) + st('M72 38L56 90', 8)),
     'sputnik-mission': tile('#f04a5c', '#b81530', star(64, 65, 42)),
     'sputnik-os': f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs>{grad("g","#ff5a68","#d0203a")}</defs>{star(64,68,60,"url(#g)")}</svg>',
     'sputnik-images': tile('#58b7f7', '#1c74df', '<circle cx="86" cy="46" r="9" fill="#fff"/><path d="M26 96l28-40 20 26 10-12 20 26z" fill="#fff" stroke="#fff" stroke-width="5" stroke-linejoin="round"/>'),
     'sputnik-music': tile('#ff5a6e', '#d31f42', NOTE),
     'sputnik-media': tile('#c65be0', '#7c2bb8', NOTE),
     'sputnik-videos': tile('#4f86f7', '#2a4fd8', '<path d="M50 40l38 24-38 24z" fill="#fff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/>'),
     'sputnik-settings': tile('#8d99ad', '#4a566b', gear(64, 64, 40, 31, 8, '#fff', 14)),
     'sputnik-downloads': tile('#3fc6c0', '#14808f', st('M64 34v38M46 58l18 18 18-18', 9) + st('M38 92h52', 9)),
     'sputnik-store': tile('#9a7dff', '#5636d8', '<path d="M38 52h52l5 44a5 5 0 0 1-5 5H38a5 5 0 0 1-5-5z" fill="#fff"/>' + st('M50 58V46a14 14 0 0 1 28 0v12', 6, '#ded4ff') + star(64, 79, 13, '#6c4be8')),
     'sputnik-editor': tile('#ffffff', '#d5deeb', '<path d="M38 91l4-18 38-38 14 14-38 38z" fill="#3a5078"/><path d="M80 35l6-6a5 5 0 0 1 7 0l7 7a5 5 0 0 1 0 7l-6 6z" fill="#e8435a"/><path d="M38 91l4-18 14 14z" fill="#f4c48a"/>'),
     'sputnik-archive': tile('#f7bd5b', '#dd8a27', '<rect x="56" y="10" width="16" height="50" fill="#fff" opacity=".55"/>' + ''.join(f'<rect x="{56 if k%2 else 64}" y="{14+k*8}" width="8" height="5" fill="#b86a14"/>' for k in range(5)) + '<rect x="51" y="58" width="26" height="34" rx="7" fill="#fff"/><rect x="59" y="73" width="10" height="12" rx="4" fill="#dd8a27"/>'),
     'sputnik-monitor': tile('#2d343e', '#14181e', st('M24 66h18l9-24 15 46 13-30 6 8h19', 7, '#35d6c3')),
     'sputnik-calculator': tile('#8b96a8', '#566275', '<rect x="36" y="32" width="56" height="18" rx="5" fill="#e6edf7"/>' + ''.join(f'<rect x="{36+20*i}" y="{58+15*j}" width="16" height="11" rx="4" fill="{"#f58a3c" if i==2 else "#e6edf7"}"/>' for i in range(3) for j in range(3))),
     'sputnik-calendar': tile('#ffffff', '#dfe5ee', '<path d="M8 44V37a29 29 0 0 1 29-29h54a29 29 0 0 1 29 29v7z" fill="#e33a50"/>' + ''.join(f'<rect x="{30+19*i}" y="{58+17*j}" width="11" height="10" rx="3" fill="{"#e33a50" if (i,j)==(2,1) else "#8794aa"}"/>' for i in range(4) for j in range(3))),
     'sputnik-documents': tile('#e4ebf5', '#b5c1d3', '<path d="M42 28h30l18 18v54H42z" fill="#fff"/><path d="M72 28l18 18H72z" fill="#93a5c0"/>' + st('M52 62h28M52 74h28M52 86h18', 5, '#8fa2bf')),
     'sputnik-constellations': tile('#5d55e6', '#2b1f87', st('M36 84L54 46l26 20 14-30', 4, '#b9b4ff') + '<circle cx="36" cy="84" r="8" fill="#fff"/><circle cx="54" cy="46" r="6" fill="#fff"/><circle cx="80" cy="66" r="9" fill="#fff"/><circle cx="94" cy="36" r="6" fill="#fff"/>'),
     'sputnik-reality': tile('#24b6a0', '#0c6670', '<rect x="30" y="36" width="44" height="44" rx="10" fill="none" stroke="#fff" stroke-width="7"/><rect x="54" y="52" width="44" height="44" rx="10" fill="#fff" opacity=".9"/>'),
     'sputnik-installer': tile('#f04a5c', '#8e1030', st('M64 30v40M48 56l16 16 16-16', 9) + '<rect x="34" y="84" width="60" height="16" rx="7" fill="#fff"/><circle cx="84" cy="92" r="3.6" fill="#d31f42"/>'),
     'sputnik-updater': tile('#3ccf8e', '#128055', st('M92 52A30 30 0 0 0 38 48M36 76a30 30 0 0 0 54 4', 8) + st('M38 30v18h18M90 98V80H72', 8)),
     'sputnik-clock': tile('#39425a', '#161b2b', '<circle cx="64" cy="64" r="37" fill="#f2f5fb"/>' + st('M64 43v22l15 9', 6, '#26304a') + '<circle cx="64" cy="64" r="4.5" fill="#f0304c"/>'),
     'sputnik-screenshot': tile('#ff9d5c', '#e0542a', st('M34 50V38h12M82 38h12v12M94 78v12H82M46 90H34V78', 8) + '<circle cx="64" cy="64" r="13" fill="#fff"/>'),
     'sputnik-notifications': tile('#ffb545', '#e07a12', '<path d="M64 32a21 21 0 0 1 21 21v15l7 12H36l7-12V53a21 21 0 0 1 21-21z" fill="#fff"/>' + st('M56 91a8.500 8.500 0 0 0 16 0', 7)),
     'sputnik-control': tile('#5f8bff', '#2c49c9', st('M34 48h60M34 80h60', 8, '#c6d5ff') + '<circle cx="78" cy="48" r="11" fill="#fff"/><circle cx="50" cy="80" r="11" fill="#fff"/>'),
     'sputnik-clipboard': tile('#59c7e8', '#1b7fb0', '<rect x="38" y="36" width="52" height="62" rx="9" fill="#fff"/><rect x="51" y="28" width="26" height="16" rx="6" fill="#15688f"/>' + st('M50 62h28M50 76h20', 5.5, '#4aa9cc')),
     'sputnik-welcome': tile('#3f8cff', '#1b3fb0', star(64, 60, 30) + st('M34 96c18 8 42 8 60 0', 6)),
    }
    def folder(glyph='', hue=None):
        back, f1, f2 = hue or ('#2f7fe0', '#86c8ff', '#3a86ea')
        shape = '<path d="M12 34a12 12 0 0 1 12-12h26a12 12 0 0 1 9 4l7 8h38a12 12 0 0 1 12 12v50H12z" '; front = '<rect x="10" y="44" width="108" height="64" rx="13" '
        if STYLE == 'minimal': return svg('', shape + f'fill="{mix(back, "#000000", .12)}"/>' + front + f'fill="{mix(f1, f2, .6)}"/>' + glyph)
        if STYLE == 'mono': return svg('', shape + 'fill="#3a4458"/>' + front + 'fill="#5b677f"/>' + glyph)
        if STYLE == 'neon':
            c = mix(f2, '#ffffff', .25)
            return svg('', shape + f'fill="#101627" stroke="{c}" stroke-width="3"/>' + front + f'fill="#141b2f" stroke="{c}" stroke-width="3"/><rect x="10" y="44" width="108" height="64" rx="13" fill="none" stroke="{c}" stroke-width="8" opacity=".18"/>' + recolour(glyph, lambda x: c))
        if STYLE == 'classic': return svg(grad("b","#3f93ea","#2a6fd0") + grad("f","#7cc0fb","#3f8fec"), shape + 'fill="url(#b)"/>' + front + 'fill="url(#f)"/><path d="M11 58v-1a13 13 0 0 1 13-13h80a13 13 0 0 1 13 13v1a13 13 0 0 0-13-12H24a13 13 0 0 0-13 12z" fill="#fff" opacity=".55"/>' + glyph)
        return svg(ugrad('b', [(0, mix(back, '#ffffff', .12), 1), (1, mix(back, '#06102a', .35), 1)], y1=22, y2=96) + ugrad('f', [(0, f1, 1), (.5, mix(f1, f2, .6), 1), (1, mix(f2, '#0a1230', .10), 1)], y1=44, y2=108) +
                   ugrad('r', [(0, '#ffffff', .95), (.3, '#ffffff', .18), (1, '#ffffff', .22)], y1=44, y2=108) + ugrad('s', [(0, '#ffffff', .34), (1, '#ffffff', .03)], y1=44, y2=80),
                   ''.join(f'<rect x="{10+i}" y="{47+i*1.6}" width="{108-2*i}" height="64" rx="13" fill="#020714" opacity=".13"/>' for i in (0, 1, 2)) + shape + 'fill="url(#b)"/>'
                   '<rect x="22" y="34" width="84" height="30" rx="6" fill="#ffffff" opacity=".82"/>' + front + 'fill="url(#f)"/><path d="M10 57a13 13 0 0 1 13-13h82a13 13 0 0 1 13 13v16c-30 8-78 8-108 0z" fill="url(#s)"/>'
                   f'<g opacity=".22" transform="translate(0 2.5)">{recolour(glyph, lambda x: "#06183a")}</g>{glyph}<rect x="11" y="45" width="106" height="62" rx="12" fill="none" stroke="url(#r)" stroke-width="2"/>')
    VIOLET, ROSE = ('#6a3fd0', '#c39bff', '#7c4ae0'), ('#b02c50', '#ff9aa8', '#e0455f')
    W = '#ffffff'
    def g(d, w=5.5): return st(d, w, W, 'opacity=".95"')
    places = {
     'folder': folder(), 'user-home': folder(g('M47 78l17-15 17 15M52 75v17h24V75')), 'user-desktop': folder(g('M46 64h36v22H46zM58 94h12')),
     'folder-documents': folder(g('M54 60h14l8 8v26H54zM60 76h10M60 85h10', 4.5)), 'folder-download': folder(g('M64 60v24M53 75l11 11 11-11M52 95h24')),
     'folder-music': folder(g('M57 88V64l18-4v24') + f'<circle cx="52.5" cy="88" r="5.5" fill="{W}"/><circle cx="70.5" cy="84" r="5.5" fill="{W}"/>', ROSE),
     'folder-pictures': folder(g('M46 92l14-20 10 13 5-6 8 13zM77 66h.1')), 'folder-videos': folder(f'<path d="M56 62l24 14-24 14z" fill="{W}" stroke="{W}" stroke-width="4" stroke-linejoin="round"/>', VIOLET),
     'folder-publicshare': folder(g('M52 90a12 12 0 0 1 24 0M64 70a6 6 0 1 1 0-.1')), 'folder-templates': folder(g('M48 62h32v30H48zM48 72h32M58 72v20', 4.5)),
     'folder-projects': folder(g('M54 66l-9 10 9 10M74 66l9 10-9 10')), 'folder-open': folder(), 'network-workgroup': folder(g('M64 62v12M50 92v-8h28v8M64 74v10')), 'inode-directory': folder(),
     'user-trash': '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs>' + grad('t','#dfe7f2','#9fb0c8') + '</defs><path d="M30 42h68l-7 66a9 9 0 0 1-9 8H46a9 9 0 0 1-9-8z" fill="url(#t)"/><rect x="22" y="28" width="84" height="14" rx="7" fill="#eef3fa"/><rect x="50" y="16" width="28" height="14" rx="6" fill="#b6c4d8"/>' + st('M52 58l3 40M64 58v40M76 58l-3 40', 5, '#7d8fab') + '</svg>',
    }
    places['user-trash-full'] = places['user-trash']
    drive = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs>' + grad('d','#f3f6fb','#b9c5d6') + '</defs><path d="M30 26h68l16 46H14z" fill="url(#d)"/><rect x="14" y="70" width="100" height="36" rx="10" fill="#dfe6f0"/><rect x="14" y="70" width="100" height="36" rx="10" fill="none" stroke="#fff" stroke-width="2"/><circle cx="96" cy="88" r="5.5" fill="#e8435a"/>' + st('M30 88h34', 5, '#8ea0bb') + '</svg>'
    devices = {'drive-harddisk': drive, 'drive-harddisk-system': drive, 'drive-removable-media': drive, 'drive-removable-media-usb': drive, 'media-flash': drive, 'computer': tile('#5b7bb0','#2c4270', '<rect x="30" y="36" width="68" height="44" rx="7" fill="#fff"/>' + st('M50 94h28M64 82v10', 7))}
    alias = {'sputnik-terminal': ['org.xfce.terminal', 'org.xfce.terminalemulator', 'terminal', 'foot', 'utilities-terminal', 'org.codeberg.dnkl.foot'], 'sputnik-editor': ['org.xfce.mousepad', 'accessories-text-editor', 'mousepad'],
     'sputnik-images': ['org.xfce.ristretto', 'ristretto', 'image-viewer'], 'sputnik-videos': ['mpv', 'multimedia-video-player'], 'sputnik-calculator': ['galculator', 'accessories-calculator'],
     'sputnik-archive': ['xarchiver', 'package-x-generic', 'application-x-archive'], 'sputnik-settings': ['preferences-system', 'preferences-desktop', 'org.xfce.settings.manager'], 'sputnik-os': ['sputnik', 'distributor-logo'],
     'sputnik-store': ['system-software-install'], 'sputnik-monitor': ['utilities-system-monitor'], 'sputnik-calendar': ['office-calendar', 'x-office-calendar'], 'sputnik-updater': ['system-software-update'], 'sputnik-clock': ['preferences-system-time', 'clock'], 'sputnik-screenshot': ['applets-screenshooter', 'Screenshot'], 'sputnik-notifications': ['preferences-system-notifications'], 'sputnik-clipboard': ['edit-paste-app']}
    places['go-home'] = places['user-home']
    places['document-open-recent'] = tile('#5aa9ff', '#2b62d9', '<circle cx="64" cy="64" r="32" fill="none" stroke="#fff" stroke-width="7"/>' + st('M64 46v19l13 9', 7))
    placealias = {'folder': ['folder-remote']}
    # the few signs without a tile (trash, drives): recoloured as a whole
    def loose(x):
        if STYLE == 'mono': return re.sub(r'#[0-9a-fA-F]{6}\b', lambda m: mix('#2b3344', '#c4cedf', lum(m[0])), x)
        if STYLE == 'neon': return re.sub(r'#[0-9a-fA-F]{6}\b', lambda m: '#0f1424' if lum(m[0]) > .6 else '#7fb2ff', x).replace('<path d="M30 42h68', '<path stroke="#7fb2ff" stroke-width="3" d="M30 42h68').replace('<rect x="22" y="28"', '<rect stroke="#7fb2ff" stroke-width="3" x="22" y="28"').replace('<path d="M30 26h68', '<path stroke="#7fb2ff" stroke-width="3" d="M30 26h68').replace('<rect x="14" y="70" width="100" height="36" rx="10" fill="none" stroke="#0f1424"', '<rect x="14" y="70" width="100" height="36" rx="10" fill="none" stroke="#7fb2ff"')
        return x
    for k in ('user-trash', 'user-trash-full'): places[k] = loose(places[k])
    for k in list(devices):
        if k != 'computer': devices[k] = loose(devices[k])
    made = []
    def put(cat, name, svg):
        made.append(f'{cat}/{name}')
        d = f'{OUT}/scalable/{cat}'; os.makedirs(d, exist_ok=True); open(f'{d}/{name}.svg', 'w', newline='\n').write(svg)
    for k, v in apps.items():
        for n in [k] + alias.get(k, []): put('apps', n, v)
    put('apps', 'org.xfce.thunar', folder()); put('apps', 'thunar', folder()); put('apps', 'system-file-manager', folder()); put('apps', 'Thunar', folder())
    for n in ('package-x-generic', 'application-x-archive', 'application-x-tar', 'application-zip', 'application-x-compressed-tar'): put('mimetypes', n, apps['sputnik-archive'])
    for k, v in places.items():
        for n in [k] + placealias.get(k, []): put('places', n, v)
    for k, v in devices.items(): put('devices', k, v)
    open(f'{OUT}/names', 'w', newline='\n').write('\n'.join(sorted(set(made))) + '\n')      # read by Apps.qml: switching the style needs no restart
    open(f'{OUT}/index.theme', 'w', newline='\n').write(f'[Icon Theme]\nName={NAME}\nComment=Sputnik OS icons\nInherits={INHERIT}\nDirectories=scalable/apps,scalable/places,scalable/devices,scalable/mimetypes\n\n' +
      '\n'.join(f'[scalable/{d}]\nSize=64\nMinSize=16\nMaxSize=512\nType=Scalable\nContext={c}\n' for d, c in (('apps','Applications'),('places','Places'),('devices','Devices'),('mimetypes','MimeTypes'))))

# one icon theme per style. "Sputnik" is Sputnik Glass: the name did not change, so saved settings keep working
BASE = sys.argv[1].rstrip('/')
for STYLE, NAME, INHERIT in (('glass', 'Sputnik', 'Adwaita,hicolor'), ('classic', 'Sputnik-Classic', 'Sputnik,Adwaita,hicolor'), ('minimal', 'Sputnik-Minimal', 'Sputnik,Adwaita,hicolor'), ('neon', 'Sputnik-Neon', 'Sputnik,Adwaita,hicolor'), ('mono', 'Sputnik-Mono', 'Sputnik,Adwaita,hicolor')):
    OUT = os.path.join(os.path.dirname(BASE), NAME) if NAME != 'Sputnik' else BASE
    draw()
