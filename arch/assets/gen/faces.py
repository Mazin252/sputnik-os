# Built-in profile pictures: a symbol of Material Symbols Rounded (Apache-2.0) on a soft gradient.  faces.py <font.ttf> <out dir>
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from fontTools.ttLib import TTFont
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
f = TTFont(src); rev = {}
for cp, g in f.getBestCmap().items(): rev.setdefault(g, cp)
code = {}
for lk in f['GSUB'].table.LookupList.Lookup:
    for s in lk.SubTable:
        s = getattr(s, 'ExtSubTable', s)
        for first, ligs in getattr(s, 'ligatures', {}).items():
            for l in ligs:
                if l.LigGlyph in rev: code[''.join(chr(rev[g]) for g in [first] + l.Component if g in rev).lower()] = rev[l.LigGlyph]
faces = [('pets', '#ff9a5a', '#e2436b'), ('local_florist', '#ff7eb3', '#8e44ec'), ('sports_soccer', '#43d67c', '#0f8a86'), ('sports_esports', '#7b7dff', '#3b2fb8'),
         ('music_note', '#ffc84a', '#f0673a'), ('palette', '#4fc3ff', '#4a5be8'), ('photo_camera', '#8fa3b8', '#3e4c61'), ('eco', '#b6e04e', '#2f9e5b'),
         ('local_cafe', '#d9a066', '#7a4a2b'), ('menu_book', '#59d8d0', '#1f6fb0'), ('directions_bike', '#ff6f6f', '#b3264f'), ('bolt', '#ffe066', '#f39a1f')]
S = 1024
for n, a, b in faces:
    a, b = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (a, b)]
    g = Image.linear_gradient('L').resize((S * 2, S * 2)).rotate(35).crop((S // 2, S // 2, S // 2 + S, S // 2 + S))
    im = Image.composite(Image.new('RGB', (S, S), b), Image.new('RGB', (S, S), a), g)
    font = ImageFont.truetype(src, 560)
    try: font.set_variation_by_axes([{'FILL': 1, 'wght': 500, 'GRAD': 0, 'opsz': 48}.get(ax.axisTag, ax.defaultValue) for ax in f['fvar'].axes])
    except Exception as e: print('variation', e)
    m = Image.new('L', (S, S)); ImageDraw.Draw(m).text((S / 2, S / 2), chr(code[n]), font=font, fill=255, anchor='mm')
    sh = Image.new('L', (S, S)); sh.paste(m, (0, 22)); sh = sh.filter(ImageFilter.GaussianBlur(26)).point(lambda v: v * 0.35)
    im.paste((20, 14, 40), (0, 0), sh); im.paste((255, 255, 255), (0, 0), m)
    im.resize((512, 512), Image.LANCZOS).save(os.path.join(out, n.replace('_', '-') + '.png'), optimize=True)
print(len(faces), 'faces')
