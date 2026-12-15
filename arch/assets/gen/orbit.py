# Original Sputnik wallpaper "Deep Orbit": the satellite above a night-side planet. blender -b -P orbit.py -- out w h samples
import bpy, sys, math
from mathutils import Vector
out, W, H, S = sys.argv[sys.argv.index('--')+1:][:4]; W, H, S = int(W), int(H), int(S)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; m.node_tree.nodes.clear(); return m, m.node_tree
def N(nt, t, inp={}, **k):
    n = nt.nodes.new(t)
    for a, b in inp.items(): n.inputs[a].default_value = b
    for a, b in k.items(): setattr(n, a, b)
    return n
# satellite
R = 1.0; C = Vector((1.35, 0, .55))
bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=64, radius=R, location=C); ball = bpy.context.object; bpy.ops.object.shade_smooth()
m, nt = mat('metal'); tc = N(nt, 'ShaderNodeTexCoord'); no = N(nt, 'ShaderNodeTexNoise', {'Scale': 60, 'Detail': 4}); nt.links.new(tc.outputs['Object'], no.inputs['Vector']); mr = N(nt, 'ShaderNodeMapRange'); mr.inputs[3].default_value=.10; mr.inputs[4].default_value=.26; nt.links.new(no.outputs[0], mr.inputs[0])
b = N(nt, 'ShaderNodeBsdfPrincipled', {'Base Color': (.82,.84,.88,1), 'Metallic': 1.0}); nt.links.new(mr.outputs[0], b.inputs['Roughness']); o = N(nt, 'ShaderNodeOutputMaterial'); nt.links.new(b.outputs[0], o.inputs[0]); ball.data.materials.append(m); metal = m
bpy.ops.mesh.primitive_torus_add(location=C, major_radius=R*1.004, minor_radius=.022, major_segments=128, minor_segments=12, rotation=(.5,.35,0)); bpy.context.object.data.materials.append(m)
def rod(a, b, r):
    d = b-a; bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, location=(a+b)/2, vertices=16); ob = bpy.context.object; ob.rotation_euler = d.to_track_quat('Z','Y').to_euler(); ob.data.materials.append(metal); bpy.ops.object.shade_smooth()
for d in ((-.95,-.30,.42), (-.92,.10,-.62), (-.55,-.75,-.25), (-.70,.62,.28)):
    v = Vector(d).normalized(); p = C + v*R*.96; rod(p, p+v*.22, .05); e = p + (v+Vector((-.75,.0,-.05))).normalized()*4.6; rod(p+v*.1, e, .014)
