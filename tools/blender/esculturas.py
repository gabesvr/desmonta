# Esculturas da tela inicial (aba Esculturas da loja): uma .glb com as peças soltas e uma miniatura para cada.
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/esculturas.py -- casa ponte farol arcos espiral castelo
# Cada peça se chama P<ordem>_<cor de Pal.BLOCK>, com a origem no meio da própria base: scripts/house.gd monta e desmonta.
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
_a = sys.argv; names = _a[_a.index('--')+1:]; sys.argv = _a[:_a.index('--')+1]
exec(open(os.path.join(os.path.dirname(__file__), 'icons.py')).read().split("\ndef render(n):")[0])
COR = ['B5341F', 'DC7434', 'E6B22E', '2F7D57', '2560AD', '6A4490', 'D9869A', '4AA3AD', 'ECE3CF', '2B3840']
OX, TE, OC, VE, CO, AM, RO, AG, OS, GR = range(10)
def cubo(w, d, h, giro=0):
    bm = bmesh.new(); box(bm, -w/2+.015, w/2-.015, -d/2+.015, d/2-.015, 0, h-.02, .035, 2)
    if giro: bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.radians(giro), 3, 'Z'), verts=bm.verts[:])
    return bm
def torno(prof, seg=36):
    bm = bmesh.new(); lathe(bm, prof, 0, 0, seg); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def tubo(r, h, r2=None):
    t = r if r2 is None else r2; return torno([(0, h-.02), (t-.04, h-.02), (t, h-.06), (r, 0), (0, 0)])
def cone(r, h): return torno([(0, h), (r, .06), (r, 0), (0, 0)])
def bola(r): return torno([(r*math.sin(math.pi*i/16), r-r*math.cos(math.pi*i/16)) if 0 < i < 16 else (0, r*(i/8)) for i in range(17)])
def prisma(p, d):
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, -d/2, z)) for x, z in p]); e = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in e['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.y = d/2
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); return bm
def meia(r, z, s=28): return [(-r*math.cos(math.pi*i/s), z+r*math.sin(math.pi*i/s)) for i in range(s+1)]
def porta(w, h, d, r, z): return prisma([(-w/2, 0), (-r, 0)]+meia(r, z)+[(r, 0), (w/2, 0), (w/2, h), (-w/2, h)], d)
def anel(r0, r1, z, d): return prisma([(-r1, 0)]+meia(r1, z)+[(r1, 0), (r0, 0)]+meia(r0, z)[::-1]+[(-r0, 0)], d)
# (malha, x, fundo, altura, cor), de baixo para cima
def roda(a, b, d):
    bm = torno([(a, 0), (a, d), (b, d), (b, 0), (a, 0)], 56); bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.radians(90), 3, "X"), verts=bm.verts[:]); bmesh.ops.translate(bm, vec=(0, d/2, b), verts=bm.verts[:]); return bm
# as peças 3, 6 e 9 são do jogo e levam o símbolo da cor (scripts/house.gd)
def casa():
    return [(tubo(2.35, .4), 0, 0, 0, GR), (cubo(1, 1, 3), -1, .5, .4, CO), (roda(1.0, 1.45, .5), .75, 1.2, .4, OX), (cubo(2, 1, 1), .9, -.9, .4, OC), (cubo(4.4, .9, .4), .5, .5, 3.4, OS),
        (prisma(meia(1.25, 0), .5), 1.35, .5, 3.8, TE), (cubo(1, 1, 1), -1, .5, 3.8, VE), (tubo(.08, 1.3), -1, .5, 4.8, GR), (bola(.4), -1, .5, 6.1, OX), (cubo(1, 2, .6), -1.0, -1.1, .4, AG)]
