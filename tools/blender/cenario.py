# Cenário da Maquete, no espírito construtivista: disco, anel, viga e esfera. Um só acento de cor, para não confundir com as portas.
#   blender -b --factory-startup --python-exit-code 1 -P tools/blender/cenario.py
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
from mathutils import Matrix
out = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../assets/models/cenario')); os.makedirs(out, exist_ok=True)
GESSO, OXIDO, OCRE, COBALTO, VERDE, OSSO, GRAFITE = [(k+.5)/8 for k in range(7)]
def move(bm, x=0, y=0, z=0, giro=0, tomba=0):
    if tomba: bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.radians(tomba), 3, 'X'), verts=bm.verts[:])
    if giro: bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.radians(giro), 3, 'Z'), verts=bm.verts[:])
    bmesh.ops.translate(bm, vec=(x, y, z), verts=bm.verts[:]); return bm
def torno(p, seg=64):
    bm = bmesh.new(); lathe(bm, p, 0, 0, seg); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def disco(r, h): return torno([(0, h), (r-.04, h), (r, h-.04), (r, 0), (0, 0)])
def anel(a, b, h): return torno([(a, 0), (a, h-.03), (a+.03, h), (b-.03, h), (b, h-.03), (b, 0), (a, 0)])
def viga(w, d, h):
    bm = bmesh.new(); box(bm, -w/2, w/2, -d/2, d/2, 0, h, .02, 2); return bm
def meia(r, h, s=40):
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((r*math.cos(math.pi*i/s), r*math.sin(math.pi*i/s), 0)) for i in range(s+1)]); e = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in e['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.z = h
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); return bm
def bola(x, y, z, r):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=18, radius=r); return move(bm, x, y, z)
# fase: acima e abaixo do tabuleiro, tudo baixo e deitado
clear(); join('Alto', [(move(disco(1.15, .16), -2.1, .1), OSSO), (move(anel(.78, .98, .3), 2.2, .25), GESSO), (move(viga(7.2, .13, .13), 0, .1, .3, 9), GRAFITE), (move(viga(.62, .62, .2), .25, .62, 0, 24), GESSO), (bola(-1.55, .3, .5, .3), OXIDO)])
join('Baixo', [(move(meia(1.0, .18), -2.7, -.5, 0, 24), OSSO), (move(viga(3.0, .1, .1), -2.3, -.1, .24, -24), GRAFITE), (move(anel(.42, .56, .22), 2.9, 0), GESSO), (bola(2.9, 0, .2, .2), OXIDO)]); export(out+'/fase.glb')
# tela inicial: um sol claro de pé, cortado por uma viga, e um anel no chão
clear(); join('Fundo', [(move(disco(2.1, .3), .8, 5.2, 2.15, 0, 90), OCRE), (move(viga(15, .16, .16), 0, 4.6, 0), GRAFITE), (move(anel(3.5, 3.72, .1), 0, .1), GRAFITE), (move(viga(.16, .16, 3.3), -2.9, 4.6), GRAFITE), (bola(-2.9, 4.6, 3.5, .3), OXIDO)]); export(out+'/casa.glb')
print('CENARIO ok')
