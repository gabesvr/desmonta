import sys, os, json; sys.path.insert(0, os.path.dirname(__file__))
from common import *
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
i0, n = map(int, sys.argv[sys.argv.index('--')+1:][:2])
lista = list(enumerate(json.load(open(root+"/levels/levels.json"))))
lista += [(1000+i, l) for i, l in enumerate(json.load(open(root+"/levels/desafio.json")))]   # modo Desafio: 1001 em diante
for i, l in lista:
    if i % n != i0 or ('--novos' in sys.argv and os.path.exists(f'{root}/assets/models/trays/{i+1}.glb')): continue
    clear(); W, H = l['w'], l['h']; cells = [(x, y) for y in range(H) for x in range(W) if l['cells'][y][x] == '.']
    hole = any(l["cells"][y][x] == "#" and 0 < x < W-1 and 0 < y < H-1 and all(l["cells"][y+b][x+a] is not None for a, b in ((0, 1), (1, 0))) for y in range(H) for x in range(W))
    outer = obj_from_bm(slab(cells, -.36, -.35, .40, .06 if hole else .10, .04 if hole else .05, 4, W/2, H/2, True), 'outer')
    def sub(o):
        m = outer.modifiers.new('b', 'BOOLEAN'); m.operation = 'DIFFERENCE'; m.solver = 'EXACT'; m.object = o
        bpy.context.view_layer.objects.active = outer; outer.select_set(True); bpy.ops.object.modifier_apply(modifier='b'); bpy.data.objects.remove(o)
    sub(obj_from_bm(slab(cells, -.03, 0, 2, .05, 0, 3, W/2, H/2, True), 'in'))
    for g in l['gates']:
        bm = bmesh.new(); a, b, ln, s = g['a'], g['a']+g['len'], g['line'], g['side']
        if s == 0: r = (a, b, ln-.6, ln+.2)
        elif s == 2: r = (a, b, ln+.8, ln+1.6)
        elif s == 3: r = (ln-.6, ln+.2, a, b)
        else: r = (ln+.8, ln+1.6, a, b)
        box(bm, r[0]-W/2, r[1]-W/2, -r[3]+H/2, -r[2]+H/2, 0, 2, 0); sub(obj_from_bm(bm, 'g'))
    bm = bmesh.new(); bm.from_mesh(outer.data); smooth(bm, 35); uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        fl = f.normal.z > .9 and abs(f.calc_center_median().z) < .01
        for lp in f.loops: lp[uv].uv = (1 if fl else 0, .5)
    area = sum(f.calc_area() for f in bm.faces if f.normal.z > .9 and abs(f.calc_center_median().z) < .01); low = sum(f.calc_area() for f in bm.faces if f.normal.z > .9 and abs(f.calc_center_median().z-.4) < .01)
    print("BANDEJA", i+1, "ok" if area > len(cells)*.97 and low > .5 else "QUEBRADA", round(area, 1), len(cells), round(low, 1))
    bm.to_mesh(outer.data); bm.free(); export(f'{root}/assets/models/trays/{i+1}.glb')
