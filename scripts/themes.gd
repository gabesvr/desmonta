class_name Themes
## Visual do tema em uso: mesa, céu do menu, bandeja e o que cai na tela. "classic" devolve o jogo como sempre foi.
## style = desenho nos shaders de tema; tray = [parede, piso, piso] normal, difícil e muito difícil; n = quantos caem no menu.
const LOOKS := {
	"sakura": {"style": 1, "fall": "petal", "n": 22, "tray": [["b4735a", "4f2c33", "5b343b"], ["4d5f9e", "212b55", "293565"], ["4a2140", "3a1030", "46173b"]]},
	"lofi": {"style": 2, "fall": "rain", "n": 46, "tray": [["6a5a96", "2a2547", "332d55"], ["2f7078", "12333d", "183e48"], ["8a5236", "3c2119", "482a20"]]},
	"candy": {"style": 3, "fall": "sprinkle", "n": 24, "tray": [["8c5434", "482717", "54301d"], ["465a9e", "29275e", "33316f"], ["7a2650", "3f1230", "4b193b"]]},
	"space": {"style": 4, "fall": "star", "n": 26, "tray": [["98a3bd", "1d2543", "262f50"], ["4a86b4", "0f2f49", "163a57"], ["6e4a74", "2f1648", "3a1e56"]]},
}
static var mats := {}   # "sky/sakura" -> material

## Visual do tema, do jogo ou feito para a pessoa ({} = clássico).
static func look(id: String) -> Dictionary:
	if LOOKS.has(id): return LOOKS[id]
	return Made.look("theme", id).merged({"style": 5}, true) if Made.has("theme", id) else {}

static func _paint(m: ShaderMaterial, kind: String, id: String) -> void:
	var l := look(id); var c: Array = l.get(kind, []) if l.get(kind) is Array else []; var art := Made.image("theme", id, kind); var spare := [Color("7f86ec"), Color("ffb7c6"), Color("ffe9d6")]
	m.set_shader_parameter("drawn", art != null); m.set_shader_parameter("art", art)
	for i in 3: m.set_shader_parameter(["high", "mid", "low"][i], Made.color(c[mini(i, c.size() - 1)] if c else "", spare[i]))

static func _mat(kind: String, id: String, top: float) -> ShaderMaterial:
	var k := kind + "/" + id + Made.sha("theme", id, kind)
	if not mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s_theme.gdshader" % kind); m.set_shader_parameter("style", look(id).style); mats[k] = m
		if Made.has("theme", id): _paint(m, kind, id)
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
	if not menu: Music.rainy(id == "lofi")

## Chamado por board.build depois das cores padrão da bandeja (hard 0, 1 ou 2).
static func tray(mat: ShaderMaterial, hard: int) -> void:
	var id := Shop.now("theme")
	var l := look(id)
	if not l.get("tray") is Array or l.tray.size() != 3: return
	var c: Array = l.tray[clampi(hard, 0, 2)]; mat.shader = load("res://shaders/tray_theme.gdshader"); mat.set_shader_parameter("style", int(l.get("tray_style", mini(l.style, 4))))
	for i in 3: mat.set_shader_parameter(["wall", "floor_a", "floor_b"][i], Made.color(c[i] if i < c.size() else "", Color("4f2c33")))
