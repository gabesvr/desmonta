extends SceneTree
## godot --headless -s tests/shop.gd — regras de compra da lojinha e leitura de saves antigos.
## Shop e Save são achados em tempo de execução: aqui os autoloads só existem depois do primeiro quadro.
var bad := 0
func ok(what: String, cond: bool) -> void:
	if not cond: bad += 1; print("FALHOU: " + what)

func _initialize() -> void:
	var save: Node = root.get_node("Save"); save.persist = false   # nunca mexe no save de verdade
	_run.call_deferred(save)

func _run(save: Node) -> void:
	var shop: GDScript = load("res://scripts/shop.gd")
	save.owned = {}; save.using = {}; shop.trying = {}
	# sem moedas
	save.coins = 399; ok("sem moedas não compra", not shop.buy("theme", "sakura")); ok("sem moedas não desconta", save.coins == 399 and save.owned.is_empty())
	ok("não comprado não pode ser usado", not shop.use("theme", "sakura") and shop.now("theme") == "classic")
	# compra
	save.coins = 1000; ok("compra", shop.buy("theme", "sakura")); ok("desconta o preço", save.coins == 600)
	ok("não compra de novo", not shop.buy("theme", "sakura") and save.coins == 600)
	ok("usa o comprado", shop.use("theme", "sakura") and shop.now("theme") == "sakura")
	ok("mesmo id em outra aba é outro item", not shop.owns("song", "lofi") and not shop.owns("fx", "candy"))
	ok("grátis já é da pessoa e não se compra", shop.owns("hat", "none") and not shop.buy("hat", "none") and save.coins == 600)
	ok("item que não existe", not shop.buy("theme", "nada") and not shop.use("theme", "nada") and not shop.owns("theme", "nada") and save.coins == 600)
	# prévia não dá posse
	shop.trying = {"theme": "space"}; ok("prévia aparece", shop.now("theme") == "space"); ok("prévia não dá posse", not shop.owns("theme", "space") and not shop.use("theme", "space"))
	shop.trying = {}; ok("sem prévia volta o que está em uso", shop.now("theme") == "sakura")
	# em uso sem ter (save mexido) volta ao padrão
	save.using = {"hat": "coroa"}; ok("em uso sem ter volta ao padrão", shop.now("hat") == "none")
	# exclusivo
	shop.ITEMS.hat.append({"id": "teste", "name": "Teste", "price": 0, "gift": true})
	var seen := func() -> bool: return shop.list("hat").any(func(i): return i.id == "teste")
	ok("exclusivo não aparece", not seen.call()); ok("exclusivo não se compra nem se usa", not shop.buy("hat", "teste") and not shop.use("hat", "teste"))
	save.owned["hat/teste"] = true; ok("exclusivo ganhado aparece e pode ser usado", seen.call() and shop.use("hat", "teste") and shop.now("hat") == "teste")
	shop.ITEMS.hat.pop_back()
	for k in shop.KINDS: ok("primeiro item de %s é grátis" % k, shop.ITEMS[k][0].price == 0)
	# saves, num arquivo à parte
	var path := "user://teste_loja.cfg"; var c := ConfigFile.new()
	var before := {"level": 12, "stars": {1: 3}, "coins": 77, "boosters": {"freeze": 1, "hammer": 0, "magnet": 4}}
	for q in before: c.set_value("p", q, before[q])
	c.save(path); var old: Node = load("res://scripts/save.gd").new(); old.path = path; old.read()
	ok("save antigo carrega", old.level == 12 and old.coins == 77 and old.stars == {1: 3} and old.boosters.magnet == 4); ok("save antigo sem compras", old.owned == {} and old.using == {})
	old.owned = {"fx/star": true}; old.using = {"fx": "star"}; old.store()
	var again: Node = load("res://scripts/save.gd").new(); again.path = path; again.read()
	ok("compras voltam do arquivo", again.owned == {"fx/star": true} and again.using == {"fx": "star"} and again.coins == 77)
	old.free(); again.free()
	for e in ["", ".bak", ".tmp"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	# o painel de presentes repete o catálogo
	var page := FileAccess.get_file_as_string("res://firebase/painel.html"); var from := page.find("const SHOP = "); page = page.substr(from, page.find("};", from) - from)
	for k in shop.KINDS:
		var part := page.substr(page.find(k + ": {")); part = part.left(part.find("}"))
		for i in shop.ITEMS[k]: if i.price > 0 and not ("%s: '%s'" % [i.id, i.name] in part or "'%s': '%s'" % [i.id, i.name] in part): bad += 1; print("FALHOU: painel sem %s/%s" % [k, i.id])
	print("lojinha: %d falhas" % bad); quit(1 if bad else 0)
