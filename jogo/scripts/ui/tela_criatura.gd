extends Control
## Ficha do Místico (GDD 12.2; refeita em 27/12, pedido do dono: "mais clara e bem trabalhada", no PC e no celular).
## À esquerda o palco: a criatura grande no cenário do elemento, PM, raridade, nome e as marcas que a fazem rara.
## À direita a ficha clara em quatro abas (Crescer, Atributos, Golpes e Mais), com letra e botões de tocar com o dedo.
## Setas do teclado, os botões ou arrastar o dedo no palco trocam de criatura.

const ESCURO := Color("#2c2745")
const SUAVE := Color("#6b6588")
const CLARO := Color("#f1eff8")
const LINHA := Color("#dcd8ea")
const PALCO := 524.0
const ABAS := [["crescer", "Crescer"], ["atributos", "Atributos"], ["golpes", "Golpes"], ["mais", "Mais"]]

static var aba := "crescer"  # fica a mesma ao passar de uma criatura para outra

var jogador: Jogador
var indice := 0
var _t := 0.0
var _cor := Color.WHITE
var _cor2 := Color.WHITE
var _cenario: Texture2D
var _arraste := 0.0
var arte: ArteCriatura
var brilho: ColorRect
var pm_lbl: Label
var estrela: Button
var contador_lbl: Label
var nome_lbl: Label
var tipos_box: HBoxContainer
var marcas_box: VBoxContainer
var selo_rar: SeloRaridade
var hp_barra: ProgressBar
var hp_lbl: Label
var btn_curar: Button
var nivel_lbl: Label
var recursos_lbl: Label
var btn_fortalecer: Button
var btn_evoluir: Button
var btn_doces: Button  # trocar Doces Universais por fragmentos
var tela_doces: TrocaDoce
var _uid_ouvido := ""
var btn_companheiro: Button
var btn_montar: Button
var janela: JanelaSim  # testes
var btn_aprendizes: Button
var _tela_aprendizes: Control
var msg_lbl: Label
var _painel: Panel
var _botoes_aba := {}
var _paginas := {}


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


# ================================================================ palco

