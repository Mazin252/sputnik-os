# Original Sputnik wallpaper "Lunar Lake". Run: blender -b -P lunar_lake.py -- <out.png> <width> <height> <samples>
import bpy, sys, math, random
import numpy as np
from mathutils import Vector
out, W, H, S = sys.argv[sys.argv.index('--')+1:][:4]; W, H, S = int(W), int(H), int(S)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
rng = np.random.default_rng(1957); random.seed(1957)

# ---------- noise ----------
def vnoise(x, y, seed):
    xi, yi = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    xf, yf = x - xi, y - yi
    u, v = xf*xf*xf*(xf*(xf*6-15)+10), yf*yf*yf*(yf*(yf*6-15)+10)
    def g(ix, iy):
        h = (ix*374761393 + iy*668265263 + seed*982451653) & 0x7fffffff
        h = ((h ^ (h >> 13))*1274126177) & 0x7fffffff
        a = (h ^ (h >> 16)) / 0x7fffffff * 2*np.pi
        return np.cos(a), np.sin(a)
    def d(ox, oy):
        gx, gy = g(xi+ox, yi+oy); return gx*(xf-ox) + gy*(yf-oy)
    n0 = d(0,0) + u*(d(1,0)-d(0,0)); n1 = d(0,1) + u*(d(1,1)-d(0,1))
    return (n0 + v*(n1-n0))*1.5
def ridged(x, y, oct=9, seed=0):
    f, a, s, prev = 1.0, 1.0, np.zeros_like(x), np.ones_like(x)
    for o in range(oct):
        n = 1 - np.abs(vnoise(x*f, y*f, seed+o)); n = n*n
        s += n*a*prev; prev = np.clip(n*1.15, 0, 1); f *= 2.03; a *= 0.5
    return s

def grid(name, x0, x1, y0, y1, nx, ny, fn):
    xs, ys = np.linspace(x0, x1, nx), np.linspace(y0, y1, ny)
    X, Y = np.meshgrid(xs, ys); Z = fn(X, Y)
    v = np.stack([X, Y, Z], -1).reshape(-1, 3)
    i = np.arange((ny-1)*nx).reshape(ny-1, nx)[:, :-1].ravel()
    f = np.stack([i, i+1, i+nx+1, i+nx], -1)
    m = bpy.data.meshes.new(name); m.from_pydata(v.tolist(), [], f.tolist())
    m.polygons.foreach_set('use_smooth', np.ones(len(f), dtype=bool))
    o = bpy.data.objects.new(name, m); sc.collection.objects.link(o); return o

# ---------- materials ----------
def mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear(); return m, nt, (lambda t, **k: mk(nt, t, **k))
def mk(nt, t, **k):
    n = nt.nodes.new(t)
    for a, b in k.items():
        if a == 'inp':
            for i, val in b.items(): n.inputs[i].default_value = val
        else: setattr(n, a, b)
    return n
HAZE = (0.030, 0.085, 0.22, 1)
def with_haze(nt, shader, near, far, amount):
    cam = mk(nt, 'ShaderNodeCameraData'); mr = mk(nt, 'ShaderNodeMapRange')
    mr.inputs[1].default_value = near; mr.inputs[2].default_value = far; mr.inputs[4].default_value = amount
    em = mk(nt, 'ShaderNodeEmission', inp={0: HAZE, 1: 1.0}); mix = mk(nt, 'ShaderNodeMixShader'); o = mk(nt, 'ShaderNodeOutputMaterial')
    nt.links.new(cam.outputs['View Distance'], mr.inputs[0]); nt.links.new(mr.outputs[0], mix.inputs[0])
    nt.links.new(shader.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], o.inputs[0])

