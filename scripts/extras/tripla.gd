class_name Tripla
## Casca tripla: um alvo em degraus em cima da peça. De fora para dentro, a ordem em que as cores saem:
## base = cor de agora (corpo), anel = a próxima (pinos), miolo = a última.
const FILE := "res://assets/models/extras/tripla.glb"

static func build(b: Board, i: int) -> void:
	var v: Dictionary = b.views[i]; var k: Dictionary = b.lg.blocks[i]; var root := Node3D.new(); v.root.add_child(root)
	root.position = _place(b, i) + Vector3(0, .56, 0); v.core = root
	b.inst(Board.mesh_of(FILE, "Base"), v.mat, root)   # mesmo material do corpo: brilha e muda de cor junto
	for p in [["Groove", Pal.INK.darkened(.45)], ["Ring", Pal.BLOCK[k.in]], ["Core", Pal.BLOCK[k.in2]]]:
		b.inst(Board.mesh_of(FILE, p[0]), Board.brick_mat(p[1], p[1]), root).name = p[0]

## Onde fica o alvo. Sozinho, no meio da peça. Com seta, gelo, chave ou cadeado, cada um fica com uma célula:
## o alvo vai para a vizinha e views[i].top (onde os outros se apoiam) passa a ser o centro de outra célula.
static func _place(b: Board, i: int) -> Vector3:
	var v: Dictionary = b.views[i]; var k: Dictionary = b.lg.blocks[i]
	var busy: bool = k.axis > 0 or k.ice > b.lg.removed or k.key >= 0 or b.lg.blocks.any(func(o): return o.key == i)
	if not busy or k.s.size() < 2: return v.top
	var old: Vector3 = v.top; var spots: Array = k.s.map(func(s): return Vector3(s.x + .5 - k.w * .5, 0, s.y + .5 - k.h * .5))
	spots.sort_custom(func(p, q): return p.distance_squared_to(old) < q.distance_squared_to(old)); v.top = spots[0]
	for n in v.root.get_children(): if n != v.mesh and n != v.ice: n.position += spots[0] - old
	return spots[1]

## Perdeu a primeira camada: o anel se abre e vira a cor do corpo, o miolo salta e vira a cor dos pinos.
static func shed(b: Board, i: int) -> void:
	var c = b.views[i].get("core")
	if c == null: return
	b.views[i].core = null; c.get_node("Groove").queue_free()
	var ring: Node3D = c.get_node("Ring"); var core: Node3D = c.get_node("Core"); var t := b.create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector3(1.45, .5, 1.45), .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(core, "position:y", .3, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(core, "scale", Vector3(1.35, 1.2, 1.35), .16)
	t.chain().tween_property(c, "scale", Vector3(.01, .01, .01), .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(c.queue_free)
