class_name ShopScreen
extends Control
## Tela da lojinha: tocar num item mostra ou toca antes de comprar; o botão grande compra, usa ou troca.
const ABOUT := {"theme": "Muda o céu, a mesa e a bandeja", "hat": "Fica com o mascote na tela inicial", "fx": "Rastro, partículas e sons das peças", "song": "Toca quando você vence a fase"}
const CARD := Color("dff2ee")
const SOFT := Color("4f7780")
const TRAY := 4                 # fase usada de amostra para o tema
const DEMO := 2                 # fase curta que se joga sozinha para mostrar o efeito
var main: Node3D
var kind := "theme"
var sel := ""
var tabs := {}
var cards := {}                 # id -> {btn, state}
var grid: GridContainer
var scroll: ScrollContainer
var act: HBoxContainer
var about: PanelContainer
var view: Button                # tema: alterna entre o céu do início e a mesa da fase
var on_table := false
var jump: Tween
var sheet: PanelContainer
var stage: Control              # espaço livre entre o topo e o painel
var mascot: TextureRect
var sample: Board
var run := 0                    # troca a cada demonstração: a anterior para sozinha
var gone := false

func _init(m: Node3D) -> void: main = m; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var top: float = main.safe_top; var bot: float = main.safe_bot
	stage = Control.new(); stage.set_anchors_preset(Control.PRESET_FULL_RECT); stage.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(stage)
	main._put(UI.button("", Pal.PAPER, main.home, "back"), Control.PRESET_TOP_LEFT, Vector2(36, 40 + top), self)
	var ttl := UI.label("Loja", 84, Color.WHITE); ttl.add_theme_color_override("font_outline_color", Color("4b3570")); ttl.add_theme_constant_override("outline_size", 18)
	main._put(ttl, Control.PRESET_CENTER_TOP, Vector2(0, 50 + top), self)
	main._put(UI.coins(), Control.PRESET_TOP_RIGHT, Vector2(-36, 62 + top), self)
	sheet = PanelContainer.new(); var sb := UI.box(Pal.PAPER, 56, 0, Vector2(36, 32)); sb.corner_radius_bottom_left = 0; sb.corner_radius_bottom_right = 0; sb.content_margin_bottom = 36 + bot
	sheet.add_theme_stylebox_override("panel", sb); add_child(sheet)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 24); sheet.add_child(v)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14); v.add_child(row)
	for k in Shop.KINDS:
		var b := UI.button(Shop.KINDS[k], CARD, open.bind(k), "", 40, Vector2(0, 108), 34); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(b); tabs[k] = b
	scroll = ScrollContainer.new(); scroll.custom_minimum_size.y = 3 * 148 + 2 * 18; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; v.add_child(scroll)
	grid = GridContainer.new(); grid.columns = 2; grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; grid.add_theme_constant_override("h_separation", 18); grid.add_theme_constant_override("v_separation", 18); scroll.add_child(grid)
	act = HBoxContainer.new(); act.add_theme_constant_override("separation", 18); v.add_child(act)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE); sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	about = PanelContainer.new(); about.add_theme_stylebox_override("panel", UI.box(Pal.INK, 30, 0, Vector2(30, 10))); about.mouse_filter = Control.MOUSE_FILTER_IGNORE; about.add_child(UI.label("", 36, Color.WHITE, UI.body)); add_child(about)
	view = UI.button("", Pal.PAPER, _flip, "", 38, Vector2(0, 92), 32); add_child(view)
	mascot = UI.mascot(Shop.now("hat"), 720); stage.add_child(mascot); mascot.size = mascot.custom_minimum_size
	resized.connect(_layout); sheet.resized.connect(_layout); open("theme")

## Antes de sair: sem prévia, sem música e sem amostra no cenário.
func leave() -> void:
	if gone: return
	gone = true; Shop.trying = {}; Songs.stop(); _drop_sample()

func _exit_tree() -> void:
	if not gone: Shop.trying = {}

func _area() -> Rect2:
	var y: float = 210 + main.safe_top; return Rect2(60, y, size.x - 120, maxf(200, sheet.position.y - 110 - y))

