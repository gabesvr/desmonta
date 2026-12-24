extends Node
## Conta e save na nuvem (0.6.0): login, sincronização e presentes, pela API REST do Firebase.
## O save continua no aparelho; a nuvem é uma cópia que se junta a ele.
signal changed            # entrou, saiu ou sincronizou
signal gifted(items: Array)   # presentes novos: [{kind, id, msg}]
signal failed(e: String)  # o código copiado do Google não serviu
const ON := true
const REQUIRED := true    # sem conta não se joga; false = conta opcional
const FILE := "user://conta.cfg"
const PROJECT := "desmonta-jogo"
const KEY := "AIzaSyAn_DK0RYXGMRyP775Md1cLm-CJLvIsnTQ"   # chave web, pública: quem protege são as regras
const PAGE := "https://desmonta-jogo.web.app/"
const EVERY := 30.0
const RICH := 100000000   # o servidor não aceita mais moedas que isto
const KEPT := ["uid", "email", "verified", "synced", "gifts", "made", "news", "provider", "_refresh", "_base", "_pending"]
const PARTS := ["level", "stars", "coins", "boosters", "owned", "using"]
var on := ON
var file := FILE
var auth_url := "https://identitytoolkit.googleapis.com/v1/accounts:"
var token_url := "https://securetoken.googleapis.com/v1/token"
var db_url := "https://firestore.googleapis.com/v1/"
var uid := ""
var email := ""
var verified := false
var expired := false      # a sessão caiu: joga-se pelo aparelho e pede para entrar de novo
var synced := 0           # hora da última sincronização
var gifts := {}           # "tipo/id" -> true
var news := []            # presentes que a pessoa ainda não viu
var made := []            # fichas dos itens feitos para ela
var _cash := []           # moedas de presente à espera: [{kind, id, n, msg}]
var provider := ""        # password ou google.com
var skip := false         # sem internet: joga nesta sessão sem entrar
var _refresh := ""
var _token := ""
var _until := 0
var _base := {}           # último estado igual nos dois lados
var _pending := {}        # gravação sem resposta: {id, here, doc}
var _nonce := ""          # pedido de login pelo Google em aberto
var _busy := false
var _wait := EVERY
var _next := 0.0
var save: Node

func _ready() -> void:
	save = get_node_or_null("/root/Save")
	# testes e demonstrações nunca tocam na conta de verdade
	if get_tree().get_script() != null or (save and not save.persist): on = false
	if OS.is_debug_build() and "--emu" in OS.get_cmdline_user_args(): _emulator()
	set_process(on)
	if on: _load(); sync()

func _process(dt: float) -> void:
	if uid == "" or expired or _busy: return
	_next -= dt
	if _next > 0.0: return
	_next = _wait
	if snap() != _base or not _pending.is_empty(): sync()

func _notification(what: int) -> void:
	if not on: return
	if what == NOTIFICATION_APPLICATION_PAUSED and uid != "": sync()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _nonce != "":
		await get_tree().create_timer(0.3).timeout
		if DisplayServer.clipboard_has():
			var e := await paste()
			if not e in ["", "NO_CODE"]: failed.emit(e)

func _emulator() -> void:
	on = true; file = "user://conta_emu.cfg"; if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	auth_url = "http://127.0.0.1:9199/identitytoolkit.googleapis.com/v1/accounts:"; token_url = "http://127.0.0.1:9199/securetoken.googleapis.com/v1/token"; db_url = "http://127.0.0.1:8181/v1/"

## Falta entrar para jogar?
func gate() -> bool: return on and REQUIRED and uid == "" and not skip

## Tem internet?
func reach() -> bool: return (await _post(auth_url + "createAuthUri", {})).code != 0

## Login de poucos minutos, exigido para excluir a conta.
func recent() -> bool: return Time.get_unix_time_from_system() - float(claims(_token).get("auth_time", 0)) < 200.0

func cancel() -> void: _nonce = ""

# ---------- junção (sem rede) ----------

static func fresh() -> Dictionary:
	return {"level": 1, "stars": {}, "coins": 300, "boosters": {"freeze": 2, "hammer": 2, "magnet": 1}, "owned": {}, "using": {}}

