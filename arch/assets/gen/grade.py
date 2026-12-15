# Builds the other theme wallpapers from the two renders: colour grading, aurora, gradients. Pillow + numpy.
import sys, numpy as np
from PIL import Image, ImageFilter
src, out = sys.argv[1:3]; W, H = 2560, 1440
rng = np.random.default_rng(7)
def load(n): return np.asarray(Image.open(f'{src}/{n}.png').convert('RGB').resize((W, H), Image.LANCZOS)).astype(np.float32)/255
def save(a, n, q=88):
    a = np.clip(a + rng.normal(0, .0035, a.shape), 0, 1); Image.fromarray((a*255+.5).astype(np.uint8)).save(f'{out}/{n}.jpg', quality=q, optimize=True, progressive=True); print(n)
def lum(a): return (a @ np.array([.2126,.7152,.0722], np.float32))[..., None]
def gradmap(l, stops):
    xs = [s[0] for s in stops]; return np.concatenate([np.interp(l[..., 0], xs, [s[1][k]/255 for s in stops])[..., None] for k in range(3)], -1)
def mix(a, b, t): return a*(1-t) + b*t
def blur(a, r): return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float32)/255
lake = load('lunar-lake'); orbit = load('deep-orbit'); L = lum(lake)
red = np.clip((lake[..., 0:1] - np.maximum(lake[..., 1:2], lake[..., 2:3]))*4.0, 0, 1)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); u, v = xx/W, yy/H
save(lake, 'lunar-lake', 90)
save(mix(gradmap(L**.92, [(0,(14,16,20)),(.25,(70,78,90)),(.6,(160,168,180)),(1,(244,247,250))]), lake, .10) , 'frosted-silver')
g = gradmap(L, [(0,(14,3,8)),(.18,(74,12,28)),(.42,(176,44,46)),(.7,(246,138,92)),(1,(255,232,214))]); sky = np.clip((.62-v)/.62, 0, 1)[..., None]
save(mix(g, g*np.array([1.0,.72,.80]), sky), 'red-horizon')
g = gradmap(L**.80, [(0,(6,30,44)),(.25,(22,96,124)),(.6,(120,200,220)),(1,(250,254,255))]); save(mix(g, gradmap(L, [(0,(70,18,30)),(1,(255,170,170))]), red*.55), 'arctic-glass')
g = gradmap(L, [(0,(16,8,24)),(.2,(78,38,82)),(.45,(196,92,92)),(.72,(255,178,118)),(1,(255,243,220))]); save(mix(g, g*np.array([.72,.62,.95]), np.clip((.40-v)/.40,0,1)[..., None]), 'warm-dusk')
m = lake*.36; m = mix(m, m*np.array([.75,.9,1.25]), .8); save(m, 'midnight')
# aurora over the lake
a = lake*np.array([.55,.72,.78]); glow = np.zeros_like(lake); hz = .60
def curtain(x0, amp, freq, ph, w, col, top):
    c = x0 + amp*np.sin(freq*v*3.0+ph) + .03*np.sin(17*v+ph*3); d = np.abs(u-c)/w
    ray = .72 + .28*np.sin(u*180 + 5*np.sin(v*9+ph)); fade = np.clip((hz-v)/.10, 0, 1)*np.clip((v-top)/.22, 0, 1)
    return (np.exp(-d*d)*ray*fade)[..., None]*np.array(col)
for p in ((.20,.10,2.2,.4,.11,(.10,.95,.58),-.05),(.46,.08,2.8,1.9,.09,(.12,.85,.72),.02),(.34,.12,1.7,3.0,.16,(.06,.55,.45),-.1),(.78,.09,2.4,4.2,.10,(.36,.30,.95),0)): glow += curtain(*p)
moon = (L > .42)*(v < .46)[..., None]; hillmask = np.clip(blur(np.repeat((v > .43)[..., None]*(np.abs(L-.2) < 9), 3, -1).astype(np.float32), 3), 0, 1)
b = blur(glow, 10); refl = b[::-1][:, :]; sh = int(H*(1-2*(1-.645))); r2 = np.zeros_like(b); yl = int(H*.645); r2[yl:] = b[yl-(H-yl):yl][::-1]
save(1-(1-a)*(1-np.clip(b*.75*(1-.7*moon), 0, 1))*(1-np.clip(r2*.34, 0, 1)), 'aurora')
save(orbit, 'deep-orbit', 90)
# card image: crop of the satellite
Image.fromarray((orbit*255).astype(np.uint8)).crop((300, 120, 300+1980, 120+1013)).resize((1080, 553), Image.LANCZOS).save(f'{out}/card-orbit.jpg', quality=90)
# minimal dark: a quiet gradient with orbit lines
d = np.hypot(u-.5, (v-.46)*H/W); base = gradmap((np.exp(-(d*2.6)**2))[..., None], [(0,(9,10,12)),(1,(34,37,44))])
for rad, st in ((.16,.05),(.235,.036),(.33,.026),(.45,.018)): base += (np.exp(-((d-rad)/.0009)**2)*st)[..., None]
save(base, 'minimal-dark')
g = gradmap(L**.62, [(0,(150,172,206)),(.35,(196,212,236)),(.7,(230,238,249)),(1,(255,255,255))]); save(mix(g, gradmap(L, [(0,(222,120,130)),(1,(255,220,222))]), red*.5), 'light-glass')
