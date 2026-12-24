extends SceneTree
## Testes de mineração, progressão, evolução, campanha e save.
##   godot --headless --path . --script res://tests/teste_sistemas.gd

var falhas := 0


func _initialize() -> void:
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	# ---------- campanha
	var ordem := Campanha.ordem_reinos("fogo")
	print("Ordem da campanha (Fogo): ", ordem)
	_checar(ordem.size() == 7, "7 reinos na ordem")
	_checar(ordem[0] == "fogo" and ordem[-1] == "agua", "Fogo começa em casa e termina na Água")
	for el in Dados.reinos.reinos:
		var o := Campanha.ordem_reinos(el)
		_checar(o.size() == 7 and o[-1] == Dados.reinos.nemesis[el], "ordem válida para " + el)
		_checar(Dados.reinos.nemesis[el] in Dados.counters_de(el), "nêmesis de %s vence %s" % [el, el])

	# ---------- encontros
	_checar(Campanha.chance_encontro(0) < Campanha.chance_encontro(20), "Percepção aumenta encontros")
	_checar(Campanha.chance_encontro(999) <= 0.18, "chance de encontro tem teto")

	# ---------- mineração
	var p := PedraMineracao.criar("branca")
	var aco := 0
	var drops := {}
	var batidas := 0
	while not p.esgotada():
		var r := p.bater(rng)
		aco += r.aco
		batidas += 1
		for k in r.itens:
			drops[k] = drops.get(k, 0) + r.itens[k]
	_checar(batidas == 60 and aco == 300, "pedra branca: 60 batidas, 5 aço cada")
	_checar(p.bater(rng).is_empty(), "pedra esgotada não minera")
	p.avancar(299)
	_checar(p.esgotada(), "ainda recarregando")
	p.avancar(2)
	_checar(not p.esgotada() and p.batidas_restantes == 60, "pedra renasce cheia")
	var am := PedraMineracao.criar("amarela")
	var aco_am := 0
	var drops_am := {}
	while not am.esgotada():
		var r := am.bater(rng, 10)
		aco_am += r.aco
		for k in r.itens:
			drops_am[k] = drops_am.get(k, 0) + r.itens[k]
	print("Pedra amarela: %d aço, %.0f min de batidas, drops %s" % [aco_am, 340 * PedraMineracao.duracao_batida() / 60.0, drops_am])
	_checar(aco_am == 340 * 30, "pedra amarela: 30 aço por batida")

	# ---------- progressão / evolução
	var j := Jogador.novo("Teste", "fogo", rng)
	var b := j.estabulo[0]
	_checar(b.especie_id == "brasalim" and b.nivel == 5, "inicial de Fogo é Brasalim nv 5")
	var subiu := Progressao.dar_xp(b, 100000)
	_checar(b.nivel > 15, "XP sobe nível (subiu %d)" % subiu)
	var c := Progressao.checar_evolucao(b, j.inventario)
	_checar(not c.pode, "sem fragmentos não evolui: %s" % [c.faltando])
	j.inventario.adicionar("frag_brasalim", 30)
	var atk_antes := b.atk
	_checar(Progressao.evoluir(b, j.inventario), "evolui só com nível e fragmentos (sem pedra)")
	_checar(b.especie_id == "brasarion" and b.atk > atk_antes, "virou Brasarion e ficou mais forte")
	_checar(Progressao.chave_fragmento("brasarion") == "frag_brasalim", "fragmentos compartilhados pela linha evolutiva")
	j.inventario.adicionar("po_arcano", 100000)
	j.inventario.adicionar("frag_brasalim", 50)
	var nv := b.nivel
	var frags := j.inventario.quantidade("frag_brasalim")
	_checar(Progressao.fortalecer(b, j.inventario) and b.nivel == nv + 1, "fortalecer sobe 1 nível")
	_checar(j.inventario.quantidade("frag_brasalim") == frags, "fortalecer não gasta fragmentos (só evoluir)")
	_checar(Progressao.classe_do_mago(1).id == "aprendiz" and Progressao.classe_do_mago(50).id == "arquimago", "classes do mago")
	j.dar_xp(5000)
	_checar(j.nivel > 1 and j.pontos_livres == j.nivel - 1, "mago sobe de nível e ganha pontos")

	# ---------- save / load
	j.diario.batalhas = 12
	var caminho := "user://teste_save.json"
	# crescimento do protagonista por nível (GDD 2.2)
	_checar(Jogador.fase_por_nivel(1) == "crianca" and Jogador.fase_por_nivel(14) == "crianca", "criança até 14")
	_checar(Jogador.fase_por_nivel(15) == "adolescente" and Jogador.fase_por_nivel(29) == "adolescente", "adolescente 15-29")
	_checar(Jogador.fase_por_nivel(30) == "formado" and Jogador.fase_por_nivel(50) == "mestre", "formado 30, mestre 50")
	j.genero = "menina"
	j.tom_pele = 3
	_checar(j.sprite_mapa() == "protagonista_menina_" + j.fase_vida(), "sprite do mapa segue gênero e fase")
	# trajes: básicos de graça, loja com Aço Negro, raid não se compra, save guarda tudo
	_checar(j.possui_traje("viajante") and j.vestir_traje("viajante") == "" and j.sprite_mapa() == "traje_viajante_menina", "veste traje básico")
	_checar(j.caminho_retrato("feliz").contains("protagonista_menina_"), "retrato continua do uniforme")
	var aco_t := j.inventario.aco_negro
	j.inventario.aco_negro = 0
	_checar(j.comprar_traje("dragao") != "" and not j.possui_traje("dragao"), "sem Aço não compra")
	j.inventario.aco_negro = 350000
	_checar(j.comprar_traje("dragao") == "" and j.possui_traje("dragao") and j.inventario.aco_negro == 350000 - int(Dados.trajes.dragao.preco), "compra traje da loja")
	_checar(j.comprar_traje("eclipse") != "", "traje de raid não se compra")
	j.inventario.aco_negro = aco_t
	_checar(j.salvar(caminho), "salvou")
	var jt := Jogador.carregar(caminho)
	_checar(jt.traje == "viajante" and "dragao" in jt.trajes, "save guarda traje e trajes comprados")

	j.traje = "aprendiz"
	_checar(j.salvar(caminho), "salvou")
	var j2 := Jogador.carregar(caminho)
	_checar(j2 != null, "carregou")
	if j2:
		_checar(j2.estabulo[0].especie_id == "brasarion" and j2.estabulo[0].nivel == b.nivel, "Místico preservado no save")
		_checar(j2.estabulo[0].atk == b.atk and j2.estabulo[0].iv == b.iv, "atributos e IV preservados")
		_checar(j2.inventario.quantidade("selo_cobre") == 20 and j2.diario.batalhas == 12, "inventário e diário preservados")
		_checar(j2.genero == j.genero and j2.tom_pele == j.tom_pele, "gênero e tom de pele preservados")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))

	# golpes: aprender por nível, Cristal de Reaprendizado, Pergaminho, salvar e carregar
	var jg := Jogador.novo("Teste", "fogo", rng)
	var mg := Mistico.criar("brasalim", 25, rng)
	jg.adicionar_mistico(mg)
	_checar(Dados.golpes.size() >= 94, "catálogo tem 94+ golpes")
	_checar("cometa_rubro" in mg.golpes_aprendidos() and not "coracao_magma" in mg.golpes_aprendidos(), "aprende por nível (24 sim, 28 não)")
	_checar(not mg.golpe_novo("cometa_rubro"), "golpe de nível já passado não é grátis")
	_checar(jg.equipar_golpe(mg, 1, "cometa_rubro") != "", "sem Cristal não troca golpe antigo")
	jg.inventario.adicionar("cristal_reaprender")
	_checar(jg.equipar_golpe(mg, 1, "cometa_rubro") == "", "Cristal troca o golpe")
	_checar(mg.golpes[1] == "cometa_rubro" and jg.inventario.quantidade("cristal_reaprender") == 0, "golpe trocado e Cristal gasto")
	_checar(mg.aceita_golpe("pedra_lancada") and not mg.aceita_golpe("jato_marinho"), "aceita elemento afim, recusa outros")
	_checar(mg.ensinar("pedra_lancada") and mg.golpe_novo("pedra_lancada"), "Pergaminho ensina e o golpe é novo (grátis)")
	_checar(jg.equipar_golpe(mg, 0, "pedra_lancada") == "", "golpe de Pergaminho equipa grátis")
	_checar(jg.salvar(caminho), "salvou golpes")
	var jg2 := Jogador.carregar(caminho)
	if jg2:
		var m2: Mistico = jg2.estabulo[jg2.estabulo.size() - 1]
		_checar(m2.golpes == ["pedra_lancada", "cometa_rubro"], "golpes equipados preservados no save")
		_checar("pedra_lancada" in m2.golpes_ensinados and m2.golpes_vistos_nivel == mg.golpes_vistos_nivel, "golpes ensinados preservados")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	var antigo := Mistico.from_dict({"especie": "brasalim", "nivel": 5, "iv": {"hp": 1, "atk": 1, "def": 1}})
	_checar(antigo.golpes == Dados.especies.brasalim.golpes and antigo.golpes_ensinados.is_empty(), "save antigo: golpes padrão")

	# ---------- Jornada dos Reinos: começa após a 1ª captura e se entrega sozinha
	var jj := Jogador.novo("Teste", "fogo", rng)
	Missoes.iniciar(jj, "m01_primeira_captura")
	Missoes.atualizar_jornada(jj)
	_checar(not jj.missoes.has("jornada_fogo_1"), "Jornada só começa depois da 1ª captura")
	jj.missoes.m01_primeira_captura.estado = "concluida"
	Missoes.atualizar_jornada(jj)
	_checar(jj.missoes.has("jornada_fogo_1"), "Jornada começa pelo reino natal")
	var aco0 := jj.inventario.aco_negro
	Missoes.registrar(jj, "visitar_reino", 1, ["agua"])
	_checar(String(jj.missoes.jornada_fogo_1.estado) == "ativa", "visitar outro reino não conta")
	Missoes.registrar(jj, "visitar_reino", 1, ["fogo"])
	_checar(String(jj.missoes.jornada_fogo_1.estado) == "concluida" and jj.inventario.aco_negro > aco0, "chegar ao reino entrega sozinha")
	_checar(jj.missoes.has("jornada_fogo_escola") and not jj.missoes.has("jornada_fogo_2"), "depois de chegar, vai à escola")
	Missoes.registrar(jj, "visitar_escola", 1, ["fogo"])
	_checar(jj.missoes.has("jornada_fogo_2"), "liga a próxima etapa")
	for i in 3:
		Missoes.registrar(jj, "capturar", 1, ["fogo"])
	_checar(jj.missoes.has("jornada_fogo_3") and String(jj.missoes.jornada_fogo_2.estado) == "concluida", "capturas do tipo concluem a etapa 2")
	for i in 5:
		Missoes.registrar(jj, "vencer", 1, ["fogo"])
	var seg: String = "jornada_%s_1" % Campanha.ordem_reinos("fogo")[1]
	_checar(jj.missoes.has(seg), "depois do reino natal vem o próximo da campanha")
	Missoes.avisos.clear()

	# Poder: faixas de PM no nível máximo com IV perfeito, IV pesa, fruta muda a chance
	var rr := RandomNumberGenerator.new()
	var pm_max := 0
	var pm_normal_max := 0
	var pm_normal_min := 99999
	var pm_mitica := 0
	for id in Dados.especies:
		if Dados.linha_de(id).back() != id:
			continue
		var mx := Mistico.criar(id, Progressao.nivel_max_de(id), rr, {"hp": 15, "atk": 15, "def": 15}).pm()
		if String(Dados.especies[id].raridade) == "mitica":
			pm_mitica = maxi(pm_mitica, mx)
		elif String(Dados.especies[id].raridade) in Dados.LENDARIAS:
			pm_max = maxi(pm_max, mx)
		else:
			pm_normal_max = maxi(pm_normal_max, mx)
			pm_normal_min = mini(pm_normal_min, mx)
	_checar(abs(pm_max - 4450) <= 15 and abs(pm_mitica - 4800) <= 20, "lendária até 4450 e mítica até 4800 (%d e %d)" % [pm_max, pm_mitica])
	_checar(abs(pm_normal_max - 3900) <= 15 and pm_normal_min >= 3300, "formas finais entre 3300 e 3900 (%d a %d)" % [pm_normal_min, pm_normal_max])
	var ivb := Mistico.criar("forjarca", Progressao.nivel_max_de("forjarca"), rr, {"hp": 0, "atk": 0, "def": 0}).pm()
	_checar(absf(float(ivb) / pm_mitica - 2500.0 / 3000.0) < 0.01, "IV 0 chega a 2.500 para cada 3.000 do IV perfeito (%d)" % ivb)  # pedido do dono em 22/12
	var tf: Array[Mistico] = [Mistico.criar("brasalim", 10, rr)]
	var bf := Batalha.new(tf, Mistico.criar("brasalim", 10, rr), [], 7)
	var sem := bf.chance_captura("cobre")
	bf.fruta_captura = "pitanga_dourada"
	_checar(bf.chance_captura("cobre") > sem, "Pitanga aumenta a chance do selo")

	print("TESTES: %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _checar(cond: bool, nome: String) -> void:
	if not cond:
		falhas += 1
		print("FALHOU: ", nome)
