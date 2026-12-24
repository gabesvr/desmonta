# Tapete colorido: um quarto de célula por peça, em cinco casos de vizinhança, e o losango do meio.
# blender -b --factory-startup -P tools/blender/tapete.py   ->  assets/models/extras/tapete.glb
# UV.x: 0 = pano, .5 = friso, 1 = franja, .75 = losango
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
EDGE, R = .10, .15          # onde acaba o pano; raio da quina
Z, RIM = .022, .036         # altura do pano e do friso: a peça parada cobre tudo
def line(kind, d, n=6):
    """contorno do quarto de cima à direita (centro da célula em 0,0), recuado d da borda"""
    e = .5-d
    if kind == 'topo': return [(0, e), (.5, e)]           # borda só em cima
    if kind == 'lado': return [(e, .5), (e, 0)]           # borda só à direita
    if kind == 'quina':                                   # quina para fora
        r = max(.02, R-(d-EDGE)); c = e-r
        return [(0, e)]+[(c+r*math.sin(a), c+r*math.cos(a)) for a in (math.pi/2*i/n for i in range(n+1))]+[(e, 0)]
    return [(.5-d*math.cos(a), .5-d*math.sin(a)) for a in (math.pi/2*i/n for i in range(n+1))]   # quina para dentro
def cloth(kind):
    bm = bmesh.new()
    if kind == 'cheio': p = [(0, 0), (.5, 0), (.5, .5), (0, .5)]; out = []
    else:
        out = line(kind, EDGE)
        p = {'topo': [(.5, 0), (0, 0)], 'lado': [(0, 0), (0, .5)], 'quina': [(0, 0)], 'dentro': [(.5, 0), (0, 0), (0, .5)]}[kind]
        p = out+p
    f = bm.faces.new([bm.verts.new((x, y, Z)) for x, y in p]); f.normal_update()
    if f.normal.z < 0: f.normal_flip()
    ribbon(bm, [out, out], [Z, 0]) if out else None
    return bm
def ribbon(bm, lines, zs):
    """faixas entre contornos com o mesmo número de pontos"""
    rows = [[bm.verts.new((x, y, z)) for x, y in l] for l, z in zip(lines, zs)]
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)-1): bm.faces.new((a[i], a[i+1], b[i+1], b[i]))
def rim(kind):
    bm = bmesh.new(); d = [EDGE+.015, EDGE+.028, EDGE+.072, EDGE+.085]
    ribbon(bm, [line(kind, x) for x in d], [Z-.002, RIM, RIM, Z-.002]); up(bm); return bm
def up(bm):
    bm.normal_update()
    for f in bm.faces:
        if f.normal.z < 0: f.normal_flip()
def fringe(kind):
    """fios curtos em volta do pano, sem sair da célula"""
    bm = bmesh.new()
    def thread(x, y, side):
        a, b = (.021, (.5-EDGE-.01, .5-.025))
        p = [(x-a, b[0]), (x+a, b[0]), (x+a*.75, b[1]), (x-a*.75, b[1])] if side == 'topo' else [(b[0], y-a), (b[0], y+a), (b[1], y+a*.75), (b[1], y-a*.75)]
        lo = [bm.verts.new((*q, 0)) for q in p]; hi = [bm.verts.new((*q, .016)) for q in p]
        bm.faces.new(hi)
        for i in range(4): bm.faces.new((lo[i], lo[(i+1) % 4], hi[(i+1) % 4], hi[i]))
    lim = .5-EDGE-R+.06 if kind == 'quina' else .5
    for i in range(6):
        t = .0417+i*.0833
        if t > lim: continue
        if kind in ('topo', 'quina'): thread(t, 0, 'topo')
        if kind in ('lado', 'quina'): thread(0, t, 'lado')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def diamond(r, z0, z1, hole=0):
    bm = bmesh.new(); q = [(0, 1), (1, 0), (0, -1), (-1, 0)]
    ls = [[(x*k, y*k) for x, y in q+q[:1]] for k in ([r+.015, r, hole+.012, hole] if hole else [r+.015, r, 0.001])]
    ribbon(bm, ls, [z0, z1, z1, z0] if hole else [z0, z1, z1]); up(bm); return bm
clear()
for k in ('topo', 'lado', 'quina', 'dentro', 'cheio'):
    parts = [(cloth(k), 0)]
    if k != 'cheio': parts.append((rim(k), .5))
    if k in ('topo', 'lado', 'quina'): parts.append((fringe(k), 1))
    join('Q_'+k, parts)
join('Losango', [(diamond(.20, Z-.002, RIM, .125), .75), (diamond(.06, Z-.002, RIM), .75)])
export(root+'/assets/models/extras/tapete.glb')
print('TAPETE', sum(len(o.data.polygons) for o in bpy.data.objects), 'faces')
