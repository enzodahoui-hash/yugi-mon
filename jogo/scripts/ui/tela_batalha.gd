extends Control
## Tela de batalha jogável (arte temporária: círculos coloridos no lugar das criaturas).
## Layout segue o GDD 12.3: inimigo ao fundo, seu Místico em primeiro plano,
## painéis no topo, golpes + carta embaixo, troca no canto.

const COR_FUNDO := Color("#0f0c1d")
const COR_PAINEL := Color("#1b1631")
const COR_OURO := Color("#f2c14e")

var rng := RandomNumberGenerator.new()
var batalha: Batalha
var escolhidos: Array[String] = []
var inimigo_id := ""

# nós da tela de escolha
var tela_escolha: Control
var lista_escolha: GridContainer
var info_inimigo: Label
var btn_comecar: Button

# nós da batalha
var tela_batalha: Control
var painel_jog: Label
var painel_ini: Label
var orbe_jog: Panel
var orbe_ini: Panel
var nome_jog: Label
var nome_ini: Label
var hp_jog: ProgressBar
var hp_ini: ProgressBar
var caixa_golpes: HBoxContainer
var caixa_troca: VBoxContainer
var carta_titulo: Label
var carta_texto: Label
var btn_usar: Button
var btn_descartar: Button
var mana_lbl: Label
var log_txt: RichTextLabel
var caixa_captura: HBoxContainer


func _ready() -> void:
	rng.randomize()
	Dados.garantir()
	var fundo := ColorRect.new()
	fundo.color = COR_FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_montar_escolha()
	_montar_batalha()
	_sortear_inimigo()


# ================================================================ ESCOLHA

func _montar_escolha() -> void:
	tela_escolha = MarginContainer.new()
	tela_escolha.set_anchors_preset(Control.PRESET_FULL_RECT)
	for m in ["left", "right", "top", "bottom"]:
		tela_escolha.add_theme_constant_override("margin_" + m, 32)
	add_child(tela_escolha)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	tela_escolha.add_child(v)
	v.add_child(_label("Escolha 3 Místicos para a batalha", 26, COR_OURO))
	info_inimigo = _label("", 18)
	v.add_child(info_inimigo)
	lista_escolha = GridContainer.new()
	lista_escolha.columns = 4
	lista_escolha.add_theme_constant_override("h_separation", 12)
	lista_escolha.add_theme_constant_override("v_separation", 12)
	v.add_child(lista_escolha)
	var h := HBoxContainer.new()
	v.add_child(h)
	btn_comecar = _botao("Começar batalha (0/3)", _comecar)
	h.add_child(btn_comecar)
	h.add_child(_botao("Sortear outro inimigo", _sortear_inimigo))


func _sortear_inimigo() -> void:
	var ids: Array = Dados.especies.keys()
	inimigo_id = ids[rng.randi_range(0, ids.size() - 1)]
	escolhidos.clear()
	_atualizar_escolha()


func _atualizar_escolha() -> void:
	var e: Dictionary = Dados.especies[inimigo_id]
	var vence: Array = []
	for el in e.elementos:
		for x in Dados.elementos[el].forte_contra:
			vence.append(Dados.nome_elemento(x))
	info_inimigo.text = "Místico selvagem: %s  [%s]  ·  raridade %s  ·  vence: %s" % [e.nome, _els(e.elementos), e.raridade, ", ".join(vence)]
	for c in lista_escolha.get_children():
		c.queue_free()
	for id in Dados.especies:
		var esp: Dictionary = Dados.especies[id]
		var melhor := 0.0
		for g in esp.golpes:
			melhor = maxf(melhor, Dados.multiplicador(Dados.golpes[g].elemento, e.elementos))
		var dica := "▲ vantagem" if melhor > 1.0 else ("▼ desvantagem" if melhor < 1.0 else "— neutro")
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = id in escolhidos
		b.custom_minimum_size = Vector2(280, 70)
		b.text = "%s  [%s]\nHP %d · ATK %d · DEF %d   %s" % [esp.nome, _els(esp.elementos), esp.hp, esp.atk, esp.def, dica]
		b.add_theme_color_override("font_color", _cor(esp.elementos[0]))
		b.toggled.connect(func(on: bool): _alternar(id, on))
		lista_escolha.add_child(b)
	btn_comecar.disabled = escolhidos.size() != 3
	btn_comecar.text = "Começar batalha (%d/3)" % escolhidos.size()


func _alternar(id: String, on: bool) -> void:
	if on and not id in escolhidos and escolhidos.size() < 3:
		escolhidos.append(id)
	elif not on:
		escolhidos.erase(id)
	_atualizar_escolha()


func _comecar() -> void:
	var cfg: Dictionary = Dados.config_cartas.selvagem
	var time: Array[Mistico] = []
	for id in escolhidos:
		time.append(Mistico.criar(id, cfg.nivel_teste, rng))
	var ini := Mistico.criar(inimigo_id, cfg.nivel_teste, rng, null, cfg.mult_hp, cfg.mult_atk)
	batalha = Batalha.new(time, ini, Dados.config_cartas.deck_inicial_teste)
	batalha.evento.connect(_ao_evento)
	batalha.estado_mudou.connect(func(_e): _atualizar_batalha())
	log_txt.clear()
	tela_escolha.hide()
	tela_batalha.show()
	batalha.comecar()
	_atualizar_batalha()


