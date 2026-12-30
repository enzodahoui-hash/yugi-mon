extends SceneTree
## Melhorias das batalhas: previsão de dano fiel, automático, velocidade, ficha da criatura, resumo do
## fim e arena sem criatura em cima de criatura. Nas regras e nas duas telas, com prints.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_combate.json"
	Config.caminho = "user://teste_combate.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Dados.garantir()
	rng.seed = 77
	_previsao()
	_pm_da_bolsa()
	_automatico()
	_resumo()
	_velocidade()
	if DisplayServer.get_name() != "headless":
		await _tela_comum()
		await _tela_duelo()
	print("COMBATE: OK" if falhas == 0 else "COMBATE: %d FALHAS" % falhas)
	quit(falhas)


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _time(ids: Array, nivel: int) -> Array[Mistico]:
	var t: Array[Mistico] = []
	for id in ids:
		t.append(Mistico.criar(id, nivel, rng))
	return t


## O que a tela promete tem de ser o que o golpe faz: todo golpe com dano, em alvos variados.
func _previsao() -> void:
	var especies: Array = Dados.especies.keys()
	var fora := 0
	var n := 0
	for gid in Dados.golpes:
		if int(Dados.golpes[gid].poder) <= 0:
			continue
		for k in 3:
			var a := Mistico.criar(especies[rng.randi() % especies.size()], 20, rng)
			var ini := Mistico.criar(especies[rng.randi() % especies.size()], 20, rng, null, 8.0)
			var b := Batalha.new([a] as Array[Mistico], ini, [], n + 1)
			if k == 1:
				ini.buffs.escudo = {"turnos": 3, "valor": 15}
				a.buffs.buff_atk = {"turnos": 3, "valor": 0.5}
			elif k == 2:
				a.buffs.foco = {"turnos": 3, "valor": 1}
				ini.buffs.marcado = {"turnos": 3, "valor": 1}
			var p := b.previsao(a, ini, gid)
			if p.motivo != "":
				continue
			var g: Dictionary = Dados.golpes[gid].duplicate()
			g["_id"] = gid
			if k != 2:
				g["critico"] = 0.0
			g["precisao"] = 1.0
			var total := b._golpe_em(a, ini, g, true)
			n += 1
			if total < int(p.min) - 2 or total > int(p.max) + 2:
				if g.get("critico", 0.0) > 0.0 and total <= int(p.max) * 1.5 + 2:
					continue
				fora += 1
				if fora <= 6:
					print("  fora da previsão: %s (%d) %d a %d, saiu %d" % [gid, k, p.min, p.max, total])
	print("previsão: %d golpes conferidos, %d fora" % [n, fora])
	_ok(fora == 0, "previsão igual ao dano de verdade")
	# teto da batalha amigável e nocaute
	var m := Mistico.criar(especies[0], 10, rng)
	var forte := Mistico.criar(especies[1], 60, rng)
	var ba := Batalha.new([m] as Array[Mistico], forte, [], 1)
	ba.amigavel = true
	var am := ba.ameaca()
	_ok(not am.is_empty(), "o inimigo tem um golpe perigoso")
	if not am.is_empty() and not Dados.golpes[am.gid].has("acertos"):
		_ok(int(am.previsao.max) <= ceili(m.hp_max * 0.34), "a ameaça respeita o teto da batalha comum")
	forte.hp = 1
	_ok(String(ba.previsao(m, forte, GOLPE).nocaute) == "certo", "nocaute certo com o alvo em 1 de vida")


## O PM que a luta mostra (30/12) é o PM com que a criatura entra na bolsa, de verdade.
func _pm_da_bolsa() -> void:
	for id in ["rubrossauro", "brasalim", "marevoa", "gelino", "zenitar"]:
		for nivel in [8, 23, 45]:
			for alfa in [false, true]:
				var j := Jogador.novo("T", "fogo", rng)
				var ini := Campanha.criar_selvagem(id, nivel, 3, rng)
				if alfa:
					Alfa.engrossar(ini)
				var na_luta := ini.pm()
				var mostra := Progressao.pm_na_bolsa(ini)
				var b := Batalha.new(_time(["gelino"], 40), ini, [], 3)
				b.estado = Batalha.Estado.CAPTURADO
				Campanha.aplicar_resultado(j, b, "teste")
				_ok(j.estabulo.back() == ini and ini.pm() == mostra, "%s do %d: mostra PM %d e chega com %d" % [id, nivel, mostra, ini.pm()])
				_ok(mostra < na_luta, "%s do %d: o PM inflado da luta (%d) não aparece" % [id, nivel, na_luta])


const GOLPE := "investida"


