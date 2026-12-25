class_name Solver
extends RefCounted
## Acha os próximos arrastes até alguma peça sair, a partir do tabuleiro como ele está agora.
## Tirar uma peça nunca atrapalha as outras, então basta chegar à próxima saída.
## A solução gravada da fase serve de bússola: a busca prefere tabuleiros parecidos com os dela.
var lg: Logic
var sol: Array
var stop := false             # outra thread pode pedir para parar
var visited := 0
var goods: Array = []         # peça -> posição -> cabe no mapa vazio? (células ocupadas ou [])
var exits: Array = []         # peça -> posição -> [[porta, células que precisam estar livres]]
var cls: PackedInt32Array = []
var start: Array = []         # [posição, cor de dentro] de cada peça no começo da fase

## foto: Logic.snapshot() da partida. Usa um tabuleiro próprio para poder rodar fora da thread principal.
func _init(level: Dictionary, foto: Array) -> void:
	lg = Logic.new(level); start = lg.blocks.map(func(b): return [b.y * lg.w + b.x, Logic.layers(b)]); lg.restore(foto); sol = level.sol

## [[peça, x, y, porta ou -1], ...] terminando numa saída; [] se não achou dentro do limite.
func next_exit(cap := 6000) -> Array:
	var out := _search(cap, 2, 3)
	for t in [[12000, 0, 1], [40000, 1, 6], [150000, 1, 0]]:   # casos raros: reto para o objetivo; por fim todos os tabuleiros, do mais perto ao mais longe
		if out or stop: break
		out = _search(t[0], t[1], t[2])
	return out

func _search(cap: int, wc: int, wb: int) -> Array:
	_prepare()
	var n := lg.blocks.size(); var w := lg.w; var refs := _refs(); var last: int = refs.size() - 1
	var rnd := RandomNumberGenerator.new(); rnd.seed = 1; var z := {}
	var zob := func(k: int) -> int:
		if not z.has(k): z[k] = rnd.randi() << 31 ^ rnd.randi()
		return z[k]
	var s0 := PackedByteArray(); s0.resize(n); var h0 := 0
	for i in n:
		s0[i] = lg.blocks[i].y * w + lg.blocks[i].x if lg.blocks[i].alive else 255
		if s0[i] != 255: h0 += zob.call(cls[i] * 256 + s0[i])
	var st := [s0]; var par := [-1]; var mv := [[]]; var cost := [0]; var hs := [h0]; var seen := {h0: true}; var open := {0: [0]}; var low := 0; var top := 0
	visited = 0
	while low <= top:
		if not open.has(low) or open[low].is_empty(): low += 1; continue
		var k: int = open[low].pop_back(); visited += 1
		if stop or visited > cap: return []
		var s: PackedByteArray = st[k]; var occ := PackedByteArray(); occ.resize(w * lg.h)
		for i in n:
			if s[i] != 255: for c in goods[i][s[i]]: occ[c] = i + 1
		# quantas peças estão fora do lugar em relação a cada passo da solução gravada
		var off := PackedInt32Array(); off.resize(refs.size())
		if wb: for j in refs.size():
			for i in n: if s[i] != 255 and not refs[j].has(cls[i] * 256 + s[i]): off[j] += 1
		var spots := []
		for i in n:
			if s[i] == 255 or lg.frozen(i): spots.append([]); continue
			var way := _reach(i, s[i], occ); spots.append(way)
			for p in way:
				for e in exits[i][p]:
					if e[1].all(func(c): return occ[c] == 0 or occ[c] == i + 1):
						var out := [[i, p % w, p / w, e[0]]]
						while k > 0: out.push_front(mv[k]); k = par[k]
						return out
		for i in n:
			var ci := cls[i] * 256
			for q in range(1, spots[i].size()):
				var p: int = spots[i][q]; var hh: int = hs[k] - zob.call(ci + s[i]) + zob.call(ci + p)
				if seen.has(hh): continue
				seen[hh] = true; var best := 999
				if wb == 0: best = 0
				else: for j in refs.size(): best = mini(best, off[j] + int(refs[j].has(ci + s[i])) - int(refs[j].has(ci + p)) + last - j)
				var t := s.duplicate(); t[i] = p; var f: int = (cost[k] + 1) * wc + best * wb
				if not open.has(f): open[f] = []
				open[f].append(st.size()); low = mini(low, f); top = maxi(top, f)
				st.append(t); par.append(k); mv.append([i, p % w, p / w, -1]); cost.append(cost[k] + 1); hs.append(hh)
	return []