func _layout() -> void:
	if gone or not is_inside_tree(): return
	var a := _area(); about.reset_size(); about.position = Vector2((size.x - about.size.x) / 2, sheet.position.y - 24 - about.size.y)
	view.reset_size(); view.position = Vector2((size.x - view.size.x) / 2, sheet.position.y - 20 - view.size.y)
	# o enfeite passa do topo do mascote: a conta reserva esse espaço
	var k := minf(1.0, a.size.y / (mascot.size.y * 760 / 560)); mascot.scale = Vector2.ONE * k; mascot.pivot_offset = Vector2.ZERO
	mascot.position = Vector2(size.x / 2 - mascot.size.x * k / 2, a.end.y - mascot.size.y * k - maxf(0, a.size.y - mascot.size.y * k * 760 / 560) / 2)
	if sample: main._frame_in(sample, a)

func open(k: String) -> void:
	if gone: return
	var had: bool = Shop.trying.has("theme") or on_table; on_table = false; kind = k; Shop.trying = {}; Songs.stop(); sel = Shop.now(k); run += 1; _drop_sample()
	if had: main._scenery(0)
	for t in tabs: UI.paint(tabs[t], Pal.BLOCK[4] if t == k else CARD, 34)
	for c in grid.get_children(): grid.remove_child(c); c.queue_free()
	cards = {}; scroll.scroll_vertical = 0
	for i in Shop.list(k): _card(i)
	about.get_child(0).text = ABOUT[k] if k != "song" or Save.sound else "Ligue o som do jogo para ouvir"; about.visible = k != "theme"; view.visible = k == "theme"; view.text = "Ver a mesa das fases"; mascot.visible = k in ["hat", "song"]; UI.dress(mascot, Shop.now("hat"))
	if k == "theme": _sample(TRAY)
	elif k == "fx": _sample(DEMO)
	refresh(); _layout()

func _card(i: Dictionary) -> void:
	var b := UI.button("", CARD, choose.bind(i.id), "", 40, Vector2(0, 148), 36); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.mouse_filter = Control.MOUSE_FILTER_PASS; grid.add_child(b)
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 20); b.add_child(h); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 20; h.offset_right = -14; h.offset_bottom = -13
	var bd := Badge.new(kind, i.id); bd.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(bd)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 0); h.add_child(v)
	var nm := UI.label(i.name, 40); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(nm)
	var s := HBoxContainer.new(); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; s.add_theme_constant_override("separation", 8); v.add_child(s); cards[i.id] = {"btn": b, "state": s}

## Estado de cada item e o botão grande, depois de tocar, comprar ou trocar.
func refresh() -> void:
	if gone: return
	var used: String = Save.using.get(kind, ""); if not Shop.owns(kind, used): used = Shop.ITEMS[kind][0].id
	for id in cards:
		var s: HBoxContainer = cards[id].state; UI.paint(cards[id].btn, Pal.AQUA if id == sel else CARD, 36)
		for c in s.get_children(): s.remove_child(c); c.queue_free()
		if not Shop.owns(kind, id): s.add_child(UI.image("coin", 40)); s.add_child(UI.label(str(Shop.item(kind, id).price), 36))
		else: s.add_child(UI.label("Em uso" if id == used else "Já é seu", 32, Color("0b7a3b") if id == used else SOFT, UI.body))
	for c in act.get_children(): act.remove_child(c); c.queue_free()
	var it := Shop.item(kind, sel); var mine: bool = kind == "song" and sel == "mine"
	if not Shop.owns(kind, sel):
		var miss: int = it.price - Save.coins
		if miss > 0: _action("Faltam %d moedas" % miss, Color("d5dfe0"), func(): Sfx.play("locked"))
		else: _action("Comprar por %d" % it.price, Pal.RED, _buy, "coin.png")
	elif mine and not Songs.has_mine(): _action("Escolher música", Pal.RED, main.pick_song, "music.svg")
	else:
		if sel == used: _action("Em uso", Color("d5dfe0"), func(): pass)
		else: _action("Usar", Pal.RED, _use)
		if mine: _action("Trocar música", Pal.AQUA, main.pick_song, "music.svg")

