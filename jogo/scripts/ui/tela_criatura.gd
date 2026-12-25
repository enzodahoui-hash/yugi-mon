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
var estrela_cint: Label
var tipos_box: HBoxContainer
var selo_rar: SeloRaridade
var hp_barra: ProgressBar
var hp_lbl: Label
var btn_curar: Button
var medidas_box: HBoxContainer
var iv_caixa: VBoxContainer
var golpes_box: VBoxContainer
var recursos_lbl: Label
var linha_box: HBoxContainer
var btn_fortalecer: Button
var btn_evoluir: Button
var btn_doces: Button  # trocar Doces Universais por fragmentos
var tela_doces: TrocaDoce
var _uid_ouvido := ""
var evol_lbl: Label
var btn_companheiro: Button
var btn_montar: Button
var janela: JanelaSim  # testes
var btn_aprendizes: Button
var _tela_aprendizes: Control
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
	j.inventario.adicionar("doce_universal", 1)
	return j


# ================================================================ fundo

func _draw() -> void:
	var faixas := 20
	for i in faixas:
		var a := float(i) / faixas
		draw_rect(Rect2(0, size.y * a, size.x, size.y / faixas + 1), _cor.darkened(0.25).lerp(_cor2.darkened(0.7), a))
	# raios de luz girando atrás da criatura
	var c := Vector2(size.x / 2, 190)
	var alta := _atual().raridade in Dados.LENDARIAS  # lendária e mítica: raios na cor da raridade
	var raio := Color(SeloRaridade.cor(_atual().raridade), 0.16) if alta else Color(1, 1, 1, 0.045)
	for i in 12:
		var ang := _t * 0.12 + i * TAU / 12
		var p1 := c + Vector2(cos(ang - 0.08), sin(ang - 0.08)) * 900
		var p2 := c + Vector2(cos(ang + 0.08), sin(ang + 0.08)) * 900
		draw_colored_polygon(PackedVector2Array([c, p1, p2]), raio)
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
	estrela.tooltip_text = "Favoritar (aparece no filtro Favoritos das Criaturas)"
	estrela.pressed.connect(func():
		_atual().favorito = not _atual().favorito
		jogador.salvar()
		_atualizar())
	add_child(estrela)

	# só aparece em quem consegue levar o mago nas costas
	btn_montar = Tema.botao("", _montar_nela)
	btn_montar.position = Vector2(946, 26)
	btn_montar.size = Vector2(220, 48)
	btn_montar.add_theme_font_size_override("font_size", 17)
	add_child(btn_montar)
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
	estrela_cint = Tema.label("★", 30, Color("#d99a12"))  # Cintilante (dourada)
	estrela_cint.tooltip_text = "Místico Cintilante"
	estrela_cint.mouse_filter = Control.MOUSE_FILTER_PASS
	topo.add_child(estrela_cint)
	tipos_box = HBoxContainer.new()
	tipos_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tipos_box.add_theme_constant_override("separation", 6)
	topo.add_child(tipos_box)
	hp_barra = ProgressBar.new()
	hp_barra.custom_minimum_size = Vector2(0, 12)
	hp_barra.show_percentage = false
	hp_barra.add_theme_stylebox_override("background", Tema.caixa(Color("#e4e2ee"), 6, Color(0, 0, 0, 0), 0, 0))
	esq.add_child(hp_barra)
	var linha_hp := HBoxContainer.new()
	linha_hp.add_theme_constant_override("separation", 10)
	esq.add_child(linha_hp)
	hp_lbl = Tema.label("", 16, ESCURO)
	hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_hp.add_child(hp_lbl)
	# cura direto daqui com o item certo da bolsa (Poção, Super Poção ou Pena de Retorno)
	btn_curar = Tema.botao("", _curar)
	btn_curar.custom_minimum_size = Vector2(0, 34)
	btn_curar.add_theme_font_size_override("font_size", 14)
	linha_hp.add_child(btn_curar)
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
	recursos_lbl = Tema.label("", 14, ESCURO)
	recursos_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recursos_lbl.custom_minimum_size = Vector2(440, 0)
	dir.add_child(recursos_lbl)
	btn_fortalecer = Tema.botao("", _fortalecer, true)
	btn_fortalecer.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.92))
	btn_fortalecer.custom_minimum_size = Vector2(0, 50)
	dir.add_child(btn_fortalecer)
	linha_box = HBoxContainer.new()
	linha_box.add_theme_constant_override("separation", 4)
	dir.add_child(linha_box)
	btn_evoluir = Tema.botao("", _evoluir, true)
	btn_evoluir.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.92))
	btn_evoluir.custom_minimum_size = Vector2(0, 50)
	dir.add_child(btn_evoluir)
	evol_lbl = Tema.label("", 14, SUAVE)
	evol_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	evol_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evol_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var linha_ev := HBoxContainer.new()
	linha_ev.custom_minimum_size = Vector2(440, 0)
	linha_ev.add_theme_constant_override("separation", 8)
	linha_ev.add_child(evol_lbl)
	btn_doces = Tema.botao("", abrir_doces)
	btn_doces.custom_minimum_size = Vector2(0, 32)
	btn_doces.add_theme_font_size_override("font_size", 13)
	linha_ev.add_child(btn_doces)
	dir.add_child(linha_ev)
	btn_companheiro = Tema.botao("", func():
		jogador.companheiro_uid = _atual().uid
		msg_lbl.text = "%s agora caminha ao seu lado." % _atual().nome_exibido()
		_atualizar())
	# lado a lado: um embaixo do outro, a ficha passava do fim da tela
	var par := HBoxContainer.new()
	par.add_theme_constant_override("separation", 8)
	dir.add_child(par)
	btn_aprendizes = Tema.botao("", func():
		if Ginasios.torre_de(jogador, _atual().uid) != "":
			chamar_do_ginasio()
		else:
			abrir_aprendizes())
	for b in [btn_companheiro, btn_aprendizes]:
		b.custom_minimum_size = Vector2(216, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 14)
		par.add_child(b)
	stats_lbl = Tema.label("", 13, SUAVE)
	dir.add_child(stats_lbl)
	msg_lbl = Tema.label("", 16, Tema.BOM, true)
	msg_lbl.position = Vector2(330, 234)  # deixa livre o canto do selo de raridade
	msg_lbl.size = Vector2(620, 58)
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # aviso comprido quebra a linha em vez de sair da tela
	add_child(msg_lbl)
	# a raridade em destaque, presa na borda do cartão, logo acima do nome
	selo_rar = SeloRaridade.criar("comum", 18)
	selo_rar.position = Vector2(134, 270)
	add_child(selo_rar)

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

