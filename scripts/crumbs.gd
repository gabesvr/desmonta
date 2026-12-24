class_name Crumbs
extends MultiMeshInstance3D
## Partículas: física simples em MultiMesh (barato no celular).
## Camada 0 é o farelo clássico (também usado no gelo); cada kit de efeito acrescenta as suas.
const MAX := 420
const FULL := 300          # acima disto o rastro para, para não roubar lugar da saída
const PIX := 0.125         # grade do kit arcade
const CANDY := [Color("ff5d8f"), Color("ffd23f"), Color("3ec7a5"), Color("5aa9ff"), Color("fff6ea")]
var ps: Array = []
var kit := "classic"
var made := {}             # look do efeito feito para a pessoa
var mms: Array[MultiMesh] = []

func setup(mesh: Mesh, id := "classic") -> void:
	kit = id
	if Made.has("fx", id): kit = "made"; made = Made.look("fx", id)
	mms = [_multi(mesh)]; multimesh = mms[0]; material_override = _plastic(0.35); custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 30, 60))
	match kit:
		"bubble":
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/bubble.gdshader"); var q := QuadMesh.new(); q.size = Vector2.ONE; _layer(q, m, false)
		"candy":
			_layer(lathe([[-.5, 0.0, 1.0], [-.44, .13, 1.0], [-.32, .18, 1.0], [.32, .18, 1.0], [.44, .13, 1.0], [.5, 0.0, 1.0]], 6), _plastic(.4))
			_layer(lathe([[-.8, .34, 1.0], [-.76, .30, .8], [-.44, .08, .8], [-.36, .25, 1.0], [-.18, .39, 1.0], [0.0, .43, 1.0], [.18, .39, 1.0], [.36, .25, 1.0], [.44, .08, .8], [.76, .30, .8], [.8, .34, 1.0]], 9), _plastic(.2))
			_layer(BoxMesh.new(), _plastic(.6), false)
		"star":
			_layer(star(5, .56, .16), _flat()); _layer(star(4, .17, .02), _flat(), false)
		"arcade": _layer(BoxMesh.new(), _plastic(.8))
		"made":
			var a := Made.image("fx", id); var m := _flat(); m.albedo_texture = a; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var q := QuadMesh.new(); q.size = Vector2(1, a.get_height() / float(a.get_width())) if a else Vector2.ONE; _layer(q, m, false)

func _multi(mesh: Mesh) -> MultiMesh:
	var k := MultiMesh.new(); k.transform_format = MultiMesh.TRANSFORM_3D; k.use_colors = true
	k.mesh = mesh; k.instance_count = MAX; k.visible_instance_count = 0; return k

func _layer(mesh: Mesh, mat: Material, shadow := true) -> void:
	var n := MultiMeshInstance3D.new(); n.multimesh = _multi(mesh); n.material_override = mat; n.custom_aabb = custom_aabb; add_child(n); mms.append(n.multimesh)
	if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _plastic(rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = rough; return m

static func _flat() -> StandardMaterial3D:
	var m := _plastic(1.0); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m

## Sólido de revolução em volta de X; cada anel é [x, raio, tom].
static func lathe(rings: Array, seg: int) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var put := func(r: Array, a: int): var t := TAU * a / seg; st.set_color(Color(r[2], r[2], r[2])); st.add_vertex(Vector3(r[0], cos(t) * r[1], sin(t) * r[1]))
	for k in rings.size() - 1:
		for a in seg:
			for c in [[k, a], [k + 1, a + 1], [k + 1, a], [k, a], [k, a + 1], [k + 1, a + 1]]: put.call(rings[c[0]], c[1])
	st.generate_normals(); return st.commit()

## Estrela deitada, com facetas claras e escuras.
static func star(tips: int, inner: float, h: float) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := func(i: int) -> Vector3: var a := PI * i / tips; var r := .5 if i % 2 == 0 else .5 * inner; return Vector3(sin(a) * r, 0, -cos(a) * r)
	for i in tips * 2:
		for y in [h, -h]:
			var s := 1.0 if i % 2 == 0 else (.84 if h > .1 else 1.0); st.set_color(Color(s, s, s))
			for v in [Vector3(0, y, 0), rim.call(i), rim.call(i + 1)]: st.add_vertex(v)
	return st.commit()

## Farelo clássico.
func burst(at: Vector3, dir: Vector3, col: Color, n: int, power := 1.0, spread := 0.6) -> void:
	for i in n:
		var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread
		_add({"p": at + side * 0.4, "v": (dir * randf_range(1.5, 5.0) + side * 3.2 + Vector3.UP * randf_range(3.0, 8.5)) * power,
			"r": Vector3(randf(), randf(), randf()) * TAU, "w": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)),
			"c": col.lightened(randf_range(0, 0.18)), "s": randf_range(0.13, 0.25), "t": 0.0, "l": randf_range(0.9, 1.7)})

