class_name Festas
extends RefCounted
## Festas com data (data/eventos.json; hoje o Inverno Estrelado e a Festa das Pipas): o motor é um só e o que muda
## de uma para outra fica em `tema`. Presente do dia embaixo da árvore, 3 missões por dia, estrelas que acendem
## a árvore e abrem marcos, montes de neve com surpresa, criaturas que só aparecem na festa e a loja que troca
## Fichas da Festa. O relógio é o do computador e só anda para a frente: voltar a data não paga duas vezes.
## Save: j.festa (campo novo, vazio nos saves antigos). As Fichas que sobram viram Aço Negro quando a festa acaba.

const FICHA := "ficha_festa"
static var _cfg: Dictionary = {}
static var t_teste := -1  # testes fixam a hora; -1 = relógio do computador
static var desligada := OS.get_environment("MISTICOS_FESTA") == "0"  # testes conferem o jogo fora da festa


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/eventos.json"))
		_cfg = d.get("festas", {}) if d is Dictionary else {}
	return _cfg


static func agora() -> int:
	return t_teste if t_teste >= 0 else Rotina.agora()


## A data local de um instante: {year, month, day}.
static func data(t: int) -> Dictionary:
	var f := Rotina._fuso()
	if f >= 86400:  # o fuso da Rotina vem somado de 2 dias (para nunca ficar negativo)
		f -= 86400 * 2
	return Time.get_date_dict_from_unix_time(t + f)


## Número de dias desde 1970 de um mês e dia de um ano.
static func _dia_de(ano: int, mes: int, dia: int) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": ano, "month": mes, "day": dia, "hour": 0, "minute": 0, "second": 0}) / 86400)


## [primeiro dia, último dia, ano em que começou] da festa que cobre esta data, ou [].
static func _janela(f: Dictionary, t: int) -> Array:
	var d := data(t)
	var hoje := _dia_de(int(d.year), int(d.month), int(d.day))
	for ano in [int(d.year) - 1, int(d.year)]:
		var de := _dia_de(ano, int(f.de[0]), int(f.de[1]))
		var ano_fim: int = ano + (1 if int(f.ate[0]) < int(f.de[0]) else 0)
		var ate := _dia_de(ano_fim, int(f.ate[0]), int(f.ate[1]))
		if hoje >= de and hoje <= ate:
			return [de, ate, ano, hoje]
	return []


## A festa de hoje ("inverno") ou "".
static func ativa(t := -1) -> String:
	if desligada:
		return ""
	for id in cfg():
		if not _janela(cfg()[id], agora() if t < 0 else t).is_empty():
			return String(id)
	return ""


static func info(id := "") -> Dictionary:
	return cfg().get(ativa() if id == "" else id, {})


## A cara da festa: arte, cores, música, textos e falas (data/eventos.json -> tema).
static func tema(id := "") -> Dictionary:
	return info(id).get("tema", {})


## "Festa do Inverno Estrelado, de 15/12 a 6/1".
static func quando(id: String) -> String:
	var f := info(id)
	return "" if f.is_empty() else "%s, de %d/%d a %d/%d" % [String(f.nome), int(f.de[1]), int(f.de[0]), int(f.ate[1]), int(f.ate[0])]


static func texto(chave: String) -> String:
	return String((tema().get("textos", {}) as Dictionary).get(chave, ""))


static func cor(chave: String) -> Color:
	return Color(String((tema().get("cores", {}) as Dictionary).get(chave, "#8fd8ff")))


## Boneco de quem recebe a festa de hoje, para o retrato da conversa ("" = não é gente da festa).
static func boneco(nome: String) -> String:
	for quem in ["guardia", "ajudante"]:
		var g: Dictionary = info().get(quem, {})
		if String(g.get("nome", "")) == nome:
			return String(g.sprite)
	return ""


## Dia da festa (1 = primeiro) e quantos dias ainda tem, contando hoje.
static func dia_da_festa(t := -1) -> int:
	var w := _janela(info(ativa(t)), agora() if t < 0 else t) if ativa(t) != "" else []
	return 0 if w.is_empty() else int(w[3]) - int(w[0]) + 1


static func dias_restantes(t := -1) -> int:
	var w := _janela(info(ativa(t)), agora() if t < 0 else t) if ativa(t) != "" else []
	return 0 if w.is_empty() else int(w[1]) - int(w[3]) + 1


# ================================================================ estado no save