func _draw() -> void:
	var m := _atual()
	if _cenario:
		draw_texture_rect(_cenario, Rect2(Vector2.ZERO, Vector2(1280, 720)), false, Color(0.62, 0.62, 0.68))
	draw_rect(Rect2(0, 0, 1280, 720), Color(_cor2.darkened(0.55), 0.35 if _cenario else 1.0))
	# raios atrás dela: brancos, na cor da raridade, dourados (cintilante) ou em arco-íris (prismática)
	var c := Vector2(PALCO / 2.0, 320)
	var forte := m.cintilante or m.raridade in Dados.LENDARIAS
	for i in 14:
		var ang := _t * 0.1 + i * TAU / 14
		var raio := Color(1, 1, 1, 0.07)
		if m.prismatica():
			raio = Color(Color.from_hsv(fposmod(i / 14.0 + _t * 0.05, 1.0), 0.65, 1.0), 0.26)
		elif m.cintilante:
			raio = Color(1.0, 0.82, 0.3, 0.2)
		elif forte:
			raio = Color(SeloRaridade.cor(m.raridade), 0.2)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(ang - 0.1) * 560, c + Vector2.from_angle(ang + 0.1) * 560]), raio)
	for i in 5:  # halo macio
		draw_circle(c, 230.0 - i * 38.0, Color(_cor.lightened(0.5), 0.055 if forte else 0.04))
	# faixas escuras em cima e embaixo, para o PM e o nome lerem bem em qualquer cenário
	for i in 14:
		draw_rect(Rect2(0, i * 10, PALCO + 40, 10), Color(0.05, 0.03, 0.12, 0.62 * (1.0 - i / 14.0)))
		draw_rect(Rect2(0, 720 - (i + 1) * 18, 1280, 18), Color(0.05, 0.03, 0.12, 0.85 * (1.0 - i / 14.0)))
	for i in 18:  # poeira do elemento
		var fase := fposmod(_t * 0.07 + i * 0.173, 1.0)
		draw_circle(Vector2(fposmod(i * 131.7 + sin(_t * 0.8 + i) * 18.0, PALCO), 640.0 * (1.0 - fase)), 2.0 + i % 3, Color(_cor.lightened(0.55), 0.55 * (1.0 - fase)))


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_arraste = ev.position.x if ev.position.x < PALCO else -1.0
		elif _arraste >= 0.0 and absf(ev.position.x - _arraste) > 70.0:
			_passar(1 if ev.position.x < _arraste else -1)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.is_pressed() or ev.is_echo() or _golpes_tela and is_instance_valid(_golpes_tela) or _tela_aprendizes or is_instance_valid(tela_doces):
		return
	if ev.keycode in [KEY_LEFT, KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		_passar(1 if ev.keycode == KEY_RIGHT else -1)


func _passar(passo: int) -> void:
	indice = posmod(indice + passo, jogador.estabulo.size())
	msg_lbl.text = ""
	_atualizar()
	arte.modulate.a = 0.0
	arte.position.x = ARTE.position.x + passo * 50
	var tw := create_tween().set_parallel()
	tw.tween_property(arte, "modulate:a", 1.0, 0.25)
	tw.tween_property(arte, "position:x", ARTE.position.x, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ================================================================ montagem

const ARTE := Rect2(62, 134, 400, 352)


func _montar() -> void:
	brilho = ColorRect.new()
	brilho.color = Color(1, 1, 1, 0)
	brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE

	arte = ArteCriatura.new()
	arte.position = ARTE.position
	arte.size = ARTE.size
	arte.pivot_offset = ARTE.size / 2.0
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arte)

	selo_rar = SeloRaridade.criar("comum", 19)
	selo_rar.position = Vector2(20, 18)
	add_child(selo_rar)
	pm_lbl = PecasGinasio.texto(self, "", 50, Color.WHITE, Rect2(0, 60, PALCO, 62), 1, true)
	contador_lbl = PecasGinasio.texto(self, "", 17, Color("#e6e1f7"), Rect2(270, 24, 160, 26), 2, true)

	estrela = _redondo("☆", Vector2(446, 12), 60, 32, func():
		_atual().favorito = not _atual().favorito
		jogador.salvar()
		_atualizar())
	estrela.tooltip_text = "Favoritar (aparece no filtro Favoritos das Criaturas)"
	_redondo("◀", Vector2(12, 286), 68, 26, _passar.bind(-1)).tooltip_text = "Criatura anterior"
	_redondo("▶", Vector2(444, 286), 68, 26, _passar.bind(1)).tooltip_text = "Próxima criatura"

	nome_lbl = PecasGinasio.texto(self, "", 36, Color.WHITE, Rect2(10, 484, PALCO - 20, 50), 1, true)
	nome_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	tipos_box = HBoxContainer.new()
	tipos_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tipos_box.add_theme_constant_override("separation", 8)
	tipos_box.position = Vector2(10, 536)
	tipos_box.size = Vector2(PALCO - 20, 34)
	tipos_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tipos_box)
	marcas_box = VBoxContainer.new()
	marcas_box.position = Vector2(10, 582)
	marcas_box.size = Vector2(PALCO - 20, 120)
	marcas_box.add_theme_constant_override("separation", 6)
	marcas_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marcas_box)

	# a ficha
	_painel = PecasGinasio.painel(self, Rect2(PALCO + 8, 12, 736, 642), CLARO, Color.WHITE, 2, 24)
	_painel.mouse_filter = Control.MOUSE_FILTER_STOP
	hp_lbl = PecasGinasio.texto(_painel, "", 21, ESCURO, Rect2(26, 12, 440, 30))
	hp_barra = ProgressBar.new()
	hp_barra.position = Vector2(26, 45)
	hp_barra.custom_minimum_size = Vector2(440, 16)
	hp_barra.show_percentage = false
	hp_barra.add_theme_stylebox_override("background", Tema.caixa(LINHA, 8, Color(0, 0, 0, 0), 0, 0))
	_painel.add_child(hp_barra)
	hp_barra.set_deferred("size", Vector2(440, 16))
	# cura direto daqui com o item certo da bolsa (Poção, Super Poção ou Pena de Retorno)
	btn_curar = _botao(_painel, "", Rect2(486, 12, 226, 52), _curar, false, 17)
	for i in ABAS.size():
		var id: String = ABAS[i][0]
		_botoes_aba[id] = _botao(_painel, ABAS[i][1], Rect2(24 + i * 173, 78, 167, 54), func():
			aba = id
			_atualizar(), false, 19)
		var pg := Control.new()
		pg.position = Vector2(24, 146)
		pg.size = Vector2(688, 484)
		pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_painel.add_child(pg)
		_paginas[id] = pg

	msg_lbl = PecasGinasio.texto(self, "", 16, Color("#b9ffd6"), Rect2(PALCO + 16, 656, 380, 62), 0, true)
	msg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(brilho)


func _redondo(t: String, pos: Vector2, lado: float, tam: int, acao: Callable) -> Button:
	var b := PecasGinasio.botao(self, t, Rect2(pos, Vector2(lado, lado)), acao, false, tam)
	for e in [["normal", 0.42], ["hover", 0.62], ["pressed", 0.78]]:
		b.add_theme_stylebox_override(e[0], Tema.caixa(Color(0.05, 0.03, 0.12, float(e[1])), int(lado / 2.0), Color(1, 1, 1, 0.35), 2, 0))
	return b


