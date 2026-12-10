extends Control
## Mundo explorável (GDD 3, 4.4, 6, 8, 10, 12).
## Movimento por WASD/setas ou clique, encontros na grama alta, mineração,
## arbustos de coleta, Ozne (missões), casa (cura e salva), névoa de guerra.

const T := 32  # tamanho do tile em pixels
const PASSO := 0.14  # segundos por passo

var jogador: Jogador
var mapa: Mapa
var rng := RandomNumberGenerator.new()
var pos := Vector2i.ZERO
var pos_vis := Vector2.ZERO  # posição suave (em tiles)
var direcao := Vector2i.DOWN
var caminho: Array[Vector2i] = []
var _cooldown_passo := 0.0
var _alvo_interacao := Vector2i(-1, -1)
var _t := 0.0
var camera := Vector2.ZERO
var revelado := PackedByteArray()
var pedras := {}  # "x,y" -> PedraMineracao
var minerando := Vector2i(-1, -1)
var _progresso_batida := 0.0
var bloqueado := false  # durante diálogo/batalha/menus

var mundo_cv: Control
var companheiro: ArteCriatura
var hud_info: Label
var hud_moedas: Label
var hud_xp: ProgressBar
var hud_missao: RichTextLabel
var barra_mina: ProgressBar
var barra_mina_lbl: Label
var painel_mina: PanelContainer
var toasts: VBoxContainer
var camada_modal: Control
var dica: Label


func _ready() -> void:
	rng.randomize()
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if jogador == null:
		jogador = Jogador.carregar()
	if jogador == null:
		jogador = Jogador.novo("Aprendiz", "fogo", rng)
	if Missoes.ativas(jogador).is_empty() and jogador.missoes.is_empty():
		Missoes.iniciar(jogador, "m01_primeira_captura")
	mapa = Mapa.carregar(jogador.mundo.mapa)
	if int(jogador.mundo.x) < 0:
		var s: Array[Vector2i] = mapa.encontrar("S")
		pos = s[0] if not s.is_empty() else Vector2i(5, 5)
	else:
		pos = Vector2i(int(jogador.mundo.x), int(jogador.mundo.y))
	pos_vis = Vector2(pos)
	_carregar_estado_mundo()
	_montar()
	_revelar()
	_atualizar_hud()
	if not jogador.mundo.get("tutorial_visto", false):
		jogador.mundo.tutorial_visto = true
		await get_tree().process_frame
		_dialogo_ozne_intro()


# ================================================================ estado

func _carregar_estado_mundo() -> void:
	revelado.resize(mapa.largura * mapa.altura)
	var salvo: String = jogador.mundo.get("revelado", "")
	if salvo != "":
		var b := Marshalls.base64_to_raw(salvo)
		if b.size() == revelado.size():
			revelado = b
	var agora := Time.get_unix_time_from_system()
	for c in mapa.encontrar("w") + mapa.encontrar("v"):
		var p := PedraMineracao.criar("branca" if mapa.tile(c) == "w" else "verde")
		var k := _k(c)
		if jogador.mundo.pedras.has(k):
			var d: Dictionary = jogador.mundo.pedras[k]
			p.batidas_restantes = int(d.batidas)
			var falta := float(d.pronta_em) - agora
			if falta > 0:
				p.recarga_restante = falta
			elif p.batidas_restantes <= 0:
				p.batidas_restantes = int(p.dados().batidas)
		pedras[k] = p


func _salvar_estado_mundo() -> void:
	jogador.mundo.x = pos.x
	jogador.mundo.y = pos.y
	jogador.mundo.revelado = Marshalls.raw_to_base64(revelado)
	var agora := Time.get_unix_time_from_system()
	for k in pedras:
		var p: PedraMineracao = pedras[k]
		jogador.mundo.pedras[k] = {"batidas": p.batidas_restantes, "pronta_em": agora + p.recarga_restante}


func salvar() -> void:
	_salvar_estado_mundo()
	if jogador.salvar():
		_toast("Jogo salvo.", Tema.BOM)


