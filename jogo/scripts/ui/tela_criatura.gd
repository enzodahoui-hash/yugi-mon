extends Control
## Tela de detalhes do Místico (GDD 12.2). Arte temporária: orbe colorido.
## Topo: arco de nível + PM + favorito. Cartão: nome, HP, tipo/peso/altura,
## avaliação de IV, recursos, Fortalecer, Evoluir, golpes, estatísticas.

var jogador: Jogador
var indice := 0
var arco: Control
var orbe: Panel
var pm_lbl: Label
var estrela: Button
var nome_lbl: Label
var hp_barra: ProgressBar
var hp_lbl: Label
var info_lbl: Label
var iv_caixa: VBoxContainer
var recursos_lbl: Label
var btn_fortalecer: Button
var btn_evoluir: Button
var evol_lbl: Label
var golpes_lbl: Label
var stats_lbl: Label
var btn_companheiro: Button
var fundo: ColorRect
var msg_lbl: Label


func _ready() -> void:
	Dados.garantir()
	if jogador == null:
		jogador = _jogador_demo()
	_montar()
	_atualizar()


## Jogador de demonstração enquanto não há menu/save.
func _jogador_demo() -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	for id in ["marevoa", "ventrilho", "fumarel", "granitor"]:
		var m := Mistico.criar(id, rng.randi_range(8, 20), rng)
		j.adicionar_mistico(m, "Bosque Inicial")
		m.estatisticas = {"batalhas": rng.randi_range(3, 30), "vitorias": 0, "derrotas": 0}
		m.estatisticas.vitorias = rng.randi_range(0, m.estatisticas.batalhas)
		m.estatisticas.derrotas = m.estatisticas.batalhas - m.estatisticas.vitorias
	Progressao.dar_xp(j.estabulo[0], 20000)
	j.inventario.adicionar("po_arcano", 2600)
	j.inventario.adicionar("frag_brasalim", 30)
	j.inventario.adicionar("pedra_fogo", 1)
	return j


func _montar() -> void:
	fundo = ColorRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	# topo: arco + orbe + PM + favorito
	arco = Control.new()
	arco.position = Vector2(390, 30)
	arco.size = Vector2(500, 260)
	arco.draw.connect(_desenhar_arco)
	add_child(arco)
	pm_lbl = _label("", 40, Color.WHITE)
	pm_lbl.position = Vector2(540, 8)
	pm_lbl.size = Vector2(200, 50)
	pm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(pm_lbl)
	orbe = Panel.new()
	orbe.position = Vector2(560, 100)
	orbe.size = Vector2(160, 160)
	add_child(orbe)
	estrela = Button.new()
	estrela.position = Vector2(1180, 24)
	estrela.flat = true
	estrela.add_theme_font_size_override("font_size", 36)
	estrela.pressed.connect(func(): _atual().favorito = not _atual().favorito; _atualizar())
	add_child(estrela)

	# navegação entre Místicos do estábulo
	var ant := _botao("◀", func(): indice = posmod(indice - 1, jogador.estabulo.size()); msg_lbl.text = ""; _atualizar())
	ant.position = Vector2(30, 150)
	add_child(ant)
	var prox := _botao("▶", func(): indice = posmod(indice + 1, jogador.estabulo.size()); msg_lbl.text = ""; _atualizar())
	prox.position = Vector2(1200, 150)
	add_child(prox)

	# cartão branco
	var cartao := PanelContainer.new()
	cartao.position = Vector2(140, 270)
	cartao.size = Vector2(1000, 440)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#f7f6fb")
	s.set_corner_radius_all(22)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	s.shadow_size = 16
	s.shadow_color = Color(0, 0, 0, 0.25)
	cartao.add_theme_stylebox_override("panel", s)
	add_child(cartao)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	cartao.add_child(cols)

	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(470, 0)
	esq.add_theme_constant_override("separation", 6)
	cols.add_child(esq)
	nome_lbl = _label("", 32, Color("#3f4a5a"))
	esq.add_child(nome_lbl)
	hp_barra = ProgressBar.new()
	hp_barra.custom_minimum_size = Vector2(0, 12)
	hp_barra.show_percentage = false
	esq.add_child(hp_barra)
	hp_lbl = _label("", 16, Color("#3f4a5a"))
	esq.add_child(hp_lbl)
	info_lbl = _label("", 16, Color("#3f4a5a"))
	esq.add_child(info_lbl)
	esq.add_child(_label("Avaliação de IV", 15, Color("#8a8fa3")))
	iv_caixa = VBoxContainer.new()
	esq.add_child(iv_caixa)
	golpes_lbl = _label("", 15, Color("#3f4a5a"))
	esq.add_child(golpes_lbl)

	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(420, 0)
	dir.add_theme_constant_override("separation", 8)
	cols.add_child(dir)
	recursos_lbl = _label("", 16, Color("#3f4a5a"))
	dir.add_child(recursos_lbl)
	btn_fortalecer = _botao("", _fortalecer)
	btn_fortalecer.custom_minimum_size = Vector2(0, 52)
	dir.add_child(btn_fortalecer)
	btn_evoluir = _botao("", _evoluir)
	btn_evoluir.custom_minimum_size = Vector2(0, 52)
	dir.add_child(btn_evoluir)
	evol_lbl = _label("", 14, Color("#8a8fa3"))
	evol_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	dir.add_child(evol_lbl)
	btn_companheiro = _botao("", func(): jogador.companheiro_uid = _atual().uid; _atualizar())
	dir.add_child(btn_companheiro)
	stats_lbl = _label("", 14, Color("#3f4a5a"))
	dir.add_child(stats_lbl)
	msg_lbl = _label("", 15, Color("#2e9e5b"))
	dir.add_child(msg_lbl)


