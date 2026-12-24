class_name AccountScreen
extends Control
## Tela de entrar e janelas da conta. A rede fica toda em cloud.gd.
const SOFT := Color("4f747b")
const W := 760.0
var main: Node3D
var mode := "in"               # in = entrar, up = criar conta, forgot = nova senha
var card: VBoxContainer
var mail: LineEdit
var word: LineEdit
var msg: Label
var go: Button
var offline: Button            # aparece sem internet para quem já tinha progresso
var typed := ""                # e-mail digitado, mantido ao trocar de modo
var busy := false
var in_browser := false        # esperando o login do Google

func _init(m: Node3D) -> void: main = m; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	typed = Cloud.email
	var logo := UI.image("logo", 0); logo.custom_minimum_size = Vector2(640, 212); main._put(logo, Control.PRESET_CENTER_TOP, Vector2(0, 70 + main.safe_top), self)
	# em cima de propósito: o teclado do celular cobre a metade de baixo
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Pal.PAPER, 64, 18, Vector2(64, 44))); p.custom_minimum_size.x = W + 128
	card = VBoxContainer.new(); card.add_theme_constant_override("separation", 20); p.add_child(card)
	main._put(p, Control.PRESET_CENTER_TOP, Vector2(0, 310 + main.safe_top), self)
	if not Cloud.REQUIRED: main._put(UI.button("", Pal.PAPER, main.home, "back"), Control.PRESET_TOP_LEFT, Vector2(36, 40 + main.safe_top), self)
	Cloud.failed.connect(_failed); Cloud.changed.connect(_changed)
	build()
	if Cloud.uid == "" and not await Cloud.reach() and is_inside_tree():
		say(Cloud.why("OFFLINE")); offline.visible = Save.level > 1 or not Save.stars.is_empty()

func build() -> void:
	in_browser = false
	for c in card.get_children(): card.remove_child(c); c.queue_free()
	card.add_child(UI.label({"in": "Entrar", "up": "Criar conta", "forgot": "Nova senha"}[mode], 76))
	var had: bool = Save.level > 1 or not Save.stars.is_empty()
	card.add_child(note({"in": "Entre de novo para continuar salvando na conta." if Cloud.uid != "" else "Seu progresso fica guardado na conta.", "up": "O progresso deste aparelho vai para a conta nova." if had else "Continue de onde parou em qualquer aparelho.",
		"forgot": "Vamos mandar um link para você criar outra senha."}[mode]))
	mail = field("E-mail", typed, LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS); card.add_child(mail); mail.text_changed.connect(func(t): typed = t)
	word = null
	if mode != "forgot":
		word = field("Senha", "", LineEdit.KEYBOARD_TYPE_PASSWORD); word.secret = true; card.add_child(word); word.text_submitted.connect(func(_t): submit())
		if mode == "in": link("Esqueci a senha", func(): turn("forgot"))
	mail.text_submitted.connect(func(_t): _next())
	msg = note(""); msg.add_theme_color_override("font_color", Color("b3261e")); msg.visible = false; card.add_child(msg)
	go = UI.button({"in": "Entrar", "up": "Criar conta", "forgot": "Enviar link"}[mode], Pal.RED, submit, "", 56, Vector2(W, 144)); card.add_child(go)
	if mode != "forgot": card.add_child(UI.button("Entrar com Google", Pal.AQUA, browser, "", 48, Vector2(W, 132)))
	if mode == "in" and Cloud.uid == "": link("Não tem conta? Criar conta", func(): turn("up"))
	elif mode != "in": link("Já tenho conta", func(): turn("in"))
	if Cloud.uid != "": link("Usar outra conta", func(): leave(main))
	else: link("Privacidade", func(): OS.shell_open(Cloud.PAGE + "#privacidade"), SOFT)
	offline = UI.button("Continuar sem internet", Pal.PAPER.darkened(.08), func(): Cloud.skip = true; main.home(), "", 44, Vector2(W, 124)); offline.visible = false; card.add_child(offline)

