class_name Tesouros
extends RefCounted
## Baús do Tesouro (data/tesouros.json): sete níveis, do Bronze ao do Grimório. Todo baú dá Aço Negro
## garantido (cresce com o nível do mago e com a semana da Rotina), pode cair na Sorte Grande (Aço ×2 a ×10)
## e traz prêmios sorteados por raridade. Ficam na mochila até abrir. Abrem em qualquer nível do mago.
## Save: a mochila guarda os baús; j.rotina.tesouro = {"abertos", "sem_lendario"}.

const ORDEM := ["tesouro_bronze", "tesouro_prata", "tesouro_ouro", "tesouro_runico", "tesouro_cristal", "tesouro_estelar", "tesouro_grimorio"]
const RARIDADES := ["comum", "incomum", "raro", "epico", "lendario"]
static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/tesouros.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func eh(item: String) -> bool:
	return cfg().get("baus", {}).has(item)


static func info(id: String) -> Dictionary:
	return cfg().get("baus", {}).get(id, {})


static func estado(j: Jogador) -> Dictionary:
	if not (j.rotina.get("tesouro", null) is Dictionary):
		j.rotina["tesouro"] = {"abertos": 0, "sem_lendario": 0}
	return j.rotina.tesouro


## Os baús guardados, do mais simples ao mais raro: [[id, quantidade]].
static func guardados(j: Jogador) -> Array:
	var r: Array = []
	for id in ORDEM:
		var n := j.inventario.quantidade(id)
		if n > 0:
			r.append([id, n])
	return r


static func total(j: Jogador) -> int:
	var n := 0
	for g in guardados(j):
		n += int(g[1])
	return n


## Quanto o Aço dos baús cresce para este mago hoje (nível × bônus da semana).
static func mult(j: Jogador, t: int) -> float:
	var m: Dictionary = cfg().mult_nivel
	return (float(m.base) + float(m.por_nivel) * j.nivel) * Rotina.mult_semana(j, t)


## Aço garantido de um baú: [mínimo, máximo], arredondado de 10 em 10.
static func faixa_aco(j: Jogador, id: String, t: int) -> Array:
	var a: Array = info(id).aco
	var m := mult(j, t)
	return [roundi(float(a[0]) * m / 10.0) * 10, roundi(float(a[1]) * m / 10.0) * 10]


## Aço mínimo somado de uma lista de prêmios (para a tela mostrar "+15.000 Aço").
static func aco_minimo(j: Jogador, itens: Array, t: int) -> int:
	var n := 0
	for it in itens:
		if eh(String(it[0])):
			n += int(faixa_aco(j, String(it[0]), t)[0]) * int(it[1])
		elif String(it[0]) == "aco":
			n += int(it[1])
	return n


static func falta_lendario(j: Jogador) -> int:
	return maxi(1, int(cfg().lendario_garantido) - int(estado(j).sem_lendario))


static func _sortear_raridade(ch: Dictionary, rng: RandomNumberGenerator) -> int:
	var x := rng.randf()
	for i in range(RARIDADES.size() - 1, 0, -1):
		x -= float(ch.get(RARIDADES[i], 0.0))
		if x < 0.0:
			return i
	return 0


static func _sortear_premio(j: Jogador, raridade: int, ja: Dictionary, rng: RandomNumberGenerator) -> Array:
	var opcoes: Array = []
	var soma := 0.0
	for p in cfg().premios[RARIDADES[raridade]]:
		if p.size() > 4 and j.nivel < int(p[4]):
			continue
		if ja.has(p[0]):  # não repete prêmio no mesmo baú
			continue
		opcoes.append(p)
		soma += float(p[3])
	if opcoes.is_empty():
		opcoes = [["po_arcano", 250, 450, 1]]
		soma = 1.0
	var x := rng.randf() * soma
	for p in opcoes:
		x -= float(p[3])
		if x <= 0.0:
			return [String(p[0]), rng.randi_range(int(p[1]), int(p[2]))]
	return [String(opcoes[-1][0]), int(opcoes[-1][1])]


## Abre um baú da mochila e já entrega tudo. Retorna {} se não tem, ou
## {tipo, aco_base, sorte, aco, premios: [{item, qtd, raridade}], lendario}.
static func abrir(j: Jogador, id: String, rng: RandomNumberGenerator, t: int) -> Dictionary:
	if not eh(id) or not j.inventario.remover(id):
		return {}
	var inf := info(id)
	var est := estado(j)
	var f := faixa_aco(j, id, t)
	var base := roundi(rng.randi_range(int(f[0]), int(f[1])) / 10.0) * 10
	var sorte := 1
	var x := rng.randf()
	for s in cfg().sorte:
		x -= float(s[1])
		if x < 0.0:
			sorte = int(s[0])
			break
	var r := {"tipo": id, "aco_base": base, "sorte": sorte, "aco": base * sorte, "premios": [], "lendario": false}
	var raridades: Array = []
	for i in int(inf.premios):
		raridades.append(_sortear_raridade(inf.chances, rng))
	raridades.sort()
	if inf.has("garante"):
		raridades[-1] = maxi(int(raridades[-1]), RARIDADES.find(String(inf.garante)))
	if int(est.sem_lendario) + 1 >= int(cfg().lendario_garantido):
		raridades[-1] = RARIDADES.size() - 1
	var ja := {}
	for q in raridades:  # do mais comum ao mais raro: a melhor carta vira por último
		var p := _sortear_premio(j, int(q), ja, rng)
		ja[p[0]] = true
		r.premios.append({"item": p[0], "qtd": p[1], "raridade": RARIDADES[int(q)]})
		Rotina.dar(j, String(p[0]), int(p[1]))
	r.lendario = int(raridades[-1]) == RARIDADES.size() - 1
	est.sem_lendario = 0 if r.lendario else int(est.sem_lendario) + 1
	est.abertos = int(est.abertos) + 1
	j.inventario.aco_negro += int(r.aco)
	j.diario["baus_abertos"] = int(j.diario.get("baus_abertos", 0)) + 1
	j.diario["aco_baus"] = int(j.diario.get("aco_baus", 0)) + int(r.aco)
	return r


## Junta vários resultados num só: {aco, premios: [{item, qtd, raridade}] do mais raro ao mais comum}.
static func resumo(resultados: Array) -> Dictionary:
	var aco := 0
	var por := {}
	for r in resultados:
		aco += int(r.aco)
		for p in r.premios:
			var k := String(p.item)
			if not por.has(k):
				por[k] = {"item": k, "qtd": 0, "raridade": p.raridade}
			por[k].qtd += int(p.qtd)
			if RARIDADES.find(p.raridade) > RARIDADES.find(por[k].raridade):
				por[k].raridade = p.raridade
	var lista: Array = por.values()
	lista.sort_custom(func(a, b): return RARIDADES.find(a.raridade) > RARIDADES.find(b.raridade))
	return {"aco": aco, "premios": lista}
