extends Node3D
## Fluxo do jogo: início, fases, partida, vitória e dicas.
const PRICE := {"freeze": 100, "hammer": 150, "magnet": 250, "hint": 500}
const HELP_AFTER := 45.0      # segundos sem sair nenhuma peça até a primeira dica
const GUIDES := 3             # jogadas que a dica paga mostra; a última vai até uma peça sair
const HELP_MORE := 15.0       # depois, até mostrar o caminho
const STAR_OFF := Color(.35, .6, .6, .28)
const STAR := [0.6, 0.85]     # fração do tempo da fase para 3 e para 2 estrelas
const NAMES := {"freeze": "Congelar", "hammer": "Martelo", "magnet": "Ímã", "hint": "Dica"}
const HARD := 1000              # Desafio 1 = fase 1001: estrelas e partidas guardadas ficam separadas das normais
const TIPS := {1001: "O cadeado abre quando a peça com a chave sai", 1009: "O caixote quebra quando outras peças saem", 1012: "No tapete só passa peça da mesma cor", 1014: "Três cores: a peça sai por três portas, uma de cada vez",
	1: "Arraste a peça até a porta da mesma cor", 6: "A seta mostra para onde a peça desliza", 8: "Peças só saem se couberem na porta", 10: "Fase xadrez: comece perto das portas",
	11: "O gelo quebra quando outras peças saem", 16: "Miolo de outra cor: a peça tem duas camadas", 21: "Porta trancada: tire outras peças para abrir",
	41: "Pode sair: a fase continua de onde parou", 81: "O cadeado abre quando a peça com a chave sai", 92: "No tapete só passa peça da mesma cor",
	97: "O caixote quebra quando outras peças saem", 102: "Três cores: a peça sai por três portas, uma de cada vez"}
var levels: Array
var dares: Array               # as fases do modo Desafio
var mode_hard := false         # aba aberta na tela de fases
var cam: Camera3D
var ui: Control
var screen: Control            # tela atual
var pop: Control               # janela por cima
var board: Board
var table: MeshInstance3D
var sky_mat: ShaderMaterial
var petals: Petals
var toys: House                # a escultura da tela inicial
var n := 1
var spent := 0.0              # segundos gastos na fase
var limit := 0.0
var saved_at := 0.0           # quando a partida foi guardada pela última vez
var running := false
var started := false
var paused := false
var ended := false
var frost := 0.0
var shake := 0.0
var cam_base := Vector3.ZERO
var timer_l: Label
var jar: Jar
var hint: PanelContainer
var hint_l: Label
var stage: Node3D              # disco, viga e anel em volta do tabuleiro, só no visual padrão
var boosters := {}
var mode := ""
var frost_r: ColorRect
var hand: TextureRect
var stars_ui: Array = []
var lit := 3                  # estrelas que ainda dá para ganhar
var stuck := 0.0              # segundos desde a última peça que saiu
var help_at := HELP_AFTER
var help_stage := 0           # 0 nada, 1 mostrou a peça, 2 mostrou o caminho
var plan: Array = []          # arrastes até a próxima saída
var wants := false            # pediu a dica pelo botão; só paga quando ela aparece
var guided := false           # dica paga: mostra os próximos GUIDES arrastes, um depois do outro
var guides := 0               # quantos ainda faltam
var mark: Node3D              # contorno no lugar da peça; fica enquanto ela é arrastada
var guide := [-1, -1]         # peça e cor da jogada mostrada
var solver: Solver
var threads: Array = []       # buscas ainda rodando
var aid: Array = []           # o que a dica pôs na tela
var safe_top := 0.0
var safe_bot := 0.0
var shown := []               # progresso que a tela inicial está mostrando
var back_at := -1             # quadro do último "voltar"
var asked := false            # já pediu para entrar de novo nesta sessão

func _ready() -> void:
	randomize(); UI.init()
	levels = Logic.all(); dares = Logic.all(true)
	# quem já tinha terminado tudo ganha as fases novas ao atualizar
	while Save.level < levels.size() and Save.stars.has(Save.level): Save.level += 1
	_world()
	var cl := CanvasLayer.new(); add_child(cl)
	ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(ui)
	petals = Petals.new(); ui.add_child(petals); frost_r = ColorRect.new(); frost_r.set_anchors_preset(Control.PRESET_FULL_RECT); frost_r.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(frost_r)
	var sh := Shader.new(); sh.code = "shader_type canvas_item; uniform float k=0.0; void fragment(){ vec2 d=abs(UV-.5)*2.; float n=.5+.25*sin(UV.x*38.+sin(UV.y*21.)*2.)+.25*sin(UV.y*61.+sin(UV.x*17.)*3.); float e=max(pow(d.x,6.),pow(d.y,9.)); COLOR=vec4(.88,.97,1.,clamp(e*(.75+n*.35),0.,.9)*k);} "
	var sm := ShaderMaterial.new(); sm.shader = sh; frost_r.material = sm
	if OS.has_feature("mobile"):
		var sa := DisplayServer.get_display_safe_area(); var ws := DisplayServer.window_get_size(); var k := get_viewport().get_visible_rect().size.y / ws.y
		safe_top = sa.position.y * k; safe_bot = maxf(0, ws.y - sa.end.y) * k
	get_tree().quit_on_go_back = false
	get_viewport().size_changed.connect(func(): if board: _frame())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo"): add_child(load("res://tests/demo.gd").new()); return
	Cloud.changed.connect(_synced); home()

