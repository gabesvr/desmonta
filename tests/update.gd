extends SceneTree
## godot --headless -s tests/update.gd — aviso de versão nova com respostas de exemplo, sem usar a rede.
const BASE := "https://github.com/gabesvr/desmonta/releases/download/v0.5.0/"
var bad := 0
var total := 0
func ok(what: String, cond: bool) -> void:
	total += 1
	if not cond: bad += 1; print("FALHOU: " + what)

func release(tag: Variant, names: Array, base := BASE, body: Variant = "- **Novo**") -> String:
	return JSON.stringify({"tag_name": tag, "body": body, "assets": names.map(func(x): return {"name": x, "state": "uploaded", "browser_download_url": base + x})})

## Imita o que o aviso usa de main.gd.
class FakeMain extends Node3D:
	var screen: Control
	var pop: Control
	var board = null
	var opened := 0
	func _popup() -> VBoxContainer:
		opened += 1; pop = Control.new(); add_child(pop); var v := VBoxContainer.new(); pop.add_child(v); return v
	func _close() -> void:
		if pop: pop.queue_free(); pop = null
	func home() -> void:
		if screen: screen.queue_free()
		screen = Control.new(); add_child(screen)

func _initialize() -> void:
	await process_frame   # os autoloads só existem depois do primeiro quadro
	var S = load("res://scripts/update.gd"); load("res://scripts/ui.gd").init()
	var all := ["Desmonta-0.5.0-linux.tar.gz", "Desmonta-0.5.0-windows.zip", "Desmonta-0.5.0.apk"]
	# comparação de versões
	for c in [["v0.5.0", "0.4.0", true], ["v0.4.0", "0.4.0", false], ["v0.3.9", "0.4.0", false], ["v0.10.0", "0.9.0", true], ["v0.9.0", "0.10.0", false], ["1.0", "0.99.99", true], ["v0.4", "0.4.0", false], ["v0.4.0.1", "0.4.0", true], ["v0.5.0-beta", "0.4.0", false], ["", "0.4.0", false], ["abc", "0.4.0", false]]:
		ok("%s mais nova que %s = %s" % c, S.newer(c[0], c[1]) == c[2])
	# leitura da resposta e arquivo de cada sistema
	var r := release("v0.5.0", all)
	for c in [["Android", all[2]], ["Windows", all[1]], ["Linux", all[0]]]: ok("arquivo de " + c[0], S.read(r, "0.4.0", c[0]).get("url", "") == BASE + c[1])
	ok("versão sem o v", S.read(r, "0.4.0", "Android").get("version", "") == "0.5.0")
	ok("versão igual", S.read(r, "0.5.0", "Android").is_empty()); ok("versão menor", S.read(r, "0.6.0", "Android").is_empty())
	ok("sistema sem arquivo", S.read(r, "0.4.0", "macOS").is_empty())
	ok("release sem APK", S.read(release("v0.5.0", all.slice(0, 2)), "0.4.0", "Android").is_empty())
	for t in ["", "{\"tag_name\": \"v0.5", "[]", "null", "42", "<html></html>", "{}", "{\"message\": \"API rate limit exceeded\"}", release(5, all), release(null, all), "{\"tag_name\":\"v0.5.0\",\"assets\":null}", "{\"tag_name\":\"v0.5.0\",\"assets\":[1,null,{\"name\":3},{\"name\":\"a.apk\",\"browser_download_url\":null}]}"]:
		ok("resposta inválida: " + t.left(60), S.read(t, "0.4.0", "Android").is_empty())
	ok("release sem texto", S.read(release("v0.5.0", all, BASE, null), "0.4.0", "Android").get("notes", "x") == "")
	# só vale link do próprio repositório
	for b in ["https://exemplo.com/gabesvr/desmonta/releases/download/v0.5.0/", "http://github.com/gabesvr/desmonta/releases/download/v0.5.0/", "https://github.com.exemplo.com/gabesvr/desmonta/releases/download/v0.5.0/", "https://github.com/outro/desmonta/releases/download/v0.5.0/",
		"https://github.com/gabesvr/desmonta/releases/download/../../../../outro/x/", "https://github.com/gabesvr/desmonta/releases/download/%2e%2e/", "javascript:alert(1)//"]:
		ok("link recusado: " + b, S.read(release("v0.5.0", all, b), "0.4.0", "Android").is_empty())
	# novidades sem markdown e curtas
	var md := "## Novidades\r\n\r\n\r\nAgora **tem** *loja* e `temas`.\n\n- **Efeitos**: [veja](https://x.y/z)\n* Item_com_traço\n![foto](a.png)\n<!-- oculto -->\n---\n\n**Como instalar**\n- baixe o `.apk`"
	ok("markdown limpo: " + S.clean(md), S.clean(md) == "Novidades\n\nAgora tem loja e temas.\n\n• Efeitos: veja\n• Item_com_traço")
	var long: String = S.clean("palavra ".repeat(900)); ok("texto cortado", long.length() <= S.MAX_NOTES + 1 and long.ends_with("palavra…"))
	# intervalo de 15 minutos
	var now := 2000000000.0
	ok("primeira consulta", S.due(0, now)); ok("14 min ainda não", not S.due(now - 840, now)); ok("15 min consulta", S.due(now - 900, now)); ok("relógio atrasado não trava", S.due(now + 90000, now))
	# janela: tela inicial, "Agora não" e dia seguinte
	var path := "user://update_test.cfg"; DirAccess.remove_absolute(path)
	var u = S.new(); u.path = path; u.delay = 0.0; u.today = "2026-01-01"; u.os = "Android"; u.current = "0.4.0"; u.online = false; root.add_child(u)
	var m := FakeMain.new(); root.add_child(m)
	u._got(HTTPRequest.RESULT_SUCCESS, 403, [], r.to_utf8_buffer()); ok("limite do GitHub ignorado", u.info.is_empty())
	u._got(HTTPRequest.RESULT_CANT_RESOLVE, 0, [], PackedByteArray()); ok("sem internet não gasta o intervalo", u.last == 0)
	m.home(); u.check(m); m.home(); u._got(HTTPRequest.RESULT_SUCCESS, 200, [], r.to_utf8_buffer()); await wait(); ok("saiu da tela inicial: espera", m.opened == 0)
	m.board = 1; u.check(m); await wait(); ok("nunca durante a fase", m.opened == 0); m.board = null
	m.pop = Control.new(); m.add_child(m.pop); u.check(m); await wait(); ok("outra janela aberta: espera", m.opened == 0); m._close()
	u.check(m); await wait(); ok("abre na tela inicial", m.opened == 1)
	var bs := m.pop.find_children("*", "Button", true, false); ok("dois botões", bs.map(func(b): return b.text) == ["Atualizar", "Agora não"])
	bs[1].pressed.emit(); await wait(); ok("Agora não fecha", m.pop == null)
	m.home(); u.check(m); await wait(); ok("não repete no mesmo dia", m.opened == 1)
	u.queue_free(); await wait()
	var u2 = S.new(); u2.path = path; u2.delay = 0.0; u2.today = "2026-01-01"; u2.os = "Android"; u2.current = "0.4.0"; u2.online = false; root.add_child(u2)
	u2.check(m); await wait(); ok("não repete ao reabrir o jogo no mesmo dia", m.opened == 1)
	u2.today = "2026-01-02"; u2.check(m); await wait(); ok("volta no dia seguinte, sem nova consulta", m.opened == 2)
	m._close(); await wait(); u2.today = "2026-01-03"; u2.current = "0.5.0"; u2.check(m); await wait(); ok("já atualizado: não avisa", m.opened == 2)
	# botão: responde na hora e passa por cima do "Agora não" do mesmo dia
	var said := []; u2.told.connect(func(t): said.append(t)); u2.info = {}; ok("botão sem novidade", u2.label() == "Procurar atualização")
	u2.ask(m); u2._got(HTTPRequest.RESULT_CANT_RESOLVE, 0, [], PackedByteArray()); ok("botão sem internet", said == ["Procurando...", "Sem internet, tente de novo"])
	u2.ask(m); u2._got(HTTPRequest.RESULT_SUCCESS, 403, [], r.to_utf8_buffer()); ok("botão no limite do GitHub", said[-1] == "Não deu, tente mais tarde")
	u2.ask(m); u2._got(HTTPRequest.RESULT_SUCCESS, 200, [], "{}".to_utf8_buffer()); ok("botão com resposta inválida", said[-1] == "Não deu, tente mais tarde")
	u2.ask(m); u2._got(HTTPRequest.RESULT_SUCCESS, 200, [], r.to_utf8_buffer()); await wait(); ok("botão já atualizado", said[-1] == "Já é a mais nova" and m.opened == 2)
	u2.current = "0.4.0"; u2.quiet = u2.today; u2.shown = u2.today; u2.ask(m); u2._got(HTTPRequest.RESULT_SUCCESS, 200, [], r.to_utf8_buffer()); await wait(); ok("botão acha e abre na hora", m.opened == 3 and said[-1] == "Atualizar para a 0.5.0")
	m._close(); await wait(); u2.ask(m); await wait(); ok("botão reabre o que já achou", m.opened == 4); m._close(); await wait()
	m._popup(); m.pop.set_meta("options", true); u2.ask(m); await wait(); ok("botão troca a janela de Opções", m.opened == 6); m._close(); await wait()
	m._popup(); u2.ask(m); await wait(); ok("botão não cobre outra janela", m.opened == 7); m._close(); await wait()
	var many := said.size(); u2._got(HTTPRequest.RESULT_CANT_RESOLVE, 0, [], PackedByteArray()); ok("consulta sozinha não fala", said.size() == many)
	DirAccess.remove_absolute(path); u2.queue_free(); m.queue_free(); await wait()
	print("%d testes, %d falhas" % [total, bad]); quit(1 if bad else 0)

func wait() -> void:
	for i in 4: await process_frame
