extends Node
## Música de vitória: toca a que está em uso, a prévia da loja e a música da própria pessoa.
## A escolhida é copiada para user:// e nunca sai do aparelho; o ponto em que começa fica ao lado, em .cfg.
const MAX := 30 * 1024 * 1024
const CLIP := 8.0          # segundos que tocam da música da pessoa
const FADE := 1.4
const MINE_GAIN := .6      # gravações comerciais são bem mais altas que as do jogo
const FORMATS := "Escolha uma música em mp3, ogg ou wav."
var file := "user://minha_musica"
var p := AudioStreamPlayer.new()
var from := 0.0
var until := 0.0           # 0 = toca até o fim
var near: Node             # some da tela, a música para

var mine: AudioStream      # a guardada, já aberta
var mine_start := 0.0

# escolha em andamento
var finish := Callable()
var draft: AudioStream
var draft_bytes := PackedByteArray()   # vazio = continua o arquivo guardado
var draft_name := ""
var draft_start := 0.0
var message := ""
var layer: CanvasLayer
var track: Track
var span: Label
var hear: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; add_child(p)

# ---------------- tocar ----------------
func win() -> void:
	var id := Shop.now("song"); var s := _stream(id) if id != "classic" else null
	if s == null: stop(); Sfx.play("win"); return
	_play_id(id, s); _follow(_scene("board"))

func preview(id: String) -> void:
	var s := _stream(id)
	if s == null: stop(); return
	_play_id(id, s); _follow(_scene("screen"))

func stop() -> void: p.stop(); Music.duck = false

func _play_id(id: String, s: AudioStream) -> void:
	if id == "mine": _start(s, mine_start, true)
	else: _start(s, 0.0, false)

func _start(s: AudioStream, at: float, clip: bool) -> void:
	stop()
	if not Save.sound: return
	from = at; until = minf(at + CLIP, s.get_length()) if clip else 0.0
	p.stream = s; p.volume_linear = 0.0 if clip and at > 0 else MINE_GAIN if clip else 1.0; p.play(at); Music.duck = true

func _process(_dt: float) -> void:
	if p.playing and not Save.sound: stop()
	if p.playing and until > 0:
		var at := p.get_playback_position()
		if at >= until: stop()
		else: p.volume_linear = MINE_GAIN * clampf((until - at) / FADE, 0, 1) * (clampf((at - from) / .15, 0, 1) if from > 0 else 1.0)
	Music.duck = p.playing
	if layer and track: track.head = p.get_playback_position() if p.playing else -1.0; track.queue_redraw(); _face()

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED: stop()

func _scene(k: String) -> Node:
	var c := get_tree().current_scene; var v = c.get(k) if c else null
	return v if is_instance_valid(v) else null

## Para (e fecha a janela) quando a tela que pediu a música sai.
func _follow(who: Node) -> void:
	if near == who: return
	if is_instance_valid(near) and near.tree_exiting.is_connected(_left): near.tree_exiting.disconnect(_left)
	near = who
	if near: near.tree_exiting.connect(_left)

func _left() -> void: near = null; stop(); if layer: _end(false)

## O som de cada item; null se não abrir.
func _stream(id: String) -> AudioStream:
	if id == "mine": return _mine()
	if Made.has("song", id): return Made.song(id)
	var path := "res://assets/sfx/win.wav" if id == "classic" else "res://assets/songs/%s.ogg" % id
	return load(path) if ResourceLoader.exists(path) else null

# ---------------- a música da pessoa ----------------
## Já existe uma música escolhida?
func has_mine() -> bool: return FileAccess.file_exists(file)

func _mine() -> AudioStream:
	if not has_mine(): mine = null
	elif mine == null:
		mine = decode(FileAccess.get_file_as_bytes(file)); var c := ConfigFile.new(); c.load(file + ".cfg")
		mine_start = _fit(float(c.get_value("m", "start", 0.0)), mine)
	return mine

func _fit(at: float, s: AudioStream) -> float: return clampf(at, 0, maxf(0, s.get_length() - CLIP)) if s else 0.0

## Reconhece pelo conteúdo: "mp3", "ogg", "wav" ou "".
static func kind(b: PackedByteArray) -> String:
	if b.size() < 64: return ""
	if b.slice(0, 4) == "RIFF".to_ascii_buffer() and b.slice(8, 12) == "WAVE".to_ascii_buffer(): return "wav"
	# ogg também embala Opus e outros; só Vorbis abre
	if b.slice(0, 4) == "OggS".to_ascii_buffer(): return "ogg" if b.slice(29, 35) == "vorbis".to_ascii_buffer() else ""
	var at := 0
	if b.slice(0, 3) == "ID3".to_ascii_buffer(): at = 10 + ((b[6] & 127) << 21 | (b[7] & 127) << 14 | (b[8] & 127) << 7 | (b[9] & 127))
	for i in range(at, mini(at + 4096, b.size() - 3)):   # pode haver enchimento antes do primeiro quadro
		if b[i] == 0xff and (b[i + 1] & 0xe6) == 0xe2 and (b[i + 1] & 0x18) != 8 and (b[i + 2] & 0xf0) != 0xf0 and (b[i + 2] & 0x0c) != 0x0c: return "mp3"
		if at == 0 and b[i] != 0: return ""
	return ""

