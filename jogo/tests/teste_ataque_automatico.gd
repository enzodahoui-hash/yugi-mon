extends SceneTree
## Ataques automáticos: o golpe do plano (alternando ou sempre o mesmo), quem está de frente, o rival na mesma
## regra, o aprendiz fora da escolha, o plano no save e a tela (formação, duelo e raid).

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, txt: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", txt)


func _initialize() -> void:
	Dados.garantir()
	rng.seed = 11
	Config.caminho = "user://teste_ataque_auto.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Config.recarregar()
	_rodar.call_deferred()


func _time(ids: Array, nivel: int) -> Array[Mistico]:
	var t: Array[Mistico] = []
	for id in ids:
		t.append(Mistico.criar(id, nivel, rng))
	return t


func _modo() -> Dictionary:
	var m: Dictionary = Modos.modo("mago").duplicate(true)
	m["cartas"] = false
	return m


func _foto(nome: String) -> void:
	for i in 8:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/auto_%s.png" % nome)


func _rodar() -> void:
	_alvos()
	_golpes()
	_save()
	await _tela_duelo()
	await _tela_raid()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	print("ATAQUE AUTOMATICO OK" if falhas == 0 else "ATAQUE AUTOMATICO COM %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)


func _batalha() -> BatalhaEstrategica:
	return BatalhaEstrategica.new(_time(["brasalim", "marevoa", "gelino"], 20), _time(["gelino", "brasalim", "marevoa"], 20), _modo(), 5)


func _alvos() -> void:
	var b := _batalha()
	for k in 3:  # cada um na frente do seu par: frente, meio e trás em linhas diferentes
		b.casa[b.time[k]] = Vector2i(k, k)
		b.casa[b.inimigos[k]] = Vector2i(k, k)
	for k in 3:
		_ok(b.alvo_de_frente(b.time[k]) == b.inimigos[k], "ataca quem está na mesma casa (%d)" % k)
		_ok(b.alvo_de_frente(b.inimigos[k]) == b.time[k], "o rival também (%d)" % k)
	b.casa[b.inimigos[2]] = Vector2i(0, 2)
	_ok(b.alvo_de_frente(b.time[2]) == b.inimigos[2], "casa vazia: quem está na mesma linha")
	b.inimigos[0].hp = 0
	_ok(b.alvo_de_frente(b.time[0]) == b.inimigos[1], "caiu: vai para o mais perto")
	b.inimigos[1].hp = 0
	b.inimigos[2].hp = 0
	_ok(b.alvo_de_frente(b.time[0]) == null, "ninguém de pé")


## Joga pelo plano anotando golpe e alvo de cada vez.
func _golpes() -> void:
	for plano in ["", "0", "1"]:
		var b := _batalha()
		b.rival_pelo_plano = true
		for m in b.time + b.inimigos:
			m.hp_max *= 40
			m.hp = m.hp_max
			if plano != "":
				m.plano = m.golpes[int(plano)]
		b.comecar()
		var usados := {}
		var errados := 0
		for i in 24:
			if not b.pode_agir():
				break
			var m := b.atual
			var esperado := b.golpe_do_plano(m)
			var livres: Array = m.golpes.filter(func(g): return b.golpe_usavel(m, g))
			if plano != "" and m.plano in livres and not m.buffs.has("carga") and b.valor_ia(m, b.alvo_de_frente(m), m.plano, b.dano_estimado(m, b.alvo_de_frente(m), m.plano)) > 0.0 and esperado != m.plano:
				errados += 1
			if not usados.has(m):
				usados[m] = []
			usados[m].append(esperado)
			b.acao_do_plano()
		_ok(errados == 0, "plano %s: usa sempre o golpe escolhido quando ele está livre" % plano)
		if plano == "":
			for m in usados:
				_ok(usados[m][0] == m.golpes[0], "%s começa pelo 1º golpe" % m.nome)
				_ok(m.golpes[1] in usados[m] or usados[m].size() < 2, "%s passa pelo 2º golpe" % m.nome)
	var b2 := _batalha()
	b2.comecar()
	var m2 := b2.atual
	m2.plano = "golpe_que_saiu"
	_ok(b2.golpe_do_plano(m2) in m2.golpes, "golpe trocado por outro: volta a alternar")
	_ok(PainelPlano.plano_de(m2) == "", "o painel mostra que alterna")


func _save() -> void:
	var m := Mistico.criar("brasalim", 20, rng)
	_ok(m.plano == "", "começa alternando")
	m.plano = m.golpes[1]
	_ok(Mistico.from_dict(m.to_dict()).plano == m.golpes[1], "o plano fica no save")
	var velho := m.to_dict()
	velho.erase("plano")
	_ok(Mistico.from_dict(velho).plano == "", "save antigo abre alternando")
	_ok(Config.batalha_automatica(), "ligado por padrão")


## Os botões cabem no painel e o painel cabe na tela.
func _cabe(t: TelaEstrategica, onde: String) -> void:
	var p := t.painel_plano
	_ok(is_instance_valid(p), "%s: mostra o plano" % onde)
	if not is_instance_valid(p):
		return
	_ok(p._bts.size() == t.batalha.proprios().size(), "%s: um botão por criatura sua, nenhum do aprendiz" % onde)
	_ok(t.painel.get_global_rect().end.y <= 720.5, "%s: o painel termina em %d" % [onde, t.painel.get_global_rect().end.y])
	_ok(t.painel.get_global_rect().end.x <= 1040.0, "%s: não encosta nos botões redondos" % onde)


func _tela_duelo() -> void:
	var t := TelaEstrategica.new()
	t.jogador = Jogador.novo("Teste", "fogo", rng)
	t.automatico = true
	t.time_jogador = _time(["brasalim", "marevoa", "gelino"], 22)
	t.time_inimigo = _time(["gelino", "brasalim", "marevoa"], 18)
	t.modo = Modos.modo("mago")
	t.nome_adversario = "Treinadora Vela"
	t.entrada_animada = false
	t.reforco = Mistico.criar("silvanteon", 22, rng)
	t.reforco_info = {"nome": "Íris", "posto": "Adepta"}
	t.time_inimigo.append(Mistico.criar("nevascor", 18, rng))
	root.add_child(t)
	await process_frame
	await process_frame
	_cabe(t, "formação")
	var bt: Button = t.painel_plano._bts[1]
	bt.pressed.emit()
	var m: Mistico = t.batalha.proprios()[1]
	_ok(m.plano == m.golpes[0], "toque: sempre o 1º golpe")
	bt.pressed.emit()
	_ok(m.plano == m.golpes[1], "toque: sempre o 2º golpe")
	bt.pressed.emit()
	_ok(m.plano == "", "toque: volta a alternar")
	bt.pressed.emit()
	var antes := t.batalha.alvo_de_frente(m)
	await _foto("formacao")
	t._alternar_auto()
	_ok(not is_instance_valid(t.painel_plano) and not Config.batalha_automatica(), "desligar na formação tira o plano e fica guardado")
	t._alternar_auto()
	t._velocidade = 3.0
	t.comecar_luta()
	await create_timer(0.5).timeout
	_cabe(t, "duelo")
	_ok(t.batalha.rival_pelo_plano, "o rival joga pela mesma regra")
	await _foto("duelo")
	_ok(antes != null, "o botão diz contra quem")
	t._alternar_auto()
	for i in 4000:
		await process_frame
		if not t.tocando:
			break
	_ok(not t.batalha.rival_pelo_plano, "controle manual: o rival volta a escolher")
	if t.batalha.pode_agir():
		_ok(t.painel_v.find_children("*", "BotaoGolpe", true, false).size() > 0 or t.painel_v.get_child_count() > 1, "controle manual: volta a barra de golpes")
		await _foto("manual")
	t._alternar_auto()
	for i in 12000:
		await process_frame
		if not t.tocando and t.batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
			break
	_ok(t.batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA], "o duelo vai até o fim sozinho")
	t.queue_free()
	await process_frame


