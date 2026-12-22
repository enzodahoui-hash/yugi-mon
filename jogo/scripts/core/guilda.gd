class_name Guilda
extends RefCounted
## Salão da Guilda (data/guilda.json), a partir do nível 10 de mago:
## - Contratos: três Procurados por dia, um de cada dificuldade. Um por vez: ande na grama alta da zona marcada,
##   ache 3 pistas e ele aparece, mais forte que os outros. Vencer ou capturar cumpre o contrato. Capturado, fica com
##   a alcunha e tem IV mínimo garantido.
## - Serviços: criaturas fora do time trabalham em tempo real (1, 3 ou 8 horas) e voltam sozinhas com itens e
##   fragmentos da própria espécie. (A Expedição da Coleção é outra coisa: captura com o jogo fechado.)
## - Brasões: a moeda dos dois. O total ganho define o Posto; o saldo se troca no Balcão.
## Save: jogador.mundo.guilda (campo novo, criado na primeira vez).

const DIFICULDADES := ["facil", "medio", "dificil"]
const HORAS := ["1", "3", "8"]
const MURAL_MAX := 24

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/guilda.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func agora() -> int:
	return Eventos.agora()


static func estado(j: Jogador) -> Dictionary:
	if not (j.mundo.get("guilda", null) is Dictionary):
		j.mundo["guilda"] = {}
	var e: Dictionary = j.mundo.guilda
	for par in [["brasoes", 0], ["ganhos", 0], ["posto", 0], ["dia", -1000], ["contratos", []], ["bonus_dia", -1000],
			["oferta", []], ["servicos", []], ["mural", []], ["compras", {}], ["aberta", false]]:
		if not e.has(par[0]):
			e[par[0]] = par[1].duplicate() if par[1] is Array or par[1] is Dictionary else par[1]
	return e


static func liberada(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel)


