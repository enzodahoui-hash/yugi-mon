extends Control
## Tela de detalhes do Místico (GDD 12.2).
## Topo: arco de nível, PM, arte da criatura, favorito. Cartão: nome, HP, tipos,
## peso/altura, IV, golpes, linha evolutiva, Fortalecer, Evoluir, companheiro e estatísticas.

const ESCURO := Color("#3a3552")
const SUAVE := Color("#8a85a3")

var jogador: Jogador
var indice := 0
var _t := 0.0
var _cor := Color.WHITE
var _cor2 := Color.WHITE
var arco: Control
var arte: ArteCriatura
var brilho: ColorRect
var pm_lbl: Label
var estrela: Button
var contador_lbl: Label
var nome_lbl: Label
var tipos_box: HBoxContainer
var hp_barra: ProgressBar
var hp_lbl: Label
var medidas_box: HBoxContainer
var iv_caixa: VBoxContainer
var golpes_box: VBoxContainer
var recursos_lbl: Label
var linha_box: HBoxContainer
var btn_fortalecer: Button
var btn_evoluir: Button
var evol_lbl: Label
var btn_companheiro: Button
var stats_lbl: Label
var msg_lbl: Label


func _ready() -> void:
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if jogador == null:
		jogador = _jogador_demo()
	_montar()
	_atualizar()


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()
	arco.queue_redraw()


## Jogador de demonstração quando a tela é aberta sozinha.
func _jogador_demo() -> Jogador:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	for id in ["marevoa", "ventrilho", "fumarel", "granitor", "gelino"]:
		var m := Mistico.criar(id, rng.randi_range(8, 20), rng)
		j.adicionar_mistico(m, "Bosque de Ozne")
		m.estatisticas = {"batalhas": rng.randi_range(3, 30), "vitorias": 0, "derrotas": 0}
		m.estatisticas.vitorias = rng.randi_range(0, m.estatisticas.batalhas)
		m.estatisticas.derrotas = m.estatisticas.batalhas - m.estatisticas.vitorias
	Progressao.dar_xp(j.estabulo[0], 20000)
	j.inventario.adicionar("po_arcano", 2600)
	j.inventario.adicionar("frag_brasalim", 30)
	j.inventario.adicionar("pedra_fogo", 1)
	return j


# ================================================================ fundo

func _draw() -> void:
	var faixas := 20
	for i in faixas:
		var a := float(i) / faixas
		draw_rect(Rect2(0, size.y * a, size.x, size.y / faixas + 1), _cor.darkened(0.25).lerp(_cor2.darkened(0.7), a))
	# raios de luz girando atrás da criatura
	var c := Vector2(size.x / 2, 190)
	for i in 12:
		var ang := _t * 0.12 + i * TAU / 12
		var p1 := c + Vector2(cos(ang - 0.08), sin(ang - 0.08)) * 900
		var p2 := c + Vector2(cos(ang + 0.08), sin(ang + 0.08)) * 900
		draw_colored_polygon(PackedVector2Array([c, p1, p2]), Color(1, 1, 1, 0.045))
	# partículas do elemento
	for i in 26:
		var fase := fposmod(_t * 0.07 + i * 0.173, 1.0)
		var x := fposmod(i * 131.7 + sin(_t * 0.8 + i) * 18.0, size.x)
		draw_circle(Vector2(x, size.y * (1.0 - fase)), 2.0 + i % 3, Color(_cor.lightened(0.5), 0.5 * (1.0 - fase)))


# ================================================================ montagem

