extends SceneTree
## Capturas dos temas em build/shots/temas. Ex.: godot --resolution 540x1170 --fixed-fps 60 --disable-vsync -s tests/themes.gd -- sakura,space home,select,3,5,10
## "volta" confere que o clássico volta inteiro depois de passar por todos os temas (serve com --headless).
var m
func wait(s: float) -> void: await create_timer(s).timeout
func _initialize() -> void:
	await process_frame
	root.get_node("Save").persist = false; root.get_node("Save").level = 63; var shop = load("res://scripts/shop.gd")
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	var a := OS.get_cmdline_user_args()
	if a[0] == "volta": await _back(shop); return
	DirAccess.make_dir_recursive_absolute("res://build/shots/temas")
	for id in a[0].split(","):
		root.get_node("Save").owned["theme/" + id] = true; root.get_node("Save").using["theme"] = id   # como quem comprou: a loja limpa a prévia ao sair
		for w in a[1].split(","):
			match w:
				"home": m.home()
				"select": m.select()
				"shop": m.shop()
				_: m.game(int(w))
			await wait(2.2); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("res://build/shots/temas/%s_%s.png" % [id, w])
	quit()
func _look(n: int) -> String:
	if n: m.game(n)
	else: m.home()
	var t: Material = m.table.material_override; var s := [t.shader.resource_path, m.table.position.y, m.petals.visible, m.petals.kind, m.petals.fade, m.petals.ps.size()]
	var mats := [t]
	if n: mats.append(m.board.tray.get_child(0).material_override); s.append(mats[1].shader.resource_path)
	for q in mats: for u in q.shader.get_shader_uniform_list(): s.append([u.name, q.get_shader_parameter(u.name)])
	return str(s)
func _back(shop) -> void:
	var bad := 0
	for n in [0, 3, 5, 10, 15, 35, 63]:
		shop.trying["theme"] = "classic"; var was := _look(n)
		for id in ["sakura", "lofi", "candy", "space"]:
			shop.trying["theme"] = id
			if _look(n) == was: bad += 1; print("%s igual ao clássico em %d" % [id, n])
			shop.trying["theme"] = "classic"
			if _look(n) != was: bad += 1; print("resto de %s em %d:\n%s\n%s" % [id, n, was, _look(n)])
	print("temas: %d falhas" % bad); quit(1 if bad else 0)
