extends Node
## Progresso salvo no aparelho.
const PATH := "user://save.cfg"
var level := 1          # próxima fase a jogar (1..n)
var stars := {}         # fase -> 1..3
var coins := 300
var boosters := {"freeze": 2, "hammer": 2, "magnet": 1}
var sound := true
var haptics := true
var music := true
var persist := true

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo"): persist = false
	if not persist: return
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	level = c.get_value("p", "level", level)
	stars = c.get_value("p", "stars", stars)
	coins = c.get_value("p", "coins", coins)
	boosters = c.get_value("p", "boosters", boosters)
	sound = c.get_value("p", "sound", sound)
	haptics = c.get_value("p", "haptics", haptics)
	music = c.get_value("p", "music", music)

func store() -> void:
	if not persist: return
	var c := ConfigFile.new()
	for k in ["level", "stars", "coins", "boosters", "sound", "haptics", "music"]: c.set_value("p", k, get(k))
	c.save(PATH)

func buzz(ms: int) -> void:
	if haptics and OS.has_feature("mobile"): Input.vibrate_handheld(ms)