## Cenário: o céu nas telas de menu e um tema de mesa a cada dez fases.
const THEMES := [["c3cdca", "a3b1b0"], ["d6cbbb", "b9aa96"], ["b9c8d2", "95a9b6"], ["d3c0b6", "b59d91"], ["c0cbb9", "9dac96"], ["cfc6cf", "aca1ae"], ["d9cfae", "bcae88"], ["c6cacd", "a2a9ae"]]
func _scenery(level_n: int) -> void:
	if level_n == 0: table.material_override = sky_mat; table.position.y = -9
	else:
		var m: ShaderMaterial = table.get_meta("mat"); var c: Array = THEMES[((level_n - 1) / 10) % THEMES.size()]
		m.set_shader_parameter("a", Color(c[0])); m.set_shader_parameter("b", Color(c[1])); table.material_override = m; table.position.y = -.36
	petals.visible = level_n <= 0 or (level_n - 1) / 10 % 4 == 1; Music.rainy(level_n > 0 and (level_n - 1) / 10 % 4 == 3)
	Themes.scenery(self, level_n)
	var art := not Themes.look(Shop.now("theme")).is_empty()
	if toys: toys.paint(table.material_override if art else null)
	if not art: petals.visible = false
	if stage: stage.queue_free(); stage = null
	if level_n > 0 and not art:
		stage = Node3D.new(); add_child(stage); var s: Node3D = (load("res://assets/models/cenario/fase.glb") as PackedScene).instantiate(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/gesso.gdshader")
		for p in s.find_children("*", "MeshInstance3D", true, false): var o := MeshInstance3D.new(); o.mesh = p.mesh; o.name = p.name; o.material_override = m; stage.add_child(o)
		s.free()

## O cenário acompanha o tamanho do tabuleiro.
func _frame_stage() -> void:
	if not stage or not board or not board.lg: return
	var w: float = board.lg.w; var h: float = board.lg.h; var k := (w + 1.4) / 7.6
	for p in [["Alto", -h * .5 - 1.7 - .6 * k], ["Baixo", h * .5 + 2.1]]: var o: Node3D = stage.get_node(p[0]); o.scale = Vector3.ONE * k; o.position = Vector3(0, -.36, p[1])

func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]: _keep()
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if back_at == Engine.get_process_frames(): return   # o Android avisa duas vezes no mesmo quadro
		back_at = Engine.get_process_frames()
		if Songs.back(): return   # estava escolhendo a música
		if running and not pop: pause()
		elif pop and not running and not board: _close()
		elif screen and screen.name == "Entrar" and screen.get_children().any(func(c): return c is AccountScreen and c.back()): pass
		elif screen and screen.name in ["Home", "Entrar"]: get_tree().quit()
		else: home()
	elif w == NOTIFICATION_APPLICATION_PAUSED and running and not pop: pause()

func _world() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Pal.AQUA
	var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("ffffff"); pm.sky_horizon_color = Color("d3dbd6"); pm.ground_bottom_color = Color("a3b1b0"); pm.ground_horizon_color = Color("d3dbd6"); pm.sun_angle_max = 25; sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("dfe8ec"); e.ambient_light_energy = .42; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-58, -38, 0); s.light_energy = .92; s.light_color = Color("fff6e6"); s.shadow_enabled = true; s.shadow_blur = 1.6; s.shadow_opacity = .62; s.directional_shadow_max_distance = 70; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; add_child(s)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": s.light_energy = .60; e.ambient_light_energy = .30   # sem Vulkan a luz soma em sRGB e estoura
	cam = Camera3D.new(); cam.fov = 26; cam.rotation_degrees.x = -68; add_child(cam)
	var t := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(80, 80); t.mesh = pl; t.position.y = -.36; var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/table.gdshader"); t.material_override = tm; add_child(t); table = t; t.set_meta("mat", tm); sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader")

## Aproxima a câmera até o tabuleiro caber entre o topo e as ajudas.
func _frame() -> void:
	var vs := get_viewport().get_visible_rect().size; _frame_in(board, Rect2(26, 330 + safe_top, vs.x - 52, vs.y - 330 - 290 - safe_top - safe_bot))

func _frame_in(b3: Board, area: Rect2) -> void:
	var hw := b3.lg.w * .5 + 1.08; var hh := b3.lg.h * .5 + 1.08; var back := cam.basis.z; var off := Vector3.ZERO; var dist := 40.0
	for it in 24:
		cam.position = back * dist + off
		var r := Rect2(cam.unproject_position(Vector3(-hw, .4, -hh)), Vector2.ZERO)
		for c in [Vector3(hw, .4, -hh), Vector3(-hw, .4, hh), Vector3(hw, .4, hh)]: r = r.expand(cam.unproject_position(c))
		var k := maxf(r.size.x / area.size.x, r.size.y / area.size.y); dist = clampf(dist * k, 17, 70)
		var a := cam.unproject_position(Vector3.ZERO); var b := cam.unproject_position(Vector3(0, 0, 1)); off.z += (r.get_center().y - area.get_center().y) / (b.y - a.y)
	cam_base = back * dist + off; cam.position = cam_base

func _process(dt: float) -> void:
	if shake > 0: shake = maxf(0, shake - dt * 1.1); cam.position = cam_base + cam.basis * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * .35
	frost = maxf(0, frost - (dt if running and not pop else 0.0)); var k: float = frost_r.material.get_shader_parameter("k") if frost_r.material.get_shader_parameter("k") != null else 0.0
	frost_r.material.set_shader_parameter("k", move_toward(k, 1.0 if frost > 0 else 0.0, dt * 3))
	if running and started and not pop and limit > 0 and frost <= 0 and not ended:
		spent += dt; _clock(); saved_at += dt
		if saved_at > 5: _keep()
	if running and not pop and board.live and not ended:
		stuck += dt
		if stuck >= help_at and mode == "" and board.held < 0 and not hand and not solver: _help()

