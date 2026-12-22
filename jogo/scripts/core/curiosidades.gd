class_name Curiosidades
extends RefCounted
## Examinar os móveis das salas: cada peça tem uma frase (data/curiosidades.json). A primeira vez dá um pouco de
## Aço Negro e conta para as conquistas. Save: j.mundo.curiosidades {peça: true} (campo novo, vazio nos saves antigos).

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/curiosidades.json"))
		_cfg = d if d is Dictionary else {"objetos": {}, "aco": 0}
	return _cfg


static func total() -> int:
	return (cfg().objetos as Dictionary).size()


static func vistas(j: Jogador) -> Dictionary:
	if not j.mundo.get("curiosidades") is Dictionary:
		j.mundo["curiosidades"] = {}
	return j.mundo.curiosidades


## Peça com frase naquela casa da sala ("" se não houver). A casa do jogador tem interface própria e fica de fora.
static func em(mapa: Mapa, c: Vector2i) -> String:
	if mapa.exterior or Casa.eh_casa(mapa.id):
		return ""
	var no_chao := ""
	for mv in mapa.moveis:
		if int(mv.y) != c.y or c.x < int(mv.x) or c.x >= int(mv.x) + int(mv.get("w", 1)):
			continue
		var peca := String(mv.s).trim_prefix("obj_int_")
		if not (cfg().objetos as Dictionary).has(peca):
			continue
		if not mv.get("chao", false):
			return peca
		no_chao = peca  # tapete: só responde se não tiver nada em cima
	return no_chao


static func dica(j: Jogador, peca: String) -> String:
	return "[E] Examinar" + (": " + String(cfg().objetos[peca][0]) if vistas(j).has(peca) else "")


## Marca como vista e devolve as falas do diálogo.
static func examinar(j: Jogador, peca: String) -> Array:
	var o: Array = cfg().objetos[peca]
	var falas := ["%s\n%s" % [o[0], o[1]]]
	var v := vistas(j)
	if not v.has(peca):
		v[peca] = true
		j.diario["curiosidades"] = v.size()
		var aco := int(cfg().get("aco", 0))
		j.inventario.aco_negro += aco
		falas[0] += "\n(Curiosidade nova: %d de %d · +%d de Aço Negro)" % [v.size(), total(), aco]
	return falas
