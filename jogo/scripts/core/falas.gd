class_name Falas
extends RefCounted
## Falas dos moradores (Fase M2): um conjunto por papel e por reino em data/falas_npc.json (gerado por
## ferramentas/gerar_mapas_reinos.py), sorteadas sem repetir a anterior do mesmo morador. Algumas são
## dicas úteis (onde aparece tal Místico, totens, fendas, Liga).

static var _dados: Dictionary = {}
static var _ultima: Dictionary = {}  # chave do morador -> índice da última fala (só nesta sessão)


static func dados() -> Dictionary:
	if _dados.is_empty():
		var txt := FileAccess.get_file_as_string("res://data/falas_npc.json")
		_dados = JSON.parse_string(txt) if txt != "" else {}
		if _dados == null:
			_dados = {}
	return _dados


## Todas as falas possíveis de um papel num reino (as do reino, as gerais do papel e as dicas do reino).
static func opcoes(reino: String, papel: String) -> Array:
	var d := dados()
	var r: Array = []
	r.append_array(d.get(reino, {}).get(papel, []))
	r.append_array(d.get("geral", {}).get(papel, []))
	if papel in ["morador", "viajante", "guarda", "comerciante", "artesao"]:
		r.append_array(d.get(reino, {}).get("dicas", []))
	if r.is_empty():
		r = ["Que dia bonito, não acha?"]
	return r


## Uma fala, nunca igual à anterior do mesmo morador. Formato do diálogo: 'Nome: "texto"'.
static func sortear(reino: String, papel: String, chave: String, nome: String, rng: RandomNumberGenerator) -> String:
	var ops := opcoes(reino, papel)
	var i := rng.randi_range(0, ops.size() - 1)
	if ops.size() > 1 and _ultima.get(chave, -1) == i:
		i = (i + 1 + rng.randi_range(0, ops.size() - 2)) % ops.size()
	_ultima[chave] = i
	return "%s: \"%s\"" % [nome, ops[i]]