func _clock() -> void:
	if limit <= 0: timer_l.text = "Sem pressa"; timer_l.add_theme_font_size_override("font_size", 52); return
	var s := floori(spent); timer_l.text = "%d:%02d" % [s / 60, s % 60]; timer_l.add_theme_color_override("font_color", Color("2a8fd8") if frost > 0 else Pal.INK)
	var now := _stars()
	while lit > now:   # passou do tempo desta estrela
		lit -= 1; var im: TextureRect = stars_ui[lit]; im.pivot_offset = im.size / 2
		var t := im.create_tween(); t.tween_property(im, "scale", Vector2.ONE * 1.4, .15); t.tween_property(im, "modulate", STAR_OFF, .25); t.parallel().tween_property(im, "scale", Vector2.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## O tempo só decide as estrelas: a fase nunca acaba por causa dele.
func _stars() -> int: return 3 if limit <= 0 or spent < limit * STAR[0] else 2 if spent < limit * STAR[1] else 1

func _screen(nm: String) -> Control:
	for c in (screen.get_children() if screen else []): if c is ShopScreen: c.leave()   # antes de montar o cenário da próxima tela
	if screen: screen.queue_free()
	if pop: pop.queue_free(); pop = null
	screen = Control.new(); screen.name = nm; screen.set_anchors_preset(Control.PRESET_FULL_RECT); screen.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(screen); return screen

## Guarda a partida em andamento (posições, relógio e o que já saiu).
func _keep() -> void:
	if not board or not started or ended or board.lg.alive == 0: return
	saved_at = 0; Save.keep_run(n, {"key": Logic.key(lv(n)), "blocks": board.lg.snapshot(), "left": limit - spent, "frost": frost})

## A fase pelo número; {} se não existir.
func lv(i: int) -> Dictionary:
	var l := dares if i > HARD else levels; i -= HARD if i > HARD else 0
	return l[i - 1] if i >= 1 and i <= l.size() else {}

static func title(i: int) -> String: return "Desafio %d" % (i - HARD) if i > HARD else "Fase %d" % i

## A partida guardada da fase, se ainda servir ({} = nenhuma).
func _run(level_n: int) -> Dictionary:
	if lv(level_n).is_empty(): return {}
	var r: Dictionary = Save.runs.get(level_n, {})
	return r if r and r.key == Logic.key(lv(level_n)) else {}

func _drop_board() -> void:
	_keep(); _unhelp(); plan = []; wants = false; guided = false; if solver: solver.stop = true; solver = null
	running = false; mode = ""; frost = 0
	if board: board.queue_free(); board = null
	_drop_toys()

func _put(c: Control, preset: int, pos: Vector2, parent: Control = null) -> Control:
	(parent if parent else screen).add_child(c); c.set_anchors_preset(preset); var m := c.get_combined_minimum_size().max(c.custom_minimum_size)
	var ax := c.anchor_left; var ay := c.anchor_top   # 0, .5 ou 1: cresce para longe da borda
	c.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(ax * 2)]; c.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(ay * 2)]
	c.offset_left = pos.x - m.x * ax; c.offset_right = pos.x + m.x * (1 - ax); c.offset_top = pos.y - m.y * ay; c.offset_bottom = pos.y + m.y * (1 - ay); return c

# ---------------- início ----------------
func home() -> void:
	if Cloud.gate(): enter(); return
	_drop_board(); shown = _progress(); _screen("Home"); _toys(); _scenery(0); Music.muffle(false)
	_put(UI.coins(), Control.PRESET_TOP_RIGHT, Vector2(-36, 44 + safe_top))
	var logo := UI.label("desmonta", 208, UI.ink()); if Themes.LOOKS.has(Shop.now("theme")): logo.add_theme_constant_override("outline_size", 22); logo.add_theme_color_override("font_outline_color", Color(Pal.INK, .75))
	_put(logo, Control.PRESET_TOP_LEFT, Vector2(66, 120 + safe_top)); _sculpture(); _radio()
	var lvl := mini(Save.level, levels.size())
	if _run(Save.last): lvl = Save.last
	var half := not _run(lvl).is_empty()
	var play := UI.button(("Continuar " if half else "Jogar ") + title(lvl).to_lower(), Pal.RED, func(): game(lvl), "play", 74, Vector2(936, 208), 54); play.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT; play.alignment = HORIZONTAL_ALIGNMENT_LEFT; for k in ["normal", "hover", "pressed", "hover_pressed"]: play.get_theme_stylebox(k).content_margin_left = 60; play.get_theme_stylebox(k).content_margin_right = 52
	_put(play, Control.PRESET_CENTER_BOTTOM, Vector2(0, -412 - safe_bot)); UI.pop_in(play, .2)
	play.resized.connect(func(): play.pivot_offset = play.size / 2)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 22); var wide := Vector2(297, 196)
	for b in [UI.button("Fases", Pal.PAPER, func(): select(false), "grid", 42, wide), UI.button("Loja", Pal.PAPER, shop, "shop", 42, wide), UI.button("Opções", Pal.PAPER, options, "options", 42, wide)]: b.add_theme_constant_override("icon_max_width", 64); b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_font_override("font", UI.body); row.add_child(b)
	_put(row, Control.PRESET_CENTER_BOTTOM, Vector2(0, -192 - safe_bot)); UI.pop_in(row, .3)
	var by := Button.new(); by.flat = true; by.focus_mode = Control.FOCUS_NONE; by.text = "Desenvolvido por Gabriel Vieira"; by.add_theme_font_override("font", UI.body); by.add_theme_font_size_override("font_size", 38)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: by.add_theme_color_override(k, Color("fff3dc") if Themes.LOOKS.has(Shop.now("theme")) else Pal.INK)
	if Themes.LOOKS.has(Shop.now("theme")): by.add_theme_constant_override("outline_size", 14); by.add_theme_color_override("font_outline_color", Pal.INK)
	by.custom_minimum_size = Vector2(700, 76); by.pressed.connect(credits); _put(by, Control.PRESET_CENTER_BOTTOM, Vector2(0, -88 - safe_bot))
	var vl := UI.label("Versão " + Update.current, 32, by.get_theme_color("font_color"), UI.body)
	if Themes.LOOKS.has(Shop.now("theme")): vl.add_theme_constant_override("outline_size", 14); vl.add_theme_color_override("font_outline_color", Pal.INK)
	_put(vl, Control.PRESET_CENTER_BOTTOM, Vector2(0, -52 - safe_bot))
	Update.check(self); news()