def mountain_mat(near, far, amount):
    m, nt, n = mat('mountain')
    geo = n('ShaderNodeNewGeometry'); sep = n('ShaderNodeSeparateXYZ'); nt.links.new(geo.outputs['Normal'], sep.inputs[0])
    tc = n('ShaderNodeTexCoord'); noise = n('ShaderNodeTexNoise', inp={'Scale': 0.05, 'Detail': 10, 'Roughness': .65}); nt.links.new(tc.outputs['Object'], noise.inputs['Vector'])
    add = n('ShaderNodeMath', operation='MULTIPLY_ADD'); add.inputs[1].default_value = .42; nt.links.new(noise.outputs[0], add.inputs[0])
    ps = n('ShaderNodeSeparateXYZ'); nt.links.new(geo.outputs['Position'], ps.inputs[0]); hh = n('ShaderNodeMapRange'); hh.inputs[1].default_value = 2; hh.inputs[2].default_value = 85; hh.inputs[3].default_value = -.15; hh.inputs[4].default_value = .20; nt.links.new(ps.outputs[2], hh.inputs[0])
    a3 = n('ShaderNodeMath', operation='ADD'); nt.links.new(sep.outputs[2], a3.inputs[0]); nt.links.new(hh.outputs[0], a3.inputs[1]); nt.links.new(a3.outputs[0], add.inputs[2])
    ramp = n('ShaderNodeValToRGB'); ramp.color_ramp.elements[0].position = .73; ramp.color_ramp.elements[0].color = (.012,.016,.026,1); ramp.color_ramp.elements[1].position = .90; ramp.color_ramp.elements[1].color = (.58,.68,.84,1)
    nt.links.new(add.outputs[0], ramp.inputs[0])
    bump = n('ShaderNodeBump', inp={'Strength': .55, 'Distance': 2.5}); fn = n('ShaderNodeTexNoise', inp={'Scale': .25, 'Detail': 12, 'Roughness': .7}); nt.links.new(tc.outputs['Object'], fn.inputs['Vector']); nt.links.new(fn.outputs[0], bump.inputs['Height'])
    b = n('ShaderNodeBsdfPrincipled', inp={'Roughness': .75}); nt.links.new(ramp.outputs[0], b.inputs['Base Color']); nt.links.new(bump.outputs[0], b.inputs['Normal'])
    with_haze(nt, b, near, far, amount); return m

# ---------- terrain ----------
def range_far(X, Y):
    z = ridged(X*.0038+3.1, Y*.0046, 10, 7)
    env = np.exp(-((Y-620)/170)**2)
    peak = .60 + .34*np.exp(-((X-120)/150)**2) + .34*np.exp(-((X+255)/150)**2) - .22*np.exp(-((X+40)/90)**2)
    return (z**1.12*80*peak*env) - 15
def range_near(X, Y):
    z = ridged(X*.0085+9.7, Y*.0085+2, 9, 21)
    env = np.exp(-((Y-330)/75)**2)
    side = .16 + .72*np.exp(-((X+250)/95)**2) + .80*np.exp(-((X-165)/85)**2)
    return z**1.2*34*side*env - 6
fa = grid('far', -760, 760, 380, 900, 1500, 520, range_far); fa.data.materials.append(mountain_mat(350, 900, .62))
ne = grid('near', -420, 420, 190, 470, 1400, 460, range_near); ne.data.materials.append(mountain_mat(180, 520, .30))

