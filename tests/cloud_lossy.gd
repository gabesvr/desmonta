extends "res://scripts/cloud.gd"
## Só para tests/cloud.gd: perde a resposta de uma gravação ou faz algo logo antes dela.
var lose := false
var between := Callable()
func _http(url: String, method: int, body = null, signed := false) -> Dictionary:
	if url.ends_with(":commit") and between.is_valid(): var f := between; between = Callable(); await f.call()
	var r := await super(url, method, body, signed)
	if url.ends_with(":commit") and lose: lose = false; return {"code": 0, "data": {}}
	return r
