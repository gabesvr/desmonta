class_name Board
extends Node3D
## O tabuleiro 3D: monta a fase, recebe o dedo e anima tudo.
signal touched(i: int)
signal scored(world: Vector3, col: Color, cells: int)
signal cleared
signal changed             # algo mudou de lugar: hora de guardar a partida
signal picked(i: int)      # em modo de ajuda (martelo/ímã)
signal bump(amount: float)
signal combo(world: Vector3, n: int)

const DIRV := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
static var cache := {}
var lg: Logic
var cam: Camera3D
var crumbs: Crumbs
var views: Array = []       # por peça {root, mesh, mat, arrow, ice, label}
var gviews: Array = []      # por porta {root, frame, roller, mat, shutter, label, spin}
var tray: Node3D
var total := 0
var live := false           # aceita toques
var picking := false
var held := -1
var finger := Vector2.ZERO
var grab := Vector2.ZERO
var pos := Vector2.ZERO
var lean := Vector2.ZERO
var dragged := 0.0          # quanto a peça andou desde a última partícula do rastro
var bumped := 0.0
var exiting := 0
var auto_target = null      # usado pelo demo/teste

static func mesh_of(path: String, part := "") -> Mesh:
	var k := path + part
	if cache.has(k): return cache[k]
	var s: Node = (load(path) as PackedScene).instantiate()
	for n in s.find_children("*", "MeshInstance3D", true, false):
		if part == "" or String(n.name).begins_with(part): cache[k] = n.mesh; break
	s.free(); return cache[k]

static func block_mesh(cells: Array) -> Mesh:
	var a := cells.duplicate(); a.sort()
	return mesh_of("res://assets/models/blocks/%s.glb" % "_".join(a.map(func(v): return "%d%d" % [v.x, v.y])))

