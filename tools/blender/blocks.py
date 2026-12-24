import sys, os, json; sys.path.insert(0, os.path.dirname(__file__))
from common import *
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
import glob
shapes = {tuple(sorted(map(tuple, b['s']))) for l in json.load(open(root+'/levels/levels.json')) + [json.load(open(p)) for p in glob.glob(root+'/levels/novas/*.json')] for b in l['blocks']}
shapes |= {((0,0),), ((0,0),(1,0)), ((0,0),(0,1)), ((0,0),(1,0),(0,1),(1,1))}
# formatos das fases 81 a 200 (os mesmos de novaS em tools/gen.cpp)
for f in (("## "," # "," ##",),(" ##"," # ","## ",),("#  ","## "," ##",),("  #"," ##","## ",),("###"," # "," # ",),(" # "," # ","###",),("#  ","###","#  ",),("  #","###","  #",),("# #","###","# #",),("###"," # ","###",),("##","##","# ",),("##","##"," #",),("###","## ",),("###"," ##",),("####"," #  ",),("####","  # ",),("# ","##","# ","# ",),(" #","##"," #"," #",),("####","#   ",),("####","   #",),("####","#  #",),("##","# ","# ","##",),(" ##","## "," # ",),("## "," ##"," # ",)): shapes.add(tuple(sorted((x, y) for y, r in enumerate(f) for x, c in enumerate(r) if c == "#")))
def block(s, name):
    w = max(x for x, y in s)+1; h = max(y for x, y in s)+1
    body = slab(s, .03, 0, .56, .13, .06, 4, w/2, h/2)
    st = bmesh.new()
    for x, y in s:
        for a in (.25, .75):
            for b in (.25, .75): stud(st, x+a-w/2, -(y+b)+h/2, .555)
    return join(name, [(body, 0), (st, 1)])
for s in shapes:
    k = '_'.join('%d%d' % c for c in s)
    if '--novos' in sys.argv and os.path.exists(f'{root}/assets/models/blocks/{k}.glb'): continue
    clear(); block(s, 'b'); export(f'{root}/assets/models/blocks/{k}.glb')
if '--novos' in sys.argv: print('BLOCOS', len(shapes)); sys.exit(0)
def arrow_bm(pts, z0, z1, bev=.02):
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, z0)) for x, y in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in r['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.z = z1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if all(abs(v.co.z-z1) < 1e-5 for v in e.verts)], offset=bev, segments=2, affect='EDGES')
    return bm
# portas: saída para -Y do Blender (= +Z no Godot), origem no meio da borda
for L in (1, 2, 3, 4):
    clear(); H = L/2
    fr = bmesh.new()
    box(fr, -H+.0, -H+.11, -1.02, -.02, -.1, .86, .045); box(fr, H-.11, H, -1.02, -.02, -.1, .86, .045)
    box(fr, -H, H, -1.05, -.48, -.1, .92, .09, 4)
    dark = bmesh.new(); box(dark, -H+.05, H-.05, -.95, .0, -.12, .02, 0)
    arr = bmesh.new(); parts = [(fr, 0), (dark, .5)]
    n = max(1, L)
    for i in range(n):
        cx = -H+(i+.5)*L/n
        parts.append((arrow_bm([(cx-.2, -.66), (cx, -.89), (cx+.2, -.66)], .90, .955, .015), 1))
    join('Frame', parts)
    ro = bmesh.new(); seg = 12; R = .15
    lathe(ro, [(0, -H+.12), (R, -H+.12), (R, H-.12), (0, H-.12)], 0, 0, seg)
    from mathutils import Matrix
    bmesh.ops.transform(ro, matrix=Matrix.Rotation(math.radians(90), 4, 'Y'), verts=ro.verts[:])
    teeth = bmesh.new(); nt = L*5
    for i in range(nt):
        for k in range(5):
            a = 2*math.pi*(k+(i % 2)*.5)/5; x = -H+.17+(i+.5)*(L-.34)/nt
            t = bmesh.new(); bmesh.ops.create_cone(t, cap_ends=True, segments=4, radius1=.075, radius2=.02, depth=.13)
            bmesh.ops.transform(t, matrix=Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(a, 4, 'X') @ Matrix.Translation((0, 0, R+.05)), verts=t.verts[:])
            m = bpy.data.meshes.new('t'); t.to_mesh(m); t.free(); teeth.from_mesh(m)
    r = join('Roller', [(ro, .5), (teeth, .75)]); r.location = (0, -.25, .52)
    export(f'{root}/assets/models/gate_{L}.glb')
    clear(); sh = bmesh.new(); box(sh, -H+.06, H-.06, -.50, .02, .0, .90, .05)
    join('Shutter', [(sh, 0)]); export(f'{root}/assets/models/shutter_{L}.glb')
clear(); body = slab([(0, 0)], .0, 0, .55, .13, .07, 3, .5, .5, True); st = bmesh.new(); stud(st, 0, 0, .54, 2.); join('crumb', [(body, 0), (st, 1)]); export(root+'/assets/models/crumb.glb')
clear(); a = arrow_bm([(-.46, 0), (-.22, -.24), (-.22, -.09), (.22, -.09), (.22, -.24), (.46, 0), (.22, .24), (.22, .09), (-.22, .09), (-.22, .24)], 0, .07); join('arrow', [(a, 1)]); export(root+'/assets/models/arrow.glb')
print('BLOCOS', len(shapes))