## Botão da ficha clara. Destaque = a ação principal; apagado continua legível (cinza com letra escura).
func _botao(pai: Control, t: String, r: Rect2, acao: Callable, destaque := false, tam := 20) -> Button:
	var b := PecasGinasio.botao(pai, t, r, acao, destaque, tam)
	var cor := Color("#6a3bd1") if destaque else Color.WHITE
	var letra := Color.WHITE if destaque else ESCURO
	for e in [["normal", cor], ["hover", cor.lightened(0.12) if destaque else Color("#ece7fb")], ["pressed", cor.darkened(0.12)]]:
		b.add_theme_stylebox_override(e[0], Tema.caixa(e[1], 14, Color("#4c259f") if destaque else Color("#b9b0d6"), 2, 4))
	b.add_theme_stylebox_override("disabled", Tema.caixa(Color("#e2dfec"), 14, Color("#cbc6da"), 2, 4))
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(e, letra)
	b.add_theme_color_override("font_disabled_color", Color("#5d5775"))
	return b


func _cartao(pai: Control, r: Rect2) -> Panel:
	return PecasGinasio.painel(pai, r, Color.WHITE, LINHA, 2, 18)


## Barra de progresso clara com o texto ao lado: "tem / precisa".
func _barra(pai: Control, r: Rect2, fracao: float, cor: Color) -> void:
	PecasGinasio.painel(pai, r, LINHA, Color(0, 0, 0, 0), 0, int(r.size.y / 2.0))
	if fracao > 0.0:
		PecasGinasio.painel(pai, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * minf(1.0, fracao)), r.size.y)), cor, Color(0, 0, 0, 0), 0, int(r.size.y / 2.0))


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
	if m.uid != _uid_ouvido and _uid_ouvido != "":
		msg_lbl.text = ""  # o recado era da outra
	if m.uid != _uid_ouvido:  # cada criatura se apresenta com o próprio grito
		_uid_ouvido = m.uid
		Som.voz_de(m)
	_cor = Color(Dados.elementos[m.elementos[0]].cor)
	_cor2 = Color(Dados.elementos[m.elementos[-1]].cor)
	_cenario = null
	for e in m.elementos:
		if _cenario == null and ResourceLoader.exists("res://arte/batalha/%s.png" % e):
			_cenario = load("res://arte/batalha/%s.png" % e)
	if _cenario == null:
		_cenario = load("res://arte/batalha/inicial.png")
	arte.de_mistico(m)
	pm_lbl.text = "PM %s" % Rotina.milhar(m.pm())
	estrela.text = "★" if m.favorito else "☆"
	estrela.add_theme_color_override("font_color", Tema.OURO if m.favorito else Color.WHITE)
	contador_lbl.text = "%d de %d" % [indice + 1, jogador.estabulo.size()]
	nome_lbl.text = m.nome_exibido() + m.marcas(false)
	nome_lbl.add_theme_font_size_override("font_size", 36 if nome_lbl.text.length() <= 18 else 28)
	selo_rar.mostrar(m.raridade)
	_limpar(tipos_box)
	for e in m.elementos:
		var et := Tema.etiqueta_elemento(e)
		(et.get_child(0) as Label).add_theme_font_size_override("font_size", 18)
		tipos_box.add_child(et)
	tipos_box.add_child(_chip("IV %d%%" % m.iv_porcento(), Color("#ffb347") if m.iv_porcento() >= 82 else Color("#e6e1f7"), 18))
	if jogador.companheiro_uid == m.uid:
		tipos_box.add_child(_chip("✦ Companheira", Tema.OURO, 18))
	_montar_marcas(m)

	hp_barra.max_value = m.hp_max
	hp_barra.value = m.hp
	hp_barra.add_theme_stylebox_override("fill", Tema.caixa(Color("#2fa86a") if m.hp > m.hp_max * 0.3 else Color("#d5443f"), 8, Color(0, 0, 0, 0), 0, 0))
	hp_lbl.text = "Vida %d / %d" % [m.hp, m.hp_max] if not m.caido() else "Caída: precisa de poção"
	var cura := jogador.melhor_cura(m)
	btn_curar.disabled = cura == ""
	btn_curar.text = "✚ %s ×%d" % [Dados.itens[cura].nome, jogador.inventario.quantidade(cura)] if cura != "" else ("Vida cheia" if m.hp >= m.hp_max else "Sem item de cura")

	for id in _paginas:
		_limpar(_paginas[id])
		_paginas[id].visible = id == aba
		var b: Button = _botoes_aba[id]
		var acesa: bool = id == aba
		b.add_theme_stylebox_override("normal", Tema.caixa(ESCURO if acesa else Color("#e2ddf0"), 14, ESCURO if acesa else Color("#c9c2de"), 2, 4))
		b.add_theme_stylebox_override("hover", Tema.caixa(ESCURO if acesa else Color("#d3cbe9"), 14, ESCURO, 2, 4))
		for e in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(e, Color.WHITE if acesa else ESCURO)
	_pagina_crescer(m, _paginas.crescer)
	_pagina_atributos(m, _paginas.atributos)
	_pagina_golpes(m, _paginas.golpes)
	_pagina_mais(m, _paginas.mais)
	_botoes_aba.crescer.text = "Crescer ●" if not btn_fortalecer.disabled or not btn_evoluir.disabled else "Crescer"
	queue_redraw()


