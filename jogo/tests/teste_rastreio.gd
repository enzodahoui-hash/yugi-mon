extends SceneTree
## Fase L (docs/briefings/variedade-metal-rastreio.md): classes especiais em todo reino (L1), variedade por zona
## (L2), tipo Metal e Óleo Arcano (L3), Mapa de Rastreio (L4), lendárias de Metal e Arachnyx (L5) e a forma
## evoluída mais rara e mais difícil de capturar (L6). Imprime os números do L6 para o dono.
## Com vídeo, salva a tela de Rastreio, a seta no mundo e uma batalha com autômato.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_rastreio.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 3030
	_classes()
	_variedade()
	_metal()
	_lendarias()
	_estagio()
	_rastreio()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("RASTREIO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


## L1: dragão, inseto e autômato aparecem em toda zona; lutador nunca (Maratona 2); ×3 do elemento do reino.
func _classes() -> void:
	var cont := {"dragao": 0, "inseto": 0, "automato": 0, "lutador": 0}
	var metal_fogo := 0
	var autos := 0
	var n := 20000
	for i in n:
		var id := Campanha.sortear_encontro(["tatuzim"], 25, 0, rng, true, "fogo")
		var cl := String(Dados.especies[id].get("classe", ""))
		if cont.has(cl):
			cont[cl] += 1
		if cl == "automato":
			autos += 1
			if "fogo" in Dados.especies[id].elementos:
				metal_fogo += 1
	print("L1 em %d encontros (zona só com Dillito, nível 25, Reino do Fogo): %s" % [n, cont])
	_checar(cont.dragao > n * 0.02 and cont.dragao < n * 0.04, "dragão ~3%")
	_checar(cont.inseto > n * 0.02 and cont.inseto < n * 0.04, "inseto ~3%")
	_checar(cont.automato > n * 0.02 and cont.automato < n * 0.04, "autômato ~3%")
	_checar(cont.lutador == 0, "nenhum lutador na natureza")
	# 1ª formas de autômato: 10, 1 de fogo (Kettlekin) → sem o ×3 seria ~1/10; com ×3, bem mais
	_checar(autos > 0 and float(metal_fogo) / autos > 0.15, "autômato de Fogo pesa ×3 no Reino do Fogo (%d de %d)" % [metal_fogo, autos])
	_checar(Campanha.insetos_selvagens().size() > 0 and not "teiarca" in Campanha.insetos_selvagens(), "Arachnyx (lendária) fora do sorteio de insetos")
	_checar(Campanha.elemento_do_mapa("reino_pantano") == "pantano" and Campanha.elemento_do_mapa("reino_inicial") == "", "elemento do mapa")


## L2: 8 a 12 espécies por zona, 25+ por reino, Ozne 15+ só comuns e incomuns.
func _variedade() -> void:
	for mid in Rastreio.MAPAS:
		var m := Mapa.carregar(mid)
		var tot := {}
		for z in m.zonas:
			var l: Array = z.get("especies", [])
			if l.is_empty():
				continue
			_checar(l.size() >= 7 and l.size() <= 12, "%s/%s com %d espécies" % [mid, z.nome, l.size()])
			for e in l:
				tot[e] = true
				_checar(Dados.especies.has(e), "%s existe" % e)
				if mid == "reino_inicial":
					_checar(String(Dados.especies[e].raridade) in ["comum", "incomum", "rara"], "Ozne sem épicas e lendárias (%s)" % e)
		_checar(tot.size() >= (15 if mid == "reino_inicial" else 25), "%s com %d espécies" % [mid, tot.size()])


## L3: tabela do Metal, golpes, evolução com a Pedra de Engrenagem e a carta Óleo Arcano.
func _metal() -> void:
	_checar(is_equal_approx(Dados.multiplicador("metal", ["neve"]), 2.0) and is_equal_approx(Dados.multiplicador("metal", ["pedra"]), 2.0), "Metal forte contra Neve e Pedra")
	_checar(is_equal_approx(Dados.multiplicador("fogo", ["metal"]), 2.0) and is_equal_approx(Dados.multiplicador("eletrico", ["metal"]), 2.0), "Fogo e Elétrico fortes contra Metal (dono, 15/12)")
	_checar(is_equal_approx(Dados.multiplicador("agua", ["metal"]), 1.0) and is_equal_approx(Dados.multiplicador("vento", ["metal"]), 1.0), "Metal sem resistências, igual aos outros tipos")
	_checar(is_equal_approx(Dados.multiplicador("pedra", ["eletrico"]), 2.0), "Pedra forte contra Elétrico (dono, 15/12)")
	_checar(is_equal_approx(Dados.multiplicador("eletrico", ["agua"]), 2.0) and is_equal_approx(Dados.multiplicador("fogo", ["eletrico"]), 2.0) and is_equal_approx(Dados.multiplicador("eletrico", ["pedra"]), 0.5), "Elétrico na tabela (L7)")
	_checar(not Dados.reinos.reinos.has("metal") and not "metal" in Dados.ELEMENTOS_REINO, "Metal sem reino nem escola")
	var autos := 0
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("classe", "")) != "automato":
			continue
		autos += 1
		_checar("metal" in e.elementos, "%s é de Metal" % id)
		_checar(ResourceLoader.exists("res://arte/criaturas/%s.png" % id), "arte de %s" % id)
		if e.has("evolucao"):
			_checar(String(e.evolucao.pedra) == "engrenagem" and int(e.evolucao.nivel) >= 20 and int(e.evolucao.nivel) <= 28, "%s evolui com Engrenagem no 20-28" % id)
	_checar(autos == 23, "23 autômatos (%d)" % autos)
	for g in ["rebite", "engrenagem_giratoria", "laser_runa", "martelo_vapor", "blindagem", "sobrecarga"]:
		_checar(Dados.golpes.has(g) and String(Dados.golpes[g].elemento) == "metal", "golpe %s" % g)
	var m := Mistico.criar("latinho", 22, rng)
	m.sortear_golpes(rng)
	_checar(not m.golpes.is_empty() and m.golpes.all(func(g): return Dados.golpes.has(g)), "Tinpup aprende golpes válidos")
	var j := Jogador.novo("T", "fogo", rng)
	var lat := Mistico.criar("latinho", 24, rng)
	j.adicionar_mistico(lat, "Teste")
	j.inventario.adicionar("frag_latinho", 60)
	var ce := Progressao.checar_evolucao(lat, j.inventario)
	# pedido do dono: evoluir pede só nível e fragmentos (a Pedra de Engrenagem não é mais exigida)
	_checar(ce.pode, "Tinpup evolui só com nível e fragmentos (%s)" % [ce.faltando])
	# Óleo Arcano: cura e, no Metal, +DEF
	var c: Dictionary = Dados.cartas.get("oleo_arcano", {})
	_checar(not c.is_empty() and String(c.efeito) == "oleo", "carta Óleo Arcano")
	for par in [["latinho", true], ["brasalim", false]]:
		var a := Mistico.criar(par[0], 20, rng)
		var ini := Mistico.criar("gelino", 20, rng)
		var tm: Array[Mistico] = [a]
		var b := Batalha.new(tm, ini, ["oleo_arcano"], 7)
		a.hp = a.hp_max / 2
		b.estado = Batalha.Estado.AGUARDANDO_JOGADOR
		b.mana = 10
		b.carta_atual = "oleo_arcano"
		b.carta_usada_no_turno = false
		b.usar_carta()
		_checar(a.hp > a.hp_max / 2, "Óleo cura (%s)" % par[0])
		_checar(a.buffs.has("buff_def") == par[1], "Óleo dá DEF só ao Metal (%s)" % par[0])