## Junta o aparelho com a nuvem a partir do último estado igual. price: chave do item -> preço.
static func merge(base: Dictionary, here: Dictionary, there: Dictionary, price := func(_k): return 0) -> Dictionary:
	var out := {"level": maxi(here.level, there.level), "stars": there.stars.duplicate(), "owned": there.owned.duplicate(), "using": there.using.duplicate(), "boosters": {}}
	for n in here.stars: out.stars[n] = maxi(here.stars[n], out.stars.get(n, 0))
	var coins: int = there.coins + here.coins - base.coins
	for k in here.owned:
		if there.owned.has(k) and not base.owned.has(k): coins += price.call(k)   # comprado nos dois: devolve um
		out.owned[k] = true
	out.coins = clampi(coins, 0, RICH)
	for b in there.boosters.merged(here.boosters): out.boosters[b] = maxi(there.boosters.get(b, 0) + here.boosters.get(b, 0) - base.boosters.get(b, 0), 0)
	for k in here.using: if here.using[k] != base.using.get(k): out.using[k] = here.using[k]
	return out

static func price_of(key: String) -> int:
	var p := key.split("/")
	if p.size() != 2: return 0
	for i in load("res://scripts/shop.gd").ITEMS.get(p[0], []): if i.id == p[1]: return i.price
	return 0

## O save do aparelho sem os presentes, que têm lista própria.
func snap() -> Dictionary:
	var d := {}
	for k in PARTS: d[k] = save.get(k).duplicate(true) if save.get(k) is Dictionary else int(save.get(k))
	for g in gifts: if not _base.get("owned", {}).has(g): d.owned.erase(g)
	return d

func _apply(d: Dictionary) -> void:
	for k in PARTS: save.set(k, d[k].duplicate(true) if d[k] is Dictionary else d[k])
	for g in gifts: save.owned[g] = true
	save.store()

# ---------- entrar e sair ----------
# Todas devolvem "" se deu certo ou o código do erro (ver why).

func sign_up(mail: String, password: String) -> String:
	var e := await _enter("signUp", {"email": mail.strip_edges(), "password": password, "returnSecureToken": true})
	if e == "": await send_check()
	return e

func sign_in(mail: String, password: String) -> String:
	return await _enter("signInWithPassword", {"email": mail.strip_edges(), "password": password, "returnSecureToken": true})

## Abre a página de login do Google; a pessoa copia o código e volta ao jogo.
func google() -> void:
	_nonce = Crypto.new().generate_random_bytes(16).hex_encode()
	OS.shell_open(PAGE + "#" + _nonce)

## Lê o código copiado. Chamado sozinho ao voltar ao jogo e pelo botão Colar.
func paste() -> String:
	var t := DisplayServer.clipboard_get().strip_edges(); var head := "desmonta:" + _nonce + ":"
	if _nonce == "" or not t.begins_with(head): return "NO_CODE"
	DisplayServer.clipboard_set("")
	_nonce = ""
	return await google_token(t.trim_prefix(head))

func google_token(t: String) -> String:
	return await _enter("signInWithIdp", {"postBody": "id_token=" + t.uri_encode() + "&providerId=google.com", "requestUri": "http://localhost", "returnSecureToken": true})

func forgot(mail: String) -> String:
	return _err(await _post(auth_url + "sendOobCode", {"requestType": "PASSWORD_RESET", "email": mail.strip_edges()}))

func send_check() -> String:
	if verified: return ""
	var e := await _fresh_token()
	return e if e != "" else _err(await _post(auth_url + "sendOobCode", {"requestType": "VERIFY_EMAIL", "idToken": _token}))

## Só sai depois de guardar tudo; force sai mesmo perdendo o que não subiu.
func sign_out(force := false) -> String:
	var e := await sync()
	if e != "" and not force: return e
	_forget(); return ""

## Apaga a conta e os dados. Pede login de poucos minutos: sem isso devolve LOGIN_AGAIN antes de apagar.
func erase() -> String:
	while _busy: await get_tree().process_frame
	_busy = true
	var e := await _erase()
	_busy = false
	if e == "": _forget()
	return e

