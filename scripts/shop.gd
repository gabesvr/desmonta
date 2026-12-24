class_name Shop
## Catálogo da lojinha e o que está em uso. Item novo é uma linha aqui.
## Tudo é só visual ou sonoro. gift = exclusivo: só aparece para quem ganhou. Os feitos para uma pessoa ficam em Made.
const KINDS := {"theme": "Temas", "hat": "Esculturas", "fx": "Efeitos", "song": "Músicas"}
static var ITEMS := {
	"theme": [{"id": "classic", "name": "Clássico", "price": 0}, {"id": "sakura", "name": "Amendoeira", "price": 400}, {"id": "lofi", "name": "Noite no Ródano", "price": 600},
		{"id": "candy", "name": "Campo de trigo", "price": 800}, {"id": "space", "name": "Noite Estrelada", "price": 1000}, {"id": "wave", "name": "A Grande Onda", "price": 1200}],
	"hat": [{"id": "none", "name": "Casa", "price": 0}, {"id": "laco", "name": "Ponte", "price": 150}, {"id": "bone", "name": "Farol", "price": 200}, {"id": "oculos", "name": "Arcos", "price": 250},
		{"id": "fones", "name": "Espiral", "price": 300}, {"id": "coroa", "name": "Cidadela", "price": 400}],
	"fx": [{"id": "classic", "name": "Clássico", "price": 0}, {"id": "bubble", "name": "Bolhas", "price": 300}, {"id": "candy", "name": "Doce", "price": 400},
		{"id": "star", "name": "Estrelas", "price": 500}, {"id": "arcade", "name": "Arcade", "price": 600}],
	"song": [{"id": "classic", "name": "Clássica", "price": 0}, {"id": "lofi", "name": "Lofi", "price": 150}, {"id": "caixinha", "name": "Caixinha", "price": 150}, {"id": "8bit", "name": "8-bit", "price": 200},
		{"id": "festa", "name": "Festa", "price": 250}, {"id": "mine", "name": "Minha música", "price": 500}],
}
## Prévia da loja: tipo -> id mostrado no lugar do que está em uso. Vazio fora da loja.
static var trying := {}

static func item(kind: String, id: String) -> Dictionary:
	for i in ITEMS[kind] + Made.of(kind): if i.id == id: return i
	return ITEMS[kind][0]

static func owns(kind: String, id: String) -> bool:
	return item(kind, id).id == id and (item(kind, id).price == 0 and not item(kind, id).get("gift", false) or Save.owned.has(kind + "/" + id))

## O que aparece na loja (os exclusivos, só para quem ganhou).
static func list(kind: String) -> Array:
	return (ITEMS[kind] + Made.of(kind)).filter(func(i): return not i.get("gift", false) or owns(kind, i.id))

## id que vale agora, contando a prévia.
static func now(kind: String) -> String:
	if trying.has(kind): return trying[kind]
	var id: String = Save.using.get(kind, ITEMS[kind][0].id)
	return id if owns(kind, id) else ITEMS[kind][0].id

static func buy(kind: String, id: String) -> bool:
	var i := item(kind, id)
	if i.id != id or i.get("gift", false) or owns(kind, id) or Save.coins < i.price: return false
	Save.coins -= i.price; Save.owned[kind + "/" + id] = true; Save.store(); return true

static func use(kind: String, id: String) -> bool:
	if not owns(kind, id): return false
	Save.using[kind] = id; Save.store(); return true
