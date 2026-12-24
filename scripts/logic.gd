class_name Logic
extends RefCounted
## Regras do tabuleiro, sem nada visual (testável sozinho).
const D := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const EPS := 0.002
var w: int
var h: int
var inside: PackedByteArray
var occ: PackedInt32Array      # índice da peça ou -1
var blocks: Array = []         # {c, x, y, axis, ice, in, s, w, h, alive}
var gates: Array = []          # {side, line, a, len, c, lock}
var crate: PackedInt32Array    # caixote: a célula abre depois de N saídas (0 = sem caixote)
var mat: PackedInt32Array      # tapete: só a cor N passa (-1 = sem tapete)
var removed := 0
var alive := 0

func _init(l: Dictionary) -> void:
	w = int(l.w); h = int(l.h)
	inside.resize(w * h); occ.resize(w * h); occ.fill(-1)
	for y in h:
		for x in w: inside[y * w + x] = 1 if l.cells[y][x] == "." else 0
	for b in l.blocks:
		var n := {"c": int(b.c), "x": int(b.x), "y": int(b.y), "axis": int(b.axis), "ice": int(b.ice), "in": int(b.in), "in2": int(b.get("in2", -1)), "key": int(b.get("key", -1)), "s": [], "w": 1, "h": 1, "alive": true}
		for p in b.s:
			var v := Vector2i(int(p[0]), int(p[1])); n.s.append(v)
			n.w = maxi(n.w, v.x + 1); n.h = maxi(n.h, v.y + 1)
		blocks.append(n); alive += 1
	for g in l.gates:
		gates.append({"side": int(g.side), "line": int(g.line), "a": int(g.a), "len": int(g.len), "c": int(g.c), "lock": int(g.lock)})
	crate.resize(w * h); mat.resize(w * h); mat.fill(-1)
	for k in l.get("crates", []): crate[int(k[1]) * w + int(k[0])] = int(k[2])
	for k in l.get("mats", []): mat[int(k[1]) * w + int(k[0])] = int(k[2])
	for i in blocks.size(): _mark(i, i)

## Todas as fases. Em desenvolvimento, DESMONTA_NOVAS=1 junta também levels/novas/N.json (buracos repetem a fase 1).
static func all() -> Array:
	var ls: Array = JSON.parse_string(FileAccess.get_file_as_string("res://levels/levels.json"))
	if OS.is_debug_build() and OS.get_environment("DESMONTA_NOVAS") != "":
		for n in range(ls.size() + 1, 201):
			var p := "res://levels/novas/%d.json" % n
			ls.append(JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else ls[0])
	return ls

## Quantas camadas a peça ainda tem.
static func layers(b: Dictionary) -> int: return 1 + int(b.in >= 0) + int(b.in2 >= 0)

## Foto da partida, para continuar depois. key muda se a fase mudar numa atualização.
static func key(l: Dictionary) -> int:
	var a := [l.cells, l.blocks, l.gates]
	for k in ["crates", "mats"]: if l.has(k): a.append(l[k])
	return JSON.stringify(a).hash()

func snapshot() -> Array: return blocks.map(func(b): return [b.x, b.y, b.c, b.in, b.alive, b.in2])

func restore(s: Array) -> void:
	occ.fill(-1); alive = 0
	for i in blocks.size():
		var b: Dictionary = blocks[i]; b.x = s[i][0]; b.y = s[i][1]; b.c = s[i][2]; b.in = s[i][3]; b.alive = s[i][4]; b.in2 = s[i][5] if s[i].size() > 5 else -1
		if b.alive: _mark(i, i); alive += 1
	removed = blocks.size() - alive

func _mark(i: int, v: int) -> void:
	for p in blocks[i].s: occ[(blocks[i].y + p.y) * w + blocks[i].x + p.x] = v

func cell_free(x: int, y: int, i: int) -> bool:
	if x < 0 or y < 0 or x >= w or y >= h: return false
	var k := y * w + x
	return open_to(k, i) and (occ[k] == -1 or occ[k] == i)

## A célula aceita a peça i, sem contar as outras peças?
func open_to(k: int, i: int) -> bool: return inside[k] == 1 and crate[k] <= removed and (mat[k] < 0 or mat[k] == blocks[i].c)