## Posições a que a peça chega num arraste só; a primeira é onde ela já está.
func _reach(i: int, from: int, occ: PackedByteArray) -> Array:
	var out := [from]; var been := {from: true}; var k := 0; var ax: int = lg.blocks[i].axis; var g: Array = goods[i]; var w := lg.w; var me := i + 1
	while k < out.size():
		var p: int = out[k]; k += 1
		for d in 4:
			if (ax == 1 and d % 2 == 0) or (ax == 2 and d % 2 == 1): continue
			if (d == 1 and p % w == w - 1) or (d == 3 and p % w == 0): continue
			var q: int = p + [-w, 1, w, -1][d]
			if q < 0 or q >= g.size() or been.has(q) or g[q].is_empty(): continue
			var ok := true
			for c in g[q]: if occ[c] != 0 and occ[c] != me: ok = false; break
			if ok: been[q] = true; out.append(q)
	return out

func _prepare() -> void:
	var names := {}; goods = []; exits = []; cls = []
	for i in lg.blocks.size():
		var b: Dictionary = lg.blocks[i]; var gd := []; var ex := []
		# peças iguais são intercambiáveis: trocar uma pela outra não é um tabuleiro novo
		var nm := str([b.s, b.c, b.in, b.in2, b.axis, lg.frozen(i), maxi(0, b.ice - lg.removed)]); if not names.has(nm): names[nm] = names.size()
		cls.append(names[nm])
		for p in lg.w * lg.h:
			var at := Vector2i(p % lg.w, p / lg.w); var cells := []
			for s in b.s:
				var c: Vector2i = at + s
				if c.x >= lg.w or c.y >= lg.h or not lg.open_to(c.y * lg.w + c.x, i): cells = []; break
				cells.append(c.y * lg.w + c.x)
			gd.append(cells); ex.append(_exits(i, at) if cells else [])
		goods.append(gd); exits.append(ex)

## Portas por onde a peça sairia estando em at, com as células do caminho (mesmas regras de Logic.exit_gate).
func _exits(i: int, at: Vector2i) -> Array:
	var out := []; var b: Dictionary = lg.blocks[i]
	for k in lg.gates.size():
		var g: Dictionary = lg.gates[k]; var v: bool = g.side % 2 == 0
		if g.c != b.c or lg.locked(k) or (b.axis == 1 and v) or (b.axis == 2 and not v): continue
		var lo := at.x if v else at.y
		if lo < g.a or lo + (b.w if v else b.h) > g.a + g.len or [at.y, at.x + b.w - 1, at.y + b.h - 1, at.x][g.side] != g.line: continue
		var need := []; var ok := true
		for s in b.s:
			var q: Vector2i = at + s
			while ok and (q.y if v else q.x) != g.line:
				q += Logic.D[g.side]
				if q.x < 0 or q.y < 0 or q.x >= lg.w or q.y >= lg.h or not lg.open_to(q.y * lg.w + q.x, i): ok = false
				else: need.append(q.y * lg.w + q.x)
		if ok: out.append([k, need])
	return out

## Tabuleiros da solução gravada, do começo até a próxima saída que ainda não aconteceu.
func _refs() -> Array:
	var pos := []; var layer := []; var out := []
	for l in lg.blocks.size(): pos.append(0); layer.append(0)
	# camadas que já saíram de cada peça na partida
	var done := lg.blocks.map(func(b): return 9 if not b.alive else 0)
	for i in lg.blocks.size():
		pos[i] = start[i][0]; if lg.blocks[i].alive: done[i] = start[i][1] - Logic.layers(lg.blocks[i])
	var shot := func():
		var d := {}
		for i in pos.size(): if lg.blocks[i].alive: d[cls[i] * 256 + pos[i]] = true
		out.append(d)
	shot.call()
	for m in sol:
		var i := int(m[0]); pos[i] = int(m[2]) * lg.w + int(m[1])
		if lg.blocks[i].alive: shot.call()
		if int(m[3]) < 0: continue
		layer[i] += 1
		if layer[i] > done[i]: break
	return out