func _k(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


# ================================================================ interface

func _montar() -> void:
	mundo_cv = Control.new()
	mundo_cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	mundo_cv.mouse_filter = Control.MOUSE_FILTER_PASS
	mundo_cv.draw.connect(_desenhar_mundo)
	mundo_cv.gui_input.connect(_clique_mundo)
	add_child(mundo_cv)

	companheiro = ArteCriatura.new()
	companheiro.size = Vector2(44, 44)
	companheiro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(companheiro)
	_atualizar_companheiro()

	# HUD superior esquerdo
	var p := PanelContainer.new()
	p.position = Vector2(14, 12)
	p.custom_minimum_size = Vector2(330, 0)
	add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	hud_info = Tema.label("", 18, Tema.TEXTO, true)
	v.add_child(hud_info)
	hud_xp = ProgressBar.new()
	hud_xp.custom_minimum_size = Vector2(0, 8)
	hud_xp.show_percentage = false
	hud_xp.add_theme_stylebox_override("fill", Tema.caixa(Tema.OURO, 4, Color(0, 0, 0, 0), 0, 0))
	v.add_child(hud_xp)
	hud_moedas = Tema.label("", 15, Tema.TEXTO_SUAVE)
	v.add_child(hud_moedas)

	# missão atual (superior direito)
	var pm := PanelContainer.new()
	pm.position = Vector2(866, 12)
	pm.custom_minimum_size = Vector2(400, 0)
	add_child(pm)
	hud_missao = RichTextLabel.new()
	hud_missao.bbcode_enabled = true
	hud_missao.fit_content = true
	hud_missao.custom_minimum_size = Vector2(370, 0)
	pm.add_child(hud_missao)

	# botões inferiores
	var hb := HBoxContainer.new()
	hb.position = Vector2(14, 660)
	hb.add_theme_constant_override("separation", 8)
	add_child(hb)
	hb.add_child(Tema.botao("Estábulo [I]", abrir_estabulo))
	hb.add_child(Tema.botao("Diário [J]", abrir_diario))
	hb.add_child(Tema.botao("Mochila [B]", abrir_mochila))
	hb.add_child(Tema.botao("Salvar", salvar))

	dica = Tema.label("", 15, Tema.OURO, true)
	dica.position = Vector2(420, 628)
	dica.size = Vector2(440, 24)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(dica)

	painel_mina = PanelContainer.new()
	painel_mina.position = Vector2(470, 540)
	painel_mina.custom_minimum_size = Vector2(340, 0)
	painel_mina.visible = false
	add_child(painel_mina)
	var vm := VBoxContainer.new()
	painel_mina.add_child(vm)
	barra_mina_lbl = Tema.label("", 15)
	vm.add_child(barra_mina_lbl)
	barra_mina = ProgressBar.new()
	barra_mina.custom_minimum_size = Vector2(0, 10)
	barra_mina.show_percentage = false
	barra_mina.max_value = 1.0
	barra_mina.add_theme_stylebox_override("fill", Tema.caixa(Color("#9fe3ff"), 5, Color(0, 0, 0, 0), 0, 0))
	vm.add_child(barra_mina)

	toasts = VBoxContainer.new()
	toasts.position = Vector2(866, 140)
	toasts.custom_minimum_size = Vector2(400, 0)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)

	camada_modal = Control.new()
	camada_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(camada_modal)


func _atualizar_hud() -> void:
	var cl := jogador.classe()
	hud_info.text = "%s  ·  %s  ·  Nv %d" % [jogador.nome, cl.get("nome", ""), jogador.nivel]
	hud_xp.max_value = Progressao.xp_para_nivel_mago(jogador.nivel)
	hud_xp.value = jogador.xp
	var inv := jogador.inventario
	hud_moedas.text = "Aço Negro %d   ·   Essência %d   ·   Selos %d   ·   Time %d/3" % [inv.aco_negro, inv.essencia_arcana, inv.quantidade("selo_cobre") + inv.quantidade("selo_prata") + inv.quantidade("selo_ouro"), jogador.time().size()]
	var linhas: Array = []
	for id in jogador.missoes:
		var st: Dictionary = jogador.missoes[id]
		if st.estado == "concluida":
			continue
		var d := Missoes.def(id)
		var pronta: bool = st.estado == "pronta"
		linhas.append("[color=#f2c14e][b]%s[/b][/color]\n[color=#c9c2ee]%s[/color]\n%s" % [d.titulo, d.texto, "[color=#7dffa0]Pronta! Fale com Ozne.[/color]" if pronta else "Progresso: %d / %d" % [st.progresso, d.objetivo.quantidade]])
	hud_missao.text = "\n\n".join(linhas) if not linhas.is_empty() else "[color=#a89fd0]Nenhuma missão ativa.[/color]"
	_atualizar_companheiro()


func _atualizar_companheiro() -> void:
	var c := jogador.buscar(jogador.companheiro_uid)
	companheiro.visible = c != null
	if c:
		companheiro.especie_id = c.especie_id


