class_name Caixote
## Caixote: ocupa a célula e quebra depois de N saídas. Os modelos vêm de tools/blender/caixote.py.
const DIR := "res://assets/models/extras/caixote_%s.glb"
## Tons da paleta, na ordem do UV: tábua clara, média, escura, moldura, fundo, ferro, prego.
const TONES := [Color("d9a468"), Color("c78f55"), Color("b17a45"), Color("8f5c33"), Color("3a2216"), Color("56636d"), Color("aab8c0"), Color("d9a468")]
const DUST := Color("cf9a62")
static var wood: StandardMaterial3D

static func mat() -> StandardMaterial3D:
	if wood: return wood
	var im := Image.create(TONES.size(), 1, false, Image.FORMAT_RGB8)
	for k in TONES.size(): im.set_pixel(k, 0, TONES[k])
	wood = StandardMaterial3D.new(); wood.albedo_texture = ImageTexture.create_from_image(im); wood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wood.roughness = .72; return wood

## Quanto falta decide o desgaste: 0 inteiro, 1 rachado, 2 quase quebrando.
static func wear(left: int) -> int: return 2 if left <= 1 else 1 if left == 2 else 0

static func build(b: Board) -> void:
	var all := []
	for k in b.lg.crate.size():
		var left: int = b.lg.crate[k] - b.lg.removed
		if left <= 0: continue
		# root fica parado na célula; box (madeira) é quem cai, treme e quebra, então nada disputa a posição
		var r := Node3D.new(); b.tray.add_child(r); r.position = Tapete.cell(b, k, 0.0); var box := Node3D.new(); r.add_child(box)
		var c := {"k": k, "root": r, "box": box, "wear": wear(left), "mesh": b.inst(Board.mesh_of(DIR % wear(left)), mat(), box), "label": b.number(str(left), 112, box, .62)}
		all.append(c); _fall.call_deferred(b, c, all.size() - 1)
	b.set_meta("crates", all)

## Entrada: cai depois que a bandeja assenta, em queda livre; a batida levanta pó e a caixa balança e para.
## Só quando há entrada (a bandeja está no alto); na loja e nos testes ele já nasce no lugar.
static func _fall(b: Board, c: Dictionary, i: int) -> void:
	if not is_instance_valid(b) or not is_instance_valid(c.box): return
	var box: Node3D = c.box
	if b.tray.position.y < 1.0: _tremble(b, c); return
	var lean := .16 if i % 2 else -.16; var h := 6.5
	box.visible = false
	var t := box.create_tween(); t.tween_interval(.50 + minf(i * .07, .42))
	t.tween_callback(func(): box.visible = true)
	t.tween_method(func(u: float): box.position.y = h * (1.0 - u * u); box.rotation.z = lean * (1.0 - u * .35), 0.0, 1.0, .30)
	t.tween_callback(func():
		b.crumbs.burst(c.root.position + Vector3.UP * .12, Vector3.ZERO, DUST, 6, .75, .55)
		if i < 3: b.bump.emit(.16 - i * .04); Sfx.play("hit", .62 + i * .05, -9 - i * 3))
	# peso: repique baixo, tomba para o outro lado e assenta (100% -> 3% -> 1% -> 0)
	t.tween_method(func(u: float): box.position.y = .16 * 4.0 * u * (1.0 - u); box.rotation.z = lerpf(lean * .65, -lean * .28, u), 0.0, 1.0, .16)
	t.tween_method(func(u: float): box.position.y = .03 * 4.0 * u * (1.0 - u); box.rotation.z = lerpf(-lean * .28, 0.0, u), 0.0, 1.0, .10)
	t.tween_callback(func(): _tremble(b, c))

## Falta uma saída: de tempos em tempos a madeira estremece. Só a malha mexe; o número fica parado para ler.
static func _tremble(b: Board, c: Dictionary) -> void:
	if b.lg.crate[c.k] - b.lg.removed != 1 or c.has("shaking"): return
	c.shaking = true; var m: Node3D = c.mesh
	var t := m.create_tween().set_loops(); t.tween_interval(.25 + fmod(c.k * .37, 1.0))
	t.tween_method(func(u: float):
		var e := sin(u * PI) * (1.0 - u * .4); m.rotation.y = sin(u * 44.0) * .11 * e; m.rotation.z = sin(u * 37.0) * .06 * e; m.position.y = absf(sin(u * 22.0)) * .06 * e, 0.0, 1.0, .55)
	t.tween_callback(func(): m.rotation = Vector3.ZERO; m.position = Vector3.ZERO); t.tween_interval(1.1)

