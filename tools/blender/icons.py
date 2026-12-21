import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
from mathutils import Matrix
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..')); which = sys.argv[sys.argv.index('--')+1:]
def lin(h):
    c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]; return [(x/12.92 if x < .04045 else ((x+.055)/1.055)**2.4) for x in c]+[1]
def mat(h, rough=.28, metal=0, emit=0):
    m = bpy.data.materials.new(h); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = lin(h); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = .4; return m
def add(bm, m, rot=None, loc=(0, 0, 0)):
    smooth(bm, 40); o = obj_from_bm(bm, 'o'); o.data.materials.append(m)
    if rot: o.rotation_euler = [math.radians(a) for a in rot]
    o.location = loc; return o
def scene(w, h, ortho, cam=(0, 0, 10), rot=(0, 0, 0), bg=None):
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 48; s.cycles.use_denoising = True
    try:
        p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.get_devices()
        for d in p.devices: d.use = d.type == 'OPTIX'
        s.cycles.device = 'GPU'
    except Exception as e: print('CPU', e)
    s.render.resolution_x = w; s.render.resolution_y = h; s.render.film_transparent = bg is None; s.view_settings.view_transform = 'Standard'
    s.render.image_settings.color_mode = 'RGBA'
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = ortho; o = bpy.data.objects.new('c', c); o.location = cam; o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.collection.objects.link(o); s.camera = o
    wd = bpy.data.worlds.new('w'); s.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.85, .93, 1, 1); wd.node_tree.nodes['Background'].inputs[1].default_value = .55
    for loc, e, sz in (((-4, 5, 8), 420, 3), ((5, -3, 6), 120, 4)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.size = sz; lo = bpy.data.objects.new('l', l); lo.location = loc
        lo.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); bpy.context.collection.objects.link(lo)
def render(n):
    bpy.context.scene.render.filepath = f'{root}/assets/icons/{n}.png'; bpy.ops.render.render(write_still=True)
def group(rot):
    e = bpy.data.objects.new('e', None); bpy.context.collection.objects.link(e)
    for o in list(bpy.data.objects):
        if o != e and o.type in ('MESH', 'FONT'): o.parent = e
    e.rotation_euler = [math.radians(a) for a in rot]; return e
def L(prof, seg=48):
    b = bmesh.new(); lathe(b, prof, 0, 0, seg); return b
def brick(cells, col, col2=None):
    w = max(x for x, y in cells)+1; h = max(y for x, y in cells)+1; m = mat(col); m2 = mat(col2) if col2 else m
    a = add(slab(cells, .03, 0, .56, .13, .06, 5, w/2, h/2, True), m); st = bmesh.new()
    for x, y in cells:
        for p in (.25, .75):
            for q in (.25, .75): stud(st, x+p-w/2, -(y+q)+h/2, .555)
    b = add(st, m2); e = bpy.data.objects.new('g', None); bpy.context.collection.objects.link(e); a.parent = e; b.parent = e; return e