func _erase() -> String:
	var e := await _fresh_token()
	if e != "": return e
	if Time.get_unix_time_from_system() - float(claims(_token).get("auth_time", 0)) > 240.0: return "LOGIN_AGAIN"
	var w := []; var r := {}
	for part in ["items", "coins", "files"]:
		r = await _http(db_url + _docs() + "gifts/" + uid + "/" + part + "?pageSize=300&mask.fieldPaths=id", HTTPClient.METHOD_GET, null, true)
		if r.code != 200: return _err(r)
		for d in r.data.get("documents", []): w.append({"delete": d.name})
	for c in ["saves/", "accounts/"]: w.append({"delete": _docs() + c + uid})
	r = await _http(db_url + _docs().trim_suffix("/") + ":commit", HTTPClient.METHOD_POST, {"writes": w}, true)
	return _err(r) if r.code != 200 else _err(await _post(auth_url + "delete", {"idToken": _token}))

func _forget() -> void:
	uid = ""; email = ""; verified = false; expired = false; synced = 0; gifts = {}; made = []; Made.keep([]); _cash = []; news = []; provider = ""; _put = ""; _refresh = ""; _token = ""; _until = 0; _base = {}; _pending = {}
	_keep()
	for k in fresh(): save.set(k, fresh()[k])
	save.runs = {}; save.last = 0
	save.store(); save.store()   # duas vezes: a cópia .bak também deixa de ter o progresso
	changed.emit()

func _enter(what: String, body: Dictionary) -> String:
	while _busy: await get_tree().process_frame
	var r := await _post(auth_url + what, body)
	if r.code != 200: return _err(r)
	if not r.data.has("idToken"): return "NEED_PASSWORD"   # o e-mail já tem conta com senha
	if uid != "" and uid != r.data.localId: return "OTHER_ACCOUNT"   # sessão caiu: só a mesma conta continua este save
	if uid == "": _base = fresh()
	uid = r.data.localId; expired = false
	_session(r.data.idToken, r.data.refreshToken); _keep(); changed.emit()
	sync(); return ""

func _session(token: String, refresh: String) -> void:
	_token = token; _refresh = refresh
	var c := claims(token)
	email = c.get("email", ""); verified = c.get("email_verified", false); provider = c.get("firebase", {}).get("sign_in_provider", provider); _until = int(c.get("exp", 0))

static func claims(jwt: String) -> Dictionary:
	var p := jwt.split(".")
	if p.size() < 2: return {}
	var s := p[1].replace("-", "+").replace("_", "/")
	while s.length() % 4: s += "="
	var d = JSON.parse_string(Marshalls.base64_to_utf8(s))
	return d if d is Dictionary else {}

func _fresh_token(force := false) -> String:
	if uid == "": return "NO_ACCOUNT"
	if not force and _token != "" and Time.get_unix_time_from_system() < _until - 60: return ""
	var r := await _http(token_url + "?key=" + KEY, HTTPClient.METHOD_POST, {"grant_type": "refresh_token", "refresh_token": _refresh})
	if r.code == 200: _session(r.data.id_token, r.data.refresh_token); _keep(); return ""
	var e := _err(r)
	if e in ["TOKEN_EXPIRED", "USER_DISABLED", "USER_NOT_FOUND", "INVALID_REFRESH_TOKEN"]: expired = true; changed.emit()
	return e

# ---------- sincronizar ----------

func sync() -> String:
	if uid == "": return "NO_ACCOUNT"
	while _busy: await get_tree().process_frame
	_busy = true
	var e := await _sync()
	_busy = false
	_wait = EVERY if e == "" else minf(_wait * 2.0, 900.0); _next = _wait
	if e == "": synced = int(Time.get_unix_time_from_system()); _keep(); changed.emit()
	return e