# ---------------- conta ----------------
func enter() -> void:
	_drop_board(); _screen("Entrar"); _toys(); _scenery(0); Music.muffle(false); toys.root.hide(); screen.add_child(AccountScreen.new(self)); Update.check(self)

func account() -> void:
	if Cloud.uid == "" or Cloud.expired: Cloud.skip = false; enter()
	else: AccountScreen.open(self)

## Na tela inicial, sem outra janela: presente novo ou sessão que caiu.
func news() -> void:
	if pop or not screen or screen.name != "Home": return
	for g in Cloud.news:
		if g.kind != "coins" and (not Shop.KINDS.has(g.kind) or Shop.item(g.kind, g.id).id != g.id): continue   # item de uma versão mais nova: espera atualizar
		Cloud.seen(g); AccountScreen.gift(self, g); return
	if Cloud.expired and not asked: asked = true; AccountScreen.again(self)

func _progress() -> Array: return [Save.level, Save.coins, Shop.now("hat"), Shop.now("theme")]

## A nuvem pode ter mudado o save: atualiza o que está na tela.
func _synced() -> void:
	if not screen: return
	if screen.name == "Home" and not pop:
		if shown != _progress(): home()
		else: news()
		return
	for c in screen.find_children("*", "PanelContainer", true, false): if c.has_meta("label"): c.get_meta("label").text = str(Save.coins)
	for c in screen.get_children(): if c is ShopScreen: c.refresh()
	if board and screen.name == "Partida": for k in boosters: _tag(k)

## Área de toque sobre a escultura: tocar desmonta na hora.
func _sculpture() -> void:
	var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(900, 1000); for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	_put(b, Control.PRESET_CENTER, Vector2(0, 40)); b.pressed.connect(func(): toys.burst(); Sfx.play("pick"); Save.buzz(12))

## Faixa que está tocando; tocar nela pula para a próxima.
func _radio() -> void:
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.icon = load("res://assets/icons/music.svg"); b.add_theme_constant_override("icon_max_width", 40); b.add_theme_font_override("font", UI.body); b.add_theme_font_size_override("font_size", 34)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(k, Pal.INK)
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.box(Color(1, 1, 1, .72), 34, 0, Vector2(22, 9)))
	b.text = Music.title; b.pressed.connect(func(): Sfx.play("button"); Music.skip()); _put(b, Control.PRESET_TOP_LEFT, Vector2(36, 44 + safe_top)); b.visible = Save.music
	var f := func(t: String): if is_instance_valid(b): b.text = t; b.reset_size()
	Music.changed.connect(f); b.tree_exiting.connect(func(): Music.changed.disconnect(f)); b.set_meta("radio", true); b.name = "Radio"

## Som, vibração, conta e atualização. A marca "options" deixa o aviso de versão nova abrir por cima.
func options() -> void:
	var v := _popup(); pop.set_meta("options", true); v.add_child(UI.label("Opções", 88))
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 28); v.add_child(h)
	for t in [["Música", "music", "music", "nomusic"], ["Sons", "sound", "sound", "mute"], ["Vibração", "haptics", "buzz", "nobuzz"]]:
		var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 14); var b := _toggle(t[1], t[2], t[3], Pal.AQUA); b.custom_minimum_size = Vector2(208, 132); c.add_child(b); c.add_child(UI.label(t[0], 36, Color("5b686b"), UI.body)); h.add_child(c)
	if Cloud.on: v.add_child(UI.button("Conta", Pal.AQUA, func(): _close(); account(), "user", 50, Vector2(0, 136)))
	var up := UI.button(Update.label(), Pal.AQUA, func(): Update.ask(self), "", 46, Vector2(0, 136)); Update.told.connect(up.set_text); v.add_child(up)
	v.add_child(UI.label("Versão " + Update.current, 34, Color("5b686b"), UI.body)); v.add_child(UI.button("Fechar", Pal.RED, _close, "", 50, Vector2(0, 136)))

func credits() -> void:
	Sfx.play("button"); var v := _popup(); v.add_theme_constant_override("separation", 14); v.add_child(UI.label("Créditos", 88))
	for c in [["Desenvolvido por", "Gabriel Vieira"], ["Música lofi", "HoliznaCC0"], ["Pinturas", "Van Gogh e Hokusai"], ["Sons", "zq, Kenney e OpenGameArt"], ["Feito com", "Godot e Blender"]]:
		var g := Control.new(); g.custom_minimum_size.y = 8; v.add_child(g); v.add_child(UI.label(c[0], 34, Color("5b686b"), UI.body)); v.add_child(UI.label(c[1], 64 if c[1] == "Gabriel Vieira" else 46, Pal.RED if c[1] == "Gabriel Vieira" else Pal.INK))
	var s := Control.new(); s.custom_minimum_size.y = 20; v.add_child(s); v.add_child(UI.button("Fechar", Pal.AQUA, _close, "", 50, Vector2(0, 136)))

func shop() -> void:
	_drop_board(); _screen("Shop"); cam_base = cam.basis.z * 30; cam.position = cam_base; _scenery(0); Music.muffle(false); screen.add_child(ShopScreen.new(self))

## Escolhe o arquivo da "Minha música" e já deixa em uso. Fica aqui porque a loja pode ter sido fechada antes da resposta.
func pick_song() -> void:
	Songs.pick(func(ok: bool):
		if ok: Shop.use("song", "mine")
		if screen: for c in screen.get_children(): if c is ShopScreen: c.refresh())

