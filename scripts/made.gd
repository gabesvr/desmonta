class_name Made
## Itens feitos para uma pessoa: chegam da internet como presente e não vêm no jogo.
## A ficha (nome e look) fica na conta; imagens e música são baixadas uma vez e guardadas pelo sha256 do conteúdo.
## look, por tipo (cores em hexadecimal, tudo opcional):
##   theme: sky [alto, meio, baixo], table [alto, baixo], tray [[parede, piso, piso] x 3], tray_style 1 a 4 (ouro, nogueira, madeira clara, laca), fall, n, size; arquivos sky, table e fall
##   hat:   arquivo img, o desenho que fica de pé na base, no lugar da escultura (640 x 760, fundo transparente)
##   fx:    base (kit que empresta o som), tint, size, float; arquivo img
##   song:  color; arquivo song (ogg, mp3 ou wav)
const NEED := {"theme": [], "hat": ["img"], "fx": ["img"], "song": ["song"]}
static var folder := "user://presentes/"
static var items := {}    # "tipo/id" -> {id, name, price, gift, look, files: {lugar: sha256}}
static var _open := {}    # sha256 -> textura ou som já aberto

static func of(kind: String) -> Array:
	var out := []
	for k in items: if k.begins_with(kind + "/"): out.append(items[k])
	return out

static func has(kind: String, id: String) -> bool: return items.has(kind + "/" + id)

static func look(kind: String, id: String) -> Dictionary: return items.get(kind + "/" + id, {}).get("look", {})

static func files(g: Dictionary) -> Dictionary:
	var out := {}
	for f in g.get("files", []):
		var p := str(f).split(":")
		if p.size() == 2 and p[1].length() == 64 and p[1].is_valid_hex_number(): out[p[0]] = p[1]
	return out

## sha256 do que ainda falta baixar para este presente.
static func missing(g: Dictionary) -> Array: return files(g).values().filter(func(h): return not FileAccess.file_exists(folder + h))

static func store(sha: String, b: PackedByteArray) -> bool:
	var c := HashingContext.new(); c.start(HashingContext.HASH_SHA256); c.update(b)
	if b.is_empty() or c.finish().hex_encode() != sha: return false
	DirAccess.make_dir_recursive_absolute(folder); var f := FileAccess.open(folder + sha + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_buffer(b); f.close(); return DirAccess.rename_absolute(folder + sha + ".tmp", folder + sha) == OK

## Põe o item no catálogo desta pessoa; false se a ficha não serve ou falta arquivo.
static func add(g: Dictionary) -> bool:
	var fs := files(g); var l = JSON.parse_string(str(g.get("look", "")))
	if not l is Dictionary or not NEED.has(g.kind) or not missing(g).is_empty(): return false
	for n in NEED[g.kind]: if not fs.has(n): return false
	items[g.kind + "/" + g.id] = {"id": g.id, "name": str(g.get("name", "Presente")), "price": 0, "gift": true, "look": l, "files": fs}; return true

## Fica só com estes itens e apaga os arquivos que sobraram.
static func keep(keys: Array) -> void:
	for k in items.keys(): if not k in keys: items.erase(k)
	var used := []
	for k in items: used.append_array(items[k].files.values())
	for f in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else []: if not f in used: DirAccess.remove_absolute(folder + f); _open.erase(f)

static func sha(kind: String, id: String, slot: String) -> String: return items.get(kind + "/" + id, {}).get("files", {}).get(slot, "")

static func image(kind: String, id: String, slot := "img") -> Texture2D:
	var h := sha(kind, id, slot)
	if h == "": return null
	if not _open.has(h):
		var b := FileAccess.get_file_as_bytes(folder + h); var i := Image.new(); var e := ERR_FILE_UNRECOGNIZED
		if b.slice(0, 4) == "RIFF".to_ascii_buffer(): e = i.load_webp_from_buffer(b)
		elif b.slice(1, 4) == "PNG".to_ascii_buffer(): e = i.load_png_from_buffer(b)
		if e != OK: return null
		i.generate_mipmaps(); _open[h] = ImageTexture.create_from_image(i)
	return _open[h]

static func song(id: String) -> AudioStream:
	var h := sha("song", id, "song")
	if h == "": return null
	if not _open.has(h): _open[h] = load("res://scripts/songs.gd").decode(FileAccess.get_file_as_bytes(folder + h))
	return _open[h]

## Cor do look, com reserva para o que vier errado.
static func color(v, spare: Color) -> Color: return Color.from_string(str(v), spare)