func _sync() -> String:
	var e := await _fresh_token(not verified)   # sem confirmar: renova para saber se já confirmou
	if e != "": return e
	e = await _get_gifts()
	if e != "": return e
	for turn in 4:
		if turn > 0: e = await _get_gifts()   # outro aparelho pode ter recebido as moedas
		if e != "": return e
		var r := await _http(db_url + _docs() + "saves/" + uid, HTTPClient.METHOD_GET, null, true)
		if r.code != 200 and r.code != 404: return _err(r)
		var there := fresh(); var log := []; var when := {"exists": false}
		if r.code == 200: var d := from_fields(r.data.fields); log = d.log; there = _clean(d); when = {"updateTime": r.data.updateTime}
		if not _pending.is_empty():   # a última gravação pode ter chegado sem a resposta voltar
			if log.has(_pending.id): _landed()
			_pending = {}; _keep()
		var here := snap(); var doc := merge(_base, here, there, price_of)
		if _cash.is_empty() and doc == there and r.code == 200:
			_apply(doc); _base = doc; _keep(); return await _put_email()
		var id := Crypto.new().generate_random_bytes(8).hex_encode()
		# a gravação que soma as moedas apaga o presente: ou acontecem as duas coisas, ou nenhuma
		var drops := []
		for g in _cash: doc.coins = mini(doc.coins + g.n, RICH); drops.append({"delete": _docs() + "gifts/" + uid + "/coins/" + g.id, "currentDocument": {"exists": true}})
		_pending = {"id": id, "here": here, "doc": doc, "cash": _cash.duplicate()}; _keep()
		var f := doc.duplicate(); f.v = 1; f.log = (log + [id]).slice(-20)
		r = await _http(db_url + _docs().trim_suffix("/") + ":commit", HTTPClient.METHOD_POST, {"writes": [{"update": {"name": _docs() + "saves/" + uid, "fields": to_fields(f)}, "currentDocument": when}] + drops}, true)
		if r.code == 200: _landed(); _pending = {}; _keep(); return await _put_email()
		if not _err(r) in ["FAILED_PRECONDITION", "ALREADY_EXISTS", "ABORTED", "NOT_FOUND"]: return _err(r)
	return "BUSY"

## A nuvem recebeu _pending.doc: soma por cima o que se jogou durante o envio.
func _landed() -> void:
	var now := merge(_pending.here, snap(), _pending.doc, price_of)
	_base = _pending.doc; _apply(now)
	var got: Array = _pending.get("cash", []); _cash = []
	if not got.is_empty(): news.append_array(got); gifted.emit(got)

func _clean(d: Dictionary) -> Dictionary:
	var out := {}
	for k in PARTS: out[k] = d[k]
	out.stars = {}
	for n in d.stars: out.stars[int(n)] = d.stars[n]
	return out

func _get_gifts() -> String:
	var r := await _http(db_url + _docs() + "gifts/" + uid + "/items?pageSize=300", HTTPClient.METHOD_GET, null, true)
	if r.code != 200: return _err(r)
	var got := {}; var fresh_ones := []; var own := []
	for d in r.data.get("documents", []):
		var g := from_fields(d.fields); var k: String = g.kind + "/" + g.id
		if g.has("look"):   # feito para ela: só vale depois de baixar tudo
			for h in Made.missing(g):
				var f := await _http(db_url + _docs() + "gifts/" + uid + "/files/" + h, HTTPClient.METHOD_GET, null, true)
				if f.code == 0: return "OFFLINE"
				if f.code == 200: Made.store(h, Marshalls.base64_to_raw(f.data.fields.data.bytesValue))
			if not Made.add(g): continue
			own.append(g)
		got[k] = true
		if not gifts.has(k): fresh_ones.append(g)
	news = news.filter(func(g): return g.kind == "coins" or got.has(g.kind + "/" + g.id)) + fresh_ones
	if got != gifts: var clean := snap(); gifts = got; _apply(clean); _keep()
	if own != made: made = own; _keep()
	Made.keep(own.map(func(g): return g.kind + "/" + g.id))
	r = await _http(db_url + _docs() + "gifts/" + uid + "/coins?pageSize=100", HTTPClient.METHOD_GET, null, true)
	if r.code != 200: return _err(r)
	_cash = []
	for d in r.data.get("documents", []): var g := from_fields(d.fields); _cash.append({"kind": "coins", "id": d.name.get_file(), "n": int(g.n), "msg": g.get("msg", "")})
	if not fresh_ones.is_empty(): gifted.emit(fresh_ones)
	return ""

var _put := ""   # e-mail já registrado nesta sessão
func _put_email() -> String:
	if not verified or _put == uid + email: return ""
	var r := await _http(db_url + _docs() + "accounts/" + uid, HTTPClient.METHOD_PATCH, {"fields": to_fields({"email": email})}, true)
	if r.code == 200: _put = uid + email
	return _err(r)

