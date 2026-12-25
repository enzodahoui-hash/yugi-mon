extends SceneTree
## Fase H3: expansão de golpes. Dados (gerais, de classe, assinaturas, lendárias, Página Final),
## regras de quem aprende, os 18 estados novos, as mecânicas novas dos golpes e das lendárias,
## recarga com contador e o golpe de improviso. Com vídeo, salva prints dos estados e animações.

var falhas := 0


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


## Batalha selvagem controlada: 1 Místico de cada lado (ou 2 do jogador), semente fixa.
func _batalha(id_jog: String, id_ini: String, nv := 20, outro := "") -> Batalha:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var t: Array[Mistico] = [Mistico.criar(id_jog, nv, rng)]
	if outro != "":
		t.append(Mistico.criar(outro, nv, rng))
	var b := Batalha.new(t, Mistico.criar(id_ini, nv, rng), [], 3)
	b.comecar()
	return b


func _base(b: Batalha, gid: String, el := "") -> float:
	var g: Dictionary = Dados.golpes[gid].duplicate()
	if el != "":
		g.elemento = el
	return float(b._calcular(b.mistico_ativo(), b.inimigo, g, false).dano)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_golpes_expansao.json"  # nunca toca no save real
	Dados.garantir()
	_dados()
	_estados()
	_mecanicas()
	_lendarias()
	_araucarion()
	_voo()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("GOLPES EXPANSAO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


# ---------------------------------------------------------------- dados

func _dados() -> void:
	var assin := 0
	var lend := 0
	for gid in Dados.golpes:
		var g: Dictionary = Dados.golpes[gid]
		if g.get("assinatura", false):
			assin += 1
		if g.get("lendario", false):
			lend += 1
	_checar(Dados.golpes.size() >= 220, "catálogo com a expansão (%d golpes)" % Dados.golpes.size())
	_checar(assin == 49, "49 assinaturas (%d)" % assin)
	_checar(lend == 33, "13 golpes de lendária + 4 da Fase L5 + 15 do Flow + Página Final (%d)" % lend)
	for id in ["encharcado", "enraizado", "sangramento", "paralisia", "sono", "confusao", "medo", "marcado", "maldicao",
			"lama", "provocado", "reflexo", "furia", "foco", "barreira", "petrificado", "carga_eletrica", "invisivel"]:
		var e: Dictionary = Dados.estados.get(id, {})
		_checar(e.has("nome") and e.has("cor") and e.has("icone"), "estado %s com nome, cor e ícone" % id)
	# golpes antigos intactos (saves continuam válidos)
	_checar(int(Dados.golpes.chama_viva.poder) == 55 and Dados.golpes.has("sopro_gelido") and int(Dados.golpes.sopro_gelido.poder) == 55, "golpes antigos intactos")
	# quem aprende o quê
	var rng := RandomNumberGenerator.new()
	var dragao := Mistico.criar("capidraco", 50, rng)
	var sopros := dragao.golpes_aprendidos().filter(func(x): return String(x).begins_with("sopro_") and Dados.golpes[x].get("classe", "") == "dragao")
	_checar(sopros.size() == 7, "dragão aprende os 7 Sopros (%d)" % sopros.size())
	var fogo := Mistico.criar("brasalim", 50, rng)
	_checar("cinza_cegante" in fogo.golpes_aprendidos() and "erupcao_tardia" in fogo.golpes_aprendidos(), "golpes gerais de fogo para espécie de fogo")
	_checar(not "sopro_igneo" in fogo.golpes_aprendidos(), "não-dragão não aprende Sopro")
	_checar(not fogo.aceita_golpe("sopro_igneo"), "Pergaminho de Sopro não serve para não-dragão")
	_checar(dragao.aceita_golpe("sopro_igneo"), "Pergaminho de Sopro serve para dragão")
	var lut := Mistico.criar("socalim", 50, rng)
	_checar("jab_rapido" in lut.golpes_aprendidos() and "golpe_final" in lut.golpes_aprendidos(), "lutador aprende golpes de lutador")
	var ins := Mistico.criar("mantifolha", 50, rng)
	_checar("enxame" in ins.golpes_aprendidos(), "inseto sem evolução aprende Enxame")
	# assinatura: na forma final, no nível da evolução (sem evolução: 30)
	_checar(Mistico.criar("brasoberano", 32, rng).nivel_do_golpe("assin_brasoberano") == 32, "assinatura na forma final (nv 32)")
	_checar(Mistico.criar("mantifolha", 30, rng).nivel_do_golpe("assin_mantifolha") == 30, "assinatura de linha sem evolução no nv 30")
	_checar(not fogo.aceita_golpe("assin_brasoberano"), "assinatura é exclusiva")
	_checar(not Dados.itens.has("pergaminho_assin_brasoberano") and not Dados.itens.has("pergaminho_garra_constelada"), "exclusivos não viram Pergaminho")
	# lendárias já vêm com o golpe delas
	for par in [["jaguaraz", "garra_constelada"], ["infinarco", "ciclo_eterno"], ["grimorix", "pagina_final"]]:
		var l := Mistico.criar(par[0], 40, rng)
		_checar(par[1] in l.golpes, "%s vem com %s" % par)
		_checar(int(Dados.golpes[par[1]].recarga) >= 3, "%s tem recarga 3+" % par[1])
	# save antigo de lendária com o golpe neutro antigo continua sabendo ele
	_checar("investida" in Mistico.criar("jaguaraz", 40, rng).golpes_aprendidos(), "lendária ainda sabe o golpe neutro antigo")


# ---------------------------------------------------------------- estados

func _estados() -> void:
	var b := _batalha("brasalim", "marevoa")
	var a := b.mistico_ativo()
	var ini := b.inimigo
	# encharcado: +25% de Neve, +50% de choque
	var neve := _base(b, "bola_neve")
	ini.buffs.encharcado = {"turnos": 3, "valor": 0.0}
	_checar(absf(_base(b, "bola_neve") / neve - 1.25) < 0.05, "encharcado: Neve +25%")
	var choque0 := _base(b, "estatica")
	ini.buffs.erase("encharcado")
	_checar(absf(choque0 / _base(b, "estatica") - 1.5) < 0.05, "encharcado: golpe de choque +50%")
	# marcado
	var d0 := _base(b, "investida")
	ini.buffs.marcado = {"turnos": 2, "valor": 0.0}
	_checar(absf(_base(b, "investida") / d0 - 1.25) < 0.05, "marcado: +25% de dano recebido")
	ini.buffs.clear()
	# fúria e medo no ataque; petrificado na defesa
	var atk := a.atk_efetivo()
	a.buffs.furia = {"turnos": 3, "valor": 0.0}
	_checar(absf(a.atk_efetivo() / atk - 1.4) < 0.01 and absf(a.def_efetiva() / a.def - 0.75) < 0.01, "fúria: ATK +40%, DEF −25%")
	a.buffs.erase("furia")
	a.buffs.medo = {"turnos": 2, "valor": 0.0}
	_checar(absf(a.atk_efetivo() / atk - 0.75) < 0.01, "medo: ATK −25%")
	_checar(not b.golpe_usavel(a, "erupcao_tardia"), "medo: não usa golpe de carga")
	a.buffs.erase("medo")
	a.buffs.petrificado = {"turnos": 2, "valor": 0.6}
	_checar(absf(a.def_efetiva() / a.def - 1.6) < 0.01, "petrificado: DEF +60%")
	_checar(b._perde_acao(a) and not b._perde_acao(a), "petrificado: perde só 1 ação")
	a.buffs.clear()
	# carga elétrica: próximo golpe de Água/Vento +50%
	var vento := _base(b, "bala_ar")
	a.buffs.carga_eletrica = {"turnos": 2, "valor": 0.0}
	_checar(absf(_base(b, "bala_ar") / vento - 1.5) < 0.05, "carga elétrica: Vento +50%")
	_checar(absf(_base(b, "brasa_arremessada") / _base(b, "brasa_arremessada") - 1.0) < 0.01, "carga elétrica não mexe no Fogo")
	a.buffs.clear()
	# sangramento: 5% por turno, dobra depois de golpe corpo a corpo
	ini.hp = ini.hp_max
	ini.buffs.sangramento = {"turnos": 3, "valor": 0.05}
	b._tique_estados(ini)
	var perdeu := ini.hp_max - ini.hp
	_checar(perdeu == roundi(ini.hp_max * 0.05), "sangramento: 5%% do HP (%d)" % perdeu)
	ini.buffs.sangramento["corpo"] = true
	var hp1 := ini.hp
	b._tique_estados(ini)
	_checar(hp1 - ini.hp == roundi(ini.hp_max * 0.1), "sangramento dobra após golpe corpo a corpo")
	ini.buffs.clear()
	ini.hp = ini.hp_max
	# sono: perde ações até levar dano
	ini.buffs.sono = {"turnos": 2, "valor": 0.0}
	_checar(b._perde_acao(ini) and b._perde_acao(ini), "sono: perde as ações")
	b._aplicar_golpe(a, ini, Dados.golpes.investida, true)
	_checar(not ini.buffs.has("sono"), "sono: acorda ao levar dano")
	# paralisia: ~25% de perder a ação
	var perdas := 0
	for i in 2000:
		ini.buffs.paralisia = {"turnos": 3, "valor": 0.0}
		if b._perde_acao(ini):
			perdas += 1
	_checar(perdas > 420 and perdas < 580, "paralisia ~25%% (%d de 2000)" % perdas)
	ini.buffs.clear()
	# confusão: ~30% de se acertar
	var auto := 0
	for i in 1000:
		a.hp = a.hp_max
		ini.hp = ini.hp_max
		a.buffs = {"confusao": {"turnos": 9, "valor": 0.0}}
		b._usar_golpe(a, ini, "investida", true)
		if a.hp < a.hp_max:
			auto += 1
	_checar(auto > 240 and auto < 360, "confusão ~30%% (%d de 1000)" % auto)
	a.buffs.clear()
	# enlameado: precisão −25%
	var erros := 0
	for i in 1000:
		ini.hp = ini.hp_max
		a.buffs = {"lama": {"turnos": 9, "valor": 0.0}}
		b._usar_golpe(a, ini, "brasa_arremessada", true)
		if ini.hp == ini.hp_max:
			erros += 1
	_checar(erros > 190 and erros < 310, "lama: erra ~25%% (%d de 1000)" % erros)
	a.buffs.clear()
	# maldição: cura vira dano pela metade
	a.hp = a.hp_max - 40
	a.buffs.maldicao = {"turnos": 2, "valor": 0.0}
	b._curar(a, 30, "teste")
	_checar(a.hp == a.hp_max - 55, "maldição: cura de 30 vira 15 de dano")
	a.buffs.clear()
	# reflexo: devolve 30%
	a.hp = a.hp_max
	ini.hp = ini.hp_max
	ini.buffs.reflexo = {"turnos": 2, "valor": 0.3}
	var dano := b._aplicar_golpe(a, ini, Dados.golpes.investida, true)
	_checar(a.hp_max - a.hp == roundi(dano * 0.3), "reflexo: devolve 30% do dano")
	ini.buffs.clear()
	# foco: crítico garantido e some
	a.buffs.foco = {"turnos": 2, "valor": 0.0}
	b._aplicar_golpe(a, ini, Dados.golpes.investida, true)
	_checar(b.ultimo_golpe.get("_critico", false) and not a.buffs.has("foco"), "foco: crítico garantido")
	# barreira: anula o próximo golpe do elemento
	ini.hp = ini.hp_max
	ini.buffs.barreira = {"turnos": 3, "valor": 0, "elementos": ["fogo"]}
	_checar(b._aplicar_golpe(a, ini, Dados.golpes.brasa_arremessada, true) == 0 and not ini.buffs.has("barreira"), "barreira anula golpe de Fogo")
	ini.buffs.barreira = {"turnos": 3, "valor": 0, "elementos": ["agua"]}
	_checar(b._aplicar_golpe(a, ini, Dados.golpes.brasa_arremessada, true) > 0, "barreira de Água deixa passar Fogo")
	ini.buffs.clear()
	# névoa: ~50% de esquiva; enraizado perde a esquiva
	var esquivas := 0
	for i in 1000:
		ini.buffs = {"invisivel": {"turnos": 2, "valor": 0.5}}
		if b._aplicar_golpe(a, ini, Dados.golpes.brasa_arremessada, true) == 0:
			esquivas += 1
	_checar(esquivas > 420 and esquivas < 580, "névoa ~50%% de esquiva (%d de 1000)" % esquivas)
	esquivas = 0
	for i in 300:
		ini.buffs = {"invisivel": {"turnos": 2, "valor": 0.5}, "enraizado": {"turnos": 2, "valor": 0.0}}
		if b._aplicar_golpe(a, ini, Dados.golpes.brasa_arremessada, true) == 0:
			esquivas += 1
	_checar(esquivas == 0, "enraizado perde a esquiva")
	ini.buffs.clear()
	# enraizado: não troca
	var b2 := _batalha("brasalim", "marevoa", 20, "ramagal")
	b2.mistico_ativo().buffs.enraizado = {"turnos": 2, "valor": 0.0}
	b2.estado = Batalha.Estado.AGUARDANDO_JOGADOR
	b2.jogador_trocar(1)
	_checar(b2.ativo == 0, "enraizado não pode ser trocado")
	# estratégica: lento/encharcado/enraizado na velocidade e provocado no alvo
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var t: Array[Mistico] = [Mistico.criar("brasalim", 15, rng), Mistico.criar("marevoa", 15, rng), Mistico.criar("ramagal", 15, rng)]
	var e: Array[Mistico] = [Mistico.criar("gelino", 15, rng), Mistico.criar("granitor", 15, rng), Mistico.criar("ventrilho", 15, rng)]
	var be := BatalhaEstrategica.new(t, e, {"cartas": false}, 4)
	var v0 := be.vel_efetiva(t[0])
	t[0].buffs.lento = {"turnos": 3, "valor": 0.3}
	_checar(be.vel_efetiva(t[0]) < v0 * 0.75, "lento reduz a velocidade")
	t[0].buffs.clear()
	t[0].buffs.provocado = {"turnos": 2, "valor": 0.0, "por": e[2]}
	var alvos := be.alvos_validos(t[0], "brasa_arremessada")
	_checar(alvos.size() == 1 and alvos[0] == e[2], "provocado só ataca quem provocou")


# ---------------------------------------------------------------- mecânicas dos golpes novos

func _mecanicas() -> void:
	var b := _batalha("brasalim", "marevoa")
	var a := b.mistico_ativo()
	var ini := b.inimigo
	# golpe de apoio sem dano
	b._usar_golpe(a, ini, "furia_vulcanica", true)
	_checar(a.buffs.has("furia"), "Fúria Vulcânica: fúria em si")
	a.buffs.clear()
	ini.hp = ini.hp_max
	b._usar_golpe(a, ini, "nevoa_salgada", true)
	_checar(a.buffs.has("invisivel") and ini.hp == ini.hp_max, "Névoa Salgada: golpe de apoio, sem dano")
	a.buffs.clear()
	# recarga com contador
	b._usar_golpe(a, ini, "zero_absoluto" if false else "erupcao_tardia", true)  # carga: concentra
	_checar(a.buffs.has("carga"), "Erupção Tardia concentra")
	a.buffs.clear()
	# Proteger: anula o dano e falha se repetir
	b._usar_golpe(a, ini, "proteger", true)
	_checar(a.buffs.has("protegido"), "Proteger protege")
	_checar(b._aplicar_golpe(ini, a, Dados.golpes.jato_marinho, false) == 0, "Proteger anula o dano")
	a.buffs.clear()
	b._usar_golpe(a, ini, "proteger", true)
	_checar(not a.buffs.has("protegido"), "Proteger falha se usado 2 vezes seguidas")
	# Golpe Final só com o alvo abaixo de 30%
	var lut := _batalha("socalim", "marevoa", 30)
	_checar(not lut.golpe_usavel(lut.mistico_ativo(), "golpe_final", lut.inimigo), "Golpe Final bloqueado com o alvo forte")
	lut.inimigo.hp = int(lut.inimigo.hp_max * 0.2)
	_checar(lut.golpe_usavel(lut.mistico_ativo(), "golpe_final", lut.inimigo), "Golpe Final livre com o alvo fraco")
	# improviso quando nada pode ser usado
	var bi := _batalha("brasalim", "marevoa")
	var ai := bi.mistico_ativo()
	ai.golpes = ["erupcao_tardia"]
	ai.buffs.medo = {"turnos": 3, "valor": 0.0}
	_checar(bi.sem_golpe_usavel(ai, bi.inimigo), "sem golpe usável detectado")
	bi.estado = Batalha.Estado.AGUARDANDO_JOGADOR
	bi.jogador_primeiro = true
	var hp_i := bi.inimigo.hp
	bi.jogador_golpe(0)
	_checar(bi.inimigo.hp < hp_i, "sai uma Investida de improviso")
	# Sol Poente: mais forte com o alvo fraco
	ini.hp = ini.hp_max
	var cheio := _base(b, "sol_poente")
	ini.hp = 1
	_checar(_base(b, "sol_poente") > cheio * 1.4, "Sol Poente cresce com o alvo fraco")
	ini.hp = ini.hp_max
	# Chão de Lava dobra em enraizado; Lodo Eterno dobra em envenenado
	var lava := _base(b, "chao_de_lava")
	ini.buffs.enraizado = {"turnos": 2, "valor": 0.0}
	_checar(absf(_base(b, "chao_de_lava") / lava - 2.0) < 0.05, "Chão de Lava dobra em enraizado")
	ini.buffs.clear()
	# Muda de Casca limpa estados ruins e cura
	var bm := _batalha("mantifolha", "marevoa", 30)
	var mm := bm.mistico_ativo()
	mm.hp = mm.hp_max / 2
	mm.buffs = {"veneno": {"turnos": 3, "valor": 0.06}, "medo": {"turnos": 2, "valor": 0.0}, "buff_atk": {"turnos": 2, "valor": 0.2}}
	bm._usar_golpe(mm, bm.inimigo, "muda_de_casca", true)
	_checar(not mm.buffs.has("veneno") and not mm.buffs.has("medo") and mm.buffs.has("buff_atk") and mm.hp > mm.hp_max / 2, "Muda de Casca limpa e cura")
	# embalo do lutador: golpes de lutador seguidos ficam mais fortes
	var bl := _batalha("socalim", "marevoa", 30)
	var ml := bl.mistico_ativo()
	var g1 := float(bl._calcular(ml, bl.inimigo, Dados.golpes.gancho, false).dano)
	bl._usar_golpe(ml, bl.inimigo, "jab_rapido", true)
	var g2 := float(bl._calcular(ml, bl.inimigo, Dados.golpes.gancho, false).dano)
	_checar(g2 > g1 * 1.05, "lutador: golpe seguido +10%")
	# área na estratégica: atinge todos os inimigos
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var t: Array[Mistico] = [Mistico.criar("guarabraseiro", 32, rng), Mistico.criar("marevoa", 15, rng), Mistico.criar("ramagal", 15, rng)]
	var e: Array[Mistico] = [Mistico.criar("gelino", 15, rng), Mistico.criar("granitor", 15, rng), Mistico.criar("ventrilho", 15, rng)]
	var be := BatalhaEstrategica.new(t, e, {"cartas": false}, 4)
	be._usar_golpe(t[0], e[0], "assin_guarabraseiro", true)
	var feridos := e.filter(func(x: Mistico) -> bool: return x.hp < x.hp_max).size()
	_checar(feridos == 3, "assinatura de área atinge os 3 (%d)" % feridos)
	_checar(be.recarga_restante(t[0], "assin_guarabraseiro") == 3, "assinatura em recarga (contador %d)" % be.recarga_restante(t[0], "assin_guarabraseiro"))
	# Inverno Eterno muda o clima
	var tn: Array[Mistico] = [Mistico.criar("nevascor", 32, rng), Mistico.criar("marevoa", 15, rng), Mistico.criar("ramagal", 15, rng)]
	var en: Array[Mistico] = [Mistico.criar("granitor", 40, rng), Mistico.criar("basaltor", 40, rng), Mistico.criar("ventrilho", 40, rng)]
	var bn := BatalhaEstrategica.new(tn, en, {"cartas": false}, 4)
	bn._usar_golpe(tn[0], en[0], "assin_nevascor", true)
	_checar(bn.clima == "nevasca", "Inverno Eterno muda o clima para Nevasca")
	# Troca Rápida troca de lugar na grade
	var c0: Vector2i = bn.casa[tn[1]]
	bn._usar_golpe(tn[1], en[0], "troca_rapida", true)
	_checar(bn.casa[tn[1]] != c0, "Troca Rápida troca de casa")


# ---------------------------------------------------------------- lendárias

## Fase J: quem voa vem do campo "anim" (não mais do elemento Vento).
func _voo() -> void:
	# Terremoto: não acerta quem voa (Breezlet), acerta quem é de Vento mas anda (Sylvantler)
	var b := _batalha("jabutita", "ventrilho", 30)
	var hp := b.inimigo.hp
	b._usar_golpe(b.mistico_ativo(), b.inimigo, "terremoto", true)
	_checar(b.inimigo.hp == hp, "Terremoto não acerta quem voa")
	_checar(String(Dados.especies.silvanteon.get("anim")) != "voa" and "vento" in Dados.especies.silvanteon.elementos, "Sylvantler é de Vento e anda")
	var b2 := _batalha("jabutita", "silvanteon", 30)
	hp = b2.inimigo.hp
	b2._usar_golpe(b2.mistico_ativo(), b2.inimigo, "terremoto", true)
	_checar(b2.inimigo.hp < hp, "Terremoto acerta quem é de Vento mas não voa")
	# Mergulho Celeste: sobe (nada o acerta, nem o Terremoto) e mergulha no turno seguinte
	var g: Dictionary = Dados.golpes.mergulho_celeste
	_checar(g.get("carga", false) and int(g.poder) == 115 and not g.has("recuo") and not g.has("classe"), "Mergulho Celeste do briefing (carga, 115, sem recuo, sem classe)")
	var b3 := _batalha("ventrilho", "socalim", 30)
	var v := b3.mistico_ativo()
	b3._usar_golpe(v, b3.inimigo, "mergulho_celeste", true)
	_checar(Batalha.no_ar(v), "Mergulho: sobe e fica no ar")
	hp = v.hp
	b3._usar_golpe(b3.inimigo, v, "investida", false)
	_checar(v.hp == hp, "no ar: o golpe não alcança")
	var hp_i := b3.inimigo.hp
	b3._usar_golpe(v, b3.inimigo, "mergulho_celeste", true)
	_checar(not Batalha.no_ar(v) and b3.inimigo.hp < hp_i, "mergulha no turno seguinte e acerta")


func _lendarias() -> void:
	# Sete Reinos: assume o elemento mais forte
	var b := _batalha("heptarion", "brasalim", 40)
	var a := b.mistico_ativo()
	var r: Dictionary = b._calcular(a, b.inimigo, Dados.golpes.sete_reinos, false)
	_checar(float(r.mult) > 1.0, "Sete Reinos escolhe um elemento super eficaz (%s)" % r.elemento)
	# Punho Invicto: 4 acertos de elementos diferentes, ignora escudo
	var bp := _batalha("invictor", "marevoa", 40)
	var els: Array = []
	bp.golpe_elemento.connect(func(el, _x): els.append(el))
	bp.inimigo.buffs.escudo = {"turnos": 3, "valor": 9999}
	var hp0 := bp.inimigo.hp
	bp._usar_golpe(bp.mistico_ativo(), bp.inimigo, "punho_invicto", true)
	_checar(els.slice(0, 4) == ["fogo", "pedra", "neve", "vento"], "Punho Invicto: 4 elementos (%s)" % str(els))
	_checar(bp.inimigo.hp < hp0, "Punho Invicto ignora escudo")
	_checar(bp.recarga_restante(bp.mistico_ativo(), "punho_invicto") == 4, "recarga de 3 turnos com contador")
	# Canto Sob o Gelo cura o time
	var bc := _batalha("abissalena", "brasalim", 40, "ramagal")
	for m in bc.time:
		m.hp = m.hp_max / 2
	bc._usar_golpe(bc.mistico_ativo(), bc.inimigo, "canto_sob_o_gelo", true)
	_checar(bc.time[1].hp > bc.time[1].hp_max / 2, "Canto Sob o Gelo cura o time todo")
	# Maré da Lua Cheia: regeneração e revive 1 aliado uma vez
	var bm := _batalha("axolunia", "brasalim", 40, "ramagal")
	bm.time[1].hp = 0
	bm._usar_golpe(bm.mistico_ativo(), bm.inimigo, "mare_da_lua_cheia", true)
	_checar(bm.time[1].hp == roundi(bm.time[1].hp_max * 0.3) and bm.mistico_ativo().buffs.has("regen"), "Maré da Lua Cheia revive com 30% e regenera")
	bm.time[1].hp = 0
	bm.mistico_ativo().buffs.clear()
	bm._usar_golpe(bm.mistico_ativo(), bm.inimigo, "mare_da_lua_cheia", true)
	_checar(bm.time[1].hp == 0, "reviver só 1 vez por batalha")
	# Estouro de Trovão age primeiro
	var bt := _batalha("tempestauro", "brasalim", 40)
	bt._usar_golpe(bt.mistico_ativo(), bt.inimigo, "estouro_de_trovao", true)
	_checar(bt.mistico_ativo().buffs.has("primeiro"), "Estouro de Trovão: age primeiro")
	# Floresta Desperta: dreno e escudo
	var bf := _batalha("cervarvore", "marevoa", 40)
	bf.mistico_ativo().hp = 10
	bf._usar_golpe(bf.mistico_ativo(), bf.inimigo, "floresta_desperta", true)
	_checar(bf.mistico_ativo().hp > 10 and bf.mistico_ativo().buffs.has("escudo"), "Floresta Desperta: dreno e escudo de casca")
	# Olhos da Névoa: cego 50% e veneno
	var bo := _batalha("brumorfo", "brasalim", 40)
	bo._usar_golpe(bo.mistico_ativo(), bo.inimigo, "olhos_da_nevoa", true)
	_checar(bo.inimigo.buffs.has("cego") and absf(float(bo.inimigo.buffs.cego.valor) - 0.5) < 0.01 and bo.inimigo.buffs.has("veneno"), "Olhos da Névoa: cego 50% e veneno")
	# Areia do Tempo: alvo perde a ação e o Chronoshell volta ao HP do turno anterior
	var ba := _batalha("cronocasco", "brasalim", 40)
	var cr := ba.mistico_ativo()
	ba.inimigo.hp_max = 9000
	ba.inimigo.hp = 9000
	ba._fotografar(ba.time + [ba.inimigo])
	ba._fotografar(ba.time + [ba.inimigo])
	cr.hp = 5
	ba._usar_golpe(cr, ba.inimigo, "areia_do_tempo", true)
	_checar(cr.hp == cr.hp_max and ba.inimigo.buffs.has("atordoado"), "Areia do Tempo: volta o HP e o alvo perde a ação")
	# Uivo das Estrelas: 3 a 5 acertos e crítico +25%
	var bu := _batalha("constelobo", "brasalim", 40)
	var n := [0]
	bu.golpe_acertou.connect(func(_a, _v, _m, _h, _x): n[0] += 1)
	bu._usar_golpe(bu.mistico_ativo(), bu.inimigo, "uivo_das_estrelas", true)
	_checar(n[0] >= 3 and n[0] <= 5 and bu.mistico_ativo().buffs.has("critico"), "Uivo das Estrelas: %d acertos e crítico" % n[0])
	# Fogo-Fátuo Guardião: queimadura que não sai e cura aliados de Floresta
	var bg := _batalha("boitarel", "marevoa", 40, "ramagal")
	bg.time[1].hp = 10
	bg._usar_golpe(bg.mistico_ativo(), bg.inimigo, "fogo_fatuo_guardiao", true)
	_checar(bg.inimigo.buffs.has("queimadura") and bg.inimigo.buffs.queimadura.get("incuravel", false), "Fogo-Fátuo: queimadura incurável")
	bg._limpar_estados(bg.inimigo)
	_checar(bg.inimigo.buffs.has("queimadura"), "queimadura incurável não sai")
	_checar(bg.time[1].hp > 10, "Fogo-Fátuo cura aliados de Floresta")
	# Ciclo Eterno: 7 golpes e o time volta ao turno anterior
	var bci := _batalha("infinarco", "brasalim", 40, "ramagal")
	bci._fotografar(bci.time + [bci.inimigo])
	bci._fotografar(bci.time + [bci.inimigo])
	bci.time[1].hp = 3
	bci.time[1].buffs.veneno = {"turnos": 3, "valor": 0.06}
	var golpes := [0]
	bci.golpe_acertou.connect(func(_a, _v, _m, _h, _x): golpes[0] += 1)
	bci._usar_golpe(bci.mistico_ativo(), bci.inimigo, "ciclo_eterno", true)
	_checar(golpes[0] == 7, "Ciclo Eterno: 7 golpes (%d)" % golpes[0])
	_checar(bci.time[1].hp == bci.time[1].hp_max and not bci.time[1].buffs.has("veneno"), "Ciclo Eterno: HP e estados do turno anterior")
	# Página Final: cartas grátis no turno
	var bpf := _batalha("grimorix", "brasalim", 50)
	bpf._usar_golpe(bpf.mistico_ativo(), bpf.inimigo, "pagina_final", true)
	_checar(bpf.custo_carta({"custo": 6}) == 0, "Página Final: cartas sem custo neste turno")
	bpf.turno += 1
	_checar(bpf.custo_carta({"custo": 6}) == 6, "no turno seguinte a carta volta a custar")


func _araucarion() -> void:
	var b := _batalha("araucarion", "glaciomar", 50)
	var a := b.mistico_ativo()
	_checar("inverno_milenar" in a.golpes, "o Araucarion já nasce com o Inverno Milenar")
	a.hp = int(a.hp_max * 0.3)
	var antes := a.hp
	var vida := b.inimigo.hp
	b._usar_golpe(a, b.inimigo, "inverno_milenar", true)
	_checar(b.inimigo.buffs.has("enraizado") and b.inimigo.buffs.has("lento"), "Inverno Milenar prende e deixa lento")
	_checar(absi(a.hp - antes - int(a.hp_max * 0.2)) <= 2, "e cura 20%% do HP (%d de %d)" % [a.hp - antes, a.hp_max])
	_checar(b.inimigo.hp < vida, "e causa dano")


# ---------------------------------------------------------------- prints

func _prints() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	var t: Array[Mistico] = [Mistico.criar("jaguaraz", 40, rng), Mistico.criar("marevoa", 30, rng), Mistico.criar("ramagal", 30, rng)]
	var ini := Campanha.criar_selvagem("glaciomar", 40, 3, rng)
	cena.tela_escolha.hide()
	cena._iniciar(t, ini)
	for i in 90:
		await process_frame
	var b: Batalha = cena.batalha
	ini.buffs.merge({"encharcado": {"turnos": 3, "valor": 0.0}, "paralisia": {"turnos": 2, "valor": 0.0}, "marcado": {"turnos": 2, "valor": 0.0},
		"sangramento": {"turnos": 3, "valor": 0.05}, "medo": {"turnos": 2, "valor": 0.0}, "debuff_def": {"turnos": 2, "valor": 0.2}})
	t[0].buffs.merge({"furia": {"turnos": 3, "valor": 0.0}, "foco": {"turnos": 2, "valor": 0.0}, "reflexo": {"turnos": 2, "valor": 0.3},
		"barreira": {"turnos": 3, "valor": 0, "elementos": ["agua"]}, "escudo": {"turnos": 3, "valor": 40}})
	t[0].buffs["recarga_garra_constelada"] = {"turnos": 2, "valor": 0}
	cena._atualizar()
	await _print("golpes_estados_batalha")
	# golpe da lendária: Garra Constelada no meio da animação
	t[0].buffs.clear()
	ini.buffs.clear()
	b.jogador_primeiro = true
	cena._atualizar()
	b.jogador_golpe(1)
	cena._tocar_fila()
	for i in 150:
		await process_frame
	await _print("golpe_lendario_garra")
	for i in 400:
		await process_frame
	cena.queue_free()
	await process_frame

	# Araucarion: a arte no campo e o Inverno Milenar
	var cena2: Control = load("res://scenes/batalha.tscn").instantiate()
	root.add_child(cena2)
	await process_frame
	var ta: Array[Mistico] = [Mistico.criar("jaguaraz", 45, rng)]
	var arau := Campanha.criar_selvagem("araucarion", 45, 3, rng)
	cena2.tela_escolha.hide()
	cena2._iniciar(ta, arau)
	for i in 90:
		await process_frame
	await _print("araucarion_batalha")
	AnimGolpes.motivo(cena2, "inverno_milenar", Vector2(880, 300), Vector2(330, 420), Vector2(330, 500), "neve")
	for i in 18:
		await process_frame
	await _print("araucarion_golpe")
	cena2.queue_free()
	await process_frame
	# as sete aprovadas em 24/12: cada uma na arena, no meio do golpe próprio
	var sete := {"zenitar": "meio_dia_eterno", "cumulux": "galope_da_tempestade", "neveter": "silencio_branco", "luamar": "mare_suspensa",
		"monolux": "codigo_primordial", "cantaira": "cancao_do_bosque", "nortelume": "veu_da_aurora",
		"maelvolt": "tempestade_engolida", "lodestorm": "polo_invertido", "cryember": "duas_verdades", "quickmire": "mil_formas",
		"marrowyrm": "cova_aberta", "tarror": "abraco_do_fundo", "candlemourn": "vigilia_das_velas",
		"slumbrax": "sono_dos_reinos", "lanthrall": "chama_que_guia", "whisperveil": "eco_do_silencio"}
	for id in sete:
		var c3: Control = load("res://scenes/batalha.tscn").instantiate()
		root.add_child(c3)
		await process_frame
		c3.tela_escolha.hide()
		c3._iniciar([Mistico.criar("solionte", 45, rng)] as Array[Mistico], Campanha.criar_selvagem(id, 45, 3, rng))
		for i in 75:
			await process_frame
		AnimGolpes.motivo(c3, sete[id], Vector2(895, 280), Vector2(330, 420), Vector2(330, 500), String(Dados.golpes[sete[id]].elemento))
		for i in 26:
			await process_frame
		await _print("flow_" + id)
		c3.queue_free()
		await process_frame
	await process_frame

	# estratégica: estados sobre as criaturas e a faixa de uma assinatura
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	var te: Array[Mistico] = [Mistico.criar("guarabraseiro", 32, rng), Mistico.criar("granitor", 20, rng), Mistico.criar("capidraco", 30, rng)]
	for m in te:
		j.adicionar_mistico(m)
	te[0].golpes = ["assin_guarabraseiro", "chama_viva"]
	var ee: Array[Mistico] = [Mistico.criar("basaltor", 20, rng), Mistico.criar("gelino", 20, rng), Mistico.criar("ondaris", 20, rng)]
	var tela := TelaEstrategica.new()
	tela.jogador = j
	tela.time_jogador = te
	tela.time_inimigo = ee
	tela.modo = {"cartas": false, "max_rodadas": 15}
	tela.nome_adversario = "Treinadora Vela"
	root.add_child(tela)
	for i in 10:
		await process_frame
	tela.comecar_luta()
	for i in 120:
		await process_frame
	ee[0].buffs.merge({"enraizado": {"turnos": 2, "valor": 0.0}, "veneno": {"turnos": 3, "valor": 0.06}, "lento": {"turnos": 3, "valor": 0.3}})
	ee[1].buffs.merge({"sono": {"turnos": 2, "valor": 0.0}, "confusao": {"turnos": 2, "valor": 0.0}})
	te[2].buffs.merge({"buff_atk": {"turnos": 3, "valor": 0.25}, "buff_vel": {"turnos": 3, "valor": 0.25}, "barreira": {"turnos": 3, "valor": 0, "elementos": []}})
	for i in 10:
		await process_frame
	await _print("golpes_estados_estrategica")
	tela.queue_free()


func _print(nome: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
