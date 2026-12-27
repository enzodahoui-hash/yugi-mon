class_name Dados
extends RefCounted
## Carrega os dados do jogo (JSON em res://data) e oferece consultas.
## Tudo é estático: use Dados.especies, Dados.multiplicador(...), etc.
## Os dados são carregados automaticamente no primeiro uso.

## Lendária para cima: vale para o que as duas têm em comum (uma por time nas ligas, não se troca sem aviso, captura própria).
## Mítica (24/12, pedido do dono) é a mais forte de todas; "suprema" só sobrou nas cartas.
const LENDARIAS := ["lendaria", "mitica", "suprema"]

static var elementos: Dictionary = {}
static var especies: Dictionary = {}
static var golpes: Dictionary = {}
## Golpes que cada espécie aprende ([nível, golpe]) e elementos que aceita por Pergaminho.
static var aprende: Dictionary = {}
static var aceita: Dictionary = {}
static var tipos_golpe: Dictionary = {}
## Estados de batalha (nome, texto, cor, ícone, se é ruim) — golpes.json → estados.
static var estados: Dictionary = {}
## Golpes em dupla (H4): [{golpe, especies:[a,b]} | {golpe, especie, classe} | {golpe, classes:[a,b]}].
static var duplas: Array = []
## Linha evolutiva de cada espécie (da 1ª forma à final) e a posição dela na linha (0 = 1ª forma).
static var _linha: Dictionary = {}
static var _estagio: Dictionary = {}
static var cartas: Dictionary = {}
static var config_cartas: Dictionary = {}
static var mineracao: Dictionary = {}
static var itens: Dictionary = {}
static var progressao: Dictionary = {}
static var trajes: Dictionary = {}  # catálogo de trajes (data/trajes.json)
static var espiritos: Dictionary = {}  # data/espiritos.json (config + lista)
static var reliquias: Dictionary = {}  # data/reliquias.json
static var armaduras: Dictionary = {}  # data/armaduras.json (armadura do mago)
static var talentos: Dictionary = {}  # data/talentos.json (Árvore Arcana)
static var oficina: Dictionary = {}  # data/oficina.json (Mural da Oficina)
static var oficios: Dictionary = {}  # data/oficios.json (Cozinha, Forja e Jardim)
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
	# catálogo de golpes (gerado por ferramentas/gerar_golpes.py) por cima dos golpes antigos
	if FileAccess.file_exists("res://data/golpes.json"):
		var gj := _ler_json("res://data/golpes.json")
		golpes.merge(gj.golpes, true)
		aprende = gj.get("aprende", {})
		aceita = gj.get("aceita", {})
		tipos_golpe = gj.get("tipos", {})
		estados = gj.get("estados", {})
		duplas = gj.get("duplas", [])
	# um Pergaminho para cada golpe (ensina o golpe a quem aceita o elemento)
	for gid in golpes:
		var g: Dictionary = golpes[gid]
		if g.get("exclusivo", false):  # assinaturas e golpes de lendária não viram Pergaminho
			continue
		itens["pergaminho_" + gid] = {"nome": "Pergaminho: %s" % g.nome,
			"raridade": "epica" if g.get("faixa", "") == "forte" else "rara", "uso": "ensinar", "golpe": gid,
			"texto": "Ensina %s (%s, poder %d) a um Místico que aceite %s." % [g.nome, nome_elemento(g.elemento), int(g.poder), nome_elemento(g.elemento)]}
	_montar_linhas()
	progressao = _ler_json("res://data/progressao.json")
	_calibrar_poder()
	reinos = _ler_json("res://data/reinos.json")
	trajes = _ler_json("res://data/trajes.json").get("trajes", {}) if FileAccess.file_exists("res://data/trajes.json") else {}
	espiritos = _ler_json("res://data/espiritos.json")
	reliquias = _ler_json("res://data/reliquias.json")
	armaduras = _ler_json("res://data/armaduras.json")
	cartas.merge(armaduras.cartas, true)  # as do cajado só entram na luta: ver cartas_do_deck
	talentos = _ler_json("res://data/talentos.json")
	oficina = _ler_json("res://data/oficina.json")
	oficios = _ler_json("res://data/oficios.json")