static func after(b: Board) -> void:
	var keep := []; var broke := 0; var worn := false
	for c in b.get_meta("crates", []):
		var left: int = b.lg.crate[c.k] - b.lg.removed
		if left <= 0: _break(b, c, broke); broke += 1; continue
		keep.append(c)
		if c.label.text == str(left): continue
		c.label.text = str(left); b._pop(c.label); _tremble(b, c)
		if wear(left) == c.wear: continue
		c.wear = wear(left); c.mesh.mesh = Board.mesh_of(DIR % c.wear); worn = true   # rachou: treme e solta lascas
		b.wiggle(c.root); b.crumbs.burst(c.root.position + Vector3.UP * .5, Vector3.ZERO, DUST, 5, .6, .7)
	b.set_meta("crates", keep)
	if broke: Sfx.play("hit", .95, -3)
	elif worn: Sfx.play("hit", 1.7, -14)

## Quebra: a caixa dá um tranco para cima e estoura. A célula já está livre na lógica: nada aqui segura o dedo.
static func _break(b: Board, c: Dictionary, i: int) -> void:
	var r: Node3D = c.root; var box: Node3D = c.box; var at := r.position; var t := box.create_tween(); t.tween_interval(i * .06)
	t.tween_method(func(u: float): box.position.y = .22 * u * (2.0 - u); box.rotation.z = sin(u * 9.0) * .07; box.rotation.y = .16 * u, 0.0, 1.0, .09)
	t.tween_callback(func(): _burst(b, at, i); r.queue_free())

static func _burst(b: Board, at: Vector3, i: int) -> void:
	b.bump.emit(.30 if i == 0 else .12); b.crumbs.burst(at + Vector3.UP * .45, Vector3.ZERO, DUST, 20 if i == 0 else 10, .8, 1.1)
	var few := i > 1      # muitas de uma vez: menos pedaços por caixa
	for k in 4 if few else 8: _shard(b, at, "tabua", TAU * k / (4.0 if few else 8.0) + randf_range(-.3, .3), randf_range(1.6, 3.2), randf_range(5.5, 8.5), randf_range(1.0, 1.35))
	for k in 0 if few else 4: _shard(b, at, "ferro", TAU * (k + .5) / 4.0 + randf_range(-.2, .2), randf_range(2.6, 3.6), randf_range(3.5, 5.5), 1.5)
	_ring(b, at)

## Um pedaço voa para fora, gira, cai e some.
static func _shard(b: Board, at: Vector3, part: String, a: float, speed: float, up: float, size: float) -> void:
	var p := b.inst(Board.mesh_of(DIR % part), mat(), b.tray); var out := Vector3(cos(a), 0, sin(a)); var from := at + out * .22 + Vector3.UP * randf_range(.3, .55)
	var v := out * speed + Vector3.UP * up; var turn := Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9)); var rot := Vector3(0, -a, 0); var life := randf_range(.68, .85)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fly := func(t: float): p.position = from + v * t + Vector3.DOWN * 9.0 * t * t; p.rotation = rot + turn * t; p.scale = Vector3.ONE * size * clampf((life - t) / .22, .01, 1.0)
	fly.call(0.0); var w := p.create_tween(); w.tween_method(fly, 0.0, life, life); w.tween_callback(p.queue_free)

## Marca macia no chão: diz "esta célula abriu". Um clarão só, fraco, que some.
static func _ring(b: Board, at: Vector3) -> void:
	var q := QuadMesh.new(); q.size = Vector2(.92, .92); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(1, .86, .62, .38)
	var n := b.inst(q, m, b.tray); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = at + Vector3.UP * .03; n.rotation.x = -PI / 2
	var t := n.create_tween(); t.tween_property(m, "albedo_color:a", 0.0, .6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_callback(n.queue_free)