# ================================================================ BATALHA

func _montar_batalha() -> void:
	tela_batalha = Control.new()
	tela_batalha.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela_batalha.hide()
	add_child(tela_batalha)

	# chão da arena
	var chao := ColorRect.new()
	chao.color = Color("#1d2a1f")
	chao.position = Vector2(0, 300)
	chao.size = Vector2(1280, 420)
	tela_batalha.add_child(chao)

	# painéis do topo
	painel_jog = _painel_topo(Vector2(20, 16))
	painel_ini = _painel_topo(Vector2(880, 16))
	painel_ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# inimigo ao fundo
	orbe_ini = _orbe(Vector2(760, 150), 150)
	nome_ini = _label("", 18)
	nome_ini.position = Vector2(720, 112)
	tela_batalha.add_child(nome_ini)
	hp_ini = _barra(Vector2(720, 136), 230)

	# seu Místico em primeiro plano (maior, mais perto da câmera)
	orbe_jog = _orbe(Vector2(170, 300), 230)
	nome_jog = _label("", 20)
	nome_jog.position = Vector2(150, 250)
	tela_batalha.add_child(nome_jog)
	hp_jog = _barra(Vector2(150, 276), 270)

	# troca no canto direito
	caixa_troca = VBoxContainer.new()
	caixa_troca.position = Vector2(1060, 330)
	tela_batalha.add_child(caixa_troca)

	# barra inferior: golpes + carta + mana
	var base := PanelContainer.new()
	base.position = Vector2(0, 560)
	base.size = Vector2(1280, 160)
	base.add_theme_stylebox_override("panel", _estilo(COR_PAINEL, 0))
	tela_batalha.add_child(base)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	base.add_child(h)

	var col_carta := VBoxContainer.new()
	col_carta.custom_minimum_size = Vector2(300, 0)
	h.add_child(col_carta)
	mana_lbl = _label("", 16, Color("#8fb8ff"))
	col_carta.add_child(mana_lbl)
	carta_titulo = _label("", 18, COR_OURO)
	col_carta.add_child(carta_titulo)
	carta_texto = _label("", 13)
	carta_texto.autowrap_mode = TextServer.AUTOWRAP_WORD
	carta_texto.custom_minimum_size = Vector2(300, 0)
	col_carta.add_child(carta_texto)

	var col_btn := VBoxContainer.new()
	h.add_child(col_btn)
	btn_usar = _botao("Usar carta", func(): batalha.usar_carta(); _atualizar_batalha())
	btn_descartar = _botao("Descartar", func(): batalha.descartar_carta(); _atualizar_batalha())
	col_btn.add_child(btn_usar)
	col_btn.add_child(btn_descartar)

	var col_golpes := VBoxContainer.new()
	h.add_child(col_golpes)
	col_golpes.add_child(_label("Golpes", 16))
	caixa_golpes = HBoxContainer.new()
	col_golpes.add_child(caixa_golpes)
	caixa_captura = HBoxContainer.new()
	col_golpes.add_child(caixa_captura)

	log_txt = RichTextLabel.new()
	log_txt.position = Vector2(20, 120)
	log_txt.size = Vector2(560, 120)
	log_txt.bbcode_enabled = true
	log_txt.scroll_following = true
	tela_batalha.add_child(log_txt)


