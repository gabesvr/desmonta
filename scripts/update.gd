extends Node
## Vê no GitHub se saiu versão nova. Sem internet, fica quieto.
signal found(info: Dictionary)   # {version, url, notes}
signal told(text: String)        # resposta para quem tocou em "Procurar atualização"
const API := "https://api.github.com/repos/gabesvr/desmonta/releases/latest"
const EVERY := 15 * 60.0         # segundos entre consultas; o GitHub aceita 60 por hora
const MAX_NOTES := 600           # letras das novidades
const FILES := {"Android": ".apk", "Windows": "-windows.zip", "Linux": "-linux.tar.gz"}
var path := "user://update.cfg"
var os := OS.get_name()
var current := str(ProjectSettings.get_setting("application/config/version", "0"))
var online := true
var delay := .7                  # deixa a tela inicial aparecer antes da janela
var today := ""                  # fixado só nos testes
var last := 0.0                  # quando foi a última consulta
var quiet := ""                  # dia em que a pessoa disse "Agora não"
var shown := ""                  # dia em que a janela já abriu nesta sessão
var info := {}                   # versão nova já encontrada
var main: Node3D
var home: Control                # a tela inicial que pediu o aviso
var http: HTTPRequest
var asked := false               # a consulta em curso foi pedida pelo botão

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--demo"): online = false
	var c := ConfigFile.new()
	if c.load(path) != OK: return
	last = _num(c.get_value("update", "last", 0)); quiet = str(c.get_value("update", "quiet", "")); info = read(str(c.get_value("update", "release", "")), current, os)

## Chamado sempre que a tela inicial abre; main tem _popup(), _close() e UI para montar a janela.
func check(m: Node3D) -> void:
	main = m; home = m.screen; _offer()
	var now := Time.get_unix_time_from_system()
	if not online or http or not due(last, now): return
	_fetch(now)

## Botão das Opções: consulta na hora, sem esperar o intervalo nem o dia seguinte de "Agora não".
func ask(m: Node3D) -> void:
	main = m; home = m.screen
	if _new():
		if _free(): _window()
		return
	asked = true; told.emit("Procurando...")
	if online and not http: _fetch(Time.get_unix_time_from_system())

## O que o botão diz ao abrir as Opções.
func label() -> String: return "Atualizar para a " + str(info.version) if _new() else "Procurar atualização"

func _new() -> bool: return not info.is_empty() and newer(info.version, current)

func _fetch(now: float) -> void:
	last = now; _store()
	http = HTTPRequest.new(); http.use_threads = true; http.timeout = 12; http.body_size_limit = 1 << 20; add_child(http); http.request_completed.connect(_got)
	if http.request(API, ["User-Agent: Desmonta/" + current, "Accept: application/vnd.github+json"]) != OK: _got(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())