func _toast(texto: String, cor := Tema.TEXTO) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.92), 10, cor, 2, 8))
	var l := Tema.label(texto, 15, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(370, 0)
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 5:
		toasts.get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


# ================================================================ loop

func _process(dt: float) -> void:
	_t += dt
	for k in pedras:
		pedras[k].avancar(dt)
	if not bloqueado:
		_processar_movimento(dt)
		_processar_mineracao(dt)
	pos_vis = pos_vis.move_toward(Vector2(pos), dt / PASSO)
	var alvo_cam := pos_vis * T + Vector2(T, T) / 2 - size / 2
	alvo_cam.x = clampf(alvo_cam.x, 0, mapa.largura * T - size.x)
	alvo_cam.y = clampf(alvo_cam.y, 0, mapa.altura * T - size.y)
	camera = alvo_cam
	var atras := pos_vis - Vector2(direcao) * 0.9
	companheiro.position = atras * T - camera + Vector2(-6, -16) + Vector2(0, sin(_t * 4) * 2)
	_atualizar_dica()
	mundo_cv.queue_redraw()


func _processar_movimento(dt: float) -> void:
	_cooldown_passo -= dt
	if _cooldown_passo > 0:
		return
	var d := Vector2i.ZERO
	if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
		d = Vector2i.UP
	elif Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
		d = Vector2i.DOWN
	elif Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
		d = Vector2i.LEFT
	elif Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
		d = Vector2i.RIGHT
	if d != Vector2i.ZERO:
		caminho.clear()
		_alvo_interacao = Vector2i(-1, -1)
		direcao = d
		_tentar_passo(pos + d)
	elif not caminho.is_empty():
		var prox: Vector2i = caminho.pop_front()
		direcao = prox - pos
		_tentar_passo(prox)
	elif _alvo_interacao != Vector2i(-1, -1):
		var alvo := _alvo_interacao
		_alvo_interacao = Vector2i(-1, -1)
		if (alvo - pos).length() <= 1.01:
			direcao = alvo - pos if alvo != pos else direcao
			interagir(alvo)


func _tentar_passo(c: Vector2i) -> void:
	if not mapa.passavel(c):
		_cooldown_passo = PASSO * 0.5
		return
	pos = c
	_cooldown_passo = PASSO
	minerando = Vector2i(-1, -1)
	_revelar()
	if mapa.tile(pos) == "\"":
		if rng.randf() < Campanha.chance_encontro(int(jogador.atributos.percepcao)):
			caminho.clear()
			_encontro()


func _revelar() -> void:
	var raio := 6 + int(jogador.atributos.percepcao / 5)
	for y in range(pos.y - raio, pos.y + raio + 1):
		for x in range(pos.x - raio, pos.x + raio + 1):
			var c := Vector2i(x, y)
			if mapa.dentro(c) and (c - pos).length() <= raio + 0.5:
				revelado[y * mapa.largura + x] = 1


func _unhandled_input(ev: InputEvent) -> void:
	if bloqueado:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_E, KEY_SPACE, KEY_ENTER:
				interagir(pos + direcao)
			KEY_I:
				abrir_estabulo()
			KEY_J:
				abrir_diario()
			KEY_B:
				abrir_mochila()


func _clique_mundo(ev: InputEvent) -> void:
	if bloqueado:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var c := Vector2i(((ev.position + camera) / T).floor())
		if not mapa.dentro(c):
			return
		minerando = Vector2i(-1, -1)
		if mapa.tile(c) in Mapa.INTERAGE and not mapa.passavel(c) or mapa.tile(c) == "D":
			if (c - pos).length() <= 1.01:
				direcao = c - pos if c != pos else direcao
				interagir(c)
				return
			caminho = mapa.caminho(pos, c)
			_alvo_interacao = c
		else:
			caminho = mapa.caminho(pos, c)
			_alvo_interacao = Vector2i(-1, -1)


func _atualizar_dica() -> void:
	var f := pos + direcao
	var t := mapa.tile(f) if mapa.dentro(f) else ""
	var aqui := mapa.tile(pos)
	var txt := ""
	match t:
		"w", "v":
			var p: PedraMineracao = pedras.get(_k(f))
			txt = ("[E] Minerar %s (%d batidas)" % [p.dados().nome, p.batidas_restantes]) if p and not p.esgotada() else "Pedra esgotada: renasce em %ds" % int(p.recarga_restante if p else 0)
		"b":
			var pronta := float(jogador.mundo.arbustos.get(_k(f), 0)) <= Time.get_unix_time_from_system()
			txt = "[E] Coletar no arbusto" if pronta else "Arbusto vazio: volte mais tarde"
		"O":
			txt = "[E] Falar com Ozne"
		"X":
			txt = "[E] Examinar o portão selado"
	if aqui == "D":
		txt = "[E] Entrar em casa (curar o time e salvar)"
	if minerando != Vector2i(-1, -1):
		txt = "Minerando… (ande para parar)"
	dica.text = txt


# ================================================================ interações

func interagir(c: Vector2i) -> void:
	if mapa.tile(pos) == "D" and (c == pos + direcao or c == pos):
		_entrar_casa()
		return
	match mapa.tile(c):
		"w", "v":
			var p: PedraMineracao = pedras[_k(c)]
			if p.esgotada():
				_toast("Esta pedra está esgotada. Renasce em %d s." % int(p.recarga_restante), Tema.TEXTO_SUAVE)
			else:
				minerando = c
				_progresso_batida = 0.0
		"b":
			_coletar(c)
		"O":
			_falar_ozne()
		"X":
			_dialogo(["Um portão antigo, selado por runas que pulsam devagar.", "Ozne: \"Este caminho leva aos outros reinos. Ele só se abrirá para um mago mais forte… por enquanto.\""])
		"D":
			_entrar_casa()


func _processar_mineracao(dt: float) -> void:
	if minerando == Vector2i(-1, -1):
		painel_mina.visible = false
		return
	var p: PedraMineracao = pedras[_k(minerando)]
	painel_mina.visible = true
	var dur := PedraMineracao.duracao_batida(int(jogador.atributos.vigor))
	_progresso_batida += dt / dur
	barra_mina.value = _progresso_batida
	barra_mina_lbl.text = "Minerando %s… %d s   (%d/%d)" % [p.dados().nome, ceili((1.0 - _progresso_batida) * dur), p.batidas_restantes, int(p.dados().batidas)]
	if _progresso_batida >= 1.0:
		_progresso_batida = 0.0
		var r := p.bater(rng, int(jogador.atributos.fortuna))
		if r.is_empty():
			minerando = Vector2i(-1, -1)
			return
		jogador.inventario.aco_negro += int(r.aco)
		jogador.diario.aco_total += int(r.aco)
		jogador.diario.batidas_mineracao += 1
		for it in r.itens:
			jogador.inventario.adicionar(it, int(r.itens[it]))
			_toast("Encontrou: %s" % _nome_item(it), Tema.OURO)
		for id in Missoes.registrar(jogador, "minerar_batidas"):
			_toast("Missão pronta: %s. Fale com Ozne!" % Missoes.def(id).titulo, Tema.BOM)
		if p.esgotada():
			_toast("A pedra se esgotou.", Tema.TEXTO_SUAVE)
			minerando = Vector2i(-1, -1)
		_atualizar_hud()


func _coletar(c: Vector2i) -> void:
	var agora := Time.get_unix_time_from_system()
	if float(jogador.mundo.arbustos.get(_k(c), 0)) > agora:
		_toast("O arbusto ainda está se recuperando.", Tema.TEXTO_SUAVE)
		return
	Missoes.garantir()
	var cfg: Dictionary = Missoes.dados.coleta
	jogador.mundo.arbustos[_k(c)] = agora + float(cfg.recarga)
	var ganhos: Array = []
	for it in cfg.drops:
		var q := rng.randi_range(int(cfg.drops[it][0]), int(cfg.drops[it][1]))
		jogador.inventario.adicionar(it, q)
		ganhos.append("%d× %s" % [q, _nome_item(it)])
	var mult := 1.0 + int(jogador.atributos.fortuna) * 0.02
	for it in cfg.raros:
		if rng.randf() < float(cfg.raros[it]) * mult:
			jogador.inventario.adicionar(it)
			ganhos.append("[raro] %s" % _nome_item(it))
	_toast("Coletou: " + ", ".join(ganhos), Tema.BOM)
	for id in Missoes.registrar(jogador, "coletar"):
		_toast("Missão pronta: %s. Fale com Ozne!" % Missoes.def(id).titulo, Tema.BOM)
	_atualizar_hud()


func _entrar_casa() -> void:
	jogador.curar_time()
	salvar()
	_dialogo(["Você descansa em casa. Seus Místicos recuperaram toda a energia.", "(Jogo salvo.)"])


func _nome_item(id: String) -> String:
	if Dados.itens.has(id):
		return Dados.itens[id].nome
	if id.begins_with("pedra_"):
		return "Pedra de " + Dados.nome_elemento(id.substr(6))
	if id.begins_with("frag_"):
		return "Fragmento de " + Dados.especies[id.substr(5)].nome
	return id


# ================================================================ Ozne e diálogos

func _dialogo_ozne_intro() -> void:
	var ini := jogador.estabulo[0]
	await _dialogo([
		"???: \"Ah… então você finalmente chegou.\"",
		"Ozne: \"Sou Ozne. Observo os sete reinos há mais tempo do que você imagina.\"",
		"Ozne: \"%s escolheu você. Os Místicos vivem em outro plano: só um mago sente a presença deles.\"" % ini.nome,
		"Ozne: \"Ande pela grama alta e eles virão. Vença, enfraqueça… e use um selo para criar um vínculo.\"",
		"Ozne: \"Nas batalhas, seu deck de cartas sorteia uma carta por turno. A mana enche a cada turno. Use com sabedoria.\"",
		"Ozne: \"As minas a nordeste guardam Aço Negro. E a sua casa, aqui na vila, sempre restaura seus Místicos.\"",
		"Ozne: \"Mova-se com WASD ou clicando. [E] interage. Venha falar comigo quando cumprir minhas tarefas.\"",
		"Ozne: \"…Os magos renegados da Ordem do Eclipse estão inquietos. Fique forte. Eu estarei por perto.\"",
	])
	_atualizar_hud()


func _falar_ozne() -> void:
	for id in jogador.missoes.keys():
		if jogador.missoes[id].estado == "pronta":
			var d := Missoes.def(id)
			var rec := Missoes.entregar(jogador, id)
			var linhas := ["Ozne: \"%s… muito bem. Você aprende rápido.\"" % d.titulo, "Recompensa: " + rec]
			for nova in Missoes.ativas(jogador):
				if not nova == id:
					linhas.append("Nova missão: %s. %s" % [Missoes.def(nova).titulo, Missoes.def(nova).texto])
			if id == "m03_time_completo" or Missoes.ativas(jogador).is_empty():
				linhas.append("Ozne: \"Às vezes me pergunto se você entende o que está despertando…\" (ele sorri de um jeito estranho)")
			await _dialogo(linhas)
			_atualizar_hud()
			return
	var ativas := Missoes.ativas(jogador)
	if ativas.is_empty():
		_dialogo(["Ozne: \"O portão a leste ainda não reconhece sua força. Continue treinando, jovem mago.\""])
	else:
		var d := Missoes.def(ativas[0])
		_dialogo(["Ozne: \"%s\"" % d.texto])


func _dialogo(linhas: Array) -> void:
	bloqueado = true
	minerando = Vector2i(-1, -1)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.position = Vector2(140, 520)
	p.size = Vector2(1000, 130)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 16, Tema.OURO, 2, 16))
	camada_modal.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var l := Tema.label("", 19)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(960, 70)
	v.add_child(l)
	var seg := Tema.label("[clique ou E para continuar]", 13, Tema.TEXTO_SUAVE)
	seg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(seg)
	for linha in linhas:
		l.text = linha
		l.visible_ratio = 0.0
		var tw := create_tween()
		tw.tween_property(l, "visible_ratio", 1.0, minf(1.2, linha.length() * 0.012))
		await _esperar_avanco()
		if tw.is_running():
			tw.kill()
			l.visible_ratio = 1.0
			await _esperar_avanco()
	p.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false