## b = ficha da peça: grava em cada célula o símbolo da cor (o de dentro, se houver outra camada).
static func brick_mat(body: Color, studs: Color, clip := false, b := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/brick_clip.gdshader" if clip else "res://shaders/brick.gdshader")
	m.set_shader_parameter("body", body); m.set_shader_parameter("studs", studs)
	if b: engrave(m, b)
	return m

static func engrave(m: ShaderMaterial, b: Dictionary) -> void:
	var inner: int = b.get("in", -1)
	m.set_shader_parameter("mark", inner if inner >= 0 else b.c); m.set_shader_parameter("layered", inner >= 0); m.set_shader_parameter("size", Vector2(b.w, b.h))
	m.set_shader_parameter("studs", Pal.BLOCK[inner if inner >= 0 else b.c])

func inst(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; parent.add_child(m); return m

func number(txt: String, size: int, parent: Node3D, y: float) -> Label3D:
	var l := Label3D.new(); l.text = txt; l.font = UI.display; l.font_size = size; l.outline_size = 22; l.pixel_size = 0.0058
	l.modulate = Color.WHITE; l.outline_modulate = Pal.INK; l.rotation.x = -PI / 2; l.position.y = y; l.no_depth_test = true; l.render_priority = 5; l.outline_render_priority = 4
	parent.add_child(l); return l

func to3(p: Vector2, i: int, y := 0.0) -> Vector3:
	return Vector3(p.x + (lg.blocks[i].w - lg.w) * 0.5, y, p.y + (lg.blocks[i].h - lg.h) * 0.5)

func build(level: Dictionary, n: int, saved: Array = []) -> void:
	lg = Logic.new(level)
	for b in lg.blocks: total += b.s.size() * Logic.layers(b)
	if saved: lg.restore(saved)
	tray = Node3D.new(); add_child(tray)
	var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/tray.gdshader"); tm.set_shader_parameter("board", Vector2(lg.w, lg.h))
	if int(level.hard) == 2:
		tm.set_shader_parameter("wall", Color("6e3a33")); tm.set_shader_parameter("floor_a", Color("a98a80")); tm.set_shader_parameter("floor_b", Color("b3958b"))
	elif int(level.hard) == 1:
		tm.set_shader_parameter("wall", Color("44586a")); tm.set_shader_parameter("floor_a", Color("93a3ad")); tm.set_shader_parameter("floor_b", Color("9eadb6"))
	Themes.tray(tm, int(level.hard))
	inst(mesh_of("res://assets/models/trays/%d.glb" % n), tm, tray)
	for k in lg.gates.size(): _gate(k)
	for i in lg.blocks.size():
		if lg.blocks[i].alive: _block(i)
		else: views.append({"root": null, "mat": null, "mesh": null, "ice": null, "label": null})
	Tapete.build(self); Caixote.build(self)
	for i in lg.blocks.size(): if lg.blocks[i].alive: Chave.build(self, i)
	crumbs = Crumbs.new(); add_child(crumbs); crumbs.setup(mesh_of("res://assets/models/crumb.glb"), Shop.now("fx"))

func _gate(k: int) -> void:
	var g: Dictionary = lg.gates[k]; var r := Node3D.new(); tray.add_child(r)
	var mid: float = g.a + g.len * 0.5
	r.position = [Vector3(mid, 0, g.line), Vector3(g.line + 1, 0, mid), Vector3(mid, 0, g.line + 1), Vector3(g.line, 0, mid)][g.side] - Vector3(lg.w * 0.5, -0.003 * k, lg.h * 0.5)
	r.rotation.y = [PI, PI / 2, 0.0, -PI / 2][g.side]
	var p := "res://assets/models/gate_%d.glb" % g.len; var m := ShaderMaterial.new(); m.shader = load("res://shaders/gate.gdshader"); m.set_shader_parameter("col", Pal.BLOCK[g.c])
	var v := {"root": r, "mat": m, "spin": 0.35, "shutter": null, "label": null}
	v.frame = inst(mesh_of(p, "Frame"), m, r); v.roller = inst(mesh_of(p, "Roller"), m, r); v.roller.position = Vector3(0, 0.52, 0.25)
	if lg.locked(k):
		var sm := brick_mat(Color("dfe9ec"), Color("dfe9ec")); v.shutter = inst(mesh_of("res://assets/models/shutter_%d.glb" % g.len), sm, r)
		v.label = number(str(g.lock - lg.removed), 96, r, 1.0); v.label.position.z = 0.24; v.label.global_basis = Basis(Vector3.RIGHT, -PI / 2)
	gviews.append(v)

func _block(i: int) -> void:
	var b: Dictionary = lg.blocks[i]; var r := Node3D.new(); add_child(r); r.position = to3(Vector2(b.x, b.y), i)
	var m := brick_mat(Pal.BLOCK[b.c], Pal.BLOCK[b.c], false, b); var mesh := block_mesh(b.s)
	var v := {"root": r, "mat": m, "mesh": inst(mesh, m, r), "ice": null, "label": null, "top": Vector3.ZERO}
	# célula mais perto do centro, para setas e números ficarem em cima da peça
	var c := Vector2(b.w, b.h) * 0.5; var best := Vector2.ZERO; var bd := 1e9
	var filled := func(q: Vector2) -> bool:
		for s in b.s: if absf(s.x + .5 - q.x) <= .51 and absf(s.y + .5 - q.y) <= .51: return true
		return false
	if filled.call(c): best = c
	else:
		for s in b.s:
			var q := Vector2(s) + Vector2(.5, .5)
			if q.distance_to(c) < bd: bd = q.distance_to(c); best = q
	var top := Vector3(best.x - c.x, 0, best.y - c.y); v.top = top
	if b.axis > 0:
		var am := StandardMaterial3D.new(); am.albedo_color = Color.WHITE; am.emission_enabled = true; am.emission = Color(.25, .25, .25); am.roughness = .4
		var a := inst(mesh_of("res://assets/models/arrow.glb"), am, r); a.position = top + Vector3(0, .565, 0); a.rotation.y = PI / 2 if b.axis == 2 else 0.0; a.scale = Vector3(.98, 1, .98)
	if b.ice > lg.removed:
		var im := ShaderMaterial.new(); im.shader = load("res://shaders/ice.gdshader")
		v.ice = inst(mesh, im, r); v.ice.scale = Vector3((b.w + .02) / b.w, 1.2, (b.h + .02) / b.h)
		v.label = number(str(b.ice - lg.removed), 120, r, 1.0); v.label.position += top
	views.append(v)
	if b.in2 >= 0: Tripla.build(self, i)

## Entrada: a bandeja cai na mesa e as peças chovem em cascata.
func intro() -> void:
	tray.position.y = 9; tray.rotation = Vector3(.5, .25, -.2)
	var t := create_tween().set_parallel(); t.tween_property(tray, "position:y", 0.0, .55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(tray, "rotation", Vector3.ZERO, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var last := 0.0; var gap := minf(.05, .9 / views.size())
	for i in views.size():
		if views[i].root == null: continue
		var r: Node3D = views[i].root; var to := r.position; var d := .42 + (to.z + to.x * .35 + lg.h * .5) * .045 + i * gap * .3; last = maxf(last, d)
		r.position = to + Vector3(0, 8, 0); r.rotation = Vector3(randf_range(-.7, .7), randf_range(-.4, .4), randf_range(-.7, .7)); r.visible = false
		var w := create_tween(); w.tween_interval(d); w.tween_callback(func(): r.visible = true)
		w.tween_property(r, "position", to, .3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		w.parallel().tween_property(r, "rotation", Vector3.ZERO, .3)
		w.tween_callback(func(): if i % maxi(1, views.size() / 9) == 0: Sfx.play("drop", randf_range(.9, 1.35), -9))
		w.tween_property(r, "scale", Vector3(1.09, .72, 1.09), .06); w.tween_property(r, "scale", Vector3.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(last + .5).timeout
	live = true

func outro() -> void:
	live = false
	var t := create_tween().set_parallel(); t.tween_property(tray, "scale", Vector3.ONE * 1.06, .16).set_trans(Tween.TRANS_BACK)
	t.chain().tween_property(tray, "scale", Vector3.ONE * .01, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(tray, "rotation:y", 1.6, .35).set_ease(Tween.EASE_IN)
	for v in views:
		if is_instance_valid(v.root): t.tween_property(v.root, "scale", Vector3.ONE * .01, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

# ---- dedo ----
func ground(p: Vector2, y := .56) -> Vector2:
	var o := cam.project_ray_origin(p); var d := cam.project_ray_normal(p); var h := o + d * ((y - o.y) / d.y)
	return Vector2(h.x + lg.w * .5, h.z + lg.h * .5)

func at(p: Vector2) -> int:
	var best := -1; var bd := .32
	for i in lg.blocks.size():
		var b: Dictionary = lg.blocks[i]
		if not b.alive: continue
		for s in b.s:
			var q := Vector2(b.x + s.x + .5, b.y + s.y + .5) - p; var d := maxf(absf(q.x), absf(q.y)) - .5
			if d < bd: bd = d; best = i
	return best

func _unhandled_input(e: InputEvent) -> void:
	if not live: return
	if e is InputEventScreenTouch and e.index == 0:
		if e.pressed: press(ground(e.position))
		else: release()
	elif e is InputEventScreenDrag and e.index == 0 and held >= 0: finger = ground(e.position)

func press(g: Vector2) -> void:
	var i := at(g)
	if i < 0: return
	if picking: picked.emit(i); return
	touched.emit(i)
	if lg.frozen(i):
		Sfx.play("locked"); Save.buzz(15); wiggle(views[i].root)
		if lg.chained(i): Chave.show_holder(self, i)
		return
	if held >= 0: release()
	held = i; pos = Vector2(lg.blocks[i].x, lg.blocks[i].y); grab = g - pos; finger = g; lean = Vector2.ZERO
	Sfx.play("pick", randf_range(.95, 1.1)); Save.buzz(8)
	create_tween().tween_method(func(x): views[i].mat.set_shader_parameter("glow", x), 0.0, 1.0, .1)

func release() -> void:
	if held < 0: return
	var i := held; held = -1; var c := Vector2i(pos.round()); lg.place(i, c)
	var r: Node3D = views[i].root; var t := create_tween().set_parallel()
	t.tween_property(r, "position", to3(Vector2(c), i), .16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(r, "rotation", Vector3.ZERO, .16); t.tween_method(func(x): views[i].mat.set_shader_parameter("glow", x), 1.0, 0.0, .18)
	r.scale = Vector3(1.05, .86, 1.05); t.tween_property(r, "scale", Vector3.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("drop", randf_range(.95, 1.1), -4); changed.emit()

## Contorno do lugar onde a peça i deve ficar, visível por cima de tudo.
func outline(i: int, at: Vector2i) -> Node3D:
	var b: Dictionary = lg.blocks[i]; var root := Node3D.new(); add_child(root); root.position = to3(Vector2(at), i, .6); var cells := {}
	for c in b.s: cells[Vector2i(int(c[0]), int(c[1]))] = true
	for layer in [[.2, Pal.INK, 20], [.1, Color.WHITE, 21]]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var t: float = layer[0] / 2
		for c in cells:
			for d in Logic.D:
				if cells.has(c + d): continue
				var n := Vector2(d); var s := Vector2(-n.y, n.x); var o := Vector2(c) - Vector2(b.w - 1, b.h - 1) / 2.0 + n * .5
				var q := [o + n * t + s * (.5 + t), o + n * t - s * (.5 + t), o - n * t - s * (.5 + t), o - n * t + s * (.5 + t)]
				for k in [0, 1, 2, 0, 2, 3]: st.add_vertex(Vector3(q[k].x, 0, q[k].y))
		var m := StandardMaterial3D.new(); m.albedo_color = layer[1]; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.no_depth_test = true; m.render_priority = layer[2]
		inst(st.commit(), m, root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w := root.create_tween().set_loops()
	for z in [1.05, 1.0]: w.tween_property(root, "scale", Vector3.ONE * z, .5).set_trans(Tween.TRANS_SINE)
	return root

func wiggle(r: Node3D) -> void:
	var t := create_tween()
	for a in [.09, -.08, .05, -.03, 0.0]: t.tween_property(r, "rotation:y", a, .045)

func _process(dt: float) -> void:
	for v in gviews: v.roller.rotate_x(v.spin * dt * 5.0)
	bumped = maxf(0, bumped - dt)
	if held < 0: return
	var i := held; var want: Vector2 = auto_target if auto_target != null else finger - grab
	var goal := pos.lerp(want, 1.0 - exp(-dt * 38.0)); var q := lg.slide(i, pos, goal); var v := (q - pos) / maxf(dt, .001); _trail(i, q - pos); pos = q
	lean = lean.lerp(v.limit_length(22.0), 1.0 - exp(-dt * 14.0))
	var r: Node3D = views[i].root; r.position = r.position.lerp(to3(pos, i, .13), 1.0 - exp(-dt * 60.0)); r.rotation = Vector3(lean.y * .006, 0, -lean.x * .006)
	# empurrando contra uma porta da mesma cor?
	var c := Vector2i(pos.round())
	if (pos - Vector2(c)).length() > .3: return
	for d in 4:
		if (want - Vector2(c)).dot(Vector2(Logic.D[d])) < .28: continue
		var g := lg.exit_gate(i, c, d, true)
		if g < 0: continue
		if lg.locked(g):
			if bumped <= 0: bumped = .5; Sfx.play("locked"); Save.buzz(20); _pop(gviews[g].label, 1.6); _pulse(g, .5)
			continue
		_leave(i, c, g); return

## Rastro do kit: sai das células de trás da peça, no lugar que ela acabou de deixar.
func _trail(i: int, step: Vector2) -> void:
	dragged += step.length()
	if dragged < .22: return
	var n := mini(int(dragged / .22), 3); dragged = 0.0
	var d := Vector2i(int(signf(step.x)), 0) if absf(step.x) > absf(step.y) else Vector2i(0, int(signf(step.y)))
	var b: Dictionary = lg.blocks[i]; var back: Array = b.s.filter(func(s): return not b.s.has(Vector2i(s) - d))
	if back.is_empty(): return
	for k in n:
		var c := Vector2(back.pick_random()) + Vector2(.5, .5) - Vector2(d) * .45 + Vector2(d.y, d.x) * randf_range(-.4, .4)
		crumbs.trail(to3(pos, i) + Vector3(c.x - b.w * .5, 0, c.y - b.h * .5), Pal.BLOCK[b.c])

func _pulse(g: int, a := 1.0) -> void:
	create_tween().tween_method(func(x): gviews[g].mat.set_shader_parameter("pulse", x), a, 0.0, .45)

func _leave(i: int, c: Vector2i, g: int) -> void:
	held = -1; lg.place(i, c)
	var b: Dictionary = lg.blocks[i]; var gt: Dictionary = lg.gates[g]; var dir: Vector3 = DIRV[gt.side]; var col: Color = Pal.BLOCK[b.c]; var v: Dictionary = views[i]; var r: Node3D = v.root
	var gone := lg.shred(i); changed.emit(); var gp: Vector3 = gviews[g].root.global_position + dir * .22
	var wide: int = b.w if gt.side % 2 == 0 else b.h; var deep: int = b.h if gt.side % 2 == 0 else b.w
	var side := Vector3(absf(dir.z), 0, absf(dir.x)); var base := to3(Vector2(c), i)
	r.rotation = Vector3.ZERO; exiting += 1; gviews[g].spin = 7.0
	Sfx.play("shred%d" % randi_range(1, 3), randf_range(.92, 1.12) * (1.15 if b.s.size() < 3 else 1.0)); Save.buzz(35); _pulse(g); bump.emit(.10 + .02 * b.s.size())
	var mid := to3(Vector2(c), i) + side * 0
	mid = Vector3(mid.x, 0, gp.z) if gt.side % 2 == 0 else Vector3(gp.x, 0, mid.z)
	var spray := func(n: int): for k in n: crumbs.out(mid + side * randf_range(-.5, .5) * wide + Vector3.UP * .75, dir * .5, col, 1)
	if not gone:   # casca dupla: rói a camada de fora e volta com a cor de dentro
		var nc: Color = Pal.BLOCK[b.c]; var t := create_tween(); engrave(v.mat, b); Tripla.shed(self, i)
		t.tween_property(r, "position", base + dir * .16 + Vector3.UP * .1, .1); t.tween_callback(func(): spray.call(10 + b.s.size() * 5); scored.emit(mid, col, b.s.size()); Sfx.play("pop"))
		t.tween_method(func(x: float): v.mat.set_shader_parameter("body", col.lerp(nc, x)); v.mat.set_shader_parameter("flash", sin(x * PI) * .7), 0.0, 1.0, .22)
		t.parallel().tween_property(r, "scale", Vector3(.9, 1.15, .9), .1); t.tween_property(r, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(r, "position", base, .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(func(): gviews[g].spin = .35; exiting -= 1; v.mat.set_shader_parameter("glow", 0.0))
		return
	scored.emit(mid, col, b.s.size()); combo.emit(mid, Sfx.note())
	var m := brick_mat(col, col, true, {"c": Pal.BLOCK.find(col), "w": b.w, "h": b.h}); m.set_shader_parameter("clip_n", dir); m.set_shader_parameter("clip_d", gp.dot(dir)); v.mesh.material_override = m
	for k in r.get_children(): if k != v.mesh: k.queue_free()
	var time := .16 + .085 * deep; var t := create_tween()
	t.tween_property(r, "position", base + dir * (deep + .35), time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	var steps := deep * 3
	for k in steps: get_tree().create_timer(.05 + time * k / steps).timeout.connect(func(): spray.call(maxi(2, roundi(b.s.size() * 9.0 / steps))))
	var f: Node3D = gviews[g].frame; var ft := create_tween(); ft.tween_property(f, "scale", Vector3(1.05, 1.18, 1.1), .08); ft.tween_property(f, "scale", Vector3(.99, .92, .98), .12); ft.tween_property(f, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): r.queue_free(); gviews[g].spin = .35; exiting -= 1)
	_after_removal()

func _after_removal() -> void:
	Chave.after(self); Caixote.after(self)
	for i in views.size():
		var v: Dictionary = views[i]
		if v.ice == null or not lg.blocks[i].alive: continue
		var left: int = lg.blocks[i].ice - lg.removed
		if left > 0: v.label.text = str(left); _pop(v.label); continue
		var r: Node3D = v.root; crumbs.burst(r.position + Vector3.UP * .8, Vector3.ZERO, Color("d8f4ff"), 26, .9, 1.2); Sfx.play("ice"); v.ice.queue_free(); v.label.queue_free(); v.ice = null; _pop(r, 1.12)
	for g in gviews.size():
		var v: Dictionary = gviews[g]
		if v.shutter == null: continue
		var left: int = lg.gates[g].lock - lg.removed
		if left > 0: v.label.text = str(left); _pop(v.label); continue
		var s: Node3D = v.shutter; v.shutter = null; var l: Node3D = v.label; Sfx.play("open"); _pulse(g)
		var t := create_tween().set_parallel(); t.tween_property(s, "position:y", 1.6, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(s, "rotation:x", -1.9, .4); t.tween_property(s, "scale", Vector3.ONE * .01, .25).set_delay(.22); t.tween_property(l, "scale", Vector3.ONE * .01, .2)
		t.chain().tween_callback(func(): s.queue_free(); l.queue_free())
	if lg.alive == 0:
		await get_tree().create_timer(.75).timeout
		cleared.emit()

func _pop(n: Node3D, a := 1.35) -> void:
	n.scale = Vector3.ONE * a; create_tween().tween_property(n, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---- ajudas ----
func smash(list: Array, lift: bool) -> void:
	for i in list:
		if not lg.blocks[i].alive: continue
		var b: Dictionary = lg.blocks[i]; var n: int = b.s.size() * Logic.layers(b); var r: Node3D = views[i].root; var col: Color = Pal.BLOCK[b.c]
		lg.kill(i)
		var end := func():
			for s in b.s: crumbs.out(r.position + Vector3(s.x + .5 - b.w * .5, .5, s.y + .5 - b.h * .5), Vector3.ZERO, col, 9, 1.0, .5)
			scored.emit(r.position, col, n); r.queue_free(); bump.emit(.2); Save.buzz(40)
		if lift:
			var t := create_tween(); t.tween_property(r, "position:y", 2.6, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(r, "rotation", Vector3(randf_range(-.4, .4), randf_range(-1, 1), randf_range(-.4, .4)), .45); t.tween_callback(end); t.tween_callback(func(): Sfx.play("hit", 1.2, -4))
		else: end.call(); Sfx.play("hit")
	_after_removal(); changed.emit()

func same_color(i: int) -> Array:
	var out := []
	for k in lg.blocks.size(): if lg.blocks[k].alive and lg.blocks[k].c == lg.blocks[i].c: out.append(k)
	return out

func highlight(on: bool) -> void:
	for i in views.size(): if lg.blocks[i].alive: views[i].mat.set_shader_parameter("glow", .55 if on else 0.0)