func _toggle(key: String, on: String, off: String, col := Pal.PAPER) -> Button:
	var b := UI.button("", col, func(): pass, on if Save.get(key) else off, 46, Vector2(124, 124))
	b.pressed.connect(func(): Save.set(key, not Save.get(key)); Save.store(); Music.apply(); if screen.has_node("Radio"): screen.get_node("Radio").visible = Save.music; b.icon = load("res://assets/icons/%s.svg" % (on if Save.get(key) else off)))
	return b

func _drop_toys() -> void:
	if toys: toys.queue_free(); toys = null
	cam.make_current()

func _toys() -> void:
	cam_base = cam.basis.z * 30; cam.position = cam_base
	toys = House.new(); add_child(toys)

## Tela de fases, com a escolha do modo: Normal abre uma por vez, Desafio já vem toda aberta.
func select(hard := mode_hard) -> void:
	mode_hard = hard; var list := dares if hard else levels; var add := HARD if hard else 0
	_drop_board(); _screen("Fases"); cam_base = cam.basis.z * 30; cam.position = cam_base; _scenery(0)
	_put(UI.button("", Pal.PAPER, home, "back"), Control.PRESET_TOP_LEFT, Vector2(36, 40 + safe_top)); _put(UI.label("Fases", 84, UI.ink()), Control.PRESET_CENTER_TOP, Vector2(0, 50 + safe_top)); _put(UI.coins(), Control.PRESET_TOP_RIGHT, Vector2(-36, 62 + safe_top))
	var sc := ScrollContainer.new(); sc.set_anchors_preset(Control.PRESET_FULL_RECT); sc.offset_top = (450 if hard else 372) + safe_top; sc.offset_left = 50; sc.offset_right = -50; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; screen.add_child(sc)
	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 20)
	for k in 2: var on: bool = (k == 1) == hard; tabs.add_child(UI.button(["Normal", "Desafio"][k], (Pal.BLOCK[5] if k else Pal.BLOCK[4]) if on else Pal.PAPER, func(): if not on: select(k == 1), "", 50, Vector2(478, 124)))
	_put(tabs, Control.PRESET_CENTER_TOP, Vector2(0, 212 + safe_top))
	if hard: _put(UI.label("As mais difíceis do jogo. Todas têm solução.", 38, UI.ink(), UI.body), Control.PRESET_CENTER_TOP, Vector2(0, 362 + safe_top))
	var gr := GridContainer.new(); gr.columns = 4; gr.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER; gr.add_theme_constant_override("h_separation", 26); gr.add_theme_constant_override("v_separation", 26); sc.add_child(gr)
	for i in range(1, list.size() + 1):
		var open := hard or i <= Save.level; var hd := int(list[i - 1].hard); var col: Color = Pal.AQUA if not open else [Pal.BLOCK[4], Pal.BLOCK[1], Pal.BLOCK[5]][hd]
		var b := UI.button(str(i), col, func(): game(add + i), "", 72, Vector2(225, 225), 44); b.disabled = not open; b.mouse_filter = Control.MOUSE_FILTER_PASS
		var ds := UI.box(Color(Pal.PAPER, .55), 44, 13); b.add_theme_stylebox_override("disabled", ds); b.add_theme_color_override("font_disabled_color", Color("7d8c8d")); gr.add_child(b)
		if open and Save.stars.has(add + i):
			var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 0); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for s in Save.stars[add + i]: h.add_child(UI.image("star", 50))
			b.add_child(h); h.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); h.offset_top = -72; h.offset_bottom = -20
		if i <= 28: UI.pop_in(b, .02 + ((i - 1) / 4 + (i - 1) % 4) * .035)
	await get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_vertical = 0 if hard else maxi(0, (mini(Save.level, levels.size()) - 1) / 4 * 251 - 500)

# ---------------- partida ----------------
func game(level_n: int, fresh := false) -> void:
	_drop_board(); if fresh: Save.drop_run(level_n)
	n = level_n; var l := lv(n); var run := _run(n); _screen("Partida")
	_scenery(n); Music.muffle(false); board = Board.new(); board.cam = cam; add_child(board); board.build(l, n, run.get("blocks", [])); _frame(); _frame_stage()
	limit = float(l.time); spent = limit - run.get("left", limit); frost = run.get("frost", 0.0); saved_at = 0; started = false; ended = false; stuck = 0; help_at = HELP_AFTER; help_stage = 0; running = true
	var tl := HBoxContainer.new(); tl.add_theme_constant_override("separation", 18); tl.add_child(UI.button("", Pal.PAPER, pause, "pause")); tl.add_child(UI.button("", Pal.PAPER, func(): game(n, true), "restart")); _put(tl, Control.PRESET_TOP_LEFT, Vector2(36, 40 + safe_top))
	var hd := int(l.hard); var mid := VBoxContainer.new(); mid.add_theme_constant_override("separation", -6); mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(UI.label(title(n), 46)); timer_l = UI.label("", 92); mid.add_child(timer_l); stars_ui = []; lit = _stars()
	if limit > 0:
		var sr := HBoxContainer.new(); sr.alignment = BoxContainer.ALIGNMENT_CENTER; sr.add_theme_constant_override("separation", 4); sr.mouse_filter = Control.MOUSE_FILTER_IGNORE; mid.add_child(sr)
		for i in 3: var im := UI.image("star", 52); sr.add_child(im); stars_ui.append(im); if i >= lit: im.modulate = STAR_OFF
	if hd: 
		var tag := PanelContainer.new(); tag.add_theme_stylebox_override("panel", UI.box([Color.WHITE, Pal.BLOCK[1], Pal.BLOCK[5]][hd], 22, 0, Vector2(22, 2))); tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; tag.add_child(UI.label(["", "Difícil", "Muito difícil"][hd], 34, Pal.INK if hd == 1 else Color.WHITE)); mid.add_child(tag)
	mid.custom_minimum_size.x = 380; _put(mid, Control.PRESET_CENTER_TOP, Vector2(0, 30 + safe_top)); _clock()
	jar = Jar.new(); jar.custom_minimum_size = Vector2(168, 232); _put(jar, Control.PRESET_TOP_RIGHT, Vector2(-40, 26 + safe_top)); jar.z_index = 5; UI.pop_in(jar, .3)
	if run:
		var have := 0; var cols := []
		for b in board.lg.blocks:
			if b.alive: have += b.s.size() * Logic.layers(b)
			else: cols.append(Pal.BLOCK[b.c])
		if have < board.total: jar.prefill(cols if cols else [Pal.BLOCK[board.lg.blocks[0].c]], 1.0 - float(have) / board.total)
	hint = PanelContainer.new(); hint.add_theme_stylebox_override("panel", UI.box(Pal.INK, 30, 0, Vector2(32, 14))); hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; hint_l = UI.label("", 38, Color.WHITE, UI.body); hint.add_child(hint_l); hint.visible = false; screen.add_child(hint)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 30); boosters.clear()
	for k in PRICE: row.add_child(_booster(k))
	_put(row, Control.PRESET_CENTER_BOTTOM, Vector2(0, -52 - safe_bot)); UI.pop_in(row, .35); _put(UI.coins(), Control.PRESET_TOP_LEFT, Vector2(36, 184 + safe_top)).name = "Coins"
	board.touched.connect(func(i): started = true; _unhelp(not plan.is_empty() and i == int(plan[0][0])); help_at = stuck + 1.5 if wants or guided else maxf(stuck + (8.0 if help_stage == 2 else HELP_MORE), HELP_AFTER))
	board.bump.connect(func(a): shake = maxf(shake, a)); board.combo.connect(_combo)
	board.scored.connect(func(p, c, cells): _unstick(); jar.send(cam.unproject_position(p), c, float(cells) / board.total))
	board.cleared.connect(win); board.picked.connect(_use_on); board.changed.connect(func(): _follow(); _keep())
	var b := board; await b.intro()
	if b != board: return
	if run: _hint("Continuando de onde você parou", true)
	elif TIPS.has(n): _hint(TIPS[n], n != 1)
	if n == 1 and not started: _teach()