## Guardiã de ginásio: volta para casa com os Lumes das horas de guarda; sozinha, deixa a torre vaga.
func chamar_do_ginasio() -> void:
	var m := _atual()
	var id := Ginasios.torre_de(jogador, m.uid)
	janela = JanelaSim.pedir(self, "Chamar %s de volta?" % m.nome_exibido(), Ginasios.texto_chamar(jogador, id), "Chamar", func():
		var pago := Ginasios.recolher(jogador, id)
		msg_lbl.text = "%s voltou para casa. %s" % [m.nome_exibido(), pago]
		_atualizar())


## Tela dos aprendizes por cima do estábulo (H5).
func abrir_aprendizes() -> void:
	if _tela_aprendizes:
		return
	var t := TelaAprendizes.new()
	t.jogador = jogador
	t.modo_escolha = Aprendizes.vaga_pendente(jogador)
	add_child(t)
	_tela_aprendizes = t
	var voltar := Tema.botao("Voltar ao estábulo", func():
		t.queue_free()
		_tela_aprendizes = null
		_atualizar(), true)
	voltar.position = Vector2(1060, 610)
	t.add_child(voltar)


func _atual() -> Mistico:
	return jogador.estabulo[indice]


func _atualizar() -> void:
	var m := _atual()
	if m.uid != _uid_ouvido:  # cada criatura se apresenta com o próprio grito
		_uid_ouvido = m.uid
		Som.voz_de(m)
	_cor = Color(Dados.elementos[m.elementos[0]].cor)
	_cor2 = Color(Dados.elementos[m.elementos[-1]].cor)
	arte.de_mistico(m)
	pm_lbl.text = "PM %d" % m.pm()
	btn_montar.visible = Montarias.leva(m.especie_id)
	if btn_montar.visible:
		var nela := _montado_em(m)
		btn_montar.text = "Descer" if nela else "Montar  ·  ×%s" % str(Montarias.vel_mistico(m)).replace(".", ",")
		btn_montar.disabled = Montarias.motivo_mistico(jogador, m) != ""
		btn_montar.tooltip_text = Montarias.motivo_mistico(jogador, m) if btn_montar.disabled else "Ela leva você pelo mapa, no lugar do companheiro"
	estrela.text = "★" if m.favorito else "☆"
	estrela.add_theme_color_override("font_color", Tema.OURO if m.favorito else Color.WHITE)
	contador_lbl.text = "Estábulo  %d / %d" % [indice + 1, jogador.estabulo.size()]

	nome_lbl.text = m.nome_exibido() + m.marcas(false)
	estrela_cint.visible = m.cintilante
	selo_rar.mostrar(m.raridade)
	for c in tipos_box.get_children():
		c.queue_free()
	for e in m.elementos:
		tipos_box.add_child(Tema.etiqueta_elemento(e))
	if jogador.companheiro_uid == m.uid:
		tipos_box.add_child(Tema.label("✦ companheiro", 14, Color("#b07a12")))
	hp_barra.max_value = m.hp_max
	hp_barra.value = m.hp
	hp_barra.add_theme_stylebox_override("fill", Tema.caixa(Color("#4fcf8e") if m.hp > m.hp_max * 0.3 else Tema.RUIM, 6, Color(0, 0, 0, 0), 0, 0))
	hp_lbl.text = "HP %d / %d      Nível %d de %d      ATK %d   ·   DEF %d" % [m.hp, m.hp_max, m.nivel, Progressao.nivel_max_de(m.especie_id), m.atk, m.def]
	var cura := jogador.melhor_cura(m)
	btn_curar.disabled = cura == ""
	if cura != "":
		btn_curar.text = "✚ %s  ×%d" % [Dados.itens[cura].nome, jogador.inventario.quantidade(cura)]
	elif m.hp >= m.hp_max:
		btn_curar.text = "HP cheio"
	else:
		btn_curar.text = "Sem item de cura"

	for c in medidas_box.get_children():
		c.queue_free()
	for par in [["%.1f kg" % m.peso_kg, "peso"], ["%.2f m" % m.altura_m, "altura"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.add_child(Tema.label(par[0], 18, ESCURO))
		v.add_child(Tema.label(par[1], 12, SUAVE))
		medidas_box.add_child(v)

	for c in iv_caixa.get_children():
		c.queue_free()
	var pct := m.iv_porcento()
	var nota := "Perfeito!" if pct == 100 else ("Excelente" if pct >= 82 else ("Bom" if pct >= 67 else ("Razoável" if pct >= 51 else "Fraco")))
	iv_caixa.add_child(Tema.label("Avaliação de IV  ·  %d%%  ·  %s  ·  chega a %s de PM" % [pct, nota, Rotina.milhar(Avaliacao.pm_maximo(m))], 14, SUAVE))
	iv_caixa.tooltip_text = "No nível %d, na forma final: %s de PM (a perfeita chega a %s).\nNota de duelo: %d/100 na liga de 1.000 de PM, %d/100 na de 2.000.\nCompare todas em Criaturas ▸ Evolução." % [Avaliacao.nivel_max(m.especie_id),
		Rotina.milhar(Avaliacao.pm_maximo(m)), Rotina.milhar(Avaliacao.pm_perfeito(m.especie_id)), Avaliacao.nota_duelo(m, Runas.teto("crescente")), Avaliacao.nota_duelo(m, Runas.teto("plena"))]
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
		h.tooltip_text = String(gd.get("texto", ""))
		golpes_box.add_child(h)
	var novos := 0
	for gid in m.golpes_aprendidos():
		if not gid in m.golpes and m.golpe_novo(gid):
			novos += 1
	var bg := Tema.botao("Golpes ▸  %d aprendidos%s" % [m.golpes_aprendidos().size(), ("  ·  %d novo(s)!" % novos) if novos > 0 else ""], _abrir_golpes)
	bg.custom_minimum_size = Vector2(0, 34)
	bg.add_theme_font_size_override("font_size", 15)
	golpes_box.add_child(bg)

	var fk := Progressao.chave_fragmento(m.especie_id)
	var c := Progressao.custo_fortalecer(m)
	var base_nome: String = Dados.especies[Progressao.especie_base(m.especie_id)].nome
	# "tem / precisa" de cada recurso, para saber na hora o que falta
	var tem_po := jogador.inventario.quantidade("po_arcano")
	var tem_fr := jogador.inventario.quantidade(fk)
	var veterana: bool = m.nivel >= Progressao.nivel_veterano()  # do 40 em diante: só vitórias com ela
	var no_max: bool = m.nivel >= Progressao.nivel_max_de(m.especie_id)
	if veterana:
		recursos_lbl.text = "Fragmentos: %d" % tem_fr if no_max else "⚔ Pontos de batalha: %d / %d %s\nVencer com ela: grama 1, torre 3, raid 2 a 6, mítica 10." % [
			m.marcas_batalha, c.marcas, _ok(m.marcas_batalha >= int(c.marcas))]
	else:
		recursos_lbl.text = "Fortalecer:  ✧ Pó Arcano %d / %d %s       ◆ Fragmentos: %d" % [tem_po, c.po_arcano, _ok(tem_po >= c.po_arcano), tem_fr]
	recursos_lbl.tooltip_text = "Fragmentos de %s servem para evoluir." % base_nome + ("\nVale vencer com ela em campo: grama e duelo 1 (selvagem com menos da metade do nível dela não conta), mago na rua 2, torre 3, raid as estrelas + 1, mítica 10. Os pontos acumulam e cada nível pede mais que o anterior. Não gasta Pó, Aço nem Seiva." if veterana else "")
	recursos_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	var falta := maxi(0, int(c.marcas) - m.marcas_batalha)
	var espera: bool = not no_max and m.nivel >= Progressao.limite_do_mago(jogador.nivel)  # subiu tudo o que o mago deixa
	btn_fortalecer.disabled = no_max or espera or falta > 0 or tem_po < c.po_arcano
	if no_max:
		btn_fortalecer.text = "Nível máximo"
	elif espera:
		btn_fortalecer.text = "SOBE COM O MAGO NO NÍVEL %d" % (m.nivel + 1 - Progressao.limite_do_mago(0))
	elif falta > 0:
		btn_fortalecer.text = "FALTA%s  ⚔ %d PONTO%s DE BATALHA" % ["" if falta == 1 else "M", falta, "" if falta == 1 else "S"]
	elif veterana:
		btn_fortalecer.text = "SUBIR PARA O NÍVEL %d   (⚔ %d)" % [m.nivel + 1, c.marcas]
	elif tem_po < c.po_arcano:
		btn_fortalecer.text = "FORTALECER   faltam ✧ %d de Pó Arcano" % (c.po_arcano - tem_po)
	else:
		btn_fortalecer.text = "FORTALECER   (gasta ✧ %d)" % c.po_arcano

	_montar_linha(m)
	var ev := Progressao.checar_evolucao(m, jogador.inventario)
	if ev.para == "":
		btn_evoluir.text = "Forma final" if Progressao.especie_base(m.especie_id) != m.especie_id else "Esta espécie não evolui"
		btn_evoluir.disabled = true
		evol_lbl.text = ""
	else:
		btn_evoluir.text = "EVOLUIR  →  %s" % Dados.especies[ev.para].nome
		btn_evoluir.disabled = not ev.pode
		evol_lbl.text = ("Pronto para evoluir!  " if ev.pode else "") + _requisitos_evolucao(m)
	var doces := jogador.inventario.quantidade("doce_universal")
	btn_doces.visible = doces > 0 and Progressao.fragmentos_faltando(m, jogador.inventario) > 0
	btn_doces.text = "Trocar Doces por ◆ (%d)" % doces
	btn_companheiro.text = ("✦ Anda com você: ◆ em %d casas" % Companheiro.passos_faltando(jogador, m)) if jogador.companheiro_uid == m.uid else "Levar como companheiro"
	btn_companheiro.tooltip_text = "Quem anda com você acha 1 fragmento da própria família a cada %d casas do mapa. Só um de cada vez, e não conta na Vigília." % Companheiro.passos_por_fragmento(m)
	btn_companheiro.disabled = jogador.companheiro_uid == m.uid
	var com := Aprendizes.com_quem(jogador, m.uid)
	btn_aprendizes.text = ("Aprendizes ▸ (com %s)" % Aprendizes.nome(Aprendizes.buscar(jogador, com))) if com != "" \
		else ("Aprendizes ▸" if not jogador.aprendizes.is_empty() or Aprendizes.vaga_pendente(jogador) else "Aprendizes ▸ (nível %d)" % int(Aprendizes.dados().niveis_vaga[0]))
	if Ginasios.torre_de(jogador, m.uid) != "":
		btn_aprendizes.text = "Chamar do ginásio"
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
	var maximo := float(Progressao.nivel_max_de(m.especie_id))
	var t := clampf(float(m.nivel) / maximo, 0.0, 1.0)
	var ang := PI + PI * t
	arco.draw_arc(centro, raio, PI, ang, 64, Color.WHITE, 5.0, true)
	var ponta := centro + Vector2(cos(ang), sin(ang)) * raio
	arco.draw_circle(ponta, 10.0 + sin(_t * 4.0) * 1.5, Color(1, 1, 1, 0.35))
	arco.draw_circle(ponta, 7.0, Color.WHITE)


# ================================================================ ações

# ================================================================ tela Golpes

var _golpes_tela: Control
var _slot_escolhido := 0


## Tela "Golpes": os 2 equipados, os aprendidos, os bloqueados (com o nível) e os Pergaminhos.
## Trocar por um golpe novo é grátis; por um antigo gasta 1 Cristal de Reaprendizado.
func _abrir_golpes() -> void:
	if _golpes_tela and is_instance_valid(_golpes_tela):
		_golpes_tela.queue_free()
	var m := _atual()
	var cristais := jogador.inventario.quantidade("cristal_reaprender")
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	_golpes_tela = raiz
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.02, 0.08, 0.85)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(veu)
	var p := PanelContainer.new()
	p.position = Vector2(80, 28)
	p.size = Vector2(1120, 664)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 18))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	# topo
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	v.add_child(topo)
	var titulo := Tema.label("Golpes de %s  ·  Nv %d" % [m.nome_exibido(), m.nivel], 26, Tema.OURO, true)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	topo.add_child(Tema.icone_item("cristal_reaprender", 30))
	topo.add_child(Tema.label("Cristais de Reaprendizado: %d" % cristais, 16, Color("#9fe3ff")))
	var fechar := Tema.botao("Fechar", func():
		m.golpes_vistos_nivel = m.nivel  # o que era novo deixa de ser
		raiz.queue_free()
		_atualizar())
	topo.add_child(fechar)

	# 1) equipados: escolhe qual sai
	v.add_child(_titulo_secao("1  EQUIPADOS", "clique para escolher qual golpe vai sair"))
	var eq := HBoxContainer.new()
	eq.add_theme_constant_override("separation", 12)
	v.add_child(eq)
	for i in 2:
		var gid: String = m.golpes[i] if i < m.golpes.size() else ""
		var sel := i == _slot_escolhido
		var c := _cartao_golpe(gid, Vector2(536, 86), "SAI ESTE" if sel else "Golpe %d" % (i + 1),
			Tema.OURO if sel else Tema.BORDA, sel, func():
				_slot_escolhido = i
				_abrir_golpes())
		eq.add_child(c)

	# 2) disponíveis: clique para colocar no lugar
	var saindo: String = m.golpes[_slot_escolhido] if _slot_escolhido < m.golpes.size() else ""
	var disp: Array = []
	for gid in m.golpes_aprendidos():
		if not gid in m.golpes:
			disp.append(gid)
	disp.sort_custom(func(a, b): return m.golpe_novo(a) and not m.golpe_novo(b))
	v.add_child(_titulo_secao("2  DISPONÍVEIS  (%d)" % disp.size(),
		("clique para colocar no lugar de %s  ·  NOVO = grátis, já usado = 1 Cristal" % Dados.golpes[saindo].nome) if saindo != "" else "clique para equipar"))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, 300)
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	rol.add_child(col)
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	col.add_child(grade)
	for gid in disp:
		var novo := m.golpe_novo(gid)
		var selo := "NOVO · GRÁTIS" if novo else ("1 Cristal" if cristais > 0 else "sem Cristal")
		var cor_selo: Color = Tema.OURO if novo else (Color("#9fe3ff") if cristais > 0 else Tema.RUIM)
		grade.add_child(_cartao_golpe(gid, Vector2(354, 86), selo, cor_selo, novo, _equipar.bind(gid)))
	if disp.is_empty():
		col.add_child(Tema.label("Nenhum outro golpe aprendido ainda. Suba de nível ou use um pergaminho.", 14, Tema.TEXTO_SUAVE))
	# 3) próximos: o que vem com o nível (só informação)
	var bloq: Array = m.golpes_bloqueados()
	if not bloq.is_empty():
		col.add_child(_titulo_secao("3  PRÓXIMOS", "aprende sozinho ao chegar no nível"))
		var fluxo := HFlowContainer.new()
		fluxo.add_theme_constant_override("h_separation", 6)
		fluxo.add_theme_constant_override("v_separation", 6)
		col.add_child(fluxo)
		for par in bloq:
			var g: Dictionary = Dados.golpes[String(par[1])]
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL_2, 0.7), 8, Color(Tema.BORDA, 0.6), 1, 6))
			chip.tooltip_text = String(g.get("texto", ""))
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 6)
			chip.add_child(h)
			h.add_child(Tema.label("Nv %d" % int(par[0]), 13, Tema.OURO, true))
			h.add_child(Tema.label(String(g.nome), 13, Tema.TEXTO))
			h.add_child(Tema.label(_forca(g), 12, Tema.TEXTO_SUAVE))
			fluxo.add_child(chip)

	# pergaminhos que servem para este Místico
	var perg := HFlowContainer.new()  # só os que servem: com a Mochila cheia a fila saía da tela
	perg.add_theme_constant_override("h_separation", 8)
	perg.add_theme_constant_override("v_separation", 4)
	perg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rol_perg := ScrollContainer.new()
	rol_perg.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol_perg)
	rol_perg.add_child(perg)
	perg.add_child(Tema.icone_item("pergaminho", 28))
	perg.add_child(Tema.label("Pergaminhos:", 15, Tema.OURO))
	var servem: Array = []
	var outros := 0
	for it in jogador.inventario.itens.keys():
		if not Dados.itens.get(it, {}).has("golpe") or jogador.inventario.quantidade(it) <= 0:
			continue
		var gid := String(Dados.itens[it].golpe)
		if m.aceita_golpe(gid) and not gid in m.golpes_aprendidos():
			servem.append([it, gid])
		else:
			outros += 1
	rol_perg.custom_minimum_size = Vector2(0, 38 if servem.size() < 4 else 80)
	servem.sort_custom(func(a, b): return int(Dados.golpes[a[1]].get("poder", 0)) > int(Dados.golpes[b[1]].get("poder", 0)))
	for par in servem:
		var b := Tema.botao("Ensinar %s" % Dados.golpes[par[1]].nome, _ensinar.bind(par[0], par[1]))
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 13)
		perg.add_child(b)
	if servem.is_empty():
		perg.add_child(Tema.label(("nenhum dos seus %d serve para esta criatura." % outros) if outros > 0 else "nenhum. A biblioteca da escola de cada reino vende.", 14, Tema.TEXTO_SUAVE))
	elif outros > 0:
		perg.add_child(Tema.label("outros %d não servem para esta criatura" % outros, 14, Tema.TEXTO_SUAVE))