func _limpar(no: Node) -> void:
	for c in no.get_children():
		no.remove_child(c)
		c.queue_free()


func _chip(t: String, cor: Color, tam := 17) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", Tema.caixa(cor, 16, Color.WHITE, 1, 3))
	p.add_child(Tema.label(t, tam, Color("#16122a")))
	return p


## O que faz esta criatura ser rara, com a chance de verdade. Duas marcas viram faixa de Extraordinária.
func _montar_marcas(m: Mistico) -> void:
	_limpar(marcas_box)
	var l := Extraordinaria.marcas(m)
	if l.is_empty() or l.size() == 1 and l[0].id == "raridade":  # a raridade já está no canto
		return
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	for x in l:
		var ch := _chip(("★ " if x.id in ["cintilante", "prismatica"] else "") + String(x.nome), Color(String(x.cor)), 17 if l.size() < 4 else 14)
		if int(x.em) > 0:
			ch.tooltip_text = "Nasce assim: %s" % Extraordinaria.texto_um_em(int(x.em))
		h.add_child(ch)
	marcas_box.add_child(h)
	var nome := Extraordinaria.nome(m)
	var n := Extraordinaria.um_em(m)
	var t := ("%s · " % nome.to_upper() if nome != "" else "") + ("%s nasce assim" % Extraordinaria.texto_um_em(n) if n > 1 else "")
	var f := Tema.label(t.trim_suffix(" · "), 20 if nome != "" else 17, Color("#ff9df2") if nome == "Única" else (Tema.OURO if nome != "" else Color("#e6e1f7")), true)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marcas_box.add_child(f)


## PM que ela terá no próximo nível.
func _pm_proximo(m: Mistico) -> int:
	var d := Mistico.from_dict(m.to_dict())
	d.nivel += 1
	d.recalcular()
	return d.pm()


