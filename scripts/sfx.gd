extends Node
## Toca os efeitos (vozes reaproveitadas). Pegar, soltar, sair e combo seguem o kit em uso.
## Ganho de cada som de kit, medido (LUFS) para ficar perto do clássico.
const KITS := {
	"bubble": {"pick": -4.0, "drop": 1.5, "shred": 0.0, "note": 0.5},
	"candy": {"pick": 0.0, "drop": 5.0, "shred": 4.0, "note": 3.0},
	"star": {"pick": -3.5, "drop": 4.0, "shred": 1.0, "note": 1.5},
	"arcade": {"pick": -5.5, "drop": 0.0, "shred": 3.0, "note": 2.5},
}
var voices: Array[AudioStreamPlayer] = []
var bank := {}
var next := 0
var demos := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["pick", "drop", "shred1", "shred2", "shred3", "crumb1", "crumb2", "crumb3", "crumb4", "crumb5", "pop", "ice", "locked", "win", "coin", "button", "tick", "hit", "freeze", "star", "open"]:
		bank[n] = load("res://assets/sfx/%s.wav" % n)
	for id in KITS: for n in KITS[id]: bank[id + "_" + n] = load("res://assets/sfx/kits/%s_%s.wav" % [id, n])
	for i in 10:
		var p := AudioStreamPlayer.new(); add_child(p); voices.append(p)

## Notas em pentatônica: cada peça seguida sobe um degrau e vira melodia.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
var combo := 0
var last := -9999
func note() -> int:
	var now := Time.get_ticks_msec(); combo = combo + 1 if now - last < 5000 else 0; last = now
	_note(combo, Shop.now("fx")); return combo

func _note(step: int, id: String) -> void: _kit(id, "note", pow(2.0, (SCALE[mini(step, SCALE.size() - 1)] - 9) / 12.0), -5)

func play(n: String, pitch := 1.0, db := 0.0) -> void:
	if n == "pick" or n == "drop" or n.begins_with("shred"): _kit(Shop.now("fx"), n, pitch, db)
	else: _play(n, pitch, db)

## Som do kit no lugar do clássico; o kit tem um "shred" só, então os três viram três tons.
func _kit(id: String, n: String, pitch: float, db: float) -> void:
	if Made.has("fx", id): id = str(Made.look("fx", id).get("base", "star"))
	if not KITS.has(id): _play("star" if n == "note" else n, pitch, db); return
	if n.begins_with("shred"): pitch *= {"shred1": .94, "shred3": 1.06}.get(n, 1.0); n = "shred"
	_play(id + "_" + n, pitch, db + KITS[id][n])

func _play(n: String, pitch: float, db: float) -> void:
	if not Save.sound: return
	var p := voices[next]; next = (next + 1) % voices.size()
	p.stream = bank[n]; p.pitch_scale = pitch; p.volume_db = db; p.play()

## Loja: pega, solta e três saídas com o combo subindo (cerca de 1,5 s). Chamar de novo corta a anterior.
func demo(id: String) -> void:
	demos += 1; var me := demos
	for s in [["pick", .3], ["drop", .35], ["shred1", .4], ["shred2", .4], ["shred3", 0.0]]:
		var k := int(s[0].right(1)) - 1 if s[0].begins_with("shred") else -1
		_kit(id, s[0], 1.0, -4.0 if s[0] == "drop" else 0.0)
		if k >= 0: _note(k * 2, id)
		if s[1] > 0: await get_tree().create_timer(s[1]).timeout
		if me != demos: return
