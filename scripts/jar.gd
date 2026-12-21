class_name Jar
extends Control
## Pote de vidro que enche com os caquinhos da fase: é a barra de progresso do jogo.
const COLS := 8
const ROWS := 9
var cap := 72.0
var got: Array[Color] = []
var fly: Array = []         # caquinhos a caminho {a, b, c, t, d, col}
var drop: Array[float] = [] # animação de queda de cada um
var debt := 0.0
var wob := 0.0
var glass := Color(1, 1, 1, 0.38)
var edge := Color(1, 1, 1, 0.9)

func reset() -> void: got.clear(); fly.clear(); drop.clear(); debt = 0.0; queue_redraw()

## share = fração da fase que acabou de ser desmontada
func send(from_global: Vector2, col: Color, share: float) -> void:
	debt += share * COLS * ROWS
	var n := roundi(debt); debt -= n
	var a := get_global_transform().affine_inverse() * from_global
	var b := Vector2(size.x * 0.5, size.y * 0.12)
	for i in n:
		var mid := (a + b) * 0.5 + Vector2(randf_range(-160, 160), randf_range(-220, 60))
		fly.append({"a": a + Vector2(randf_range(-40, 40), randf_range(-40, 40)), "b": b, "c": mid, "t": -0.12 - i * 0.022, "d": randf_range(0.5, 0.65), "col": col})

## Partida continuada: já começa com o que tinha sido desmontado.
func prefill(cols: Array, share: float) -> void:
	var n := share * COLS * ROWS; debt = n - floorf(n)
	for i in int(n): got.append(cols[i * cols.size() / int(n)]); drop.append(-.4 - i * .01)

func fill_from(other: Jar) -> void:
	got = other.got.duplicate()
	for q in other.fly: got.append(q.col)
	while got.size() > COLS * ROWS: got.pop_back()
	drop.clear()
	for i in got.size(): drop.append(-0.25 - i * 0.012)

func _process(dt: float) -> void:
	var busy := false
	for i in range(fly.size() - 1, -1, -1):
		fly[i].t += dt / fly[i].d; busy = true
		if fly[i].t >= 1.0:
			if got.size() < COLS * ROWS: got.append(fly[i].col); drop.append(0.0)
			fly.remove_at(i); wob = 1.0
			if randf() < 0.35: Sfx.play("crumb%d" % randi_range(1, 5), randf_range(.9, 1.3), -9)
	for i in drop.size():
		if drop[i] < 1.0: drop[i] = minf(1.0, drop[i] + dt * 4.0); busy = true
	if wob > 0.0: wob = maxf(0.0, wob - dt * 3.0); busy = true
	if busy: queue_redraw()

func _draw() -> void:
	var s := size; var sq := 1.0 + sin(wob * 12.0) * 0.05 * wob
	draw_set_transform(Vector2(s.x * 0.5 * (1 - sq), s.y * (1 - 1.0 / sq)), 0, Vector2(sq, 1.0 / sq))
	var body := Rect2(0, s.y * 0.16, s.x, s.y * 0.84)
	var g := StyleBoxFlat.new(); g.bg_color = glass; g.set_corner_radius_all(int(s.x * 0.2)); g.border_color = edge; g.set_border_width_all(int(maxf(4, s.x * 0.04)))
	draw_style_box(g, body)
	var pad := s.x * 0.10; var cw := (s.x - pad * 2) / COLS; var ch := (body.size.y - pad * 1.7) / ROWS
	var chip := StyleBoxFlat.new(); chip.set_corner_radius_all(int(cw * 0.3))
	for i in got.size():
		if drop[i] < 0.0: continue
		var row := i / COLS; var c := i % COLS; if row % 2: c = COLS - 1 - c
		var j := fposmod(sin(i * 12.9898) * 43758.5, 1.0)
		var y := body.end.y - pad - (row + 1) * ch; var e := drop[i] * drop[i]
		y = lerpf(body.position.y, y, e)
		var o := Vector2(pad + c * cw, y)
		chip.bg_color = got[i].darkened(j * 0.12); draw_style_box(chip, Rect2(o + Vector2.ONE * 0.5, Vector2(cw - 1, ch - 1)))
		draw_circle(o + Vector2(cw, ch) * 0.5, minf(cw, ch) * 0.24, got[i].lightened(0.28))
	var hl := StyleBoxFlat.new(); hl.bg_color = Color(1, 1, 1, 0.45); hl.set_corner_radius_all(int(s.x * 0.04))
	draw_style_box(hl, Rect2(s.x * 0.11, body.position.y + s.x * 0.18, s.x * 0.06, body.size.y * 0.42))
	var lid := StyleBoxFlat.new(); lid.bg_color = Pal.INK; lid.set_corner_radius_all(int(s.x * 0.08))
	draw_style_box(lid, Rect2(s.x * 0.13, s.y * 0.06, s.x * 0.74, s.y * 0.12))
	draw_set_transform(Vector2.ZERO)
	for q in fly:
		if q.t < 0: continue
		var t: float = q.t * q.t * (3.0 - 2.0 * q.t)
		var p: Vector2 = q.a.lerp(q.c, t).lerp(q.c.lerp(q.b, t), t); var z := lerpf(30, 15, t)
		draw_set_transform(p, q.t * 9.0); chip.bg_color = q.col; chip.set_corner_radius_all(int(z * 0.28))
		draw_style_box(chip, Rect2(-z / 2, -z / 2, z, z)); draw_circle(Vector2.ZERO, z * 0.24, q.col.lightened(0.28))
	draw_set_transform(Vector2.ZERO)
