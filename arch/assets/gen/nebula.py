# Original Sputnik wallpapers made of noise and light: nebulae and silk. nebula.py <out dir> [name ...]   (numpy, Pillow)
import sys, numpy as np
from PIL import Image
OUT = sys.argv[1]; ONLY = sys.argv[2:]; W, H = 2560, 1440
def wanted(name): return not ONLY or name in ONLY
def fbm(rng, octaves=7, base=3, gain=.55, w=W, h=H):
    a, amp, tot = np.zeros((h, w)), 1.0, 0.0
    for o in range(octaves):
        n = base * 2**o; g = rng.random((int(n*h/w)+3, n+3)).astype('f4')
        im = Image.fromarray(g).resize((w, h), Image.BICUBIC); a += amp*np.asarray(im); tot += amp; amp *= gain
    return a/tot
def norm(a, lo=1, hi=99.5): p, q = np.percentile(a, (lo, hi)); return np.clip((a-p)/(q-p), 0, 1)
def warp(a, dx, dy, k):
    y, x = np.mgrid[0:H, 0:W]; return a[np.clip(y+(dy-.5)*k, 0, H-1).astype(int), np.clip(x+(dx-.5)*k, 0, W-1).astype(int)]
def blur(a, r):
    f = np.exp(-2*(np.pi*r)**2*(np.fft.fftfreq(H)[:, None]**2 + np.fft.rfftfreq(W)[None]**2)); return np.fft.irfft2(np.fft.rfft2(a)*f, (H, W))
def stars(rng, n, big):
    s = np.zeros((H, W), 'f4'); y, x = rng.integers(0, H, n), rng.integers(0, W, n); s[y, x] = rng.random(n)**5
    out = s*1.0
    b = np.zeros_like(s); y, x = rng.integers(0, H, big), rng.integers(0, W, big); b[y, x] = rng.random(big)*.8+.2
    for r, k in ((1.2, 5), (3, 10), (11, 30)): out += blur(b, r)*k*(1 if r < 5 else .5)
    return np.clip(out, 0, 1)
def save(name, rgb):
    rng = np.random.default_rng(1); rgb = np.clip(rgb + (rng.random((H, W, 1))-.5)/170, 0, 1)      # dither: no bands in the dark
    Image.fromarray((rgb*255).astype('u1')).save(f'{OUT}/{name}.jpg', quality=88, progressive=True, subsampling=0)
def C(h): return np.array([int(h[i:i+2], 16)/255 for i in (1, 3, 5)])
def nebula(name, seed, deep, mid, hot, core):
    if not wanted(name): return
    rng = np.random.default_rng(seed); y, x = np.mgrid[0:H, 0:W]; u, v = x/W, y/H
    a = warp(fbm(rng), fbm(rng, 4), fbm(rng, 4), 620); c = warp(fbm(rng, 8, 4), fbm(rng, 4), fbm(rng, 4), 420)
    d = np.abs((v-.5) + (u-.5)*.42 - .06*np.sin(u*5)); band = np.exp(-(d/.23)**2)
    gas = norm(a)*band; fil = np.clip(1-np.abs(norm(c)-.5)*3.4, 0, 1)**2*band
    glow = np.exp(-(((u-.60)/.20)**2+((v-.45)/.24)**2))
    i = (gas**1.5)[..., None]; f = (fil*gas)[..., None]; g = (glow*norm(a)**1.2)[..., None]
    rgb = C(deep)*(.45+.55*(1-v))[..., None] + C(mid)*i*.95 + C(hot)*f*.75 + C(core)*g**1.4*.95
    dust = norm(fbm(rng, 7, 5))**2*band; rgb *= (1-.55*dust*(1-glow))[..., None]
    save(name, rgb + stars(rng, 5200, 120)[..., None]*C('#e9e6ff')*(1-.6*i))
