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
## Um golpe de carga começou (o atacante concentra energia neste turno).
signal golpe_carregando(do_jogador: bool, elemento: String)
## Cura (cartas, regeneração, dreno): a tela mostra o número verde e anima a barra.
signal hp_mudou(alvo_inimigo: bool, valor: int, hp_restante: int, hp_max: int)

enum Estado { AGUARDANDO_JOGADOR, TROCA_OBRIGATORIA, CAPTURA, CAPTURADO, FUGIU, DERROTA, VITORIA }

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
## Quem bateu e quem apanhou no último golpe (a tela estratégica usa para achar as criaturas).
var ultimo_atac: Mistico
var ultimo_alvo: Mistico
var ultimo_curado: Mistico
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
	if inimigo.buffs.has("primeiro") and not guiada:
		jogador_primeiro = false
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
	if _perde_acao(a):
		_fim_acao_jogador()
		return
	var gid: String = a.golpes[indice]
	if a.buffs.has("carga"):  # golpe concentrado no turno anterior: solta agora
		gid = String(a.buffs.carga.golpe)
	elif not golpe_pronto(a, gid):
		return
	_usar_golpe(a, inimigo, gid, true)
	_fim_acao_jogador()


## O golpe está livre? (golpes fortes com recarga esperam alguns turnos)
func golpe_pronto(m: Mistico, gid: String) -> bool:
	return not m.buffs.has("recarga_" + gid)


## Congelado ou atordoado: perde esta ação (e o estado acaba).
func _perde_acao(m: Mistico) -> bool:
	for k in ["congelado", "atordoado"]:
		if m.buffs.has(k):
			m.buffs.erase(k)
			_emitir("%s está %s e não consegue agir!" % [m.nome, "congelado" if k == "congelado" else "atordoado"], "bom" if _eh_ini(m) else "ruim")
			return true
	return false


## Usa um golpe com todas as mecânicas: carga, recarga, precisão, vários acertos, recuo,
## dreno, estados e mudanças de atributo.
func _usar_golpe(atac: Mistico, alvo: Mistico, gid: String, do_jogador: bool) -> void:
	var g: Dictionary = Dados.golpes[gid]
	if g.get("carga", false) and not atac.buffs.has("carga"):
		atac.buffs.carga = {"turnos": 3, "valor": 0, "golpe": gid}
		golpe_carregando.emit(do_jogador, String(g.elemento))
		_emitir("%s concentra energia para %s…" % [atac.nome, g.nome], "info" if do_jogador else "ruim")
		return
	atac.buffs.erase("carga")
	if int(g.get("recarga", 0)) > 0:
		atac.buffs["recarga_" + gid] = {"turnos": int(g.recarga) + 1, "valor": 0}
	if g.get("rapido", false):
		atac.buffs.primeiro = {"turnos": 2, "valor": 1}
	var prec := float(g.get("precisao", 1.0))
	if atac.buffs.has("cego"):
		prec -= float(atac.buffs.cego.valor)
	if not g.get("rapido", false) and rng.randf() > prec:
		ultimo_golpe = g
		_emitir("%s usou %s, mas errou!" % [atac.nome, g.nome], "bom" if not do_jogador else "ruim")
		return
	var n := 1
	if g.has("acertos"):
		n = rng.randi_range(int(g.acertos[0]), int(g.acertos[1]))
	var total := 0
	var hits := 0
	for i in n:
		if alvo.caido():
			break
		total += _aplicar_golpe(atac, alvo, g, do_jogador, 1.0, i, n)
		hits += 1
	if n > 1:
		_emitir("Acertou %d vezes! (%d de dano no total)" % [hits, total], "info" if do_jogador else "ruim")
	if total <= 0:
		return
	if float(g.get("dreno", 0.0)) > 0.0 and not atac.caido():
		_curar(atac, roundi(total * float(g.dreno)), "%s absorveu energia do golpe" % atac.nome)
	if float(g.get("recuo", 0.0)) > 0.0 and not atac.caido():
		var r := mini(roundi(total * float(g.recuo)), atac.hp - 1)
		if r > 0:
			atac.hp -= r
			ultimo_golpe = {"tique": true}
			ultimo_alvo = atac
			golpe_acertou.emit(_eh_ini(atac), r, 1.0, atac.hp, atac.hp_max)
			_emitir("%s sofreu %d de recuo." % [atac.nome, r], "ruim" if do_jogador else "bom")
	if g.has("estado") and not alvo.caido():
		var e: Dictionary = g.estado
		if rng.randf() < float(e.chance) and not alvo.buffs.has(e.id):
			alvo.buffs[e.id] = {"turnos": int(e.turnos), "valor": e.valor}
			var verbo: String = {"queimadura": "está queimando", "veneno": "foi envenenado", "congelado": "congelou",
				"atordoado": "ficou atordoado", "cego": "ficou ofuscado"}.get(e.id, e.id)
			_emitir("%s %s!" % [alvo.nome, verbo], "bom" if do_jogador else "ruim")
	if g.has("buff"):
		var b: Dictionary = g.buff
		var quem: Mistico = atac if b.alvo == "si" else alvo
		if not quem.caido():
			quem.buffs[b.stat] = {"turnos": int(b.turnos) + 1, "valor": maxf(float(b.valor), float(quem.buffs.get(b.stat, {}).get("valor", 0.0)))}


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
	if _perde_acao(inimigo):
		return
	var alvo := mistico_ativo()
	if inimigo.buffs.has("carga"):
		_usar_golpe(inimigo, alvo, String(inimigo.buffs.carga.golpe), false)
		_verificar()
		return
	var prontos: Array = []
	for gid in inimigo.golpes:
		if golpe_pronto(inimigo, gid):
			prontos.append(gid)
	if prontos.is_empty():
		prontos = inimigo.golpes.duplicate()
	var melhor: String = prontos[0]
	var melhor_dano := -1.0
	for gid in prontos:
		var g: Dictionary = Dados.golpes[gid]
		var d: float = _calcular(inimigo, alvo, g, false).dano * (float(g.acertos[0] + g.acertos[1]) / 2.0 if g.has("acertos") else 1.0)
		d *= float(g.get("precisao", 1.0)) * (0.6 if g.get("carga", false) else 1.0)
		if d > melhor_dano:
			melhor_dano = d
			melhor = gid
	if prontos.size() > 1 and rng.randf() < 0.25:  # às vezes varia o golpe
		melhor = prontos[rng.randi_range(0, prontos.size() - 1)]
	_usar_golpe(inimigo, alvo, melhor, false)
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
	var poder := float(g.poder)
	if g.get("desespero", false):  # até o dobro com pouco HP
		poder *= 1.0 + (1.0 - float(atac.hp) / maxf(1.0, float(atac.hp_max)))
	if g.get("contra", false) and atac.buffs.has("apanhou"):
		poder *= 1.6
	var defesa := float(alvo.def) if g.get("ignora_escudo", false) else alvo.def_efetiva()
	if g.get("ignora_escudo", false) and alvo.buffs.has("debuff_def"):
		defesa = alvo.def_efetiva()
	var dano := maxf(1.0, round(poder * (atac.atk_efetivo() / maxf(1.0, defesa)) * m * stab * variacao * 0.55))
	return {"dano": dano, "mult": m, "elemento": el}