signal _avancou


func _esperar_avanco() -> void:
	await _avancou


func _input(ev: InputEvent) -> void:
	if not bloqueado or camada_modal.get_child_count() == 0:
		return
	var avancar := false
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		avancar = true
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		avancar = true
	if avancar and _modal_e_dialogo():
		get_viewport().set_input_as_handled()
		_avancou.emit()


func _modal_e_dialogo() -> bool:
	for c in camada_modal.get_children():
		if c is PanelContainer and c.position == Vector2(140, 520):
			return true
	return false


# ================================================================ batalha

func _encontro() -> void:
	var time_vivo: Array[Mistico] = []
	for m in jogador.time():
		if not m.caido():
			time_vivo.append(m)
	if time_vivo.is_empty():
		_toast("Seus Místicos estão sem energia. Volte para casa!", Tema.RUIM)
		return
	var id := Campanha.sortear_especie(mapa.especies_selvagens, jogador.nivel, int(jogador.atributos.percepcao), rng)
	var nivel := Campanha.nivel_encontro(maxi(3, _nivel_medio_time()), int(jogador.atributos.percepcao), rng)
	var ini := Campanha.criar_selvagem(id, nivel, time_vivo.size(), rng)
	bloqueado = true
	minerando = Vector2i(-1, -1)
	# transição
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_modal.add_child(flash)
	var tw := create_tween()
	for i in 2:
		tw.tween_property(flash, "color:a", 0.9, 0.08)
		tw.tween_property(flash, "color:a", 0.0, 0.08)
	tw.tween_property(flash, "color", Color(0, 0, 0, 1), 0.25)
	await tw.finished
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	cena.jogador = jogador
	cena.time_inicial = time_vivo
	cena.inimigo_inicial = ini
	cena.local = mapa.nome
	camada_modal.add_child(cena)
	flash.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: Batalha = await cena.terminou
	cena.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var res := Campanha.aplicar_resultado(jogador, b, mapa.nome)
	for t in res.texto:
		_toast(t, Tema.BOM)
	for idm in res.missoes_prontas:
		_toast("Missão pronta: %s. Fale com Ozne!" % Missoes.def(idm).titulo, Tema.BOM)
	if b.estado == Batalha.Estado.DERROTA:
		var casa: Array[Vector2i] = mapa.encontrar("D")
		pos = casa[0]
		pos_vis = Vector2(pos)
		jogador.curar_time()
		_toast("Você acordou em casa. Seus Místicos foram curados.", Tema.TEXTO_SUAVE)
	for m in b.time:
		m.buffs.clear()
	bloqueado = false
	_atualizar_hud()


