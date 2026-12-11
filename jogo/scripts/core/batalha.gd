class_name Batalha
extends RefCounted
## Regras de uma batalha 3 contra 1 (GDD seção 5). Não depende de telas:
## a interface só chama os métodos públicos e escuta o sinal `evento`.
##
## Fluxo de um turno: a ordem é sorteada. Se o inimigo age primeiro, ele age
## dentro de novo_turno(). O jogador pode usar 1 carta (ação extra) e depois
## escolhe golpe OU troca, o que encerra a ação dele.

signal evento(texto: String, tipo: String)  # tipo: "info", "bom", "ruim", "sistema"
signal estado_mudou(novo: String)
## Para animações: alvo_inimigo = true quando o inimigo levou o golpe.
signal golpe_acertou(alvo_inimigo: bool, valor: int, mult: float, hp_restante: int, hp_max: int)
## Só para efeitos visuais: elemento que o golpe usou (já com a fusão), emitido logo antes de golpe_acertou.
signal golpe_elemento(elemento: String, alvo_inimigo: bool)
signal troca(indice: int)
## Cura (cartas, regeneração, dreno): a tela mostra o número verde e anima a barra.
signal hp_mudou(alvo_inimigo: bool, valor: int, hp_restante: int, hp_max: int)

enum Estado { AGUARDANDO_JOGADOR, TROCA_OBRIGATORIA, CAPTURA, CAPTURADO, FUGIU, DERROTA }

var time: Array[Mistico] = []
var ativo := 0
var inimigo: Mistico
var estado: Estado = Estado.AGUARDANDO_JOGADOR
var turno := 0
var jogador_primeiro := true
var mana := 0
var mana_max := 10
var mana_por_turno := 2
var deck: Array = []
var carta_atual := ""
var carta_usada_no_turno := false
var descartes := 2
var aprisionado := false
var falhas_captura := 0
var rng := RandomNumberGenerator.new()
var _novo_turno_pendente := false
## Batalha guiada (a primeira do jogo): o jogador sempre age primeiro, o inimigo nunca derruba
## o Místico do jogador e a captura é garantida. Só vale para esta batalha; as regras normais não mudam.
var guiada := false
## Último golpe aplicado (só para a tela escolher a animação; não muda regra nenhuma).
var ultimo_golpe: Dictionary = {}
## Golpe supremo: só 1 por batalha.
var supremo_usado := false
## Corrente arcana: cartas em turnos seguidos ficam mais fortes (+10% por elo, até 3).
var corrente := 0
var _turno_ultima_carta := -10


func _init(p_time: Array[Mistico], p_inimigo: Mistico, p_deck: Array, semente := -1) -> void:
	Dados.garantir()
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	time = p_time
	inimigo = p_inimigo
	deck = p_deck.duplicate()
	_embaralhar(deck)
	var cfg: Dictionary = Dados.config_cartas
	mana = cfg.mana.inicial
	mana_max = cfg.mana.maximo
	mana_por_turno = cfg.mana.por_turno
	descartes = cfg.descartes_por_batalha


func comecar() -> void:
	_emitir("Um %s selvagem apareceu!" % inimigo.nome, "sistema")
	novo_turno()


func mistico_ativo() -> Mistico:
	return time[ativo]


func carta() -> Dictionary:
	return Dados.cartas.get(carta_atual, {})


# ---------------------------------------------------------------- turnos

func novo_turno() -> void:
	turno += 1
	mana = mini(mana_max, mana + mana_por_turno)
	carta_usada_no_turno = false
	if _efeitos_de_turno():
		return
	mistico_ativo().passar_turno_buffs()
	inimigo.passar_turno_buffs()
	if carta_atual == "":
		_comprar()
	jogador_primeiro = true if guiada else rng.randf() < 0.5
	if mistico_ativo().buffs.has("primeiro"):
		jogador_primeiro = true
	_emitir("— Turno %d: %s —" % [turno, "você age primeiro" if jogador_primeiro else "o inimigo age primeiro"], "sistema")
	_mudar_estado(Estado.AGUARDANDO_JOGADOR)
	if not jogador_primeiro:
		_acao_inimigo()