func _titulo_secao(t: String, sub: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Tema.label(t, 16, Tema.OURO, true))
	h.add_child(Tema.label(sub, 13, Tema.TEXTO_SUAVE))
	return h


## "poder 42" para golpes de dano; "efeito" para os de status (poder 0).
func _forca(g: Dictionary) -> String:
	return "poder %d" % int(g.poder) if int(g.get("poder", 0)) > 0 else "efeito"


## Cartão de golpe: ícone do tipo, nome, elemento · tipo · poder, descrição e um selo no canto.
func _cartao_golpe(gid: String, tam: Vector2, selo: String, cor_selo: Color, destaque: bool, acao: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tam
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(acao)
	var cor := Tema.cor_elemento(String(Dados.golpes[gid].elemento)) if gid != "" else Tema.BORDA
	var fundo := cor.darkened(0.62)
	b.add_theme_stylebox_override("normal", Tema.caixa(fundo, 12, cor_selo if destaque else cor.darkened(0.25), 3 if destaque else 2, 8))
	b.add_theme_stylebox_override("hover", Tema.caixa(fundo.lightened(0.1), 12, Tema.OURO, 3, 8))
	b.add_theme_stylebox_override("pressed", Tema.caixa(fundo.darkened(0.2), 12, Tema.OURO, 3, 8))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12
	h.offset_right = -10
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	if gid == "":
		var l := Tema.label("Vazio", 16, Tema.TEXTO_SUAVE)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(l)
	else:
		var g: Dictionary = Dados.golpes[gid]
		b.tooltip_text = String(g.get("texto", ""))
		var ic := TextureRect.new()
		ic.texture = EfeitosBatalha.macia("tipo_" + String(g.get("tipo", "projetil")))
		ic.custom_minimum_size = Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var tx := VBoxContainer.new()
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.alignment = BoxContainer.ALIGNMENT_CENTER
		tx.add_theme_constant_override("separation", 0)
		tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tx)
		var nome := Tema.label(String(g.nome), 16, Tema.TEXTO, true)
		var partes: Array = [Dados.nome_elemento(g.elemento), String(Dados.tipos_golpe.get(String(g.get("tipo", "projetil")), "")), _forca(g)]
		var info := Tema.label(" · ".join(partes.filter(func(x): return x != "")), 13, cor.lightened(0.45))
		var desc := Tema.label(String(g.get("texto", "")), 12, Tema.TEXTO_SUAVE)
		desc.clip_text = true
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc.custom_minimum_size = Vector2(tam.x - 80, 0)
		for l in [nome, info, desc]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tx.add_child(l)
	# selo no canto superior direito
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Tema.caixa(cor_selo, 7, Color(0, 0, 0, 0), 0, 3))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Tema.label(selo, 11, Color("#16122a"))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(t)
	b.add_child(chip)
	chip.position = Vector2(tam.x - 14 - selo.length() * 7.4, 6)
	return b


