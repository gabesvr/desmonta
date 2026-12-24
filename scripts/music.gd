extends Node
## Rádio lofi: embaralha as faixas, troca com fade e abafa o som na pausa.
signal changed(title: String)
var list: Array = []       # {file, title}
var order: Array = []
var at := -1
var p := AudioStreamPlayer.new()
var rain := AudioStreamPlayer.new()
var lp := AudioEffectLowPassFilter.new()
var cut := 20000.0
var duck := false           # quase some enquanto toca a música de vitória
var vol := -6.0
var title := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var b := AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_name(b, "Music"); AudioServer.set_bus_send(b, "Master"); AudioServer.set_bus_volume_db(b, -6)
	lp.cutoff_hz = 20000; AudioServer.add_bus_effect(b, lp); p.bus = "Music"; rain.bus = "Music"; add_child(p); add_child(rain)
	var r: AudioStreamOggVorbis = load("res://assets/rain.ogg"); r.loop = true; rain.stream = r; rain.volume_db = -60
	list = JSON.parse_string(FileAccess.get_file_as_string("res://assets/music/list.json")); order = range(list.size()); order.shuffle()
	p.finished.connect(skip)
	if Save.music: skip(); rain.play()

func skip() -> void:
	if list.is_empty() or not Save.music: return
	at = (at + 1) % order.size(); var t: Dictionary = list[order[at]]; var s: AudioStreamOggVorbis = load("res://assets/music/" + t.file); s.loop = false
	p.stream = s; p.volume_db = -30; p.play(); create_tween().tween_property(p, "volume_db", 0.0, 1.6); title = t.title; changed.emit(title)

func apply() -> void:
	if Save.music:
		if not p.playing: skip()
		if not rain.playing: rain.play()
	else: p.stop(); rain.stop()

func muffle(on: bool) -> void: cut = 650.0 if on else 20000.0
func rainy(on: bool) -> void: create_tween().tween_property(rain, "volume_db", -7.0 if on else -60.0, 2.5)
func _process(dt: float) -> void:
	lp.cutoff_hz = exp(lerpf(log(lp.cutoff_hz), log(cut), 1.0 - exp(-dt * 6.0)))
	vol = lerpf(vol, -46.0 if duck else -6.0, 1.0 - exp(-dt * 7.0)); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), vol)

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED: p.stream_paused = true; rain.stream_paused = true
	elif w == NOTIFICATION_APPLICATION_RESUMED: p.stream_paused = false; rain.stream_paused = false
