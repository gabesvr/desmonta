# Cenário da Maquete: arcos da fase e a casa da tela inicial (escultura que se desmonta).
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/cenario.py
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
out = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../assets/models/cenario')); os.makedirs(out, exist_ok=True)
GESSO, OXIDO, OCRE, COBALTO, VERDE, OSSO, GRAFITE = [(k+.5)/8 for k in range(7)]
def move(bm, x=0, y=0, z=0): bmesh.ops.translate(bm, vec=(x, y, z), verts=bm.verts[:]); return bm
def cubo(*a, bev=.02):
    bm = bmesh.new(); box(bm, *a, bev, 2); return bm
def arco(x, y, z, w, h, d, r):
    s = 20; alt = h*.52; p = [(-w/2, 0), (-r, 0)]+[(-r*math.cos(math.pi*i/s), alt+r*math.sin(math.pi*i/s)) for i in range(s+1)]+[(r, 0), (w/2, 0), (w/2, h), (-w/2, h)]
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((a, -d/2, b)) for a, b in p]); e = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in e['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.y = d/2
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); return move(bm, x, y, z)
def escada(x, y, z, n, w, s):
    bm = bmesh.new()
    for i in range(n): box(bm, x+i*s-s/2, x+i*s+s/2, y-w/2, y+w/2, z, z+s*(i+1), .012, 1)
    return bm
def coluna(x, y, z, r, h, seg=28):
    bm = bmesh.new(); lathe(bm, [(0, z+h), (r-.03, z+h), (r, z+h-.03), (r, z)], x, y, seg); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def bola(x, y, z, r):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=18, radius=r); return move(bm, x, y, z)
# fase: fileira de cinco arcos, de frente para o tabuleiro, e os volumes soltos de baixo
clear(); join('Arcos', [(arco(x, 0, 0, 1.45, h, .7, .42), GESSO) for x, h in ((-3, 1.5), (-1.5, 2), (0, 1.4), (1.5, 1.9), (3, 1.6))]+[(cubo(-3.9, 3.9, -.6, .5, -.12, .0), GESSO)])
join('Volumes', [(escada(-3.2, 0, 0, 5, .9, .2), GESSO), (coluna(2.9, .1, 0, .25, 1.0), GESSO), (bola(2.9, .1, 1.27, .28), OXIDO), (coluna(2.2, -.1, 0, .2, .6), GESSO)]); export(out+'/fase.glb')
# casa: fundo parado e as nove peças, cada uma com a origem no meio da própria base
clear(); g = [(arco(x, 4.6+.3*(i % 2), 0, 2.15, h, .9, .62), GESSO) for i, (x, h) in enumerate(((-4.4, 5.2), (-2.2, 4.2), (0, 5.8), (2.2, 4.6), (4.4, 5.4)))]
g += [(escada(-3.3, 1.4, 0, 6, 1.6, .3), GESSO), (escada(2.6, 1.9, 0, 7, 1.6, .32), GESSO), (coluna(3.3, .2, 0, .35, 2.6), GESSO), (coluna(-3.1, -.6, 0, .35, 1.7), GESSO), (bola(3.3, .2, 3.02, .42), OCRE), (bola(-3.1, -.6, 2.06, .36), VERDE)]
join('Fundo', g)
B = [(4, 4, .5), (1, 3, 2.4), (3, 1, 1.2), (2, 1, 1), (1, 1, 2.2), (2, 2, .6), (1.4, 1, .8), (1, 2.2, .7), (1, 1, 1)]
for i, (w, d, h) in enumerate(B): join('Peca%d' % i, [(cubo(-w/2+.015, w/2-.015, -d/2+.015, d/2-.015, 0, h-.02, bev=.035), 0)])
join('Miudos', [(escada(-.7, -1.45, .48, 4, .9, .2), OSSO)]+[(coluna(1.2+i*.3, -1.5, .48, .09, 1.1, 18), OSSO) for i in range(3)]+[(bola(1.55, .55, .78, .3), OXIDO)]); export(out+'/casa.glb')
print('CENARIO ok')