func _combo(p: Vector3, k: int) -> void:
	if k < 2: return
	var l := UI.label("Combo x%d" % k, 54 + mini(k, 8) * 5, Color.WHITE); l.add_theme_color_override("font_outline_color", Pal.INK); l.add_theme_constant_override("outline_size", 20); screen.add_child(l); l.reset_size()
	var c := cam.unproject_position(p) - l.size / 2; l.position = Vector2(clampf(c.x, 20, ui.size.x - l.size.x - 20), c.y - 70); UI.pop_in(l)
	var t := l.create_tween(); t.tween_interval(.55); t.tween_property(l, "position:y", l.position.y - 90, .4).set_ease(Tween.EASE_IN); t.parallel().tween_property(l, "modulate:a", 0.0, .4); t.tween_callback(l.queue_free)

func _hint(t: String, fade: bool) -> void:
	hint_l.text = t; hint.reset_size(); var vs := ui.size; hint.position = Vector2((vs.x - hint.size.x) / 2, vs.y - 330 - safe_bot); hint.visible = true; UI.pop_in(hint)
	if fade:
		var h := hint; await get_tree().create_timer(4.5).timeout
		if is_instance_valid(h) and hint_l.text == t and mode == "": h.create_tween().tween_property(h, "scale", Vector2.ONE * .01, .2)

func _teach() -> void:
	var s: Array = levels[0].sol[0]; var i := int(s[0]); var b: Dictionary = board.lg.blocks[i]; var d: Vector2i = Logic.D[board.lg.gates[int(s[3])].side] if int(s[3]) >= 0 else Vector2i.ZERO
	_show_way(i, [Vector2(b.x, b.y), Vector2(int(s[1]), int(s[2])) + Vector2(d) * 1.3])