func _nivel_medio_time() -> int:
	var t := jogador.time()
	if t.is_empty():
		return 5
	var s := 0
	for m in t:
		s += m.nivel
	return int(s / t.size())


# ================================================================ menus

func _abrir_modal(cena: Control) -> void:
	bloqueado = true
	minerando = Vector2i(-1, -1)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_modal.add_child(cena)
	var fechar := Tema.botao("Fechar [Esc]", func(): _fechar_modal(cena))
	fechar.position = Vector2(1120, 666)
	cena.add_child(fechar)


func _fechar_modal(cena: Control) -> void:
	cena.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false
	_atualizar_hud()


func abrir_estabulo() -> void:
	if bloqueado:
		return
	var cena: Control = load("res://scenes/criatura.tscn").instantiate()
	cena.jogador = jogador
	_abrir_modal(cena)


func abrir_diario() -> void:
	if bloqueado:
		return
	var d := jogador.diario
	var cena := _painel_texto("Diário do Mago", [
		"Batalhas: %d   ·   Vitórias: %d   ·   Derrotas: %d" % [d.batalhas, d.vitorias, d.derrotas],
		"Capturas: %d   ·   Fugas: %d" % [d.capturas, d.fugas],
		"Espécies vistas: %d   ·   Espécies capturadas: %d" % [d.especies_vistas.size(), d.especies_capturadas.size()],
		"Batidas de mineração: %d   ·   Aço Negro obtido: %d" % [d.batidas_mineracao, d.aco_total],
		"Missões concluídas: %d" % d.missoes_concluidas,
		"Estábulo: %d Místicos" % jogador.estabulo.size(),
	])
	_abrir_modal(cena)


