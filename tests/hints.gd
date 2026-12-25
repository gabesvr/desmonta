extends SceneTree
static var SEEDS := int(OS.get_environment("SORTES")) if OS.get_environment("SORTES") else 3   # bagunças por fase
## godot --headless -s tests/hints.gd [-- de até] — (131 a 180 = Desafio 1 a 50) bagunça cada fase como um jogador perdido faria
## e segue só as dicas até o fim, conferindo cada arraste pelas regras reais.
func _init() -> void:
	var ls: Array = Logic.all() + Logic.all(true); var bad := 0; var miss := 0; var asks := 0; var worst := 0; var slow := 0; var r := RandomNumberGenerator.new()
	var a := OS.get_cmdline_user_args(); var lo := int(a[0]) if a else 1; var hi := int(a[1]) if a.size() > 1 else lo if a else ls.size()
	for n in ls.size():
		if n + 1 < lo or n + 1 > hi: continue
		var lw := 0; var lm := 0; var lt := 0; var la := 0
		for seed in SEEDS:
			r.seed = n * 10 + seed; var g := Logic.new(ls[n]); var err := ""
			var cut := [0, ls[n].sol.size() / 3, ls[n].sol.size() * 2 / 3][seed % 3] as int
			for m in ls[n].sol.slice(0, cut): go(g, m)
			var guard := 0
			while g.alive > 0 and err == "":
				guard += 1
				if guard > 300: err = "não termina"; break
				if guard % 3 == 1: mess(g, r, 25)
				var t := Time.get_ticks_msec(); var s := Solver.new(ls[n], g.snapshot()); var plan := s.next_exit(); t = Time.get_ticks_msec() - t
				asks += 1; la += 1; lw = maxi(lw, s.visited); lt = maxi(lt, t)
				if plan.is_empty():
					miss += 1; lm += 1; break
				for m in plan:
					err = go(g, m)
					if err != "": break
				if err == "" and int(plan[-1][3]) < 0: err = "plano sem saída"
			if err != "": bad += 1; print("FASE %d: %s" % [n + 1, err])
		worst = maxi(worst, lw); slow = maxi(slow, lt); print("fase %d: %d dicas, %d sem resposta, pior %d tabuleiros, %d ms" % [n + 1, la, lm, lw, lt])
	print("%d dicas, %d sem resposta, %d erros, pior busca %d tabuleiros, %d ms" % [asks, miss, bad, worst, slow]); quit(1 if bad or miss or not asks else 0)
func go(g: Logic, m: Array) -> String:
	var i := int(m[0]); var c := Vector2i(int(m[1]), int(m[2]))
	if not g.blocks[i].alive: return "peça %d já saiu" % i
	if g.frozen(i): return "peça %d congelada" % i
	if g.path(i, c).is_empty(): return "sem caminho peça %d" % i
	g.place(i, c)
	if int(m[3]) >= 0:
		if g.exit_gate(i, c) != int(m[3]): return "porta errada peça %d" % i
		g.shred(i)
	return ""
func mess(g: Logic, r: RandomNumberGenerator, times: int) -> void:
	for t in times:
		var i := r.randi() % g.blocks.size()
		if not g.blocks[i].alive or g.frozen(i): continue
		var p := Vector2(g.blocks[i].x, g.blocks[i].y)
		for k in 3: p = g.slide(i, p, p + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4)))
		g.place(i, Vector2i(p.round()))