func _pagina_crescer(m: Mistico, pg: Control) -> void:
	var fk := Progressao.chave_fragmento(m.especie_id)
	var c := Progressao.custo_fortalecer(m)
	var tem_po := jogador.inventario.quantidade("po_arcano")
	var tem_fr := jogador.inventario.quantidade(fk)
	var maximo := Progressao.nivel_max_de(m.especie_id)
	var veterana: bool = m.nivel >= Progressao.nivel_veterano()  # do 40 em diante: só vitórias com ela
	var no_max: bool = m.nivel >= maximo
	var falta := maxi(0, int(c.marcas) - m.marcas_batalha)
	var espera: bool = not no_max and m.nivel >= Progressao.limite_do_mago(jogador.nivel)  # subiu tudo o que o mago deixa
	# 1) nível
	var a := _cartao(pg, Rect2(0, 0, 688, 208))
	nivel_lbl = PecasGinasio.texto(a, "Nível %d de %d" % [m.nivel, maximo], 26, ESCURO, Rect2(22, 10, 330, 36))
	if not no_max:
		PecasGinasio.texto(a, "PM %s  ▸  %s" % [Rotina.milhar(m.pm()), Rotina.milhar(_pm_proximo(m))], 20, Color("#1f8a55"), Rect2(352, 14, 314, 32), 2)
	_barra(a, Rect2(22, 50, 644, 12), m.nivel / float(maximo), _cor.darkened(0.15))
	var tem := 0
	var pede := 0
	if not no_max:
		tem = m.marcas_batalha if veterana else tem_po
		pede = int(c.marcas) if veterana else int(c.po_arcano)
	var ic := Tema.icone_item("po_arcano", 44) if not veterana else null
	if ic and not no_max:
		ic.position = Vector2(20, 76)
		ic.set_meta("ficha_item", "po_arcano")
		a.add_child(ic)
	recursos_lbl = PecasGinasio.texto(a, "Ela já está no nível mais alto que alcança." if no_max else ("⚔ Pontos de batalha: %s / %s" if veterana else "Pó Arcano: %s / %s") % [Rotina.milhar(tem), Rotina.milhar(pede)],
		19, ESCURO, Rect2(74 if ic and not no_max else 22, 72, 590, 26))
	if veterana and not no_max:
		PecasGinasio.texto(a, "Vença com ela: grama 1, torre 3, raid 2 a 6, mítica 10.", 16, SUAVE, Rect2(22, 98, 640, 24))
	elif not no_max:
		_barra(a, Rect2(74, 102, 592, 14), tem / maxf(1.0, pede), Color("#2fa86a") if tem >= pede else Color("#d9822b"))
	recursos_lbl.tooltip_text = "Vale vencer com ela em campo: grama e duelo 1 (selvagem com menos da metade do nível dela não conta), mago na rua 2, torre 3, raid as estrelas + 1, mítica 10. Os pontos acumulam e cada nível pede mais que o anterior. Não gasta Pó, Aço nem Seiva." if veterana else ""
	recursos_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	btn_fortalecer = _botao(a, "", Rect2(20, 132, 648, 62), _fortalecer, true, 21)
	btn_fortalecer.disabled = no_max or espera or falta > 0 or tem_po < c.po_arcano
	if no_max:
		btn_fortalecer.text = "Nível máximo"
	elif espera:
		btn_fortalecer.text = "Sobe com o mago no nível %d" % (m.nivel + 1 - Progressao.limite_do_mago(0))
	elif falta > 0:
		btn_fortalecer.text = "Falta%s ⚔ %d ponto%s de batalha" % ["" if falta == 1 else "m", falta, "" if falta == 1 else "s"]
	elif tem_po < c.po_arcano:
		btn_fortalecer.text = "Falta %s de Pó Arcano" % Rotina.milhar(int(c.po_arcano) - tem_po)
	else:
		btn_fortalecer.text = "Subir para o nível %d" % (m.nivel + 1)
	# 2) evolução
	var b := _cartao(pg, Rect2(0, 220, 688, 264))
	var sozinha: bool = Progressao.especie_base(m.especie_id) == m.especie_id and not Dados.especies[m.especie_id].has("evolucao")
	if not sozinha:
		_montar_linha(m, b)
	var ev := Progressao.checar_evolucao(m, jogador.inventario)
	btn_evoluir = _botao(b, "", Rect2(20, 188, 648, 62), _evoluir, true, 21)
	btn_doces = _botao(b, "Trocar Doces (%d)" % jogador.inventario.quantidade("doce_universal"), Rect2(466, 132, 202, 48), abrir_doces, false, 16)
	btn_doces.visible = jogador.inventario.quantidade("doce_universal") > 0 and Progressao.fragmentos_faltando(m, jogador.inventario) > 0
	if ev.para == "":
		btn_evoluir.text = "Forma final"
		btn_evoluir.disabled = true
		if sozinha:  # não evolui: no lugar da linha, quem ela é
			btn_evoluir.visible = false
			btn_doces.visible = false
			PecasGinasio.texto(b, "Forma única", 24, ESCURO, Rect2(22, 14, 640, 34))
			PecasGinasio.texto(b, String(Dados.especies[m.especie_id].get("descricao", "")), 19, SUAVE, Rect2(22, 50, 644, 56))
			var els: Array = Dados.elementos.keys().filter(func(e): return e != "neutro")
			_tipos(b, "Forte contra", els.filter(func(e): return m.elementos.any(func(meu): return Dados.multiplicador(meu, [e]) > 1.0)), 120)
			_tipos(b, "Cuidado com", els.filter(func(e): return Dados.multiplicador(e, m.elementos) > 1.0), 168)
			PecasGinasio.texto(b, "Fragmentos da família: %s" % Rotina.milhar(tem_fr), 17, SUAVE, Rect2(22, 222, 640, 28))
			return
		PecasGinasio.texto(b, "Fragmentos da família: %s" % Rotina.milhar(tem_fr), 17, SUAVE, Rect2(22, 146, 440, 28))
		return
	btn_evoluir.text = "Evoluir para %s" % Dados.especies[ev.para].nome
	btn_evoluir.disabled = not ev.pode
	var req: Dictionary = Dados.especies[m.especie_id].evolucao
	var linhas: Array = []
	if req.has("nivel"):
		linhas.append(["Nível", m.nivel, int(req.nivel)])
	if req.has("fragmentos"):
		linhas.append(["Fragmentos", tem_fr, int(req.fragmentos)])
	for i in linhas.size():
		var x: Array = linhas[i]
		var bom: bool = x[1] >= x[2]
		var px := 22 + i * 222
		PecasGinasio.texto(b, "%s %s / %s" % [x[0], Rotina.milhar(x[1]), Rotina.milhar(x[2])], 17, Color("#1f8a55") if bom else ESCURO, Rect2(px, 134, 214, 26))
		_barra(b, Rect2(px, 164, 200, 12), x[1] / maxf(1.0, x[2]), Color("#2fa86a") if bom else Color("#d9822b"))