for n in which:
    clear()
    if n == 'coin':
        add(L([(0, 0), (.95, 0), (1, .05), (1, .25), (.95, .3), (.78, .3), (.74, .22), (0, .22)]), mat('FFC21A', .22, .25))
        st = bmesh.new(); stud(st, 0, 0, .2, 2.3); add(st, mat('FFDE6B', .22, .2)); group((-28, 18, 0)); scene(256, 256, 2.35)
    elif n == 'hammer':
        b = bmesh.new(); box(b, -.13, .13, -1.25, .5, -.13, .13, .1, 4); add(b, mat('F3A64A'))
        b = bmesh.new(); box(b, -.72, .72, .28, .98, -.34, .34, .12, 4); add(b, mat('F0443A'))
        for s in (-1, 1):
            b = bmesh.new(); box(b, min(s*.62, s*.95), max(s*.62, s*.95), .2, 1.06, -.42, .42, .1, 4); add(b, mat('F6F3EC'))
        group((-20, 25, -35)); scene(256, 256, 2.95)
    elif n == 'magnet':
        def ub(a0, a1, legs):
            bm = bmesh.new(); pr = []; N = 24
            pts = [(math.cos(math.pi*i/N), math.sin(math.pi*i/N)) for i in range(N+1)]
            path = [(x*.62, y*.62, (x, y)) for x, y in pts] if not legs else []
            rings = []
            path = ([(.62, -.55, (1, 0))]+path+[(-.62, -.55, (-1, 0))]) if not legs else [(legs*.62, -.55, (1, 0)), (legs*.62, -.95, (1, 0))]
            for x, y, d in path:
                rings.append([bm.verts.new((x+d[0]*a, y+d[1]*a, z)) for a, z in ((-.27, -.22), (.27, -.22), (.27, .22), (-.27, .22))])
            for p, q in zip(rings, rings[1:]):
                for i in range(4): bm.faces.new((p[i], p[(i+1) % 4], q[(i+1) % 4], q[i]))
            bm.faces.new(rings[0]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .8]; bmesh.ops.bevel(bm, geom=es, offset=.06, segments=3, affect='EDGES'); return bm
        add(ub(0, 0, 0), mat('8A4DE0')); add(ub(0, 0, 1), mat('F6F3EC')); add(ub(0, 0, -1), mat('F6F3EC')); group((-22, 20, 150)); scene(256, 256, 2.65)
    elif n == 'freeze':
        add(L([(0, 0), (.9, 0), (1, .1), (1, .3), (.92, .4), (.8, .4), (.76, .3), (0, .3)]), mat('2A9DE8')); add(L([(0, .3), (.77, .3), (.77, .32), (0, .32)]), mat('F4FBFF'))
        b = bmesh.new(); box(b, -.16, .16, .95, 1.25, .05, .35, .06); box(b, -.28, .28, 1.2, 1.42, .0, .4, .08); add(b, mat('FFC81E'))
        for k in range(3):
            b = bmesh.new(); box(b, -.06, .06, -.6, .6, .3, .42, .03)
            for s in (-1, 1):
                for a in (-1, 1):
                    t = bmesh.new(); box(t, -.045, .045, 0, .24, .3, .42, .02); bmesh.ops.transform(t, matrix=Matrix.Translation((0, s*.3, 0)) @ Matrix.Rotation(math.radians(a*50+(0 if s > 0 else 180)), 4, 'Z'), verts=t.verts[:]); m = bpy.data.meshes.new('t'); t.to_mesh(m); b.from_mesh(m)
            add(b, mat('2AB9E8'), (0, 0, 60*k))
        group((-25, 18, -10)); bpy.data.objects['e'].location = (0, -.2, 0); scene(256, 256, 2.8)
    elif n == 'star':
        bm = bmesh.new(); pts = [((1 if i % 2 == 0 else .55)*math.sin(math.pi*i/5), (1 if i % 2 == 0 else .55)*math.cos(math.pi*i/5)) for i in range(10)]
        f = bm.faces.new([bm.verts.new((x, y, 0)) for x, y in pts]); r = bmesh.ops.extrude_face_region(bm, geom=[f])
        for v in r['geom']:
            if isinstance(v, bmesh.types.BMVert): v.co.z = .4
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if all(v.co.z > .3 for v in e.verts)], offset=.09, segments=4, affect='EDGES'); add(bm, mat('FFC81E'))
        st = bmesh.new(); stud(st, 0, 0, .4, 1.7); add(st, mat('FFDE6B')); group((-15, 12, 0)); scene(256, 256, 2.3)
    elif n in ('logo', 'logo_icon'):
        cols = ['F0443A', 'FF8A1F', 'FFC81E', '35B84B', '2A7DE1', '8A4DE0', 'FF6FAE', '20B8C9', 'F0443A']; x = 0; font = bpy.data.fonts.load(root+'/assets/fonts/BagelFatOne-Regular.ttf')
        for i, ch in enumerate('Desmonta!'):
            for k, (ex, bv, z, c) in enumerate(((.10, .045, .12, cols[i]), (.08, .13, -.12, 'FFFFFF'))):
                t = bpy.data.curves.new('t', 'FONT'); t.body = ch; t.font = font; t.size = 1.5; t.extrude = ex; t.bevel_depth = bv; t.bevel_resolution = 4; t.offset = -.01 if k == 0 else .03
                o = bpy.data.objects.new('t', t); bpy.context.collection.objects.link(o); m = mat(c, .55); m.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = 0; m.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value = .25; o.data.materials.append(m); o.location = (x, .10*math.sin(i*1.9), z); o.rotation_euler[2] = math.radians([5, -4, 3, -3, 4, -4, 3, -5, 6][i])
                bpy.context.view_layer.update()
                if k == 0: wd = o.dimensions.x
            x += wd+.015
        e = group((-14, 0, 0)); e.location = (-x/2, -.5, 0); scene(1400, 460, x+.55)
    elif n in ('app', 'app_fg', 'app_bg'):
        a = brick([(0, 0), (1, 0), (0, 1), (1, 1)], 'F0443A'); a.rotation_euler = [math.radians(v) for v in (-34, 22, 14)]; a.location = (0, .1, 1) if n != 'app_bg' else (0, 0, -90)
        for (px, py, c, r) in ((-1.25, -1.2, 'FFC81E', 30), (1.3, -1.15, '2A7DE1', 70), (.15, -1.6, '35B84B', 10), (-1.45, .9, 'FF6FAE', 50), (1.4, 1.2, 'FF8A1F', 20)):
            if n == 'app_bg': break
            b = brick([(0, 0)], c); b.scale = (.55,)*3; b.location = (px, py, .4); b.rotation_euler = [math.radians(v) for v in (-30, r/2, r)]
        if n != 'app_fg':
            b = bmesh.new(); box(b, -9, 9, -9, 9, -2, -1.5, 0); add(b, mat('8FD9CB', .6))
        scene(*((432, 432, 6.2) if n != 'app' else (512, 512, 4.3)), bg=None if n == 'app_fg' else 1)
    render(n)