func pode_agir() -> bool:
	return estado == Estado.AGUARDANDO_JOGADOR


func jogador_golpe(indice: int) -> void:
	if not pode_agir():
		return
	var a := mistico_ativo()
	_aplicar_golpe(a, inimigo, Dados.golpes[a.golpes[indice]], true)
	_fim_acao_jogador()


func jogador_trocar(indice: int) -> void:
	if indice == ativo or time[indice].caido():
		return
	if estado == Estado.TROCA_OBRIGATORIA:
		ativo = indice
		troca.emit(indice)
		_emitir("Você chamou %s!" % mistico_ativo().nome, "info")
		_mudar_estado(Estado.AGUARDANDO_JOGADOR)
		if _novo_turno_pendente:
			_novo_turno_pendente = false
			novo_turno()
		return
	if not pode_agir():
		return
	ativo = indice
	troca.emit(indice)
	_emitir("Você chamou %s!" % mistico_ativo().nome, "info")
	_fim_acao_jogador()


func _fim_acao_jogador() -> void:
	if _verificar():
		return
	if jogador_primeiro:
		_acao_inimigo()
		if estado == Estado.TROCA_OBRIGATORIA:
			_novo_turno_pendente = true
			return
		if estado != Estado.AGUARDANDO_JOGADOR:
			return
	novo_turno()


func _acao_inimigo() -> void:
	if inimigo.buffs.has("congelado"):
		inimigo.buffs.erase("congelado")
		_emitir("%s está congelado e não consegue agir!" % inimigo.nome, "bom")
		return
	var alvo := mistico_ativo()
	var melhor: Dictionary = {}
	var melhor_dano := -1.0
	for gid in inimigo.golpes:
		var g: Dictionary = Dados.golpes[gid]
		var d: float = _calcular(inimigo, alvo, g, false).dano
		if d > melhor_dano:
			melhor_dano = d
			melhor = g
	_aplicar_golpe(inimigo, alvo, melhor, false)
	_verificar()


# ---------------------------------------------------------------- dano

func _calcular(atac: Mistico, alvo: Mistico, g: Dictionary, variar := true) -> Dictionary:
	var el: String = g.elemento
	var m := Dados.multiplicador(el, alvo.elementos)
	if atac.buffs.has("fusao"):
		var fe: String = atac.buffs.fusao.elemento
		var mf := Dados.multiplicador(fe, alvo.elementos)
		if mf > m:
			m = mf
			el = fe
	var stab := 1.2 if g.elemento in atac.elementos else 1.0
	var variacao := rng.randf_range(0.9, 1.1) if variar else 1.0
	var dano := maxf(1.0, round(g.poder * (atac.atk_efetivo() / alvo.def_efetiva()) * m * stab * variacao * 0.55))
	return {"dano": dano, "mult": m, "elemento": el}


func _aplicar_golpe(atac: Mistico, alvo: Mistico, g: Dictionary, do_jogador: bool, escala := 1.0) -> void:
	var r := _calcular(atac, alvo, g)
	ultimo_golpe = g
	if alvo.buffs.has("esquiva") and rng.randf() < float(alvo.buffs.esquiva.valor):
		_emitir("%s usou %s, mas %s se esquivou como o vento!" % [atac.nome, g.nome, alvo.nome], "bom" if alvo != inimigo else "ruim")
		return
	var dano := maxi(1, roundi(r.dano * escala))
	var critico := atac.buffs.has("critico") and rng.randf() < float(atac.buffs.critico.valor)
	if critico:
		dano = roundi(dano * 1.5)
	var absorvido := 0
	if alvo.buffs.has("escudo"):
		absorvido = mini(dano, int(alvo.buffs.escudo.valor))
		dano -= absorvido
		alvo.buffs.escudo.valor = int(alvo.buffs.escudo.valor) - absorvido
		if int(alvo.buffs.escudo.valor) <= 0:
			alvo.buffs.erase("escudo")
	if guiada and alvo != inimigo:
		dano = clampi(dano, 0, alvo.hp - 1)
	alvo.hp = maxi(0, alvo.hp - dano)
	golpe_elemento.emit(r.elemento, alvo == inimigo)
	golpe_acertou.emit(alvo == inimigo, dano, r.mult, alvo.hp, alvo.hp_max)
	var txt := "%s usou %s e causou %d de dano." % [atac.nome, g.nome, dano]
	if critico:
		txt += " Crítico!"
	if absorvido > 0:
		txt += " (o escudo absorveu %d)" % absorvido
	if r.elemento != g.elemento:
		txt = "%s usou %s (fundido com %s) e causou %d de dano." % [atac.nome, g.nome, Dados.nome_elemento(r.elemento), dano]
	if r.mult > 1.0:
		txt += " É super eficaz!"
	elif r.mult < 1.0:
		txt += " Não é muito eficaz…"
	_emitir(txt, "info" if do_jogador else "ruim")
	if atac.buffs.has("dreno") and dano > 0 and not atac.caido():
		_curar(atac, roundi(dano * float(atac.buffs.dreno.valor)), "%s drenou a vida do golpe" % atac.nome)