## Linha de tipos: o nome à esquerda e uma etiqueta por elemento.
func _tipos(pai: Control, nome: String, els: Array, y: float) -> void:
	PecasGinasio.texto(pai, nome, 18, ESCURO, Rect2(22, y + 5, 130, 30))
	var h := HBoxContainer.new()
	h.position = Vector2(154, y)
	h.add_theme_constant_override("separation", 6)
	for e in els:
		var et := Tema.etiqueta_elemento(e)
		(et.get_child(0) as Label).add_theme_font_size_override("font_size", 16 if els.size() < 6 else 14)
		h.add_child(et)
	if els.is_empty():
		h.add_child(Tema.label("ninguém", 18, SUAVE))
	pai.add_child(h)


func _montar_linha(m: Mistico, pai: Control) -> void:
	var linha := [Progressao.especie_base(m.especie_id)]
	while Dados.especies[linha[-1]].has("evolucao"):
		linha.append(Dados.especies[linha[-1]].evolucao.para)
	var passo := 688.0 / linha.size()
	for i in linha.size():
		var id: String = linha[i]
		var eu := id == m.especie_id
		var x := passo * i
		if i > 0:
			PecasGinasio.texto(pai, "▸", 28, SUAVE, Rect2(x - 20, 34, 40, 40), 1)
		if eu and linha.size() > 1:
			PecasGinasio.painel(pai, Rect2(x + passo / 2.0 - 84, 8, 168, 118), Color(_cor.lightened(0.6), 0.6), _cor, 2, 14)
		var a := ArteCriatura.new()
		a.de_mistico(m)  # a família aparece na cor dela
		a.especie_id = id
		a.animar = false
		a.position = Vector2(x + passo / 2.0 - 75, 12)
		a.size = Vector2(150, 84)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not eu:
			a.modulate = Color(1, 1, 1, 0.65)
		pai.add_child(a)
		PecasGinasio.texto(pai, Dados.especies[id].nome, 16, ESCURO if eu else SUAVE, Rect2(x + passo / 2.0 - 90, 98, 180, 24), 1)


func _pagina_atributos(m: Mistico, pg: Control) -> void:
	var a := _cartao(pg, Rect2(0, 0, 688, 236))
	var valor := {"hp": m.hp_max, "atk": m.atk, "def": m.def}
	var nomes := {"hp": "Vida", "atk": "Ataque", "def": "Defesa"}
	var i := 0
	for k in ["hp", "atk", "def"]:
		var y := 14 + i * 72
		PecasGinasio.texto(a, nomes[k], 20, ESCURO, Rect2(22, y + 14, 100, 30))
		PecasGinasio.texto(a, Rotina.milhar(valor[k]), 30, ESCURO, Rect2(120, y + 5, 110, 44), 2)
		for q in 15:  # um bloco por ponto de IV
			var cheio: bool = q < int(m.iv[k])
			PecasGinasio.painel(a, Rect2(256 + q * 22, y + 16, 18, 26), (Color("#e0532f") if int(m.iv[k]) == 15 else Color("#f2a93b")) if cheio else LINHA, Color(0, 0, 0, 0), 0, 5)
		PecasGinasio.texto(a, "%d/15" % m.iv[k], 20, ESCURO, Rect2(592, y + 13, 78, 30), 2)
		i += 1
	var pct := m.iv_porcento()
	var nota := "Perfeita!" if pct == 100 else ("Excelente" if pct >= 82 else ("Boa" if pct >= 67 else ("Razoável" if pct >= 51 else "Fraca")))
	var b := _cartao(pg, Rect2(0, 248, 688, 128))
	PecasGinasio.texto(b, "IV %d%%" % pct, 32, Color("#c2491f") if pct >= 82 else ESCURO, Rect2(22, 14, 170, 46))
	PecasGinasio.texto(b, nota, 20, SUAVE, Rect2(22, 62, 170, 30))
	PecasGinasio.texto(b, "No nível %d chega a %s de PM" % [Avaliacao.nivel_max(m.especie_id), Rotina.milhar(Avaliacao.pm_maximo(m))], 19, ESCURO, Rect2(206, 14, 464, 28))
	PecasGinasio.texto(b, "A perfeita desta família chega a %s" % Rotina.milhar(Avaliacao.pm_perfeito(m.especie_id)), 17, SUAVE, Rect2(206, 46, 464, 26))
	PecasGinasio.texto(b, "Nota de duelo: %d na liga de 1.000 · %d na de 2.000" % [Avaliacao.nota_duelo(m, Runas.teto("crescente")), Avaliacao.nota_duelo(m, Runas.teto("plena"))], 17, SUAVE, Rect2(206, 78, 464, 26))
	var tam := Extraordinaria.tamanho(m)
	var l := [["Peso", "%s kg" % ("%.1f" % m.peso_kg).replace(".", ",")], ["Altura", "%s m" % ("%.2f" % m.altura_m).replace(".", ",")], ["Tamanho", tam if tam != "" else "Normal"]]
	for q in l.size():
		var c := _cartao(pg, Rect2(q * 232, 388, 224, 96))
		PecasGinasio.texto(c, l[q][1], 24, ESCURO, Rect2(8, 14, 208, 36), 1)
		PecasGinasio.texto(c, l[q][0], 17, SUAVE, Rect2(8, 54, 208, 26), 1)