func _montar() -> void:
	arco = Control.new()
	arco.position = Vector2(390, 34)
	arco.size = Vector2(500, 260)
	arco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arco.draw.connect(_desenhar_arco)
	add_child(arco)

	brilho = ColorRect.new()
	brilho.color = Color(1, 1, 1, 0)
	brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE

	arte = ArteCriatura.new()
	arte.position = Vector2(500, 64)
	arte.size = Vector2(280, 250)
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arte)

	pm_lbl = Tema.label("", 40, Color.WHITE, true)
	pm_lbl.position = Vector2(490, 2)
	pm_lbl.size = Vector2(300, 52)
	pm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(pm_lbl)

	estrela = Button.new()
	estrela.position = Vector2(1180, 20)
	estrela.flat = true
	estrela.add_theme_font_size_override("font_size", 40)
	estrela.pressed.connect(func():
		_atual().favorito = not _atual().favorito
		_atualizar())
	add_child(estrela)
	contador_lbl = Tema.label("", 16, Color(1, 1, 1, 0.8), true)
	contador_lbl.position = Vector2(30, 24)
	add_child(contador_lbl)

	var ant := _seta("◀", -1)
	ant.position = Vector2(30, 150)
	add_child(ant)
	var prox := _seta("▶", 1)
	prox.position = Vector2(1184, 150)
	add_child(prox)

	var cartao := PanelContainer.new()
	cartao.position = Vector2(110, 296)
	cartao.size = Vector2(1060, 360)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#f7f6fb")
	s.set_corner_radius_all(24)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 14
	s.content_margin_bottom = 12
	s.shadow_size = 22
	s.shadow_color = Color(0, 0, 0, 0.3)
	cartao.add_theme_stylebox_override("panel", s)
	add_child(cartao)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	cartao.add_child(cols)

	# coluna esquerda: identidade, IV e golpes
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(500, 0)
	esq.add_theme_constant_override("separation", 7)
	cols.add_child(esq)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	esq.add_child(topo)
	nome_lbl = Tema.label("", 30, ESCURO)
	topo.add_child(nome_lbl)
	tipos_box = HBoxContainer.new()
	tipos_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tipos_box.add_theme_constant_override("separation", 6)
	topo.add_child(tipos_box)
	hp_barra = ProgressBar.new()
	hp_barra.custom_minimum_size = Vector2(0, 12)
	hp_barra.show_percentage = false
	hp_barra.add_theme_stylebox_override("background", Tema.caixa(Color("#e4e2ee"), 6, Color(0, 0, 0, 0), 0, 0))
	esq.add_child(hp_barra)
	hp_lbl = Tema.label("", 16, ESCURO)
	esq.add_child(hp_lbl)
	medidas_box = HBoxContainer.new()
	medidas_box.add_theme_constant_override("separation", 26)
	esq.add_child(medidas_box)
	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", Tema.caixa(Color("#e4e2ee"), 0, Color(0, 0, 0, 0), 0, 0))
	esq.add_child(sep)
	iv_caixa = VBoxContainer.new()
	iv_caixa.add_theme_constant_override("separation", 3)
	esq.add_child(iv_caixa)
	golpes_box = VBoxContainer.new()
	golpes_box.add_theme_constant_override("separation", 4)
	esq.add_child(golpes_box)

	# coluna direita: progressão
	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(440, 0)
	dir.add_theme_constant_override("separation", 8)
	cols.add_child(dir)
	recursos_lbl = Tema.label("", 15, ESCURO)
	dir.add_child(recursos_lbl)
	btn_fortalecer = Tema.botao("", _fortalecer, true)
	btn_fortalecer.custom_minimum_size = Vector2(0, 50)
	dir.add_child(btn_fortalecer)
	linha_box = HBoxContainer.new()
	linha_box.add_theme_constant_override("separation", 4)
	dir.add_child(linha_box)
	btn_evoluir = Tema.botao("", _evoluir, true)
	btn_evoluir.custom_minimum_size = Vector2(0, 50)
	dir.add_child(btn_evoluir)
	evol_lbl = Tema.label("", 14, SUAVE)
	evol_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	evol_lbl.custom_minimum_size = Vector2(440, 0)
	dir.add_child(evol_lbl)
	btn_companheiro = Tema.botao("", func():
		jogador.companheiro_uid = _atual().uid
		msg_lbl.text = "%s agora caminha ao seu lado." % _atual().nome_exibido()
		_atualizar())
	btn_companheiro.custom_minimum_size = Vector2(0, 40)
	dir.add_child(btn_companheiro)
	stats_lbl = Tema.label("", 13, SUAVE)
	dir.add_child(stats_lbl)
	msg_lbl = Tema.label("", 18, Tema.BOM, true)
	msg_lbl.position = Vector2(140, 262)
	msg_lbl.size = Vector2(1000, 30)
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(msg_lbl)

	add_child(brilho)


