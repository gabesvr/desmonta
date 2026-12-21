class_name Crumbs
extends MultiMeshInstance3D
## Caquinhos: física simples num MultiMesh só (barato no celular).
const MAX := 420
var ps: Array = []

func setup(mesh: Mesh) -> void:
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true
	multimesh.mesh = mesh; multimesh.instance_count = MAX; multimesh.visible_instance_count = 0
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.35
	material_override = m; custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 30, 60))

func burst(at: Vector3, dir: Vector3, col: Color, n: int, power := 1.0, spread := 0.6) -> void:
	for i in n:
		if ps.size() >= MAX: ps.pop_front()
		var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread
		ps.append({"p": at + side * 0.4, "v": (dir * randf_range(1.5, 5.0) + side * 3.2 + Vector3.UP * randf_range(3.0, 8.5)) * power,
			"r": Vector3(randf(), randf(), randf()) * TAU, "w": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)),
			"c": col.lightened(randf_range(0, 0.18)), "s": randf_range(0.13, 0.25), "t": 0.0, "l": randf_range(0.9, 1.7)})

func _process(dt: float) -> void:
	dt = minf(dt, 0.033)
	var k := 0
	while k < ps.size():
		var q: Dictionary = ps[k]; q.t += dt
		if q.t > q.l: ps[k] = ps[-1]; ps.pop_back(); continue
		q.v.y -= 22.0 * dt; q.p += q.v * dt; q.r += q.w * dt
		if q.p.y < -0.25 and q.v.y < 0: q.p.y = -0.25; q.v = Vector3(q.v.x * 0.55, -q.v.y * 0.38, q.v.z * 0.55); q.w *= 0.5
		var s: float = q.s * clampf((q.l - q.t) / 0.3, 0.0, 1.0)
		multimesh.set_instance_transform(k, Transform3D(Basis.from_euler(q.r).scaled(Vector3.ONE * maxf(s, 0.001)), q.p))
		multimesh.set_instance_color(k, q.c); k += 1
	multimesh.visible_instance_count = ps.size()