func _aplicar_golpe(atac: Mistico, alvo: Mistico, g: Dictionary, do_jogador: bool, escala := 1.0, acerto := 0, de := 1) -> int:
	var r := _calcular(atac, alvo, g)
	ultimo_atac = atac
	ultimo_alvo = alvo
	ultimo_golpe = g.duplicate()
	ultimo_golpe["_i"] = acerto
	ultimo_golpe["_n"] = de
	if alvo.buffs.has("esquiva") and not g.get("rapido", false) and rng.randf() < float(alvo.buffs.esquiva.valor):
		_emitir("%s usou %s, mas %s se esquivou como o vento!" % [atac.nome, g.nome, alvo.nome], "bom" if not _eh_ini(alvo) else "ruim")
		return 0
	var dano := maxi(1, roundi(r.dano * escala * _mod_posicao(atac, alvo, g)))
	var chance_crit := float(g.get("critico", 0.0)) + (float(atac.buffs.critico.valor) if atac.buffs.has("critico") else 0.0) + _bonus_critico(atac)
	var critico := chance_crit > 0.0 and rng.randf() < chance_crit
	if critico:
		dano = roundi(dano * 1.5)
	ultimo_golpe["_critico"] = critico
	var absorvido := 0
	if alvo.buffs.has("escudo") and not g.get("ignora_escudo", false):
		absorvido = mini(dano, int(alvo.buffs.escudo.valor))
		dano -= absorvido
		alvo.buffs.escudo.valor = int(alvo.buffs.escudo.valor) - absorvido
		if int(alvo.buffs.escudo.valor) <= 0:
			alvo.buffs.erase("escudo")
	if guiada and not _eh_ini(alvo):
		dano = clampi(dano, 0, alvo.hp - 1)
	alvo.hp = maxi(0, alvo.hp - dano)
	if dano > 0:
		alvo.buffs.apanhou = {"turnos": 1, "valor": 0}
	golpe_elemento.emit(r.elemento, _eh_ini(alvo))
	golpe_acertou.emit(_eh_ini(alvo), dano, r.mult, alvo.hp, alvo.hp_max)
	var txt := "%s usou %s e causou %d de dano." % [atac.nome, g.nome, dano]
	if acerto > 0:
		txt = "  +%d de dano." % dano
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
	if acerto > 0 and r.mult != 1.0:
		txt = "  +%d de dano." % dano + (" Crítico!" if critico else "")
	_emitir(txt, "info" if do_jogador else "ruim")
	if atac.buffs.has("dreno") and dano > 0 and not atac.caido():
		_curar(atac, roundi(dano * float(atac.buffs.dreno.valor)), "%s drenou a vida do golpe" % atac.nome)
	return dano