func _txt_golpe(gid: String) -> String:
	var g: Dictionary = Dados.golpes[gid]
	return "%s\n%s · %s · poder %d" % [g.nome, Dados.nome_elemento(g.elemento), Dados.tipos_golpe.get(String(g.get("tipo", "projetil")), ""), int(g.poder)]


func _equipar(gid: String) -> void:
	var m := _atual()
	var saiu := String(m.golpes[_slot_escolhido]) if _slot_escolhido < m.golpes.size() else ""
	var erro := jogador.equipar_golpe(m, _slot_escolhido, gid)
	if erro != "":
		msg_lbl.text = erro
		return
	msg_lbl.text = "%s agora usa %s%s." % [m.nome_exibido(), Dados.golpes[gid].nome, (" no lugar de %s" % Dados.golpes[saiu].nome) if saiu != "" else ""]
	_abrir_golpes()


func _ensinar(item: String, gid: String) -> void:
	var m := _atual()
	if m.ensinar(gid) and jogador.inventario.remover(item):
		msg_lbl.text = "%s aprendeu %s! (equipar é grátis)" % [m.nome_exibido(), Dados.golpes[gid].nome]
	_abrir_golpes()


func _ok(v: bool) -> String:
	return "✔" if v else "✘"


## Requisitos da evolução com "tem / precisa" de cada um.
func _requisitos_evolucao(m: Mistico) -> String:
	var ev: Dictionary = Dados.especies[m.especie_id].evolucao
	var inv := jogador.inventario
	var partes: Array = []
	if ev.has("nivel"):
		partes.append("Nível %d / %d %s" % [m.nivel, int(ev.nivel), _ok(m.nivel >= int(ev.nivel))])
	if ev.has("fragmentos"):
		var f := inv.quantidade(Progressao.chave_fragmento(m.especie_id))
		partes.append("Fragmentos %d / %d %s" % [f, int(ev.fragmentos), _ok(f >= int(ev.fragmentos))])
	return "   ·   ".join(partes)


