class_name TelaEntradaRaid
extends Control
## Entrada de uma fenda de raid (H6): mostra o chefe e as estrelas, o Pergaminho de Fenda (1 grátis por dia),
## deixa escolher os 6 Místicos e mostra os aprendizes que vão junto com os Místicos emprestados.

signal entrar(uids: Array)
signal cancelar

var jogador: Jogador
var ajudantes: Array = []  # magos andarilhos (Andarilhos.no_mapa) que vão junto
var fenda: Dictionary = {}
var escolhidos: Array = []  # uids
var _grade: GridContainer
var _reforcos: Array = []
var _btn_entrar: Button
var _contador: Label
var btn_ideal: Button  # testes
var chance_lbl: Label  ## "Boa chance", "Difícil" ou "Quase impossível" (F5)
var conselho_lbl: Label


func _ready() -> void:
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.FUNDO, 0.97)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_preescolher()
	_montar()


func _treino() -> bool:
	return bool(fenda.get("treino", false))


func _mitica() -> bool:
	return bool(fenda.get("mitica", false))


func _lendaria() -> bool:
	return bool(fenda.get("lendaria", false))


func _maximo() -> int:
	return int(Raids.dados().time_jogador)


## Pode lutar: é seu, não está com um aprendiz e está de pé.
func disponiveis() -> Array:
	return jogador.estabulo.filter(func(m): return Aprendizes.com_quem(jogador, m.uid) == "" and not Guilda.em_servico(jogador, m.uid) and not Ginasios.defendendo(jogador, m.uid) and not m.caido())


## Começa com o time e completa com os de maior poder.
func _preescolher() -> void:
	escolhidos.clear()
	var ds := disponiveis()
	for m in jogador.time():
		if m in ds and escolhidos.size() < _maximo():
			escolhidos.append(m.uid)
	ds.sort_custom(func(a, b): return a.pm() > b.pm())
	for m in ds:
		if escolhidos.size() >= _maximo():
			break
		if not m.uid in escolhidos:
			escolhidos.append(m.uid)