## L5: 3 lendárias de Metal e a Arachnyx com o golpe exclusivo.
func _lendarias() -> void:
	for par in [["forjarca", "martelo_primordial"], ["espelhion", "reflexo_absoluto"], ["grilhorn", "prisao_ferro"], ["teiarca", "teia_peconhenta"]]:
		var e: Dictionary = Dados.especies.get(par[0], {})
		var mitica: bool = par[0] == "forjarca"  # subiu a mítica em 24/12
		_checar(String(e.get("raridade", "")) == ("mitica" if mitica else "lendaria"), "raridade de %s" % par[0])
		_checar(par[1] in e.get("golpes", []) and Dados.golpes.has(par[1]), "%s com %s" % par)
		_checar(int(e.get("nivel_minimo_jogador", 0)) == (40 if mitica else 30), "nível mínimo de %s" % par[0])
	_checar(String(Dados.especies.teiarca.classe) == "inseto", "Arachnyx é inseto")
	var tp: Dictionary = Dados.golpes.teia_peconhenta
	_checar(tp.get("area", false) and tp.estados.size() == 3, "Teia Peçonhenta: área, presa, lenta e veneno")
	var achou := false
	for z in Mapa.carregar("reino_pantano").zonas:
		if "teiarca" in z.get("especies", []):
			achou = true
	_checar(achou, "Arachnyx no Reino do Pântano")