func _automatico() -> void:
	var v := {"auto": 0, "primeiro": 0}
	var ids := ["brasalim", "marevoa", "gelino"]
	var total := 120
	for modo in v:
		for i in total:
			var r := RandomNumberGenerator.new()
			r.seed = 900 + i
			var t: Array[Mistico] = []
			for id in ids:
				t.append(Mistico.criar(id, 14, r))
			var esp: Array = Dados.especies.keys()
			var ini := Mistico.criar(esp[r.randi() % esp.size()], 16, r, null, 2.6, 1.25)
			var b := Batalha.new(t, ini, ["furia_arcana", "furia_arcana"], i + 1)
			b.comecar()
			var p := 0
			while p < 400 and b.estado in [Batalha.Estado.AGUARDANDO_JOGADOR, Batalha.Estado.TROCA_OBRIGATORIA]:
				p += 1
				if modo == "auto" or b.estado == Batalha.Estado.TROCA_OBRIGATORIA:
					b.acao_automatica()
				else:
					b.jogador_golpe(0)
			_ok(p < 400, "a luta acaba (%s %d)" % [modo, i])
			if b.estado == Batalha.Estado.CAPTURA:
				v[modo] += 1
	print("automático vence %d de %d; só o primeiro golpe, %d" % [v.auto, total, v.primeiro])
	_ok(v.auto >= v.primeiro, "o automático joga pelo menos tão bem quanto apertar sempre o primeiro golpe")


func _resumo() -> void:
	var a := _time(["brasalim", "marevoa", "gelino"], 20)
	var c := _time(["brasalim", "marevoa", "gelino"], 18)
	var b := BatalhaEstrategica.new(a, c, _modo(), 5, [], [])
	var r := ResumoBatalha.new(b)
	var soma := [0]
	b.golpe_acertou.connect(func(ini, valor, _m, _h, _x): soma[0] += valor if ini else 0)
	b.comecar()
	var p := 0
	while b.pode_agir() and p < 200:
		b.acao_automatica()
		p += 1
	var causado := 0
	var recebido := 0
	var quedas := 0
	for m in a:
		causado += int(r.de(m).causado)
		quedas += int(r.de(m).derrubou)
	for m in c:
		recebido += int(r.de(m).recebido)
	_ok(recebido == soma[0] and causado <= recebido and causado > 0, "o resumo soma o dano certo")
	_ok(quedas <= 3 and r.destaque(a) != null and r.texto_maior() != "", "destaque e maior golpe")


func _modo() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/modos_batalha.json")).modos.mago


func _velocidade() -> void:
	_ok(Config.velocidade_batalha() == 1, "começa em ×1")
	Config.definir_velocidade_batalha(3)
	Config._carregado = false
	_ok(Config.velocidade_batalha() == 3, "a velocidade fica guardada")
	Config.definir_velocidade_batalha(1)


