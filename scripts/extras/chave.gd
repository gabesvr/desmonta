class_name Chave
## Chave e cadeado: a peça trancada só anda depois que a peça com a chave sair do tabuleiro.
## As regras ficam em Logic.chained(); aqui só o que aparece. Modelos: tools/blender/chave.py
## Cada par tem uma cor E um símbolo (bola, triângulo, quadrado, estrela), na cabeça da chave e no cadeado.
const COLS := [Color("ffd23e"), Color("f4f8fa"), Color("8ff0b8"), Color("ffb0d8")]
const DARK := Color("1f2d38")
const STEEL := Color("c9d6de")
const DIR := "res://assets/models/extras/"
const Y := .68   # em cima dos pinos

## Monta tudo na primeira chamada: a peça pode ter cadeado e chave, e um precisa saber do outro.
static func build(b: Board, _i: int) -> void:
	if b.has_meta("chaves"): return
	b.set_meta("chaves", true); var pair := 0; var keys := []
	for i in b.lg.blocks.size():
		var h: int = b.lg.blocks[i].key
		if h < 0: continue
		var p := pair % 4; pair += 1
		if not b.lg.blocks[i].alive or not b.lg.blocks[h].alive: continue
		var v: Dictionary = b.views[i]; var c := Node3D.new(); v.root.add_child(c); v.chain = c; v.links = []; v.pair = p
		var m := Board.brick_mat(COLS[p], DARK)
		for part in ["Corpo", "Marca%d" % p]: b.inst(Board.mesh_of(DIR + "cadeado.glb", part), m, c)
		v.bow = b.inst(Board.mesh_of(DIR + "cadeado.glb", "Arco"), Board.brick_mat(STEEL, DARK), c)
		_place(b, i, c, 1.2); keys.append([h, p])
	for k in keys:
		var v: Dictionary = b.views[k[0]]; v.key = b.inst(Board.mesh_of(DIR + "chave.glb", "Chave%d" % k[1]), Board.brick_mat(COLS[k[1]], DARK), v.root)
		_place(b, k[0], v.key, 1.15)
	for i in b.views.size(): if b.views[i].get("chain") != null: _wrap(b, i)

static func _full(b: Board, i: int, p: Vector2) -> bool:
	var q := p + Vector2(b.lg.blocks[i].w, b.lg.blocks[i].h) * .5
	return b.lg.blocks[i].s.has(Vector2i(q.floor()))

## Acha na peça o lugar mais longe da seta, do número do gelo e da outra marca.
static func _place(b: Board, i: int, n: Node3D, size: float) -> void:
	var v: Dictionary = b.views[i]; var k: Dictionary = b.lg.blocks[i]; var top := Vector2(v.top.x, v.top.z)
	if not v.has("marks"): v.marks = [{"p": top, "n": null}] if k.axis > 0 or v.ice != null else []
	var at := top; var cells: Array = k.s.map(func(s): return Vector2(s.x + .5 - k.w * .5, s.y + .5 - k.h * .5))
	if v.marks.is_empty():
		if not [Vector2(-.3, 0), Vector2(.3, 0), Vector2(0, -.3), Vector2(0, .3)].all(func(o): return _full(b, i, top + o)):   # caiu na beirada: vai para o meio da célula mais perto
			at = cells[0]
			for c in cells: if c.distance_to(top) < at.distance_to(top): at = c
		if [Vector2(-.1, -.1), Vector2(.1, -.1), Vector2(-.1, .1), Vector2(.1, .1)].all(func(o): return _full(b, i, at + o)) and not cells.has(at): size *= 1.15
	elif cells.size() == 1:   # uma célula só: divide o espaço
		var o: Node3D = v.marks[0].n; at = Vector2(.0, .24); size *= .68
		if o: o.position = Vector3(0, Y, -.2); o.scale *= .62; v.marks[0].p = Vector2(0, -.2)
	else:
		if cells.size() == 2 and k.axis > 0 and v.marks.size() == 1:   # a seta vai para uma ponta e deixa a outra
			var a := _arrow(b, v)
			if a: v.arrow = a; a.position = Vector3(cells[0].x, a.position.y, cells[0].y); a.scale = Vector3(.8, 1, .8); v.marks[0].p = cells[0]
		var best := -1.0
		for c in cells:
			var d := 9.0
			for m in v.marks: d = minf(d, c.distance_to(m.p))
			d -= c.distance_to(top) * .01
			if d > best: best = d; at = c
		if best < .8: size *= .8
	n.position = Vector3(at.x, Y, at.y); n.scale = Vector3.ONE * size; v.marks.append({"p": at, "n": n})

static func _arrow(b: Board, v: Dictionary) -> MeshInstance3D:
	for c in v.root.get_children(): if c is MeshInstance3D and c.mesh == Board.mesh_of("res://assets/models/arrow.glb"): return c
	return null