## Voltar do Android: das subtelas para "Entrar"; falso quando já está nela.
func back() -> bool:
	if not busy and mode == "in" and not in_browser: return false
	if not busy: Cloud.cancel(); mode = "in"; build()
	return true

func _next() -> void:
	if word: word.grab_focus()
	else: submit()

func turn(m: String) -> void:
	if busy: return
	mode = m; build()

func say(t: String, good := false) -> void:
	msg.text = t; msg.visible = t != ""; msg.add_theme_color_override("font_color", Color("1b6e3c") if good else Color("b3261e"))

func wait(on: bool, t := "") -> void:
	busy = on
	for b in card.get_children(): if b is Button: hold(b, on)
	mail.editable = not on
	if word: word.editable = not on
	if on: say(t, true)

func submit() -> void:
	if busy: return
	if not "@" in typed: say(Cloud.why("INVALID_EMAIL")); return
	if word and word.text.length() < 6: say(Cloud.why("WEAK_PASSWORD")); return
	wait(true, "Só um instante…")
	var e: String
	match mode:
		"in": e = await Cloud.sign_in(typed, word.text)
		"up": e = await Cloud.sign_up(typed, word.text)
		_: e = await Cloud.forgot(typed)
	if not is_inside_tree(): return
	if e != "" or mode == "forgot":
		wait(false); say(Cloud.why(e) if e != "" else "Se houver uma conta com esse e-mail, o link chega em instantes. Olhe também o spam.", e == "")
	else: enter()

## Entrou: traz o progresso antes de mostrar o início.
func enter() -> void:
	wait(true, "Buscando seu progresso…")
	await Cloud.sync()
	if is_inside_tree(): main.home()

func browser() -> void:
	if busy: return
	Cloud.google(); in_browser = true
	for c in card.get_children(): card.remove_child(c); c.queue_free()
	card.add_child(UI.label("Quase lá", 76)); steps(card)
	msg = note(""); msg.visible = false; card.add_child(msg)
	card.add_child(UI.button("Colar código", Pal.RED, func(): _failed(await Cloud.paste()), "", 56, Vector2(W, 144)))
	card.add_child(UI.button("Abrir a página de novo", Pal.AQUA, Cloud.google, "", 48, Vector2(W, 132)))
	link("Cancelar", func(): Cloud.cancel(); build())

func _failed(e: String) -> void:
	if e != "" and in_browser: say(Cloud.why(e))

func _changed() -> void:
	if in_browser and Cloud.uid != "" and not Cloud.expired: in_browser = false; build(); enter()

func link(t: String, cb: Callable, col := Pal.INK) -> void: card.add_child(flat(t, cb, col))

# ---------------- peças ----------------
## Apaga o botão enquanto espera a rede (o "disabled" do Godot traria outro desenho).
static func hold(b: Button, on: bool) -> void: b.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP; b.modulate.a = .55 if on else 1.0

static func note(t: String, fs := 36) -> Label:
	var l := UI.label(t, fs, SOFT, UI.body); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = W - 68; return l

static func steps(v: Control) -> void:
	for t in ["1. Entre com o Google na página que abriu", "2. Toque em Copiar código", "3. Volte para o jogo"]:
		var l := note(t, 40); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_theme_color_override("font_color", Pal.INK); v.add_child(l)

static func flat(t: String, cb: Callable, col := Pal.INK) -> Button:
	var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.text = t; b.custom_minimum_size.y = 84; b.add_theme_font_override("font", UI.body); b.add_theme_font_size_override("font_size", 38)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, col)
	b.pressed.connect(func(): Sfx.play("button"); cb.call()); return b

