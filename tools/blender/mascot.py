# Mascote e ícone: blender -b --factory-startup -P tools/blender/mascot.py -- app app_fg app_bg mascot
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
_a = sys.argv; which = _a[_a.index('--')+1:]; sys.argv = _a[:_a.index('--')+1]
exec(open(os.path.join(os.path.dirname(__file__), 'icons.py')).read().split("for n in which:")[0])
which = _a[_a.index('--')+1:]
def ball(m, loc, sc, rot=(0, 0, 0)):
    b = bmesh.new(); bmesh.ops.create_uvsphere(b, u_segments=40, v_segments=24, radius=1); o = add(b, m, rot, loc); o.scale = sc; return o
def glow(h, k=1):
    m = bpy.data.materials.new('g'); m.use_nodes = True; nt = m.node_tree; e = nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = lin(h); e.inputs[1].default_value = k
    nt.links.new(e.outputs[0], nt.nodes['Material Output'].inputs[0]); return m
def curve(pts, r, m):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 6; c.use_fill_caps = True; s = c.splines.new('BEZIER'); s.bezier_points.add(len(pts)-1)
    for p, q in zip(s.bezier_points, pts): p.co = q; p.handle_left_type = p.handle_right_type = 'AUTO'
    o = bpy.data.objects.new('c', c); o.data.materials.append(m); bpy.context.collection.objects.link(o)
    for e in (pts[0], pts[-1]): ball(m, e, (r, r, r))
    return o
def mascot(col='FF86A6', stud_c='FFA3BC'):
    cells = [(0, 0), (1, 0)]; body = mat(col, .35); add(slab(cells, .02, -.75, .72, .30, .17, 8, 1, .5, True), body); st = bmesh.new()
    for x in range(4):
        for y in range(2): stud(st, -.75+x*.5, -.25+y*.5, .71, 1.15)
    add(st, mat(stud_c, .35)); F = -.485; ink = mat('3A1F3D', .2); wh = glow('FFFFFF', 1.0)
    for s in (-1, 1):
        ball(ink, (s*.42, F, .08), (.135, .05, .185)); ball(wh, (s*.42-.045, F-.048, .165), (.052, .02, .062)); ball(wh, (s*.42+.05, F-.048, .0), (.026, .014, .03))
        ball(mat('FF3F78', .6), (s*.70, F+.005, -.19), (.115, .022, .07))
    curve([(-.13, F-.02, -.12), (-.065, F-.025, -.19), (0, F-.03, -.125), (.065, F-.025, -.19), (.13, F-.02, -.12)], .026, ink)
def cloud(x, y, z, s, seed, tint='FFFFFF'):
    import random; r = random.Random(seed); m = mat(tint, .9); m.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = 0
    m.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = lin('FFD3E4'); m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = .28
    for i in range(9):
        t = i/8*2-1; k = (1-t*t)*.55+.38; ball(m, (x+t*1.35*s, y+r.uniform(-.2, .2), z+(k-.4)*.8*s+r.uniform(-.05, .05)), (k*.72*s,)*3)
def sky():
    me = bpy.data.meshes.new('s'); me.from_pydata([(-14, 7, -14), (14, 7, -14), (14, 7, 14), (-14, 7, 14)], [], [(0, 1, 2, 3)]); o = bpy.data.objects.new('s', me); bpy.context.collection.objects.link(o)
    m = bpy.data.materials.new('sky'); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; g = N.new('ShaderNodeTexCoord'); sp = N.new('ShaderNodeSeparateXYZ'); mp = N.new('ShaderNodeMapRange'); mp.inputs[1].default_value = -3.0; mp.inputs[2].default_value = 3.6
    ra = N.new('ShaderNodeValToRGB'); e = N.new('ShaderNodeEmission'); cs = [(0, 'FFD9B0'), (.28, 'FFB3C1'), (.6, 'C9A2F2'), (1, '7C83EA')]
    while len(ra.color_ramp.elements) < 4: ra.color_ramp.elements.new(.5)
    for el, (p, h) in zip(ra.color_ramp.elements, cs): el.position = p; el.color = lin(h)
    L = nt.links; L.new(g.outputs['Object'], sp.inputs[0]); L.new(sp.outputs[2], mp.inputs[0]); L.new(mp.outputs[0], ra.inputs[0]); L.new(ra.outputs[0], e.inputs[0]); L.new(e.outputs[0], N['Material Output'].inputs[0]); o.data.materials.append(m)
def sparkle(x, y, z, s):
    b = bmesh.new(); pts = []
    for i in range(32):
        a = math.pi*2*i/32; r = s*(abs(math.cos(a))**(2/.55)+abs(math.sin(a))**(2/.55)+1e-9)**(-.0)*(1/(abs(math.cos(a))**.6+abs(math.sin(a))**.6)**(1/.6)); pts.append((x+r*math.cos(a), y, z+r*math.sin(a)))
    b.faces.new([b.verts.new(p) for p in pts]); add(b, glow('FFFFFF', 1.0))
def mini(x, y, z, s, c, r):
    e = brick([(0, 0)], c); e.scale = (s,)*3; e.location = (x, y, z); e.rotation_euler = [math.radians(v) for v in r]
def lights():
    l = bpy.data.lights.new('f', 'AREA'); l.energy = 620; l.size = 4; l.color = (1, .9, .86); o = bpy.data.objects.new('f', l); o.location = (-1.5, -8, 2.5); o.rotation_euler = (-Vector(o.location)).to_track_quat('-Z', 'Y').to_euler(); bpy.context.collection.objects.link(o)
for n in which:
    clear()
    if n in ('app', 'app_fg', 'mascot'):
        mascot(); e = bpy.data.objects.new('m', None); bpy.context.collection.objects.link(e)
        for o in list(bpy.data.objects):
            if o != e and o.parent is None: o.parent = e
        e.rotation_euler = (math.radians(4), math.radians(-5), math.radians(9)); e.location = (0, 0, .05)
    if n in ('app', 'app_fg'):
        mini(-1.12, .2, 1.12, .40, 'FFD166', (30, 20, 25)); mini(1.18, .1, 1.02, .34, '6FD6C4', (40, -25, 60)); mini(1.30, -.6, -.82, .30, '8FA8FF', (55, 15, 20)); 
    if n in ('app', 'app_bg'):
        sky(); cloud(-1.5, 2.6, -1.35, 1.0, 3); cloud(1.4, 3.0, -1.2, 1.15, 5); cloud(1.9, 5, 1.0, .55, 8); cloud(-2.0, 5, .7, .5, 9)
        for p in ((-1.45, 1.55, .12), (.55, 1.75, .09), (1.65, .35, .10), (-.35, 1.45, .06), (-1.7, .2, .07)): sparkle(p[0], -1.5, p[1], p[2]*1.6)
    if n in ('app', 'app_bg'): cloud(-.95, -.9, -1.55, .62, 1); cloud(.85, -.9, -1.62, .7, 4)
    lights(); el = 14; d = 14
    scene(*{'app': (512, 512, 3.7), 'app_fg': (432, 432, 4.7), 'app_bg': (432, 432, 4.7), 'mascot': (640, 560, 2.75)}[n], cam=(0, -d*math.cos(math.radians(el)), d*math.sin(math.radians(el))), rot=(90-el, 0, 0), bg=None if n in ('app_fg', 'mascot') else 1)
    bpy.context.scene.cycles.samples = 96; render(n)