func _action(txt: String, col: Color, cb: Callable, icon := "") -> void:
	var b := UI.button("", col, cb, "", 50, Vector2(0, 140), 44); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; act.add_child(b); var ink: Color = b.get_theme_color("font_color")
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 18); b.add_child(h); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_bottom = -13
	if icon != "": var im := UI.image(icon, 58); h.add_child(im); if icon.ends_with(".svg"): im.modulate = ink
	h.add_child(UI.label(txt, 50, ink))

func _flip() -> void:
	on_table = not on_table; main._scenery(TRAY if on_table else 0); view.text = "Ver o céu do início" if on_table else "Ver a mesa das fases"; _layout()

## Mostra ou toca o item, sem comprar.
func choose(id: String) -> void:
	if gone: return
	sel = id; Shop.trying = {kind: id}; run += 1
	match kind:
		"theme": main._scenery(TRAY if on_table else 0); _sample(TRAY); _hop(sample)
		"hat": UI.dress(mascot, id); _bounce()
		"fx": _sample(DEMO); _play(run)
		"song":
			_bounce(); Songs.stop()
			if id != "mine" or Songs.has_mine(): Songs.preview(id)
	refresh()

func _buy() -> void:
	if not Shop.buy(kind, sel): refresh(); return
	Sfx.play("coin"); Save.buzz(30); main._coins(0)
	if kind == "song" and sel == "mine": refresh(); main.pick_song()
	else: _use()

func _use() -> void: Shop.use(kind, sel); refresh(); if mascot.visible: _bounce()