# planet
P = Vector((-2.0, 40, -66)); pr = 62
bpy.ops.mesh.primitive_uv_sphere_add(segments=256, ring_count=128, radius=pr, location=P); pl = bpy.context.object; bpy.ops.object.shade_smooth()
m, nt = mat('planet'); tc = N(nt, 'ShaderNodeTexCoord'); land = N(nt, 'ShaderNodeTexNoise', {'Scale': .045, 'Detail': 12, 'Roughness': .62}); cl = N(nt, 'ShaderNodeTexNoise', {'Scale': .085, 'Detail': 14, 'Roughness': .68, 'Distortion': 1.1})
for n in (land, cl): nt.links.new(tc.outputs['Object'], n.inputs['Vector'])
r1 = N(nt, 'ShaderNodeValToRGB'); e = r1.color_ramp.elements; e[0].position=.50; e[0].color=(.008,.035,.12,1); e[1].position=.56; e[1].color=(.04,.07,.085,1); nt.links.new(land.outputs[0], r1.inputs[0])
r2 = N(nt, 'ShaderNodeValToRGB'); e = r2.color_ramp.elements; e[0].position=.52; e[0].color=(0,0,0,1); e[1].position=.72; e[1].color=(1,1,1,1); nt.links.new(cl.outputs[0], r2.inputs[0])
mx = N(nt, 'ShaderNodeMix', data_type='RGBA'); nt.links.new(r2.outputs[0], mx.inputs[0]); nt.links.new(r1.outputs[0], mx.inputs[6]); mx.inputs[7].default_value=(.75,.82,.95,1)
b = N(nt, 'ShaderNodeBsdfPrincipled', {'Roughness': .6}); nt.links.new(mx.outputs[2], b.inputs['Base Color'])
lw = N(nt, 'ShaderNodeLayerWeight', {'Blend': .16}); em = N(nt, 'ShaderNodeEmission', {0: (.10,.42,1,1)}); pw = N(nt, 'ShaderNodeMath', operation='POWER'); pw.inputs[1].default_value=3.6; nt.links.new(lw.outputs['Facing'], pw.inputs[0]); ml = N(nt, 'ShaderNodeMath', operation='MULTIPLY'); ml.inputs[1].default_value=.42; nt.links.new(pw.outputs[0], ml.inputs[0]); nt.links.new(ml.outputs[0], em.inputs[1])
ad = N(nt, 'ShaderNodeAddShader'); nt.links.new(b.outputs[0], ad.inputs[0]); nt.links.new(em.outputs[0], ad.inputs[1]); o = N(nt, 'ShaderNodeOutputMaterial'); nt.links.new(ad.outputs[0], o.inputs[0]); pl.data.materials.append(m)
# atmosphere shell
bpy.ops.mesh.primitive_uv_sphere_add(segments=256, ring_count=128, radius=pr*1.008, location=P); at = bpy.context.object; bpy.ops.object.shade_smooth()
m, nt = mat('air'); lw = N(nt, 'ShaderNodeLayerWeight', {'Blend': .5}); r = N(nt, 'ShaderNodeValToRGB'); e = r.color_ramp.elements; e[0].position=.80; e[0].color=(0,0,0,1); e[1].position=1; e[1].color=(0,0,0,1); x=e.new(.90); x.color=(1,1,1,1); nt.links.new(lw.outputs['Facing'], r.inputs[0])
em = N(nt, 'ShaderNodeEmission', {0: (.10,.42,1,1), 1: .55}); tr = N(nt, 'ShaderNodeBsdfTransparent'); ms = N(nt, 'ShaderNodeMixShader'); nt.links.new(r.outputs[0], ms.inputs[0]); nt.links.new(tr.outputs[0], ms.inputs[1]); nt.links.new(em.outputs[0], ms.inputs[2]); o = N(nt, 'ShaderNodeOutputMaterial'); nt.links.new(ms.outputs[0], o.inputs[0]); at.data.materials.append(m)
# sky
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear()
tc = N(nt, 'ShaderNodeTexCoord'); vo = N(nt, 'ShaderNodeTexVoronoi', {'Scale': 260}); nt.links.new(tc.outputs['Generated'], vo.inputs['Vector']); sr = N(nt, 'ShaderNodeValToRGB'); e = sr.color_ramp.elements; e[0].color=(1,1,1,1); e[1].position=.085; e[1].color=(0,0,0,1); nt.links.new(vo.outputs['Distance'], sr.inputs[0]); sp = N(nt, 'ShaderNodeSeparateColor'); nt.links.new(vo.outputs['Color'], sp.inputs[0]); pw = N(nt, 'ShaderNodeMath', operation='POWER'); pw.inputs[1].default_value=4; nt.links.new(sp.outputs[0], pw.inputs[0]); mu = N(nt, 'ShaderNodeMath', operation='MULTIPLY'); nt.links.new(sr.outputs[0], mu.inputs[0]); nt.links.new(pw.outputs[0], mu.inputs[1])
ne = N(nt, 'ShaderNodeTexNoise', {'Scale': 2.2, 'Detail': 8, 'Roughness': .6}); nt.links.new(tc.outputs['Generated'], ne.inputs['Vector']); nr = N(nt, 'ShaderNodeValToRGB'); e = nr.color_ramp.elements; e[0].position=.40; e[0].color=(.0015,.0025,.008,1); e[1].position=.80; e[1].color=(.022,.016,.075,1); nt.links.new(ne.outputs[0], nr.inputs[0])
ad = N(nt, 'ShaderNodeMix', data_type='RGBA', blend_type='ADD'); ad.inputs[0].default_value=1; nt.links.new(nr.outputs[0], ad.inputs[6]); nt.links.new(mu.outputs[0], ad.inputs[7]); bg = N(nt, 'ShaderNodeBackground'); nt.links.new(ad.outputs[2], bg.inputs[0]); o = N(nt, 'ShaderNodeOutputWorld'); nt.links.new(bg.outputs[0], o.inputs[0])
def sun(rot, e, col):
    s = bpy.data.objects.new('s', bpy.data.lights.new('s','SUN')); sc.collection.objects.link(s); s.data.energy=e; s.data.color=col; s.rotation_euler = Vector(rot).to_track_quat('Z','Y').to_euler()
sun((.9,.35,.40), 3.0, (1,.96,.9))
sun((-.5,-.8,.5), 1.1, (.75,.86,1))
ar = bpy.data.objects.new('a', bpy.data.lights.new('a','AREA')); sc.collection.objects.link(ar); ar.location=(-4,-3,-4); ar.data.energy=420; ar.data.size=6; ar.data.color=(.25,.5,1); ar.rotation_euler=(Vector((-4,-3,-4))-C).to_track_quat('Z','Y').to_euler()
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.location=(0,-9.2,.55); cam.rotation_euler=(math.radians(88.5),0,0); cam.data.lens=34; cam.data.clip_end=600
sc.render.engine='CYCLES'; c=sc.cycles; c.device='CPU'; c.samples=S; c.use_denoising=True; c.max_bounces=6
sc.render.resolution_x, sc.render.resolution_y = W, H; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=.5
sc.render.filepath=out; bpy.ops.render.render(write_still=True); print('DONE')
