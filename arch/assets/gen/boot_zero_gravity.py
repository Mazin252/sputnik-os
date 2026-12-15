#!/usr/bin/env python3
"""Draws the Zero Gravity boot splash sprites (1080p; the Plymouth script scales them).  boot_zero_gravity.py <arch/assets dir>"""
import math, sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
A = sys.argv[1]; O = A + '/plymouth/sputnik/'
inter = next(p for p in sorted(glob.glob('/usr/share/fonts/**/Inter*.tt[fc]', recursive=True)) if 'Italic' not in p)
SS = 4
def font(px, w):
    f = ImageFont.truetype(inter, px)
    try: f.set_variation_by_axes([min(32, px / SS), w])
    except Exception:
        try: f.set_variation_by_axes([w])
        except Exception: pass
    return f
def text(s, px, w, space, top, bottom, name):
    f = font(px * SS, w); ws = [f.getlength(c) for c in s]
    W = int(sum(ws) + space * SS * (len(s) - 1)) + 8 * SS; H = int(px * 1.5) * SS
    m = Image.new('L', (W, H)); d = ImageDraw.Draw(m); x = 4 * SS
    for c, cw in zip(s, ws): d.text((x, H * 0.5), c, 255, font=f, anchor='lm'); x += cw + space * SS
    m = m.resize((W // SS, H // SS), Image.LANCZOS); a = np.array(m)
    g = np.linspace(0, 1, a.shape[0])[:, None]
    rgb = np.array(top) * (1 - g[..., None]) + np.array(bottom) * g[..., None]
    out = np.zeros((*a.shape, 4), np.uint8); out[..., :3] = np.broadcast_to(rgb, (*a.shape, 3)); out[..., 3] = a
    Image.fromarray(out).save(O + name)
def star(n, r):                                       # faceted star, as in the reference
    c = n / 2; P = [(c + (r if k % 2 == 0 else r * .40) * math.cos(-math.pi / 2 + k * math.pi / 5), c + (r if k % 2 == 0 else r * .40) * math.sin(-math.pi / 2 + k * math.pi / 5)) for k in range(10)]
    im = Image.new('RGBA', (n, n)); d = ImageDraw.Draw(im)
    for k in range(10):
        a, b = P[k], P[(k + 1) % 10]; mx, my = (a[0] + b[0]) / 2 - c, (a[1] + b[1]) / 2 - c
        shade = .78 + .22 * ((k % 2) * 1.0) - .16 * (my / r) + .10 * (-mx / r)
        col = np.clip(np.array([255, 52, 89]) * shade, 0, 255).astype(int)
        d.polygon([(c, c), a, b], fill=(*col, 255))
    return im
s = star(220 * SS, 104 * SS).resize((220, 220), Image.LANCZOS); s.save(O + 'star.png')
# glow: smooth radial light, stored small and scaled up by the script
n = 300; y, x = np.mgrid[0:n, 0:n]; d = np.hypot(x - n / 2, y - n / 2) / (n / 2); a = np.clip(1 - d, 0, 1) ** 2.4 * 150
g = np.zeros((n, n, 4), np.uint8); g[..., 0] = 255; g[..., 1] = 40; g[..., 2] = 78; g[..., 3] = a; Image.fromarray(g).save(O + 'halo.png')
# three orbits: thin ellipses seen at an angle; brighter on one side
def orbit(name, rx, ry, tilt, w, col):
    S = 3; R = int(max(rx, ry) + 8); im = np.zeros((2 * R, 2 * R, 4), np.uint8); L = Image.new('L', (2 * R * S, 2 * R * S)); dr = ImageDraw.Draw(L); pts = []
    for k in range(721):
        t = k * math.pi / 360; px, py = rx * math.cos(t), ry * math.sin(t); pts.append(((R + px * math.cos(tilt) - py * math.sin(tilt)) * S, (R + px * math.sin(tilt) + py * math.cos(tilt)) * S))
    for k in range(720):
        al = int(70 + 130 * (0.5 + 0.5 * math.sin(k * math.pi / 360 + 0.6)) ** 2); dr.line([pts[k], pts[k + 1]], fill=al, width=int(w * S))
    m = np.array(L.resize((2 * R, 2 * R), Image.LANCZOS)); im[..., :3] = col; im[..., 3] = m; Image.fromarray(im).save(O + name)
orbit('ring1.png', 236, 92, -0.38, 1.6, (90, 160, 255))
orbit('ring2.png', 290, 132, 0.30, 1.3, (70, 135, 240))
orbit('ring3.png', 344, 344, 0, 1.0, (46, 96, 190))
n = 46; y, x = np.mgrid[0:n, 0:n]; d = np.hypot(x - n / 2 + .5, y - n / 2 + .5) / (n / 2); g = np.zeros((n, n, 4), np.uint8); g[..., :3] = (190, 220, 255); g[..., 3] = np.clip(np.clip(1 - d, 0, 1) ** 3 * 255 + (d < .16) * 255, 0, 255); Image.fromarray(g).save(O + 'spark.png')
text('SPUTNIK OS', 58, 520, 13, (252, 253, 255), (196, 214, 245), 'wordmark.png')
text('ZERO GRAVITY', 21, 440, 11, (186, 206, 236), (150, 178, 220), 'subtitle.png')
for f, t in (('status_shutdown', 'Shutting down'), ('status_reboot', 'Restarting')): text(t, 19, 450, 0.4, (185, 203, 230), (185, 203, 230), f + '.png')
# loading line: a faint track and a soft blue light that travels along it (indeterminate: it promises no percentage)
def bar(name, w, h, f):
    S = 4; L = Image.new('L', (w * S, h * S)); ImageDraw.Draw(L).rounded_rectangle([0, 0, w * S - 1, h * S - 1], h * S / 2, fill=255); m = np.array(L.resize((w, h), Image.LANCZOS)).astype(float); xs = np.linspace(0, 1, w)[None, :]
    col, al = f(xs); im = np.zeros((h, w, 4), np.uint8); im[..., :3] = col; im[..., 3] = m * al; Image.fromarray(im).save(O + name)
bar('track.png', 300, 4, lambda x: ((120, 160, 220), 0.20 * np.ones_like(x)))
bar('fill.png', 96, 4, lambda x: ((110, 180, 255), np.sin(np.pi * x) ** 1.2))
w = Image.open(A + '/wallpapers/lunar-lake.jpg').convert('RGB').resize((1280, 720), Image.LANCZOS)
arr = np.array(w).astype(float); yy, xx = np.mgrid[0:720, 0:1280]; v = np.clip(1.05 - 0.75 * (((xx / 1280 - .5) / .62) ** 2 + ((yy / 720 - .5) / .62) ** 2), .12, 1)[..., None]
Image.fromarray((arr * v * .50).astype(np.uint8)).quantize(192, dither=Image.Dither.FLOYDSTEINBERG).save(O + 'background.png', optimize=True)