func _bounce() -> void:
	if jump: jump.kill()
	_layout(); var k := mascot.scale.x; mascot.pivot_offset = Vector2(mascot.size.x / 2, mascot.size.y); mascot.position -= mascot.pivot_offset * (1 - k)
	jump = mascot.create_tween(); mascot.scale = Vector2(1.1, .88) * k; jump.tween_property(mascot, "scale", Vector2.ONE * k, .7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# ---------------- amostra 3D ----------------
func _sample(level_n: int) -> void:
	_drop_sample(); sample = Board.new(); sample.cam = main.cam; main.add_child(sample); sample.set_process_unhandled_input(false); sample.build(main.levels[level_n - 1], level_n)
	if is_inside_tree(): main._frame_in(sample, _area())

## Some já, mas só é liberada quando os efeitos no meio do caminho terminam.
func _drop_sample() -> void:
	if not sample: return
	var b := sample; sample = null; b.hide(); b.live = false; b.held = -1; main.get_tree().create_timer(2.0).timeout.connect(b.queue_free)

func _hop(b: Board) -> void:
	var t := b.create_tween(); b.scale = Vector3.ONE * .9; t.tween_property(b, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Joga a fase curta uma vez, com o rastro, as partículas e os sons do efeito escolhido.
func _play(me: int) -> void:
	var b := sample; await get_tree().create_timer(.35).timeout
	for s in main.levels[DEMO - 1].sol:
		if me != run or gone: return
		var i := int(s[0]); var goal := Vector2i(int(s[1]), int(s[2])); var way := b.lg.path(i, goal); b.press(Vector2(b.lg.blocks[i].x, b.lg.blocks[i].y) + Vector2(b.lg.blocks[i].s[0]) + Vector2(.5, .5))
		if int(s[3]) >= 0: way.append(goal + Logic.D[b.lg.gates[int(s[3])].side])
		var at := b.pos
		for q in way:   # anda em velocidade de dedo, para o rastro aparecer
			var to := Vector2(q); var g := 0
			while b.held == i and g < 90 and (at != to or b.pos.distance_to(to) > .08):
				g += 1; at = at.move_toward(to, get_process_delta_time() * 9.0); b.auto_target = at; await get_tree().process_frame
				if me != run or gone: return
		b.release(); b.auto_target = null; await get_tree().create_timer(.25).timeout
	await get_tree().create_timer(1.3).timeout
	if me == run and not gone: _sample(DEMO); _hop(sample)

## Desenho redondo de cada item na lista.
class Badge extends Control:
	const SKY := ["7f86ec", "ffb7c6", "8cd9c9"]
	const TINT := {"classic": "2a7de1", "bubble": "38b6e8", "candy": "ff6fae", "star": "f5a800", "arcade": "7a3fe0", "lofi": "7a5ac8", "caixinha": "20a8b9", "8bit": "35a84b", "festa": "ff7a1f", "mine": "f0443a"}
	var kind: String
	var id: String
	var mini: Texture2D
	func _init(k: String, i: String) -> void:
		kind = k; id = i; custom_minimum_size = Vector2(100, 100); mouse_filter = Control.MOUSE_FILTER_IGNORE
		if kind == "hat":
			clip_contents = true; var m := UI.mascot(id, 104); m.size = m.custom_minimum_size; m.position = Vector2(-2, 100 - m.size.y + 4 if id == "none" else 100 - m.size.y + 14); add_child(m)
		elif kind == "song": var n := UI.image("music.svg", 56); n.position = Vector2(20, 22); n.size = Vector2(56, 56); add_child(n)
	func _draw() -> void:
		var c := Vector2(50, 50)
		if kind == "theme":
			var own = Made.look("theme", id).get("sky"); var s: Array = own if own is Array and own.size() == 3 else SKY
			if Themes.LOOKS.has(id):   # a própria pintura, em miniatura; mini segura a textura, que o desenho não guarda
				if mini == null: mini = load("res://assets/art/%s_mini.webp" % Themes.LOOKS[id].art)
				var pts := PackedVector2Array(); var uvs := PackedVector2Array()
				for k in 48: var v := Vector2.from_angle(k * TAU / 48); pts.append(c + v * 48); uvs.append(Vector2(.5, .5) + v * .5)
				draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, mini); draw_arc(c, 47.5, 0, TAU, 60, Color(1, 1, 1, .9), 3, true); return
			draw_circle(c, 48, Color(s[0]), true, -1, true); _cap(c, 48, .05, Color(s[1])); _cap(c, 48, .5, Color(s[2]))
		elif kind != "hat": draw_circle(c, 48, Made.color(Made.look(kind, id).get("color", TINT.get(id, "2a7de1")), Color("2a7de1")), true, -1, true)
		if kind != "fx": return
		var own := Made.image("fx", id)
		if own: var s := Vector2(own.get_width(), own.get_height()) * 62.0 / maxi(own.get_width(), own.get_height()); draw_texture_rect(own, Rect2(c - s / 2, s), false); return
		var w := Color.WHITE
		match id:
			"bubble": draw_arc(Vector2(42, 56), 20, 0, TAU, 40, w, 6, true); draw_arc(Vector2(68, 32), 11, 0, TAU, 30, w, 5, true)
			"candy": draw_circle(c, 17, w, true, -1, true); draw_colored_polygon(PackedVector2Array([Vector2(36, 50), Vector2(16, 36), Vector2(16, 64)]), w); draw_colored_polygon(PackedVector2Array([Vector2(64, 50), Vector2(84, 36), Vector2(84, 64)]), w)
			"star":
				var p := PackedVector2Array(); for k in 10: p.append(c + Vector2.UP.rotated(k * TAU / 10) * (30.0 if k % 2 == 0 else 13.0))
				draw_colored_polygon(p, w)
			"arcade": for q in [Vector2(2, 0), Vector2(1, 1), Vector2(2, 1), Vector2(3, 1), Vector2(0, 2), Vector2(1, 2), Vector2(3, 2), Vector2(4, 2), Vector2(1, 3), Vector2(2, 3), Vector2(3, 3), Vector2(2, 4)]: draw_rect(Rect2(Vector2(22, 22) + q * 11.2, Vector2(11.4, 11.4)), w)
			_: for q in [Rect2(24, 44, 30, 30), Rect2(56, 26, 20, 20), Rect2(60, 58, 13, 13)]: draw_rect(q, w)
	## Parte de baixo do círculo, a partir de y (−1 topo, 1 base).
	func _cap(c: Vector2, r: float, y: float, col: Color) -> void:
		var a := asin(y); var p := PackedVector2Array()
		for k in 33: var t := lerpf(a, PI - a, k / 32.0); p.append(c + Vector2(cos(t), sin(t)) * r)
		draw_colored_polygon(p, col)