func _tela_raid() -> void:
	var f := {"estrelas": 4, "chefe": Raids.escolher_chefe(4, "fogo", rng), "tipo": "fogo", "x": 1, "y": 1}
	var t := TelaEstrategica.new()
	t.jogador = Jogador.novo("Teste", "fogo", rng)
	t.automatico = true
	t.time_jogador = _time(["brasoberano", "glaciomar", "silvanteon", "monturrak", "ciclonarca", "mangrakor"], 45)
	t.raid_chefe = Raids.criar_chefe(f, 45, 9, rng)
	t.raid_info = Raids.info(f)
	for k in 3:
		t.reforcos_raid.append([Mistico.criar(["nevascor", "brasalim", "marevoa"][k], 45, rng), {"nome": ["Íris", "Nara", "Otto"][k], "posto": "Adepto"}, []])
	t.modo = Modos.modo("raid")
	t.auto_desvio = "perfeito"
	t.entrada_animada = false
	root.add_child(t)
	await process_frame
	await process_frame
	_cabe(t, "formação da raid")
	await _foto("raid_formacao")
	t._velocidade = 3.0
	t.comecar_luta()
	await create_timer(0.5).timeout
	_cabe(t, "raid")
	_ok(not t.batalha.rival_pelo_plano, "o chefe da raid joga como sempre")
	await _foto("raid")
	var r0 := t.batalha.rodada
	for i in 9000:
		await process_frame
		if t.batalha.rodada > r0 or t.batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
			break
	_ok(t.batalha.rodada > r0, "a raid passa a rodada sozinha")
	Engine.time_scale = 1.0
	t.queue_free()
	await process_frame