func _atual() -> Mistico:
	return jogador.estabulo[indice]


func _atualizar() -> void:
	var m := _atual()
	var cor := Color(Dados.elementos[m.elementos[0]].cor)
	fundo.color = cor.darkened(0.45)
	pm_lbl.text = "PM %d" % m.pm()
	estrela.text = "★" if m.favorito else "☆"
	estrela.add_theme_color_override("font_color", Color("#f2c14e") if m.favorito else Color.WHITE)
	var so := StyleBoxFlat.new()
	so.bg_color = cor
	so.set_corner_radius_all(80)
	if m.elementos.size() > 1:
		so.border_color = Color(Dados.elementos[m.elementos[1]].cor)
		so.set_border_width_all(10)
	so.shadow_color = Color(cor, 0.7)
	so.shadow_size = 30
	orbe.add_theme_stylebox_override("panel", so)
	arco.queue_redraw()

	nome_lbl.text = m.nome_exibido() + ("   ✦ companheiro" if jogador.companheiro_uid == m.uid else "")
	hp_barra.max_value = m.hp_max
	hp_barra.value = m.hp
	var sf := StyleBoxFlat.new()
	sf.bg_color = Color("#6fd6a6")
	sf.set_corner_radius_all(6)
	hp_barra.add_theme_stylebox_override("fill", sf)
	hp_lbl.text = "HP %d / %d    ·    Nível %d" % [m.hp, m.hp_max, m.nivel]
	var els: Array = []
	for e in m.elementos:
		els.append(Dados.nome_elemento(e))
	info_lbl.text = "%s  (tipo)      %.2f kg  (peso)      %.2f m  (altura)" % [" / ".join(els), m.peso_kg, m.altura_m]

	for c in iv_caixa.get_children():
		c.queue_free()
	for k in ["hp", "atk", "def"]:
		var h := HBoxContainer.new()
		h.add_child(_label({"hp": "HP ", "atk": "ATK", "def": "DEF"}[k], 14, Color("#3f4a5a")))
		var b := ProgressBar.new()
		b.max_value = 15
		b.value = m.iv[k]
		b.custom_minimum_size = Vector2(260, 10)
		b.show_percentage = false
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#e3a33b") if m.iv[k] == 15 else Color("#f2c14e")
		b.add_theme_stylebox_override("fill", st)
		h.add_child(b)
		h.add_child(_label(" %d/15" % m.iv[k], 14, Color("#3f4a5a")))
		iv_caixa.add_child(h)
	var pct := m.iv_porcento()
	var nota := "Perfeito!" if pct == 100 else ("Excelente" if pct >= 82 else ("Bom" if pct >= 67 else ("Razoável" if pct >= 51 else "Fraco")))
	iv_caixa.add_child(_label("IV geral: %d%%  ·  %s" % [pct, nota], 14, Color("#8a8fa3")))

	var gl: Array = []
	for g in m.golpes:
		gl.append("%s (%s, poder %d)" % [Dados.golpes[g].nome, Dados.nome_elemento(Dados.golpes[g].elemento), Dados.golpes[g].poder])
	golpes_lbl.text = "Golpes: " + "\n             ".join(gl)

	var fk := Progressao.chave_fragmento(m.especie_id)
	var c := Progressao.custo_fortalecer(m)
	recursos_lbl.text = "✧ Pó Arcano: %d        ◆ Fragmentos de %s: %d" % [jogador.inventario.quantidade("po_arcano"), Dados.especies[Progressao.especie_base(m.especie_id)].nome, jogador.inventario.quantidade(fk)]
	btn_fortalecer.text = "FORTALECER      ✧ %d   ◆ %d" % [c.po_arcano, c.fragmentos]
	btn_fortalecer.disabled = jogador.inventario.quantidade("po_arcano") < c.po_arcano or jogador.inventario.quantidade(fk) < c.fragmentos
	var ev := Progressao.checar_evolucao(m, jogador.inventario)
	if ev.para == "":
		btn_evoluir.text = "Esta espécie não evolui"
		btn_evoluir.disabled = true
		evol_lbl.text = ""
	else:
		btn_evoluir.text = "EVOLUIR → %s" % Dados.especies[ev.para].nome
		btn_evoluir.disabled = not ev.pode
		evol_lbl.text = "Pronto para evoluir!" if ev.pode else "Falta: " + ", ".join(ev.faltando)
	btn_companheiro.text = "É o seu companheiro" if jogador.companheiro_uid == m.uid else "Tornar companheiro"
	btn_companheiro.disabled = jogador.companheiro_uid == m.uid
	var st2: Dictionary = m.estatisticas
	stats_lbl.text = "Batalhas %d  ·  Vitórias %d  ·  Derrotas %d\nCapturado em %s  ·  %s  ·  raridade %s" % [st2.batalhas, st2.vitorias, st2.derrotas, m.capturado_em.local, m.capturado_em.data.substr(0, 10), m.raridade]


func _desenhar_arco() -> void:
	var m := _atual()
	var centro := Vector2(250, 240)
	var raio := 205.0
	arco.draw_arc(centro, raio, PI, TAU, 64, Color(1, 1, 1, 0.35), 4.0, true)
	var maximo := float(Dados.progressao.mistico.nivel_max)
	var t := clampf(float(m.nivel) / maximo, 0.0, 1.0)
	var ang := PI + PI * t
	arco.draw_arc(centro, raio, PI, ang, 64, Color.WHITE, 4.0, true)
	arco.draw_circle(centro + Vector2(cos(ang), sin(ang)) * raio, 8.0, Color.WHITE)


func _fortalecer() -> void:
	if Progressao.fortalecer(_atual(), jogador.inventario):
		msg_lbl.text = "%s ficou mais forte! Nível %d." % [_atual().nome_exibido(), _atual().nivel]
	_atualizar()


func _evoluir() -> void:
	var antes := _atual().nome
	if Progressao.evoluir(_atual(), jogador.inventario):
		msg_lbl.text = "%s evoluiu para %s!" % [antes, _atual().nome]
	_atualizar()


func _label(t: String, tam := 16, cor := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _botao(t: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(acao)
	return b
