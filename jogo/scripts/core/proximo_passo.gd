class_name ProximoPasso
extends RefCounted
## Sempre um próximo passo na tela (F2, aprovado em 26/12): sem missão aberta, o pergaminho mostra o que está mais
## perto de acabar. Cada opção: {id, titulo, texto, perto (0 a 1), acao, icone, extra}. Só lê; quem abre é o mundo.

## Coisa já pronta vem na frente; "dá para comprar" fica no meio, para não prender o pergaminho em quem não quer comprar.
const PRONTO := 1.0
const COMPRAR := 0.62


static func lista(j: Jogador, t: int) -> Array:
	var r: Array = _invasao(j) + _cerco(j) + _meta(j, t) + _circuito(j, t) + _rivais(j, t) + _torres(j) + _enigma(j) + _torre(j) + _mitica(j, t) + _lendaria(j, t) + _desafio(j) + _armadura(j) + _baus(j) + _oficina(j)
	r.sort_custom(func(a, b): return float(a.perto) > float(b.perto))
	return r


## O mais perto de acabar ({} = nada aberto ainda, só nos primeiros níveis).
static func atual(j: Jogador, t: int) -> Dictionary:
	var l := lista(j, t)
	return l[0] if not l.is_empty() else {}


static func _meta(j: Jogador, t: int) -> Array:
	if MetaSemana.pode_escolher(j, t):
		return [{"id": "meta_premio", "titulo": "Meta da semana", "texto": "Escolha o seu prêmio da semana.", "perto": PRONTO, "acao": "semana"}]
	var e := MetaSemana.estado(j, t)
	if bool(e.escolheu):
		return []
	var r: Array = []
	for tr in MetaSemana.trilhas():
		for x in tr.metas:
			var mt := MetaSemana.meta(x, e)
			var n := MetaSemana.progresso(j, x, e)
			if n < int(mt.alvo):
				r.append({"id": "meta_" + String(mt.conta), "titulo": "Meta da semana", "texto": "%s: %s de %s." % [mt.texto, Rotina.milhar(n), Rotina.milhar(int(mt.alvo))],
					"perto": 0.95 * n / float(mt.alvo), "acao": "semana"})
	return r


static func _invasao(j: Jogador) -> Array:
	var f := Invasao.fase(j)
	if f == "":
		return []
	return [{"id": "invasao", "titulo": "Invasão Dourada", "texto": "Os Alfas dourados estão chegando." if f == "aviso" else "Faltam %d Alfas dourados: cada um solta um baú." % Invasao.vivos(j).size(),
		"perto": PRONTO + 0.1, "acao": "invasao", "icone": "invasao"}]


static func _cerco(j: Jogador) -> Array:
	if not Cerco.pode_lutar(j):
		return []
	var f := int(Cerco.estado(j).fase)
	return [{"id": "cerco", "titulo": "Cerco de Domingo", "texto": "%s o castelo: fase %d de %d, só até hoje à noite." % ["Defenda" if Cerco.defendendo(j) else "Tome", f + 1, Cerco.fases().size()],
		"perto": 0.9 + 0.03 * f, "acao": "cerco", "icone": "cerco"}]


static func _baus(j: Jogador) -> Array:
	if not BausMundo.liberado(j):
		return []
	if BausMundo.tem_mapa(j):
		return [{"id": "tesouro", "titulo": "Mapa do Tesouro", "texto": "O seu mapa está inteiro. Descubra que lugar é este e cave no X.", "perto": 0.85, "acao": "baus", "icone": "mapa_tesouro"}]
	var m := BausMundo.proximo_marco(j)
	if m.is_empty():
		return []
	var n := int(BausMundo.estado(j).abertos)
	return [{"id": "baus", "titulo": "Baús pelo mundo", "texto": "%d de %d baús hoje para ganhar %s." % [n, int(m[0]), Rotina.conta(int(m[2]), Rotina.nome_item(String(m[1])))],
		"perto": 0.25 + 0.6 * n / float(m[0]), "acao": "baus", "icone": "bau_reforcado"}]


