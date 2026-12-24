# Roupinhas do mascote: blender -b --factory-startup -P tools/blender/hats.py -- laco bone oculos fones coroa
# Mesma câmera do mascote, com 200 px a mais em cima para o chapéu caber (640x760).
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
_a = sys.argv; hats = _a[_a.index('--')+1:]; sys.argv = _a[:_a.index('--')+1]
exec(open(os.path.join(os.path.dirname(__file__), 'mascot.py')).read().split("\nfor n in which:")[0])
TOP = .83; F = -.485
def rbox(m, x0, x1, y0, y1, z0, z1, bev, rot=None, loc=(0, 0, 0)):
    b = bmesh.new(); box(b, x0, x1, y0, y1, z0, z1, bev, 5); return add(b, m, rot, loc)
# perfil suave: pontos extras por Catmull-Rom, para a silhueta não ficar facetada
def soft(p, k=6):
    q = [p[0]]+list(p)+[p[-1]]; r = []
    for i in range(1, len(q)-2):
        for j in range(k):
            t = j/k; r.append(tuple(max(0, .5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)) for a, b, c, d in zip(q[i-1], q[i], q[i+1], q[i+2])))
    return r+[p[-1]]
def wear(n):
    if n == 'laco':
        m = mat('E8264F', .4); d = mat('B8143A', .45); x, z = .50, TOP+.10
        for s in (-1, 1):
            b = bmesh.new()   # asa: cone achatado de ponta arredondada
            lathe(b, soft([(0, 0), (.10, .02), (.20, .14), (.27, .30), (.25, .42), (.15, .47), (0, .48)]), 0, 0, 56); o = add(b, m, (0, s*78, 0), (x, F+.10, z)); o.scale = (1, .55, 1)
        ball(d, (x, F+.03, z), (.115, .12, .125))
    elif n == 'bone':
        m = mat('2A7DE1', .5); w = mat('F6F3EC', .5)
        b = bmesh.new(); lathe(b, soft([(.60, 0), (.605, .06), (.595, .18), (.53, .36), (.40, .49), (.20, .565), (0, .585)]), 0, 0, 72); o = add(b, m, None, (0, 0, TOP-.11)); o.scale = (1, .93, 1)
        b = bmesh.new(); lathe(b, [(0, .0), (.54, .0), (.565, .012), (.575, .03), (.565, .048), (.54, .06), (0, .065)], 0, 0, 72); o = add(b, m, (12, 0, 0), (0, -.50, TOP-.09)); o.scale = (1, .80, 1)
        ball(w, (0, 0, TOP+.475), (.06, .06, .04)); ball(w, (0, -.505, TOP+.15), (.13, .035, .13), (-16, 0, 0))
    elif n == 'oculos':
        k = mat('22252E', .15); g = mat('3B2A63', .05); g.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = 1
        for s in (-1, 1):
            b = bmesh.new(); lathe(b, [(.21, 0), (.215, .03), (.24, .055), (.275, .055), (.295, .03), (.295, 0)], 0, 0, 56); add(b, k, (90, 0, 0), (s*.40, F-.055, .09))
            b = bmesh.new(); lathe(b, soft([(0, .052), (.12, .049), (.23, .035)]), 0, 0, 48); add(b, g, (90, 0, 0), (s*.40, F-.055, .09)); rbox(glow("FFFFFF", .9), -.016, .016, -.004, .004, -.075, .075, .003, (0, 35, 0), (s*.40-.06, F-.112, .15))
            curve([(s*.67, F-.045, .12)]+[(s*(.68+.335*math.sin(a)), -.185-.335*math.cos(a), .13) for a in (.35, .75, 1.15, 1.57)]+[(s*1.015, .15, .13)], .032, k)   # a haste contorna o canto
        curve([(-.13, F-.075, .11), (0, F-.085, .145), (.13, F-.075, .11)], .034, k)
    elif n == 'fones':
        k = mat('F6F3EC', .4); p = mat('8A4DE0', .45); d = mat('5B2CA8', .6)
        pts = [(1.09*math.copysign(abs(math.cos(a))**.5, math.cos(a)), 0, .05+1.05*math.sin(a)**.5) for a in [math.pi*i/16 for i in range(17)]]; curve(pts, .062, k)
        for s in (-1, 1):
            b = bmesh.new(); lathe(b, soft([(0, 0), (.22, 0), (.29, .03), (.31, .09), (.29, .16), (.22, .20), (0, .20)]), 0, 0, 72); add(b, p, (0, s*90, 0), (s*.985, -.02, .02))
            b = bmesh.new(); lathe(b, [(0, .19), (.13, .19), (.14, .205), (.13, .22), (0, .225)], 0, 0, 56); add(b, d, (0, s*90, 0), (s*.985, -.02, .02))
    elif n == 'coroa':
        g = mat('FFC21A', .2, .35); b = bmesh.new(); N = 140; R = .56; rows = []
        for i in range(N):
            a = 2*math.pi*i/N; t = abs(((i/N*7) % 1)*2-1); h = .20+.30*t; ca, sa = math.cos(a), math.sin(a)
            rows.append([b.verts.new(((R+o)*ca, (R+o)*sa*.90, z)) for o, z in ((0, 0), (.03, .0), (.05+.05*t, h), (.01+.05*t, h))])
        for i in range(N):
            p, q = rows[i], rows[(i+1) % N]
            for k in range(4): b.faces.new((p[k], q[k], q[(k+1) % 4], p[(k+1) % 4]))
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); add(b, g, None, (0, 0, TOP-.11))
        for i in range(7):
            a = 2*math.pi*i/7; ball(mat("FFDE6B", .2, .2), (math.cos(a)*.66, math.sin(a)*.66*.90, TOP+.42), (.055,)*3)
            a += math.pi/7; x, y = math.cos(a), math.sin(a)*.90
            if y < .3: ball(mat(["F0443A", "2A7DE1", "35B84B"][i % 3], .1), (x*.60, y*.60, TOP+.03), (.05, .05, .055))   # as de trás apareceriam por dentro
        curve([(math.cos(2*math.pi*i/40)*.59, math.sin(2*math.pi*i/40)*.59*.90, TOP-.09) for i in range(41)], .035, g)
for n in hats:
    clear(); mascot(); wear(n); e = bpy.data.objects.new('m', None); bpy.context.collection.objects.link(e)
    for o in list(bpy.data.objects):
        if o != e and o.parent is None: o.parent = e
    e.rotation_euler = (math.radians(4), math.radians(-5), math.radians(9)); e.location = (0, 0, .05)
    lights(); el = math.radians(14); d = 14; up = 100*2.75/640
    scene(640, 760, 2.75*760/640, cam=(0, -d*math.cos(el)+up*math.sin(el), d*math.sin(el)+up*math.cos(el)), rot=(76, 0, 0))
    bpy.context.scene.cycles.samples = 96; render('mascot_'+n)