def silk(name, seed, lo, hi, light):
    if not wanted(name): return
    rng = np.random.default_rng(seed); y, x = np.mgrid[0:H, 0:W]; u, v = x/W, y/H; rgb = np.ones((H, W, 3))*C(lo)*(.55+.45*(1-v))[..., None]
    for k in range(9):
        p = rng.random(6); c = .18+.085*k + .13*np.sin(u*(2.2+2*p[0])+p[1]*6) + .06*np.sin(u*(5+3*p[2])+p[3]*6); d = v-c
        edge = np.exp(-np.clip(d, 0, None)/(.10+.09*p[4]))*(d > 0); rim = np.exp(-(d/.0035)**2)*(.25+.75*np.sin(u*3.1416+p[5])**2)
        t = (k/8); rgb = rgb*(1-.34*edge[..., None]) + (C(lo)*(1-t)+C(hi)*t)*edge[..., None]*.46 + C(light)*rim[..., None]*.34
    save(name, rgb)
def paper(name, seed, base, shade, light):       # the silk for light themes: soft folds, no dark places
    if not wanted(name): return
    rng = np.random.default_rng(seed); y, x = np.mgrid[0:H, 0:W]; u, v = x/W, y/H; rgb = np.ones((H, W, 3))*C(base)
    for k in range(8):
        p = rng.random(6); c = .12+.10*k + .12*np.sin(u*(2+2*p[0])+p[1]*6) + .05*np.sin(u*(4+3*p[2])+p[3]*6); d = v-c
        edge = (np.exp(-np.clip(d, 0, None)/(.09+.10*p[4]))*(d > 0))[..., None]; rim = (np.exp(-(d/.003)**2)*(.3+.7*np.sin(u*3.1416+p[5])**2))[..., None]
        rgb = rgb*(1-.42*edge) + C(shade)*.42*edge; rgb = rgb*(1-.55*rim) + C(light)*.55*rim
    save(name, rgb)
nebula('cosmic-purple', 11, '#0b0620', '#5a2bb0', '#b065ff', '#ff9af0')
nebula('ember-nebula', 23, '#0d0409', '#8a1730', '#ff5a4a', '#ffc08a')
silk('ocean-silk', 5, '#04162e', '#1380d8', '#9fe6ff')
silk('crimson-silk', 8, '#16040a', '#c2203c', '#ffb0a8')
nebula('emerald-nebula', 31, '#03120d', '#0f7a55', '#45f0a8', '#d8ffb0')
nebula('neon-pulse', 47, '#0a0418', '#1a4fd0', '#ff3fc0', '#7af4ff')
nebula('mars-dust', 52, '#120703', '#9a4316', '#ff9a4a', '#ffe0a8')
nebula('rose-galaxy', 64, '#12060f', '#a02a6c', '#ff7fb8', '#ffe3ee')
silk('solar-gold', 14, '#170d02', '#c98a12', '#ffe9a8')
silk('forest-night', 19, '#04120a', '#2f7d46', '#c8f5c0')
silk('royal-sapphire', 26, '#050a2a', '#3046e0', '#b9c6ff')
silk('nordic', 33, '#1b222d', '#5e7f9c', '#dcebf5')
silk('coffee', 38, '#140c07', '#8a5a36', '#f3d9bd')
paper('sakura', 41, '#fdeef3', '#f4b8cd', '#ffffff')
paper('mint-light', 45, '#e9f8f2', '#a5dcc8', '#ffffff')
paper('desert-light', 49, '#fbf3e6', '#e6c79c', '#ffffff')
if not wanted('amoled-black'): sys.exit()
# AMOLED: true black (those pixels are off), one thin planet edge and a few stars
rng = np.random.default_rng(3); y, x = np.mgrid[0:H, 0:W]; r = np.hypot(x-W*.5, y-H*2.02); d = r-H*1.22; lit = np.exp(-((x/W-.5)/.24)**2)
rgb = (np.exp(-(d/2.4)**2)*lit)[..., None]*C('#ff5a6e') + (np.exp(-np.clip(d, 0, None)/60)*(d > 0)*lit*.22)[..., None]*C('#ff2c4c'); s = stars(rng, 700, 26); s[s < .05] = 0; s[y > H*.78] = 0
Image.fromarray((np.clip(rgb + s[..., None]*.8, 0, 1)*255).astype('u1')).save(f'{OUT}/amoled-black.jpg', quality=92, progressive=True, subsampling=0)