func _pagina_golpes(m: Mistico, pg: Control) -> void:
	for i in 2:
		var gid := String(m.golpes[i]) if i < m.golpes.size() else ""
		var c := _cartao_golpe(gid, Vector2(688, 146), "Golpe %d" % (i + 1), Tema.BORDA.lightened(0.5), false, func():
			_slot_escolhido = i
			_abrir_golpes())
		c.position = Vector2(0, i * 158)
		c.size = Vector2(688, 146)
		pg.add_child(c)
	var novos := 0
	for gid in m.golpes_aprendidos():
		if not gid in m.golpes and m.golpe_novo(gid):
			novos += 1
	_botao(pg, "Trocar golpes" + (" (%d novo%s!)" % [novos, "" if novos == 1 else "s"] if novos > 0 else ""), Rect2(0, 322, 688, 62), _abrir_golpes, true, 21)
	_botoes_aba.golpes.text = "Golpes ●" if novos > 0 else "Golpes"
	var c2 := _cartao(pg, Rect2(0, 396, 688, 88))
	PecasGinasio.texto(c2, "%d golpes aprendidos" % m.golpes_aprendidos().size(), 19, ESCURO, Rect2(22, 12, 640, 28))
	var bloq: Array = m.golpes_bloqueados()
	PecasGinasio.texto(c2, "Próximo: %s, no nível %d" % [Dados.golpes[String(bloq[0][1])].nome, int(bloq[0][0])] if not bloq.is_empty() else "Já aprendeu todos os da espécie.", 17, SUAVE, Rect2(22, 44, 640, 28))


func _pagina_mais(m: Mistico, pg: Control) -> void:
	var guarda := Ginasios.torre_de(jogador, m.uid) != ""
	btn_companheiro = _botao(pg, "", Rect2(0, 0, 688, 62), func():
		jogador.companheiro_uid = _atual().uid
		msg_lbl.text = "%s agora caminha ao seu lado." % _atual().nome_exibido()
		_atualizar())
	btn_companheiro.text = ("✦ Anda com você: ◆ em %d casas" % Companheiro.passos_faltando(jogador, m)) if jogador.companheiro_uid == m.uid else "Levar como companheira"
	btn_companheiro.disabled = jogador.companheiro_uid == m.uid
	PecasGinasio.texto(pg, "Acha 1 fragmento da família a cada %d casas andadas no mapa." % Companheiro.passos_por_fragmento(m), 17, SUAVE, Rect2(6, 66, 676, 26))
	btn_aprendizes = _botao(pg, "", Rect2(0, 102, 688, 62), func():
		if Ginasios.torre_de(jogador, _atual().uid) != "":
			chamar_do_ginasio()
		else:
			abrir_aprendizes())
	var com := Aprendizes.com_quem(jogador, m.uid)
	btn_aprendizes.text = ("Aprendizes ▸ (com %s)" % Aprendizes.nome(Aprendizes.buscar(jogador, com))) if com != "" \
		else ("Aprendizes ▸" if not jogador.aprendizes.is_empty() or Aprendizes.vaga_pendente(jogador) else "Aprendizes ▸ (nível %d)" % int(Aprendizes.dados().niveis_vaga[0]))
	if guarda:
		btn_aprendizes.text = "Chamar do ginásio"
	PecasGinasio.texto(pg, "Ela está guardando uma torre." if guarda else "Seus aprendizes lutam nas raids com a criatura que você der a eles.", 17, SUAVE, Rect2(6, 168, 676, 26))
	# só em quem consegue levar o mago nas costas
	btn_montar = _botao(pg, "", Rect2(0, 204, 688, 62), _montar_nela)
	btn_montar.visible = Montarias.leva(m.especie_id)
	if btn_montar.visible:
		var motivo := Montarias.motivo_mistico(jogador, m)
		btn_montar.text = "Descer" if _montado_em(m) else "Montar  ·  ×%s" % str(Montarias.vel_mistico(m)).replace(".", ",")
		btn_montar.disabled = motivo != ""
		PecasGinasio.texto(pg, motivo if motivo != "" else "Ela leva você pelo mapa, no lugar do companheiro.", 17, SUAVE, Rect2(6, 270, 676, 26))
	var st: Dictionary = m.estatisticas
	var l := [["Batalhas", st.batalhas], ["Vitórias", st.vitorias], ["Derrotas", st.derrotas]]
	for q in 3:
		var c := _cartao(pg, Rect2(q * 232, 308, 224, 92))
		PecasGinasio.texto(c, Rotina.milhar(int(l[q][1])), 28, ESCURO, Rect2(8, 10, 208, 40), 1)
		PecasGinasio.texto(c, l[q][0], 17, SUAVE, Rect2(8, 54, 208, 26), 1)
	var c2 := _cartao(pg, Rect2(0, 412, 688, 72))
	var dia := String(m.capturado_em.data).substr(0, 10).split("-")
	PecasGinasio.texto(c2, "Com você desde %s" % ("%s/%s/%s" % [dia[2], dia[1], dia[0]] if dia.size() == 3 else String(m.capturado_em.data)), 18, ESCURO, Rect2(20, 8, 648, 28))
	PecasGinasio.texto(c2, String(m.capturado_em.local), 17, SUAVE, Rect2(20, 36, 648, 28))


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
			h.add_child(Tema.label("Nv %d" % int(par[0]), 14, Tema.OURO, true))
			h.add_child(Tema.label(String(g.nome), 14, Tema.TEXTO))
			h.add_child(Tema.label(_forca(g), 14, Tema.TEXTO_SUAVE))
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
		b.add_theme_font_size_override("font_size", 14)
		perg.add_child(b)
	if servem.is_empty():
		perg.add_child(Tema.label(("nenhum dos seus %d serve para esta criatura." % outros) if outros > 0 else "nenhum. A biblioteca da escola de cada reino vende.", 14, Tema.TEXTO_SUAVE))
	elif outros > 0:
		perg.add_child(Tema.label("outros %d não servem para esta criatura" % outros, 14, Tema.TEXTO_SUAVE))