func _montar() -> void:
	var est := int(fenda.estrelas)
	var esq := VBoxContainer.new()
	esq.position = Vector2(40, 24)
	esq.custom_minimum_size = Vector2(380, 660)
	esq.add_theme_constant_override("separation", 8)
	add_child(esq)
	esq.add_child(Tema.label("Fenda de treino" if _treino() else "Fenda Mítica" if _mitica() else "Raid Lendária" if _lendaria() else "Fenda de raid", 30, TelaTorre.COR_MITICA if _mitica() else Tema.OURO, true))
	esq.add_child(Tema.label("★".repeat(est) + "☆".repeat(5 - est), 30, Tema.OURO))
	var arte := ArteCriatura.new()
	var m := Mistico.criar(String(fenda.chefe), 30, RandomNumberGenerator.new())
	m.ajustar_sexo()
	arte.de_mistico(m)
	arte.custom_minimum_size = Vector2(300, 260)
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esq.add_child(arte)
	esq.add_child(Tema.label("%s gigante" % Dados.especies[fenda.chefe].nome, 24, Tema.TEXTO, true))
	var info := Raids.regra(fenda)
	var desc := Tema.label("Luta em tempo real, uma criatura sua por vez. Toque para atacar. Quando ele recuar para bater, deslize para o lado: o golpe dói bem menos. Desvio na hora certa do especial fere o chefe. Escudo em 100%%, 60%% e 30%% da vida.%s Você tem %d minutos." % [
		" Tem 2 fases." if int(info.fases) > 1 else "", int(Raids.dados().luta.tempo_longo if int(info.fases) > 1 or _mitica() else Raids.dados().luta.tempo_max) / 60], 15, Tema.TEXTO_SUAVE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(380, 0)
	esq.add_child(desc)
	var falta := int(fenda.expira) - Raids.agora()
	if _treino():
		var tt := Tema.label("Não gasta pergaminho e fica aberta até você vencer. Abre na terça e no sábado, até o nível %d.%s" % [int(Raids.dados().nivel_min) - 1, " Esta é a segunda da semana: metade do prêmio, XP inteiro." if int(jogador.raid.get("treino_semana", -1)) == Eventos.semana(Raids.agora()) else ""], 16, Tema.OURO, true)
		tt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tt.custom_minimum_size = Vector2(380, 0)
		esq.add_child(tt)
	elif _mitica():
		var mult := Raids.mult_mitica(jogador)
		var tm := Tema.label("Só abre uma por semana e fica até você vencer ou a semana virar. Cada tentativa gasta 1 pergaminho.%s" % (
			" Ele já escapou de você: a chance de captura está %s× maior." % String.num(mult, 1).replace(".", ",") if mult > 1.0 else " Se escapar da captura, a chance cresce na próxima."), 15, TelaTorre.COR_MITICA, true)
		tm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tm.custom_minimum_size = Vector2(380, 0)
		esq.add_child(tm)
		if int(fenda.get("perdas", 0)) > 0:
			esq.add_child(Tema.label("Ele está cansado de lutar com você: %d%% menos vida." % roundi(100.0 * Raids.cansaco(int(fenda.perdas))), 15, Tema.BOM, true))
	elif _lendaria():
		var tl := Tema.label("Uma por reino, toda semana. Fica até você vencer ou a semana virar. Outros magos esperam na sala para lutar com você.", 15, Tema.OURO, true)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(380, 0)
		esq.add_child(tl)
		if int(fenda.get("perdas", 0)) > 0:
			esq.add_child(Tema.label("Ela está cansada de lutar com você: %d%% menos vida." % roundi(100.0 * Raids.cansaco(int(fenda.perdas), fenda)), 15, Tema.BOM, true))
	else:
		esq.add_child(Tema.label("A fenda fecha em %s." % Aprendizes.texto_tempo(maxi(0, falta)), 14, Tema.TEXTO_SUAVE))
	var pg := Raids.pergaminhos(jogador)
	if not _treino():
		esq.add_child(Tema.label("Pergaminhos de Fenda: %d%s" % [pg, " (inclui o grátis de hoje)" if Raids.gratis_disponivel(jogador) else ""], 16, Tema.OURO if pg > 0 else Tema.RUIM, true))

	var dir := VBoxContainer.new()
	dir.position = Vector2(450, 24)
	dir.custom_minimum_size = Vector2(800, 660)
	dir.add_theme_constant_override("separation", 8)
	add_child(dir)
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 10)
	dir.add_child(alto)
	_contador = Tema.label("", 20, Tema.OURO, true)
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alto.add_child(_contador)
	btn_ideal = Tema.botao("Melhor time", func(): _usar(TimeIdeal.para_raid(disponiveis(), fenda, _maximo())), true)
	btn_ideal.tooltip_text = "As que levam vantagem contra este chefe; sem elas, as mais fortes em luta igual"
	alto.add_child(btn_ideal)
	alto.add_child(Tema.botao("Mais fortes", func():
		var ds := disponiveis()
		ds.sort_custom(func(a, b): return a.pm() > b.pm())
		_usar(ds.slice(0, _maximo()))))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(800, 330)
	dir.add_child(sc)
	_grade = GridContainer.new()
	_grade.columns = 3
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 6)
	sc.add_child(_grade)
	dir.add_child(Tema.label("Aprendizes que vão junto", 18, Tema.OURO, true))
	if jogador.aprendizes.is_empty():
		dir.add_child(Tema.label("Nenhum ainda. Com aprendizes a raid fica bem mais fácil.", 14, Tema.TEXTO_SUAVE))
	for a in jogador.aprendizes:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		dir.add_child(h)
		h.add_child(TelaAprendizes.retrato(String(a.id), 40))
		var nomes: Array = a.emprestados.map(func(uid): return jogador.buscar(uid)).filter(func(x): return x != null).map(func(x): return x.nome_exibido())
		h.add_child(Tema.label("%s (%s): %s" % [Aprendizes.nome(a), Aprendizes.posto(a).nome, ", ".join(nomes) if not nomes.is_empty() else "sem Místicos emprestados (fica de fora)"], 14,
			Tema.TEXTO if not nomes.is_empty() else Tema.TEXTO_SUAVE))
	if _lendaria():
		dir.add_child(Tema.label("%d magos entram com você: %s." % [ajudantes.size(), ", ".join(ajudantes.map(func(b): return String(b.nome)))], 15, Color("#d9ffd0")))
	elif not ajudantes.is_empty():
		dir.add_child(Tema.label("Magos andarilhos entram com você: " + ", ".join(ajudantes.map(func(b): return "%s (%s, Nv %d)" % [b.nome, Ginasios.nome_ordem(String(b.ordem)), int(b.nivel)])), 15, Color("#d9ffd0")))
	var esp := Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(esp)
	var hc := HBoxContainer.new()
	hc.add_theme_constant_override("separation", 14)
	dir.add_child(hc)
	chance_lbl = Tema.label("", 24, Tema.OURO, true)
	hc.add_child(chance_lbl)
	conselho_lbl = Tema.label("", 14, Tema.TEXTO_SUAVE)
	conselho_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hc.add_child(conselho_lbl)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	dir.add_child(hb)
	_btn_entrar = Tema.botao("Entrar no treino" if _treino() else "Ir para a sala dos magos" if _lendaria() else "Entrar na fenda (gasta 1 pergaminho)", func(): entrar.emit(escolhidos.duplicate()), true)
	_btn_entrar.custom_minimum_size = Vector2(420, 54)
	hb.add_child(_btn_entrar)
	var c := Tema.botao("Agora não", func(): cancelar.emit())
	c.custom_minimum_size = Vector2(200, 54)
	hb.add_child(c)
	_atualizar()