func _montado_em(m: Mistico) -> bool:
	return bool(Montarias.estado(jogador).montado) and Montarias.escolhida(jogador) == m


func _montar_nela() -> void:
	var m := _atual()
	if _montado_em(m):
		Montarias.estado(jogador).montado = false
		msg_lbl.text = "Você desceu de %s." % m.nome_exibido()
	else:
		var r := Montarias.montar_mistico(jogador, m)
		msg_lbl.text = r if r != "" else "%s vai levar você pelo mapa! Tecla Shift monta e desce." % m.nome_exibido()
	jogador.salvar()
	_atualizar()


func _curar() -> void:
	var m := _atual()
	var id := jogador.melhor_cura(m)
	var antes := m.hp
	var erro := jogador.usar_cura(id, m)
	if erro != "":
		msg_lbl.text = erro
		return
	msg_lbl.text = "%s: %s recuperou %d HP." % [Dados.itens[id].nome, m.nome_exibido(), m.hp - antes]
	_atualizar()


func _fortalecer() -> void:
	if Progressao.fortalecer(_atual(), jogador.inventario, Progressao.limite_do_mago(jogador.nivel)):
		Som.efeito("nivel", 0.0, 1.0 + 0.004 * _atual().nivel)
		msg_lbl.text = "%s ficou mais forte! Nível %d." % [_atual().nome_exibido(), _atual().nivel]
		var tw := create_tween()
		tw.tween_property(arte, "scale", Vector2(1.08, 1.08), 0.1)
		tw.tween_property(arte, "scale", Vector2.ONE, 0.18)
	_atualizar()


