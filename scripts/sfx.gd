extends Node
## Toca os efeitos (vozes reaproveitadas).
var voices: Array[AudioStreamPlayer] = []
var bank := {}
var next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["pick", "drop", "shred1", "shred2", "shred3", "crumb1", "crumb2", "crumb3", "crumb4", "crumb5", "pop", "ice", "locked", "win", "lose", "coin", "button", "tick", "hit", "freeze", "star", "open"]:
		bank[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new(); add_child(p); voices.append(p)

## Notas em pentatônica: cada peça seguida sobe um degrau e vira melodia.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
var combo := 0
var last := -9999
func note() -> int:
	var now := Time.get_ticks_msec(); combo = combo + 1 if now - last < 5000 else 0; last = now
	play("star", pow(2.0, (SCALE[mini(combo, SCALE.size() - 1)] - 9) / 12.0), -5); return combo

func play(n: String, pitch := 1.0, db := 0.0) -> void:
	if not Save.sound: return
	var p := voices[next]; next = (next + 1) % voices.size()
	p.stream = bank[n]; p.pitch_scale = pitch; p.volume_db = db; p.play()
