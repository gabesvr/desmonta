extends SceneTree
## godot --resolution 540x1170 --fixed-fps 60 --disable-vsync -s tests/fx.gd -- [fase] [kits]
## Joga o começo da fase com cada kit de efeito e guarda rastro, saída e martelo em build/shots/fx_*.png
var m
var ids := ["classic", "bubble", "candy", "star", "arcade"]
var n := 12
func _initialize() -> void: _go.call_deferred()
func shot(t: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/shots"); root.get_texture().get_image().save_png("res://build/shots/fx_%s.png" % t)
func wait(s: float) -> void: await create_timer(s).timeout
func _go() -> void:
	root.get_node("Save").persist = false   # não toca no progresso de quem testa
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: n = int(a[0])
	if a.size() > 1: ids = Array(a[1].split(","))
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	for id in ids: await run(id)
	quit()
func run(id: String) -> void:
	load("res://scripts/shop.gd").trying = {"fx": id}; seed(5); m.started = false; root.get_node("Save").runs.clear(); m.game(n); await wait(2.8)
	var b = m.board; var trail := 0; var exits := 0; var top := 0; var D: Array = load("res://scripts/logic.gd").D
	for s in m.levels[n - 1].sol:
		var i := int(s[0]); var goal := Vector2i(int(s[1]), int(s[2])); var way: Array = b.lg.path(i, goal)
		b.press(Vector2(b.lg.blocks[i].x, b.lg.blocks[i].y) + Vector2(b.lg.blocks[i].s[0]) + Vector2(.5, .5))
		if b.held != i: print("%s ERRO não pegou a peça %d" % [id, i]); break
		var from: Vector2 = b.pos; var done := false
		# anda como um dedo (uns 9 quadrados por segundo), não aos saltos
		for q in way:
			var g := 0; b.auto_target = b.pos
			while b.held == i and b.pos.distance_to(Vector2(q)) > .06 and g < 200:
				g += 1; b.auto_target = b.auto_target.move_toward(Vector2(q), .15); await process_frame; top = maxi(top, b.crumbs.ps.size())
				if not done and b.pos.distance_to(from) > 1.6 and trail < 2: done = true; trail += 1; await shot("%s_rastro%d" % [id, trail])
		if int(s[3]) >= 0:
			b.auto_target = Vector2(goal) + Vector2(D[b.lg.gates[int(s[3])].side]); var g := 0
			while b.held == i and g < 90: g += 1; await process_frame
			exits += 1
			for k in 4:
				await wait(.12); top = maxi(top, b.crumbs.ps.size())
				if exits <= 2 and k % 2 == 1: await shot("%s_saida%d%s" % [id, exits, "a" if k == 1 else "b"])
		else: b.release()
		b.auto_target = null; await wait(.05)
		if exits == 3: break
	for i in b.lg.blocks.size():
		if b.lg.blocks[i].alive: b.smash([i], false); await wait(.15); await shot("%s_martelo" % id); break
	print("%s: %d rastros, %d saídas, pico de %d partículas" % [id, trail, exits, top]); await wait(.3)