static func field(hint: String, text: String, keys: LineEdit.VirtualKeyboardType) -> LineEdit:
	var f := LineEdit.new(); f.placeholder_text = hint; f.text = text; f.virtual_keyboard_type = keys; f.custom_minimum_size = Vector2(0, 124); f.max_length = 200; f.context_menu_enabled = true
	f.add_theme_font_override("font", UI.body); f.add_theme_font_size_override("font_size", 44); f.add_theme_color_override("font_color", Pal.INK); f.add_theme_color_override("font_uneditable_color", SOFT); f.add_theme_color_override("font_placeholder_color", Color("5d8088")); f.add_theme_color_override("caret_color", Pal.INK); f.add_theme_constant_override("caret_width", 4)
	var n := UI.box(Color("e3f3f0"), 32, 0, Vector2(32, 12)); var on := n.duplicate(); on.set_border_width_all(6); on.border_color = Color("2a8f86")
	f.add_theme_stylebox_override("normal", n); f.add_theme_stylebox_override("read_only", n); f.add_theme_stylebox_override("focus", on); return f

# ---------------- janelas ----------------
static func open(m: Node3D) -> void:
	var v: VBoxContainer = m._popup(); v.add_theme_constant_override("separation", 22)
	v.add_child(UI.label("Conta", 88)); var who := UI.label(Cloud.email, 40, Pal.INK, UI.body); who.custom_minimum_size.x = 692; who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(who)
	var st := note(when(Cloud.synced)); v.add_child(st)
	var save := func():
		st.text = "Salvando…"; var e: String = await Cloud.sync()
		if is_instance_valid(st): st.text = Cloud.why(e) if e != "" else when(Cloud.synced)
	v.add_child(UI.button("Salvar agora", Pal.RED, save, "", 54, Vector2(0, 144)))
	if not Cloud.verified:
		var c := note("Confirme o seu e-mail para poder receber presentes. O link está na sua caixa de entrada ou no spam."); v.add_child(c)
		var send := func():
			var e: String = await Cloud.send_check()
			if is_instance_valid(c): c.text = Cloud.why(e) if e != "" else "Link enviado. Depois de confirmar, toque em Salvar agora."
		v.add_child(UI.button("Enviar o link de novo", Pal.AQUA, send, "", 46, Vector2(0, 128)))
	v.add_child(UI.button("Fechar", Pal.AQUA, m._close, "", 50, Vector2(0, 132)))
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 40); v.add_child(h)
	h.add_child(flat("Sair da conta", func(): leave(m))); h.add_child(flat("Excluir conta", func(): erase(m), Color("b3261e")))

static func when(t: int) -> String:
	var s := int(Time.get_unix_time_from_system()) - t
	if t == 0: return "Ainda não foi salvo na conta."
	if s < 90: return "Progresso salvo na conta agora há pouco."
	if s < 5400: return "Progresso salvo na conta há %d min." % (s / 60)
	if s < 129600: return "Progresso salvo na conta há %d h." % (s / 3600)
	return "Progresso salvo na conta há %d dias." % (s / 86400)

static func leave(m: Node3D) -> void:
	var v: VBoxContainer = m._popup(); v.add_child(UI.label("Sair da conta?", 80)); var t := note("O progresso continua guardado na conta e sai deste aparelho."); v.add_child(t)
	var force := [false]; var b := UI.button("Sair", Pal.RED, func(): pass, "", 54, Vector2(0, 144))
	b.pressed.connect(func():
		hold(b, true); var e: String = await Cloud.sign_out(force[0])
		if not is_instance_valid(b): return
		if e == "": m.home(); return
		hold(b, false); force[0] = true; b.text = "Sair mesmo assim"; t.text = "Não deu para salvar na conta agora. Se sair, você perde o que jogou desde a última vez que salvou.")
	v.add_child(b); v.add_child(UI.button("Cancelar", Pal.AQUA, m._close, "", 50, Vector2(0, 132)))

