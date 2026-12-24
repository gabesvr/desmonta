extends Node
## Progresso salvo no aparelho.
const PATH := "user://save.cfg"
var level := 1          # próxima fase a jogar (1..n)
var stars := {}         # fase -> 1..3
var coins := 300
var boosters := {"freeze": 2, "hammer": 2, "magnet": 1}   # sem uso desde a 0.7.1 (os poderes custam moedas); fica porque a conta na nuvem exige o campo
var sound := true
var haptics := true
var music := true
var runs := {}           # fase -> partida pela metade (tabuleiro e relógio)
var last := 0           # última partida deixada pela metade (0 = nenhuma)
var owned := {}          # "tipo/id" -> true, comprado ou ganhado na loja
var using := {}          # tipo -> id em uso
var persist := true
var path := PATH         # os testes usam outro arquivo

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo") and not "--save" in OS.get_cmdline_user_args(): persist = false
	if persist: read()

func read() -> void:
	var c := ConfigFile.new()
	if c.load(path) != OK and c.load(path + ".bak") != OK: return
	level = c.get_value("p", "level", level)
	stars = c.get_value("p", "stars", stars)
	coins = c.get_value("p", "coins", coins)
	boosters = c.get_value("p", "boosters", boosters)
	sound = c.get_value("p", "sound", sound)
	haptics = c.get_value("p", "haptics", haptics)
	music = c.get_value("p", "music", music)
	runs = c.get_value("p", "runs", runs)
	last = c.get_value("p", "last", last)
	owned = c.get_value("p", "owned", owned)
	using = c.get_value("p", "using", using)

func store() -> void:
	if not persist: return
	var c := ConfigFile.new()
	for k in ["level", "stars", "coins", "boosters", "sound", "haptics", "music", "runs", "last", "owned", "using"]: c.set_value("p", k, get(k))
	# grava ao lado e só depois troca: se o celular desligar no meio, sobra uma cópia inteira
	if c.save(path + ".tmp") != OK: return
	var d := DirAccess.open("user://")
	if d.file_exists(path): d.rename(path, path + ".bak")
	d.rename(path + ".tmp", path)

func keep_run(n: int, r: Dictionary) -> void: runs[n] = r; last = n; store()

func drop_run(n: int) -> void:
	if not runs.has(n) and last != n: return
	runs.erase(n); last = 0 if last == n else last; store()

func buzz(ms: int) -> void:
	if haptics and OS.has_feature("mobile"): Input.vibrate_handheld(ms)
