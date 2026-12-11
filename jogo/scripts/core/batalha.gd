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
	mistico_ativo().passar_turno_buffs()
	inimigo.passar_turno_buffs()
	if carta_atual == "":
		_comprar()
	jogador_primeiro = true if guiada else rng.randf() < 0.5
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
	var dano := maxi(1, roundi(r.dano * escala))
	if guiada and alvo != inimigo:
		dano = clampi(dano, 0, alvo.hp - 1)
	alvo.hp = maxi(0, alvo.hp - dano)
	golpe_elemento.emit(r.elemento, alvo == inimigo)
	golpe_acertou.emit(alvo == inimigo, dano, r.mult, alvo.hp, alvo.hp_max)
	var txt := "%s usou %s e causou %d de dano." % [atac.nome, g.nome, dano]
	if r.elemento != g.elemento:
		txt = "%s usou %s (fundido com %s) e causou %d de dano." % [atac.nome, g.nome, Dados.nome_elemento(r.elemento), dano]
	if r.mult > 1.0:
		txt += " É super eficaz!"
	elif r.mult < 1.0:
		txt += " Não é muito eficaz…"
	_emitir(txt, "info" if do_jogador else "ruim")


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
	return estado == Estado.AGUARDANDO_JOGADOR and carta_atual != "" and not carta_usada_no_turno and mana >= int(carta().custo)


func usar_carta() -> void:
	if not pode_usar_carta():
		return
	var c := carta()
	mana -= int(c.custo)
	carta_usada_no_turno = true
	var a := mistico_ativo()
	match c.efeito:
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
