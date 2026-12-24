extends SceneTree
## godot --headless -s tests/cloud.gd — junção do save do aparelho com o da conta, sem rede.
## firebase/testar.sh — o mesmo e mais login, sincronização, presentes e regras, contra o emulador.
const AUTH := "http://127.0.0.1:9199/"
const DB := "http://127.0.0.1:8181/v1/"
const DOCS := "projects/desmonta-jogo/databases/(default)/documents/"
var bad := 0
var C: GDScript
func ok(what: String, cond: bool) -> void:
	if not cond: bad += 1; print("FALHOU: " + what)

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	C = load("res://scripts/cloud.gd")
	_merge()
	if "--emu" in OS.get_cmdline_user_args(): await _emu()
	print("conta: %d falhas" % bad); quit(1 if bad else 0)

func _save(d := {}) -> Dictionary: return C.fresh().merged(d, true)

func _merge() -> void:
	var price := func(_k): return 400
	var m: Dictionary = C.merge(_save(), _save({"coins": 350}), _save({"coins": 200}))
	ok("moedas: ganhou 50 aqui, gastou 100 lá", m.coins == 250)
	m = C.merge(_save(), _save({"level": 5, "stars": {1: 3, 2: 1}}), _save({"level": 3, "stars": {1: 2, 2: 2, 3: 1}}))
	ok("fase e estrelas: o maior", m.level == 5 and m.stars == {1: 3, 2: 2, 3: 1})
	m = C.merge(_save(), _save({"owned": {"theme/sakura": true}}), _save({"owned": {"hat/laco": true}}))
	ok("itens: os dois lados", m.owned == {"theme/sakura": true, "hat/laco": true})
	m = C.merge(_save({"coins": 1000}), _save({"coins": 600, "owned": {"theme/sakura": true}}), _save({"coins": 600, "owned": {"theme/sakura": true}}), price)
	ok("comprado nos dois devolve um preço", m.coins == 600)
	var b := _save({"coins": 600, "owned": {"theme/sakura": true}})
	ok("comprado antes não devolve", C.merge(b, b, b, price) == b)
	ok("nunca abaixo de zero", C.merge(_save(), _save({"coins": 0}), _save({"coins": 100})).coins == 0)
	m = C.merge(_save(), _save({"boosters": {"freeze": 1, "hammer": 2, "magnet": 1}}), _save({"boosters": {"freeze": 5, "hammer": 0, "magnet": 1}}))
	ok("ajudas somam o que mudou", m.boosters == {"freeze": 4, "hammer": 0, "magnet": 1})
	m = C.merge(_save({"using": {"hat": "laco", "fx": "star"}}), _save({"using": {"hat": "bone", "fx": "star"}}), _save({"using": {"hat": "laco", "fx": "candy"}}))
	ok("em uso: vale quem mudou", m.using == {"hat": "bone", "fx": "candy"})
	var here := _save({"stars": {1: 3}}); var there := _save(); C.merge(_save(), here, there)
	ok("juntar não mexe nas entradas", here == _save({"stars": {1: 3}}) and there == _save())
	var d := {"n": 3, "s": "olá", "b": true, "m": {"1": 2}, "e": {}, "l": ["a"], "v": []}
	ok("ida e volta do formato", C.from_fields(JSON.parse_string(JSON.stringify(C.to_fields(d)))) == d)
	ok("preço do catálogo", C.price_of("theme/sakura") == 400 and C.price_of("theme/nada") == 0 and C.price_of("x") == 0)

func _device(name: String) -> Node:
	var c: Node = load("res://tests/cloud_lossy.gd").new(); root.add_child(c)
	c.save = load("res://scripts/save.gd").new(); c.save.persist = false
	c.file = "user://teste_conta_%s.cfg" % name
	c.auth_url = AUTH + "identitytoolkit.googleapis.com/v1/accounts:"; c.token_url = AUTH + "securetoken.googleapis.com/v1/token"; c.db_url = DB
	return c

func _idle(c: Node) -> void:
	await process_frame
	while c._busy: await process_frame

