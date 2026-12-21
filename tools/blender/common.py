import bpy, bmesh, math
from mathutils import Vector
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def obj_from_bm(bm, name):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
def paint(bm, v):
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for l in f.loops: l[uv].uv = (v, 0.5)
def smooth(bm, ang=40):
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(ang): e.smooth = False
def corner_offsets(cells):
    """vértices do contorno -> direção (para dentro) de cada quina"""
    cells = set(cells); out = {}
    for (x, y) in cells:
        for vx, vy in ((x, y), (x+1, y), (x, y+1), (x+1, y+1)):
            q = [(sx, sy) for sx in (-1, 1) for sy in (-1, 1) if (vx+(sx-1)//2, vy+(sy-1)//2) in cells]
            if len(q) == 1: out[(vx, vy)] = q[0]
            elif len(q) == 2: 
                d = (q[0][0]+q[1][0], q[0][1]+q[1][1]); out[(vx, vy)] = (d[0]/2, d[1]/2)
            elif len(q) == 3:
                m = [(sx, sy) for sx in (-1, 1) for sy in (-1, 1) if (sx, sy) not in q][0]; out[(vx, vy)] = (-m[0], -m[1])
            else: out[(vx, vy)] = (0, 0)
    return out
def slab(cells, inset, z0, z1, r_side, r_top, seg=4, ox=0, oy=0, bottom=False):
    """sólido com a forma das células (y para baixo na fase -> -y no Blender)"""
    off = corner_offsets(cells); bm = bmesh.new(); vs = {}
    for (vx, vy), (dx, dy) in off.items():
        vs[(vx, vy)] = bm.verts.new((vx+dx*inset-ox, -(vy+dy*inset)+oy, z0))
    fs = [bm.faces.new([vs[(x, y+1)], vs[(x+1, y+1)], vs[(x+1, y)], vs[(x, y)]]) for x, y in cells]
    bmesh.ops.dissolve_limit(bm, angle_limit=0.01, verts=bm.verts[:], edges=bm.edges[:])
    base = bm.faces[:]
    r = bmesh.ops.extrude_face_region(bm, geom=base)
    up = [v for v in r['geom'] if isinstance(v, bmesh.types.BMVert)]
    for v in up: v.co.z = z1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if r_side > 0:
        es = [e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z) > 1e-4]
        bmesh.ops.bevel(bm, geom=es, offset=r_side, segments=seg, profile=.5, affect='EDGES')
    if r_top > 0:
        es = [e for e in bm.edges if all(abs(v.co.z-z1) < 1e-5 for v in e.verts) and any(abs(f.normal.z) < .5 for f in e.link_faces)]
        bmesh.ops.bevel(bm, geom=es, offset=r_top, segments=3, profile=.5, affect='EDGES')
    if not bottom:
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.9 and f.calc_center_median().z < z0+1e-3], context='FACES')
    return bm
def lathe(bm, prof, cx, cy, seg=20):
    """revolução de um perfil [(r,z)]"""
    rings = []
    for r, z in prof:
        if r < 1e-6: rings.append([bm.verts.new((cx, cy, z))])
        else: rings.append([bm.verts.new((cx+r*math.cos(2*math.pi*i/seg), cy+r*math.sin(2*math.pi*i/seg), z)) for i in range(seg)])
    for a, b in zip(rings, rings[1:]):
        for i in range(seg):
            j = (i+1) % seg
            if len(a) == 1 and len(b) == 1: continue
            if len(b) == 1: bm.faces.new((a[i], a[j], b[0]))
            elif len(a) == 1: bm.faces.new((a[0], b[j], b[i]))
            else: bm.faces.new((a[i], a[j], b[j], b[i]))
def stud(bm, cx, cy, z, s=1.0):
    # pino em anel: marca própria do jogo
    p = [(.165, 0), (.165, .085), (.158, .108), (.140, .118), (.098, .118), (.082, .108), (.076, .085), (.070, .035), (0, .030)]
    lathe(bm, [(r*s, z+h*s) for r, h in p], cx, cy, 20)
def box(bm, x0, x1, y0, y1, z0, z1, bev=.04, seg=3):
    t = bmesh.new(); bmesh.ops.create_cube(t, size=1)
    for v in t.verts: v.co = ((x0+x1)/2+v.co.x*(x1-x0), (y0+y1)/2+v.co.y*(y1-y0), (z0+z1)/2+v.co.z*(z1-z0))
    if bev: bmesh.ops.bevel(t, geom=t.edges[:], offset=bev, segments=seg, profile=.5, affect='EDGES')
    m = bpy.data.meshes.new('t'); t.to_mesh(m); t.free(); bm.from_mesh(m); bpy.data.meshes.remove(m)
def join(name, parts):
    """parts: [(bm, uv)] -> objeto único"""
    out = bmesh.new(); out.loops.layers.uv.verify()
    for b, u in parts:
        paint(b, u); smooth(b); m = bpy.data.meshes.new('t'); b.to_mesh(m); b.free(); out.from_mesh(m); bpy.data.meshes.remove(m)
    return obj_from_bm(out, name)
def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, export_apply=True, export_materials='NONE', export_animations=False)
