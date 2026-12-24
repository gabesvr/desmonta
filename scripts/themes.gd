class_name Themes
## Visual do tema em uso: mesa, fundo do menu, bandeja e o que cai na tela. "classic" devolve o jogo como sempre foi.
## Cada tema é uma pintura em domínio público (assets/art, preparada por tools/pinturas.sh) que se mexe pelas próprias pinceladas.
## center, pan, horizon, move, still, shore, lake, wind, pace e shine estão explicados em shaders/theme.gdshaderinc; veil e haze clareiam a mesa.
## tray = [parede, piso, piso] normal, difícil e muito difícil; n = quantos caem no menu.
const LOOKS := {
	"sakura": {"art": "amendoeira", "center": .42, "pan": .16, "horizon": 0.0, "move": [.004, .004, .0, .0034], "shine": 0.0, "veil": "e4f4f2", "haze": .34,
		"fall": "blossom", "n": 20, "tray_style": 3, "tray": [["d9c39a", "1f5661", "27646f"], ["c9ab84", "34427e", "3e4e8f"], ["b98f86", "5a2347", "692c54"]]},
	"lofi": {"art": "rodano", "center": .5, "pan": .2, "horizon": .49, "move": [.013, .006, 0.0, 0.0], "lake": 1.0, "shore": [.70, .46, .78, .8], "shine": .8, "veil": "c3d3e6", "haze": .30,
		"fall": "fire", "n": 18, "tray_style": 2, "tray": [["5b3a28", "16293f", "1c334d"], ["5b3a28", "173f45", "1d4c53"], ["4a2830", "3a1a3c", "472249"]]},
	"candy": {"art": "trigo", "center": .66, "pan": .1, "horizon": .72, "move": [.028, .008, 0.0, 0.0], "wind": .011, "pace": .13, "shine": 0.0, "veil": "fdf3d6", "haze": .30,
		"fall": "chaff", "n": 20, "tray_style": 1, "tray": [["d6a94e", "24503f", "2c5d4a"], ["d6a94e", "27437a", "30508c"], ["d0924a", "6a2a24", "7a342c"]]},
	"space": {"art": "estrelada", "center": .5, "pan": .2, "horizon": .72, "move": [.044, .007, 0.0, 0.0], "pace": .17, "shine": .6, "veil": "cfdcf5", "haze": .28,
		"fall": "star", "n": 16, "tray_style": 1, "tray": [["d9ac45", "1b2f6b", "233a7d"], ["d9ac45", "15505a", "1b5e69"], ["c98f3e", "46205f", "542a70"]]},
	"wave": {"art": "onda", "center": .4, "pan": .2, "horizon": 0.0, "move": [.0, .024, 0.0, 0.0], "pace": .2, "still": [.63, .70, .10, .09], "shine": 0.0, "veil": "fbf3e2", "haze": .36,
		"fall": "foam", "n": 24, "tray_style": 4, "tray": [["23262e", "1d3f6e", "244a7f"], ["23262e", "1d5a62", "246a73"], ["3a1f24", "7a2f2a", "8b3a33"]]},
}
static var mats := {}   # "sky/sakura" -> material

## Visual do tema, do jogo ou feito para a pessoa ({} = clássico).
static func look(id: String) -> Dictionary:
	if LOOKS.has(id): return LOOKS[id]
	return Made.look("theme", id) if Made.has("theme", id) else {}

static func _paint(m: ShaderMaterial, kind: String, id: String) -> void:
	var l := look(id)
	if LOOKS.has(id):
		m.set_shader_parameter("art", load("res://assets/art/%s.webp" % l.art)); m.set_shader_parameter("flow", load("res://assets/art/%s_fluxo.png" % l.art))
		for k in ["center", "pan", "horizon", "shine", "haze"]: m.set_shader_parameter(k, l[k])
		for k in ["still", "shore"]: var v: Array = l.get(k, [0, 0, 0, 0]); m.set_shader_parameter(k, Vector4(v[0], v[1], v[2], v[3]))
		for k in ["lake", "wind"]: m.set_shader_parameter(k, l.get(k, 0.0))
		m.set_shader_parameter("pace", l.get("pace", .11))
		m.set_shader_parameter("move", Vector4(l.move[0], l.move[1], l.move[2], l.move[3])); m.set_shader_parameter("veil", Color(l.veil)); m.set_shader_parameter("drawn", true); m.set_shader_parameter("alive", true); return
	var c: Array = l.get(kind, []) if l.get(kind) is Array else []; var art := Made.image("theme", id, kind); var spare := [Color("7f86ec"), Color("ffb7c6"), Color("ffe9d6")]
	m.set_shader_parameter("drawn", art != null); m.set_shader_parameter("art", art)
	for i in 3: m.set_shader_parameter(["high", "mid", "low"][i], Made.color(c[mini(i, c.size() - 1)] if c else "", spare[i]))

static func _mat(kind: String, id: String, top: float) -> ShaderMaterial:
	var k := kind + "/" + id + Made.sha("theme", id, kind)
	if not mats.has(k):
		for old in mats.keys(): if not old.begins_with(kind + "/" + id) and not old.get_slice("/", 1) == id: mats.erase(old)   # uma pintura por vez na memória
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s_theme.gdshader" % kind); mats[k] = m; _paint(m, kind, id)
	mats[k].set_shader_parameter("top", top); return mats[k]

## Chamado por main._scenery (level_n 0 = menus) depois do cenário clássico montado.
static func scenery(main: Node3D, level_n: int) -> void:
	var id := Shop.now("theme"); var p: Petals = main.petals
	var l := look(id)
	if l.is_empty(): p.dress("petal", 14); return
	var menu := level_n <= 0
	main.table.material_override = _mat("sky" if menu else "table", id, main.safe_top / 1080.0)
	var art := Made.image("theme", id, "fall"); var n := clampi(int(l.get("n", 18)), 0, 60)
	p.dress("art" if art else str(l.get("fall", "petal")), n if menu else n / 2, 1.0 if menu else .6, art, float(l.get("size", 1.0))); p.visible = true   # na partida cai menos, para não atrapalhar
	if not menu: Music.rainy(false)

## Chamado por board.build depois das cores padrão da bandeja (hard 0, 1 ou 2).
static func tray(mat: ShaderMaterial, hard: int) -> void:
	var id := Shop.now("theme")
	var l := look(id)
	if not l.get("tray") is Array or l.tray.size() != 3: return
	var c: Array = l.tray[clampi(hard, 0, 2)]; mat.shader = load("res://shaders/tray_theme.gdshader"); mat.set_shader_parameter("style", clampi(int(l.get("tray_style", 1)), 1, 4))
	for i in 3: mat.set_shader_parameter(["wall", "floor_a", "floor_b"][i], Made.color(c[i] if i < c.size() else "", Color("4f2c33")))