func frozen(i: int) -> bool: return blocks[i].ice > removed or chained(i)
## Trancada: a peça com a chave ainda está no tabuleiro.
func chained(i: int) -> bool: return blocks[i].key >= 0 and blocks[blocks[i].key].alive
func locked(g: int) -> bool: return gates[g].lock > removed

## A peça i cabe na posição (contínua) p?
func fits(i: int, p: Vector2) -> bool:
	for c in blocks[i].s:
		var fx: float = p.x + c.x; var fy: float = p.y + c.y
		for y in range(floori(fy + EPS), ceili(fy - EPS) + 1):
			for x in range(floori(fx + EPS), ceili(fx - EPS) + 1):
				if not cell_free(x, y, i): return false
	return true

## Desliza de p em direção a target, contornando quinas com uma folga.
func slide(i: int, p: Vector2, target: Vector2) -> Vector2:
	var b: Dictionary = blocks[i]
	if b.axis == 1: target.y = p.y
	if b.axis == 2: target.x = p.x
	var d := target - p
	var n := ceili(maxf(absf(d.x), absf(d.y)) / 0.09)
	if n == 0: return p
	var st := d / n
	for k in n:
		p = _axis(i, p, 0, st.x, absf(d.x) >= absf(d.y))
		p = _axis(i, p, 1, st.y, absf(d.y) >= absf(d.x))
	return p

func _axis(i: int, p: Vector2, ax: int, s: float, main: bool) -> Vector2:
	if absf(s) < 0.00001: return p
	var q := p; q[ax] += s
	if fits(i, q): return q
	var edge := ceilf(p[ax] - EPS) if s > 0 else floorf(p[ax] + EPS)
	if absf(edge - p[ax]) <= absf(s) + EPS:
		q = p; q[ax] = edge
		if fits(i, q): p = q
	if main:   # desalinhada por pouco: encaixa sozinha no corredor
		var o := 1 - ax; var r := roundf(p[o])
		if absf(r - p[o]) > EPS and absf(r - p[o]) < 0.45:
			q = p; q[o] = r; q[ax] += s
			if fits(i, q):
				q = p; q[o] = move_toward(p[o], r, absf(s))
				if fits(i, q): p = q
	return p

func place(i: int, c: Vector2i) -> void:
	_mark(i, -1); blocks[i].x = c.x; blocks[i].y = c.y; _mark(i, i)

## Porta por onde a peça i sairia estando em c (-1 = nenhuma). dir filtra o lado.
func exit_gate(i: int, c: Vector2i, dir := -1, with_locked := false) -> int:
	var b: Dictionary = blocks[i]
	for k in gates.size():
		var g: Dictionary = gates[k]
		if g.c != b.c or (dir >= 0 and g.side != dir) or (locked(k) and not with_locked): continue
		var v: bool = g.side % 2 == 0
		if (b.axis == 1 and v) or (b.axis == 2 and not v): continue
		var lo := c.x if v else c.y
		if lo < g.a or lo + (b.w if v else b.h) > g.a + g.len: continue
		var lead: int = [c.y, c.x + b.w - 1, c.y + b.h - 1, c.x][g.side]
		if lead != g.line: continue
		var ok := true
		for s in b.s:
			var q: Vector2i = c + s
			while ok and (q.y if v else q.x) != g.line:
				q += D[g.side]
				if not cell_free(q.x, q.y, i): ok = false
			if not ok: break
		if ok: return k
	return -1

## Passou pela porta: tira uma camada. Devolve true se a peça acabou.
func shred(i: int) -> bool:
	var b: Dictionary = blocks[i]
	if b.in >= 0 and b.in != b.c:
		b.c = b.in; b.in = b.in2; b.in2 = -1
		return false
	kill(i)
	return true

func kill(i: int) -> void:
	_mark(i, -1); blocks[i].alive = false; alive -= 1; removed += 1

## Caminho (células) até goal, para o tutorial e os testes.
func path(i: int, goal: Vector2i) -> Array:
	var start := Vector2i(blocks[i].x, blocks[i].y); var prev := {start: start}; var q := [start]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if c == goal:
			var out := [c]
			while c != start: c = prev[c]; out.push_front(c)
			return out
		for k in 4:
			if (blocks[i].axis == 1 and k % 2 == 0) or (blocks[i].axis == 2 and k % 2 == 1): continue
			var n: Vector2i = c + D[k]
			if not prev.has(n) and fits(i, Vector2(n)): prev[n] = c; q.append(n)
	return []