static func _torre(j: Jogador) -> Array:
	if not TorreSemFim.liberado(j) or TorreSemFim.folego(j) == 0:
		return []
	var n := int(TorreSemFim.estado(j).andar)
	var falta := 5 - n % 5
	return [{"id": "torre", "titulo": "Torre sem Fim", "texto": "Falta 1 andar para o próximo prêmio." if falta == 1 else "Faltam %d andares para o próximo prêmio." % falta, "perto": 0.35 + 0.12 * (5 - falta), "acao": "torre"}]


static func _enigma(j: Jogador) -> Array:
	if not EnigmaDuelo.liberado(j) or EnigmaDuelo.estado(j, Rotina.agora()).feito:
		return []
	return [{"id": "enigma", "titulo": "Enigma de Duelo", "texto": "O enigma de hoje ainda não foi resolvido.", "perto": 0.45, "acao": "enigma"}]


static func _torres(j: Jogador) -> Array:
	if not Ginasios.liberado(j) or Ginasios.ordem(j) == "":
		return []
	var l := PlacarOrdens.recados(j)
	if l.is_empty():
		return []
	var r: Dictionary = l[0][1]
	return [{"id": "retomar", "titulo": "Tome de volta", "texto": "%s ficou com a Torre %s: +50%% de Lumes por mais %s." % [r.mago, Ginasios.info(String(l[0][0])).nome, Ginasios.tempo_curto(PlacarOrdens.falta(r))],
		"perto": 0.6, "acao": "placar_ordens"}]


static func _rivais(j: Jogador, t: int) -> Array:
	if not TresRivais.liberado(j) or TresRivais.faltam(j, t) == 0:
		return []
	var x: Dictionary = (TresRivais.cfg().rivais as Array).filter(func(r): return not TresRivais.duelou(j, String(r.id), t))[0]
	return [{"id": "rivais", "titulo": "Duelo marcado", "texto": "%s espera por você nesta semana." % TresRivais.nome(j, String(x.id)),
		"perto": 0.58 + 0.12 * (3 - TresRivais.faltam(j, t)), "acao": "rivais"}]


static func _circuito(j: Jogador, t: int) -> Array:
	if not Circuito.liberado(j):
		return []
	var e := Circuito.estado(j, t)
	if Circuito.em_serie(j, t):
		var feitos: int = (e.serie.res as Array).size()
		var total := int(Circuito.cfg().duelos)
		return [{"id": "circuito_serie", "titulo": "Circuito dos Magos", "texto": "Sua série está aberta: falta%s %d duelo%s para o prêmio." % ["m" if total - feitos != 1 else "", total - feitos, "" if total - feitos == 1 else "s"],
			"perto": 0.7 + 0.25 * feitos / total, "acao": "circuito"}]
	if Circuito.series_restantes(j, t) <= 0:
		return []
	return [{"id": "circuito", "titulo": "Circuito dos Magos", "texto": "Divisão %s. Comece uma série: %d com prêmio hoje." % [Circuito.nome(int(e.div)), Circuito.series_restantes(j, t)],
		"perto": 0.5, "acao": "circuito"}]


static func _lendaria(j: Jogador, t: int) -> Array:
	if j.nivel < int(Raids.dados().lendaria.nivel) or not Raids.gratis_disponivel(j) and Raids.pergaminhos(j) <= 0:
		return []
	var faltam: Array = Raids.lendarias_da_semana(j, t).filter(func(x): return not x.vencida)
	if faltam.is_empty():
		return []
	return [{"id": "lendaria", "titulo": "Raids Lendárias", "texto": "Falta %s nesta semana. Outros magos entram com você." % Dados.especies[String(faltam[0].chefe)].nome if faltam.size() == 1 else "%d reinos têm uma lendária esperando. Outros magos entram com você." % faltam.size(),
		"perto": 0.88 if faltam.size() < 7 else 0.8, "acao": "lendarias"}]