func _got(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if http: http.queue_free(); http = null
	var me := asked; asked = false
	# sem internet a consulta nem saiu do aparelho: tenta de novo na próxima vez
	if result in [HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT]: last = 0; _store(); _tell(me, "Sem internet, tente de novo"); return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200: _tell(me, "Não deu, tente mais tarde"); return
	var txt := body.get_string_from_utf8(); var r := read(txt, current, os)
	if r.is_empty(): _tell(me, "Já é a mais nova" if latest(txt, current) else "Não deu, tente mais tarde"); return
	info = r; _store(txt); found.emit(info); told.emit(label())
	if not me: _offer()
	elif _free(): _window()

## Para quem pediu, a janela pode trocar a de Opções, mas nenhuma outra.
func _free() -> bool: return is_instance_valid(main) and is_instance_valid(home) and main.screen == home and not main.board and (not main.pop or main.pop.has_meta("options"))

func _tell(me: bool, text: String) -> void: if me: told.emit(text)

func _store(release := "") -> void:
	var c := ConfigFile.new(); c.load(path); c.set_value("update", "last", last); c.set_value("update", "quiet", quiet)
	if release != "": c.set_value("update", "release", release)
	c.save(path)

func _day() -> String: return today if today != "" else Time.get_date_string_from_system()

## Só na tela inicial que chamou, sem outra janela e no máximo uma vez por dia.
func _can() -> bool:
	return _new() and quiet != _day() and shown != _day() and is_instance_valid(main) and is_instance_valid(home) and main.screen == home and not main.pop and not main.board

func _offer() -> void:
	if not _can(): return
	await get_tree().create_timer(delay).timeout
	if _can(): _window()

func _window() -> void:
	shown = _day(); var url: String = info.url; var went := [false]
	var v: VBoxContainer = main._popup(); v.add_theme_constant_override("separation", 22)
	v.add_child(UI.label("Saiu a versão nova!", 72)); v.add_child(UI.label("Versão " + info.version, 38, Color("5b686b"), UI.body))
	if info.notes != "":
		var w := 692.0; var l := UI.label(info.notes, 36, Pal.INK, UI.body); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.add_theme_constant_override("line_spacing", 0); l.custom_minimum_size.x = w
		var h := UI.body.get_multiline_string_size(info.notes, HORIZONTAL_ALIGNMENT_LEFT, w, 36).y
		var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sc.custom_minimum_size = Vector2(w, minf(h + 4, 580)); sc.add_child(l); v.add_child(sc)
	if os == "Android":
		var t := UI.label("Abra o arquivo baixado e toque em Atualizar. Seu progresso continua.", 34, Color("5b686b"), UI.body); t.autowrap_mode = TextServer.AUTOWRAP_WORD; t.custom_minimum_size = Vector2(692, 100); v.add_child(t)
	# a janela continua aberta depois de Atualizar: se o download falhar, é só tocar de novo
	v.add_child(UI.button("Atualizar", Pal.RED, func(): went[0] = true; OS.shell_open(url), "", 58, Vector2(0, 150)))
	v.add_child(UI.button("Agora não", Pal.AQUA, main._close, "", 50, Vector2(0, 136)))
	# fechar pelo botão ou pelo voltar do Android sem atualizar: só avisa de novo amanhã
	main.pop.tree_exiting.connect(func(): if not went[0]: quiet = _day(); _store())

# ---------------- regras ----------------
static func due(before: float, now: float) -> bool: return before <= 0 or now < before or now - before >= EVERY

static func _num(x: Variant) -> float: return float(x) if x is float or x is int else 0.0

static func _re(p: String) -> RegEx: return RegEx.create_from_string(p)

## "v0.10.0" -> [0, 10, 0]; qualquer outro formato -> [].
static func parts(v: String) -> Array:
	if not _re("^v?\\d{1,9}(\\.\\d{1,9})*$").search(v): return []
	return Array(v.trim_prefix("v").split(".")).map(func(x): return int(x))

static func newer(a: String, b: String) -> bool:
	var x := parts(a); var y := parts(b)
	if x.is_empty() or y.is_empty(): return false
	while x.size() < y.size(): x.append(0)
	while y.size() < x.size(): y.append(0)
	return x > y

## Resposta do GitHub -> {version, url, notes}; {} se não for mais nova ou não servir para este sistema.
static func read(txt: String, mine: String, system: String) -> Dictionary:
	var j := JSON.new()
	if txt == "" or j.parse(txt) != OK or not j.data is Dictionary: return {}
	var tag: Variant = j.data.get("tag_name"); var files: Variant = j.data.get("assets"); var body: Variant = j.data.get("body")
	if not tag is String or not files is Array or not FILES.has(system) or not newer(tag, mine): return {}
	for f in files:
		if not f is Dictionary or f.get("state", "uploaded") != "uploaded": continue
		var url: Variant = f.get("browser_download_url")
		if url is String and url.ends_with(FILES[system]) and safe(url): return {"version": tag.trim_prefix("v"), "url": url, "notes": clean(body) if body is String else ""}
	return {}

## A resposta traz uma versão válida que não é mais nova que a instalada?
static func latest(txt: String, mine: String) -> bool:
	var j := JSON.new()
	if j.parse(txt) != OK or not j.data is Dictionary or not j.data.get("tag_name") is String: return false
	return not parts(j.data.tag_name).is_empty() and not newer(j.data.tag_name, mine)

## Só arquivos das releases deste repositório, sem ".." nem "%" que levem a outro lugar.
static func safe(url: String) -> bool:
	return not ".." in url and _re("^https://github\\.com/gabesvr/desmonta/releases/download/[A-Za-z0-9._+-]+/[A-Za-z0-9._+-]+$").search(url) != null

## Tira o markdown, para antes de "Como instalar" e corta o que passar do limite.
static func clean(md: String) -> String:
	var s := md.left(8000).replace("\r", "")
	for p in [["(?s)<!--.*?-->", ""], ["<[^>\\n]+>", ""], ["!\\[[^\\]]*\\]\\([^)]*\\)", ""], ["\\[([^\\]]+)\\]\\([^)]*\\)", "$1"], ["(?m)^[ \\t]*(-{3,}|\\*{3,}|`{3,}.*)\\s*$", ""], ["(?m)^ {0,3}(#{1,6}|>)\\s*", ""], ["(?m)^[ \\t]*[-*+]\\s+", "• "], ["\\*\\*|__|`", ""], ["\\*([^*\\n]+)\\*", "$1"]]: s = _re(p[0]).sub(s, p[1], true)
	var how := _re("(?im)^\\s*como instalar").search(s)
	if how: s = s.left(how.get_start())
	s = _re("\\n\\s*\\n+").sub(s, "\n\n", true).strip_edges()
	if s.length() > MAX_NOTES:
		s = s.left(MAX_NOTES); s = s.left(maxi(s.rfind(" "), s.rfind("\n"))) if " " in s or "\n" in s else s
		s = s.strip_edges() + "…"
	return s
