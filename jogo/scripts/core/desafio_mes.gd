class_name DesafioMes
extends RefCounted
## Desafio do Mês (V2): 12 andares sorteados pela data, cada um com uma regra, contra magos que já existem no jogo.
## Cada criatura vence em até 3 andares, então pede uma coleção de verdade. Até 36 estrelas; o mês novo recomeça tudo.
## Dados em data/desafio_mes.json. Save: jogador.diario.desafio_mes = {mes, andares: {"0": {estrelas, time: [uid]}},
## premios: [estrelas já recebidas], completos: meses com 36 estrelas}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/desafio_mes.json"))
	return _cfg


static func liberado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel_min)


static func mes(t := -1) -> int:
	var d := Festas.data(t if t >= 0 else Eventos.agora())
	return int(d.year) * 12 + int(d.month) - 1


## Segundos até o mês virar.
static func falta(t := -1) -> int:
	t = t if t >= 0 else Eventos.agora()
	var m := mes(t)
	var k := 0
	while mes(t + k * 86400) == m:
		k += 1
	return k * 86400 - posmod(Eventos._local(t), 86400)


static func estado(j: Jogador, t := -1) -> Dictionary:
	var m := mes(t)
	var e: Dictionary = j.diario.get_or_add("desafio_mes", {"mes": m, "andares": {}, "premios": [], "completos": 0})
	if int(e.mes) != m:
		e.mes = m
		e.andares = {}
		e.premios = []
		e.perdas = {}
	return e


# ================================================================ os andares do mês