## A mãozinha arrasta a peça i pelos pontos do caminho, em laço.
func _show_way(i: int, way: Array) -> void:
	if hand: hand.queue_free()
	hand = UI.image("hand.svg", 170); hand.size = Vector2(170, 170); hand.z_index = 6; screen.add_child(hand); var o := Vector2(-66, -18); hand.pivot_offset = Vector2(66, 18)
	var pts := way.map(func(p): return cam.unproject_position(board.to3(p, i, .6)) + o); var size := 0.0; hand.position = pts[0]
	for k in range(1, way.size()): size += way[k - 1].distance_to(way[k])
	var t := hand.create_tween().set_loops(); t.tween_property(hand, "modulate:a", 1.0, .2).from(0.0); t.tween_property(hand, "scale", Vector2.ONE * .85, .15)
	for k in range(1, way.size()): t.tween_property(hand, "position", pts[k], clampf(size * .22, .9, 2.6) * way[k - 1].distance_to(way[k]) / maxf(size, .01)).set_trans(Tween.TRANS_CUBIC if way.size() == 2 else Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(hand, "scale", Vector2.ONE, .15); t.tween_property(hand, "modulate:a", 0.0, .25); t.tween_property(hand, "position", pts[0], .01); t.tween_interval(.35)

# ---------------- dicas ----------------
func _exit_tree() -> void:
	if solver: solver.stop = true
	for th in threads: th.wait_to_finish()

## Procura a próxima saída fora da thread principal e mostra quando achar.
func _help() -> void:
	if plan: _show_help(); return
	var s := Solver.new(lv(n), board.lg.snapshot()); solver = s
	var th := Thread.new(); threads.append(th); th.start(func(): var out := s.next_exit(); _helped.call_deferred(s, out, th))

func _helped(s: Solver, out: Array, th: Thread) -> void:
	th.wait_to_finish(); threads.erase(th)
	if s != solver: return   # o tabuleiro mudou enquanto procurava
	solver = null
	if out.is_empty():
		if wants: wants = false; _hint("Daqui não achei saída. Tente recomeçar", true)
		help_at = stuck + HELP_MORE; return
	plan = out
	if board and board.live and not pop and mode == "" and board.held < 0: _show_help()

func _show_help() -> void:
	if wants: wants = false; guided = true; guides = GUIDES; help_stage = 1; started = true; _pay("hint"); Sfx.play("coin")
	_unhelp(); help_stage = mini(help_stage + 1, 2); var m: Array = plan[0]; var i := int(m[0]); var b: Dictionary = board.lg.blocks[i]; var v: Dictionary = board.views[i]; guide = [i, b.c]
	var t := create_tween().set_loops(); aid.append(t)
	var pulse := func(g: float): v.mat.set_shader_parameter("glow", g); v.mat.set_shader_parameter("flash", g * .5)
	for k in 2:
		t.tween_method(pulse, 0.0, 1.0, .35).set_trans(Tween.TRANS_SINE); t.tween_method(pulse, 1.0, 0.0, .45).set_trans(Tween.TRANS_SINE)
	if help_stage == 1: t.tween_callback(func(): board.wiggle(v.root))
	aid.append(func(): pulse.call(0.0))
	if help_stage == 1: board.wiggle(v.root); _hint("Dica: mexa nesta peça", true); help_at = stuck + HELP_MORE; return
	var goal := Vector2i(int(m[1]), int(m[2])); var way := []
	for c in board.lg.path(i, goal):
		var p := Vector2(c)
		if way.size() > 1 and (p - way[-1]).normalized().is_equal_approx((way[-1] - way[-2]).normalized()): way[-1] = p
		else: way.append(p)
	if int(m[3]) >= 0: way.append(Vector2(goal) + Vector2(Logic.D[board.lg.gates[int(m[3])].side]) * 1.3)
	else:   # sombra da peça no lugar onde ela deve ficar
		var g := StandardMaterial3D.new(); g.albedo_color = Color(Pal.BLOCK[b.c].lightened(.35), .5); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var ghost := board.inst(Board.block_mesh(b.s), g, board); ghost.position = board.to3(Vector2(goal), i, .02); ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; aid.append(ghost)
	mark = board.outline(i, goal); _show_way(i, way); var say := "esta peça já pode sair" if int(m[3]) >= 0 else "leve a peça até o contorno"
	_hint(("Dica %d de %d: " % [GUIDES + 1 - guides, GUIDES] if guided and guides > 0 else "Dica: ") + say, true)

## Tira a dica da tela (o plano continua valendo).
func _unhelp(keep := false) -> void:
	if hand: hand.queue_free(); hand = null
	if is_instance_valid(mark) and not keep: mark.queue_free(); mark = null
	for a in aid:
		if a is Tween: a.kill()
		elif a is Callable: a.call()
		elif is_instance_valid(a): a.queue_free()
	aid = []

## Uma peça mudou de lugar: se foi o arraste da dica, segue o plano; senão, procura outro.
func _follow() -> void:
	if solver: solver.stop = true; solver = null
	_unhelp()
	if plan.is_empty(): return
	var m: Array = plan[0]; var b: Dictionary = board.lg.blocks[int(m[0])]
	if int(m[3]) < 0 and b.alive and b.x == int(m[1]) and b.y == int(m[2]): plan.pop_front(); guides -= 1; help_at = stuck + (.4 if guided else 2.0)
	else: plan = []

## Saiu alguma coisa: não está mais preso.
func _unstick() -> void:
	var hit: bool = guide[0] >= 0 and (not board.lg.blocks[guide[0]].alive or board.lg.blocks[guide[0]].c != guide[1])   # saiu a peça da dica, e não outra
	if hit: guides -= 1; guide = [-1, -1]
	var more := guided and guides > 0 and board.lg.alive > 0
	_unhelp(); plan = []; wants = false; stuck = 0; guided = more; help_at = 1.2 if more else HELP_AFTER; help_stage = 1 if more else 0

func _booster(k: String) -> Button:
	var b := UI.button("", Pal.PAPER, func(): _boost(k), "", 40, Vector2(196, 196), 48); var im := UI.image(k, 138); _put(im, Control.PRESET_CENTER, Vector2(0, -14), b)
	var tag := PanelContainer.new(); tag.mouse_filter = Control.MOUSE_FILTER_IGNORE; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); h.alignment = BoxContainer.ALIGNMENT_CENTER; tag.add_child(h); h.add_child(UI.image("coin", 34)); h.add_child(UI.label("", 34, Color.WHITE)); b.add_child(tag)
	boosters[k] = {"btn": b, "tag": tag, "img": im}; _tag(k); return b

func _tag(k: String) -> void:
	var t: PanelContainer = boosters[k].tag; t.get_child(0).get_child(1).text = str(PRICE[k])
	t.add_theme_stylebox_override("panel", UI.box(Color("9a640c"), 26, 0, Vector2(18, 0))); t.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); t.grow_horizontal = Control.GROW_DIRECTION_BOTH; t.grow_vertical = Control.GROW_DIRECTION_BEGIN; t.offset_left = 0; t.offset_right = 0; t.offset_top = 14; t.offset_bottom = 14