static func _montar_linhas() -> void:
	_linha = {}
	_estagio = {}
	var vem_de := {}
	for id in especies:
		var ev = especies[id].get("evolucao")
		if ev is Dictionary and especies.has(String(ev.get("para", ""))):
			vem_de[String(ev.para)] = id
	for id in especies:
		var raiz: String = id
		while vem_de.has(raiz):
			raiz = vem_de[raiz]
		var linha: Array = [raiz]
		var atual := raiz
		while especies[atual].get("evolucao") is Dictionary and especies.has(String(especies[atual].evolucao.get("para", ""))):
			atual = String(especies[atual].evolucao.para)
			linha.append(atual)
		_linha[id] = linha
		_estagio[id] = linha.find(id)


## As cartas que o mago pode ganhar e pôr no deck (as do cajado ficam de fora).
static func cartas_do_deck() -> Array:
	return cartas.keys().filter(func(id): return not cartas[id].get("cajado", false))


## Calcula, para cada espécie, a base de HP/ATQ/DEF com IV perfeito ("poder"), de modo que a forma final
## da linha chegue à faixa de PM de progressao.json → mistico.poder no nível máximo.
static func _calibrar_poder() -> void:
	var cfg: Dictionary = progressao.mistico.get("poder", {})
	var div := float(cfg.get("divisor_pm", 60.0))
	var fmax := 1.0 + (int(progressao.mistico.nivel_max) - 10) * 0.03
	var bruto := {}
	for id in especies:
		var e: Dictionary = especies[id]
		var h := (float(e.hp) + 15.0) * fmax
		var a := (float(e.atk) + 15.0) * fmax
		var d := (float(e.def) + 15.0) * fmax
		bruto[id] = a * sqrt(d * h) / div
	var grupos := {"mitica": [], "lendaria": [], "normal": []}
	for id in especies:
		if _linha[id].back() == id:
			var rar := String(especies[id].raridade)
			grupos[rar if rar in ["mitica", "lendaria"] else "normal"].append(id)
	var fator := {}
	for g in grupos:
		var alvo: Array = cfg.get("alvo_" + g, [0, 0])
		var lo := INF
		var hi := -INF
		for id in grupos[g]:
			lo = minf(lo, float(bruto[id]))
			hi = maxf(hi, float(bruto[id]))
		for id in grupos[g]:
			if alvo[1] <= 0:
				fator[id] = 1.0
				continue
			var t: float = 1.0 if hi <= lo else (float(bruto[id]) - lo) / (hi - lo)
			var meta: float = lerpf(float(alvo[0]), float(alvo[1]), t)
			fator[id] = pow(meta / float(bruto[id]), 1.0 / 1.5)  # PM cresce com ATQ × √DEF
	for id in especies:
		var e: Dictionary = especies[id]
		var s: float = fator.get(_linha[id].back(), 1.0)
		e["poder"] = {"hp": float(e.hp) + 15.0, "atk": (float(e.atk) + 15.0) * s, "def": (float(e.def) + 15.0) * s}


## Quantas espécies contam para completar o Bestiário: todas, menos as de festa que o mago ainda não pegou
## (elas só aparecem numa época do ano e não podem travar os 100%). `tem`: lista ou dicionário de ids.
static func total_bestiario(tem) -> int:
	garantir()
	var n := 0
	for id in especies:
		if not especies[id].has("festa") or tem.has(id):
			n += 1
	return n


## Todas as formas da linha evolutiva da espécie (da 1ª à final).
static func linha_de(id: String) -> Array:
	garantir()
	return _linha.get(id, [id])


## Posição da espécie na linha: 0 = 1ª forma, 1 = 2ª, 2 = 3ª.
static func estagio(id: String) -> int:
	garantir()
	return int(_estagio.get(id, 0))


## Nome de um estado ou efeito de batalha para os textos.
static func nome_estado(id: String) -> String:
	garantir()
	if estados.has(id):
		return String(estados[id].nome)
	return {"escudo": "um escudo", "critico": "chance de crítico", "revide": "postura de contra-ataque",
		"protegido": "proteção total", "embalo": "embalo", "primeiro": "a vez de agir primeiro"}.get(id, id)


## Estado negativo? (a Muda de Casca e o Ciclo Eterno tiram)
static func estado_ruim(id: String) -> bool:
	garantir()
	return bool(estados.get(id, {}).get("ruim", false))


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
		elif (atk_el in elementos[d].forte_contra and not d in elementos[atk_el].get("sem_desconto", [])) or atk_el in elementos[d].get("resiste", []):
			m *= mult_fraco
	return m


## Os 7 elementos com reino (Fase L: Metal e Elétrico não têm reino nem escola). Golpes que escolhem
## "o melhor elemento" (Sete Reinos, Página Final, Fusão Elemental) escolhem entre estes.
const ELEMENTOS_REINO := ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"]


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