## Cura um Místico e avisa a tela (número verde e barra subindo).
func _curar(m: Mistico, v: int, motivo: String) -> void:
	v = mini(v, m.hp_max - m.hp)
	if v <= 0:
		return
	m.hp += v
	hp_mudou.emit(m == inimigo, v, m.hp, m.hp_max)
	_emitir("%s: +%d HP." % [motivo, v], "bom")


## Queimadura, veneno e maré agem no começo de cada turno. True se a batalha saiu do fluxo.
func _efeitos_de_turno() -> bool:
	for m: Mistico in [inimigo, mistico_ativo()]:
		if m.caido():
			continue
		for k in ["queimadura", "veneno"]:
			if m.buffs.has(k):
				var d := maxi(1, roundi(m.hp_max * float(m.buffs[k].valor)))
				if guiada and m != inimigo:
					d = clampi(d, 0, m.hp - 1)
				m.hp = maxi(0, m.hp - d)
				ultimo_golpe = {}
				golpe_elemento.emit("fogo" if k == "queimadura" else "pantano", m == inimigo)
				golpe_acertou.emit(m == inimigo, d, 1.0, m.hp, m.hp_max)
				_emitir("%s %s e perdeu %d HP." % [m.nome, "queima" if k == "queimadura" else "sofre com o veneno", d], "bom" if m == inimigo else "ruim")
		if m.buffs.has("regen"):
			_curar(m, roundi(m.hp_max * float(m.buffs.regen.valor)), "A maré envolve %s" % m.nome)
	return _verificar()


## Retorna true se a batalha saiu do fluxo normal (vitória, derrota ou troca obrigatória).
func _verificar() -> bool:
	if inimigo.caido():
		_emitir("%s foi derrotado e está enfraquecido!" % inimigo.nome, "bom")
		if aprisionado:
			_emitir("O Selo de Aprisionamento se fecha… %s foi capturado!" % inimigo.nome, "sistema")
			_mudar_estado(Estado.CAPTURADO)
		else:
			_mudar_estado(Estado.CAPTURA)
		return true
	if mistico_ativo().caido():
		_emitir("%s caiu!" % mistico_ativo().nome, "ruim")
		for m in time:
			if not m.caido():
				_emitir("Escolha outro Místico para entrar.", "sistema")
				_mudar_estado(Estado.TROCA_OBRIGATORIA)
				return true
		_emitir("Todos os seus Místicos caíram. Você voltou para casa.", "ruim")
		_mudar_estado(Estado.DERROTA)
		return true
	return false


# ---------------------------------------------------------------- cartas

func pode_usar_carta() -> bool:
	if carta_atual != "" and carta().get("efeito", "") == "supremo" and supremo_usado:
		return false
	return estado == Estado.AGUARDANDO_JOGADOR and carta_atual != "" and not carta_usada_no_turno and mana >= int(carta().custo)