static func _novo(edicao: String) -> Dictionary:
	return {"edicao": edicao, "fichas": 0, "estrelas": 0, "dia_presente": -1000, "presentes": 0, "marcos": [], "compras": {},
		"missoes": {"dia": -1000, "lista": [], "completo": false}, "montes": {"dia": -1000, "cavados": []},
		"guerra": {"dia": -1000, "vezes": 0, "recorde": 0}, "chegou": false}


## O estado desta edição da festa ("inverno_2026"). Vazio fora de época.
static func estado(j: Jogador) -> Dictionary:
	var id := ativa()
	if id == "":
		return {}
	var ed := "%s_%d" % [id, int(_janela(info(id), agora())[2])]
	if String(j.festa.get("edicao", "")) != ed:
		encerrar(j)
		var antes: Dictionary = j.festa.get("historico", {})
		j.festa = _novo(ed)
		j.festa["historico"] = antes
	return j.festa


## Fim da festa: as Fichas viram Aço Negro. Devolve quanto Aço deu (0 se não havia nada a trocar).
static func encerrar(j: Jogador) -> int:
	if j.festa.is_empty() or not j.festa.has("edicao"):
		return 0
	var id := String(j.festa.edicao).get_slice("_", 0)
	if ativa() == id and "%s_%d" % [id, int(_janela(info(id), agora())[2])] == String(j.festa.edicao):
		return 0  # ainda está acontecendo
	var aco := int(j.festa.get("fichas", 0)) * int(cfg().get(id, {}).get("aco_por_ficha", 0))
	j.festa["fichas"] = 0
	if aco > 0:
		j.inventario.aco_negro += aco
		j.diario.aco_total = int(j.diario.get("aco_total", 0)) + aco
	return aco


static func fichas(j: Jogador) -> int:
	return int(estado(j).get("fichas", 0))


static func dia(t := -1) -> int:
	return Rotina.dia(agora() if t < 0 else t)


## Entrega um item da festa: Fichas entram no saldo, móvel vai para o armazém da casa, o resto para a Rotina.
static func dar(j: Jogador, item: String, qtd: int) -> void:
	if item == FICHA:
		estado(j).fichas = int(estado(j).fichas) + qtd
	else:
		Rotina.dar(j, item, qtd)


static func dar_lista(j: Jogador, itens: Array) -> void:
	for it in itens:
		dar(j, String(it[0]), int(it[1]))


static func nome_item(item: String) -> String:
	return "Ficha da Festa" if item == FICHA else Rotina.nome_item(item)


static func texto_itens(itens: Array) -> String:
	var p: Array = []
	for it in itens:
		var n := int(it[1])
		if String(it[0]) == FICHA:
			p.append("%d Ficha%s da Festa" % [n, "" if n == 1 else "s"])
		else:
			p.append(Rotina.texto_itens([it]))
	return ", ".join(p)


# ================================================================ chegada

## Primeira visita à árvore: as boas-vindas da guardiã, com um pouco mais por dia de festa que já passou.
## Devolve as Fichas ganhas, ou 0 se já recebeu.
static func boas_vindas(j: Jogador) -> int:
	var e := estado(j)
	if e.is_empty() or bool(e.chegou):
		return 0
	var b: Dictionary = info().boas_vindas
	var n := int(b.base) + int(b.por_dia_perdido) * mini(dia_da_festa() - 1, int(b.max_dias))
	e.chegou = true
	e.fichas = int(e.fichas) + n
	return n


# ================================================================ presente do dia

static func presente_disponivel(j: Jogador) -> bool:
	var e := estado(j)
	return not e.is_empty() and dia() > int(e.dia_presente)


## A data especial de hoje ({nome, itens, fogos}) ou {}.
static func especial(t := -1) -> Dictionary:
	if ativa(t) == "":
		return {}
	var d := data(agora() if t < 0 else t)
	return info(ativa(t)).especiais.get("%d-%d" % [int(d.month), int(d.day)], {})


## Os itens do presente de hoje: o da vez no rodízio de 7, mais os da data especial.
static func itens_do_presente(j: Jogador) -> Array:
	var lista: Array = info().presentes
	var r: Array = (lista[int(estado(j).presentes) % lista.size()] as Array).duplicate(true)
	for extra in especial().get("itens", []):
		var achou := false
		for it in r:
			if it[0] == extra[0]:
				it[1] = int(it[1]) + int(extra[1])
				achou = true
		if not achou:
			r.append((extra as Array).duplicate())
	return r