func _atualizar_batalha() -> void:
	if batalha == null:
		return
	var a := batalha.mistico_ativo()
	var ini := batalha.inimigo
	var marcadores := ""
	for m in batalha.time:
		marcadores += "○ " if m.caido() else "● "
	painel_jog.text = "%s   PM %d\n%s  ·  Mana %d/%d" % [a.nome, a.pm(), marcadores, batalha.mana, batalha.mana_max]
	painel_ini.text = "PM %d   %s\n%s" % [ini.pm(), ini.nome, "🔒 aprisionado" if batalha.aprisionado else "selvagem"]
	_pintar_orbe(orbe_jog, a)
	_pintar_orbe(orbe_ini, ini)
	nome_jog.text = "%s  Nv.%d  [%s]%s" % [a.nome, a.nivel, _els(a.elementos), _buffs(a)]
	nome_ini.text = "%s  Nv.%d  [%s]%s" % [ini.nome, ini.nivel, _els(ini.elementos), _buffs(ini)]
	_hp(hp_jog, a)
	_hp(hp_ini, ini)
	mana_lbl.text = "Mana %d/%d  (+%d por turno)  ·  Turno %d" % [batalha.mana, batalha.mana_max, batalha.mana_por_turno, batalha.turno]

	var c := batalha.carta()
	carta_titulo.text = ("%s  ·  custo %d  ·  %s" % [c.nome, c.custo, c.raridade]) if not c.is_empty() else "Sem cartas no deck"
	carta_texto.text = c.get("texto", "")
	btn_usar.disabled = not batalha.pode_usar_carta()
	btn_descartar.disabled = c.is_empty() or batalha.descartes <= 0 or batalha.carta_usada_no_turno or not batalha.pode_agir()
	btn_descartar.text = "Descartar (%d)" % batalha.descartes

	for n in caixa_golpes.get_children():
		n.queue_free()
	for i in a.golpes.size():
		var g: Dictionary = Dados.golpes[a.golpes[i]]
		var m := Dados.multiplicador(g.elemento, ini.elementos)
		var b := _botao("%s · %d%s" % [g.nome, g.poder, " ▲" if m > 1 else (" ▼" if m < 1 else "")], func(): batalha.jogador_golpe(i); _atualizar_batalha())
		b.add_theme_color_override("font_color", _cor(g.elemento))
		b.disabled = not batalha.pode_agir()
		caixa_golpes.add_child(b)

	for n in caixa_troca.get_children():
		n.queue_free()
	caixa_troca.add_child(_label("Trocar", 14))
	var pode_trocar := batalha.pode_agir() or batalha.estado == Batalha.Estado.TROCA_OBRIGATORIA
	for i in batalha.time.size():
		var m: Mistico = batalha.time[i]
		var b := _botao("%s %s" % [m.nome, "(caído)" if m.caido() else "%d/%d" % [m.hp, m.hp_max]], func(): batalha.jogador_trocar(i); _atualizar_batalha())
		b.disabled = i == batalha.ativo or m.caido() or not pode_trocar
		caixa_troca.add_child(b)

	for n in caixa_captura.get_children():
		n.queue_free()
	match batalha.estado:
		Batalha.Estado.CAPTURA:
			for sid in Dados.config_cartas.selos:
				var s: Dictionary = Dados.config_cartas.selos[sid]
				caixa_captura.add_child(_botao("%s · %d%%" % [s.nome, roundi(batalha.chance_captura(sid) * 100)], func(): batalha.tentar_captura(sid); _atualizar_batalha()))
		Batalha.Estado.CAPTURADO, Batalha.Estado.FUGIU, Batalha.Estado.DERROTA:
			caixa_captura.add_child(_botao("Nova batalha", _voltar))


func _voltar() -> void:
	batalha = null
	tela_batalha.hide()
	tela_escolha.show()
	_sortear_inimigo()


func _ao_evento(texto: String, tipo: String) -> void:
	var cor: String = {"info": "#d6d0f5", "bom": "#7dffa0", "ruim": "#ff8a7a", "sistema": "#f2c14e"}[tipo]
	log_txt.append_text("[color=%s]%s[/color]\n" % [cor, texto])


# ================================================================ helpers visuais

func _label(t: String, tam := 16, cor := Color("#ece8ff")) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _botao(t: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(acao)
	return b


func _estilo(cor: Color, raio := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func _painel_topo(pos: Vector2) -> Label:
	var l := _label("", 17)
	l.position = pos
	l.size = Vector2(380, 70)
	l.add_theme_stylebox_override("normal", _estilo(Color(1, 1, 1, 0.08)))
	tela_batalha.add_child(l)
	return l


func _orbe(pos: Vector2, tam: float) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(tam, tam)
	tela_batalha.add_child(p)
	return p


func _pintar_orbe(p: Panel, m: Mistico) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = _cor(m.elementos[0]) if not m.caido() else Color(0.3, 0.3, 0.3)
	s.set_corner_radius_all(int(p.size.x / 2))
	if m.elementos.size() > 1:
		s.border_color = _cor(m.elementos[1])
		s.set_border_width_all(10)
	s.shadow_color = Color(s.bg_color, 0.5)
	s.shadow_size = 24
	p.add_theme_stylebox_override("panel", s)


func _barra(pos: Vector2, largura: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = Vector2(largura, 14)
	b.show_percentage = false
	tela_batalha.add_child(b)
	return b


func _hp(b: ProgressBar, m: Mistico) -> void:
	b.max_value = m.hp_max
	b.value = m.hp
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#3ddc84") if m.hp > m.hp_max * 0.3 else Color("#ff4d4d")
	s.set_corner_radius_all(7)
	b.add_theme_stylebox_override("fill", s)


func _cor(el: String) -> Color:
	return Color(Dados.elementos[el].cor)


func _els(els: Array) -> String:
	var n: Array = []
	for e in els:
		n.append(Dados.nome_elemento(e))
	return " / ".join(n)


func _buffs(m: Mistico) -> String:
	if m.buffs.is_empty():
		return ""
	var nomes := {"buff_atk": "ATK↑", "buff_def": "DEF↑", "debuff_atk": "ATK↓", "fusao": "Fusão"}
	var t: Array = []
	for k in m.buffs:
		t.append("%s(%d)" % [nomes[k], m.buffs[k].turnos])
	return "   " + " ".join(t)
