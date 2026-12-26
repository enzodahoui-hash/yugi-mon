class_name Sagas
extends RefCounted
## Sagas (24/12): as histórias que dão as criaturas `so_saga`. Texto e passos em data/sagas.json; o avanço, o save e os
## balões são os da Crônica (core/cronica.gd, tipo "saga"). Aqui ficam o chefe com fases, a corrida contra o tempo e a
## segunda metade: crescer com a criatura (andar, vencer, ginásio, nível, evoluir). Teste: teste_sagas.

static var luta_limpa := false  # só durante o registro de uma vitória (Campanha.aplicar_resultado)
static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/sagas.json"))
		_dados = d if d is Dictionary else {"historias": []}
	return _dados


# ================================================================ dicas

## Tipos que vencem esta combinação, do melhor para o pior: [[tipo, multiplicador], ...].
static func tipos_bons(elementos: Array) -> Array:
	var r: Array = []
	for el in Dados.elementos:
		var x := Dados.multiplicador(el, elementos)
		if x > 1.0:
			r.append([el, x])
	r.sort_custom(func(a, b): return a[1] > b[1])
	return r


## Tipos do chefe em cada fase, sem repetir: [[fogo, neve], [neve], ...].
static func tipos_da_luta(p: Dictionary, criatura: String) -> Array:
	var r: Array = [Dados.especies[criatura].elementos]
	for f in p.get("fases", []):
		if f.has("elementos") and not f.elementos in r:
			r.append(f.elementos)
	return r


## Quanto a criatura do jogador se dá bem nesta luta: o golpe dela contra o chefe dividido pelo do chefe contra ela.
static func jeito(m: Mistico, p: Dictionary, criatura: String) -> float:
	var bate := 0.0
	var apanha := 0.0
	var tipos := tipos_da_luta(p, criatura)
	for t in tipos:
		var b := 0.0
		for gid in m.golpes:
			var g: Dictionary = Dados.golpes.get(gid, {})
			if int(g.get("poder", 0)) > 0:
				b = maxf(b, Dados.multiplicador(String(g.get("elemento", "neutro")), t))
		var a := 0.0
		for el in t:
			a = maxf(a, Dados.multiplicador(el, m.elementos))
		bate += b
		apanha += a
	return (bate / tipos.size()) / maxf(0.5, apanha / tipos.size())


## Os 3 melhores do jogador para esta luta (força e tipo), só entre os que estão livres.
static func time_sugerido(j: Jogador, p: Dictionary, criatura: String) -> Array:
	var l: Array = []
	for m in j.estabulo:
		if j.onde_esta(m.uid) == "":
			l.append([m.pm() * pow(jeito(m, p, criatura), 0.6), m])
	l.sort_custom(func(a, b): return a[0] > b[0])
	return l.slice(0, 3).map(func(x): return x[1])


# ================================================================ chefe

## Vida que o chefe já perdeu para as derrotas do jogador (0 a 0,4).
static func cansaco(j: Jogador, id: String) -> float:
	var c: Dictionary = dados().chefe
	return minf(float(c.queda_max), float(c.queda) * int((Cronica.estado(j).get(id, {}) as Dictionary).get("quedas", 0)))


static func criar_chefe(j: Jogador, id: String, p: Dictionary, nivel_time: int, n: int, rng: RandomNumberGenerator) -> Mistico:
	var c: Dictionary = dados().chefe
	var f := clampf(n / 3.0, 0.34, 1.0)
	var mh := (1.0 + (float(c.mult_hp) * float(p.vida) - 1.0) * f) * (1.0 - cansaco(j, id))
	var ma := 1.0 + (float(c.mult_atk) - 1.0) * f
	var nivel := clampi(nivel_time + int(p.get("nivel_rel", 0)), mini(int(p.piso), nivel_time + 6), 50)
	var m := Mistico.criar(String(Cronica.def(id).criatura), nivel, rng, null, mh, ma)
	m.sortear_golpes(rng)
	return m


## A criatura desta saga já veio com o jogador?
static func encontrada(j: Jogador, id: String) -> bool:
	return (Cronica.estado(j).get(id, {}) as Dictionary).has("uid") or Cronica.concluida(j, id)