## Efeitos elementais (cartas de elemento e o extra dos golpes supremos). `f` multiplica a força.
func _efeito_elemental(efeito: String, c: Dictionary, f: float) -> void:
	var a := mistico_ativo()
	var t := int(c.get("turnos", 3))
	var v := float(c.get("valor", 0.0)) * f
	match efeito:
		"chama":
			a.buffs.buff_atk = {"turnos": t, "valor": maxf(v, float(a.buffs.get("buff_atk", {}).get("valor", 0.0)))}
			a.buffs.critico = {"turnos": t, "valor": minf(0.6, float(c.get("critico", 0.25)) * f)}
			inimigo.buffs.queimadura = {"turnos": t, "valor": float(c.get("queima", 0.08)) * f}
			_emitir("Carta %s: %s arde em chamas (ATK e crítico sobem) e %s começa a queimar!" % [c.nome, a.nome, inimigo.nome], "bom")
		"mare":
			a.buffs.regen = {"turnos": t, "valor": v}
			_emitir("Carta %s: uma maré serena envolve %s." % [c.nome, a.nome], "bom")
			_curar(a, roundi(a.hp_max * v), "A maré envolve %s" % a.nome)
		"escudo":
			a.buffs.escudo = {"turnos": t, "valor": roundi(a.hp_max * v)}
			_emitir("Carta %s: %s ergue um escudo que absorve %d de dano." % [c.nome, a.nome, roundi(a.hp_max * v)], "bom")
		"vento":
			a.buffs.primeiro = {"turnos": t, "valor": 1}
			a.buffs.esquiva = {"turnos": t, "valor": minf(0.6, v)}
			_emitir("Carta %s: %s fica leve como o vento (age primeiro e pode esquivar)." % [c.nome, a.nome], "bom")
		"congelar":
			inimigo.buffs.congelado = {"turnos": 9, "valor": 1}
			_emitir("Carta %s: %s congelou e vai perder a próxima ação!" % [c.nome, inimigo.nome], "bom")
			if f > 1.0:
				inimigo.buffs.debuff_atk = {"turnos": 2, "valor": 0.2}
				_emitir("O frio também enfraquece %s." % inimigo.nome, "bom")
		"dreno":
			a.buffs.dreno = {"turnos": t, "valor": minf(0.8, v)}
			_emitir("Carta %s: raízes ligam %s à vida do inimigo." % [c.nome, a.nome], "bom")
		"veneno":
			inimigo.buffs.veneno = {"turnos": t, "valor": v}
			inimigo.buffs.debuff_def = {"turnos": t, "valor": minf(0.5, float(c.get("defesa", 0.3)) * f)}
			_emitir("Carta %s: %s foi envenenado e perdeu defesa!" % [c.nome, inimigo.nome], "bom")