static func _mitica(j: Jogador, t: int) -> Array:
	var tem := Raids.mitica_de(j)
	if tem.is_empty() or not Raids.mitica_disponivel(j, t) or not Raids.gratis_disponivel(j) and Raids.pergaminhos(j) <= 0:
		return []
	return [{"id": "mitica", "titulo": "Fenda Mítica", "texto": "%s está na Fenda desta semana. Chame os seus aprendizes." % Dados.especies[String(tem.f.chefe)].nome,
		"perto": 0.9, "acao": "mitica", "extra": tem}]


static func _desafio(j: Jogador) -> Array:
	if not DesafioMes.liberado(j):
		return []
	if DesafioMes.algum_premio(j):
		return [{"id": "desafio_premio", "titulo": "Desafio do Mês", "texto": "Tem prêmio de estrelas esperando você.", "perto": PRONTO, "acao": "desafio"}]
	var tem := DesafioMes.total(j)
	for p in DesafioMes.cfg().premios:
		if tem < int(p.estrelas):
			var antes := int(p.estrelas) - 6
			return [{"id": "desafio", "titulo": "Desafio do Mês", "texto": "Faltam %d estrelas para o próximo prêmio (%d de %d)." % [int(p.estrelas) - tem, tem, int(p.estrelas)] if int(p.estrelas) - tem > 1 \
				else "Falta 1 estrela para o próximo prêmio.", "perto": 0.3 + 0.62 * clampf((tem - antes) / 6.0, 0.0, 1.0), "acao": "desafio"}]
	return []


## Peça melhor que a vestida, esperando na mochila.
static func _armadura(j: Jogador) -> Array:
	if not Armadura.liberada(j):
		return []
	for s in Armadura.ORDEM:
		var p := Armadura.melhor_solta(j, s)
		if not p.is_empty():
			return [{"id": "armadura", "titulo": "Armadura", "texto": "%s é melhor do que o que você veste." % Armadura.nome(p), "perto": 0.7, "acao": "armadura", "extra": int(p.uid)}]
	for c in Armadura.cfg().conjuntos:  # álbum: falta uma peça para o título do reino
		if AlbumArmadura.do_reino(j, c) == Armadura.ORDEM.size() - 1:
			var s: String = Armadura.ORDEM.filter(func(x): return not AlbumArmadura.tem(j, x, c))[0]
			return [{"id": "album", "titulo": "Álbum de armaduras", "texto": "Falta só: %s. Cai em: %s." % [Armadura.nome({"peca": s, "conj": c}), Armadura.cfg().pecas[s].de], "perto": 0.4, "acao": "album"}]
	return []


## O item da Oficina mais perto: o que já dá para comprar, ou o que só espera Aço.
static func _oficina(j: Jogador) -> Array:
	var melhor := {}
	for ramo in Oficina.ramos():
		for n in ramo.nos:
			var id := String(n.id)
			var preco := Oficina.preco_aco(id)
			if preco <= 0 or Oficina.tem(j, id) or n.get("em_breve", false) or j.nivel < int(n.nivel) or not (n.pais as Array).all(func(p): return Oficina.tem(j, String(p))):
				continue
			var f := minf(1.0, float(j.inventario.aco_negro) / preco)
			if f < 0.35 or (not melhor.is_empty() and f * COMPRAR <= float(melhor.perto)):
				continue
			var falta := Oficina.motivo(j, id)
			if falta != "" and not falta.begins_with("Falta Aço"):
				continue  # nível da casa ou provas
			melhor = {"id": "oficina_" + id, "titulo": "Oficina", "perto": f * COMPRAR, "acao": "oficina", "extra": id,
				"texto": "Você já pode comprar: %s." % n.nome if falta == "" else "%s: falta pouco Aço (%s de %s)." % [n.nome, Rotina.milhar(j.inventario.aco_negro), Rotina.milhar(preco)]}
	return [melhor] if not melhor.is_empty() else []
