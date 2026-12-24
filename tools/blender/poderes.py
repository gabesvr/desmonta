# Poderes em 3D, no material fosco da Maquete: usados no botão e no efeito em cima do tabuleiro.
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/poderes.py -- hammer magnet freeze hint
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
_a = sys.argv; names = _a[_a.index('--')+1:]; sys.argv = _a[:_a.index('--')+1]
exec(open(os.path.join(os.path.dirname(__file__), 'icons.py')).read().split("\nfor n in which:")[0])
OX, OC, CO, OS, GR, AG = 'B5341F', 'E6B22E', '2560AD', 'ECE3CF', '2B3840', '6FB7C6'
def cubo(x0, x1, y0, y1, z0, z1, h, bev=.05, rot=None):
    b = bmesh.new(); box(b, x0, x1, y0, y1, z0, z1, bev, 3); return add(b, mat(h, .5), rot)
def prisma(p, z0, z1, h, bev=.05):
    b = bmesh.new(); f = b.faces.new([b.verts.new((x, y, z0)) for x, y in p]); r = bmesh.ops.extrude_face_region(b, geom=[f])
    for v in r['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.z = z1
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); es = [e for e in b.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .8]
    bmesh.ops.bevel(b, geom=es, offset=bev, segments=3, profile=.5, affect='EDGES'); return add(b, mat(h, .5))
for n in names:
    clear()
    if n == 'hammer':
        cubo(-.12, .12, -1.3, .4, -.12, .12, OC, .04); cubo(-.13, .13, -1.36, -1.0, -.13, .13, GR, .04)
        cubo(-.6, .6, .25, .95, -.35, .35, OX)
        for s in (-1, 1): cubo(min(s*.56, s*.86), max(s*.56, s*.86), .17, 1.03, -.43, .43, GR)
        group((-28, 28, -35)); scene(320, 320, 2.9)
    elif n == 'magnet':
        N = 28; arc = lambda r: [(r*math.cos(math.pi*i/N), r*math.sin(math.pi*i/N)) for i in range(N+1)]
        prisma([(.9, -.45)]+arc(.9)+[(-.9, -.45), (-.36, -.45)]+arc(.36)[::-1]+[(.36, -.45)], -.26, .26, OX)
        for s in (-1, 1): cubo(min(s*.36, s*.9), max(s*.36, s*.9), -.92, -.47, -.26, .26, OS)
        group((-30, 24, 165)); scene(320, 320, 2.5)
    elif n == 'freeze':
        for k in range(3):
            g = math.radians(60*k); b = bmesh.new(); box(b, -.11, .11, -1.05, 1.05, -.14, .14, .04, 2)
            for s in (-1, 1):
                for a in (-1, 1):
                    t = bmesh.new(); box(t, -.085, .085, 0, .46, -.12, .12, .035, 2)
                    bmesh.ops.transform(t, matrix=Matrix.Translation((0, s*.5, 0)) @ Matrix.Rotation(math.radians(a*52+(0 if s > 0 else 180)), 4, 'Z'), verts=t.verts[:])
                    m = bpy.data.meshes.new('t'); t.to_mesh(m); t.free(); b.from_mesh(m)
            bmesh.ops.transform(b, matrix=Matrix.Rotation(g, 4, 'Z'), verts=b.verts[:]); add(b, mat(AG, .4))
        prisma([(.34*math.cos(math.pi*i/3), .34*math.sin(math.pi*i/3)) for i in range(6)], -.2, .24, CO, .04)
        group((-30, 24, 0)); scene(320, 320, 2.4)
    elif n == 'hint':
        # lâmpada: bulbo em ocre, rosca em grafite; feita em pé no eixo Z e deitada para a câmera
        p = [(0, 1.62)]+[(.72*math.sin(math.pi*i/20), .9+.72*math.cos(math.pi*i/20)) for i in range(1, 15)]+[(.34, .12), (.34, 0)]
        add(L(p+[(0, 0)]), mat(OC, .38), (-90, 0, 0)); add(L([(0, 0), (.4, 0), (.42, -.04), (.42, -.14), (.36, -.18), (.36, -.22), (.42, -.26), (.42, -.36), (.36, -.4), (.36, -.44), (.4, -.48), (.4, -.54), (.2, -.7), (0, -.7)]), mat(GR, .5), (-90, 0, 0))
        for o in bpy.data.objects: o.location = (0, -.45, 0)
        group((22, 14, -14)); scene(320, 320, 2.75)
    for m in bpy.data.materials: m.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = .12 if n == 'hint' else 0
    for l in bpy.data.lights: l.energy *= 1.1
    render(n)