func _coins(d: int) -> void:
	Save.coins += d
	for c in screen.find_children("*", "PanelContainer", true, false) + (pop.find_children("*", "PanelContainer", true, false) if pop else []):
		if c.has_meta("label"): c.get_meta("label").text = str(Save.coins); c.pivot_offset = c.size / 2; c.scale = Vector2.ONE * 1.18; c.create_tween().tween_property(c, "scale", Vector2.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Save.store()

func _boost(k: String) -> void:
	if not board or not board.live or ended: return
	_unhelp(); help_at = maxf(help_at, stuck + 8.0)
	if mode != "": var same := mode == k; _mode(""); if same: return
	if k == "freeze" and limit <= 0: _hint("Esta fase não tem relógio", true); return
	if k == "freeze" and _stars() == 1: _hint("O tempo já não muda as estrelas", true); return
	if k == "hint" and (wants or guided or help_stage == 2 and plan): help_at = stuck; return   # já está ajudando: mostra de novo, sem cobrar
	if Save.coins < PRICE[k]: Sfx.play("locked"); _hint("Faltam %d moedas" % (PRICE[k] - Save.coins), true); return
	if k == "hint": wants = true; help_at = stuck; _hint("Procurando a saída...", true); return
	if k == "freeze": _pay(k); frost += 10; started = true; Sfx.play("freeze"); _clock(); return
	_mode(k)

func _mode(k: String) -> void:
	mode = k; board.picking = k != ""; board.highlight(k != "")
	if k == "": hint.visible = false
	else: _hint("Toque na peça que vai quebrar" if k == "hammer" else "Toque numa peça para puxar toda a cor", false)

func _pay(k: String) -> void:
	_coins(-PRICE[k]); _tag(k)

func _use_on(i: int) -> void:
	var k := mode; _mode(""); _pay(k); started = true; var b := board; b.live = false
	var im := UI.image(k, 300); im.size = Vector2(300, 300); screen.add_child(im); im.z_index = 9; var to := cam.unproject_position(b.views[i].root.position + Vector3.UP * .6)
	im.position = boosters[k].btn.global_position; var t := im.create_tween()
	if k == "hammer":
		im.pivot_offset = Vector2(80, 270); t.tween_property(im, "position", to + Vector2(-20, -250), .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(im, "rotation", .5, .3); t.tween_property(im, "rotation", -.95, .11).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): if is_instance_valid(b): b.smash([i], false); b.live = true); t.tween_property(im, "rotation", -.5, .15); t.tween_property(im, "modulate:a", 0.0, .18)
	else:
		im.pivot_offset = Vector2(150, 150); im.rotation = PI; t.tween_property(im, "position", Vector2(ui.size.x / 2 - 150, 330 + safe_top), .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_callback(func(): if is_instance_valid(b): b.smash(b.same_color(i), true); b.live = true)
		for a in [.12, -.12, .1, -.08, 0]: t.tween_property(im, "rotation", PI + a, .08)
		t.tween_property(im, "scale", Vector2.ZERO, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(im.queue_free)

# ---------------- janelas ----------------
func _popup() -> VBoxContainer:
	if pop: pop.queue_free()
	if board: board.release()
	Music.muffle(true); pop = Control.new(); pop.set_anchors_preset(Control.PRESET_FULL_RECT); pop.mouse_filter = Control.MOUSE_FILTER_STOP; pop.z_index = 20; ui.add_child(pop)
	var dim := ColorRect.new(); dim.color = Color(Pal.DEEP, .62); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; pop.add_child(dim); dim.modulate.a = 0; dim.create_tween().tween_property(dim, "modulate:a", 1.0, .2)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; pop.add_child(cc)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Pal.PAPER, 64, 18, Vector2(64, 56))); p.custom_minimum_size.x = 820; cc.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 30); v.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(v); UI.pop_in(p); return v

func _close() -> void:
	Music.muffle(false)
	if pop: pop.queue_free(); pop = null

func pause() -> void:
	if ended or not running: return
	if mode != "": _mode("")
	var v := _popup(); v.add_child(UI.label("Pausa", 96)); v.add_child(UI.button("Continuar", Pal.RED, _close, "play", 58, Vector2(0, 150))); v.add_child(UI.button("Recomeçar fase", Pal.AQUA, func(): game(n, true), "restart", 50, Vector2(0, 140))); v.add_child(UI.button("Início", Pal.AQUA, home, "home", 50, Vector2(0, 140)))
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 28); h.add_child(_toggle("music", "music", "nomusic", Pal.AQUA)); h.add_child(_toggle("sound", "sound", "mute", Pal.AQUA)); h.add_child(_toggle("haptics", "buzz", "nobuzz", Pal.AQUA)); v.add_child(h)

func win() -> void:
	if ended: return
	ended = true; running = false; Save.drop_run(n); _unhelp(); var st := _stars()
	var dare := n > HARD; var gain := 10 * st + (150 if dare else 20 + int(lv(n).hard) * 30)
	if not dare: Save.level = maxi(Save.level, mini(n + 1, levels.size()))
	Save.stars[n] = maxi(st, Save.stars.get(n, 0)); Save.store()
	board.outro(); Songs.win(); Save.buzz(60)
	for i in 5: board.crumbs.burst(Vector3(randf_range(-2.5, 2.5), .5, randf_range(-3, 3)), Vector3.ZERO, Pal.BLOCK[i], 34, 1.5, 1.4)
	var b := board; await get_tree().create_timer(.8).timeout
	if b != board: return
	var v := _popup(); var last := lv(n + 1).is_empty(); v.add_child(UI.label("Tudo desmontado!", 84))
	var j := Jar.new(); j.glass = Color("e3e6df"); j.edge = Color("b0bcb9"); j.custom_minimum_size = Vector2(290, 390); j.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(j); j.fill_from(jar)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 12); v.add_child(h)
	for i in 3:
		var s := UI.image("star", 150 if i != 1 else 180); h.add_child(s); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i >= st: s.modulate = STAR_OFF
		else: UI.pop_in(s, .75 + i * .22); get_tree().create_timer(.8 + i * .22).timeout.connect(func(): Sfx.play("star", 1.0 + i * .12))
	var g := HBoxContainer.new(); g.alignment = BoxContainer.ALIGNMENT_CENTER; g.add_child(UI.image("coin", 72)); g.add_child(UI.label("+%d" % gain, 64)); v.add_child(g); UI.pop_in(g, 1.4)
	get_tree().create_timer(1.45).timeout.connect(func(): Sfx.play("coin"))
	Save.coins += gain; Save.store()
	v.add_child(UI.button("Ver fases" if last else "Próxima fase", Pal.RED, (func(): select(dare) if last else game(n + 1)), "grid" if last else "play", 62, Vector2(0, 160)))