## Saída pela porta e martelo, no kit em uso.
func out(at: Vector3, dir: Vector3, col: Color, n: int, power := 1.0, spread := 0.6) -> void:
	if kit == "classic": burst(at, dir, col, n, power, spread); return
	for i in n:
		var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread; var p := at + side * .4
		var v := (dir * randf_range(1.5, 5.0) + side * 3.2 + Vector3.UP * randf_range(3.0, 8.5)) * power
		match kit:
			"bubble":
				if randf() < .3: continue   # bolha é maior que farelo: menos delas
				_add(_p(1, p, Vector3(v.x, randf_range(1.0, 3.5), v.z), Vector3.ZERO, col.lightened(randf_range(.05, .3)), randf_range(.18, .46), randf_range(.7, 1.4), {"g": -3.0, "d": 2.2, "e": "pop"}))
			"candy":
				var w := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
				if randf() < .22: _add(_p(2, p, v, w, col.lightened(randf_range(0, .12)), randf_range(.38, .5), randf_range(1.0, 1.7)))
				else: _add(_p(1, p, v, w, col if randf() < .45 else CANDY.pick_random(), randf_range(.2, .3), randf_range(.9, 1.6)))
			"star":
				_add(_p(1, p, v * .9, Vector3(randf_range(-1.2, 1.2), randf_range(-7, 7), 0), col.lightened(randf_range(.05, .25)) if randf() < .65 else Color("ffe27a"), randf_range(.28, .5), randf_range(.8, 1.4), {"g": 15.0, "r": Vector3(randf_range(0, .7), randf() * TAU, 0)}))
				if randf() < .35: _add(_p(2, p, v * .5, Vector3.ZERO, col.lightened(.65), randf_range(.35, .6), randf_range(.4, .8), {"g": 4.0, "e": "glint", "r": Vector3(.38, 0, 0)}))
			"arcade":
				_add(_p(1, p, v, Vector3.ZERO, [col, col, col.lightened(.3), col.darkened(.2), Color.WHITE].pick_random(), PIX * [1, 1, 2, 2, 3].pick_random(), randf_range(.7, 1.3), {"e": "pixel", "r": Vector3.ZERO}))
			"made":
				if randf() < .35: continue   # o desenho é maior que farelo: menos deles
				_add(_made(p, Vector3(v.x, randf_range(1.5, 4.0), v.z) if made.get("float", false) else v * .9, col, randf_range(.42, .72), randf_range(.9, 1.6), true))

func _made(p: Vector3, v: Vector3, col: Color, s: float, life: float, spin: bool) -> Dictionary:
	var up: bool = made.get("float", false)
	return _p(1, p, v, Vector3(0, 0, randf_range(-2.5, 2.5) if spin else 0.0), col.lightened(randf_range(.05, .3)) if made.get("tint", false) else Color.WHITE, s * clampf(float(made.get("size", 1.0)), .3, 2.5), life,
		{"g": -2.0 if up else 15.0, "d": 1.8 if up else 0.0, "e": "pop" if up else "", "r": Vector3(.38 - PI / 2, 0, randf_range(-.4, .4))})