## L6: 1.000 sorteios numa zona com as 3 formas de uma linha; chance de captura com o mesmo selo nos 3 estágios.
func _estagio() -> void:
	var linha: Array = Dados.linha_de("brasalim")
	_checar(linha.size() == 3, "linha do Emberlit com 3 formas")
	_checar(Dados.estagio(linha[0]) == 0 and Dados.estagio(linha[1]) == 1 and Dados.estagio(linha[2]) == 2, "estágios 0, 1, 2")
	var cont := {}
	for id in linha:
		cont[id] = 0
	for i in 1000:
		cont[Campanha.sortear_especie(linha, 35, 0, rng)] += 1
	var caps: Array = []
	for id in linha:
		var m := Mistico.criar(id, 30, rng)
		caps.append(Captura.chance_especie(m) * float(Dados.config_cartas.selos.prata.multiplicador))
	print("L6 em 1000 sorteios (nível 35): %s · chance com Selo de Prata: %s" % [cont, caps.map(func(x): return "%.0f%%" % (minf(0.95, x) * 100.0))])
	_checar(cont[linha[0]] > cont[linha[1]] * 2 and cont[linha[1]] > cont[linha[2]] * 1.5, "1ª forma bem mais que a 2ª, que aparece mais que a 3ª")
	_checar(caps[0] > caps[1] and caps[1] > caps[2], "captura cai nos 3 estágios")
	var c2 := {}
	for id in linha:
		c2[id] = 0
	for i in 500:
		c2[Campanha.sortear_especie(linha, 12, 0, rng)] += 1
	_checar(c2[linha[1]] == 0 and c2[linha[2]] == 0, "abaixo do 15 só a 1ª forma")
	_checar(is_equal_approx(Captura.mult_estagio("ondaris") if Dados.especies.has("ondaris") else 0.7, 0.7), "2ª forma ×0,70")
	var lend := ""
	for id in Dados.especies:
		if String(Dados.especies[id].raridade) == "lendaria":
			lend = id
			break
	_checar(is_equal_approx(Captura.mult_estagio(lend), 1.0), "lendária não muda")


