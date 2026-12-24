class_name Petals
extends Control
## O que cai devagar atrás da interface: pétalas de cerejeira (clássico e Sakura), chuva, granulado ou estrelas.
var ps: Array = []
var kind := "petal"
var fade := 1.0
var art: Texture2D        # desenho que cai nos temas feitos para uma pessoa
var big := 1.0
func _init(n := 14) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _fill(n)
## Troca o que cai; não mexe em nada se já estiver assim.
func dress(k: String, n: int, f := 1.0, a: Texture2D = null, size_by := 1.0) -> void:
	fade = f; art = a; big = size_by
	if k != kind or n != ps.size(): kind = k; ps.clear(); _fill(n)
func _fill(n: int) -> void:
	for i in n:
		var p := {"x": randf(), "y": randf(), "v": randf_range(.035, .075), "s": randf_range(13, 26), "a": randf() * TAU, "w": randf_range(.6, 1.6), "c": [Color("ffc2d4"), Color("ffe1ea"), Color("ffa9c3")][i % 3]}
		match kind:
			"rain": p.v = randf_range(.75, 1.15); p.s = randf_range(34, 80); p.c = Color("b9c8ff")
			"sprinkle": p.v = randf_range(.05, .10); p.s = randf_range(11, 16); p.c = [Color("ff9ebb"), Color("9fe0e6"), Color("fff3dc"), Color("c9b0f2"), Color("ffd98a")][i % 5]
			"blossom": p.c = [Color("fffdf6"), Color("fdeef0"), Color("f7dfe2")][i % 3]
			"chaff": p.v = randf_range(.04, .09); p.s = randf_range(7, 13); p.c = [Color("ffe08a"), Color("f2b63c"), Color("fff3c4")][i % 3]
			"fire": p.v = -randf_range(.006, .02); p.s = randf_range(5, 11); p.c = [Color("ffe27a"), Color("ffc94a")][i % 2]
			"foam": p.v = randf_range(.03, .09); p.s = randf_range(4, 13); p.c = [Color("ffffff"), Color("eaf4f6")][i % 2]
			"star": p.v = randf_range(.008, .022); p.s = randf_range(5, 13); p.c = [Color("ffffff"), Color("ffe9b8"), Color("c4d4ff")][i % 3]
		ps.append(p)
	if kind == "star" and n > 0: ps[0].merge({"v": .42, "s": 150.0, "y": -.6, "c": Color("fff4d6"), "comet": true}, true)
func _process(dt: float) -> void:
	for p in ps:
		p.a += p.w * dt; p.y += p.v * dt
		if kind == "rain": p.x -= p.v * .10 * dt
		elif p.has("comet"): p.x -= p.v * .9 * dt
		else: p.x += (sin(p.a) * .035 - .018) * dt
		if p.has("comet"):
			if p.y > .7: p.y = randf_range(-3.2, -1.6); p.x = randf_range(.9, 1.3) - p.y * .9   # passa de vez em quando
			continue
		if p.y < -.05: p.y = 1.05; p.x = randf()
		if p.y > 1.05: p.y = -.05; p.x = randf() * 1.2
		if p.x < -.05: p.x = 1.05
	queue_redraw()
func _draw() -> void:
	match kind:
		"rain": for p in ps: var o := Vector2(p.x * size.x, p.y * size.y); draw_line(o, o + Vector2(.06, -1) * p.s, Color(p.c, .38 * fade), 3.0, true)
		"sprinkle", "chaff": _sprinkles()
		"foam": for p in ps: draw_circle(Vector2(p.x * size.x, p.y * size.y), p.s * .5, Color(p.c, .85 * fade), true, -1, true)
		"fire":   # vaga-lumes: miolo e halo
			for p in ps:
				var o := Vector2(p.x * size.x, p.y * size.y); var g: float = (.5 + .5 * sin(p.a * 2.2)) * fade
				for k in 4: draw_circle(o, p.s * (3.4 - k * .9), Color(p.c, g * [.07, .10, .18, .95][k]), true, -1, true)
		"star": _stars()
		"art": for p in ps: var s: Vector2 = Vector2(1, art.get_height() / float(art.get_width())) * p.s * 2.6 * big; draw_set_transform(Vector2(p.x * size.x, p.y * size.y), sin(p.a) * .5); draw_texture_rect(art, Rect2(-s / 2, s), false, Color(1, 1, 1, .92 * fade))
		_: _petals()
	draw_set_transform(Vector2.ZERO)
func _petals() -> void:
	for p in ps:
		var pts := PackedVector2Array(); var s: float = p.s
		for k in 15:   # gota com um entalhe na ponta
			var t := k / 14.0 * TAU; var r := s * (.55 + .45 * absf(cos(t * .5)) ) * (1.0 if k != 0 and k != 14 else .78); pts.append(Vector2(cos(t) * r, sin(t) * r * .62))
		draw_set_transform(Vector2(p.x * size.x, p.y * size.y), p.a * .8, Vector2(1, .35 + .65 * absf(cos(p.a * 1.3)))); draw_colored_polygon(pts, Color(p.c, .85 * fade))
func _sprinkles() -> void:
	for p in ps:
		var pts := PackedVector2Array(); var r: float = p.s * .5
		for k in 16: var t := (k + .5) / 16.0 * TAU; pts.append(Vector2(cos(t) * r + signf(cos(t)) * p.s, sin(t) * r))
		draw_set_transform(Vector2(p.x * size.x, p.y * size.y), p.a * .8); draw_colored_polygon(pts, Color(p.c, .92 * fade))
func _stars() -> void:
	for p in ps:
		var o := Vector2(p.x * size.x, p.y * size.y); var s: float = p.s
		if p.has("comet"):
			var d := Vector2(.9 * size.x, -size.y).normalized() * s; var q := d.orthogonal().normalized() * 3.5
			draw_set_transform(Vector2.ZERO); draw_polygon(PackedVector2Array([o - q, o + d, o + q]), PackedColorArray([Color(p.c, .9 * fade), Color(p.c, 0), Color(p.c, .9 * fade)])); draw_circle(o, 4.5, Color(p.c, fade)); continue
		var pts := PackedVector2Array()
		for k in 8: var t := k / 8.0 * TAU; pts.append(Vector2(cos(t), sin(t)) * s * (1.0 if k % 2 == 0 else .32))
		draw_set_transform(o); draw_colored_polygon(pts, Color(p.c, (.45 + .45 * sin(p.a * 1.6)) * fade))