def ponte():
    o = [(cubo(4.6, 3, .4), 0, 0, 0, CO)]+[(cubo(1, 1.5, 2), s*1.6, 0, .4, OS) for s in (-1, 1)]+[(porta(2.2, 2, 1.5, .82, .85), 0, 0, .4, TE), (cubo(4.8, 1.7, .4), 0, 0, 2.4, OX)]
    for s in (-1, 1): o += [(cubo(.9, .9, 1.5), s*1.6, 0, 2.8, OC), (cubo(1.2, 1.2, .3), s*1.6, 0, 4.3, GR), (tubo(.28, .9), s*1.6, 0, 4.6, OS)]
    return o+[(bola(.42), 0, 0, 2.8, OX)]
def farol():
    return [(cubo(4, 4, .4), 0, 0, 0, AG), (cubo(2.8, 2.8, .7), .3, .3, .4, GR), (cubo(1.2, 1.2, 1), -1.2, -1.3, .4, OC), (tubo(1.05, 1.2, .95), .3, .3, 1.1, OS), (tubo(.95, 1.1, .85), .3, .3, 2.3, OX), (tubo(.85, 1.1, .75), .3, .3, 3.4, OS), (tubo(1.05, .22), .3, .3, 4.5, GR), (tubo(.45, .8), .3, .3, 4.72, OC), (tubo(.7, .4, .3), .3, .3, 5.52, OX)]
def arcos():
    o = [(cubo(4.6, 3, .4), 0, 0, 0, GR)]
    for i, (c, d) in enumerate(((CO, 1.0), (OS, 2.2), (OX, 1.4), (OS, 2.6), (OC, 1.8))): o.append((anel(1.84-i*.34, 2.16-i*.34, 1.7, d), 0, 0, .4, c))
    return o[:1]+o[:0:-1]+[(bola(.36), 0, -.2, .4, GR), (cubo(1.1, .7, .5), 0, 0, 4.24, GR)]
def espiral():
    o = [(tubo(2.2, .4), 0, 0, 0, OS), (tubo(.42, 5), 0, 0, .4, GR)]
    for i in range(11):
        g = i*36-150; a = math.radians(g); o.append((cubo(1.5, .95, .34, g), 1.12*math.cos(a), 1.12*math.sin(a), .4+i*.42, (OX, OS, OC, CO)[i % 4]))
    return o+[(bola(.55), 0, 0, 5.4, OC)]
def castelo():
    T = ((-1.55, 1.55, 3.4, OS), (1.55, 1.55, 2.6, CO), (-1.55, -1.55, 1.7, CO), (1.55, -1.55, 2.2, OS))
    o = [(cubo(4.4, 4.4, .4), 0, 0, 0, GR), (cubo(2, 2, 3), 0, .3, .4, OX), (porta(2.2, 1.5, .7, .5, .5), 0, -1.55, .4, OS)]
    o += [(tubo(.58, h), x, y, .4, c) for x, y, h, c in T]+[(tubo(.74, .22), x, y, .4+h, GR) for x, y, h, c in T]
    return o+[(cubo(2.4, 2.4, .3), 0, .3, 3.4, GR), (tubo(.85, .7), 0, .3, 3.7, OS), (bola(.72), 0, .3, 4.1, OC)]
out = root+'/assets/models/esculturas'; os.makedirs(out, exist_ok=True)
for n in names:
    clear(); mats = {}
    for i, (bm, x, y, z, c) in enumerate(globals()[n]()):
        paint(bm, 0); smooth(bm); o = obj_from_bm(bm, 'P%d_%d' % (i, c)); o.location = (x, y, z)
    export(f'{out}/{n}.glb'); tris = sum(len(p.vertices)-2 for o in bpy.data.objects for p in o.data.polygons)
    for o in list(bpy.data.objects):
        c = int(o.name.split('_')[1]); mats[c] = mats.get(c) or mat(COR[c], .55); o.data.materials.append(mats[c])
    d = Vector((-7, -9, 7)); scene(400, 400, 8.0, d+Vector((0, 0, 2.9)), bg=None); s = bpy.context.scene
    s.camera.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); s.cycles.samples = 32
    for l in bpy.data.lights: l.energy *= 1.3
    for m in mats.values(): m.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = 0
    s.render.filepath = f'{root}/assets/icons/esc_{n}.png'; bpy.ops.render.render(write_still=True); print('ESCULTURA', n, tris)
