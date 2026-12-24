# Caixote de madeira: inteiro, gasto, quase quebrado e a tábua solta que voa quando quebra.
# blender -b --factory-startup --python-exit-code 1 -P tools/blender/caixote.py
# UV.x escolhe o tom numa paleta de 8 (a mesma ordem de TONES em scripts/extras/caixote.gd).
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
CLARO, MEIO, ESCURO, MOLDURA, FUNDO, FERRO, PREGO = [(k+.5)/8 for k in range(7)]
R, H = .46, .50          # meia largura e altura: mais baixo que as peças (.56), sem pinos

def poly(pts, z0, z1, bev=.018):
    """prisma de um contorno qualquer, com a borda de cima arredondada"""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, z0)) for x, y in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in r['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.z = z1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if all(abs(v.co.z-z1) < 1e-5 for v in e.verts)], offset=bev, segments=2, profile=.5, affect='EDGES')
    return bm
def turn(bm, ang, about=(0, 0, 0), axis='Z'):
    c = Vector(about); bmesh.ops.transform(bm, matrix=Matrix.Translation(c) @ Matrix.Rotation(math.radians(ang), 4, axis) @ Matrix.Translation(-c), verts=bm.verts[:]); return bm
def solid(*a, **k):
    bm = bmesh.new(); box(bm, *a, **k); return bm

def podar(o):
    """apaga as faces que nenhum ângulo de cima enxerga (o miolo das tábuas eram dois terços do peso)"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update(); t = BVHTree.FromBMesh(bm)
    dirs = [Vector((math.cos(a)*s, math.sin(a)*s, c)) for a in [k*math.pi/8 for k in range(16)] for s, c in ((.985, .17), (.8, .6), (.4, .917))]+[Vector((0, 0, 1))]
    def seen(f):
        c = f.calc_center_median(); pts = [c]+[v.co.lerp(c, .12) for v in f.verts]
        return any(d.dot(f.normal) > .01 and t.ray_cast(p+f.normal*2e-4, d)[0] is None for p in pts for d in dirs)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not seen(f)], context="FACES"); bm.to_mesh(o.data); bm.free(); return o

def plank(x0, x1, y0, y1, z0, z1, crack=None, gap=.05):
    """tábua deitada em X; crack = onde ela partiu: vira dois pedaços com ponta em zigue-zague"""
    if crack is None: return [poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1)]
    n = 4; zig = [(crack+(.035 if k % 2 else -.035), y0+(y1-y0)*k/n) for k in range(n+1)]
    left = [(x0, y0)]+[(x-gap/2, y) for x, y in zig]+[(x0, y1)]
    right = [(x1, y1)]+[(x+gap/2, y) for x, y in reversed(zig)]+[(x1, y0)]
    return [poly(left, z0, z1, .010), poly(right, z0, z1, .010)]

def crate(name, wear):
    parts = [(solid(-R+.05, R-.05, -R+.05, R-.05, .0, H-.10, .02, 1), FUNDO)]
    # tampa: quatro tábuas; as rachaduras ficam dos lados, para o número continuar limpo no meio
    ys = [-.345, -.1725, 0, .1725, .345]; tone = [CLARO, MEIO, CLARO, MEIO]
    crack = {0: {}, 1: {0: (.15, .075), 2: (-.225, .06), 3: (.19, .075)}, 2: {0: (.10, .13), 1: (-.235, .11), 2: (.235, .11), 3: (-.12, .13)}}[wear]
    tilt = {0: {}, 1: {0: (-2, 2), 3: (2, -3)}, 2: {0: (-7, 6), 1: (0, 4), 2: (4, 0), 3: (7, -6)}}[wear]
    for k in range(4):
        c = crack.get(k); bits = plank(-.35, .35, ys[k]+.010, ys[k+1]-.010, H-.12, H-.035, *(c or ()))
        for j, b in enumerate(bits):
            if k in tilt and len(bits) == 2: turn(b, tilt[k][j], (-.35 if j == 0 else .35, (ys[k]+ys[k+1])/2, H))
            if wear == 2: bmesh.ops.translate(b, vec=(0, 0, .007*(k % 2)+.003*j), verts=b.verts[:])      # tortas, encostariam no mesmo plano
            parts.append((b, tone[k]))
    # laterais: três tábuas em pé de cada lado, entre os cantos
    for s in range(4):
        for k in range(3):
            if wear == 2 and (s, k) in ((0, 1), (1, 0), (3, 2)): continue      # tábuas que já caíram
            z0 = .055+k*.125; b = solid(-R+.07, R-.07, -R+.02, -R+.08, z0, z0+.112, .014, 1)
            if wear and (s, k) in ((0, 2), (2, 1)): turn(b, 5*wear, (-.3, -R, z0), 'Y')
            parts.append((turn(b, 90*s), [MEIO, CLARO, ESCURO][(k+s) % 3]))
    # moldura de cima e cantoneiras de ferro com prego: diz "pregado aqui", não "arraste"
    for s in range(4):
        q, p = (.126, .092) if s % 2 else (0, 0)      # as traves dos lados encaixam de topo nas outras: cruzadas no mesmo plano, piscavam
        parts.append((turn(solid(-R+q, R-q, -R, -R+.125, H-.13, H, .028, 2), 90*s), MOLDURA))
        parts.append((turn(solid(-R+.005+p, R-.005-p, -R+.005, -R+.09, 0, .07, .018, 1), 90*s), MOLDURA))
    for s in range(4):
        loose = wear == 2 and s in (1, 2)
        if loose: continue                                                   # cantoneiras que já se foram
        q = .20; L = [(-R-.012, -R-.012), (-R+q, -R-.012), (-R+q, -R+.105), (-R+.105, -R+.105), (-R+.105, -R+q), (-R-.012, -R+q)]
        iron = poly(L, H-.17, H+.018, .014)
        es = [e for e in iron.edges if abs(e.verts[0].co.z-e.verts[1].co.z) > .05 and all((v.co.x+R)**2+(v.co.y+R)**2 < .003 for v in e.verts)]
        if es: bmesh.ops.bevel(iron, geom=es, offset=.05, segments=2, profile=.5, affect='EDGES')
        parts.append((turn(iron, 90*s), FERRO))
        for x, y in ((-R+.145, -R+.047), (-R+.047, -R+.145)):
            n = bmesh.new(); lathe(n, [(.026, H+.012), (.022, H+.032), (0, H+.038)], x, y, 6); parts.append((turn(n, 90*s), PREGO))
    return podar(join(name, parts))

for w in range(3):
    clear(); crate('Caixote', w); export(f'{root}/assets/models/extras/caixote_{w}.glb')
clear(); bits = plank(-.36, .30, -.085, .085, -.035, .035, .20, 0)       # só o pedaço grande: ponta lascada
bits[1].free(); n = bmesh.new(); lathe(n, [(.026, .034), (.024, .048), (0, .054)], -.29, 0, 8)
join('Tabua', [(bits[0], CLARO), (n, PREGO)]); export(f'{root}/assets/models/extras/caixote_tabua.glb')
clear(); L = [(-.11, -.11), (.11, -.11), (.11, 0), (0, 0), (0, .11), (-.11, .11)]
join('Ferro', [(poly(L, -.03, .03, .012), FERRO)]); export(f'{root}/assets/models/extras/caixote_ferro.glb')
print('CAIXOTE ok')