## Este Místico é do lado inimigo? (a batalha estratégica tem vários inimigos)
func _eh_ini(m: Mistico) -> bool:
	return m == inimigo


## Chance extra de crítico (sinergias da batalha estratégica).
func _bonus_critico(_atac: Mistico) -> float:
	return 0.0


## Modificador de dano pela posição no campo (só a batalha estratégica usa).
func _mod_posicao(_atac: Mistico, _alvo: Mistico, _g: Dictionary) -> float:
	return 1.0


## Cura um Místico e avisa a tela (número verde e barra subindo).
func _curar(m: Mistico, v: int, motivo: String) -> void:
	v = mini(v, m.hp_max - m.hp)
	if v <= 0:
		return
	m.hp += v
	ultimo_curado = m
	hp_mudou.emit(_eh_ini(m), v, m.hp, m.hp_max)
	_emitir("%s: +%d HP." % [motivo, v], "bom")


## Queimadura, veneno e maré agem no começo de cada turno. True se a batalha saiu do fluxo.
func _efeitos_de_turno() -> bool:
	for m: Mistico in [inimigo, mistico_ativo()]:
		if m.caido():
			continue
		for k in ["queimadura", "veneno"]:
			if m.buffs.has(k):
				var d := maxi(1, roundi(m.hp_max * float(m.buffs[k].valor)))
				if guiada and not _eh_ini(m):
					d = clampi(d, 0, m.hp - 1)
				m.hp = maxi(0, m.hp - d)
				ultimo_golpe = {"tique": true}
				ultimo_alvo = m
				golpe_elemento.emit("fogo" if k == "queimadura" else "pantano", _eh_ini(m))
				golpe_acertou.emit(_eh_ini(m), d, 1.0, m.hp, m.hp_max)
				_emitir("%s %s e perdeu %d HP." % [m.nome, "queima" if k == "queimadura" else "sofre com o veneno", d], "bom" if _eh_ini(m) else "ruim")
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
func _efeito_elemental(efeito: String, c: Dictionary, f: float, quem: Mistico = null, alvo: Mistico = null) -> void:
	var a := quem if quem else mistico_ativo()
	var ini := alvo if alvo else inimigo
	var t := int(c.get("turnos", 3))
	var v := float(c.get("valor", 0.0)) * f
	match efeito:
		"chama":
			a.buffs.buff_atk = {"turnos": t, "valor": maxf(v, float(a.buffs.get("buff_atk", {}).get("valor", 0.0)))}
			a.buffs.critico = {"turnos": t, "valor": minf(0.6, float(c.get("critico", 0.25)) * f)}
			ini.buffs.queimadura = {"turnos": t, "valor": float(c.get("queima", 0.08)) * f}
			_emitir("Carta %s: %s arde em chamas (ATK e crítico sobem) e %s começa a queimar!" % [c.nome, a.nome, ini.nome], "bom")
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
			ini.buffs.congelado = {"turnos": 9, "valor": 1}
			_emitir("Carta %s: %s congelou e vai perder a próxima ação!" % [c.nome, ini.nome], "bom")
			if f > 1.0:
				ini.buffs.debuff_atk = {"turnos": 2, "valor": 0.2}
				_emitir("O frio também enfraquece %s." % ini.nome, "bom")
		"dreno":
			a.buffs.dreno = {"turnos": t, "valor": minf(0.8, v)}
			_emitir("Carta %s: raízes ligam %s à vida do ini." % [c.nome, a.nome], "bom")
		"veneno":
			ini.buffs.veneno = {"turnos": t, "valor": v}
			ini.buffs.debuff_def = {"turnos": t, "valor": minf(0.5, float(c.get("defesa", 0.3)) * f)}
			_emitir("Carta %s: %s foi envenenado e perdeu defesa!" % [c.nome, ini.nome], "bom")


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
			_aplicar_golpe(a, inimigo, {"nome": c.nome, "elemento": el_carta, "poder": int(c.poder), "supremo": true, "anim": String(c.get("anim", "varre")), "ignora_escudo": c.get("ignora_escudo", false)}, true)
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