# ---------- arquivo e rede ----------

func _keep() -> void:
	var c := ConfigFile.new()
	for k in KEPT: c.set_value("c", k, get(k))
	if c.save(file + ".tmp") == OK: DirAccess.rename_absolute(file + ".tmp", file)

func _load() -> void:
	var c := ConfigFile.new()
	if c.load(file) != OK: return
	for k in KEPT: set(k, c.get_value("c", k, get(k)))
	for g in made: Made.add(g)

func _docs() -> String: return "projects/" + PROJECT + "/databases/(default)/documents/"

func _post(url: String, body: Dictionary) -> Dictionary: return await _http(url + "?key=" + KEY, HTTPClient.METHOD_POST, body)

func _http(url: String, method: int, body = null, signed := false) -> Dictionary:
	var h := HTTPRequest.new(); h.timeout = 15.0; h.use_threads = true; add_child(h)
	var head := PackedStringArray(["Content-Type: application/json"])
	if signed: head.append("Authorization: Bearer " + _token)
	var out := {"code": 0, "data": {}}
	if h.request(url, head, method, "" if body == null else JSON.stringify(body)) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS:
			out.code = r[1]
			var j = JSON.parse_string(r[3].get_string_from_utf8())
			if j is Array and not j.is_empty(): j = j[0]
			if j is Dictionary: out.data = j
	h.queue_free()
	return out

## Código curto do erro; "" se deu certo.
static func _err(r: Dictionary) -> String:
	if r.code == 200: return ""
	if r.code == 0: return "OFFLINE"
	var e = r.data.get("error", {})
	if not e is Dictionary: return "HTTP_%d" % r.code
	var m: String = str(e.get("message", "")).get_slice(" ", 0)
	return m if m != "" and m == m.to_upper() else str(e.get("status", "HTTP_%d" % r.code))

## Texto para a pessoa.
static func why(e: String) -> String:
	match e:
		"": return ""
		"OFFLINE": return "Sem internet. Confira a conexão e tente de novo."
		"INVALID_LOGIN_CREDENTIALS", "INVALID_PASSWORD", "EMAIL_NOT_FOUND": return "E-mail ou senha não conferem."
		"EMAIL_EXISTS": return "Este e-mail já tem conta. Toque em Entrar."
		"INVALID_EMAIL", "MISSING_EMAIL": return "Confira o e-mail."
		"WEAK_PASSWORD", "MISSING_PASSWORD": return "A senha precisa de pelo menos 6 caracteres."
		"TOO_MANY_ATTEMPTS_TRY_LATER", "RESOURCE_EXHAUSTED", "QUOTA_EXCEEDED": return "Muitas tentativas. Espere um pouco e tente de novo."
		"USER_DISABLED": return "Esta conta está bloqueada."
		"NO_CODE": return "Copie o código na página e volte ao jogo."
		"LOGIN_AGAIN": return "Entre de novo para confirmar que é você."
		"NEED_PASSWORD": return "Este e-mail já tem conta com senha. Entre com a senha."
		"OTHER_ACCOUNT": return "Entre com a mesma conta de antes."
	return "Não deu certo agora. Tente de novo daqui a pouco."

static func to_fields(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d: out[str(k)] = _to(d[k])
	return out

static func _to(v) -> Dictionary:
	if v is bool: return {"booleanValue": v}
	if v is int or v is float: return {"integerValue": str(int(v))}
	if v is Dictionary: return {"mapValue": {"fields": to_fields(v)}}
	if v is Array: return {"arrayValue": {"values": v.map(func(x): return _to(x))}}
	return {"stringValue": str(v)}

static func from_fields(f: Dictionary) -> Dictionary:
	var out := {}
	for k in f: out[k] = _from(f[k])
	return out

static func _from(v: Dictionary):
	if v.has("integerValue"): return int(v.integerValue)
	if v.has("mapValue"): return from_fields(v.mapValue.get("fields", {}))
	if v.has("arrayValue"): return v.arrayValue.get("values", []).map(func(x): return _from(x))
	return v.values()[0]

## A pessoa já viu este presente.
func seen(g: Dictionary) -> void: news.erase(g); _keep()
