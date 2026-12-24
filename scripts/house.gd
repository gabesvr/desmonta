class_name House
extends Node3D
## Tela inicial: a escultura de peças que se desmonta e se monta sozinha. O toque desmonta na hora.
const PARTS := [[0, 0, 0, 4, 4, 0], [0, 0, .5, 1, 3, 2], [1, 0, .5, 3, 1, 4], [2, 2, .5, 2, 1, 3], [1, 0, 1.7, 1, 1, 8], [0, 0, 3.9, 2, 2, 9], [2.6, .4, 3, 1.4, 1, 3], [0, 1.2, 5, 1, 2.2, 4], [2, 1, 5.1, 1, 1, 2]]   # x, fundo, altura, largura, profundidade, cor
const LOOP := 7.0
var cam := Camera3D.new()
var back := MeshInstance3D.new()   # o quadro do tema, colado no fundo da câmera
var scene: Node3D                  # arcos e chão, só no visual padrão
var root := Node3D.new()
var parts: Array = []
var t := 0.0

func _ready() -> void:
	var s: Node3D = (load("res://assets/models/cenario/casa.glb") as PackedScene).instantiate(); var plaster := ShaderMaterial.new(); plaster.shader = load("res://shaders/gesso.gdshader")
	scene = Node3D.new(); add_child(scene); add_child(root); root.scale = Vector3.ONE * .72; root.position = Vector3(0, 0, .9)
	for m in s.find_children("*", "MeshInstance3D", true, false):
		var o := MeshInstance3D.new(); o.mesh = m.mesh
		if m.name == "Fundo": o.scale.y = .86; o.material_override = plaster; scene.add_child(o)
		elif m.name == "Miudos": o.material_override = plaster; root.add_child(o)
		else:
			var i := int(String(m.name).trim_prefix("Peca")); var p: Array = PARTS[i]; root.add_child(o)
			o.material_override = Board.brick_mat(Pal.BLOCK[p[5]], Pal.BLOCK[p[5]], false, {} if i in [0, 5] else {"c": p[5], "w": p[3], "h": p[4]})
			parts.append({"node": o, "at": Vector3(p[0] + p[3] * .5 - 2, p[2], p[1] + p[4] * .5 - 2), "i": i, "tilt": Vector3(sin(i * 5.1), sin(i * 3.7), sin(i * 7.3)) * .32})
	s.free()
	var ground := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(160, 160); ground.mesh = pl; var gm := plaster.duplicate(); gm.set_shader_parameter("plain", true); ground.material_override = gm; scene.add_child(ground)
	cam.fov = 39.6; add_child(cam); cam.position = Vector3(0, 12.8, 15); cam.look_at_from_position(cam.position, Vector3(0, 1.75, 0))
	var q := QuadMesh.new(); q.size = Vector2(60, 60); back.mesh = q; back.position.z = -40; back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cam.add_child(back); cam.make_current(); _process(0)

## Tema da loja em uso: a pintura entra no lugar dos arcos.
func paint(mat: Material) -> void: scene.visible = mat == null; back.visible = mat != null; back.material_override = mat

func burst() -> void: t = LOOP * .04

static func _ease(x: float) -> float: x = clampf(x, 0, 1); return x * x * x * (x * (6 * x - 15) + 10)

func _process(dt: float) -> void:
	t = fmod(t + dt, LOOP); var u := t / LOOP; root.rotation.y = -PI / 4 + sin(Time.get_ticks_msec() * .0007) * .22
	for p in parts:
		if p.i == 0: p.node.position = p.at; continue
		var x: float = u - p.i * .012; var k := _ease((x - .04) / .30) if x < .5 else 1 - _ease((x - .6) / .28)
		p.node.position = p.at + Vector3(p.at.x * .28, .16 * p.i + .05 * sin(u * TAU * 2 + p.i), p.at.z * .28) * k; p.node.rotation = p.tilt * k
