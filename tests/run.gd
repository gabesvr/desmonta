extends SceneTree
## godot --headless -s tests/run.gd [-- de até] — (131 a 180 = Desafio 1 a 50) joga a solução de todas as fases pelas regras reais,
## arrastando de forma contínua como um dedo.
func _init() -> void:
	var ls: Array = Logic.all() + Logic.all(true); var bad := 0
	var a := OS.get_cmdline_user_args(); var lo := int(a[0]) if a else 1; var hi := int(a[1]) if a.size() > 1 else lo if a else ls.size()
	for n in ls.size():
		if n + 1 < lo or n + 1 > hi: continue
		var g := Logic.new(ls[n]); var err := ""
		var half: int = ls[n].sol.size() / 2; var step := 0
		for m in ls[n].sol:
			# no meio da fase: guarda, passa pelo formato do arquivo e continua num tabuleiro novo
			if step == half:
				var c := ConfigFile.new(); c.set_value("p", "r", g.snapshot()); var d := ConfigFile.new(); d.parse(c.encode_to_text())
				var g2 := Logic.new(ls[n]); g2.restore(d.get_value("p", "r"))
				if g2.occ != g.occ or g2.removed != g.removed or g2.alive != g.alive or g2.snapshot() != g.snapshot(): err = "save diferente"; break
				g = g2
			step += 1
			var i := int(m[0]); var goal := Vector2i(int(m[1]), int(m[2]))
			if g.frozen(i): err = "peça %d congelada" % i; break
			var p := Vector2(g.blocks[i].x, g.blocks[i].y); var way := g.path(i, goal)
			if way.is_empty(): err = "sem caminho peça %d" % i; break
			for c in way: p = g.slide(i, p, Vector2(c))
			if p.distance_to(Vector2(goal)) > 0.01: err = "arraste parou em %s, meta %s" % [p, goal]; break
			g.place(i, goal)
			if int(m[3]) >= 0:
				if g.exit_gate(i, goal) < 0: err = "porta não abriu p/ peça %d" % i; break
				g.shred(i)
		if err == "" and g.alive != 0: err = "sobraram %d peças" % g.alive
		if err != "": bad += 1; print("FASE %d: %s" % [n + 1, err])
	# arrastar às cegas nunca pode sobrepor peças nem sair do tabuleiro
	var r := RandomNumberGenerator.new(); r.seed = 7
	for n in ls.size():
		if n + 1 < lo or n + 1 > hi: continue
		if n and ls.slice(0, n).any(func(o): return Logic.key(o) == Logic.key(ls[n])): bad += 1; print("FASE %d repetida" % (n + 1))
		var g := Logic.new(ls[n])
		for t in 150:
			var i := r.randi() % g.blocks.size(); var p := Vector2(g.blocks[i].x, g.blocks[i].y)
			for k in 3: p = g.slide(i, p, p + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4)))
			if not g.fits(i, p) or not g.fits(i, p.round()): bad += 1; print("FASE %d: posição inválida %s" % [n + 1, p]); break
			g.place(i, Vector2i(p.round()))
	print("%d fases, %d falhas" % [hi - lo + 1, bad]); quit(1 if bad else 0)