## Abre o presente de hoje. Devolve os itens (já entregues) ou [] se já abriu.
static func abrir_presente(j: Jogador) -> Array:
	if not presente_disponivel(j):
		return []
	var e := estado(j)
	var itens := itens_do_presente(j)
	e.dia_presente = dia()
	e.presentes = int(e.presentes) + 1
	dar_lista(j, itens)
	acender(j, 1)
	return itens


# ================================================================ estrelas e marcos

static func estrelas(j: Jogador) -> int:
	return int(estado(j).get("estrelas", 0))


static func acender(j: Jogador, n: int) -> void:
	var e := estado(j)
	e.estrelas = int(e.estrelas) + n
	j.diario["festa_estrelas"] = maxi(int(j.diario.get("festa_estrelas", 0)), int(e.estrelas))


static func total_estrelas() -> int:
	var m: Array = info().get("marcos", [])
	return int(m[-1].estrelas) if not m.is_empty() else 0


## Marcos alcançados que ainda não foram pegos (índices).
static func marcos_prontos(j: Jogador) -> Array:
	var r: Array = []
	var e := estado(j)
	if e.is_empty():
		return r
	var m: Array = info().marcos
	for i in m.size():
		if int(e.estrelas) >= int(m[i].estrelas) and not _tem(e.marcos, i):
			r.append(i)
	return r


## O save volta do JSON com números quebrados (3.0): compara como inteiro.
static func _tem(lista: Array, n: int) -> bool:
	for x in lista:
		if int(x) == n:
			return true
	return false


## Pega o prêmio de um marco. Devolve {itens, traje} ou {}.
static func pegar_marco(j: Jogador, i: int) -> Dictionary:
	if not i in marcos_prontos(j):
		return {}
	var m: Dictionary = info().marcos[i]
	(estado(j).marcos as Array).append(i)
	dar_lista(j, m.itens)
	var traje := String(m.get("traje", ""))
	if traje != "" and not j.possui_traje(traje):
		j.trajes.append(traje)
	return {"itens": m.itens, "traje": traje}


# ================================================================ missões da festa

static func missoes(j: Jogador) -> Array:
	var e := estado(j)
	if e.is_empty():
		return []
	var mz: Dictionary = e.missoes
	if dia() <= int(mz.dia) and not (mz.lista as Array).is_empty():
		return mz.lista  # as de hoje (ou o relógio voltou: ficam as mesmas)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:festa:%d" % [j.nome, dia()])
	var pool: Array = (info().missoes.lista as Array).duplicate()
	var lista: Array = []
	for i in int(info().missoes.por_dia):
		var d: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var alvo := rng.randi_range(int(d.alvo[0]), int(d.alvo[1]))
		if alvo >= 100:
			alvo = int(alvo / 50) * 50
		lista.append({"id": String(d.id), "alvo": alvo, "base": int(j.diario.get(String(d.chave), 0)), "feito": false})
	e.missoes = {"dia": dia(), "lista": lista, "completo": false}
	return lista


static func info_missao(id: String) -> Dictionary:
	for d in info().missoes.lista:
		if String(d.id) == id:
			return d
	return {}


static func texto_missao(m: Dictionary) -> String:
	return String(info_missao(String(m.id)).texto) % int(m.alvo)


static func progresso(j: Jogador, m: Dictionary) -> int:
	if bool(m.feito):
		return int(m.alvo)
	return clampi(int(j.diario.get(String(info_missao(String(m.id)).get("chave", "")), 0)) - int(m.base), 0, int(m.alvo))


static func missoes_feitas(j: Jogador) -> int:
	return missoes(j).filter(func(m): return bool(m.feito)).size()


## Confere as missões: as que bateram o alvo pagam na hora e acendem uma estrela.
## Devolve as novas [{texto, itens, completo}]; a última pode ser o prêmio das 3.
static func verificar(j: Jogador) -> Array:
	var novas: Array = []
	var lista := missoes(j)
	if lista.is_empty():
		return novas
	for m in lista:
		if not bool(m.feito) and progresso(j, m) >= int(m.alvo):
			m.feito = true
			dar_lista(j, info().missoes.premio)
			acender(j, 1)
			novas.append({"texto": texto_missao(m), "itens": info().missoes.premio, "completo": false})
	var mz: Dictionary = estado(j).missoes
	if not bool(mz.completo) and missoes_feitas(j) == lista.size():
		mz.completo = true
		dar_lista(j, info().missoes.completo)
		acender(j, 1)
		novas.append({"texto": "As 3 missões de hoje!", "itens": info().missoes.completo, "completo": true})
	return novas


