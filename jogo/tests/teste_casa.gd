extends SceneTree
## Fase M (docs/briefings/reinos-vivos-e-casa.md): casa em 5 níveis (M3), armazém dos baús (M4), Modo Decorar,
## Loja de Móveis e Catálogo Arcano (M6), companheiro (M7) e cômodos da Mansão (M5).
## Com vídeo, salva as casas por dentro e por fora, o Modo Decorar, o armazém, a loja e o diário do companheiro.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_casa.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 4040
	_save_antigo()
	_dados()
	_padrao_valido()
	_decorar()
	_armazem()
	_ampliar()
	_exterior()
	_loja()
	_companheiro()
	_horta_bonus()
	await _mundo()
	_reinos_vivos()
	if DisplayServer.get_name() != "headless":
		await _prints()
		await _print_sombra()
		await _print_reinos()
	print("CASA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo(nivel_mago := 1) -> Jogador:
	var j := Jogador.novo("Morador", "fogo", rng)
	j.nivel = nivel_mago
	return j


## Save de antes da Fase M abre: casa e companheiro vazios viram os padrões.
func _save_antigo() -> void:
	var j := _novo()
	var d := j.to_dict()
	d.erase("casa")
	d.erase("companheiro")
	var j2 := Jogador.from_dict(d)
	_checar(j2 != null and j2.casa.is_empty() and j2.companheiro.is_empty(), "save antigo abre sem casa/companheiro")
	_checar(Casa.nivel(j2) == 1 and Casa.capacidade(j2) == 0, "save antigo: Cabana, armazém vazio até montar")
	_checar(Casa.mapa_do_nivel(j2) == "casa_jogador_1", "o mapa antigo leva à Cabana")
	Casa.montar(j2, "casa_jogador_1")
	var volta := Jogador.from_dict(j2.to_dict())
	_checar(volta.casa.moveis.size() == j2.casa.moveis.size() and int(volta.casa.nivel) == 1, "casa vai e volta no save")


func _dados() -> void:
	var niveis: Array = Casa.dados().niveis
	_checar(niveis.size() == 5, "5 níveis de casa")
	var custos := niveis.map(func(n): return int(n.custo))
	var baus := niveis.map(func(n): return int(n.baus))
	_checar(custos == [0, 6000, 60000, 400000, 1800000], "custos %s" % [custos])
	_checar(baus == [1, 2, 4, 6, 12], "baús por nível %s" % [baus])
	var cat := Casa.catalogo()
	_checar((cat.moveis as Dictionary).size() >= 100, "100+ móveis (%d)" % (cat.moveis as Dictionary).size())
	_checar((cat.categorias as Array).size() >= 8, "8+ categorias")
	var faltam: Array = []
	for id in cat.moveis:
		var d: Dictionary = cat.moveis[id]
		if not ResourceLoader.exists("res://arte/mapa/%s.png" % d.sprite) and not ResourceLoader.exists("res://arte/interiores/objetos/%s.png" % d.sprite):
			faltam.append(id)
	print("M6 móveis sem arte (provisório na cor do tema): %d %s" % [faltam.size(), faltam.slice(0, 6)])
	for c in Casa.info_nivel(5).comodos:
		_checar(ResourceLoader.exists("res://data/mapas/%s.json" % c) or FileAccess.file_exists("res://data/mapas/%s.json" % c), "cômodo %s existe" % c)


## Os móveis que cada nível traz cabem no chão e não fecham a passagem.
func _padrao_valido() -> void:
	for n in range(1, 6):
		var j := _novo(50)
		j.casa = {"nivel": n}
		for comodo in Casa.info_nivel(n).comodos:
			Casa.estado(j).montado[comodo] = true
			for mp in Casa.padrao(String(comodo)):
				Casa.estado(j).inventario_moveis[String(mp.id)] = 1
				var mot := Casa.colocar(j, String(comodo), String(mp.id), int(mp.x), int(mp.y))
				_checar(mot == "", "padrão do nível %d: %s em %s (%d,%d): %s" % [n, mp.id, comodo, int(mp.x), int(mp.y), mot])
		_checar(Casa.capacidade(j) > 0, "nível %d tem baú (capacidade %d)" % [n, Casa.capacidade(j)])


func _decorar() -> void:
	var j := _novo()
	Casa.montar(j, "casa_jogador_1")
	var m := Mapa.carregar("casa_jogador_1")
	Casa.aplicar_moveis(j, m)
	var n0 := Casa.total_colocados(j)
	_checar(n0 > 0 and m.moveis.size() == n0, "Cabana montada com %d móveis" % n0)
	var tem_m := false
	for l in m.grade:
		tem_m = tem_m or "m" in String(l)
	_checar(tem_m, "móveis bloqueiam o chão (m)")
	_checar(Casa.capacidade(j) == 10, "Cabana: 1 baú de madeira = 10 lugares (tem %d)" % Casa.capacidade(j))
	# regras de posição
	Casa.estado(j).inventario_moveis["muda_vaso"] = 3
	_checar(Casa.pode_colocar(j, "casa_jogador_1", "muda_vaso", 0, 0) != "", "não põe na parede")
	var mv0: Dictionary = Casa.estado(j).moveis[0]
	_checar(Casa.pode_colocar(j, "casa_jogador_1", "muda_vaso", int(mv0.x), int(mv0.y)) != "", "não põe em cima de outro móvel")
	var b := Casa.base("casa_jogador_1")
	var porta := Vector2i(-1, -1)
	for k in b.portas:
		var p := String(k).split(",")
		porta = Vector2i(int(p[0]), int(p[1]))
	_checar(Casa.pode_colocar(j, "casa_jogador_1", "muda_vaso", porta.x, porta.y - 1) != "", "não põe na frente da porta")
	# achar um lugar livre e colocar
	var lugar := Vector2i(-1, -1)
	for y in b.altura:
		for x in b.largura:
			if lugar.x < 0 and Casa.pode_colocar(j, "casa_jogador_1", "muda_vaso", x, y) == "":
				lugar = Vector2i(x, y)
	_checar(lugar.x >= 0, "há lugar livre na Cabana")
	_checar(Casa.colocar(j, "casa_jogador_1", "muda_vaso", lugar.x, lugar.y) == "", "coloca o vaso")
	var idx := Casa.total_colocados(j) - 1
	Casa.girar(j, idx)
	_checar(int(Casa.estado(j).moveis[idx].giro) == 1, "R espelha")
	_checar(Casa.guardar(j, idx) == "" and int(Casa.estado(j).inventario_moveis.muda_vaso) == 3, "Del guarda no inventário")
	# limite de móveis do nível
	var info := Casa.info_nivel(1)
	while Casa.total_colocados(j) < int(info.moveis):
		Casa.estado(j).moveis.append({"id": "muda_vaso", "comodo": "casa_jogador_99", "x": 0, "y": 0, "giro": 0})
	_checar(Casa.pode_colocar(j, "casa_jogador_1", "muda_vaso", lugar.x, lugar.y).contains("comporta"), "limite de móveis por nível")
	# passagem: uma fileira de móveis que corta a sala é recusada em algum ponto
	var j2 := _novo()
	j2.casa = {"nivel": 5}
	Casa.estado(j2).montado["casa_jogador_1"] = true
	Casa.estado(j2).inventario_moveis["muda_vaso"] = 40
	var recusou := false
	var y_corte := b.altura - 3
	for x in b.largura:
		var mot := Casa.colocar(j2, "casa_jogador_1", "muda_vaso", x, y_corte)
		recusou = recusou or mot.contains("passagem")
	_checar(recusou, "não deixa um móvel fechar a passagem até a porta")


func _armazem() -> void:
	var j := _novo()
	Casa.montar(j, "casa_jogador_1")
	j.inventario.adicionar("fragmento_minerio", 30)
	j.inventario.adicionar("pocao", 4)
	var n := Casa.guardar_materiais(j)
	_checar(n >= 30 and j.inventario.quantidade("fragmento_minerio") == 0, "Guardar materiais leva os minérios (%d)" % n)
	_checar(Casa.guardar_item(j, "pocao", 1) == 1 and int(Casa.estado(j).bau.pocao) == 1, "clique guarda 1")
	_checar(Casa.retirar_item(j, "pocao", 1) == 1 and not Casa.estado(j).bau.has("pocao"), "e tira 1")
	_checar(Casa.quanto_tem(j, "fragmento_minerio") >= 30 and Casa.gastar(j, "fragmento_minerio", 5) and int(Casa.estado(j).bau.fragmento_minerio) == n - 5, "a forja gasta do baú")
	_checar(Casa.aconchego_do_bau(j) == 2, "cada lugar usado dá Aconchego")
	for i in 14:
		var idf := "frag_" + String(Dados.especies.keys()[i])
		j.inventario.adicionar(idf, 9000)
		Casa.guardar_item(j, idf, 9000)
	_checar(Casa.guardar_item(j, "pocao", 1) == 0, "sem lugar livre não guarda item novo")
	j.inventario.adicionar("fragmento_minerio", 700)
	_checar(Casa.guardar_item(j, "fragmento_minerio", 700) == 700, "a pilha que já está lá cresce sem limite")
	_checar(Casa.itens_no_bau(j) == Casa.capacidade(j), "armazém enche até a capacidade (%d/%d)" % [Casa.itens_no_bau(j), Casa.capacidade(j)])
	var ib := -1
	for i in Casa.estado(j).moveis.size():
		if Casa.movel(String(Casa.estado(j).moveis[i].id)).has("bau"):
			ib = i
	_checar(ib >= 0 and Casa.guardar(j, ib) != "", "baú cheio não pode ser guardado")


func _ampliar() -> void:
	var j := _novo(9)
	Casa.montar(j, "casa_jogador_1")
	j.inventario.aco_negro = 99999
	_checar(Casa.pode_ampliar(j).contains("nível 10"), "Casinha pede nível 10")
	j.nivel = 10
	j.inventario.aco_negro = 100
	_checar(Casa.pode_ampliar(j).contains("Aço Negro"), "Casinha pede 6.000 Aço Negro")
	j.inventario.aco_negro = 6500
	var antes := Casa.total_colocados(j)
	_checar(Casa.ampliar(j) and Casa.nivel(j) == 2 and j.inventario.aco_negro == 500, "amplia para a Casinha")
	var guardados := 0
	for k in Casa.estado(j).inventario_moveis:
		guardados += int(Casa.estado(j).inventario_moveis[k])
	_checar(guardados == antes and Casa.total_colocados(j) == 0, "móveis colocados vão para o inventário")
	Casa.montar(j, "casa_jogador_2")
	var depois := 0
	for k in Casa.estado(j).inventario_moveis:
		depois += int(Casa.estado(j).inventario_moveis[k])
	_checar(depois < guardados, "a Casinha usa primeiro os móveis guardados (%d → %d)" % [guardados, depois])
	_checar(Casa.capacidade(j) >= 20, "Casinha com 2 baús")
	j.nivel = 50
	j.inventario.aco_negro = 60000 + 400000 + 1800000
	Oficina.sem_provas = true  # aqui o assunto é a obra; as provas são do teste_desafio
	Casa.ampliar(j)
	Casa.ampliar(j)
	Casa.ampliar(j)
	_checar(Casa.nivel(j) == 5 and Casa.pode_ampliar(j).contains("Mansão"), "chega na Mansão Arcana e para")
	for c in Casa.info_nivel(5).comodos:
		Casa.montar(j, String(c))
	_checar(Casa.capacidade(j) >= 120, "Mansão: baú grande (%d lugares)" % Casa.capacidade(j))


func _exterior() -> void:
	for n in [1, 3, 5]:
		var j := _novo(50)
		j.casa = {"nivel": n}
		var m := Mapa.carregar("reino_inicial")
		Casa.aplicar_exterior(j, m)
		var info := Casa.info_nivel(n)
		var p: Array = info.porta
		var porta := m.porta_em(Vector2i(int(p[0]), int(p[1])))
		_checar(String(porta.get("mapa", "")) == "casa_jogador_%d" % n, "nível %d: a porta leva à casa certa" % n)
		_checar(String(m.predios.get("H", "")) == "casa_jogador_%d" % n, "nível %d: sprite da casa" % n)
		var achou := 0
		for por in m.portas.values():
			if String(por.get("mapa", "")).begins_with("casa_jogador"):
				achou += 1
		_checar(achou == 1, "nível %d: só uma porta de casa (%d)" % [n, achou])
		_checar(m.passavel(Vector2i(int(p[0]), int(p[1]) + 1)), "nível %d: frente da porta livre" % n)


func _loja() -> void:
	var j := _novo()
	j.inventario.aco_negro = 3400
	_checar(not Casa.conhece(j, "bau_reforcado"), "baú reforçado em sombra antes de comprar")
	_checar(Casa.comprar(j, "bau_reforcado").begins_with("Desbloqueie"), "móvel de 3.200 pede os Móveis Incomuns do Mural")
	j.oficina.append("moveis_verdes")
	_checar(Casa.comprar(j, "bau_reforcado") == "" and j.inventario.aco_negro == 200, "compra o baú reforçado (3.200)")
	_checar(Casa.conhece(j, "bau_reforcado"), "depois de comprar sai da sombra")
	_checar(Casa.comprar(j, "bau_reforcado") != "", "sem Aço Negro não compra")
	_checar(Casa.vender(j, "bau_reforcado") == "" and j.inventario.aco_negro == 600, "a revenda não subiu junto com o preço (400)")
	var j2 := _novo()
	for i in 5:
		j2.casa = Casa.estado(j2)
		Casa.estado(j2).moveis.append({"id": ["cama_dossel", "lareira_runas", "tapete_estrelas", "tapete_runas", "vitrine_cristal"][i], "comodo": "x", "x": 0, "y": 0, "giro": 0})
	_checar(Casa.titulos(j2).size() == 1, "5 móveis do conjunto Arcano dão o título (%s)" % [Casa.titulos(j2)])


func _companheiro() -> void:
	var j := _novo(10)
	var mi := Mistico.criar("brasalim", 12, rng)
	j.adicionar_mistico(mi, "Teste")
	Missoes.iniciar(j, "m_lar")
	Companheiro.escolher(j, mi)
	_checar(Companheiro.atual(j) == mi and Companheiro.nivel(j, mi.uid) == 0, "escolhe o companheiro")
	var agora := 1_800_000_000
	_checar(Companheiro.dar_fruta(j, agora).contains("fruta"), "sem fruta não dá")
	j.inventario.adicionar("jabuticaba_runica", 2)
	_checar(Companheiro.dar_fruta(j, agora) == "", "dá a fruta do dia")
	_checar(Companheiro.dar_fruta(j, agora + 60) != "", "só 1 fruta por dia")
	_checar(Companheiro.carinho(j, agora) == "" and Companheiro.carinho(j, agora + 5) != "", "1 carinho por dia")
	_checar(Companheiro.pontos(j, mi.uid) == 40, "25 da fruta + 15 do carinho (tem %d)" % Companheiro.pontos(j, mi.uid))
	var t := Companheiro.ao_batalhar(j, [mi], true, true)
	_checar(Companheiro.pontos(j, mi.uid) == 50 and int(Companheiro.diario(j, mi.uid).capturas) == 1, "vitória + captura juntos")
	_checar(t == "", "sem subir de nível ainda")
	Companheiro.ganhar(j, mi.uid, 260)
	_checar(Companheiro.nivel(j, mi.uid) == 3 and Companheiro.nome_nivel(3) == "Conhecido", "nível 3")
	var presentes := Companheiro.chegar_em_casa(j, agora, rng)
	_checar(presentes.size() == 1, "nível 3: traz 1 fruta ao chegar em casa")
	_checar(Companheiro.chegar_em_casa(j, agora + 100, rng).is_empty(), "só uma vez por dia")
	Companheiro.ganhar(j, mi.uid, 1000)
	_checar(Companheiro.nivel(j, mi.uid) == 10 and Companheiro.titulo(j) == "Inseparável", "nível 10: Inseparável")
	_checar(is_equal_approx(Companheiro.mult_xp(j, mi), 1.05), "nível 7+: +5% de XP")
	_checar(Companheiro.segue_no_mapa(j) == mi, "nível 10: anda atrás no mapa")
	var outro := Mistico.criar("botinho", 12, rng)
	j.adicionar_mistico(outro, "Teste")
	Companheiro.escolher(j, outro)
	_checar(Companheiro.nivel(j, mi.uid) == 10 and Companheiro.nivel(j, outro.uid) == 0, "trocar não apaga a amizade do anterior")
	# quem anda com o mago acha fragmentos da própria família (pedido de 24/12)
	j.companheiro_uid = mi.uid
	var fk := Progressao.chave_fragmento(mi.especie_id)
	var tinha := j.inventario.quantidade(fk)
	var por := Companheiro.passos_por_fragmento(mi)
	for i in por - 1:
		Companheiro.andar(j)
	_checar(j.inventario.quantidade(fk) == tinha and Companheiro.passos_faltando(j, mi) == 1, "falta 1 casa para o fragmento")
	_checar(Companheiro.andar(j) == 1 and j.inventario.quantidade(fk) == tinha + 1, "%d casas: +1 fragmento" % por)
	for i in 10:
		Companheiro.andar(j)
	j.companheiro_uid = outro.uid
	Companheiro.andar(j)
	j.companheiro_uid = mi.uid
	_checar(Companheiro.passos_faltando(j, mi) == por - 10, "trocar de companheira guarda o que ela já andou")
	_checar(Companheiro.passos_por_fragmento(Mistico.criar("axolunia", 30, rng)) == 2 * por, "lendária anda o dobro por fragmento")
	_checar(Companheiro.andar(j, 0.0) == 0, "peso zero não conta")
	# missão "Um lar para alguém": escolheu + fruta + caminha e comedouro
	j.casa = {"nivel": 2}
	Casa.estado(j).moveis = [{"id": "caminha", "comodo": "casa_jogador_2", "x": 2, "y": 4, "giro": 0},
		{"id": "comedouro", "comodo": "casa_jogador_2", "x": 5, "y": 4, "giro": 0}]
	Companheiro.conferir_lar(j)
	_checar(String(j.missoes.m_lar.estado) == "pronta", "missão Um lar para alguém fica pronta (%s, %d)" % [j.missoes.m_lar.estado, Companheiro.passos_lar(j)])


func _horta_bonus() -> void:
	var j := _novo()
	var agora := 1_800_000_000
	var r := Casa.colher(j, "casa_jogador_3/14,3", agora, rng)
	_checar(String(r.item) in Casa.FRUTAS_HORTA and j.inventario.quantidade(String(r.item)) == 1, "horta dá fruta de captura")
	_checar(String(Casa.colher(j, "casa_jogador_3/14,3", agora + 3600, rng).item) == "", "horta: 24 h para crescer")
	_checar(String(Casa.colher(j, "casa_jogador_3/14,3", agora + 86400, rng).item) != "", "colhe de novo no dia seguinte")
	_checar(Casa.usar_bonus_do_dia(j, "arvore_cristal", agora) and not Casa.usar_bonus_do_dia(j, "arvore_cristal", agora + 10), "Árvore de Cristal: 1 por dia")
	_checar(Casa.elemento_do_dia(agora) in Dados.ELEMENTOS_REINO, "Altar: elemento do dia")


## Integração com o mundo: id antigo redireciona, porta de Ozne, cama e ação de móvel.
func _mundo() -> void:
	var j := _novo(12)
	j.adicionar_mistico(Mistico.criar("brasalim", 12, rng), "Teste")
	j.mundo.mapa = "casa_jogador"
	j.mundo.x = 6
	j.mundo.y = 7
	j.mundo["tutorial_visto"] = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 10:
		await process_frame
	_checar(cena.mapa.id == "casa_jogador_1", "save com casa_jogador abre na Cabana (%s)" % cena.mapa.id)
	_checar(cena.casa_ui.painel.visible, "painel da casa aparece dentro de casa")
	_checar(cena.mapa.passavel(cena.pos), "o mago fica num chão livre")
	# todo móvel com ação tem dica
	var com_acao := 0
	for k in cena.mapa.acoes:
		if String(cena.mapa.acoes[k].get("tipo", "")) == "movel":
			com_acao += 1
			_checar(String(cena.mapa.acoes[k].get("dica", "")).begins_with("[E]"), "dica do móvel %s" % cena.mapa.acoes[k].id)
	_checar(com_acao > 0, "móveis com ação na Cabana (%d células)" % com_acao)
	# Decorar
	cena.bloqueado = false
	cena.casa_ui.alternar_decorar()
	_checar(cena.casa_ui.decorando, "Modo Decorar abre")
	cena.casa_ui.sair_decorar()
	# sair pela porta leva a Ozne, na frente da casa
	cena._entrar_mapa("reino_inicial", Vector2i(45, 40))
	await process_frame
	_checar(not cena.casa_ui.painel.visible, "painel some fora de casa")
	_checar(String(cena.mapa.porta_em(Vector2i(45, 39)).get("mapa", "")) == "casa_jogador_1", "porta de Ozne leva à Cabana")
	cena.queue_free()
	await process_frame


## M1/M2: cada capital com 12 a 20 casas, marco no centro, 15 a 25 moradores (parados e em rotina), 2 a 3 casas
## que abrem, 2 a 3 pedidos e falas por papel sem repetir seguidas.
func _reinos_vivos() -> void:
	var formas := {}
	for tema in Dados.ELEMENTOS_REINO:
		var m := Mapa.carregar("reino_" + tema)
		var casas := 0
		for l in m.grade:
			casas += String(l).count("d") + String(l).count("i")
		_checar(casas >= 12 and casas <= 22, "%s: 12 a 20 casas de moradores + prédios (%d)" % [tema, casas])
		var gente := m.npcs.size() + m.passeios.size()
		_checar(gente >= 15 and gente <= 25, "%s: 15 a 25 moradores (%d)" % [tema, gente])
		_checar(String(m.predios.get("F", "")) == "marco_" + tema, "%s: marco do reino" % tema)
		var pedidos := 0
		var papeis := {}
		for k in m.npcs:
			if m.npcs[k].has("pedido"):
				pedidos += 1
				_checar(not Missoes.def(String(m.npcs[k].pedido)).is_empty(), "%s: pedido %s existe" % [tema, m.npcs[k].pedido])
			if m.npcs[k].has("papel"):
				papeis[String(m.npcs[k].papel)] = true
		_checar(pedidos >= 2 and pedidos <= 3, "%s: 2 a 3 pedidos (%d)" % [tema, pedidos])
		_checar(papeis.size() >= 5, "%s: papéis variados (%s)" % [tema, papeis.keys()])
		var rotinas := 0
		for ps in m.passeios:
			if ps.get("vaivem", false):
				rotinas += 1
				for pt in ps.pontos:
					_checar(m.passavel(Vector2i(int(pt[0]), int(pt[1]))) or m.tile(Vector2i(int(pt[0]), int(pt[1]))) == "N", "%s: rotina passa só por chão (%s)" % [tema, pt])
		_checar(rotinas >= 6, "%s: moradores com rotina (%d)" % [tema, rotinas])
		var abertas := 0
		for k in Interiores.dados().entradas.get("reino_" + tema, {}):
			if String(Interiores.dados().entradas["reino_" + tema][k].mapa).begins_with("int_morada_"):
				abertas += 1
		_checar(abertas >= 2 and abertas <= 3, "%s: 2 a 3 casas abrem por dentro (%d)" % [tema, abertas])
		# a forma da cidade muda de reino para reino (assinatura da faixa dos bairros)
		var assinatura := ""
		for y in range(32, 46):
			assinatura += String(m.grade[y]).substr(4, 64)
		formas[assinatura.hash()] = tema
	_checar(formas.size() == 7, "7 traçados diferentes (%d)" % formas.size())
	# falas sorteadas sem repetir a anterior
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var ant := ""
	var repetiu := false
	for i in 30:
		var f := Falas.sortear("fogo", "guarda", "teste", "Guarda", r)
		repetiu = repetiu or f == ant
		ant = f
	_checar(not repetiu, "falas não repetem seguidas")
	_checar(Falas.opcoes("agua", "morador").size() >= 6, "falas do morador da Água com dicas")


# ---------------------------------------------------------------- prints

func _cena(j: Jogador) -> Control:
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	return cena


func _prints() -> void:
	for n in range(1, 6):
		var j := _novo(50)
		j.casa = {"nivel": n}
		var mi := Mistico.criar(["brasalim", "botinho", "ramagal", "granitor", "colibrisa"][n - 1], 30, rng)
		j.adicionar_mistico(mi, "Teste")
		Companheiro.escolher(j, mi)
		var info := Casa.info_nivel(n)
		var dentro := Casa.base(String(info.mapa))
		j.mundo.mapa = String(info.mapa)
		j.mundo.x = dentro.chegada.x
		j.mundo.y = dentro.chegada.y
		j.mundo["tutorial_visto"] = true
		Casa.estado(j).aviso_bau = true
		var cena := _cena(j)
		for i in 90:
			await process_frame
		cena.bloqueado = false
		for c in cena.camada_modal.get_children():
			cena._fechar_modal(c)
		await _print("m_casa_%d" % n)
		if n == 1:
			cena._entrar_mapa("reino_inicial", Vector2i(45, 41))
			await _print("m_casa_fora_1")
		if n == 3:
			cena.casa_ui.alternar_decorar()
			Casa.estado(j).inventario_moveis["muda_vaso"] = 2
			Casa.estado(j).inventario_moveis["estatua_dragao"] = 1
			cena.casa_ui._pegar_novo("muda_vaso")
			cena.casa_ui.cursor = dentro.chegada + Vector2i(2, -2)
			await _print("m_decorar")
			cena.casa_ui.sair_decorar()
			j.inventario.adicionar("fragmento_minerio", 12)
			j.inventario.adicionar("pocao", 3)
			for idx in 9:
				j.inventario.adicionar("frag_" + String(Dados.especies.keys()[idx * 7]), 12 + idx * 40)
			for par_i in [["selo_cobre", 1400], ["selo_prata", 86], ["selo_ouro", 7], ["super_pocao", 12], ["jabuticaba_runica", 9], ["erva_cura", 33]]:
				j.inventario.adicionar(par_i[0], par_i[1])
			cena.casa_ui.abrir_armazem()
			var tb: TelaBauCasa = cena.camada_modal.get_child(-1)
			await _print("m_armazem")
			tb.materiais()
			tb.tocar(0, "selo_cobre")
			(tb.botoes.tudo as Button).pressed.emit()
			await create_timer(0.12).timeout
			await RenderingServer.frame_post_draw
			if DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_png("res://prints/m_armazem_voo.png")
			await create_timer(0.7).timeout
			_checar(int(Casa.estado(j).bau.selo_cobre) >= 1400 and j.inventario.quantidade("selo_cobre") == 0, "guardar tudo leva os selos")
			tb.tocar(1, "selo_cobre")
			await _print("m_armazem_item")
			(tb.botoes.q10 as Button).pressed.emit()
			_checar(j.inventario.quantidade("selo_cobre") == 10 and tb.sel == "selo_cobre", "pega 10 e segue escolhido")
			tb.tocar(1, "selo_cobre")
			tb.sel = ""
			tb.atualizar()
			(tb.botoes.f_frag as Button).pressed.emit()
			await _print("m_armazem_filtro")
			for c in cena.camada_modal.get_children():
				cena._fechar_modal(c)
			j.inventario.aco_negro = 9000
			cena.casa_ui.abrir_loja()
			await _print("m_loja_moveis")
			for c in cena.camada_modal.get_children():
				cena._fechar_modal(c)
			Companheiro.ganhar(j, mi.uid, 420)
			j.inventario.aco_negro = 4000
			cena.casa_ui.abrir_ampliar()
			await _print("m_ampliar")
			for c in cena.camada_modal.get_children():
				cena._fechar_modal(c)
			cena.casa_ui.abrir_diario_companheiro()
			await _print("m_diario_companheiro")
			for c in cena.camada_modal.get_children():
				cena._fechar_modal(c)
		if n == 5:
			cena._entrar_mapa("reino_inicial", Vector2i(44, 41))
			await _print("m_casa_fora_5")
			j.adicionar_mistico(Mistico.criar("forjarca", 50, rng), "Teste")
			var cint := Mistico.criar("brasalim", 30, rng)
			cint.cintilante = true
			j.adicionar_mistico(cint, "Teste")
			cena._entrar_mapa("casa_mansao_galeria", Vector2i(-1, -1), true)
			await _print("m_mansao_galeria")
		cena.queue_free()
		await process_frame


## Acréscimo de 14/12: coleção em sombra no Bestiário (nunca vista, vista, capturada e lendária).
func _print_sombra() -> void:
	var j := _novo(20)
	j.diario.especies_vistas["tatuzim"] = 1
	j.diario.especies_vistas["botinho"] = 1
	j.diario.especies_capturadas["brasalim"] = 1
	j.adicionar_mistico(Mistico.criar("brasalim", 10, rng), "Teste")
	var tela := TelaBestiario.new()
	tela.jogador = j
	root.add_child(tela)
	await process_frame
	tela.mostrar("brasalim")
	await _print("m_sombra_bestiario")
	tela.mostrar("botinho")
	await _print("m_sombra_vista")
	tela.mudar_filtro("lendaria")
	tela.mostrar("grimorix")
	await _print("m_sombra_lendarias")
	_checar(ArteCriatura.estado_especie(j, "brasalim") == "capturada" and ArteCriatura.estado_especie(j, "botinho") == "vista"
		and ArteCriatura.estado_especie(j, "grimorix") == "nunca", "estados da coleção em sombra")
	_checar(ArteCriatura.sombra_de(j, "grimorix") == ArteCriatura.Sombra.LENDARIA, "lendária nunca vista: sombra com brilho")
	_checar(ArteCriatura.sombra_de(null, "grimorix") == ArteCriatura.Sombra.NADA, "galeria de teste: tudo revelado")
	tela.queue_free()
	await process_frame


func _print_reinos() -> void:
	for tema in Dados.ELEMENTOS_REINO:
		var j := _novo(30)
		j.adicionar_mistico(Mistico.criar("brasalim", 20, rng), "Teste")
		j.mundo.mapa = "reino_" + tema
		j.mundo.x = 35
		j.mundo.y = 39 if tema in ["fogo", "agua", "pantano"] else 40
		j.mundo["tutorial_visto"] = true
		var cena := _cena(j)
		for i in 60:
			await process_frame
		cena.bloqueado = false
		for c in cena.camada_modal.get_children():
			cena._fechar_modal(c)
		cena._t = 3.0
		await _print("m_reino_%s" % tema)
		if tema in ["fogo", "floresta"]:
			cena.pos = Vector2i(35, 25)
			cena.pos_vis = Vector2(cena.pos)
			await _print("m_marco_%s" % tema)
		cena.queue_free()
		await process_frame


func _print(nome: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
