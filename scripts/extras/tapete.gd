class_name Tapete
## Tapete colorido: só peças da mesma cor passam por cima; para as outras é parede.
## Cada cor vira uma malha só, montada com quartos de célula que se ligam às vizinhas (tools/blender/tapete.py).
const PATH := "res://assets/models/extras/tapete.glb"
const CODE := "shader_type spatial;
uniform vec4 col : source_color;
uniform float no = 0.0;   // 1 = acabou de barrar uma peça
varying vec3 lp;
void vertex() { lp = VERTEX; if (UV.x > 0.7 && UV.x < 0.8) VERTEX.y += no * 0.05; }
void fragment() {
	vec2 g = lp.xz * 8.0;
	float zig = abs(fract(g.x * 0.5) - 0.5) * 2.0;      // trama em zigue-zague, como lã
	float yarn = smoothstep(0.35, 0.65, abs(fract(g.y + zig) - 0.5) * 2.0);
	vec3 wool = col.rgb * mix(0.50, 0.68, yarn);
	vec3 trim = mix(col.rgb, vec3(1.0, 0.96, 0.88), 0.62);
	vec3 c = UV.x < 0.25 ? wool : UV.x > 0.9 ? trim * 0.88 : trim;
	ALBEDO = mix(c, vec3(1.0), no * (UV.x < 0.25 ? 0.25 : 0.9));
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	EMISSION = c * 0.06 + vec3(no * (UV.x < 0.25 ? 0.05 : 0.45));
}"
static var shader: Shader

static func build(b: Board) -> void:
	var mats := {}   # cor -> material
	for c in b.lg.mat:
		if c < 0 or mats.has(c): continue
		if shader == null: shader = Shader.new(); shader.code = CODE
		var m := ShaderMaterial.new(); m.shader = shader; m.set_shader_parameter("col", Pal.BLOCK[c]); mats[c] = m
		b.inst(_mesh(b, c), m, b.tray)
	if mats: var g := Guard.new(); g.b = b; g.mats = mats; b.add_child(g)

static func cell(b: Board, k: int, y: float) -> Vector3: return Vector3(k % b.lg.w + .5 - b.lg.w * .5, y, k / b.lg.w + .5 - b.lg.h * .5)

static func _mesh(b: Board, c: int) -> Mesh:
	var st := SurfaceTool.new(); var lg := b.lg
	var same := func(p: Vector2i) -> bool: return p.x >= 0 and p.y >= 0 and p.x < lg.w and p.y < lg.h and lg.mat[p.y * lg.w + p.x] == c
	for k in lg.mat.size():
		if lg.mat[k] != c: continue
		var p := Vector2i(k % lg.w, k / lg.w); var at := cell(b, k, 0.0)
		st.append_from(Board.mesh_of(PATH, "Losango"), 0, Transform3D(Basis(), at))
		for q in 4:
			var n: bool = same.call(p + Logic.D[q]); var e: bool = same.call(p + Logic.D[(q + 1) % 4])
			var part := "cheio" if same.call(p + Logic.D[q] + Logic.D[(q + 1) % 4]) else "dentro"
			if not n or not e: part = "lado" if n else "topo" if e else "quina"
			st.append_from(Board.mesh_of(PATH, "Q_" + part), 0, Transform3D(Basis(Vector3.UP, -PI / 2 * q), at))
	return st.commit()

## Olha a peça na mão: empurrada contra um tapete de outra cor, o tapete acende por um instante.
class Guard extends Node:
	var b: Board
	var mats := {}
	var rest := 0.0
	func _process(dt: float) -> void:
		rest = maxf(0.0, rest - dt)
		if rest > 0 or b.held < 0: return
		var bl: Dictionary = b.lg.blocks[b.held]; var d: Vector2 = (b.auto_target if b.auto_target != null else b.finger - b.grab) - b.pos
		var ax := 0 if absf(d.x) > absf(d.y) else 1
		if absf(d[ax]) < .4 or bl.axis == 2 - ax: return
		var step := Vector2i.ZERO; step[ax] = int(signf(d[ax]))
		var hit := -1
		for s in bl.s:
			var p: Vector2i = Vector2i(b.pos.round()) + s + step
			if p.x < 0 or p.y < 0 or p.x >= b.lg.w or p.y >= b.lg.h: return
			var k := p.y * b.lg.w + p.x; var c: int = b.lg.mat[k]
			if b.lg.inside[k] == 0 or (b.lg.occ[k] >= 0 and b.lg.occ[k] != b.held): return   # o que barra é outra coisa
			if c >= 0 and c != bl.c: hit = c
		if hit < 0: return
		rest = .7; Save.buzz(15)
		create_tween().tween_method(func(x: float): mats[hit].set_shader_parameter("no", x), 1.0, 0.0, .5).set_ease(Tween.EASE_IN)
