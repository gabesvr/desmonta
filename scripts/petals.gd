class_name Petals
extends Control
## Pétalas de cerejeira passando devagar, atrás da interface.
var ps: Array = []
func _init(n := 14) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in n: ps.append({"x": randf(), "y": randf(), "v": randf_range(.035, .075), "s": randf_range(13, 26), "a": randf() * TAU, "w": randf_range(.6, 1.6), "c": [Color("ffc2d4"), Color("ffe1ea"), Color("ffa9c3")][i % 3]})
func _process(dt: float) -> void:
	for p in ps:
		p.a += p.w * dt; p.y += p.v * dt; p.x += (sin(p.a) * .035 - .018) * dt
		if p.y > 1.05: p.y = -.05; p.x = randf() * 1.2
		if p.x < -.05: p.x = 1.05
	queue_redraw()
func _draw() -> void:
	for p in ps:
		var pts := PackedVector2Array(); var s: float = p.s
		for k in 15:   # gota com um entalhe na ponta
			var t := k / 14.0 * TAU; var r := s * (.55 + .45 * absf(cos(t * .5)) ) * (1.0 if k != 0 and k != 14 else .78); pts.append(Vector2(cos(t) * r, sin(t) * r * .62))
		draw_set_transform(Vector2(p.x * size.x, p.y * size.y), p.a * .8, Vector2(1, .35 + .65 * absf(cos(p.a * 1.3)))); draw_colored_polygon(pts, Color(p.c, .85))
	draw_set_transform(Vector2.ZERO)