func abrir_mochila() -> void:
	if bloqueado:
		return
	var linhas: Array = ["Aço Negro: %d   ·   Essência Arcana: %d" % [jogador.inventario.aco_negro, jogador.inventario.essencia_arcana], ""]
	var ids: Array = jogador.inventario.itens.keys()
	ids.sort()
	for it in ids:
		linhas.append("%s  ×%d" % [_nome_item(it), jogador.inventario.itens[it]])
	linhas.append("")
	linhas.append("Deck (%d cartas): %s" % [jogador.deck.size(), ", ".join(jogador.deck.map(func(c): return Dados.cartas[c].nome))])
	_abrir_modal(_painel_texto("Mochila", linhas))


func _painel_texto(titulo: String, linhas: Array) -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.6)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(veu)
	var p := PanelContainer.new()
	p.position = Vector2(240, 80)
	p.size = Vector2(800, 560)
	raiz.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Tema.label(titulo, 28, Tema.OURO, true))
	var l := Tema.label("\n".join(linhas), 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(760, 0)
	v.add_child(l)
	return raiz


func _gui_input(_ev: InputEvent) -> void:
	pass


func _shortcut_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		for c in camada_modal.get_children():
			if c.has_method("_atual") or c.get_child_count() > 0 and c.get_child(0) is ColorRect:
				_fechar_modal(c)
				return


# ================================================================ desenho do mundo

func _desenhar_mundo() -> void:
	var c := mundo_cv
	var x0 := maxi(0, int(camera.x / T))
	var y0 := maxi(0, int(camera.y / T))
	var x1 := mini(mapa.largura - 1, int((camera.x + size.x) / T) + 1)
	var y1 := mini(mapa.altura - 1, int((camera.y + size.y) / T) + 1)
	# chão
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_desenhar_chao(c, Vector2i(x, y))
	# objetos (de cima para baixo para sobreposição correta)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_desenhar_objeto(c, Vector2i(x, y))
		if y == pos.y or (y == y1 and pos.y > y1):
			_desenhar_jogador(c)
	# alvo do clique
	if not caminho.is_empty():
		var fim: Vector2i = caminho[-1]
		c.draw_arc(Vector2(fim) * T + Vector2(T, T) / 2 - camera, 9 + sin(_t * 6) * 2, 0, TAU, 20, Color(1, 1, 1, 0.7), 2)
	# névoa de guerra
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if revelado[y * mapa.largura + x] == 0:
				c.draw_rect(Rect2(Vector2(x, y) * T - camera, Vector2(T, T)), Color("#0b0918"))
	# vinheta leve
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.12, 0.08))


func _h(cel: Vector2i, n := 0) -> int:
	return abs(hash(cel * 7919 + Vector2i(n, n * 31))) % 1000