static func decode(b: PackedByteArray) -> AudioStream:
	var s: AudioStream
	match kind(b):
		"mp3": s = AudioStreamMP3.load_from_buffer(b)
		"ogg": s = AudioStreamOggVorbis.load_from_buffer(b)
		"wav": s = AudioStreamWAV.load_from_buffer(b, {"edit/loop_mode": 1})   # 1 = sem repetição
	return s if s and s.get_length() >= 1.0 else null

## Abre a escolha da música do aparelho; done(ok: bool) no fim.
## Se já houver uma guardada, abre direto o ajuste do ponto, com a opção de trocar.
func pick(done: Callable) -> void:
	if finish.is_valid(): _end(false)
	finish = done; _follow(_scene("screen")); var s := _mine()
	if s:
		var c := ConfigFile.new(); c.load(file + ".cfg"); draft = s; draft_bytes = PackedByteArray(); draft_name = str(c.get_value("m", "name", "")); draft_start = mine_start; _window()
	else: _browse()

func _browse() -> void:
	stop(); var err := ERR_UNAVAILABLE
	# no Android cada filtro é um tipo; nos outros, uma lista de extensões
	var kinds := PackedStringArray(["audio/*", "application/ogg"] if OS.has_feature("android") else ["*.mp3,*.ogg,*.wav;Músicas"])
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE): err = DisplayServer.file_dialog_show("Escolha uma música", "" if OS.has_feature("android") else OS.get_system_dir(OS.SYSTEM_DIR_MUSIC), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, kinds, _picked)
	if err != OK: _refuse("Não deu para abrir a escolha de arquivos deste aparelho.")

func _picked(good: bool, paths: PackedStringArray, i: int) -> void: _chosen.call_deferred(good, paths, i)

func _chosen(good: bool, paths: PackedStringArray, _i: int) -> void:
	if not finish.is_valid(): return   # a tela já saiu
	if not good or paths.is_empty():
		if not layer: _end(false)
		return
	var f := FileAccess.open(paths[0], FileAccess.READ)
	if f == null: _refuse("Não deu para abrir este arquivo."); return
	var b := f.get_buffer(MAX + 1); f.close()
	if b.size() > MAX: _refuse("Este arquivo é grande demais. O limite é %d MB." % (MAX / 1048576)); return
	if kind(b) == "": _refuse("Este arquivo não serve. " + FORMATS); return
	var s := decode(b)
	if s == null: _refuse("Este arquivo está com defeito ou é curto demais. " + FORMATS); return
	draft = s; draft_bytes = b; draft_start = 0.0; draft_name = paths[0].uri_decode().get_file()
	if draft_name.get_extension().to_lower() in ["mp3", "ogg", "wav"]: draft_name = draft_name.get_basename()
	elif paths[0].begins_with("content:"): draft_name = ""   # o endereço do Android nem sempre traz o nome
	_window()

func _move(at: float) -> void: draft_start = _fit(at, draft); _face()

func _confirm() -> void:
	if draft_bytes:
		# grava ao lado e só depois troca: a anterior só some com a nova inteira
		var f := FileAccess.open(file + ".tmp", FileAccess.WRITE); var good := f != null and f.store_buffer(draft_bytes)
		if f: f.close()
		if not good or DirAccess.rename_absolute(file + ".tmp", file) != OK:
			DirAccess.remove_absolute(file + ".tmp"); _refuse("Não deu para guardar a música. Veja se há espaço livre no aparelho."); return
	mine = draft; _save_start(draft_start); _end(true)

func _save_start(at: float) -> void:
	mine_start = _fit(at, mine); var c := ConfigFile.new(); c.load(file + ".cfg"); c.set_value("m", "start", mine_start)
	if draft: c.set_value("m", "name", draft_name)
	c.save(file + ".cfg")

func _end(good: bool) -> void:
	stop(); _shut(); message = ""; draft = null; draft_bytes = PackedByteArray(); var f := finish; finish = Callable()
	if f.is_valid(): f.call(good)

# ---------------- janela ----------------
func is_open() -> bool: return layer != null

## Botão voltar: fecha a janela sem mudar nada. false = não havia janela.
func back() -> bool:
	if not layer: return false
	_end(false); return true

func _shut() -> void:
	if layer: layer.queue_free()
	layer = null; track = null; span = null; hear = null

func _panel(title: String) -> VBoxContainer:
	_shut(); layer = CanvasLayer.new(); layer.layer = 50; add_child(layer)
	var dim := ColorRect.new(); dim.color = Color(Pal.DEEP, .62); dim.set_anchors_preset(Control.PRESET_FULL_RECT); layer.add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(cc)
	var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", UI.box(Pal.PAPER, 64, 18, Vector2(64, 56))); box.custom_minimum_size.x = 860; cc.add_child(box)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 30); box.add_child(v); v.add_child(UI.label(title, 84)); UI.pop_in(box); return v