## Corrente em cruz saindo do cadeado até a borda da peça, sem passar por cima de seta ou chave.
static func _wrap(b: Board, i: int) -> void:
	var v: Dictionary = b.views[i]; var k: Dictionary = b.lg.blocks[i]; var o := Vector2(v.chain.position.x, v.chain.position.z); var mat := Board.brick_mat(STEEL, STEEL)
	if k.s.size() == 1 and v.marks.size() > 1: return
	for ax in 2:
		var side := Vector2(0, .1) if ax == 0 else Vector2(.1, 0); var done := {}
		for dir in [-1.0, 1.0]:
			var p := o; var half: float = [k.w, k.h][ax] * .5; p[ax] = floorf(o[ax] + half + dir * .01) + .5 - half
			while _full(b, i, p + side) and _full(b, i, p - side) and not v.marks.any(func(m): return m.n != v.chain and p.distance_to(m.p) < .75):
				if not done.has(p[ax]):
					done[p[ax]] = true; var l := b.inst(Board.mesh_of(DIR + "cadeado_corrente.glb"), mat, v.root)
					l.position = Vector3(p.x, Y - .01, p.y); l.rotation.y = PI / 2 * ax; l.scale = Vector3(.88, 1, 1); v.links.append(l)
				p[ax] += dir

## Só uma animação por vez em cada marca; a anterior termina no lugar.
static func _jump(n: Node3D, high: float, grow: float, turns: Array) -> void:
	if n == null or not is_instance_valid(n): return
	if n.has_meta("tw"): n.get_meta("tw").kill()
	else: n.set_meta("base", [n.position, n.scale])
	var p: Vector3 = n.get_meta("base")[0]; var s: Vector3 = n.get_meta("base")[1]; n.position = p; n.scale = s; n.rotation.y = 0
	var t := n.create_tween(); n.set_meta("tw", t)
	t.tween_property(n, "position", p + Vector3.UP * high, .12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.parallel().tween_property(n, "scale", s * grow, .12)
	for a in turns: t.tween_property(n, "rotation:y", a, .05)
	t.tween_property(n, "position", p, .3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); t.parallel().tween_property(n, "scale", s, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Tocou na peça trancada: o cadeado chacoalha e a chave dele pula, para mostrar onde está.
static func show_holder(b: Board, i: int) -> void:
	var v: Dictionary = b.views[i]; var h: Dictionary = b.views[b.lg.blocks[i].key]
	_jump(v.chain, .1, 1.15, [.28, -.28, .2, -.14, 0.0]); _jump(h.get("key"), .45, 1.5, [.3, -.3, .3, -.2, 0.0]); b.wiggle(h.root)
	if h.has("glow_tw") and h.glow_tw.is_valid(): h.glow_tw.kill()   # toques seguidos: um brilho só, sem piscar
	h.glow_tw = b.create_tween(); h.glow_tw.tween_method(func(x): h.mat.set_shader_parameter("glow", x), 1.0, 0.0, .8)

## Uma peça saiu: a chave dela voa até o cadeado e ele abre.
static func after(b: Board) -> void:
	for i in b.views.size():
		var v: Dictionary = b.views[i]
		if v.get("chain") == null or b.lg.chained(i): continue
		var c: Node3D = v.chain; v.chain = null
		if not b.lg.blocks[i].alive: continue
		var key := b.inst(Board.mesh_of(DIR + "chave.glb", "Chave%d" % v.pair), Board.brick_mat(COLS[v.pair], DARK), b)
		var h: Dictionary = b.views[b.lg.blocks[i].key]; var from: Vector3 = (h.root.position if is_instance_valid(h.root) else c.global_position) + Vector3.UP * Y; key.position = from
		var id := c.get_instance_id()
		var fly := func(x: float):
			var to := instance_from_id(id) as Node3D
			if to: key.position = from.lerp(to.global_position + Vector3.UP * .15, x) + Vector3.UP * sin(x * PI) * 1.1; key.scale = Vector3.ONE * (1.0 + sin(x * PI) * .5)
		var t := key.create_tween(); t.tween_method(fly, 0.0, 1.0, .38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(key, "rotation:y", -PI / 2, .1); t.tween_callback(func(): if is_instance_id_valid(id) and b.lg.blocks[i].alive: _open(b, i, instance_from_id(id)))
		t.tween_property(key, "scale", Vector3.ONE * .01, .14); t.tween_callback(key.queue_free)

## O arco levanta e gira, a corrente cai e o cadeado some.
static func _open(b: Board, i: int, c: Node3D) -> void:
	var v: Dictionary = b.views[i]; Sfx.play("open"); b._pop(v.root, 1.12)
	if c.has_meta("tw"): c.get_meta("tw").kill()
	b.crumbs.burst(c.global_position, Vector3.ZERO, COLS[v.pair], 12, .6, .8)
	var s := c.scale; var t := c.create_tween(); t.tween_property(v.bow, "position", Vector3(0, .05, -.16), .1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(v.bow, "rotation:y", -.45, .14); t.parallel().tween_property(c, "scale", s * 1.25, .14)
	for l in v.links: l.create_tween().tween_property(l, "scale", Vector3.ONE * .01, .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).finished.connect(l.queue_free)
	t.tween_interval(.12); t.tween_property(c, "position:y", c.position.y + .5, .22); t.parallel().tween_property(c, "scale", Vector3.ONE * .01, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_callback(c.queue_free)
	if v.has("arrow") and is_instance_valid(v.arrow): var a := (v.arrow as Node3D).create_tween().set_parallel(); a.tween_property(v.arrow, "position", Vector3(v.top.x, v.arrow.position.y, v.top.z), .25).set_delay(.2); a.tween_property(v.arrow, "scale", Vector3(.98, 1, .98), .25).set_delay(.2)
