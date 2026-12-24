extends SceneTree
## godot --headless -s tests/songs.gd — músicas de vitória: carregar, recusar, aceitar, cortar e cair na clássica.
## Gera as amostras com ffmpeg em build/songs-test e não toca no save nem na música de quem roda.
const DIR := "res://build/songs-test/"
var bad := 0
var songs: Node
var music: Node
var save: Node
var results: Array = []

func ok(c: bool, what: String) -> void:
	if not c: bad += 1; print("FALHOU: " + what)

func ff(args: Array) -> void:
	if OS.execute("ffmpeg", ["-v", "error", "-y"] + args) != 0: bad += 1; print("FALHOU: ffmpeg %s" % [args])

func put(n: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(DIR + n, FileAccess.WRITE); f.store_buffer(b); f.close()

func wait(s: float) -> void: await create_timer(s).timeout

func _done(r: bool) -> void: results.append(r)

## Escolhe um arquivo como se viesse do seletor do sistema.
func choose(n: String) -> void:
	results.clear(); songs.finish = _done
	songs._chosen(true, PackedStringArray([DIR + n]), 0)

func bus() -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))

func _init() -> void: _run()

func _run() -> void:
	await process_frame
	songs = root.get_node("Songs"); music = root.get_node("Music"); save = root.get_node("Save")
	save.persist = false; save.sound = true; save.owned = {}; save.using = {}
	var out := ProjectSettings.globalize_path(DIR); DirAccess.make_dir_recursive_absolute(out)
	for f in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(out + f)
	songs.file = DIR + "guardada"
	load("res://scripts/ui.gd").init()

	# cada música da loja carrega e toca
	for i in load("res://scripts/shop.gd").ITEMS.song:
		if i.id == "mine": continue
		var s: AudioStream = songs._stream(i.id); ok(s != null and s.get_length() > .3 and s.get_length() < 9, "música %s" % i.id)
		songs.preview(i.id); ok(songs.p.playing, "prévia %s" % i.id); songs.stop(); ok(not songs.p.playing, "parar %s" % i.id)

	# amostras: 12 s de tom, com nomes trocados de propósito
	var tone := ["-f", "lavfi", "-i", "sine=frequency=440:duration=12", "-ac", "2"]
	ff(tone + ["-c:a", "libmp3lame", "-b:a", "128k", "-metadata", "title=Teste", out + "a.mp3"]); ff(tone + ["-c:a", "libvorbis", out + "b.ogg"]); ff(tone + [out + "c.wav"])
	ff(tone + ["-c:a", "libmp3lame", "-id3v2_version", "0", "-write_xing", "0", "-f", "mp3", out + "sem_extensao"]); ff(tone + ["-c:a", "libopus", "-f", "ogg", out + "opus.ogg"]); ff(tone + ["-c:a", "aac", out + "aac.mp4"]); ff(tone + ["-c:a", "aac", "-f", "adts", out + "adts.mp3"])
	ff(["-f", "lavfi", "-i", "sine=duration=0.2", out + "curta.wav"])
	DirAccess.copy_absolute(out + "b.ogg", out + "trocada.mp3")

	# sem música guardada: nada a oferecer, e a vitória cai na clássica
	ok(not songs.has_mine(), "ainda não há música")
	save.owned = {"song/mine": true}; save.using = {"song": "mine"}
	songs.win(); ok(not songs.p.playing, "sem arquivo toca a clássica")

	# inválidos são recusados
	put("texto.mp3", "isto não é música".to_utf8_buffer()); put("vazio.ogg", PackedByteArray()); var z := PackedByteArray(); z.resize(5000); put("zeros.wav", z)
	put("id3_oco.mp3", "ID3".to_utf8_buffer() + PackedByteArray([3, 0, 0, 0, 0, 0, 10]) + z)
	put("riff_oco.wav", "RIFF".to_utf8_buffer() + PackedByteArray([0, 0, 0, 0]) + "WAVE".to_utf8_buffer() + z)
	z.resize(songs.MAX + 1); put("enorme.mp3", z)
	for n in ["texto.mp3", "vazio.ogg", "zeros.wav", "id3_oco.mp3", "riff_oco.wav", "enorme.mp3", "opus.ogg", "aac.mp4", "adts.mp3", "curta.wav", "nao_existe.mp3"]:
		choose(n); ok(songs.message != "" and results.is_empty(), "recusar %s" % n); songs.back(); ok(results == [false], "%s termina em falso" % n); ok(not songs.has_mine(), "%s não fica guardado" % n)

	# válidos são aceitos, seja qual for a extensão
	for n in ["a.mp3", "b.ogg", "c.wav", "sem_extensao", "trocada.mp3"]:
		choose(n); ok(songs.message == "" and songs.is_open(), "aceitar %s" % n)
		if songs.draft: ok(absf(songs.draft.get_length() - 12) < .3, "duração de %s: %.2f" % [n, songs.draft.get_length()])
		songs._move(3.5); songs._confirm(); ok(results == [true] and songs.has_mine() and not songs.is_open(), "guardar %s" % n)
		songs.mine = null; ok(songs._stream("mine") != null and is_equal_approx(songs.mine_start, 3.5), "reabrir %s" % n)

	# recusar ou desistir não perde a anterior
	var before := FileAccess.get_md5(songs.file)
	choose("texto.mp3"); songs.back(); ok(FileAccess.get_md5(songs.file) == before, "recusa mantém a anterior")
	choose("a.mp3"); songs._move(1.0); songs.back(); ok(results == [false] and FileAccess.get_md5(songs.file) == before and is_equal_approx(songs.mine_start, 3.5), "desistir mantém a anterior")
	songs.finish = _done
	results.clear(); songs._chosen(false, PackedStringArray(), 0); ok(results == [false], "fechar o seletor termina em falso")

	# só ajustar o ponto da que já existe; o ponto não passa do fim
	results.clear(); songs.pick(_done); ok(songs.is_open(), "abre a guardada"); songs._move(99.0); songs._confirm(); ok(results == [true] and absf(songs.mine_start - 4.0) < .3, "ponto limitado ao fim: %.2f" % songs.mine_start)

	# vitória: toca do ponto, abaixa a música de fundo, some no fim e devolve o volume
	var base := bus(); songs._save_start(2.0); songs.win(); ok(songs.p.playing, "vitória toca a minha"); await wait(1.0)
	ok(songs.p.get_playback_position() > 2.3, "começa no ponto escolhido"); ok(bus() < base - 20, "abaixa a música de fundo")
	var loud: float = songs.p.volume_linear; await wait(6.4); ok(songs.p.playing and songs.p.volume_linear < loud * .7, "fade no fim"); await wait(1.0); ok(not songs.p.playing, "para em 8 s"); await wait(1.2); ok(absf(bus() - base) < .5, "volume de volta: %.1f" % bus())

	# para quando a fase sai da tela, ao desligar o som e ao ir para o fundo
	var board := Node.new(); root.add_child(board); songs.win(); songs._follow(board); await wait(.3); board.queue_free(); await wait(.1); ok(not songs.p.playing, "para ao sair da fase")
	songs.win(); await wait(.2); save.sound = false; await wait(.1); ok(not songs.p.playing, "para ao desligar o som"); songs.win(); songs.preview("lofi"); ok(not songs.p.playing, "som desligado não toca"); save.sound = true
	songs.win(); songs.notification(Node.NOTIFICATION_APPLICATION_PAUSED); ok(not songs.p.playing, "para em segundo plano"); await wait(1.2); ok(absf(bus() - base) < .5, "volume não fica preso")

	# arquivo estragado ou apagado: clássica, sem erro
	put("guardada", "estragou".to_utf8_buffer()); songs.mine = null; songs.win(); ok(not songs.p.playing, "estragada cai na clássica")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(songs.file)); songs.win(); ok(not songs.p.playing and not songs.has_mine(), "apagada cai na clássica")
	DirAccess.remove_absolute(out + "enorme.mp3")
	print("músicas: %d falhas" % bad); quit(1 if bad else 0)