func _desenhar_chao(c: Control, cel: Vector2i) -> void:
	var o := Vector2(cel) * T - camera
	var t := mapa.tile(cel)
	var base := Color("#6fae5f")
	if (cel.x + cel.y) % 2 == 0:
		base = base.lightened(0.03)
	match t:
		"=", "S", "D", "m":
			base = Color("#d9c08a") if (cel.x + cel.y) % 2 else Color("#d3b97f")
		"~":
			base = Color("#3f86c9")
	c.draw_rect(Rect2(o, Vector2(T, T)), base)
	match t:
		".", "#", "O", "b", "w", "v", "H", "M", "X":
			if _h(cel) < 350:
				var p := o + Vector2(_h(cel, 1) % 26 + 3, _h(cel, 2) % 24 + 6)
				c.draw_line(p, p + Vector2(-2, -6), Color("#5c9a4f"), 2)
				c.draw_line(p, p + Vector2(2, -5), Color("#5c9a4f"), 2)
			if _h(cel, 5) < 40:
				c.draw_circle(o + Vector2(_h(cel, 6) % 24 + 4, _h(cel, 7) % 24 + 4), 2.5, [Color("#ffd1e8"), Color("#fff3a0"), Color("#c6e2ff")][_h(cel, 8) % 3])
		"=", "S", "D", "m":
			if _h(cel) < 300:
				c.draw_circle(o + Vector2(_h(cel, 1) % 26 + 3, _h(cel, 2) % 26 + 3), 2, Color("#b89f6b"))
		"~":
			var y := 10 + sin(_t * 2 + cel.x * 0.8) * 3
			c.draw_line(o + Vector2(5, y), o + Vector2(14, y), Color(1, 1, 1, 0.35), 2)
			c.draw_line(o + Vector2(17, y + 10), o + Vector2(26, y + 10), Color(1, 1, 1, 0.25), 2)


func _desenhar_objeto(c: Control, cel: Vector2i) -> void:
	var o := Vector2(cel) * T - camera
	var t := mapa.tile(cel)
	var centro := o + Vector2(T, T) / 2
	match t:
		"\"":
			for i in 3:
				var bx := o.x + 5 + i * 10
				var sway := sin(_t * 2.5 + cel.x * 0.5 + i) * 2.0
				c.draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, o.y + T), Vector2(bx + sway, o.y + 4 + (i % 2) * 4), Vector2(bx + 5, o.y + T)]), Color("#3f8a3a") if i % 2 else Color("#4f9c45"))
		"#":
			c.draw_circle(centro + Vector2(3, 12), 13, Color(0, 0, 0, 0.2))
			c.draw_rect(Rect2(centro + Vector2(-3, 2), Vector2(6, 13)), Color("#6b4a2e"))
			var v := 0.06 * (_h(cel) % 3)
			c.draw_circle(centro + Vector2(0, -2), 15, Color("#2f6b35").darkened(v))
			c.draw_circle(centro + Vector2(-5, -6), 9, Color("#3f8a43").darkened(v))
			c.draw_circle(centro + Vector2(5, -9), 6, Color("#56a85a").darkened(v))
		"H", "M":
			# desenha a construção inteira a partir do canto superior esquerdo
			if mapa.tile(cel + Vector2i.LEFT) != t and mapa.tile(cel + Vector2i.UP) != t:
				var w := 3 * T
				var h := 2 * T
				var cor_teto := Color("#b5453a") if t == "H" else Color("#5b3fa8")
				c.draw_rect(Rect2(o + Vector2(4, 22), Vector2(w - 8, h - 22)), Color("#efe2c6"))
				c.draw_rect(Rect2(o + Vector2(4, 22), Vector2(w - 8, h - 22)), Color("#8a6f4a"), false, 2)
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-4, 26), o + Vector2(w / 2.0, -14), o + Vector2(w + 4, 26)]), cor_teto)
				c.draw_rect(Rect2(o + Vector2(w / 2.0 - 9, h - 22), Vector2(18, 22)), Color("#6b4a2e"))
				c.draw_rect(Rect2(o + Vector2(14, 32), Vector2(14, 12)), Color("#9fd3ff"))
				c.draw_rect(Rect2(o + Vector2(w - 28, 32), Vector2(14, 12)), Color("#9fd3ff"))
				if t == "M":
					c.draw_circle(o + Vector2(w / 2.0, -4), 5 + sin(_t * 3), Color("#c9a6ff"))
		"w", "v":
			var p: PedraMineracao = pedras.get(_k(cel))
			var esg := p != null and p.esgotada()
			var cor := Color("#e9eef5") if t == "w" else Color("#5fe08a")
			if esg:
				c.draw_circle(centro + Vector2(0, 8), 9, Color("#7d7a86"))
				c.draw_circle(centro + Vector2(6, 10), 5, Color("#6d6a76"))
			else:
				c.draw_circle(centro + Vector2(2, 12), 13, Color(0, 0, 0, 0.25))
				var pts := PackedVector2Array([centro + Vector2(-12, 12), centro + Vector2(-9, -4), centro + Vector2(-2, -14), centro + Vector2(6, -10), centro + Vector2(12, 2), centro + Vector2(10, 12)])
				c.draw_colored_polygon(pts, cor.darkened(0.25))
				c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-9, -4), centro + Vector2(-2, -14), centro + Vector2(2, 2), centro + Vector2(-6, 8)]), cor)
				c.draw_polyline(pts + PackedVector2Array([pts[0]]), cor.darkened(0.55), 2)
				if fmod(_t + _h(cel) * 0.01, 2.0) < 0.25:
					c.draw_circle(centro + Vector2(-4, -8), 2.5, Color.WHITE)
			if cel == minerando:
				var a := sin(_t * TAU / 1.2) * 0.8
				var cabo := centro + Vector2(-16, -18)
				c.draw_line(cabo, cabo + Vector2(cos(a - 0.6), sin(a - 0.6)) * 18, Color("#7a5232"), 3)
		"b":
			var pronto := float(jogador.mundo.arbustos.get(_k(cel), 0)) <= Time.get_unix_time_from_system()
			c.draw_circle(centro + Vector2(0, 6), 12, Color(0, 0, 0, 0.2))
			c.draw_circle(centro + Vector2(-6, 2), 9, Color("#3e8f46"))
			c.draw_circle(centro + Vector2(6, 2), 9, Color("#3e8f46"))
			c.draw_circle(centro + Vector2(0, -4), 10, Color("#4fa456"))
			if pronto:
				for i in 4:
					c.draw_circle(centro + Vector2(-7 + i * 5, -2 + (i % 2) * 6), 2.8, Color("#e0457a"))
		"O":
			_desenhar_ozne(c, centro)
		"X":
			c.draw_rect(Rect2(o + Vector2(2, -10), Vector2(T - 4, T + 10)), Color("#6e6a7d"))
			c.draw_rect(Rect2(o + Vector2(8, 0), Vector2(T - 16, T)), Color("#2a2140"))
			c.draw_circle(centro, 7 + sin(_t * 2) * 1.5, Color(0.7, 0.5, 1.0, 0.8))