static func contar(j: Jogador, chave: String, n := 1) -> void:
	j.diario[chave] = int(j.diario.get(chave, 0)) + n


# ================================================================ montes de neve

static func _cavados(j: Jogador) -> Array:
	var e := estado(j)
	if e.is_empty():
		return []
	if dia() > int(e.montes.dia):
		e.montes = {"dia": dia(), "cavados": []}
	return e.montes.cavados


## Onde estão os montes de neve de hoje neste reino (sempre os mesmos no mesmo dia, sem os já cavados).
## Só em chão livre com os 8 vizinhos livres: um monte nunca fecha um caminho.
static func montes(j: Jogador, m: Mapa) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if ativa() == "" or not info().praca.has(m.id):
		return r
	var cv: Dictionary = info().montes
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:montes:%d" % [m.id, dia()])
	var ini := m.chegada
	if ini == Vector2i(-1, -1):
		var s := m.encontrar("S")
		ini = s[0] if not s.is_empty() else Vector2i(m.largura / 2, m.altura / 2)
	var alcance := _alcance(m, ini)
	var escolhidos: Array[Vector2i] = []
	var tentativas := 0
	while escolhidos.size() < int(cv.por_reino) and tentativas < 1500:
		tentativas += 1
		var c := Vector2i(rng.randi_range(2, m.largura - 3), rng.randi_range(2, m.altura - 3))
		if not m.tile(c) in ".," or Rect2i(Eventos.celula_pregoeiro(m.id), Vector2i(2, 1)).has_point(c) or not alcance.has(c) or not _folgado(m, c) \
				or escolhidos.any(func(o): return Vector2(o - c).length() < float(cv.distancia)):
			continue
		escolhidos.append(c)
	var cav := _cavados(j)
	for c in escolhidos:
		if not chave_monte(m.id, c) in cav:
			r.append(c)
	return r


static func chave_monte(mapa_id: String, c: Vector2i) -> String:
	return "%s|%d,%d" % [mapa_id, c.x, c.y]