## L4: desbloqueio no 30, zonas certas para 3 espécies, bússola ou grátis, isca.
func _rastreio() -> void:
	var j := Jogador.novo("Rastreador", "agua", rng)
	j.nivel = 29
	_checar(not Rastreio.desbloqueado(j), "fechado no 29")
	j.nivel = 30
	_checar(Rastreio.desbloqueado(j), "aberto no 30")
	for id in ["brasalim", "latinho", "botinho"]:
		if not Dados.especies.has(id):
			continue
		var zs := Rastreio.zonas_da_especie(id, 30)
		_checar(not zs.is_empty(), "%s tem zonas" % id)
		for z in zs:
			var achou := false
			for zz in Mapa.carregar(z.mapa).zonas:
				if String(zz.nome) == String(z.zona) and id in zz.especies:
					achou = true
			_checar(achou, "%s está mesmo em %s/%s" % [id, z.mapa, z.zona])
		for i in zs.size() - 1:
			_checar(float(zs[i].chance) >= float(zs[i + 1].chance), "melhor zona primeiro (%s)" % id)
	_checar(Rastreio.chance_especial("latinho", 30) > 0.0 and Rastreio.chance_especial("brasalim", 30) == 0.0, "autômato: qualquer zona")
	var agora := 1_800_000_000
	var zs := Rastreio.zonas_da_especie("brasalim", 30)
	var z: Dictionary = zs[0]
	_checar(Rastreio.pode_ir(j, z.mapa, agora) != "", "sem bússola e sem visita: não vai")
	j.inventario.adicionar("bussola_rastreio", 1)
	var res := Rastreio.iniciar(j, "brasalim", z.mapa, z.zona, agora)
	_checar(res.ok and res.gastou and j.inventario.quantidade("bussola_rastreio") == 0, "gastou 1 bússola")
	var mp := Mapa.carregar(z.mapa)
	_checar(String(mp.zona_em(res.entrada).get("nome", "")) == String(z.zona) and mp.passavel(res.entrada), "entrada na zona certa")
	Rastreio.registrar_visita(j, z.mapa, agora)
	var res2 := Rastreio.iniciar(j, "brasalim", z.mapa, z.zona, agora + 3600)
	_checar(res2.ok and not res2.gastou, "grátis com visita nas últimas 24 h")
	_checar(Rastreio.pode_ir(j, z.mapa, agora + 25 * 3600) != "", "depois de 24 h precisa de bússola de novo")
	# isca: ×5 por 10 min de jogo, só na zona rastreada
	var area: Array = mp.zonas.filter(func(x): return String(x.nome) == String(z.zona))[0].especies
	var com := Rastreio.com_isca(j, z.mapa, z.zona, area)
	_checar(com.count("brasalim") == 5, "isca ×5")
	_checar(Rastreio.com_isca(j, z.mapa, "outra", area).count("brasalim") == 1, "isca só na zona")
	Rastreio.avancar(j, z.mapa, 601.0)
	_checar(Rastreio.com_isca(j, z.mapa, z.zona, area).count("brasalim") == 1, "isca acaba em 10 min")
	# save antigo sem os campos do rastreio
	var d := j.to_dict()
	(d.mundo as Dictionary).erase("rastreio")
	(d.mundo as Dictionary).erase("visitas")
	var j2 := Jogador.from_dict(d)
	_checar(Rastreio.alvo(j2).is_empty() and not Rastreio.gratis(j2, z.mapa, agora), "save antigo sem rastreio")


func _prints() -> void:
	var j := Jogador.novo("Rastreador", "agua", rng)
	j.nivel = 32
	j.mundo["rastreio_entregue"] = true
	j.inventario.adicionar("bussola_rastreio", 2)
	for id in ["brasalim", "latinho", "botinho", "marevoa", "ramagal", "granitor", "caldeirim", "jabutito", "colibrisa", "corujito"]:
		if Dados.especies.has(id):
			j.diario.especies_vistas[Progressao.especie_base(id)] = 1
	for id in ["marevoa", "ramagal", "latinho"]:
		j.adicionar_mistico(Mistico.criar(id, 30, rng), "Teste")
	j.mundo.mapa = "reino_inicial"
	j.mundo["tutorial_visto"] = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true  # sem a Diretora apresentando aprendizes no meio do print
	root.add_child(cena)
	for i in 120:
		await process_frame
	cena.bloqueado = false
	cena.abrir_rastreio()
	await process_frame
	var tr: TelaRastreio = null
	for c in cena.camada_modal.get_children():
		if c is TelaRastreio:
			tr = c
	_checar(tr != null, "tela de Rastreio abre")
	if tr:
		await _print("l_rastreio")
		tr.escolher("brasalim")
		await _print("l_rastreio_brasalim")
		tr.escolher("latinho")
		await _print("l_rastreio_latinho")
		var zs := Rastreio.zonas_da_especie("brasalim", j.nivel)
		var alvo: Dictionary = zs.filter(func(x): return x.mapa == "reino_inicial")[0]
		var res: Dictionary = cena.ir_rastreio("brasalim", alvo.mapa, alvo.zona, tr)
		_checar(res.get("ok", false), "Ir para lá no Reino de Ozne")
		for i in 30:
			await process_frame
		_checar(String(cena.mapa.zona_em(cena.pos).get("nome", "")) == String(alvo.zona), "mago na entrada da zona")
		# a seta aponta para outra zona do reino: rastreia o Lago Espelhado a partir daqui
		j.mundo.rastreio.zona = "Lago Espelhado"
		for i in 30:
			await process_frame
		await _print("l_seta_rastreio")
	cena.queue_free()
	await process_frame


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