func _titulo_secao(t: String, sub: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Tema.label(t, 16, Tema.OURO, true))
	h.add_child(Tema.label(sub, 14, Tema.TEXTO_SUAVE))
	return h


## "poder 42" para golpes de dano; "efeito" para os de status (poder 0).
func _forca(g: Dictionary) -> String:
	return "poder %d" % int(g.poder) if int(g.get("poder", 0)) > 0 else "efeito"


## Cartão de golpe: ícone do tipo, nome, elemento · tipo · poder, descrição e um selo no canto.
func _cartao_golpe(gid: String, tam: Vector2, selo: String, cor_selo: Color, destaque: bool, acao: Callable) -> Button:
	var grande := tam.y > 100.0  # o da ficha: letra e ícone maiores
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
		var l := Tema.label("Vazio. Toque para escolher um golpe." if grande else "Vazio", 20 if grande else 16, Tema.TEXTO_SUAVE)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(l)
	else:
		var g: Dictionary = Dados.golpes[gid]
		b.tooltip_text = String(g.get("texto", ""))
		var ic := TextureRect.new()
		ic.texture = EfeitosBatalha.macia("tipo_" + String(g.get("tipo", "projetil")))
		ic.custom_minimum_size = Vector2(68, 68) if grande else Vector2(34, 34)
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
		var nome := Tema.label(String(g.nome), 26 if grande else 16, Tema.TEXTO, true)
		var partes: Array = [Dados.nome_elemento(g.elemento), String(Dados.tipos_golpe.get(String(g.get("tipo", "projetil")), "")), _forca(g)]
		var info := Tema.label(" · ".join(partes.filter(func(x): return x != "")), 19 if grande else 13, cor.lightened(0.45))
		var desc := Tema.label(String(g.get("texto", "")), 17 if grande else 12, Tema.TEXTO.darkened(0.08) if grande else Tema.TEXTO_SUAVE)
		if grande:
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.custom_minimum_size = Vector2(tam.x - 130, 0)
		else:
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
	var t := Tema.label(selo, 15 if grande else 11, Color("#16122a"))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(t)
	b.add_child(chip)
	chip.position = Vector2(tam.x - 14 - selo.length() * (10.2 if grande else 7.4), 6)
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


## O Esc do mundo fecha primeiro a janela dos doces ou os golpes, depois a ficha.
func fechar_aba() -> bool:
	if is_instance_valid(_golpes_tela) and not _golpes_tela.is_queued_for_deletion():
		_atual().golpes_vistos_nivel = _atual().nivel
		_golpes_tela.queue_free()
		_golpes_tela = null
		_atualizar()
		return true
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