func usar_carta() -> void:
	if not pode_usar_carta():
		return
	var c := carta()
	mana -= int(c.custo)
	carta_usada_no_turno = true
	var a := mistico_ativo()
	# combos: corrente arcana (cartas em turnos seguidos) e carta do mesmo elemento da criatura
	corrente = mini(corrente + 1, 3) if _turno_ultima_carta == turno - 1 else 0
	_turno_ultima_carta = turno
	var forca := 1.0 + 0.1 * corrente
	if corrente > 0:
		_emitir("Corrente arcana ×%d: a carta fica %d%% mais forte." % [corrente + 1, corrente * 10], "sistema")
	var el_carta := String(c.get("elemento", ""))
	if el_carta != "" and el_carta in a.elementos and c.efeito != "supremo":
		forca *= 1.5
		_emitir("Combo de elemento! %s e a carta vibram juntos." % a.nome, "sistema")
	match c.efeito:
		"chama", "mare", "escudo", "vento", "congelar", "dreno", "veneno":
			_efeito_elemental(c.efeito, c, forca)
		"supremo":
			supremo_usado = true
			_emitir("GOLPE SUPREMO: %s!" % c.nome, "sistema")
			_aplicar_golpe(a, inimigo, {"nome": c.nome, "elemento": el_carta, "poder": int(c.poder), "supremo": true}, true)
			if not inimigo.caido() and String(c.get("extra", "")) != "":
				_efeito_elemental(String(c.extra), c, 1.0)
		"buff_atk", "buff_def":
			a.buffs[c.efeito] = {"turnos": c.turnos, "valor": c.valor}
			_emitir("Carta %s: %s ficou mais %s!" % [c.nome, a.nome, "forte" if c.efeito == "buff_atk" else "resistente"], "bom")
		"debuff_atk":
			inimigo.buffs.debuff_atk = {"turnos": c.turnos, "valor": c.valor}
			_emitir("Carta %s: %s enfraqueceu!" % [c.nome, inimigo.nome], "bom")
		"cura":
			var v := roundi(a.hp_max * c.valor)
			a.hp = mini(a.hp_max, a.hp + v)
			_emitir("Carta %s: %s recuperou %d HP." % [c.nome, a.nome, v], "bom")
		"reforco":
			var reserva: Array = []
			for i in time.size():
				if i != ativo and not time[i].caido():
					reserva.append(time[i])
			if reserva.is_empty():
				_emitir("Não há Místicos na reserva para ajudar.", "ruim")
			else:
				var r: Mistico = reserva[rng.randi_range(0, reserva.size() - 1)]
				_emitir("%s veio de reforço!" % r.nome, "bom")
				_aplicar_golpe(r, inimigo, Dados.golpes[r.golpes[0]], true, c.valor)
		"fusao":
			var melhor := "fogo"
			for e in Dados.elementos:
				if e != "neutro" and Dados.multiplicador(e, inimigo.elementos) > Dados.multiplicador(melhor, inimigo.elementos):
					melhor = e
			a.buffs.fusao = {"turnos": c.turnos, "valor": 0, "elemento": melhor}
			_emitir("Carta %s: %s fundiu seu poder com %s!" % [c.nome, a.nome, Dados.nome_elemento(melhor)], "bom")
		"prisao":
			aprisionado = true
			_emitir("Carta %s: um selo envolve %s…" % [c.nome, inimigo.nome], "bom")
	# Carta usada só volta ao deck depois da batalha (GDD 5.1).
	carta_atual = ""
	_comprar()
	_verificar()


func descartar_carta() -> void:
	if estado != Estado.AGUARDANDO_JOGADOR or carta_atual == "" or descartes <= 0 or carta_usada_no_turno:
		return
	_emitir("Você descartou %s. Ela não volta nesta batalha." % carta().nome, "info")
	descartes -= 1
	carta_atual = ""
	_comprar()


func _comprar() -> void:
	carta_atual = deck.pop_front() if not deck.is_empty() else ""


# ---------------------------------------------------------------- captura

func chance_captura(selo_id: String) -> float:
	if guiada:
		return 1.0
	var base: float = Dados.config_cartas.captura_base[inimigo.raridade]
	return minf(0.95, base * Dados.config_cartas.selos[selo_id].multiplicador)


## Retorna "capturado", "escapou" ou "fugiu".
func tentar_captura(selo_id: String) -> String:
	if estado != Estado.CAPTURA:
		return ""
	var selo: Dictionary = Dados.config_cartas.selos[selo_id]
	if rng.randf() < chance_captura(selo_id):
		_emitir("O %s brilhou… %s foi capturado!" % [selo.nome, inimigo.nome], "sistema")
		_mudar_estado(Estado.CAPTURADO)
		return "capturado"
	falhas_captura += 1
	if falhas_captura >= int(Dados.config_cartas.captura_max_tentativas):
		_emitir("%s se libertou e fugiu!" % inimigo.nome, "ruim")
		_mudar_estado(Estado.FUGIU)
		return "fugiu"
	_emitir("%s escapou do selo! (%d/%d)" % [inimigo.nome, falhas_captura, Dados.config_cartas.captura_max_tentativas], "ruim")
	return "escapou"


func desistir_captura() -> void:
	if estado == Estado.CAPTURA:
		_mudar_estado(Estado.FUGIU)


# ---------------------------------------------------------------- util

func _mudar_estado(e: Estado) -> void:
	estado = e
	estado_mudou.emit(Estado.keys()[e])


func _emitir(t: String, tipo: String) -> void:
	evento.emit(t, tipo)


func _embaralhar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
