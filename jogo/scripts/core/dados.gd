class_name Dados
extends RefCounted
## Carrega os dados do jogo (JSON em res://data) e oferece consultas.
## Tudo é estático: use Dados.especies, Dados.multiplicador(...), etc.
## Os dados são carregados automaticamente no primeiro uso.

static var elementos: Dictionary = {}
static var especies: Dictionary = {}
static var golpes: Dictionary = {}
static var cartas: Dictionary = {}
static var config_cartas: Dictionary = {}
static var mineracao: Dictionary = {}
static var itens: Dictionary = {}
static var progressao: Dictionary = {}
static var reinos: Dictionary = {}
static var mult_forte := 2.0
static var mult_fraco := 0.5




static var _carregado := false


static func garantir() -> void:
	if not _carregado:
		carregar()


static func carregar() -> void:
	_carregado = true
	var el := _ler_json("res://data/elementos.json")
	elementos = el.elementos
	mult_forte = el.multiplicador_forte
	mult_fraco = el.multiplicador_fraco
	var esp := _ler_json("res://data/especies.json")
	especies = esp.especies
	golpes = esp.golpes
	config_cartas = _ler_json("res://data/cartas.json")
	cartas = config_cartas.cartas
	mineracao = _ler_json("res://data/mineracao.json")
	itens = _ler_json("res://data/itens.json").itens
	progressao = _ler_json("res://data/progressao.json")
	reinos = _ler_json("res://data/reinos.json")


static func _ler_json(caminho: String) -> Dictionary:
	var texto := FileAccess.get_file_as_string(caminho)
	var dados = JSON.parse_string(texto)
	assert(dados is Dictionary, "JSON inválido: " + caminho)
	return dados


## Multiplicador de dano de um golpe de elemento `atk_el` contra um alvo com `def_els`.
## Com duplo elemento os multiplicadores se multiplicam (ex.: x4, x0.25).
static func multiplicador(atk_el: String, def_els: Array) -> float:
	garantir()
	if atk_el == "neutro":
		return 1.0
	var m := 1.0
	for d in def_els:
		if d in elementos[atk_el].forte_contra:
			m *= mult_forte
		elif atk_el in elementos[d].forte_contra:
			m *= mult_fraco
	return m


## Elementos (sem o neutro) que vencem `el`. Usado para definir o último reino da campanha.
static func counters_de(el: String) -> Array:
	garantir()
	var r: Array = []
	for e in elementos:
		if el in elementos[e].forte_contra:
			r.append(e)
	return r


static func nome_elemento(el: String) -> String:
	garantir()
	return elementos[el].nome if elementos.has(el) else el
