# Ícone do aplicativo: três peças da Maquete empilhadas sobre gesso.
#   blender -b --factory-startup -P tools/blender/app.py -- app app_fg app_bg
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
_a = sys.argv; names = _a[_a.index('--')+1:]; sys.argv = _a[:_a.index('--')+1]
exec(open(os.path.join(os.path.dirname(__file__), 'icons.py')).read().split("\ndef render(n):")[0])
def cubo(x0, x1, y0, y1, z0, z1, h, bev=.05):
    b = bmesh.new(); box(b, x0+.02, x1-.02, y0+.02, y1-.02, z0, z1-.02, bev, 3); return add(b, mat(h, .55))
for n in names:
    clear()
    if n != 'app_bg':
        cubo(-1, 1, -1, 1, 0, .6, 'B5341F'); cubo(-1, 1, 0, 1, .6, 1.5, '2560AD'); cubo(-1, 0, -1, 0, .6, 1.5, 'E6B22E')
        cubo(-.62, -.38, -.77, -.23, 1.46, 1.52, '1D2B30', .012)
    if n != 'app_fg':
        b = bmesh.new(); box(b, -40, 40, -40, 40, -.2, 0, 0); add(b, mat('C3CDCA', .9))
    d = Vector((-6, -9, 9)); w = 512 if n == 'app' else 432
    scene(w, w, 4.0 if n == 'app' else 5.6, d+Vector((0, 0, .7)), bg=None if n == 'app_fg' else 1)
    bpy.context.scene.camera.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    for l in bpy.data.lights: l.energy *= .75
    bpy.context.scene.world.node_tree.nodes['Background'].inputs[1].default_value = .4
    for m in bpy.data.materials: m.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = 0
    bpy.context.scene.render.filepath = f'{root}/assets/icons/{n}.png'; bpy.ops.render.render(write_still=True)