func _seta(t: String, passo: int) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(66, 66)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", Tema.caixa(Color(0, 0, 0, 0.28), 33))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color(0, 0, 0, 0.45), 33))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color(0, 0, 0, 0.6), 33))
	b.pressed.connect(func():
		indice = posmod(indice + passo, jogador.estabulo.size())
		msg_lbl.text = ""
		_atualizar()
		arte.modulate.a = 0.0
		arte.position.x = 500 + passo * 40
		var tw := create_tween().set_parallel()
		tw.tween_property(arte, "modulate:a", 1.0, 0.25)
		tw.tween_property(arte, "position:x", 500.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return b


# ================================================================ atualização

func _atual() -> Mistico:
	return jogador.estabulo[indice]


func _atualizar() -> void:
	var m := _atual()
	_cor = Color(Dados.elementos[m.elementos[0]].cor)
	_cor2 = Color(Dados.elementos[m.elementos[-1]].cor)
	arte.especie_id = m.especie_id
	pm_lbl.text = "PM %d" % m.pm()
	estrela.text = "★" if m.favorito else "☆"
	estrela.add_theme_color_override("font_color", Tema.OURO if m.favorito else Color.WHITE)
	contador_lbl.text = "Estábulo  %d / %d" % [indice + 1, jogador.estabulo.size()]

	nome_lbl.text = m.nome_exibido()
	for c in tipos_box.get_children():
		c.queue_free()
	for e in m.elementos:
		tipos_box.add_child(Tema.etiqueta_elemento(e))
	if jogador.companheiro_uid == m.uid:
		tipos_box.add_child(Tema.label("✦ companheiro", 14, Color("#b07a12")))
	hp_barra.max_value = m.hp_max
	hp_barra.value = m.hp
	hp_barra.add_theme_stylebox_override("fill", Tema.caixa(Color("#4fcf8e") if m.hp > m.hp_max * 0.3 else Tema.RUIM, 6, Color(0, 0, 0, 0), 0, 0))
	hp_lbl.text = "HP %d / %d      Nível %d      ATK %d   ·   DEF %d" % [m.hp, m.hp_max, m.nivel, m.atk, m.def]

	for c in medidas_box.get_children():
		c.queue_free()
	for par in [["%.1f kg" % m.peso_kg, "peso"], ["%.2f m" % m.altura_m, "altura"], [m.raridade.capitalize(), "raridade"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.add_child(Tema.label(par[0], 18, ESCURO))
		v.add_child(Tema.label(par[1], 12, SUAVE))
		medidas_box.add_child(v)

	for c in iv_caixa.get_children():
		c.queue_free()
	var pct := m.iv_porcento()
	var nota := "Perfeito!" if pct == 100 else ("Excelente" if pct >= 82 else ("Bom" if pct >= 67 else ("Razoável" if pct >= 51 else "Fraco")))
	iv_caixa.add_child(Tema.label("Avaliação de IV  ·  %d%%  ·  %s" % [pct, nota], 14, SUAVE))
	for k in ["hp", "atk", "def"]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var nome := Tema.label({"hp": "HP", "atk": "ATK", "def": "DEF"}[k], 13, ESCURO)
		nome.custom_minimum_size = Vector2(36, 0)
		h.add_child(nome)
		var b := ProgressBar.new()
		b.max_value = 15
		b.value = m.iv[k]
		b.custom_minimum_size = Vector2(300, 10)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.show_percentage = false
		b.add_theme_stylebox_override("background", Tema.caixa(Color("#e4e2ee"), 5, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("fill", Tema.caixa(Color("#e0532f") if m.iv[k] == 15 else Color("#f2a93b"), 5, Color(0, 0, 0, 0), 0, 0))
		h.add_child(b)
		h.add_child(Tema.label("%d/15" % m.iv[k], 13, ESCURO))
		iv_caixa.add_child(h)

	for c in golpes_box.get_children():
		c.queue_free()
	for g in m.golpes:
		var gd: Dictionary = Dados.golpes[g]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var nome := Tema.label(gd.nome, 17, ESCURO)
		nome.custom_minimum_size = Vector2(190, 0)
		h.add_child(nome)
		if Dados.elementos.has(gd.elemento):
			h.add_child(Tema.etiqueta_elemento(gd.elemento))
		else:
			h.add_child(Tema.label("Neutro", 13, SUAVE))
		h.add_child(Tema.label("poder %d" % gd.poder, 15, SUAVE))
		golpes_box.add_child(h)

	var fk := Progressao.chave_fragmento(m.especie_id)
	var c := Progressao.custo_fortalecer(m)
	var base_nome: String = Dados.especies[Progressao.especie_base(m.especie_id)].nome
	recursos_lbl.text = "✧ Pó Arcano  %d          ◆ Fragmentos de %s  %d" % [jogador.inventario.quantidade("po_arcano"), base_nome, jogador.inventario.quantidade(fk)]
	btn_fortalecer.text = "FORTALECER        ✧ %d     ◆ %d" % [c.po_arcano, c.fragmentos]
	btn_fortalecer.disabled = jogador.inventario.quantidade("po_arcano") < c.po_arcano or jogador.inventario.quantidade(fk) < c.fragmentos

	_montar_linha(m)
	var ev := Progressao.checar_evolucao(m, jogador.inventario)
	if ev.para == "":
		btn_evoluir.text = "Forma final" if Progressao.especie_base(m.especie_id) != m.especie_id else "Esta espécie não evolui"
		btn_evoluir.disabled = true
		evol_lbl.text = ""
	else:
		btn_evoluir.text = "EVOLUIR  →  %s" % Dados.especies[ev.para].nome
		btn_evoluir.disabled = not ev.pode
		evol_lbl.text = "Pronto para evoluir!" if ev.pode else "Falta: " + ", ".join(ev.faltando)
	btn_companheiro.text = "✦ É o seu companheiro" if jogador.companheiro_uid == m.uid else "Tornar companheiro"
	btn_companheiro.disabled = jogador.companheiro_uid == m.uid
	var st2: Dictionary = m.estatisticas
	stats_lbl.text = "Batalhas %d  ·  Vitórias %d  ·  Derrotas %d\nCapturado em %s  ·  %s" % [st2.batalhas, st2.vitorias, st2.derrotas, m.capturado_em.local, m.capturado_em.data.substr(0, 10)]
	queue_redraw()


func _montar_linha(m: Mistico) -> void:
	for c in linha_box.get_children():
		c.queue_free()
	var linha := [Progressao.especie_base(m.especie_id)]
	while Dados.especies[linha[-1]].has("evolucao"):
		linha.append(Dados.especies[linha[-1]].evolucao.para)
	for i in linha.size():
		var id: String = linha[i]
		if i > 0:
			var seta := Tema.label("›", 26, SUAVE)
			seta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			linha_box.add_child(seta)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -6)
		var a := ArteCriatura.new()
		a.especie_id = id
		a.animar = false
		a.custom_minimum_size = Vector2(110, 66)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if id != m.especie_id:
			a.modulate = Color(1, 1, 1, 0.55)
		v.add_child(a)
		var n := Tema.label(Dados.especies[id].nome, 12, ESCURO if id == m.especie_id else SUAVE)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		linha_box.add_child(v)


func _desenhar_arco() -> void:
	var m := _atual()
	var centro := Vector2(250, 250)
	var raio := 215.0
	arco.draw_arc(centro, raio, PI, TAU, 64, Color(1, 1, 1, 0.3), 5.0, true)
	var maximo := float(Dados.progressao.mistico.nivel_max)
	var t := clampf(float(m.nivel) / maximo, 0.0, 1.0)
	var ang := PI + PI * t
	arco.draw_arc(centro, raio, PI, ang, 64, Color.WHITE, 5.0, true)
	var ponta := centro + Vector2(cos(ang), sin(ang)) * raio
	arco.draw_circle(ponta, 10.0 + sin(_t * 4.0) * 1.5, Color(1, 1, 1, 0.35))
	arco.draw_circle(ponta, 7.0, Color.WHITE)


# ================================================================ ações

func _fortalecer() -> void:
	if Progressao.fortalecer(_atual(), jogador.inventario):
		msg_lbl.text = "%s ficou mais forte! Nível %d." % [_atual().nome_exibido(), _atual().nivel]
		var tw := create_tween()
		tw.tween_property(arte, "scale", Vector2(1.08, 1.08), 0.1)
		tw.tween_property(arte, "scale", Vector2.ONE, 0.18)
	_atualizar()


func _evoluir() -> void:
	var antes := _atual().nome
	var id_antes := _atual().especie_id
	if not Progressao.evoluir(_atual(), jogador.inventario):
		return
	msg_lbl.text = "%s evoluiu para %s!" % [antes, _atual().nome]
	# animação: a forma antiga pisca em branco e dá lugar à nova
	arte.especie_id = id_antes
	arte.pivot_offset = arte.size / 2
	var tw := create_tween()
	for i in 4:
		tw.tween_property(arte, "modulate", Color(4, 4, 4), 0.12 - i * 0.02)
		tw.tween_property(arte, "modulate", Color.WHITE, 0.12 - i * 0.02)
	tw.tween_property(brilho, "color:a", 1.0, 0.25)
	tw.tween_callback(_atualizar)
	tw.tween_property(brilho, "color:a", 0.0, 0.6)
	tw.parallel().tween_property(arte, "scale", Vector2(1.12, 1.12), 0.3).set_trans(Tween.TRANS_BACK)
	tw.tween_property(arte, "scale", Vector2.ONE, 0.25)
	_atualizar_sem_arte()


## Atualiza os textos sem trocar a arte (a troca acontece no meio da animação).
func _atualizar_sem_arte() -> void:
	var id := arte.especie_id
	_atualizar()
	arte.especie_id = id