static func _embaralhar(l: Array, rng: RandomNumberGenerator) -> Array:
	for i in range(l.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = l[i]
		l[i] = l[k]
		l[k] = x
	return l


## Os 12 andares: [{k, regra, nome, texto, el, clima, n, liga, modo, entra, rodadas, rival, nivel_rel, chefe}].
static func andares(t := -1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misticos:desafio:%d" % mes(t))
	var regras := _embaralhar((cfg().regras as Array).duplicate(), rng).slice(0, 12)
	var el := String(_embaralhar(["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"], rng)[0])
	var climas := _embaralhar((BatalhaEstrategica.dados_conv().climas as Dictionary).keys(), rng)
	var comuns: Array = []
	var grandes: Array = []
	for id in Rivais.dados().magos:
		(grandes if String(id).begins_with("prof_") or String(id).ends_with("_4") else comuns).append(id)
	_embaralhar(comuns, rng)
	_embaralhar(grandes, rng)
	var pessoas := {}
	var r: Array = []
	for k in 12:
		var g: Dictionary = regras[k]
		var chefe: bool = (cfg().chefes as Array).any(func(c): return int(c) == k + 1)
		var lista := grandes if chefe else comuns
		var rival := String(lista.pop_front())
		while pessoas.has(Rivais.pessoa(rival)) and not lista.is_empty():
			rival = String(lista.pop_front())
		pessoas[Rivais.pessoa(rival)] = true
		var clima := String(climas[int(g.clima)]) if g.has("clima") else ""
		var ci: Dictionary = BatalhaEstrategica.clima_info(clima) if clima != "" else {}
		var troca := {"el": Dados.nome_elemento(el), "clima": ci.get("nome", ""), "clima_texto": ci.get("texto", "")}
		r.append({"k": k, "regra": String(g.id), "nome": String(g.nome).format(troca), "texto": String(g.texto).format(troca), "el": el, "clima": clima,
			"n": int(g.get("n", 3)), "liga": String(g.get("liga", "livre")), "modo": g.get("modo", {}), "entra": String(g.get("entra", "")),
			"rodadas": int(g.get("rodadas", cfg().rodadas)), "rival": rival, "nivel_rel": int(cfg().niveis[k]), "chefe": chefe})
	return r


# ================================================================ quem pode entrar

static func _andar(j: Jogador, k: int) -> Dictionary:
	return estado(j).andares.get(str(k), {})


static func estrelas(j: Jogador, k: int) -> int:
	return int(_andar(j, k).get("estrelas", 0))


static func total(j: Jogador) -> int:
	var n := 0
	for k in 12:
		n += estrelas(j, k)
	return n


static func aberto(j: Jogador, k: int) -> bool:
	return k == 0 or estrelas(j, k - 1) > 0


## Em quantos outros andares esta criatura já venceu neste mês (o próprio andar não conta: dá para refazer).
static func usos(j: Jogador, uid: String, fora_do_andar := -1) -> int:
	var n := 0
	var e: Dictionary = estado(j).andares
	for k in e:
		if int(k) != fora_do_andar and uid in (e[k].time as Array):
			n += 1
	return n


## O mesmo, para um andar do Desafio ou da Torre sem Fim (que conta por semana).
static func usos_em(j: Jogador, uid: String, a: Dictionary) -> int:
	if a.has("cerco"):  # no cerco, quem vence uma fase já não entra em outra
		return int(cfg().usos) if Cerco.ja_lutou(j, uid) else 0
	return TorreSemFim.usos(j, uid) if a.has("torre") else usos(j, uid, int(a.k))


## Por que esta criatura não entra no andar ("" = pode).
static func barra(j: Jogador, m: Mistico, a: Dictionary) -> String:
	if m.caido():
		return "Exausta"
	if j.onde_esta(m.uid) != "":
		return "Ocupada agora"
	if usos_em(j, m.uid, a) >= int(cfg().usos):
		return "Já lutou hoje" if a.has("cerco") else "Já venceu 3"
	var e: Dictionary = Dados.especies[m.especie_id]
	var rar := String(e.raridade)
	if rar in (Runas.info(String(a.liga)).get("veta", []) as Array):
		return "Lendária"
	match String(a.entra):
		"elemento":
			return "" if String(a.el) in m.elementos else "Não é de %s" % Dados.nome_elemento(String(a.el))
		"primeira_forma":
			return "" if Progressao.especie_base(m.especie_id) == m.especie_id and e.get("evolucao") is Dictionary else "Já evoluiu"
		"comuns":
			return "" if rar in ["comum", "incomum"] else "Rara demais"
	return ""


## O que impede o time inteiro de lutar (frases). Vazio = pode.
static func problemas(j: Jogador, time: Array, a: Dictionary) -> Array[String]:
	var r: Array[String] = []
	if time.size() != int(a.n):
		r.append("Escolha %d criatura%s." % [int(a.n), "" if int(a.n) == 1 else "s"])
	for m in time:
		var b := barra(j, m, a)
		if b != "":
			r.append("%s: %s." % [m.nome_exibido(), b.to_lower()])
	if String(a.entra) == "variado":
		var els := {}
		for m in time:
			for el in m.elementos:
				if els.has(el):
					r.append("%s aparece duas vezes." % Dados.nome_elemento(el))
				els[el] = true
	r.append_array(Runas.problemas(time, String(a.liga), true))
	return r


## O time mais forte que cabe na regra, gastando primeiro quem ainda não venceu andar nenhum.
static func sugerir(j: Jogador, a: Dictionary) -> Array[Mistico]:
	var l: Array = j.estabulo.filter(func(m): return barra(j, m, a) == "")
	var teto := Runas.teto(String(a.liga))
	var nota := {}
	for m in l:
		nota[m] = float(m.pm() if teto <= 0 else mini(m.pm(), teto)) * (1.0 - 0.06 * usos_em(j, m.uid, a))
	l.sort_custom(func(x, y): return nota[x] > nota[y])
	var t: Array[Mistico] = []
	for m in l:
		if t.size() >= int(a.n):
			break
		var teste: Array = t.duplicate()
		teste.append(m)
		if problemas(j, teste, a).filter(func(p): return not String(p).begins_with("Escolha")).is_empty():
			t.append(m)
	return t


## Nível do rival: o do time que vai lutar, com o ajuste do andar (criatura fraca também serve para vencer).
static func nivel_rival(time: Array, a: Dictionary, menos := 0) -> int:
	var s := 0
	for m in time:
		s += (m as Mistico).nivel
	return maxi(5, s / maxi(1, time.size()) + int(a.nivel_rel) - menos)


## F12: depois de 3 derrotas no andar, o rival perde 1 nível a cada nova derrota (até 5). Vencer assim vale 1 estrela
## e zera a conta: as 3 estrelas são sempre na dificuldade cheia.
static func ajuda(j: Jogador, k: int) -> int:
	var c: Dictionary = cfg().ajuda
	return clampi(int((estado(j).get("perdas", {}) as Dictionary).get(str(k), 0)) - int(c.depois), 0, int(c.max))


# ================================================================ resultado e prêmios

## res: {venceu, caidos, rodadas}. Devolve as estrelas desta luta.
static func contar(a: Dictionary, res: Dictionary) -> int:
	if not res.venceu:
		return 0
	return 1 + (1 if int(res.caidos) == 0 else 0) + (1 if int(res.rodadas) <= int(a.rodadas) else 0)


## Anota a luta. O time do andar é o da melhor tentativa. Devolve {estrelas, antes, melhorou}.
static func registrar(j: Jogador, a: Dictionary, time: Array, res: Dictionary) -> Dictionary:
	var n := contar(a, res)
	var pd: Dictionary = estado(j).get_or_add("perdas", {})
	var facilitou := ajuda(j, int(a.k)) > 0
	if n > 0:
		pd.erase(str(int(a.k)))
		n = 1 if facilitou else n
	else:
		pd[str(int(a.k))] = int(pd.get(str(int(a.k)), 0)) + 1
	var antes := estrelas(j, int(a.k))
	if n > 0 and n >= antes:
		estado(j).andares[str(int(a.k))] = {"estrelas": n, "time": time.map(func(m): return m.uid)}
	if total(j) == 36 and antes < 3 and n == 3:
		estado(j).completos = int(estado(j).get("completos", 0)) + 1
	return {"estrelas": n, "antes": antes, "melhorou": n > antes, "facilitou": facilitou}


static func premio_pronto(j: Jogador, p: Dictionary) -> bool:
	return total(j) >= int(p.estrelas) and not recebido(j, p)


static func recebido(j: Jogador, p: Dictionary) -> bool:
	return (estado(j).premios as Array).any(func(x): return int(x) == int(p.estrelas))


static func pegar(j: Jogador, p: Dictionary) -> Array:
	if not premio_pronto(j, p):
		return []
	(estado(j).premios as Array).append(int(p.estrelas))
	for it in p.itens:
		Rotina.dar(j, String(it[0]), int(it[1]))
	return p.itens


static func algum_premio(j: Jogador) -> bool:
	return liberado(j) and (cfg().premios as Array).any(func(p): return premio_pronto(j, p))