## Rastro: um passo atrás da peça segurada, rente ao fundo, para não tapar as vizinhas.
func trail(at: Vector3, col: Color) -> void:
	if kit == "classic" or ps.size() > FULL: return
	var j := Vector3(randf_range(-.1, .1), 0, randf_range(-.1, .1)); var p := at + j
	match kit:
		"bubble": _add(_p(1, p + Vector3.UP * .15, j * 4 + Vector3.UP * .5, Vector3.ZERO, col.lightened(randf_range(.15, .4)), randf_range(.16, .32), randf_range(.5, .95), {"g": -1.2, "d": 1.0, "e": "pop"}))
		"candy":
			for k in 2: _add(_p(3, p + Vector3(randf_range(-.12, .12), .4, randf_range(-.12, .12)), j * 5 + Vector3.UP * .6, Vector3.ONE * randf_range(-6, 6), Color.WHITE.lerp(col, randf_range(0, .3)), randf_range(.06, .1), randf_range(.5, .95), {"g": 9.0, "f": .06}))
			if randf() < .3: _add(_p(1, p + Vector3.UP * .4, j * 6 + Vector3.UP, Vector3.ONE * randf_range(-6, 6), CANDY.pick_random(), .16, randf_range(.5, .9), {"g": 9.0, "f": .08}))
		"made": if randf() < .5: _add(_made(p + Vector3.UP * .15, j * 4 + Vector3.UP * .4, col, randf_range(.24, .38), randf_range(.5, .9), false))
		"star": _add(_p(2, p + Vector3.UP * .15, j, Vector3.ZERO, col.lightened(randf_range(.4, .8)), randf_range(.25, .5), randf_range(.35, .7), {"g": 0.0, "e": "glint", "r": Vector3(.38, 0, 0)}))
		"arcade": _add(_p(1, p + Vector3.UP * .1, Vector3.ZERO, Vector3.ZERO, col.lightened(randf_range(.05, .3)), PIX * [1, 2].pick_random(), randf_range(.3, .6), {"g": 0.0, "e": "pixel", "r": Vector3.ZERO}))

func _add(q: Dictionary) -> void:
	if ps.size() >= MAX: ps.pop_front()
	ps.append(q)

## k camada, g gravidade, d arrasto do ar, f chão, e jeito de sumir.
func _p(layer: int, p: Vector3, v: Vector3, w: Vector3, c: Color, s: float, life: float, more := {}) -> Dictionary:
	var q := {"k": layer, "p": p, "v": v, "r": Vector3(randf(), randf(), randf()) * TAU, "w": w, "c": c, "s": s, "t": 0.0, "l": life}
	q.merge(more, true); return q

func _process(dt: float) -> void:
	dt = minf(dt, 0.033)
	var k := 0; var count: Array[int] = []; count.resize(mms.size()); count.fill(0)
	while k < ps.size():
		var q: Dictionary = ps[k]; q.t += dt
		if q.t > q.l: ps[k] = ps[-1]; ps.pop_back(); continue
		q.v.y -= q.get("g", 22.0) * dt; q.v *= 1.0 - q.get("d", 0.0) * dt; q.p += q.v * dt; q.r += q.w * dt
		var low: float = q.get("f", -0.25)
		if q.p.y < low and q.v.y < 0: q.p.y = low; q.v = Vector3(q.v.x * 0.55, -q.v.y * 0.38, q.v.z * 0.55); q.w *= 0.5
		var s: float = q.s; var p: Vector3 = q.p; var left: float = q.l - q.t
		match q.get("e", ""):
			"pop": s *= minf(1.0, q.t / .12) * (1.0 + .35 * clampf(1.0 - left / .07, 0.0, 1.0))   # incha e estoura
			"glint": s *= sin(PI * q.t / q.l)
			"pixel": s *= ceilf(clampf(left / .3, 0.0, 1.0) * 3.0) / 3.0; p = p.snappedf(PIX)
			_: s *= clampf(left / 0.3, 0.0, 1.0)
		var layer: int = q.get("k", 0); var n := count[layer]; count[layer] = n + 1
		mms[layer].set_instance_transform(n, Transform3D(Basis.from_euler(q.r).scaled(Vector3.ONE * maxf(s, 0.001)), p))
		mms[layer].set_instance_color(n, q.c); k += 1
	for i in mms.size(): mms[i].visible_instance_count = count[i]
