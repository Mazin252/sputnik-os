# Boot-time pictures: Plymouth subtitle and the BIOS menu background. Needs Pillow and Inter.
import sys, glob
from PIL import Image, ImageDraw, ImageFont, ImageFilter
root = sys.argv[1]
F = [f for f in glob.glob('/usr/share/fonts/**/*.ttf', recursive=True) if 'InterVariable.ttf' in f or f.endswith('Inter.ttf')][0]
def font(sz, w):
    f = ImageFont.truetype(F, sz)
    try: f.set_variation_by_axes([min(32, max(14, sz)), w])
    except Exception: pass
    return f
def text(t, f, track, col):
    w = sum(f.getlength(c) + track for c in t) - track
    im = Image.new('RGBA', (int(w)+4, int(f.size*1.5)), (0,0,0,0)); d = ImageDraw.Draw(im); x = 2
    for c in t: d.text((x, f.size*.12), c, font=f, fill=col); x += f.getlength(c) + track
    return im
# BIOS menu
W, H = 1024, 768
bg = Image.open(root+'/plymouth/sputnik/background.png').convert('RGB').resize((W, H))
star = Image.open(root+'/plymouth/sputnik/star.png').convert('RGBA'); s = 190; star = star.resize((s, int(star.height*s/star.width)), Image.LANCZOS)
glow = Image.new('RGBA', (W, H), (0,0,0,0)); ImageDraw.Draw(glow).ellipse((W/2-170, 70, W/2+170, 410), fill=(216,48,74,60)); bg.paste(glow.filter(ImageFilter.GaussianBlur(60)), (0,0), glow.filter(ImageFilter.GaussianBlur(60)))
bg.paste(star, (W//2-s//2, 130), star)
t = text('SPUTNIK', font(46, 650), 12, (240,246,255,255)); bg.paste(t, (W//2-t.width//2, 350), t)
t = text('ZERO GRAVITY', font(16, 500), 6, (150,168,200,255)); bg.paste(t, (W//2-t.width//2, 412), t)
bg.save(root+'/boot/syslinux-splash.png')
# GRUB background of installed systems
W, H = 1920, 1080
bg = Image.open(root+'/plymouth/sputnik/background.png').convert('RGB').resize((W, H))
star = Image.open(root+'/plymouth/sputnik/star.png').convert('RGBA'); s = 170; star = star.resize((s, int(star.height*s/star.width)), Image.LANCZOS)
bg.paste(star, (W//2-s//2, 200), star)
t = text('SPUTNIK', font(52, 650), 15, (240,246,255,255)); bg.paste(t, (W//2-t.width//2, 420), t)
bg.save(root+'/boot/grub-background.png')