func _desenhar_ozne(c: Control, centro: Vector2) -> void:
	var b := sin(_t * 1.5) * 1.5
	c.draw_circle(centro + Vector2(0, 13), 10, Color(0, 0, 0, 0.25))
	c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-11, 14), centro + Vector2(0, -8 + b), centro + Vector2(11, 14)]), Color("#3b2a6e"))
	c.draw_circle(centro + Vector2(0, -8 + b), 6, Color("#f1d3b5"))
	c.draw_line(centro + Vector2(-4, -4 + b), centro + Vector2(0, 6 + b), Color("#e8e8f0"), 3)  # barba
	c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-10, -10 + b), centro + Vector2(2, -30 + b), centro + Vector2(10, -10 + b)]), Color("#4b2f8a"))
	c.draw_line(centro + Vector2(12, 14), centro + Vector2(12, -14), Color("#8a6a3e"), 2)
	c.draw_circle(centro + Vector2(12, -16), 3.5 + sin(_t * 4) * 0.8, Color("#9fe3ff"))
	c.draw_string(ThemeDB.fallback_font, centro + Vector2(-16, -34 + b), "Ozne", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f2c14e"))


func _desenhar_jogador(c: Control) -> void:
	var centro := pos_vis * T + Vector2(T, T) / 2 - camera
	var andando := pos_vis.distance_to(Vector2(pos)) > 0.01
	var b := absf(sin(_t * 12)) * 2.0 if andando else sin(_t * 2) * 0.8
	c.draw_circle(centro + Vector2(0, 13), 10, Color(0, 0, 0, 0.25))
	c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-10, 14), centro + Vector2(0, -6 - b), centro + Vector2(10, 14)]), Color("#2d6fd1"))
	c.draw_circle(centro + Vector2(0, -7 - b), 6.5, Color("#f1d3b5"))
	if direcao != Vector2i.UP:
		var olho := Vector2(direcao.x * 2, 0)
		c.draw_circle(centro + Vector2(-2.5, -7 - b) + olho, 1.3, Color("#1d1630"))
		c.draw_circle(centro + Vector2(2.5, -7 - b) + olho, 1.3, Color("#1d1630"))
	c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-11, -9 - b), centro + Vector2(-1 + direcao.x * 3, -28 - b), centro + Vector2(11, -9 - b)]), Color("#1e4ea3"))
	c.draw_line(centro + Vector2(-11, -9 - b), centro + Vector2(11, -9 - b), Color("#f2c14e"), 2)