func _foto(nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/combate_%s.png" % nome)


func _livre(t: Node, campo: String) -> void:
	for i in 1500:
		if not t.get(campo):
			return
		await process_frame


func _tela_comum() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	var t := _time(["brasalim", "marevoa", "gelino"], 22)
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	cena.jogador = j
	cena.time_inicial = t
	var ini := Mistico.criar("marevoa", 22, rng, null, 2.6, 1.25)
	cena.inimigo_inicial = ini
	cena.amigavel = true
	root.add_child(cena)
	await _livre(cena, "_tocando")
	await create_timer(1.6).timeout
	_ok(is_equal_approx(Engine.time_scale, 1.0), "tempo normal enquanto o jogador pensa")
	var bs: Array = cena.caixa_golpes.get_children().filter(func(n): return n is BotaoGolpe and not n.is_queued_for_deletion())
	_ok(bs.size() == t[0].golpes.size() and int(bs[0].previsao.media) > 0, "botões com dano previsto")
	_ok(cena.perigo_lbl.visible, "mostra o golpe perigoso do inimigo")
	cena._previa = bs[0].previsao
	await _foto("comum")
	cena._previa = {}
	# nenhuma carta, aviso de perigo ou lista de troca pode passar da borda da tela
	var guardada: String = cena.batalha.carta_atual
	for cid in Dados.cartas:
		cena.batalha.carta_atual = cid
		cena._atualizar()
		await process_frame
		_ok(cena.carta_painel.get_global_rect().end.y <= 720.0, "carta cabe na tela: %s (%d)" % [cid, cena.carta_painel.get_global_rect().end.y])
		_ok(cena.caixa_troca.get_global_rect().end.x <= 1280.0, "lista de troca dentro da tela com %s" % cid)
	cena.batalha.carta_atual = "nevoa_toxica"
	cena._atualizar()
	cena.perigo_lbl.text = "Teia Peçonhenta dos Sete Reinos tira 1234 ▲ · pode derrubar!"
	cena.perigo_lbl.add_theme_font_size_override("font_size", 12)
	await process_frame
	_ok(cena.perigo_lbl.get_global_rect().end.x <= 1246.0, "aviso de perigo dentro do painel")
	await _foto("carta_longa")
	cena.batalha.carta_atual = guardada
	# o painel do inimigo cabe com qualquer espécie, mesmo Alfa Dourado, presa e acima do nível de chegada
	cena.alfa = true
	cena.dourado = true
	cena.batalha.aprisionado = true
	for id in Dados.especies:
		var g := Mistico.criar(id, 50, rng, {"hp": 15, "atk": 15, "def": 15}, 4.0, 1.4)
		g.cintilante = true
		g.sexo = "macho"
		cena.batalha.inimigo = g
		cena._hp_vis.ini = [g.hp, g.hp_max]
		cena._atualizar()
		await process_frame
		_ok(cena.els_ini.get_parent().get_global_rect().end.x <= 1250.0 and cena.sub_ini.get_global_rect().end.x <= 1250.0, "painel do inimigo cabe: %s (%d; linhas %d e %d)" % [g.nome, cena.sub_ini.get_global_rect().end.x, cena.sub_ini.get_parent().get_combined_minimum_size().x, cena.els_ini.get_combined_minimum_size().x])
	cena.alfa = false
	cena.dourado = false
	cena.batalha.aprisionado = false
	cena.batalha.inimigo = ini
	cena._hp_vis.ini = [ini.hp, ini.hp_max]
	cena._atualizar()
	var cl := InputEventMouseButton.new()
	cl.button_index = MOUSE_BUTTON_LEFT
	cl.pressed = true
	cena._toque_na_criatura(cl, false)
	await create_timer(0.3).timeout
	_ok(FichaBatalha.aberta(cena.tela), "ficha abre ao tocar no inimigo")
	await _foto("ficha")
	cena._toque_na_criatura(cl, false)
	_ok(not FichaBatalha.aberta(cena.tela), "ficha fecha no segundo toque")
	Config.definir_velocidade_batalha(3)
	cena._pintar_controles()
	ini.atk = roundi(ini.atk * 0.4)  # a luta é sorteada: sem isto o automático perde 7 em cada 100
	cena._alternar_auto()
	var viu_rapido := false
	for i in 6000:
		await process_frame
		viu_rapido = viu_rapido or Engine.time_scale > 2.5
		if not cena._tocando and cena.batalha.estado in [Batalha.Estado.CAPTURA, Batalha.Estado.DERROTA]:
			break
	_ok(viu_rapido, "×3 acelera as animações")
	_ok(cena.batalha.estado == Batalha.Estado.CAPTURA, "o automático venceu sozinho e parou na captura")
	_ok(is_equal_approx(Engine.time_scale, 1.0), "tempo normal no fim da luta")
	cena.auto_ligado = false
	cena.batalha.desistir_captura()
	cena._mostrar_fim()
	await create_timer(1.2).timeout
	await _foto("fim")
	_ok(cena.sobreposicao.find_children("*", "PainelResumo", true, false).size() == 1 or cena.sobreposicao.find_children("*", "VBoxContainer", true, false).any(func(n): return n is PainelResumo), "resumo no fim")
	cena.queue_free()
	await process_frame


func _tela_duelo() -> void:
	Config.definir_velocidade_batalha(1)
	var tela := TelaEstrategica.new()
	tela.jogador = Jogador.novo("Teste", "fogo", rng)
	tela.time_jogador = _time(["brasalim", "marevoa", "gelino"], 22)
	tela.time_inimigo = _time(["gelino", "brasalim", "marevoa"], 20)
	tela.modo = _modo()
	tela.nome_adversario = "Treinadora Vela"
	tela.entrada_animada = false
	root.add_child(tela)
	await process_frame
	# na mesma linha, os centros ficam a pelo menos 3/4 do corpo um do outro
	for y in 3:
		for x in 2:
			var d: float = absf(tela.pos_casa(true, Vector2i(x, y)).x - tela.pos_casa(true, Vector2i(x + 1, y)).x)
			_ok(d >= 0.75 * tela.TAM * tela._esc_f(y), "casas vizinhas afastadas (linha %d)" % y)
	for c in [Vector2i(2, 0), Vector2i(2, 2)]:
		var px: float = tela.pos_casa(true, c).x
		_ok(px - tela.TAM * 0.42 > 0.0, "a última coluna cabe na tela")
	tela.comecar_luta()
	await _livre(tela, "tocando")
	await create_timer(0.4).timeout
	await _foto("duelo")
	tela.escolher_golpe(0)
	await create_timer(0.2).timeout
	await _foto("duelo_alvo")
	_ok(tela.alvo_sugerido(tela._gid_escolhido()) != null, "sugere um alvo")
	tela._cancelar_escolha()
	FichaBatalha.abrir(tela.camada_ui, tela.time_inimigo[0], false)
	await create_timer(0.3).timeout
	await _foto("duelo_ficha")
	FichaBatalha.fechar(tela.camada_ui)
	tela._velocidade = 3.0
	tela._alternar_auto()
	for i in 9000:
		await process_frame
		if not tela.tocando and tela.batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
			break
	_ok(tela.batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA], "o automático leva o duelo até o fim")
	await create_timer(1.4).timeout
	await _foto("duelo_fim")
	_ok(tela.camada_ui.has_node("Resumo"), "resumo do duelo")
	_ok(is_equal_approx(Engine.time_scale, 1.0), "tempo normal depois do duelo")
	tela.queue_free()
	await process_frame