# ---------- water ----------
bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 450, 0)); w = bpy.context.object; w.scale = (2400, 1300, 1)
m, nt, n = mat('water')
tc = n('ShaderNodeTexCoord'); mp = n('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (.10, .55, 1); geo = n('ShaderNodeNewGeometry'); nt.links.new(geo.outputs['Position'], mp.inputs[0])
no = n('ShaderNodeTexNoise', inp={'Scale': 1.1, 'Detail': 5, 'Roughness': .55}); nt.links.new(mp.outputs[0], no.inputs['Vector'])
bp = n('ShaderNodeBump', inp={'Strength': .10, 'Distance': .25}); nt.links.new(no.outputs[0], bp.inputs['Height'])
b = n('ShaderNodeBsdfPrincipled', inp={'Base Color': (.002,.008,.024,1), 'Roughness': .045, 'IOR': 1.45}); nt.links.new(bp.outputs[0], b.inputs['Normal'])
g = n('ShaderNodeBsdfGlossy', inp={0: (.46,.58,.82,1), 'Roughness': .06}); nt.links.new(bp.outputs[0], g.inputs['Normal'])
mix = n('ShaderNodeMixShader', inp={0: .55}); o = n('ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0], mix.inputs[1]); nt.links.new(g.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], o.inputs[0])
w.data.materials.append(m)

# ---------- moon (self-lit so its phase is art-directed) ----------
bpy.ops.mesh.primitive_uv_sphere_add(segments=256, ring_count=128, radius=1); moon = bpy.context.object; bpy.ops.object.shade_smooth()
D = 2600; moon.location = (D*.275, D, D*.278 + 2); moon.scale = (D*.148,)*3; moon.rotation_euler = (.5, .2, 1.1)
m, nt, n = mat('moon')
tc = n('ShaderNodeTexCoord')
mare = n('ShaderNodeTexNoise', inp={'Scale': 1.5, 'Detail': 9, 'Roughness': .62, 'Distortion': .45}); nt.links.new(tc.outputs['Object'], mare.inputs['Vector'])
rm = n('ShaderNodeValToRGB'); e = rm.color_ramp.elements; e[0].position=.40; e[0].color=(.17,.24,.36,1); e[1].position=.60; e[1].color=(.52,.66,.90,1); nt.links.new(mare.outputs[0], rm.inputs[0])
heights = None
for sc_, dist in ((5, .9), (12, .6), (27, .4)):
    vo = n('ShaderNodeTexVoronoi', inp={'Scale': sc_, 'Randomness': 1.0}); nt.links.new(tc.outputs['Object'], vo.inputs['Vector'])
    r = n('ShaderNodeValToRGB'); r.color_ramp.interpolation='EASE'; el=r.color_ramp.elements; el[0].position=0; el[0].color=(.25,)*3+(1,); el[1].position=.46; el[1].color=(.5,)*3+(1,)
    a = el.new(.20); a.color=(.28,)*3+(1,); c = el.new(.29); c.color=(.74,)*3+(1,)
    nt.links.new(vo.outputs['Distance'], r.inputs[0])
    mu = n('ShaderNodeMath', operation='MULTIPLY'); mu.inputs[1].default_value = dist; nt.links.new(r.outputs[0], mu.inputs[0])
    if heights is None: heights = mu
    else:
        ad = n('ShaderNodeMath', operation='ADD'); nt.links.new(heights.outputs[0], ad.inputs[0]); nt.links.new(mu.outputs[0], ad.inputs[1]); heights = ad
bp = n('ShaderNodeBump', inp={'Strength': .34, 'Distance': 14.0}); nt.links.new(heights.outputs[0], bp.inputs['Height'])
dot = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L = Vector((-.58, -.60, .55)).normalized(); dot.inputs[1].default_value = L; nt.links.new(bp.outputs[0], dot.inputs[0])
lit = n('ShaderNodeMapRange'); lit.inputs[1].default_value=-.12; lit.inputs[2].default_value=.95; lit.inputs[3].default_value=.035; lit.inputs[4].default_value=1.0; nt.links.new(dot.outputs['Value'], lit.inputs[0])
mul = n('ShaderNodeMix', data_type='RGBA', blend_type='MULTIPLY'); mul.inputs[0].default_value=1; nt.links.new(rm.outputs[0], mul.inputs[6]); nt.links.new(lit.outputs[0], mul.inputs[7])
em = n('ShaderNodeEmission', inp={1: 1.05}); nt.links.new(mul.outputs[2], em.inputs[0]); o = n('ShaderNodeOutputMaterial'); nt.links.new(em.outputs[0], o.inputs[0])
moon.data.materials.append(m)

# ---------- sky ----------
wld = bpy.data.worlds.new('w'); sc.world = wld; wld.use_nodes = True; nt = wld.node_tree; nt.nodes.clear(); n = lambda t, **k: mk(nt, t, **k)
tc = n('ShaderNodeTexCoord'); sep = n('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'], sep.inputs[0])
r = n('ShaderNodeValToRGB'); el = r.color_ramp.elements; el[0].position=0; el[0].color=(.050,.125,.33,1); el[1].position=.36; el[1].color=(.0030,.008,.032,1)
x = el.new(.06); x.color=(.032,.092,.26,1); x = el.new(.18); x.color=(.015,.048,.155,1); x = el.new(.28); x.color=(.0062,.019,.070,1)
nt.links.new(sep.outputs[2], r.inputs[0])
vo = n('ShaderNodeTexVoronoi', inp={'Scale': 230.0}); nt.links.new(tc.outputs['Generated'], vo.inputs['Vector'])
sr = n('ShaderNodeValToRGB'); sr.color_ramp.elements[0].color=(1,1,1,1); sr.color_ramp.elements[1].position=.09; sr.color_ramp.elements[1].color=(0,0,0,1); nt.links.new(vo.outputs['Distance'], sr.inputs[0])
wn = n('ShaderNodeMath', operation='POWER'); wn.inputs[1].default_value = 3.2; sepc = n('ShaderNodeSeparateColor'); nt.links.new(vo.outputs['Color'], sepc.inputs[0]); nt.links.new(sepc.outputs[0], wn.inputs[0])
st = n('ShaderNodeMath', operation='MULTIPLY'); nt.links.new(sr.outputs[0], st.inputs[0]); nt.links.new(wn.outputs[0], st.inputs[1])
hm = n('ShaderNodeMapRange'); hm.inputs[1].default_value=.03; hm.inputs[2].default_value=.25; nt.links.new(sep.outputs[2], hm.inputs[0])
st2 = n('ShaderNodeMath', operation='MULTIPLY'); nt.links.new(st.outputs[0], st2.inputs[0]); nt.links.new(hm.outputs[0], st2.inputs[1])
ad = n('ShaderNodeMix', data_type='RGBA', blend_type='ADD'); ad.inputs[0].default_value=1; nt.links.new(r.outputs[0], ad.inputs[6]); nt.links.new(st2.outputs[0], ad.inputs[7])
bg = n('ShaderNodeBackground', inp={1: 1.0}); nt.links.new(ad.outputs[2], bg.inputs[0]); o = n('ShaderNodeOutputWorld'); nt.links.new(bg.outputs[0], o.inputs[0])

sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sc.collection.objects.link(sun); sun.data.energy = 2.0; sun.data.color = (.60,.77,1); sun.data.angle = .02
sun.rotation_euler = Vector((-.72, -.34, .50)).to_track_quat('Z', 'Y').to_euler()

# ---------- red shore plants ----------
m, nt, n = mat('leaf')
oi = n('ShaderNodeObjectInfo'); rr = n('ShaderNodeValToRGB'); rr.color_ramp.elements[0].color=(.030,.003,.008,1); rr.color_ramp.elements[1].color=(.46,.030,.040,1); nt.links.new(oi.outputs['Random'], rr.inputs[0])
d = n('ShaderNodeBsdfDiffuse'); t = n('ShaderNodeBsdfTranslucent'); e = n('ShaderNodeEmission', inp={1: .05}); nt.links.new(rr.outputs[0], d.inputs[0]); nt.links.new(rr.outputs[0], t.inputs[0]); nt.links.new(rr.outputs[0], e.inputs[0])
a1 = n('ShaderNodeMixShader', inp={0: .45}); nt.links.new(d.outputs[0], a1.inputs[1]); nt.links.new(t.outputs[0], a1.inputs[2]); a2 = n('ShaderNodeAddShader'); nt.links.new(a1.outputs[0], a2.inputs[0]); nt.links.new(e.outputs[0], a2.inputs[1]); o = n('ShaderNodeOutputMaterial'); nt.links.new(a2.outputs[0], o.inputs[0])
leaf = m
m, nt, n = mat('twig'); b = n('ShaderNodeBsdfDiffuse', inp={0: (.035,.008,.010,1)}); o = n('ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0], o.inputs[0]); twig = m
def plant(seed):
    R = random.Random(seed); V, F, M = [], [], []
    def stick(a, b, r0, r1):
        d = (b-a).normalized(); u = d.orthogonal().normalized(); v = d.cross(u); k = len(V)
        for c, r in ((a, r0), (b, r1)):
            for q in range(3):
                an = q*2.0944; V.append(c + (u*math.cos(an)+v*math.sin(an))*r)
        for q in range(3): F.append((k+q, k+(q+1)%3, k+3+(q+1)%3, k+3+q)); M.append(1)
    def lf(p, d, s):
        u = d.cross(Vector((R.uniform(-1,1),R.uniform(-1,1),R.uniform(-1,1)))).normalized(); k = len(V)
        V.extend([p, p+d*s*.5+u*s*.24, p+d*s, p+d*s*.5-u*s*.24]); F.append((k,k+1,k+2,k+3)); M.append(0)
    def grow(p, d, l, r, depth):
        segs = 4
        for i in range(segs):
            nd = (d + Vector((R.uniform(-.22,.22),R.uniform(-.22,.22),R.uniform(-.02,.16)))).normalized(); q = p + nd*l/segs
            stick(p, q, r*(1-i/segs*.6), r*(1-(i+1)/segs*.6))
            if depth < 3 and i > 0:
                for _ in range(2):
                    bd = (nd + Vector((R.uniform(-1,1),R.uniform(-1,1),R.uniform(-.1,.5)))*.85).normalized(); grow(q, bd, l*R.uniform(.38,.55), r*.5, depth+1)
            if depth >= 1:
                for _ in range(3 if depth < 3 else 4):
                    lf(q, (nd + Vector((R.uniform(-1,1),R.uniform(-1,1),R.uniform(-.4,.7)))).normalized(), R.uniform(.028,.058))
            p, d = q, nd
    for _ in range(5):
        grow(Vector((R.uniform(-.08,.08),R.uniform(-.08,.08),0)), Vector((R.uniform(-.5,.5),R.uniform(-.5,.5),1)).normalized(), R.uniform(.75,1.25), .009, 0)
    me = bpy.data.meshes.new('plant'); me.from_pydata([tuple(v) for v in V], [], F); me.materials.append(leaf); me.materials.append(twig); me.polygons.foreach_set('material_index', M); return me
plants = [plant(s) for s in range(5)]
def put(x, y, s, z=0):
    o = bpy.data.objects.new('p', random.choice(plants)); sc.collection.objects.link(o); o.location=(x,y,z); o.rotation_euler=(random.uniform(-.15,.15),random.uniform(-.15,.15),random.uniform(0,6.28)); o.scale=(s,)*3
CZ = 3.2
for i in range(300):
    y = random.uniform(8, 34); half = y*.80
    side = random.choice((-1, 1)); u = random.random()**1.7
    x = side*half*(1.06 - u*.62)
    edge = abs(x)/half
    if edge < .50 or (y > 13 and edge < .70) or (y > 20 and edge < .86): continue
    put(x, y, random.uniform(.45, .95)*(0.18+edge**2*.85)*(1+y*.010), random.uniform(-.30, 0))
for i in range(170):                       # low fringe that spans the whole bottom edge
    y = random.uniform(5.2, 7.2); x = random.uniform(-.9, .9)*y
    put(x, y, random.uniform(.40, .75)*(0.55+.75*(abs(x)/(y*.8))**2), .62)
m, nt, n = mat('soil'); b = n('ShaderNodeBsdfDiffuse', inp={0: (.006,.007,.012,1)}); o = n('ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0], o.inputs[0])
def shore(X, Y):
    half = Y*.80; e = np.abs(X)/half; lim = np.clip((Y-8)/24, 0, 1)
    return (e - .52 - .42*lim)*1.6 + vnoise(X*.6, Y*.6, 3)*.16 - .12
so = grid('shore', -34, 34, 4.5, 36, 420, 220, lambda X, Y: np.clip(shore(X, Y), -.6, .55)); so.data.materials.append(m)

# ---------- camera ----------
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.location = (0, 0, CZ); cam.rotation_euler = (math.radians(90.0), 0, 0); cam.data.lens = 24.5; cam.data.sensor_width = 36; cam.data.shift_y = .072; cam.data.clip_end = 6000
cam.data.dof.use_dof = True; cam.data.dof.focus_distance = 300; cam.data.dof.aperture_fstop = .55
sc.render.engine = 'CYCLES'; c = sc.cycles; c.device='CPU'; c.samples = S; c.use_denoising = True; c.max_bounces = 5; c.use_adaptive_sampling = True; c.adaptive_threshold = .03
sc.render.resolution_x, sc.render.resolution_y = W, H; sc.render.resolution_percentage = 100
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = .85
sc.render.image_settings.file_format = 'PNG'; sc.render.filepath = out
bpy.ops.render.render(write_still=True); print('DONE', out)
