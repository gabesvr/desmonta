# Cadeado, chave e corrente das fases 81 em diante -> assets/models/extras/
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/chave.py
# Deitados sobre a peça (a câmera olha quase de cima). UV 0 = cor do par, UV 1 = contorno escuro.
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
out = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../assets/models/extras')); os.makedirs(out, exist_ok=True)

def prisma(pts, z0, z1, quina=0., topo=.02, seg=5, borda=3):
    """polígono extrudado, com quinas e borda de cima arredondadas"""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, z0)) for x, y in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in r['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.z = z1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if quina: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z) > 1e-4], offset=quina, segments=seg, profile=.5, affect='EDGES')
    if topo: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if all(abs(v.co.z-z1) < 1e-5 for v in e.verts)], offset=topo, segments=borda, profile=.5, affect='EDGES')
    return bm

def ret(w, h, cx=0., cy=0.): return [(cx-w/2, cy-h/2), (cx+w/2, cy-h/2), (cx+w/2, cy+h/2), (cx-w/2, cy+h/2)]

def roda(n, r, cx=0., cy=0., giro=90., r2=None):
    p = []
    for i in range(n):
        a = math.radians(giro)+2*math.pi*i/n; p.append((cx+r*math.cos(a), cy+r*math.sin(a)))
        if r2: b = a+math.pi/n; p.append((cx+r2*math.cos(b), cy+r2*math.sin(b)))
    return p

def simbolo(k, r, z0, z1, cx=0., cy=0., topo=.012, seg=5, borda=3, lados=28):
    """0 bola, 1 triângulo, 2 quadrado, 3 estrela: o mesmo desenho no cadeado e na chave"""
    if k == 0: return prisma(roda(lados, r, cx, cy), z0, z1, 0, topo, seg, borda)
    if k == 1: return prisma(roda(3, r*1.42, cx, cy-r*.22), z0, z1, r*.28, topo, seg, borda)
    if k == 2: return prisma(ret(r*1.75, r*1.75, cx, cy), z0, z1, r*.22, topo, seg, borda)
    return prisma(roda(5, r*1.36, cx, cy-r*.05, 90, r*.70), z0, z1, r*.09, topo, min(seg, 3), borda)

def tubo(pts, r, fechado=False, seg=10):
    """cano que segue os pontos"""
    bm = bmesh.new(); an = []; n = len(pts); P = [Vector(p) for p in pts]; lado = None
    for i in range(n):
        d = (P[(i+1) % n]-P[i-1]) if fechado or 0 < i < n-1 else (P[1]-P[0] if i == 0 else P[-1]-P[-2])
        d.normalize()
        if lado is None: lado = d.orthogonal().normalized()
        lado = (lado-d*lado.dot(d)).normalized(); b = d.cross(lado)
        an.append([bm.verts.new(P[i]+(lado*math.cos(2*math.pi*j/seg)+b*math.sin(2*math.pi*j/seg))*r) for j in range(seg)])
    for i in range(n if fechado else n-1):
        for j in range(seg): bm.faces.new((an[i][j], an[i][(j+1) % seg], an[(i+1) % n][(j+1) % seg], an[(i+1) % n][j]))
    if not fechado: bm.faces.new(an[0]); bm.faces.new(an[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm

def achata(bm, z, k):
    for v in bm.verts: v.co.z = z+(v.co.z-z)*k
    return bm

# cadeado: corpo embaixo (tela), arco em cima; o arco é peça solta para abrir na animação
clear(); L = .13; Z = .13
arco = [(-.17, L-.08, Z)]+[(-.17*math.cos(math.pi*i/14), L+.06+.18*math.sin(math.pi*i/14), Z) for i in range(15)]+[(.17, L-.08, Z)]
join('Arco', [(achata(tubo(arco, .105), .05, .35), 1), (tubo(arco, .062), 0)])
cy = -.14
join('Corpo', [(prisma(ret(.74, .60, 0, cy), 0, .10, .17, .02), 1), (prisma(ret(.64, .50, 0, cy), .02, .25, .13, .05), 0)])
for k in range(4): join('Marca%d' % k, [(simbolo(k, .145, .235, .285, 0, cy), 1)])
export(out+'/cadeado.glb')

# chave: a cabeça tem a forma do símbolo, com o mesmo desenho escuro dentro
clear()
for k in range(4):
    hx = -.22; e = .05; parts = []
    for m, uv, z0, z1 in ((e, 1, 0, .09), (0, 0, .02, .21)):
        t = .02 if uv else .045; b = 1 if uv else 2   # o contorno escuro fica quase escondido: borda simples
        parts += [(simbolo(k, .25+m, z0, z1, hx, 0, t, 4, b, 24), uv), (prisma(ret(.50+m*2, .13+m*2, .22, 0), z0, z1-.012, .05+m*.5, t, 2, b), uv)]
        for x in (.24, .39): parts.append((prisma(ret(.10+m*2, .17+m*2, x, -.12), z0, z1-.02, .03+m*.5, t, 2, b), uv))
    parts.append((simbolo(k, .125, .20, .235, hx, 0, .012, 3, 1, 20), 1))
    join('Chave%d' % k, parts)
export(out+'/chave.glb')

# corrente: um pedaço de uma célula, no sentido X
clear(); parts = []
def elo(cx, deitado):
    a, b = .155, .085; p = []
    for i in range(16):
        t = 2*math.pi*i/16; c, s = math.cos(t), math.sin(t)
        x = (a-b)*(1 if c > 0 else -1)*(abs(c) > 1e-6)+b*c; y = b*s
        p.append((cx+x, y if deitado else 0, .06 if deitado else .06+y*.6))
    return tubo(p, .036, True, 6)
for x, d in ((-.375, True), (-.125, False), (.125, True), (.375, False)): parts.append((elo(x, d), 0))
join('Corrente', parts); export(out+'/cadeado_corrente.glb')
print('EXTRAS ok')