static func _folgado(m: Mapa, c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n := c + Vector2i(dx, dy)
			if not m.passavel(n) or not m.porta_em(n).is_empty() or Ginasios.ocupa(m.id, n):
				return false
	return true


static func _alcance(m: Mapa, ini: Vector2i) -> Dictionary:
	var visto := {ini: true}
	var fila: Array[Vector2i] = [ini]
	var i := 0
	while i < fila.size():
		var c := fila[i]
		i += 1
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if not visto.has(n) and m.passavel(n):
				visto[n] = true
				fila.append(n)
	return visto


static func _qtd(q, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(int(q[0]), int(q[1])) if q is Array else int(q)


## Cava um monte: {itens: [...]} já entregues ou {criatura: id} para começar o encontro. {} se já foi cavado.
static func cavar(j: Jogador, mapa_id: String, c: Vector2i, rng: RandomNumberGenerator) -> Dictionary:
	var cav := _cavados(j)
	var k := chave_monte(mapa_id, c)
	if ativa() == "" or k in cav:
		return {}
	cav.append(k)
	contar(j, "festa_montes")
	var premios: Array = info().montes.premios
	var total := 0.0
	for p in premios:
		total += float(p[0])
	var x := rng.randf() * total
	var sorteado = premios[0][1]
	for p in premios:
		x -= float(p[0])
		if x < 0.0:
			sorteado = p[1]
			break
	if sorteado is String:
		return {"criatura": sortear_criatura(rng)}
	var itens: Array = []
	for it in sorteado:
		itens.append([String(it[0]), _qtd(it[1], rng)])
	dar_lista(j, itens)
	return {"itens": itens}


# ================================================================ criaturas da festa

static func eh_da_festa(especie_id: String) -> bool:
	return Dados.especies.get(especie_id, {}).has("festa") or info().get("criaturas", {}).get("especies", []).any(func(p): return String(p[0]) == especie_id)


static func sortear_criatura(rng: RandomNumberGenerator) -> String:
	var lista: Array = info().criaturas.especies
	var total := 0.0
	for p in lista:
		total += float(p[1])
	var x := rng.randf() * total
	for p in lista:
		x -= float(p[1])
		if x < 0.0:
			return String(p[0])
	return String(lista[0][0])


## No mato, durante a festa: às vezes quem aparece é uma criatura da festa. "" = encontro normal.
static func encontro(rng: RandomNumberGenerator) -> String:
	if ativa() == "" or rng.randf() >= float(info().criaturas.chance):
		return ""
	return sortear_criatura(rng)


## Fim de uma batalha no mato: Fichas pela vitória ou captura. Devolve quantas.
static func fichas_da_batalha(j: Jogador, especie_id: String, ganhou: bool, rng: RandomNumberGenerator) -> int:
	if ativa() == "":
		return 0
	var n := 0
	var v: Dictionary = info().vitoria
	if eh_da_festa(especie_id):
		contar(j, "festa_criaturas")
		if ganhou:
			n += int(v.criatura_da_festa)
	elif ganhou and rng.randf() < float(v.chance):
		n += _qtd(v.fichas, rng)
	if n > 0:
		dar(j, FICHA, n)
	return n


# ================================================================ Guerra de Neve

## Quantas partidas de hoje ainda pagam Fichas (jogar é livre).
static func guerras_pagas(j: Jogador) -> int:
	var e := estado(j)
	if e.is_empty():
		return 0
	if dia() > int(e.guerra.dia):
		e.guerra.dia = dia()
		e.guerra.vezes = 0
	return maxi(0, int(info().guerra.por_dia) - int(e.guerra.vezes))


## Fecha uma partida: soma os pontos, paga as Fichas (só nas primeiras do dia) e guarda o recorde.
static func fim_da_guerra(j: Jogador, pontos: int) -> Dictionary:
	var paga := guerras_pagas(j) > 0
	var e := estado(j)
	var g: Dictionary = info().guerra
	var n := mini(int(pontos / float(g.pontos_por_ficha)), int(g.max_fichas)) if paga else 0
	contar(j, "festa_pontos_guerra", pontos)
	if paga and pontos > 0:
		e.guerra.vezes = int(e.guerra.vezes) + 1
	var recorde := pontos > int(e.guerra.recorde)
	e.guerra.recorde = maxi(int(e.guerra.recorde), pontos)
	if n > 0:
		dar(j, FICHA, n)
	return {"fichas": n, "recorde": recorde, "paga": paga}


# ================================================================ loja da festa

static func id_oferta(o: Dictionary) -> String:
	return String(o.get("item", o.get("movel", "")))


static func comprados(j: Jogador, o: Dictionary) -> int:
	return int((estado(j).get("compras", {}) as Dictionary).get(id_oferta(o), 0))


## Compra uma oferta. Devolve "" se deu certo ou o motivo.
static func comprar(j: Jogador, o: Dictionary) -> String:
	var e := estado(j)
	if e.is_empty():
		return "A festa já acabou."
	if comprados(j, o) >= int(o.limite):
		return "Esgotado nesta festa."
	if int(e.fichas) < int(o.preco):
		return "Faltam %d Fichas da Festa." % (int(o.preco) - int(e.fichas))
	e.fichas = int(e.fichas) - int(o.preco)
	e.compras[id_oferta(o)] = comprados(j, o) + 1
	if o.has("movel"):
		Casa._inv_mais(Casa.estado(j), String(o.movel), 1)
	else:
		dar(j, String(o.item), 1)
	return ""


# ================================================================ no mapa

## Tem algo esperando na árvore? (bolinha no aviso do HUD)
static func pendencias(j: Jogador) -> int:
	if ativa() == "":
		return 0
	return (1 if presente_disponivel(j) else 0) + marcos_prontos(j).size()


## Põe a árvore, a guardiã, o Téo e os montes de neve no mapa (sem mexer no arquivo do mapa).
static func aplicar(j: Jogador, m: Mapa) -> void:
	m.extras = {}
	m.festa_area = Rect2i()
	var id := ativa()
	if id == "" or not m.exterior or not info(id).praca.has(m.id):
		return
	var p: Array = info(id).praca[m.id]
	var a := Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3]))
	for y in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			m.extras[Vector2i(x, y)] = "arvore"
	m.festa_area = a
	m.extras[Vector2i(a.position.x - 1, a.end.y - 1)] = "guardia"
	m.extras[Vector2i(a.end.x, a.end.y - 1)] = "teo"
	for c in montes(j, m):
		m.extras[c] = "monte"