static func perdeu(j: Jogador, id: String) -> void:
	var e: Dictionary = Cronica.estado(j)[id]
	e["quedas"] = int(e.get("quedas", 0)) + 1


## A criatura entra para a coleção. O uid fica no save da saga: protege do descarte.
static func ganhar(j: Jogador, id: String, nivel_time: int, rng: RandomNumberGenerator) -> Mistico:
	var h := Cronica.def(id)
	var m := Mistico.criar(String(h.criatura), Progressao.nivel_chegada(String(h.criatura), "saga", clampi(nivel_time, 5, 50)), rng)
	m.sortear_golpes(rng)
	m.sortear_individuo(rng, int(j.atributos.percepcao))
	for k in m.iv:  # criatura de história nunca vem fraca
		m.iv[k] = maxi(int(m.iv[k]), 10)
	m.recalcular(false)
	m.hp = m.hp_max
	var primeira := Colecao.primeira_captura(j, m.especie_id)
	j.adicionar_mistico(m, String(h.nome))
	Colecao.ao_capturar(j, m, primeira)
	Cronica.estado(j)[id]["uid"] = m.uid
	return m


# ================================================================ crescer juntos

static func foi_limpa(b: Batalha) -> bool:
	return not b.vencida_ja and b.turno <= int(dados().limpa_turnos) and b.time.all(func(m): return not m.caido())


static func progresso(j: Jogador, id: String, p: Dictionary, prog: int) -> Array:
	if String(p.objetivo.tipo) == "nivel":
		return [mini(maior_nivel(j, id), int(p.objetivo.quantidade)), int(p.objetivo.quantidade)]
	return [prog, int(p.objetivo.quantidade)] if int(p.objetivo.quantidade) > 1 else [0, 0]


static func da_familia(j: Jogador, id: String) -> Array:
	var linha := Dados.linha_de(String(Cronica.def(id).criatura))
	return j.estabulo.filter(func(m): return m.especie_id in linha)


static func maior_nivel(j: Jogador, id: String) -> int:
	return da_familia(j, id).reduce(func(a, m): return maxi(a, m.nivel), 0)


## Conta para as sagas em que `quem` (criaturas que lutaram ou a companheira) é da família da história.
static func juntos(j: Jogador, tipo: String, qtd: int, quem: Array) -> void:
	for id in Cronica.ids("saga"):
		if not Cronica.ativa(j, id):
			continue
		var p := Cronica.passo(j, id)
		if String(p.tipo) != "juntos" or String(p.objetivo.tipo) != tipo:
			continue
		var linha := Dados.linha_de(String(Cronica.def(id).criatura))
		if not quem.any(func(m): return m != null and m.especie_id in linha):
			continue
		var e: Dictionary = Cronica.estado(j)[id]
		e.prog = int(e.prog) + qtd * (2 if tipo == "vencer" and luta_limpa else 1)
		if int(e.prog) >= int(p.objetivo.quantidade):
			Cronica.fechar_sozinho(j, id)


## Passos que olham o estado do jogador (nível e evolução). true = algum passo fechou.
static func conferir(j: Jogador) -> bool:
	var mudou := false
	for id in Cronica.ids("saga"):
		if not Cronica.ativa(j, id):
			continue
		var p := Cronica.passo(j, id)
		if String(p.tipo) != "juntos":
			continue
		var feito := false
		match String(p.objetivo.tipo):
			"nivel":
				feito = maior_nivel(j, id) >= int(p.objetivo.quantidade)
			"evoluir":
				var base := String(Cronica.def(id).criatura)
				feito = da_familia(j, id).any(func(m): return m.especie_id != base)
		if feito:
			Cronica.fechar_sozinho(j, id)
			mudou = true
	return mudou


static func texto_ganho(id: String, p: Dictionary) -> String:
	var t: PackedStringArray = []
	if p.has("frag"):
		t.append("%d fragmentos de %s" % [int(p.frag), Dados.especies[String(Cronica.def(id).criatura)].nome])
	if not (p.get("ganha", []) as Array).is_empty():
		t.append(Rotina.texto_itens(p.ganha))
	return ", ".join(t)


## O passo vale em qualquer reino? (crescer juntos não tem lugar marcado)
static func sem_lugar(j: Jogador, id: String) -> bool:
	return String(Cronica.passo(j, id).get("tipo", "")) == "juntos"