static func erase(m: Node3D) -> void:
	var v: VBoxContainer = m._popup(); v.add_child(UI.label("Excluir conta?", 80))
	v.add_child(note("Apaga a conta, o progresso, os itens e os presentes, na conta e neste aparelho. Não dá para desfazer.")); var t := note(""); t.visible = false; t.add_theme_color_override("font_color", Color("b3261e"))
	var tell := func(e: String): if is_instance_valid(t): t.text = Cloud.why(e); t.visible = e != ""
	if Cloud.recent():
		v.add_child(t); var b := UI.button("Excluir para sempre", Pal.RED, func(): pass, "", 52, Vector2(0, 144)); v.add_child(b)
		b.pressed.connect(func():
			hold(b, true); var e: String = await Cloud.erase()
			if e == "": m.home()
			elif is_instance_valid(b): hold(b, false); tell.call(e))
	elif Cloud.provider == "password":
		var w := field("Sua senha", "", LineEdit.KEYBOARD_TYPE_PASSWORD); w.secret = true; v.add_child(w); v.add_child(t); var b := UI.button("Continuar", Pal.RED, func(): pass, "", 52, Vector2(0, 144)); v.add_child(b)
		b.pressed.connect(func():
			hold(b, true); var e: String = await Cloud.sign_in(Cloud.email, w.text)
			if not is_instance_valid(b): return
			if e == "": erase(m)
			else: hold(b, false); tell.call(e))
	else:
		v.add_child(note("Para confirmar que é você, entre de novo com o Google.")); v.add_child(t)
		var p: Control = m.pop
		var done := func(): if is_instance_valid(p) and m.pop == p and Cloud.recent(): erase(m)
		Cloud.changed.connect(done); Cloud.failed.connect(tell); p.tree_exiting.connect(func(): Cloud.changed.disconnect(done); Cloud.failed.disconnect(tell))
		var glue := UI.button("Colar código", Pal.RED, func(): tell.call(await Cloud.paste()), "", 52, Vector2(0, 144)); glue.visible = false; v.add_child(glue)
		var b := UI.button("Entrar com Google", Pal.RED, func(): pass, "", 50, Vector2(0, 140)); v.add_child(b)
		b.pressed.connect(func(): Cloud.google(); glue.visible = true; UI.paint(b, Pal.AQUA); b.text = "Abrir a página de novo")
	v.add_child(UI.button("Cancelar", Pal.AQUA, func(): Cloud.cancel(); m._close(), "", 50, Vector2(0, 132)))

## A sessão caiu: o jogo segue pelo aparelho e pede para entrar de novo.
static func again(m: Node3D) -> void:
	var v: VBoxContainer = m._popup(); v.add_child(UI.label("Entre de novo", 80)); v.add_child(note("Sua sessão terminou. O progresso está neste aparelho e volta a ser salvo na conta quando você entrar."))
	v.add_child(UI.button("Entrar", Pal.RED, m.enter, "", 54, Vector2(0, 144))); v.add_child(UI.button("Agora não", Pal.AQUA, m._close, "", 50, Vector2(0, 132)))

static func gift(m: Node3D, g: Dictionary) -> void:
	var cash: bool = g.kind == "coins"; var i := {} if cash else Shop.item(g.kind, g.id); var v: VBoxContainer = m._popup(); v.add_theme_constant_override("separation", 22)
	v.add_child(UI.label("Você ganhou\num presente!", 80)); var im := UI.mascot(g.id if g.kind == "hat" else Shop.now("hat"), 400); im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var gap := Control.new(); gap.custom_minimum_size.y = 90 if g.kind == "hat" else 0; v.add_child(gap); v.add_child(im)
	if cash: v.add_child(UI.label("%d moedas" % g.n, 64, Pal.RED))
	else: v.add_child(UI.label("%s: %s" % [{"theme": "Tema", "hat": "Mascote", "fx": "Efeito", "song": "Música"}[g.kind], i.name], 54, Pal.RED))
	if g.get("msg", "") != "": v.add_child(note(g.msg, 40))
	if cash: v.add_child(UI.button("Oba!", Pal.RED, func(): m._close(); m.news(), "", 54, Vector2(0, 144))); Sfx.play("coin"); return
	v.add_child(UI.button("Usar agora", Pal.RED, func(): Shop.use(g.kind, g.id); m.home(), "", 54, Vector2(0, 144))); v.add_child(UI.button("Depois", Pal.AQUA, func(): m._close(); m.news(), "", 50, Vector2(0, 132)))
	Sfx.play("star")
