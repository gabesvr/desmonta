extends Node
## godot -- --demo=5,home  : joga sozinho a fase e salva imagens em build/shots
var m
var k := 0
func shot(t: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/shots"); get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % t)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	m = get_parent(); await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo="):
			for w in a.trim_prefix("--demo=").split(","): await run(w)
	get_tree().quit()
func run(w: String) -> void:
	match w:
		"teach": m.game(1); await wait(3.6); await shot("teach"); await wait(.5); await shot("teach2")
		"audio":
			m.home(); var pk := -99.0; var mu := -99.0
			for q in 200:
				await get_tree().process_frame; mu = maxf(mu, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Music"), 0)); pk = maxf(pk, AudioServer.get_bus_peak_volume_left_db(0, 0))
			print("AUDIO faixa=%s tocando=%s pico musica=%.1f dB geral=%.1f dB" % [Music.title, Music.p.playing, mu, pk])
		"cont":   # abre depois de um "half" que foi morto no meio; ver tools/save_test.sh
			m.home(); await wait(1.2); await shot("cont_home"); var q: int = Save.last; print("LAST %d" % q); m.game(q); await wait(3.2); await shot("cont_a")
			print("VOLTOU %s relogio=%d/%d" % [JSON.stringify(m.board.lg.snapshot()).md5_text(), m.limit - m.spent, m.limit]); await play(q, m.levels[q - 1].sol.size() / 2)
			print("DEPOIS fase=%d guardadas=%d" % [Save.level, Save.runs.size()])
		"sculptv":   # para gravar com --write-movie
			for i in House.FILE: Save.owned["hat/" + i] = true
			m.shop(); await wait(.8); var s: ShopScreen = m.screen.get_child(0); s.open("hat")
			for i in House.FILE: s.choose(i); await wait(4.0)
			Shop.use("hat", "bone"); Save.owned["theme/space"] = true; Shop.use("theme", "space"); m.home(); await wait(4.5)
		"sculpt":   # cada escultura montada e aberta, no início e na loja
			for i in House.FILE:
				Save.owned["hat/" + i] = true; Shop.use("hat", i); m.home(); await wait(.5); await shot("esc_%s_a" % i); await wait(2.6); await shot("esc_%s_b" % i)
			m.shop(); await wait(.6); var s: ShopScreen = m.screen.get_child(0); s.open("hat")
			for i in House.FILE: s.choose(i); await wait(.9); await shot("esc_%s_loja" % i)
			var img := FileAccess.get_file_as_bytes("res://assets/icons/coin.png"); var c := HashingContext.new(); c.start(HashingContext.HASH_SHA256); c.update(img); var h := c.finish().hex_encode()   # presente feito para a pessoa
			Made.folder = "user://teste_presentes/"; Made.store(h, img); print("PRESENTE ", Made.add({"kind": "hat", "id": "so_dela", "name": "Só dela", "look": "{}", "files": ["img:" + h]}))
			Save.owned["hat/so_dela"] = true; Shop.use("hat", "so_dela"); m.home(); await wait(1.5); await shot("esc_dela"); Shop.use("hat", "none"); Made.keep([])
		"options": m.home(); await wait(.8); m.options(); await wait(.7); await shot("options"); Cloud.on = true; m.options(); await wait(.7); await shot("options_conta"); Cloud.on = false
		"credits": m.home(); await wait(.8); m.credits(); await wait(.7); await shot("credits")
		"home": m.home(); await wait(1.2); await shot("home")
		"shop":   # as 4 abas, com prévia, sem moedas, compra e troca
			Save.coins = 700; m.shop(); await wait(1.0); var s: ShopScreen = m.screen.get_child(0)
			for k in Shop.KINDS:
				s.open(k); await wait(.8); await shot("shop_%s" % k); s.choose(Shop.list(k)[3].id); await wait(1.75); await shot("shop_%s_try" % k)
			s.open("song"); s.choose("mine"); await wait(.6); s._buy(); await wait(.8); await shot("shop_mine")
			Save.coins = 900; s.open("hat"); s.choose("coroa"); s._buy(); s.open("theme"); s.choose("space"); await wait(.5); await shot("shop_miss"); s._flip(); await wait(.5); await shot("shop_table")
			m.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(1.3); await shot("shop_home"); print("LOJA tela=%s previa=%s moedas=%d em uso=%s" % [m.screen.get_children().size() > 0 and m.toys != null, Shop.trying, Save.coins, Save.using])
		"maquete":   # vídeo da Maquete, com --write-movie
			Shop.use("theme", "classic"); Save.level = 63; m.home(); await wait(7.0); m.game(12); await wait(1.6); await play(12); m.select(); await wait(1.6); m.shop(); await wait(1.6)
			m.game(85); await wait(4.0); Save.owned["theme/space"] = true; Shop.use("theme", "space"); m.home(); await wait(5.0); m.game(5); await wait(3.5)
		"artv":   # para gravar com --write-movie
			for i in ["space", "wave", "candy", "lofi", "sakura"]: Save.owned["theme/" + i] = true; Shop.use("theme", i); m.home(); await wait(5.0)
			Shop.use("theme", "space"); m.game(5); await wait(2.0); await play(5)
		"art":   # cada tema no menu e numa fase, em tamanho real
			for i in Themes.LOOKS: Save.owned["theme/" + i] = true; Shop.use("theme", i); m.home(); await wait(1.4); await shot("art_%s_home" % i); m.game(97); await wait(3.0); await shot("art_%s_jogo" % i)
		"vanguarda":   # vídeo, com --write-movie: início, dica guiada e as pinturas andando
			Save.coins = 1500; m.home(); await wait(5.0); m.game(45); await wait(2.5); m._boost("hint"); await wait(2.6)
			for q in 3:
				if not m.plan: break
				var mv: Array = m.plan[0]; var full: Array = m.levels[44].sol; m.levels[44].sol = [mv, mv]; await play(45, 0, 1); m.levels[44].sol = full; await wait(2.2)
			m.game(100); await wait(2.5)
			for i in ["wave", "space", "lofi"]: Save.owned["theme/" + i] = true; Shop.use("theme", i); m.home(); m.toys.root.visible = false; await wait(5.0)
		"viva":   # vídeo das pinturas, com --write-movie
			for i in ["lofi", "space", "wave", "candy"]: Save.owned["theme/" + i] = true; Shop.use("theme", i); m.home(); m.toys.root.visible = false; await wait(7.0)
		"ondas":   # o movimento das pinturas: quatro momentos de cada uma
			for i in ["lofi", "space", "wave", "candy"]:
				Save.owned["theme/" + i] = true; Shop.use("theme", i); m.home(); m.toys.root.visible = false; await wait(1.0)
				for q in 4: await wait(1.1); await shot("ondas_%s_%d" % [i, q])
		"shopthemes":   # cada tema com o céu do início e com a mesa
			m.shop(); await wait(.6); var s: ShopScreen = m.screen.get_child(0)
			for i in Shop.list("theme"):
				s.choose(i.id); await wait(.6); await shot("theme_%s" % i.id); s._flip(); await wait(.4); await shot("theme_%s_mesa" % i.id); s._flip()
			m.home(); await wait(1.0); await shot("theme_out"); print("TEMA previa=%s" % Shop.trying)
		"shopmine":   # Minha música com arquivo de teste, voltar do Android e saída no meio da demonstração
			Songs.file = "user://teste_musica"; Save.coins = 600; m.shop(); await wait(.6); var s: ShopScreen = m.screen.get_child(0); s.open("song"); s.choose("mine")
			var f := FileAccess.open(Songs.file, FileAccess.WRITE); f.store_buffer(FileAccess.get_file_as_bytes("res://assets/songs/lofi.ogg")); f.close()
			print("COMPROU %s" % Shop.buy("song", "mine")); s.refresh(); s.choose("mine"); await wait(.8); print("PREVIA tocando=%s" % Songs.p.playing); await shot("mine_shop"); m.pick_song(); await wait(.8); await shot("mine_pick")
			m.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(.3); print("VOLTAR 1: janela=%s na loja=%s em uso=%s" % [Songs.is_open(), is_instance_valid(s) and not s.gone, Shop.now("song")])
			m.pick_song(); Songs._confirm(); await wait(.3); Shop.trying = {}; print("ESCOLHEU em uso=%s" % Shop.now("song")); await shot("mine_used")
			for k in 3: for t in Shop.KINDS: s.open(t); for i in Shop.list(t): s.choose(i.id); await wait(.12)
			s.open("song"); s.choose("festa"); s.open("fx"); s.choose("star"); await wait(1.1); m.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(.2); print("VOLTAR 2: previa=%s tocando=%s escultura=%s" % [Shop.trying, Songs.p.playing, m.toys != null])
			await wait(2.5); print("AMOSTRAS soltas=%d" % m.get_children().filter(func(c): return c is Board).size())
			for e in ["", ".cfg", ".tmp"]: if FileAccess.file_exists("user://teste_musica" + e): DirAccess.remove_absolute("user://teste_musica" + e)
		"gifts":   # com o emulador ligado e os presentes já enviados a presente@example.com; sem nenhum, só cria a conta
			Made.folder = "user://teste_presentes/"; m.home(); await wait(.5); await Cloud.google_token(JSON.stringify({"sub": "presente", "email": "presente@example.com", "email_verified": true})); await wait(4.0)
			print("CHEGOU moedas=%d presentes=%s" % [Save.coins, Cloud.gifts.keys()]); m.home(); await wait(1.2)
			for q in 8:
				if m.pop == null: break
				await shot("gift_%d" % q); m._close(); await wait(.3); m.news(); await wait(.9)
			for g in Cloud.made: Shop.use(g.kind, g.id)
			m.home(); await wait(1.5); await shot("made_home"); m.shop(); await wait(1.0); var s: ShopScreen = m.screen.get_child(0)
			for g in Cloud.made: s.open(g.kind); await wait(.3); s.choose(g.id); await wait(.9); s.scroll.scroll_vertical = 9999; await wait(.2); await shot("made_" + g.kind); if g.kind == "song": print("MUSICA tocando=%s" % Songs.p.playing)
			await run("5")
		"account":   # só com o emulador: firebase/testar.sh telas
			var send := func(b: Node, t: String): for x in b.find_children("*", "Button", true, false): if x.text == t and x.is_visible_in_tree(): x.pressed.emit(); return
			m.home(); await wait(1.0); await shot("acc_in"); var s: AccountScreen = m.screen.get_child(0); s.submit(); await wait(.2); await shot("acc_bad"); s.turn("forgot"); await wait(.2); await shot("acc_forgot")
			s.turn("up"); s.mail.text = "ana%d@example.com" % randi(); s.typed = s.mail.text; s.word.text = "segredo1"; await wait(.2); await shot("acc_up"); Save.level = 7; Save.stars = {1: 3}; Save.coins = 420
			s.submit(); await wait(.05); await shot("acc_wait"); await wait(3.0); await shot("acc_home"); print("CONTA tela=%s logado=%s fase=%d" % [m.screen.name, Cloud.uid != "", Save.level])
			m.account(); await wait(.7); await shot("acc_popup"); m._close(); Cloud.news = [{"kind": "hat", "id": "coroa", "msg": "Feito para você, com carinho"}]; Cloud.gifts = {"hat/coroa": true}; Save.owned["hat/coroa"] = true; m.news(); await wait(.7); await shot("acc_gift"); m._close()
			AccountScreen.erase(m); await wait(.6); await shot("acc_erase"); AccountScreen.leave(m); await wait(.6); await shot("acc_leave"); AccountScreen.again(m); await wait(.6); await shot("acc_again")
			Cloud.expired = true; m.account(); await wait(.6); await shot("acc_expired"); Cloud.expired = false
			m.home(); await wait(.6); AccountScreen.leave(m); send.call(m.pop, "Sair"); await wait(2.5); print("SAIU tela=%s logado=%s fase=%d" % [m.screen.name, Cloud.uid != "", Save.level])
			s = m.screen.get_child(0); s.in_browser = false; for c in s.card.get_children(): s.card.remove_child(c); c.queue_free()
			s.card.add_child(UI.label("Quase lá", 76)); AccountScreen.steps(s.card); await wait(.3); await shot("acc_google")
			s.in_browser = true; await Cloud.google_token(JSON.stringify({"sub": "g%d" % randi(), "email": "g%d@example.com" % randi(), "email_verified": true})); await wait(2.0); print("GOOGLE tela=%s confirmado=%s por=%s" % [m.screen.name, Cloud.verified, Cloud.provider])
			AccountScreen.erase(m); await wait(.4); send.call(m.pop, "Excluir para sempre"); await wait(2.0); print("EXCLUIU tela=%s logado=%s janela=%s" % [m.screen.name, Cloud.uid != "", m.pop != null])
			Cloud.auth_url = "http://127.0.0.1:1/"; Save.level = 7; m.home(); await wait(1.0); await shot("acc_offline"); s = m.screen.get_child(0); send.call(s, "Continuar sem internet"); await wait(.8); print("SEM INTERNET tela=%s" % m.screen.name)
		"select": Save.level = 63; Save.stars = {1: 3, 2: 2, 3: 3, 13: 3, 14: 1, 50: 3, 60: 1, 62: 2}; m.select(); await wait(1.2); await shot("select"); Save.stars[1002] = 2; m.select(true); await wait(1.2); await shot("select_desafio")
		"desafio":   # joga o primeiro até o fim, confere que o progresso normal não muda, e para no meio do segundo
			Save.level = 7; m.select(true); m.game(1001); await wait(2.0); await play(1001); await wait(3.0); await shot("desafio_fim"); print("DESAFIO nível=%d estrelas=%s moedas=%d" % [Save.level, Save.stars, Save.coins])
			m.game(1002); await wait(2.0); await shot("desafio_2"); await play(1002, 0, 4); m.home(); await wait(1.2); await shot("desafio_home"); print("CONTINUA último=%d" % Save.last); m.game(1050); await wait(2.0); await shot("desafio_50"); m.select(); await wait(.6); print("ABA desafio=%s" % m.mode_hard)
		"pause": m.game(12); await wait(2.2); m.pause(); await wait(.7); await shot("pause")
		"over": m.game(12); await wait(2.2); m.started = true; m.spent = m.limit * .6 - .5; await wait(2); await shot("over2"); m.spent = m.limit * 3; await wait(1); await shot("over1"); print("OVER acabou=%s estrelas=%d" % [m.ended, m._stars()]); await play(12)
		"hint":
			m.game(45); await wait(3); m.stuck = 44.8; await wait(1.0); await shot("hint1"); m.stuck = 60; await wait(1.6); await shot("hint2"); await wait(.8); await shot("hint3")
			var steps := 0
			while m.plan and steps < 9 and m.help_stage > 0:
				steps += 1; var mv: Array = m.plan[0]; var full: Array = m.levels[44].sol; m.levels[44].sol = [mv, mv]; await play(45, 0, 1); m.levels[44].sol = full; print("DICA passo %d %s etapa=%d plano=%d mao=%s" % [steps, mv, m.help_stage, m.plan.size(), m.hand != null]); await wait(3.2); await shot("hint_s%d" % steps)
		"buyhint":   # botão de dica: sem moedas, compra, passos seguintes sem cobrar, dica acabada
			Save.coins = 300; m.game(45); await wait(3); m._boost("hint"); await wait(.4); print("SEM MOEDA moedas=%d pediu=%s" % [Save.coins, m.wants]); await shot("buyhint0")
			Save.coins = 1200; m._boost("hint"); m._boost("hint"); await wait(2.5); print("COMPROU moedas=%d guiando=%s mao=%s" % [Save.coins, m.guided, m.hand != null]); await shot("buyhint1")
			m._boost("hint"); await wait(1.0); print("DE NOVO moedas=%d mao=%s" % [Save.coins, m.hand != null])
			var steps := 0;
			while m.guided and steps < 15:
				steps += 1; var mv: Array = m.plan[0]; var full: Array = m.levels[44].sol; m.levels[44].sol = [mv, mv]; await play(45, 0, 1); m.levels[44].sol = full; await wait(1.4); await shot("buyhint_p%d" % steps); print("PASSO %d faltam=%d moedas=%d vivas=%d guiando=%s mao=%s" % [steps, m.guides, Save.coins, m.board.lg.alive, m.guided, m.hand != null])
			m._boost("hint"); await wait(2.5)
			if m.plan:   # segura a peça da dica: a mão some e o contorno fica
				var b: Dictionary = m.board.lg.blocks[int(m.plan[0][0])]; m.board.press(Vector2(b.x, b.y) + Vector2(b.s[0]) + Vector2(.5, .5)); await wait(.4); print("SEGURANDO mao=%s contorno=%s" % [m.hand != null, is_instance_valid(m.mark)]); await shot("buyhint_seg"); m.board.release()
			await shot("buyhint2"); m._boost("hint"); await wait(2.0); print("SEGUNDA moedas=%d" % Save.coins)
		"tools":
			m.game(15); await wait(2.3); m._boost("freeze"); await wait(.6); await shot("freeze"); m._boost("hammer"); await wait(.5); await shot("hammer0"); m.board.press(Vector2(m.board.lg.blocks[0].x, m.board.lg.blocks[0].y) + Vector2(m.board.lg.blocks[0].s[0]) + Vector2(.5, .5)); await wait(.47); await shot("hammer1"); await wait(1)
			for i in m.board.lg.blocks.size():
				if m.board.lg.blocks[i].alive: m._boost("magnet"); var b: Dictionary = m.board.lg.blocks[i]; m.board.press(Vector2(b.x, b.y) + Vector2(b.s[0]) + Vector2(.5, .5)); break
			await wait(.75); await shot("magnet"); await wait(1)
		_:
			if w.begins_with("half"):
				var q := int(w.trim_prefix("half")); Save.level = q; m.game(q); await wait(3.0); await play(q, 0, m.levels[q - 1].sol.size() / 2); await shot("half")
				print("PAROU %s relogio=%d" % [JSON.stringify(m.board.lg.snapshot()).md5_text(), m.limit - m.spent]); await wait(60); return
			if w.begins_with("f"):   # entrada quadro a quadro, ex.: f92
				var z := int(w.trim_prefix("f")); m.game(z)
				for q in 30: await wait(.08); await shot("f%d_%02d" % [z, q])
				return
			var still := w.begins_with("i"); var n := int(w.trim_prefix("i")); m.game(n); await wait(.75)
			if not still: await shot("%d_intro" % n)
			await wait(2.0); await shot("%d_a" % n)
			if not still: await play(n)
func play(n: int, from := 0, to := 9999) -> void:
	var b: Board = m.board; var c := 0; var sol: Array = m.lv(n).sol
	for s in sol.slice(from, to):
		var i := int(s[0]); var goal := Vector2i(int(s[1]), int(s[2])); var way := b.lg.path(i, goal)
		if way.is_empty(): print("FASE %d ERRO caminho" % n); return
		b.press(Vector2(b.lg.blocks[i].x, b.lg.blocks[i].y) + Vector2(b.lg.blocks[i].s[0]) + Vector2(.5, .5))
		if b.held != i: print("FASE %d ERRO não pegou a peça %d" % [n, i]); return
		for q in way:
			b.auto_target = Vector2(q); var g := 0
			while b.held == i and b.pos.distance_to(Vector2(q)) > .06  and g < 90: g += 1; await get_tree().process_frame
		if int(s[3]) >= 0:
			b.auto_target = Vector2(goal) + Vector2(Logic.D[b.lg.gates[int(s[3])].side]) * 1.0; var g := 0
			while b.held == i  and g < 90: g += 1; await get_tree().process_frame
			if b.held == i: print("FASE %d ERRO não saiu peça %d" % [n, i]); return
			c += 1
			if c == 2 or c == sol.size() / 3: await wait(.13); await shot("%d_s%d" % [n, c])
		else: b.release()
		b.auto_target = null; await wait(.05)
	if to < sol.size(): return
	await wait(3.6); await shot("%d_win" % n); print("FASE %d ok, sobraram %d, venceu=%s" % [n, b.lg.alive, m.ended])