## Doces Universais viram fragmentos desta espécie, na quantidade que o jogador escolher.
func abrir_doces() -> void:
	var m := _atual()
	var t := TrocaDoce.new()
	t.jogador = jogador
	t.especie_id = m.especie_id
	t.pede = int(Dados.especies[m.especie_id].get("evolucao", {}).get("fragmentos", 0))
	t.trocou.connect(func(g):
		msg_lbl.text = "+%d fragmentos de %s!" % [g, Dados.especies[Progressao.especie_base(m.especie_id)].nome]
		_atualizar())
	add_child(t)
	tela_doces = t


## O Esc do mundo fecha primeiro a janela dos doces, depois a ficha.
func fechar_aba() -> bool:
	if not is_instance_valid(tela_doces) or tela_doces.is_queued_for_deletion():
		return false
	tela_doces.fechar()
	return true


func _evoluir() -> void:
	var antes := _atual().nome
	var id_antes := _atual().especie_id
	if not Progressao.evoluir(_atual(), jogador.inventario):
		return
	msg_lbl.text = "%s evoluiu para %s!" % [antes, _atual().nome]
	Som.efeito("evolucao")
	var xp_txt := Colecao.ao_evoluir(jogador, _atual().especie_id)  # K6
	msg_lbl.text += "  " + "  ".join(xp_txt)
	# J2: a forma antiga gira, vira silhueta de luz e cresce; no pico a nova aparece
	arte.especie_id = id_antes
	var tempos: Array = AnimAcao.evoluir(arte)
	var tw := create_tween()
	tw.tween_interval(float(tempos[0]) - 0.25)
	tw.tween_property(brilho, "color:a", 1.0, 0.25)
	tw.tween_callback(func():
		_atualizar()
		Som.jingle("evolucao_jingle")
		Som.voz_de(_atual(), 2.0))
	tw.tween_property(brilho, "color:a", 0.0, 0.6)
	_atualizar_sem_arte()


## Atualiza os textos sem trocar a arte (a troca acontece no meio da animação).
func _atualizar_sem_arte() -> void:
	var id := arte.especie_id
	_atualizar()
	arte.especie_id = id