func _emu() -> void:
	var h: Node = _device("dono"); h._token = "owner"   # só o emulador aceita: passa por cima das regras
	var a := _device("a"); var b := _device("b"); var mail := "ana%d@example.com" % Time.get_ticks_usec()
	# conta nova leva o progresso que já existia
	a.save.level = 7; a.save.stars = {1: 3, 6: 2}; a.save.coins = 420
	ok("senha curta", await a.sign_up(mail, "123") == "WEAK_PASSWORD")
	ok("cria conta", await a.sign_up(mail, "segredo1") == ""); await _idle(a)
	ok("e-mail repetido", await b.sign_up(mail, "segredo2") == "EMAIL_EXISTS")
	ok("senha errada", await b.sign_in(mail, "errada99") in ["INVALID_PASSWORD", "INVALID_LOGIN_CREDENTIALS"])
	ok("entra em outro aparelho", await b.sign_in(mail, "segredo1") == ""); await _idle(b)
	ok("progresso chega", b.save.level == 7 and b.save.stars == {1: 3, 6: 2} and b.save.coins == 420)
	# dois aparelhos gastando e ganhando
	a.save.coins += 50; b.save.coins -= 100; b.save.owned["hat/laco"] = true
	ok("a sobe", await a.sync() == ""); ok("b junta", await b.sync() == ""); ok("a recebe", await a.sync() == "")
	ok("moedas certas nos dois", a.save.coins == 370 and b.save.coins == 370 and a.save.owned.has("hat/laco"))
	# resposta perdida depois de gravar, e outro aparelho grava no meio
	a.save.coins += 10; a.lose = true
	ok("resposta perdida vira sem internet", await a.sync() == "OFFLINE")
	b.save.coins += 1; ok("b grava no meio", await b.sync() == "")
	a.save.coins += 5; ok("a tenta de novo", await a.sync() == ""); await b.sync()
	ok("não soma duas vezes", a.save.coins == 386 and b.save.coins == 386)
	# outro aparelho grava entre a leitura e a gravação
	a.save.coins += 3; a.between = func(): b.save.coins += 4; await b.sync()
	ok("gravação concorrente", await a.sync() == ""); ok("nada se perde na concorrência", a.save.coins == 393)
	# joga durante o envio
	a.save.coins += 1; a.between = func(): a.save.coins += 20
	await a.sync(); ok("ganho durante o envio fica", a.save.coins == 414); await a.sync(); await b.sync(); ok("e sobe depois", b.save.coins == 414)
	# sem internet
	var url: String = a.db_url; a.db_url = "http://127.0.0.1:1/"; a.save.coins += 6
	ok("sem internet avisa", await a.sync() == "OFFLINE"); ok("sem internet não sai", await a.sign_out() == "OFFLINE" and a.uid != "" and a.save.coins == 420)
	a.db_url = url; ok("volta a internet", await a.sync() == "" and a._base.coins == 420)
	# fechar e abrir o jogo
	var again := _device("a"); again._load(); again.save.level = 7; again.save.coins = 420; again.save.stars = {1: 3, 6: 2}; again.save.owned = {"hat/laco": true}; again._token = ""
	ok("sessão volta do arquivo", again.uid == a.uid and await again.sync() == "" and again.save.coins == 420)
	# e-mail confirmado
	ok("e-mail não confirmado não registra", (await h._http(DB + DOCS + "accounts/" + a.uid, HTTPClient.METHOD_GET, null, true)).code == 404)
	var codes: Dictionary = (await h._http(AUTH + "emulator/v1/projects/desmonta-jogo/oobCodes", HTTPClient.METHOD_GET)).data
	for o in codes.oobCodes: if o.email == mail: await h._http(o.oobLink, HTTPClient.METHOD_GET)
	ok("confirma", await a.sync() == "" and a.verified)
	ok("e-mail registrado", (await h._http(DB + DOCS + "accounts/" + a.uid, HTTPClient.METHOD_GET, null, true)).data.get("fields", {}).get("email", {}).get("stringValue") == mail)
	# regras: outra pessoa
	var eve := _device("eve"); await eve.google_token(JSON.stringify({"sub": "eve%d" % Time.get_ticks_usec(), "email": "eve%d@example.com" % Time.get_ticks_usec(), "email_verified": true})); await _idle(eve)
	ok("entra com Google", eve.uid != "" and eve.verified)
	var gift := {"fields": C.to_fields({"kind": "theme", "id": "space", "msg": "Para você"})}; gift.fields.at = {"timestampValue": "2026-12-24T00:00:00Z"}
	var tries := {"ler save alheio": ["saves/" + a.uid, HTTPClient.METHOD_GET, null], "gravar save alheio": ["saves/" + a.uid, HTTPClient.METHOD_PATCH, {"fields": C.to_fields({"v": 1})}], "apagar save alheio": ["saves/" + a.uid, HTTPClient.METHOD_DELETE, null],
		"listar saves": ["saves", HTTPClient.METHOD_GET, null], "listar contas": ["accounts", HTTPClient.METHOD_GET, null], "ler conta alheia": ["accounts/" + a.uid, HTTPClient.METHOD_GET, null],
		"usar e-mail alheio": ["accounts/" + eve.uid, HTTPClient.METHOD_PATCH, {"fields": C.to_fields({"email": mail})}], "ler presentes alheios": ["gifts/" + a.uid + "/items", HTTPClient.METHOD_GET, null],
		"dar presente a si": ["gifts/" + eve.uid + "/items/theme_space", HTTPClient.METHOD_PATCH, gift], "virar admin": ["admins/" + eve.uid, HTTPClient.METHOD_PATCH, {"fields": {}}], "ler admins": ["admins/" + eve.uid, HTTPClient.METHOD_GET, null],
		"save com campo a mais": ["saves/" + eve.uid, HTTPClient.METHOD_PATCH, {"fields": C.to_fields(_save({"v": 1, "log": [], "x": 1}))}], "save com moedas negativas": ["saves/" + eve.uid, HTTPClient.METHOD_PATCH, {"fields": C.to_fields(_save({"v": 1, "log": [], "coins": -1}))}],
		"coleção inventada": ["outra/x", HTTPClient.METHOD_PATCH, {"fields": {}}]}
	for t in tries: ok("regra: " + t, (await eve._http(DB + DOCS + tries[t][0], tries[t][1], tries[t][2], true)).code == 403)
	ok("regra: sem login", (await eve._http(DB + DOCS + "saves/" + a.uid, HTTPClient.METHOD_GET)).code == 403)
	# presentes, pelo script de verdade
	var boss := "admin%d@example.com" % Time.get_ticks_usec(); var adm := _device("adm"); await adm.sign_up(boss, "senha-de-teste-123"); await _idle(adm)
	var sh := func(args: String) -> String:   # por arquivo: OS.execute passa a linha por um shell, que trocaria os $
		var p := OS.get_user_data_dir() + "/teste_presente.sh"; var w := FileAccess.open(p, FileAccess.WRITE); var out := []
		w.store_string("printf '%s\\n' " + boss + " senha-de-teste-123 | DESMONTA_AUTH=" + a.auth_url + " DESMONTA_DB=" + DB + " bash firebase/presente.sh " + args + "\n"); w.close()
		OS.execute("bash", [p], out, true); DirAccess.remove_absolute(p); return out[0]
	ok("sem ser admin não envia", "Recusado" in sh.call(mail + " theme/space oi"))
	await h._http(DB + DOCS + "admins/" + adm.uid, HTTPClient.METHOD_PATCH, {"fields": {}}, true)
	ok("admin envia", "Presente enviado" in sh.call(mail.to_upper() + " theme/space 'Feito para \"você\"'"))
	ok("item que não existe", "não existe" in sh.call(mail + " theme/laco oi")); ok("e-mail sem conta", "Nenhuma conta" in sh.call("ninguem@example.com theme/space oi"))
	ok("lista", "theme/space" in sh.call("--listar " + mail))
	var seen := []; a.gifted.connect(func(g): seen.append_array(g)); await a.sync()
	ok("presente chega", a.save.owned.has("theme/space") and seen.size() == 1 and seen[0].msg == "Feito para \"você\"")
	await a.sync(); ok("avisa uma vez só", seen.size() == 1); ok("presente não vira item do save", not a._base.owned.has("theme/space"))
	sh.call("--remover " + mail + " theme/space"); await a.sync(); ok("presente retirado", not a.save.owned.has("theme/space") and a.save.owned.has("hat/laco"))
	# item feito para uma pessoa: a ficha e o arquivo vêm da conta
	var boss_put := func(path: String, f: Dictionary) -> int: return (await adm._http(DB + DOCS + "gifts/" + a.uid + "/" + path, HTTPClient.METHOD_PATCH, {"fields": f}, true)).code
	await adm.sync()
	var pic := FileAccess.get_file_as_bytes("res://assets/icons/coin.png"); var hc := HashingContext.new(); hc.start(HashingContext.HASH_SHA256); hc.update(pic); var sha := hc.finish().hex_encode()
	var card: Dictionary = C.to_fields({"kind": "hat", "id": "so_dela", "msg": "oi", "name": "Só dela", "look": "{}", "files": ["img:" + sha]}); card.at = {"timestampValue": "2026-12-24T00:00:00Z"}
	Made.folder = "user://teste_presentes/"; Made.keep([]); seen.clear()   # sobra de uma rodada interrompida
	ok("ficha sobe", await boss_put.call("items/hat_so_dela", card) == 200)
	ok("sem o arquivo, espera", await a.sync() == "" and seen.is_empty() and not a.save.owned.has("hat/so_dela"))
	ok("arquivo sobe", await boss_put.call("files/" + sha, {"data": {"bytesValue": Marshalls.raw_to_base64(pic)}}) == 200)
	ok("regra: outra pessoa não vê o arquivo", (await eve._http(DB + DOCS + "gifts/" + a.uid + "/files/" + sha, HTTPClient.METHOD_GET, null, true)).code == 403)
	a.save.coins += 2; ok("item chega", await a.sync() == "" and seen.size() == 1 and a.save.owned.has("hat/so_dela") and a.save.coins == 422)
	ok("item entra no catálogo dela", load("res://scripts/shop.gd").item("hat", "so_dela").name == "Só dela" and Made.image("hat", "so_dela") != null)
	var back := _device("a"); Made.items = {}; back._load(); ok("continua ao reabrir sem internet", Made.has("hat", "so_dela")); back.free()
	ok("arquivo trocado não entra", not Made.store(sha, "outra coisa".to_utf8_buffer()))
	await adm._http(DB + DOCS + "gifts/" + a.uid + "/items/hat_so_dela", HTTPClient.METHOD_DELETE, null, true); await a.sync()
	ok("item retirado", not Made.has("hat", "so_dela") and not a.save.owned.has("hat/so_dela") and DirAccess.get_files_at(Made.folder).is_empty())
	# moedas de presente
	var cash := func(id: String, n: int) -> int: return await boss_put.call("coins/" + id, {"n": {"integerValue": str(n)}, "msg": {"stringValue": "para você"}, "at": {"timestampValue": "2026-12-24T00:00:00Z"}})
	var mine := {"fields": {"n": {"integerValue": "5"}, "at": {"timestampValue": "2026-12-24T00:00:00Z"}}}
	ok("regra: moedas para si", (await eve._http(DB + DOCS + "gifts/" + eve.uid + "/coins/x", HTTPClient.METHOD_PATCH, mine, true)).code == 403)
	ok("regra: moedas negativas", await cash.call("neg", -5) == 403)
	seen.clear(); await b.sync(); ok("moedas sobem", await cash.call("um", 1000) == 200); a.lose = true
	ok("moedas com a resposta perdida", await a.sync() == "OFFLINE"); ok("chegam uma vez", await a.sync() == "" and a.save.coins == 1422 and seen.size() == 1 and seen[0].n == 1000)
	await a.sync(); await b.sync(); ok("e não repetem no outro aparelho", a.save.coins == 1422 and b.save.coins == 1422)
	await cash.call("dois", 500); a.between = func(): await b.sync()
	ok("dois aparelhos ao mesmo tempo", await a.sync() == "" and a.save.coins == 1922 and b.save.coins == 1922)
	await cash.call("tres", 100000000); await a.sync(); ok("não passa do teto", a.save.coins == C.RICH); a.save.coins = 420; await a.sync(); await b.sync()
	ok("admin vê o progresso", (await adm._http(DB + DOCS + "saves/" + a.uid, HTTPClient.METHOD_GET, null, true)).code == 200); ok("mas não grava", (await adm._http(DB + DOCS + "saves/" + a.uid, HTTPClient.METHOD_PATCH, {"fields": C.to_fields(_save({"v": 1, "log": []}))}, true)).code == 403)
	# sair
	ok("sai", await a.sign_out() == "" and a.uid == "" and a.save.coins == 300 and a.save.level == 1)
	ok("volta e recupera", await a.sign_in(mail, "segredo1") == ""); await _idle(a); ok("sem somar de novo", a.save.coins == 420 and a.save.level == 7)
	# excluir
	var id: String = a.uid; sh.call(mail + " theme/space oi"); await boss_put.call("files/" + sha, {"data": {"bytesValue": "AAAA"}}); await cash.call("fim", 5)
	ok("exclui", await a.erase() == "" and a.uid == "" and a.save.level == 1)
	for p in ["saves/" + id, "accounts/" + id, "gifts/" + id + "/items/theme_space", "gifts/" + id + "/files/" + sha, "gifts/" + id + "/coins/fim"]: ok("apagado: " + p.get_slice("/", 0), (await h._http(DB + DOCS + p, HTTPClient.METHOD_GET, null, true)).code == 404)
	ok("conta não existe mais", await a.sign_in(mail, "segredo1") != "")
	b._token = ""; ok("outro aparelho percebe", await b.sync() != "" and b.expired and b.save.level == 7)
	for n in ["a", "b", "eve", "adm", "dono"]: if FileAccess.file_exists("user://teste_conta_%s.cfg" % n): DirAccess.remove_absolute("user://teste_conta_%s.cfg" % n)
	await create_timer(0.1).timeout
	for c in root.get_children(): if c.get_script() and c.get_script().resource_path == "res://tests/cloud_lossy.gd": c.save.free(); c.queue_free()