func _text(t: String, fs: int) -> Label:
	var l := UI.label(t, fs, Color("5b686b"), UI.body); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 700; return l

func _row(v: VBoxContainer, bs: Array) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); v.add_child(h)
	for b in bs: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)

func _refuse(t: String) -> void:
	stop(); draft = null; draft_bytes = PackedByteArray(); message = t; var v := _panel("Não deu certo")
	v.add_child(_text(t + ("\nA música anterior continua guardada." if has_mine() else ""), 42))
	v.add_child(UI.button("Escolher outra", Pal.RED, _browse, "", 54, Vector2(0, 150))); v.add_child(UI.button("Fechar", Pal.AQUA, back, "", 50, Vector2(0, 136)))

func _window() -> void:
	stop(); message = ""; var v := _panel("Minha música")
	if draft_name != "":
		var l := UI.label(draft_name, 42, Color("5b686b"), UI.body); l.custom_minimum_size.x = 700; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(l)
	v.add_child(_text("Arraste para escolher a parte que toca na vitória.", 38))
	track = Track.new(); track.songs = self; v.add_child(track); span = UI.label("", 60); v.add_child(span)
	hear = UI.button("Ouvir", Pal.SUN, _hear, "play", 48, Vector2(300, 132))
	var less := UI.button("-1 s", Pal.AQUA, _nudge.bind(-1.0), "", 44, Vector2(170, 132)); var more := UI.button("+1 s", Pal.AQUA, _nudge.bind(1.0), "", 44, Vector2(170, 132)); _row(v, [less, hear, more])
	if not Save.sound: v.add_child(_text("O som do jogo está desligado. Ligue para ouvir.", 36))
	v.add_child(UI.button("Usar esta parte", Pal.RED, _confirm, "", 56, Vector2(0, 150)))
	_row(v, [UI.button("Trocar", Pal.AQUA, _browse, "", 46, Vector2(0, 128)), UI.button("Cancelar", Pal.AQUA, back, "", 46, Vector2(0, 128))]); _face()

func _hear() -> void:
	if p.playing: stop()
	else: _start(draft, draft_start, true)

func _nudge(d: float) -> void: _move(draft_start + d); _start(draft, draft_start, true)

func _face() -> void:
	if not hear or not draft: return
	span.text = "%s até %s" % [_clock(draft_start), _clock(minf(draft_start + CLIP, draft.get_length()))]; hear.text = "Parar" if p.playing else "Ouvir"
	hear.icon = load("res://assets/icons/%s.svg" % ("pause" if p.playing else "play")); track.queue_redraw()

static func _clock(s: float) -> String: return "%d:%02d" % [int(s) / 60, int(s) % 60]

## Faixa inteira da música, com o trecho escolhido e onde está tocando.
class Track extends Control:
	var songs: Node
	var head := -1.0
	var held := false
	var grab := 0.0
	const PAD := 34.0
	func _init() -> void: custom_minimum_size = Vector2(700, 120); mouse_filter = Control.MOUSE_FILTER_STOP
	func _x(s: float) -> float: return PAD + (size.x - PAD * 2) * clampf(s / songs.draft.get_length(), 0, 1)
	func _time(x: float) -> float: return (x - PAD) / (size.x - PAD * 2) * songs.draft.get_length()
	func _gui_input(e: InputEvent) -> void:
		if not songs.draft: return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			held = e.pressed; accept_event()
			if held:
				songs.stop(); var a := _x(songs.draft_start); var z := _x(songs.draft_start + songs.CLIP)
				# pegou o trecho: ele acompanha o dedo; tocou fora: o trecho pula para lá
				grab = _time(e.position.x) - songs.draft_start if e.position.x > a - 40 and e.position.x < z + 40 else songs.CLIP / 2
				songs._move(_time(e.position.x) - grab)
			else: songs._start(songs.draft, songs.draft_start, true)
		elif e is InputEventMouseMotion and held: accept_event(); songs._move(_time(e.position.x) - grab)
	func _draw() -> void:
		if not songs.draft: return
		var y := size.y / 2; draw_style_box(UI.box(Color("e9e4d6"), 18), Rect2(PAD - 18, y - 18, size.x - PAD * 2 + 36, 36))
		var a := _x(songs.draft_start); var z := _x(songs.draft_start + songs.CLIP); var w := maxf(z - a, 56); var mid := (a + z) / 2
		draw_style_box(UI.box(Pal.RED, 26, 8), Rect2(mid - w / 2, y - 42, w, 84))
		if head >= 0 and w > 60: draw_rect(Rect2(clampf(_x(head), mid - w / 2 + 8, mid + w / 2 - 8) - 3, y - 28, 6, 48), Color.WHITE)
		elif w <= 60: for k in [-9, 3]: draw_rect(Rect2(mid + k, y - 18, 6, 28), Color(1, 1, 1, .85))