func _atualizar() -> void:
	for c in _grade.get_children():
		c.queue_free()
	var ds := disponiveis()
	ds.sort_custom(func(a, b): return (a.uid in escolhidos) and not (b.uid in escolhidos) or ((a.uid in escolhidos) == (b.uid in escolhidos) and a.pm() > b.pm()))
	for m in ds:
		var sel: bool = m.uid in escolhidos
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = sel
		b.custom_minimum_size = Vector2(258, 58)
		b.text = "%s%s\nNv %d · PM %d" % [m.nome_exibido(), m.marcas(), m.nivel, m.pm()]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL_2, 12, Tema.OURO, 3))
		b.toggled.connect(func(on): alternar(m.uid, on))
		var mini := ArteCriatura.new()
		mini.de_mistico(m)
		mini.animar = false
		mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini.size = Vector2(50, 50)
		mini.position = Vector2(200, 4)
		b.add_child(mini)
		_grade.add_child(b)
	_contador.text = "Seu time na raid: %d/%d Místicos" % [escolhidos.size(), _maximo()]
	var grupo: Array = escolhidos.map(func(u): return jogador.buscar(u)).filter(func(x): return x != null)
	var p := RaidChance.chance(fenda, grupo, _ajuda())
	var fx := RaidChance.faixa(p)
	chance_lbl.text = String(fx[0]) if not grupo.is_empty() else ""
	chance_lbl.add_theme_color_override("font_color", fx[1])
	conselho_lbl.text = RaidChance.conselho(jogador, fenda, grupo, _ajuda()) if not grupo.is_empty() and p < float(Raids.dados().chance.faixas[1]) else ""
	_btn_entrar.disabled = escolhidos.is_empty() or (Raids.pergaminhos(jogador) <= 0 and not _treino())
	if not _treino() and Raids.pergaminhos(jogador) <= 0:
		_btn_entrar.text = "Sem Pergaminho de Fenda (amanhã tem 1 grátis)"


## Uma criatura por reforço: a da frente de cada aprendiz e as dos magos andarilhos.
func _ajuda() -> Array:
	if _reforcos.is_empty():
		for a in jogador.aprendizes:
			var ms := Aprendizes.misticos_de_raid(jogador, a)
			if not ms.is_empty():
				_reforcos.append(ms[0])
		_reforcos.append_array(Andarilhos.reforcos_raid(ajudantes, ajudantes.size(), ajudantes.size()).map(func(x): return x[0]))
	return _reforcos


func _usar(l: Array) -> void:
	Som.efeito("ui_clique")
	escolhidos = l.map(func(m): return m.uid)
	_atualizar.call_deferred()


func alternar(uid: String, on: bool) -> void:
	if on and not uid in escolhidos and escolhidos.size() < _maximo():
		escolhidos.append(uid)
	elif not on:
		escolhidos.erase(uid)
	_atualizar.call_deferred()