static func _rng(j: Jogador, chave: String, t: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("guilda:%s:%s:%d" % [chave, j.nome, Rotina.dia(t)])
	return r


static func _embaralhar(l: Array, rng: RandomNumberGenerator) -> Array:
	var r := l.duplicate()
	for i in range(r.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = r[i]
		r[i] = r[k]
		r[k] = x
	return r


## Vira o dia: contratos e serviços novos. O contrato em andamento continua no lugar dele.
static func virar_dia(j: Jogador, t := -1) -> void:
	t = agora() if t < 0 else t
	var e := estado(j)
	if int(e.dia) == Rotina.dia(t):
		return
	var antes := ativo(j)
	e.dia = Rotina.dia(t)
	e.contratos = _sortear_contratos(j, t)
	if not antes.is_empty():
		for i in e.contratos.size():
			if e.contratos[i].dif == antes.dif:
				e.contratos[i] = antes
	e.oferta = _sortear_servicos(j, t)


# ================================================================ Brasões e Posto

static func brasoes(j: Jogador) -> int:
	return int(estado(j).brasoes)


static func ganhar_brasoes(j: Jogador, n: int) -> void:
	var e := estado(j)
	e.brasoes = int(e.brasoes) + n
	e.ganhos = int(e.ganhos) + n


## Índice do posto pelo total de Brasões já ganhos (gastar não rebaixa).
static func posto(j: Jogador) -> int:
	var r := 0
	for i in cfg().postos.size():
		if int(estado(j).ganhos) >= int(cfg().postos[i].total):
			r = i
	return r


static func info_posto(i: int) -> Dictionary:
	return cfg().postos[clampi(i, 0, cfg().postos.size() - 1)]


## Quem subiu de posto recebe o prêmio de cada degrau, uma vez só. Retorna [{nome, itens, abre}].
static func conferir_posto(j: Jogador) -> Array:
	var e := estado(j)
	var r: Array = []
	while int(e.posto) < posto(j):
		e.posto = int(e.posto) + 1
		var p := info_posto(int(e.posto))
		Festas.dar_lista(j, p.premio)
		r.append({"nome": String(p.nome), "itens": p.premio, "abre": String(p.get("abre", ""))})
	return r


# ================================================================ contratos

## Mapas de reino já abertos na campanha (a mesma regra do Portão dos Reinos).
static func reinos_abertos(j: Jogador) -> Array:
	var r := ["reino_inicial"]
	var ordem: Array = Campanha.ordem_reinos(j.elemento_inicial) if Dados.reinos.nemesis.has(j.elemento_inicial) else Dados.reinos.reinos.keys()
	var niveis: Array = Dados.reinos.get("viagem", {}).get("niveis", [1, 3, 7, 12, 18, 25, 33])
	for i in ordem.size():
		if j.nivel >= int(niveis[mini(i, niveis.size() - 1)]) or i <= j.reinos_conquistados.size():
			r.append("reino_" + String(ordem[i]))
	return r


## Zonas do mapa onde dá para caçar: têm espécies e grama alta de sobra.
static func zonas_de_caca(mapa_id: String) -> Array:
	var m := Rastreio.mapa(mapa_id)
	var conta := {}
	for c in m.encontrar("\""):
		var n := String(m.zona_em(c).get("nome", ""))
		conta[n] = int(conta.get(n, 0)) + 1
	return m.zonas.filter(func(z): return not (z.get("especies", []) as Array).is_empty() and int(conta.get(String(z.nome), 0)) >= 20)


static func _sortear_contratos(j: Jogador, t: int) -> Array:
	var rng := _rng(j, "contratos", t)
	var reinos := _embaralhar(reinos_abertos(j), rng)
	var nomes := _embaralhar(cfg().alcunhas, rng)
	var r: Array = []
	var usadas := {}
	for i in DIFICULDADES.size():
		var inf: Dictionary = cfg().contratos[DIFICULDADES[i]]
		var mid := String(reinos[i % reinos.size()])
		var opcoes: Array = []
		for rar in inf.raridades:
			for z in zonas_de_caca(mid):
				for id in z.especies:
					if String(Dados.especies[id].raridade) == String(rar) and not usadas.has(id):
						opcoes.append([id, String(z.nome)])
			if not opcoes.is_empty():
				break
		if opcoes.is_empty():
			for z in zonas_de_caca(mid):
				for id in z.especies:
					if not String(Dados.especies[id].raridade) in ["lendaria", "suprema"]:
						opcoes.append([id, String(z.nome)])
		var o: Array = opcoes[rng.randi_range(0, opcoes.size() - 1)]
		usadas[o[0]] = true
		r.append({"dif": DIFICULDADES[i], "especie": o[0], "alcunha": nomes[i][0], "crime": nomes[i][1], "mapa": mid, "zona": o[1],
			"pistas": 0, "passos": 0, "estado": "aberto"})
	return r


static func contratos(j: Jogador, t := -1) -> Array:
	virar_dia(j, t)
	return estado(j).contratos


## O contrato em andamento, ou {}.
static func ativo(j: Jogador) -> Dictionary:
	if not (j.mundo.get("guilda", null) is Dictionary):
		return {}
	for c in estado(j).contratos:
		if String(c.estado) == "ativo":
			return c
	return {}


## Por que este contrato não pode ser aceito ("" = pode).
static func motivo_contrato(j: Jogador, c: Dictionary) -> String:
	var inf: Dictionary = cfg().contratos[c.dif]
	if String(c.estado) == "feito":
		return "Contrato cumprido."
	if posto(j) < int(inf.posto):
		return "Abre no posto de %s." % info_posto(int(inf.posto)).nome
	return ""


## Aceita o contrato. O que estava em andamento volta ao mural com as pistas guardadas.
static func aceitar(j: Jogador, i: int) -> String:
	var l := contratos(j)
	if i < 0 or i >= l.size():
		return "Contrato não encontrado."
	var motivo := motivo_contrato(j, l[i])
	if motivo != "":
		return motivo
	for c in l:
		if String(c.estado) == "ativo":
			c.estado = "aberto"
	l[i].estado = "ativo"
	return ""


static func largar(j: Jogador) -> void:
	var c := ativo(j)
	if not c.is_empty():
		c.estado = "aberto"


## O mago pisou na grama alta. Retorna {} (nada), {"pista": n, "texto"} ou {"achou": contrato}.
static func pisou_grama(j: Jogador, mapa_id: String, zona: String) -> Dictionary:
	var c := ativo(j)
	if c.is_empty() or String(c.mapa) != mapa_id or String(c.zona) != zona:
		return {}
	c.passos = int(c.passos) + 1
	if int(c.passos) < int(cfg().passos_pista):
		return {}
	c.passos = 0
	if int(c.pistas) >= int(cfg().pistas):
		return {"achou": c}
	c.pistas = int(c.pistas) + 1
	var f: Array = cfg().falas_pista
	return {"pista": int(c.pistas), "texto": String(f[(hash(c.alcunha) + int(c.pistas)) % f.size()])}


## Monta o Procurado. A força a mais some se ele for capturado (Mistico.recalcular), o IV mínimo fica.
static func criar_procurado(c: Dictionary, nivel_time: int, tamanho_time: int, rng: RandomNumberGenerator) -> Mistico:
	var inf: Dictionary = cfg().contratos[c.dif]
	var s: Dictionary = Dados.config_cartas.selvagem
	var f := clampf(tamanho_time / 3.0, 0.34, 1.0)
	var minimo := int(inf.iv_min)
	var iv := {"hp": rng.randi_range(minimo, 15), "atk": rng.randi_range(minimo, 15), "def": rng.randi_range(minimo, 15)}
	var m := Mistico.criar(String(c.especie), clampi(nivel_time + int(inf.nivel), 3, 50), rng, iv,
		(1.0 + (float(s.mult_hp) - 1.0) * f) * float(inf.hp), (1.0 + (float(s.mult_atk) - 1.0) * f) * float(inf.atk))
	m.sortear_sexo(rng)
	m.sortear_golpes(rng)
	m.apelido = String(c.alcunha)
	return m


## Fim da luta com o Procurado. Vencer ou capturar cumpre o contrato e paga; senão ele foge e deixa 1 pista a refazer.
## Retorna {cumprido, brasoes, itens, os_tres}.
static func fim_da_caca(j: Jogador, venceu: bool, capturado: bool, t := -1) -> Dictionary:
	t = agora() if t < 0 else t
	var c := ativo(j)
	if c.is_empty():
		return {"cumprido": false}
	if not venceu:
		c.pistas = maxi(0, int(cfg().pistas) - 1)
		c.passos = 0
		return {"cumprido": false}
	var e := estado(j)
	var inf: Dictionary = cfg().contratos[c.dif]
	c.estado = "feito"
	c["capturado"] = capturado
	ganhar_brasoes(j, int(inf.brasoes))
	Festas.dar_lista(j, inf.itens)
	j.diario["contratos_guilda"] = int(j.diario.get("contratos_guilda", 0)) + 1
	e.mural.push_front({"especie": c.especie, "alcunha": c.alcunha, "dif": c.dif, "capturado": capturado, "t": t})
	e.mural.resize(mini(e.mural.size(), MURAL_MAX))
	var r := {"cumprido": true, "brasoes": int(inf.brasoes), "itens": inf.itens, "os_tres": false}
	if e.contratos.all(func(x): return String(x.estado) == "feito") and int(e.bonus_dia) != int(e.dia):
		e.bonus_dia = int(e.dia)
		ganhar_brasoes(j, int(cfg().os_tres.brasoes))
		Festas.dar_lista(j, cfg().os_tres.itens)
		r.os_tres = true
	return r


# ================================================================ serviços

static func info_servico(id: String) -> Dictionary:
	for s in cfg().servicos.lista:
		if String(s.id) == id:
			return s
	return {}


static func _sortear_servicos(j: Jogador, t: int) -> Array:
	var rng := _rng(j, "servicos", t)
	var l := _embaralhar(cfg().servicos.lista, rng)
	var r: Array = []
	for h in HORAS:
		for k in int(cfg().servicos.por_duracao[h]):
			r.append({"id": String(l.pop_back().id), "h": int(h), "feito": false})
	return r


static func oferta(j: Jogador, t := -1) -> Array:
	virar_dia(j, t)
	return estado(j).oferta


static func vagas(j: Jogador) -> int:
	return int(info_posto(posto(j)).vagas)


## A criatura está trabalhando agora?
static func em_servico(j: Jogador, uid: String) -> bool:
	if not (j.mundo.get("guilda", null) is Dictionary):
		return false
	for s in j.mundo.guilda.get("servicos", []):
		if String(s.uid) == uid:
			return true
	return false


static func pm_recomendado(j: Jogador, h: int) -> int:
	return int((200 + j.nivel * 30) * float(cfg().servicos.pm_fator[str(h)]) / 50.0) * 50


## Rendimento: 1 + 0,5 pelo elemento certo + 0,5 pelo PM recomendado.
static func rendimento(j: Jogador, s: Dictionary, m: Mistico) -> float:
	var r := 1.0
	if String(info_servico(String(s.id)).elemento) in m.elementos:
		r += 0.5
	if m.pm() >= pm_recomendado(j, int(s.h)):
		r += 0.5
	return r


## Por que a criatura não pode ir ("" = pode).
static func motivo_criatura(j: Jogador, m: Mistico) -> String:
	if m == null:
		return "Escolha uma criatura."
	var fora := j.onde_esta(m.uid)
	if fora != "":
		return "%s: %s." % [m.nome_exibido(), fora.to_lower()]
	if m.uid in j.time_ids:
		return "%s está no time." % m.nome_exibido()
	if String(Casa.estado(j).get("pet", "")) == m.uid:
		return "%s é o pet da casa." % m.nome_exibido()
	if j.mundo.get("creche", null) is Dictionary and m.uid in j.mundo.creche.get("pais", []):
		return "%s está na Creche." % m.nome_exibido()
	return ""


## Quem pode ir, do que mais rende para o que menos rende (as mais fracas que rendem igual vão antes).
static func candidatas(j: Jogador, s: Dictionary) -> Array:
	var r: Array = []
	for m in j.estabulo:
		if motivo_criatura(j, m) == "":
			r.append([m, rendimento(j, s, m), m.pm()])
	r.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[2] < b[2])
	return r


## O que o serviço paga com este rendimento: {aco, itens, fragmentos, brasoes}.
static func pagamento(j: Jogador, s: Dictionary, rend: float) -> Dictionary:
	var c: Dictionary = cfg().servicos
	var h := str(int(s.h))
	var itens: Array = []
	for it in info_servico(String(s.id)).itens:
		itens.append([it[0], maxi(1, int(int(it[1]) * rend * {"1": 1.0, "3": 1.5, "8": 2.5}[h]))])
	return {"aco": int(float(c.aco[h]) * (0.6 + 0.02 * j.nivel) * rend / 10.0) * 10, "itens": itens,
		"fragmentos": int(float(c.fragmentos[h]) * rend), "brasoes": int(c.brasoes[h])}


static func enviar(j: Jogador, i: int, m: Mistico, t := -1) -> String:
	t = agora() if t < 0 else t
	var l := oferta(j, t)
	var e := estado(j)
	if i < 0 or i >= l.size() or bool(l[i].feito):
		return "Este serviço já foi pego."
	if e.servicos.size() >= vagas(j):
		return "Você já tem %d serviços em andamento." % e.servicos.size()
	var motivo := motivo_criatura(j, m)
	if motivo != "":
		return motivo
	l[i].feito = true
	e.servicos.append({"id": l[i].id, "h": int(l[i].h), "uid": m.uid, "inicio": t, "fim": t + int(l[i].h) * 3600, "rend": rendimento(j, l[i], m)})
	return ""


## Chama de volta antes da hora: volta sem nada, e o serviço reabre se ainda for o mesmo dia.
static func chamar_de_volta(j: Jogador, uid: String) -> void:
	var e := estado(j)
	for s in e.servicos.duplicate():
		if String(s.uid) == uid:
			e.servicos.erase(s)
			for o in e.oferta:
				if o.id == s.id and int(o.h) == int(s.h) and Rotina.dia(int(s.inicio)) == int(e.dia):
					o.feito = false


## Serviços que terminaram: paga e libera a criatura. Retorna [{mistico, servico, pago}].
static func conferir_servicos(j: Jogador, t := -1) -> Array:
	if not (j.mundo.get("guilda", null) is Dictionary):
		return []
	t = agora() if t < 0 else t
	var e := estado(j)
	var r: Array = []
	for s in e.servicos.duplicate():
		if t < int(s.fim):
			continue
		e.servicos.erase(s)
		var pago := pagamento(j, s, float(s.rend))
		j.inventario.aco_negro += int(pago.aco)
		Festas.dar_lista(j, pago.itens)
		ganhar_brasoes(j, int(pago.brasoes))
		var m := j.buscar(String(s.uid))
		if m:
			j.inventario.adicionar(Progressao.chave_fragmento(m.especie_id), int(pago.fragmentos))
		j.diario["servicos_guilda"] = int(j.diario.get("servicos_guilda", 0)) + 1
		r.append({"mistico": m, "servico": info_servico(String(s.id)), "pago": pago})
	return r


## "+1.200 de Aço Negro, 2 Selos de Prata, 4 fragmentos e 4 Brasões".
static func texto_pago(p: Dictionary) -> String:
	return "%s de Aço Negro, %s, %d fragmento%s e %d Bras%s" % [Rotina.milhar(int(p.aco)), Rotina.texto_itens(p.itens),
		int(p.fragmentos), "" if int(p.fragmentos) == 1 else "s", int(p.brasoes), "ão" if int(p.brasoes) == 1 else "ões"]


# ================================================================ balcão

## Por que não dá para trocar ("" = dá).
static func motivo_troca(j: Jogador, o: Dictionary) -> String:
	if posto(j) < int(o.get("posto", 0)):
		return "Posto de %s" % info_posto(int(o.posto)).nome
	if brasoes(j) < int(o.preco):
		var f := int(o.preco) - brasoes(j)
		return "Falta 1 Brasão" if f == 1 else "Faltam %d Brasões" % f
	return ""


static func trocar(j: Jogador, o: Dictionary) -> String:
	var motivo := motivo_troca(j, o)
	if motivo != "":
		return motivo
	estado(j).brasoes = brasoes(j) - int(o.preco)
	if o.has("movel"):
		Casa._inv_mais(Casa.estado(j), String(o.movel), 1)
	else:
		Festas.dar(j, String(o.item), int(o.get("qtd", 1)))
	return ""
