class_name House
extends Node3D
## Tela inicial: a escultura de peças que se desmonta e se monta sozinha. O toque desmonta na hora.
## As esculturas vêm de tools/blender/esculturas.py; cada malha se chama P<ordem>_<cor de Pal.BLOCK>.
const FILE := {"none": "casa", "laco": "ponte", "bone": "farol", "oculos": "arcos", "fones": "espiral", "coroa": "castelo"}
const TILT := {"oculos": 0.0, "bone": .16}   # peças encaixadas uma na outra não podem girar muito
const LOOP := 7.0
const EYE := Vector3(0, 12.8, 15)
var cam := Camera3D.new()
var back := MeshInstance3D.new()   # o quadro do tema, colado no fundo da câmera
var scene: Node3D                  # arcos e chão, só no visual padrão
var root := Node3D.new()
var plaster := ShaderMaterial.new()
var parts: Array = []
var shown := ""
var t := 0.0
var drop := 1.0                    # entrada: a escultura nova cai no lugar

func _ready() -> void:
	plaster.shader = load("res://shaders/gesso.gdshader"); scene = Node3D.new(); add_child(scene); add_child(root); root.scale = Vector3.ONE * .72; root.position = Vector3(0, 0, .9)
	var s: Node3D = (load("res://assets/models/cenario/casa.glb") as PackedScene).instantiate(); var o := MeshInstance3D.new()
	o.mesh = (s.find_child("Fundo") as MeshInstance3D).mesh; o.scale.y = .86; o.material_override = plaster; scene.add_child(o); s.free()
	var ground := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(160, 160); ground.mesh = pl; var gm := plaster.duplicate(); gm.set_shader_parameter("plain", true); ground.material_override = gm; scene.add_child(ground)
	cam.fov = 39.6; add_child(cam); cam.look_at_from_position(EYE, Vector3(0, 1.75, 0))
	var q := QuadMesh.new(); q.size = Vector2(60, 60); back.mesh = q; back.position.z = -40; back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cam.add_child(back); cam.make_current()
	build(Shop.now("hat")); drop = 0.0

func build(id: String) -> void:
	if id == shown: return
	shown = id; parts = []; t = 0.0; drop = 1.0
	for c in root.get_children(): root.remove_child(c); c.queue_free()
	var own := Made.image("hat", id); var s: Node3D = (load("res://assets/models/esculturas/%s.glb" % FILE.get(id, "casa")) as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("P*", "MeshInstance3D", true, false):
		var n := String(m.name).trim_prefix("P").split("_"); var i := int(n[0]); var col := int(n[1])
		if own and i > 0: continue   # presente feito para a pessoa: só a base, com o desenho em cima
		var o := MeshInstance3D.new(); o.mesh = m.mesh; root.add_child(o); var b := m.mesh.get_aabb().size; var w := Vector2(roundf(b.x), roundf(b.z))
		# o símbolo só cabe onde a peça mede células inteiras
		var grid := id == "none" and i not in [0, 5] and absf(b.x - w.x) < .1 and absf(b.z - w.y) < .3
		o.material_override = Board.brick_mat(Pal.BLOCK[col], Pal.BLOCK[col], false, {"c": col, "w": w.x, "h": w.y} if grid else {})
		parts.append({"node": o, "at": m.position, "i": i, "tilt": Vector3(sin(i * 5.1), sin(i * 3.7), sin(i * 7.3)) * TILT.get(id, .32)})
	s.free()
	if own:
		var p := Sprite3D.new(); p.texture = own; p.pixel_size = 5.0 / own.get_height(); p.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; p.position.y = 3.0; root.add_child(p)
	elif id == "none":
		var c: Node3D = (load("res://assets/models/cenario/casa.glb") as PackedScene).instantiate(); var o := MeshInstance3D.new(); o.mesh = (c.find_child("Miudos") as MeshInstance3D).mesh; o.material_override = plaster; root.add_child(o); c.free()
	_process(0)

## Loja: a escultura inteira dentro de uma área da tela, em pontos da interface.
func frame(area: Rect2) -> void:
	var v := get_viewport().get_visible_rect().size; if area.size.y <= 0 or v.y <= 0: return
	var tall := 6.4; var dist := tall * v.y / (area.size.y * 2 * tan(deg_to_rad(cam.fov) / 2)); var mid := Vector3(0, 2.3, 0)
	cam.look_at_from_position(mid + (EYE - mid).normalized() * dist, mid); cam.v_offset = (area.get_center().y - v.y / 2) / area.size.y * tall

## Tema da loja em uso: a pintura entra no lugar dos arcos.
func paint(mat: Material) -> void: scene.visible = mat == null; back.visible = mat != null; back.material_override = mat

func burst() -> void: t = LOOP * .04

## Quanto a peça anda para a frente ou para trás ao abrir; os arcos saem em leque, um de dentro do outro.
func spread(i: int) -> float: return 0.0 if shown == "none" else (i - 3) * .75 if shown == "oculos" and i < 6 else sin(i * 2.4) * .4

static func _ease(x: float) -> float: x = clampf(x, 0, 1); return x * x * x * (x * (6 * x - 15) + 10)

func _process(dt: float) -> void:
	t = fmod(t + dt, LOOP); drop = maxf(0, drop - dt * 2.4); var u := t / LOOP; var rise := 1.2 / maxf(parts.size(), 9)
	root.rotation.y = -PI / 4 + sin(Time.get_ticks_msec() * .0007) * .22; root.position.y = drop * drop * 2.0
	for p in parts:
		if p.i == 0: p.node.position = p.at; continue
		var x: float = u - p.i * .1 / maxf(parts.size(), 9); var k := _ease((x - .04) / .30) if x < .5 else 1 - _ease((x - .6) / .28)
		p.node.position = p.at + Vector3(p.at.x * .28, rise * 1.2 * p.i + .05 * sin(u * TAU * 2 + p.i), p.at.z * .28 + spread(p.i)) * k; p.node.rotation = p.tilt * k
