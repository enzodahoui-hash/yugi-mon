class_name Oficios
extends RefCounted
## Ofícios da casa (Fase O, briefing 5): o que a Cozinha, a Forja e o Jardim têm em comum. Dados em data/oficios.json.
## Cada ofício abre com um nó do Mural da Oficina (que entrega o móvel) e tem nível de 1 a 20.
## Save (Jogador.oficios): {cozinha|forja|jardim: {nivel, xp}, despensa: {id: qtd}, sementes: {id: qtd}, receitas: [id],
## pratos: {"id:estrelas": qtd}, prato: {id, q, fim}, canteiros: [{semente, em, dur, regado}], conjuntos: [id]}.
## Ingredientes e sementes ficam na despensa, e não na mochila, para ela não encher.

const TODOS := ["cozinha", "forja", "jardim"]


static func dados() -> Dictionary:
	Dados.garantir()
	return Dados.oficios


static func info(oficio: String) -> Dictionary:
	return dados().oficios[oficio]


static func estado(j: Jogador) -> Dictionary:
	var o := j.oficios
	for k in TODOS:
		if not o.has(k):
			o[k] = {"nivel": 1, "xp": 0}
	for k in ["despensa", "sementes", "pratos", "prato"]:
		if not o.has(k):
			o[k] = {}
	for k in ["canteiros", "conjuntos"]:
		if not o.has(k):
			o[k] = []
	if not o.has("receitas"):
		o["receitas"] = (dados().cozinha.inicio as Array).duplicate()
	return o


static func aberto(j: Jogador, oficio: String) -> bool:
	return Oficina.tem(j, String(info(oficio).no))


static func algum_aberto(j: Jogador) -> bool:
	return TODOS.any(func(o): return aberto(j, o))


# ================================================================ níveis

static func nivel(j: Jogador, oficio: String) -> int:
	return int(estado(j)[oficio].nivel)


static func xp_para_subir(n: int) -> int:
	return int(dados().xp_base) + int(dados().xp_passo) * n


## Soma XP de ofício. Retorna quantos níveis subiu.
static func ganhar_xp(j: Jogador, oficio: String, xp: int) -> int:
	var e: Dictionary = estado(j)[oficio]
	var subiu := 0
	e.xp = int(e.xp) + xp
	while int(e.nivel) < int(dados().nivel_max) and int(e.xp) >= xp_para_subir(int(e.nivel)):
		e.xp = int(e.xp) - xp_para_subir(int(e.nivel))
		e.nivel = int(e.nivel) + 1
		subiu += 1
	if int(e.nivel) >= int(dados().nivel_max):
		e.xp = 0
	return subiu


# ================================================================ despensa

static func eh_ingrediente(id: String) -> bool:
	return dados().ingredientes.has(id)


static func nome(id: String) -> String:
	if eh_ingrediente(id):
		return String(dados().ingredientes[id].nome)
	if id.begins_with("semente_"):
		return "Semente de " + nome(id.substr(8))
	if dados().receitas.has(id):
		return String(dados().receitas[id].nome)
	return String(Dados.itens.get(id, {}).get("nome", id))


## Quanto tem: ingredientes da despensa; frutas de captura e erva, da mochila.
static func quantidade(j: Jogador, id: String) -> int:
	return int(estado(j).despensa.get(id, 0)) if eh_ingrediente(id) else j.inventario.quantidade(id)


static func guardar(j: Jogador, id: String, qtd := 1) -> void:
	if id.begins_with("semente_"):
		_somar(estado(j).sementes, id.substr(8), qtd)
	elif eh_ingrediente(id):
		_somar(estado(j).despensa, id, qtd)
	else:
		j.inventario.adicionar(id, qtd)


static func gastar(j: Jogador, id: String, qtd: int) -> bool:
	if quantidade(j, id) < qtd:
		return false
	if eh_ingrediente(id):
		_somar(estado(j).despensa, id, -qtd)
		return true
	return j.inventario.remover(id, qtd)


static func _somar(d: Dictionary, id: String, qtd: int) -> void:
	d[id] = int(d.get(id, 0)) + qtd
	if int(d[id]) <= 0:
		d.erase(id)


# ================================================================ de onde vêm

## Ao comprar o nó no Mural: entrega o móvel (já no lugar, se couber) e um kit para começar.
## Retorna o texto do que chegou, ou "".
static func ao_comprar(j: Jogador, no_id: String) -> String:
	for o in TODOS:
		if String(info(o).no) != no_id:
			continue
		var mid := String(info(o).movel)
		var nome_movel := String(Casa.movel(mid).get("nome", mid))
		var onde := "já está na sua casa"
		if not Casa.colocar_sozinho(j, mid):
			var c := Casa.estado(j)
			c.inventario_moveis[mid] = int(c.inventario_moveis.get(mid, 0)) + 1
			onde = "está guardado: ponha em casa pelo Editor"
		var kit := false
		if o == "cozinha":
			for id in dados().cozinha.kit:
				guardar(j, id, int(dados().cozinha.kit[id]))
			kit = true
		elif o == "jardim":
			for id in dados().jardim.kit:
				guardar(j, "semente_" + id, int(dados().jardim.kit[id]))
			kit = true
		return "%s %s%s." % [nome_movel, onde, ", com um kit para começar" if kit else ""]
	return ""


## Depois de vencer ou capturar na grama: ingrediente do tipo da criatura e, com o Jardim, às vezes uma semente.
static func drop_batalha(j: Jogador, elementos: Array, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	if not algum_aberto(j):
		return r
	var d: Dictionary = dados().drops
	if aberto(j, "cozinha"):
		var opcoes: Array = []
		for e in elementos:
			opcoes.append_array(d.tipos.get(e, []))
		if not opcoes.is_empty() and rng.randf() < float(d.chance):
			r.append(opcoes[rng.randi_range(0, opcoes.size() - 1)])
	if aberto(j, "jardim") and rng.randf() < float(d.chance_semente):
		var s := Jardim.sortear_semente(j, rng)
		if s != "":
			r.append("semente_" + s)
	for id in r:
		guardar(j, id)
	return r


static func drop_totem(j: Jogador, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	var d: Dictionary = dados().drops
	if aberto(j, "cozinha") and rng.randf() < float(d.totem):
		r.append(d.totem_itens[rng.randi_range(0, d.totem_itens.size() - 1)])
	if aberto(j, "jardim") and rng.randf() < float(d.totem):
		var s := Jardim.sortear_semente(j, rng)
		if s != "":
			r.append("semente_" + s)
	for id in r:
		guardar(j, id)
	return r


## O que o mercado de cada reino vende para os ofícios: {id: preço em Aço}. Vazio sem ofício aberto.
static func mercado(j: Jogador, mapa_id: String) -> Dictionary:
	var r := {}
	var me: Dictionary = dados().mercado
	if aberto(j, "cozinha"):
		for id in me.get(mapa_id, {}):
			r[id] = int(me[mapa_id][id])
		for id in dados().ingredientes:
			if "reino_" + String(dados().ingredientes[id].get("especiaria", "")) == mapa_id:
				r[id] = int(me.especiaria)
	if aberto(j, "jardim") and mapa_id == "reino_inicial":
		for id in dados().plantas:
			var p: Dictionary = dados().plantas[id]
			if int(p.preco) > 0 and Oficios.nivel(j, "jardim") >= int(p.nivel):
				r["semente_" + id] = int(p.preco)
	return r


## Algo pronto esperando em casa (para o aviso no botão Casa).
static func avisos(j: Jogador, agora: int) -> int:
	return Jardim.prontos(j, agora) if aberto(j, "jardim") else 0
