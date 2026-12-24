# Marca da casca tripla: um alvo em degraus. De fora para dentro, a ordem em que as cores saem:
# Base = cor do corpo, Ring = cor dos pinos, Core = última cor. Origem no topo da peça (z = .56).
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from common import *
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
os.makedirs(root+'/assets/models/extras', exist_ok=True); clear()
# a base cobre os quatro pinos da célula, com um sulco onde o anel encaixa
base = slab([(0, 0)], .035, -.02, .155, .20, .045, 6, .5, .5); join('Base', [(base, 0)])
# anel gordinho com vão no meio; o vão fica escuro para separar as cores parecidas
def ring(prof, seg=36):
    bm = bmesh.new(); lathe(bm, prof, 0, 0, seg); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
join('Groove', [(ring([(.415, .150), (.415, .161), (.0, .161)]), 0)])
join('Ring', [(ring([(.385, .150), (.385, .205), (.375, .228), (.352, .240), (.268, .240), (.247, .228), (.238, .205), (.238, .150)]), 0)])
# o miolo é uma pastilha abaulada, mais alta que tudo
join('Core', [(ring([(.200, .150), (.200, .230), (.190, .262), (.160, .286), (.105, .302), (.0, .308)]), 0)])
export(root+'/assets/models/extras/tripla.glb')
print('TRIPLA', {o.name: len(o.data.polygons) for o in bpy.context.collection.objects})
