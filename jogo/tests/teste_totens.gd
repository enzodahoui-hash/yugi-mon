extends SceneTree
## Fase K (docs/briefings/exploracao-e-colecao.md): totens rúnicos (K1), itens abundantes e mochila (K2),
## arremesso automático (K3), Vela do Laço (K4), Chá do Estudo (K5), XP de coleção (K6), mago até 80 (K9),
## save antigo sem os campos novos. Simula a progressão antes/depois do XP de coleção.
## Com vídeo, salva o mundo com o totem, a tela de Coleção (Místicos, Espécies em sombra) e a expedição.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_totens.json"  # nunca toca no save real
	Config.caminho = "user://teste_config_totens.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Config.recarregar()
	Dados.garantir()
	rng.seed = 4242
	_mapas()
	_totem()
	_itens_e_mochila()
	_automatica()
	_efeitos()
	_xp_colecao()
	_nivel_80()
	_save()
	_simular_progressao()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("TOTENS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


## 8 a 12 totens por reino, ao lado de uma trilha, alcançáveis a partir da chegada.
func _mapas() -> void:
	for id in ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_neve", "reino_pantano", "reino_vento", "reino_pedra"]:
		var m := Mapa.carregar(id)
		var tot := m.encontrar("@")
		_checar(tot.size() >= 4 and tot.size() <= 6, "%s tem 4 a 6 totens (%d)" % [id, tot.size()])
		_checar(not m.passavel(tot[0]), "%s: totem bloqueia a passagem" % id)
		# BFS a partir da chegada
		var ini := m.chegada if m.chegada != Vector2i(-1, -1) else m.encontrar("S")[0]
		var visto := {ini: true}
		var fila: Array = [ini]
		while not fila.is_empty():
			var c: Vector2i = fila.pop_front()
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = c + d
				if m.dentro(n) and not visto.has(n) and (m.passavel(n) or m.porta_em(n).size() > 0):
					visto[n] = true
					fila.append(n)
		for t in tot:
			var alcanca := false
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if visto.has(t + d):
					alcanca = true
			_checar(alcanca, "%s: totem %s alcançável" % [id, t])


func _totem() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	var agora := 1_800_000_000.0
	var xp0 := j.xp
	var r := Colecao.girar_totem(j, "reino_inicial:10,10", rng, agora)
	_checar(r.ok, "1º giro funciona")
	var n := 0
	for id in r.itens:
		n += 1
	_checar(n >= 1 and n <= 6, "giro dá itens")
	_checar(int(r.xp) == 75 and r.primeiro_do_dia, "1º giro do dia dá 25 + 50 XP (%d)" % int(r.xp))
	_checar(j.xp - xp0 == 75 or j.nivel > 1, "XP de mago entra")
	_checar(int(j.diario.get("totens_girados", 0)) == 1, "contador no diário")
	var r2 := Colecao.girar_totem(j, "reino_inicial:10,10", rng, agora + 60)
	_checar(not r2.ok, "recarga de 3 minutos")
	var r3 := Colecao.girar_totem(j, "reino_inicial:10,10", rng, agora + 181)
	_checar(r3.ok and int(r3.xp) == 25 and not r3.primeiro_do_dia, "depois da recarga: 25 XP")
	# selos de ouro só a partir do nível 20
	var j2 := Jogador.novo("T2", "fogo", rng)
	for i in 300:
		var g := Colecao.girar_totem(j2, "k%d" % i, rng, agora)
		_checar(not g.itens.has("selo_ouro") and not g.itens.has("super_pocao"), "nível 1 não ganha Selo de Ouro nem Super Poção")
		if not g.ok:
			break
		for id in g.itens:
			j2.inventario.remover(id, j2.inventario.quantidade(id))  # não deixa a mochila lotar


func _itens_e_mochila() -> void:
	var j := Jogador.novo("T", "agua", rng)
	_checar(j.inventario.quantidade("selo_cobre") == 20, "começa com 20 selos de cobre")
	_checar(j.inventario.quantidade("pocao") == 10, "começa com 10 poções")
	_checar(j.inventario.quantidade("reviver") == 3, "começa com 3 Essências de Retorno")
	var loja: Dictionary = Mapa.carregar("reino_inicial").loja
	_checar(int(loja.selo_cobre) <= 10 and int(loja.pocao) <= 10, "selo e poção baratos na loja")
	_checar(Colecao.limite_mochila() == 0, "mochila sem limite (pedido do dono)")
	j.inventario.adicionar("pocao", 4000)
	_checar(not Colecao.mochila_cheia(j), "mochila nunca enche")
	j.inventario.remover("pocao", 4000)
	_checar(Colecao.descartar(j, "pocao", 2) and j.inventario.quantidade("pocao") == 8, "lixeira descarta")
	var aco := j.inventario.aco_negro
	_checar(Colecao.preco_venda("selo_ouro") == 60 and Colecao.preco_venda("selo_prata") == 22, "a revenda dos selos não subiu com o preço")
	_checar(Colecao.preco_venda("pocao") == 5, "poção vende pela metade do preço da loja")
	_checar(Colecao.vender(j, "pocao", 1) == 5 and j.inventario.aco_negro == aco + 5, "vender 1")
	_checar(Colecao.vender(j, "pocao", -1) == 35 and j.inventario.quantidade("pocao") == 0, "vender tudo")


func _automatica() -> void:
	_checar(not Config.captura_automatica(), "captura automática desligada por padrão (a janela deixa escolher o selo)")
	Config.definir_captura_automatica(true)
	Config.recarregar()
	_checar(Config.captura_automatica(), "opção salva ligada")
	var tela: Control = load("res://scenes/batalha.tscn").instantiate()
	var j := Jogador.novo("T", "fogo", rng)
	tela.jogador = j
	_checar(tela.selo_automatico() == "cobre", "selo padrão cobre")
	j.selo_padrao = "prata"
	_checar(tela.selo_automatico() == "cobre", "sem prata, usa o que tem")
	j.inventario.adicionar("selo_prata", 2)
	_checar(tela.selo_automatico() == "prata", "padrão prata")
	tela.free()


func _efeitos() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	_checar(Colecao.usar_efeito(j, "cha_estudo") != "", "sem chá não acende")
	j.inventario.adicionar("cha_estudo", 3)
	j.inventario.adicionar("vela_laco", 1)
	_checar(Colecao.usar_efeito(j, "cha_estudo") == "", "acende o chá")
	_checar(is_equal_approx(Colecao.efeito_restante(j, "cha_estudo"), 1800.0), "30 minutos")
	_checar(Colecao.usar_efeito(j, "cha_estudo") == "", "acumula")
	_checar(Colecao.usar_efeito(j, "cha_estudo") != "", "não passa de 60 min")
	_checar(j.inventario.quantidade("cha_estudo") == 1, "o terceiro não foi gasto")
	_checar(Colecao.mult_xp(j) == 2, "chá dobra o XP")
	var m := Mistico.criar("brasalim", 10, rng)
	var xp0 := m.xp
	Colecao.dar_xp_mistico(j, m, 10)
	_checar(m.xp - xp0 == 20 or m.nivel > 10, "XP do Místico em dobro")
	_checar(Colecao.usar_efeito(j, "vela_laco") == "", "acende a vela")
	var comum := Mistico.criar("brasalim", 10, rng)
	_checar(Colecao.captura_direta(j, comum), "vela: comum vai direto")
	comum.cintilante = true
	_checar(not Colecao.captura_direta(j, comum), "vela: cintilante tem batalha")
	var lend := ""
	for id in Dados.especies:
		if Dados.especies[id].raridade == "lendaria":
			lend = id
			break
	_checar(not Colecao.captura_direta(j, Mistico.criar(lend, 50, rng)), "vela: lendária tem batalha")
	var acabou := Colecao.avancar_efeitos(j, 1801.0)
	_checar("Vela do Laço" in acabou and not Colecao.efeito_ativo(j, "vela_laco"), "vela apaga")
	_checar(Colecao.efeito_ativo(j, "cha_estudo"), "chá continua (60 min)")


func _xp_colecao() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 1
	j.xp = 0
	var m := Mistico.criar("marevoa", 5, rng)
	var primeira := Colecao.primeira_captura(j, m.especie_id)
	_checar(primeira, "1ª captura da linha")
	j.adicionar_mistico(m)
	var total0 := _xp_total(j)
	Colecao.ao_capturar(j, m, primeira)
	_checar(_xp_total(j) - total0 == 600, "captura nova: 100 + 500 (%d)" % (_xp_total(j) - total0))
	_checar(not Colecao.primeira_captura(j, m.especie_id), "a 2ª já não é nova")
	var c := Mistico.criar("marevoa", 5, rng)
	c.cintilante = true
	total0 = _xp_total(j)
	Colecao.ao_capturar(j, c, false, true)
	_checar(_xp_total(j) - total0 == 650, "cintilante + Excelente: 100 + 50 + 500")
	total0 = _xp_total(j)
	Colecao.ao_evoluir(j, "ondaris")
	_checar(_xp_total(j) - total0 == 1500, "1ª evolução da espécie: 500 + 1000")
	total0 = _xp_total(j)
	Colecao.ao_evoluir(j, "ondaris")
	_checar(_xp_total(j) - total0 == 500, "evolução repetida: 500")


func _xp_total(j: Jogador) -> int:
	var t := j.xp
	for n in range(1, j.nivel):
		t += Progressao.xp_para_nivel_mago(n)
	return t


func _nivel_80() -> void:
	_checar(int(Dados.progressao.mago.nivel_max) == 80, "mago até o 80")
	_checar(Progressao.classe_do_mago(65).id == "grao_mago" and int(Progressao.classe_do_mago(65).deck_max) == 22, "Grão-Mago no 65 (deck 22)")
	_checar(Progressao.classe_do_mago(80).id == "lenda_arcana" and int(Progressao.classe_do_mago(80).deck_max) == 25, "Lenda Arcana no 80 (deck 25)")
	_checar(Progressao.xp_para_nivel_mago(49) == 34300, "49→50 custa 34.300")
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 50
	j.xp = 0
	var ouro0 := j.inventario.quantidade("selo_ouro")
	var ess0 := j.inventario.essencia_arcana
	var falta := 0
	for n in range(50, 80):
		falta += Progressao.xp_para_nivel_mago(n)
	j.dar_xp(falta)
	_checar(j.nivel == 80, "chega ao 80")
	_checar(j.inventario.quantidade("selo_ouro") - ouro0 == 18, "6 recompensas (55..80) com 3 Selos de Ouro")
	_checar(j.inventario.essencia_arcana - ess0 == 6, "Essência nas recompensas")
	_checar(j.recompensas_nivel.size() == 6, "recompensas registradas")
	j.dar_xp(99999999)
	_checar(j.nivel == 80, "não passa do 80")
	_checar(Aprendizes.limite_nivel({"posto": 3}, 80) <= 50, "aprendiz Mago limitado ao 50 dos Místicos")


func _save() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.inventario.adicionar("cha_estudo")
	Colecao.usar_efeito(j, "cha_estudo")
	j.selo_padrao = "ouro"
	j.recompensas_nivel = [55]
	j.salvar()
	var c := Jogador.carregar()
	_checar(c.selo_padrao == "ouro", "selo padrão no save")
	_checar(is_equal_approx(Colecao.efeito_restante(c, "cha_estudo"), 1800.0), "chá no save")
	_checar(c.recompensas_nivel == [55], "recompensas no save")
	# save antigo, sem os campos da Fase K
	var d := j.to_dict()
	for k in ["efeitos", "selo_padrao", "expedicao", "recompensas_nivel"]:
		d.erase(k)
	var antigo := Jogador.from_dict(d)
	_checar(antigo.selo_padrao == "cobre" and antigo.efeitos.is_empty() and antigo.expedicao.is_empty(), "save antigo abre com os padrões")


## Progressão do mago: horas de jogo até o 30, 50 e 80, sem e com o XP de coleção.
## Hora típica: 30 vitórias selvagens, 8 capturas (2 espécies novas por hora enquanto houver), 15 giros de totem
## (1 primeiro do dia a cada 2 horas), 1 evolução a cada 2 horas (metade são 1ª evolução da espécie).
func _simular_progressao() -> void:
	var especies := TelaBestiario.ordem_bestiario().size()
	for com_colecao in [false, true]:
		var nivel := 1
		var xp := 0.0
		var horas := 0.0
		var novas := 0
		var marcos := {}
		while nivel < 80 and horas < 2000:
			horas += 0.1
			var nv_cri := mini(50, nivel)
			var ganho := 30.0 * (15 + nv_cri * 3) * 0.1
			if com_colecao:
				var n_novas := 2.0 if novas < especies else 0.0
				novas += 1 if fmod(horas, 0.5) < 0.1 else 0
				ganho += (8.0 * 100.0 + n_novas * 500.0) * 0.1
				ganho += (15.0 * 25.0 + 0.5 * 50.0) * 0.1
				ganho += 0.5 * (500.0 + 0.5 * 1000.0) * 0.1
			xp += ganho
			while nivel < 80 and xp >= Progressao.xp_para_nivel_mago(nivel):
				xp -= Progressao.xp_para_nivel_mago(nivel)
				nivel += 1
				if nivel in [30, 50, 80]:
					marcos[nivel] = horas
		print("PROGRESSÃO %s: nível 30 em %.1f h, 50 em %.1f h, 80 em %.1f h" % ["com coleção" if com_colecao else "só batalha ", marcos.get(30, -1.0), marcos.get(50, -1.0), marcos.get(80, -1.0)])


# ================================================================ prints

func _prints() -> void:
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	j.nivel = 22
	for id in ["marevoa", "ramagal", "granitor", "ventrilho", "gelino", "lodrako", "fumarel", "brasalim"]:
		var m := Mistico.criar(id, rng.randi_range(8, 24), rng)
		m.sortear_sexo(rng)
		j.adicionar_mistico(m, "Teste")
	j.estabulo[2].favorito = true
	j.estabulo[3].cintilante = true
	j.estabulo[3].cor_giro = 0.5
	j.estabulo[4].hp = j.estabulo[4].hp_max / 4
	j.inventario.adicionar("jabuticaba_runica", 3)
	j.inventario.adicionar("caja_gemeo", 1)
	j.inventario.adicionar("selo_prata", 6)
	j.inventario.adicionar("vela_laco", 2)
	j.inventario.adicionar("cha_estudo", 2)
	j.inventario.adicionar("carta_aleatoria", 1)
	Colecao.usar_efeito(j, "cha_estudo")
	Colecao.usar_efeito(j, "vela_laco")
	j.mundo.tutorial_visto = true
	# mundo perto de um totem
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	var tot: Array[Vector2i] = Mapa.carregar("reino_inicial").encontrar("@")
	var mp := Mapa.carregar("reino_inicial")
	var alvo: Vector2i = tot[0]
	var lado := Vector2i.LEFT
	for t in tot:
		if mp.zona_em(t).get("especies", []).is_empty() and (mp.passavel(t + Vector2i.LEFT) or mp.passavel(t + Vector2i.RIGHT)):
			alvo = t
			lado = Vector2i.LEFT if mp.passavel(t + Vector2i.LEFT) else Vector2i.RIGHT
			break
	j.mundo.mapa = "reino_inicial"
	j.mundo.x = alvo.x + lado.x
	j.mundo.y = alvo.y
	root.add_child(cena)
	for i in 240:
		await process_frame
	cena.direcao = -lado
	await _print("k_totem_pronto")
	cena.girar_totem(alvo)
	for i in 6:
		await process_frame
	await _print("k_totem_girando")
	for i in 90:
		await process_frame
	await _print("k_totem_usado")
	cena.abrir_colecao()
	for i in 10:
		await process_frame
	await _print("k_colecao")
	var col: TelaColecao = null
	for c in cena.camada_modal.get_children():
		if c is TelaColecao:
			col = c
	col.aba = "especies"
	col.atualizar()
	await _print("k_colecao_especies")
	col.aba = "misticos"
	col.elemento = "agua"
	col.atualizar()
	await _print("k_colecao_filtro")
	col.elemento = ""
	col.abrir_expedicao()
	await _print("k_expedicao")
	cena.queue_free()
	await process_frame


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
