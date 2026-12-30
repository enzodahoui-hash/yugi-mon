extends Control
## Tela inicial: título animado, Continuar / Novo jogo, a criação do aprendiz
## (nome, gênero e tom de pele) e a escolha do Místico inicial (que define o
## reino de origem e a ordem da campanha).

const CENA_MUNDO := "res://scenes/mundo.tscn"

var rng := RandomNumberGenerator.new()
var _t := 0.0
var _estrelas: Array = []
var _vitrine: ArteCriatura
var _vitrine_ids: Array = []
var _vitrine_i := 0
var _tela_inicio: Control
var _tela_escolha: Control
var _nome: LineEdit
var _escolhido := ""
var _cartoes := {}
var _info: RichTextLabel
var _confirmar: Button
var _tela_criacao: Control
var _genero := "menino"
var _tom := 0
var _traje := "aprendiz"
var _botoes_traje := {}
var _prev_ref: TextureRect
var _prev_retrato: TextureRect
var _prev_mapa: Control
var _prev_aviso: Label
var _botoes_genero := {}
var _botoes_tom: Array = []
var _anda_t := 0.0


func _ready() -> void:
	rng.randomize()
	Dados.garantir()
	Criador.preparar()
	Config.aplicar_video()
	Som.base("menu")
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in 90:
		_estrelas.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.6, 2.2), rng.randf() * TAU])
	for el in Dados.reinos.reinos:
		_vitrine_ids.append(Dados.reinos.reinos[el].inicial)
	_montar_inicio()
	_montar_criacao()
	_montar_escolha()
	_tela_criacao.visible = false
	_tela_escolha.visible = false


func _process(dt: float) -> void:
	_anda_t += dt
	if _tela_criacao and _tela_criacao.visible:
		_prev_mapa.queue_redraw()
	_t += dt
	queue_redraw()


func _draw() -> void:
	var tam := size
	# céu em degradê
	var faixas := 24
	for i in faixas:
		var a := float(i) / faixas
		var cor := Color("#0b0820").lerp(Color("#2b1d5c"), a)
		draw_rect(Rect2(0, tam.y * a, tam.x, tam.y / faixas + 1), cor)
	# estrelas piscando
	for e in _estrelas:
		var brilho := 0.4 + 0.6 * absf(sin(_t * 1.3 + e[2]))
		draw_circle(Vector2(e[0].x * tam.x, e[0].y * tam.y * 0.75), e[1], Color(1, 1, 1, brilho * 0.8))
	# lua
	draw_circle(Vector2(tam.x * 0.82, tam.y * 0.2), 58, Color("#f7eecf"))
	draw_circle(Vector2(tam.x * 0.82 + 20, tam.y * 0.2 - 10), 52, Color("#0b0820").lerp(Color("#2b1d5c"), 0.2))  # a mesma cor do céu nessa altura
	# montanhas em camadas
	_montanhas(tam.y * 0.68, 140.0, Color("#1d1540"), 0.0)
	_montanhas(tam.y * 0.78, 100.0, Color("#150f30"), 2.0)
	draw_rect(Rect2(0, tam.y * 0.86, tam.x, tam.y * 0.14), Color("#0d0a22"))
	# partículas mágicas subindo
	for i in 40:
		var fase := fposmod(_t * 0.05 + i * 0.137, 1.0)
		var x := fposmod(i * 97.3 + sin(_t + i) * 12.0, tam.x)
		var y := tam.y * (1.0 - fase)
		var cor := Color.from_hsv(fposmod(0.72 + i * 0.03, 1.0), 0.5, 1.0, 0.6 * (1.0 - fase))
		draw_circle(Vector2(x, y), 2.0 + (i % 3), cor)


func _montanhas(base: float, altura: float, cor: Color, fase: float) -> void:
	var pts := PackedVector2Array([Vector2(0, size.y)])
	var n := 14
	for i in n + 1:
		var x := size.x * i / n
		var h := altura * (0.5 + 0.5 * sin(i * 1.7 + fase) * cos(i * 0.6 + fase))
		pts.append(Vector2(x, base - h))
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, cor)


# ================================================================ início

func _montar_inicio() -> void:
	_tela_inicio = Control.new()
	_tela_inicio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela_inicio)

	var titulo := Tema.label("MÍSTICOS", 84, Tema.OURO, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-400, 70)
	titulo.size = Vector2(800, 110)
	titulo.add_theme_constant_override("outline_size", 14)
	titulo.add_theme_color_override("font_outline_color", Color("#2b1450"))
	_tela_inicio.add_child(titulo)
	var sub := Tema.label("Magos, cartas e criaturas de um mundo esquecido", 22, Tema.TEXTO_SUAVE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-400, 178)
	sub.size = Vector2(800, 36)
	_tela_inicio.add_child(sub)

	_vitrine = ArteCriatura.new()
	_vitrine.especie_id = _vitrine_ids[0]
	_vitrine.set_anchors_preset(Control.PRESET_CENTER)
	_vitrine.position = Vector2(-430, -120)
	_vitrine.size = Vector2(300, 300)
	_vitrine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_inicio.add_child(_vitrine)
	var tm := Timer.new()
	tm.wait_time = 2.6
	tm.autostart = true
	tm.timeout.connect(_trocar_vitrine)
	_tela_inicio.add_child(tm)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.position = Vector2(-150, -10)
	caixa.size = Vector2(300, 220)
	caixa.add_theme_constant_override("separation", 14)
	_tela_inicio.add_child(caixa)
	var j: Jogador = Jogador.carregar() if Jogador.tem_save() else null
	var tem_save := j != null
	if tem_save:
		var b := Tema.botao("Continuar  ·  %s, Nv %d" % [j.nome, j.nivel], _continuar, true)
		b.custom_minimum_size = Vector2(300, 54)
		caixa.add_child(b)
	var bn := Tema.botao("Novo jogo", _abrir_criacao, not tem_save)
	bn.custom_minimum_size = Vector2(300, 54)
	caixa.add_child(bn)
	var bo := Tema.botao("Opções", abrir_opcoes)
	bo.custom_minimum_size = Vector2(300, 46)
	caixa.add_child(bo)
	if Criador.disponivel():  # só no computador do dono (30/12: "já coloca desde o começo")
		var bc := Tema.botao("Voltar ao meu jogo" if Criador.ligado() else "Modo criador", func():
			Criador.escolher(not Criador.ligado())
			get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		bc.custom_minimum_size = Vector2(300, 46)
		caixa.add_child(bc)
	var bs := Tema.botao("Sair", func(): get_tree().quit())
	bs.custom_minimum_size = Vector2(300, 46)
	caixa.add_child(bs)

	var rodape := Tema.label("MODO CRIADOR: jogo separado, o seu de verdade não muda  ·  F1 abre o painel" if Criador.ligado() else "versão de desenvolvimento  ·  nome provisório", 14, Tema.TEXTO_SUAVE)
	rodape.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rodape.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # texto maior que a caixa cresce para dentro da tela
	rodape.offset_left = -360
	rodape.offset_top = -38
	rodape.offset_right = -20
	rodape.offset_bottom = -14
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tela_inicio.add_child(rodape)


func abrir_opcoes() -> void:
	add_child(TelaOpcoes.new())


func _trocar_vitrine() -> void:
	_vitrine_i = (_vitrine_i + 1) % _vitrine_ids.size()
	var tw := create_tween()
	tw.tween_property(_vitrine, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func(): _vitrine.especie_id = _vitrine_ids[_vitrine_i])
	tw.tween_property(_vitrine, "modulate:a", 1.0, 0.35)


func _continuar() -> void:
	Som.efeito("login")
	get_tree().change_scene_to_file(CENA_MUNDO)


# ================================================================ criação do aprendiz

func _abrir_criacao() -> void:
	_tela_inicio.visible = false
	_tela_escolha.visible = false
	_tela_criacao.visible = true
	_tela_criacao.modulate.a = 0.0
	create_tween().tween_property(_tela_criacao, "modulate:a", 1.0, 0.3)
	_atualizar_previa()


func _montar_criacao() -> void:
	_tela_criacao = Control.new()
	_tela_criacao.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela_criacao)
	var topo := Tema.label("Crie seu aprendiz", 38, Tema.OURO, true)
	topo.position = Vector2(40, 24)
	_tela_criacao.add_child(topo)
	var fala := Tema.label("Uma voz distante: \"Todo grande mago já foi uma criança sem nada além de um nome. Qual é o seu?\"", 18, Tema.TEXTO_SUAVE)
	fala.position = Vector2(42, 76)
	_tela_criacao.add_child(fala)

	# prévia grande (folha de referência, de frente)
	var palco := PanelContainer.new()
	palco.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.BORDA, 2, 10))
	palco.position = Vector2(40, 116)
	palco.size = Vector2(400, 570)
	_tela_criacao.add_child(palco)
	_prev_ref = TextureRect.new()
	_prev_ref.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prev_ref.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	palco.add_child(_prev_ref)
	_prev_aviso = Tema.label("", 17, Tema.TEXTO_SUAVE)
	_prev_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prev_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	palco.add_child(_prev_aviso)

	# retrato e o personagem andando no mapa
	var meio := PanelContainer.new()
	meio.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.BORDA, 2, 12))
	meio.position = Vector2(460, 116)
	meio.size = Vector2(300, 570)
	_tela_criacao.add_child(meio)
	var vm := VBoxContainer.new()
	vm.add_theme_constant_override("separation", 10)
	meio.add_child(vm)
	vm.add_child(Tema.label("Retrato", 16, Tema.TEXTO_SUAVE))
	_prev_retrato = TextureRect.new()
	_prev_retrato.custom_minimum_size = Vector2(256, 230)
	_prev_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prev_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vm.add_child(_prev_retrato)
	vm.add_child(Tema.label("No mapa", 16, Tema.TEXTO_SUAVE))
	_prev_mapa = Control.new()
	_prev_mapa.custom_minimum_size = Vector2(276, 220)
	_prev_mapa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_prev_mapa.draw.connect(_desenhar_prev_mapa)
	vm.add_child(_prev_mapa)

	# escolhas
	var lado := VBoxContainer.new()
	lado.position = Vector2(790, 116)
	lado.size = Vector2(450, 570)
	lado.add_theme_constant_override("separation", 10)
	_tela_criacao.add_child(lado)
	lado.add_child(Tema.label("Seu nome de mago", 18, Tema.TEXTO_SUAVE))
	_nome = LineEdit.new()
	_nome.placeholder_text = "Aprendiz"
	_nome.max_length = 16
	_nome.custom_minimum_size = Vector2(450, 48)
	_nome.add_theme_font_size_override("font_size", 22)
	lado.add_child(_nome)

	lado.add_child(Tema.label("Gênero", 18, Tema.TEXTO_SUAVE))
	var hg := HBoxContainer.new()
	hg.add_theme_constant_override("separation", 12)
	lado.add_child(hg)
	for g in [["menino", "Menino"], ["menina", "Menina"]]:
		var b := Tema.botao(g[1], _escolher_genero.bind(g[0]))
		b.custom_minimum_size = Vector2(219, 52)
		hg.add_child(b)
		_botoes_genero[g[0]] = b

	lado.add_child(Tema.label("Tom de pele", 18, Tema.TEXTO_SUAVE))
	var ht := HBoxContainer.new()
	ht.add_theme_constant_override("separation", 10)
	lado.add_child(ht)
	for i in Pele.TONS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(64, 64)
		b.tooltip_text = "Tom %d" % (i + 1)
		b.pressed.connect(_escolher_tom.bind(i))
		ht.add_child(b)
		_botoes_tom.append(b)

	# roupa inicial: os trajes básicos (grátis); os outros ficam na loja de trajes do jogo
	lado.add_child(Tema.label("Roupa (mais trajes na loja do jogo)", 18, Tema.TEXTO_SUAVE))
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 6)
	lado.add_child(hr)
	for tid in Dados.trajes:
		if int(Dados.trajes[tid].preco) != 0:
			continue
		var curto: String = {"aprendiz": "Aprendiz", "viajante": "Viajante", "capuz": "Capuz", "explorador": "Explorador", "campones": "Vilarejo"}.get(tid, String(Dados.trajes[tid].nome))
		var b := Tema.botao(curto, _escolher_traje.bind(tid))
		b.custom_minimum_size = Vector2(85, 44)
		b.add_theme_font_size_override("font_size", 14)
		b.tooltip_text = String(Dados.trajes[tid].nome)
		hr.add_child(b)
		_botoes_traje[tid] = b

	var dica := Tema.label("Você cresce com o nível: aos 15 vira adolescente, aos 30 se forma e aos 50 é um mestre.", 15, Tema.TEXTO_SUAVE)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.custom_minimum_size = Vector2(450, 0)
	lado.add_child(dica)
	var prox := Tema.botao("Próximo: escolher o Místico", _abrir_escolha, true)
	prox.custom_minimum_size = Vector2(450, 58)
	lado.add_child(prox)
	lado.add_child(Tema.botao("Voltar", func():
		_tela_criacao.visible = false
		_tela_inicio.visible = true))
	_escolher_genero("menino")
	_escolher_tom(0)


func _escolher_traje(t: String) -> void:
	_traje = t
	_pintar_trajes()
	_atualizar_previa()


func _pintar_trajes() -> void:
	for k in _botoes_traje:
		var b: Button = _botoes_traje[k]
		var sel: bool = k == _traje
		var tem := Jogador.traje_tem_arte(k, _genero)
		b.disabled = not tem
		for estado in ["normal", "hover", "pressed", "disabled"]:  # margem curta em todos: os cinco cabem nos 450 px
			b.add_theme_stylebox_override(estado, Tema.caixa(Tema.PAINEL_2 if sel else Tema.PAINEL, 10, Tema.OURO if sel or estado == "hover" else Tema.BORDA, 3 if sel else 2, 2))
		b.add_theme_color_override("font_color", Tema.OURO if sel else Tema.TEXTO)


func _escolher_genero(g: String) -> void:
	_genero = g
	for k in _botoes_genero:
		var b: Button = _botoes_genero[k]
		var sel: bool = k == g
		b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2 if sel else Tema.PAINEL, 12, Tema.OURO if sel else Tema.BORDA, 3 if sel else 2))
		b.add_theme_color_override("font_color", Tema.OURO if sel else Tema.TEXTO)
	if not Jogador.traje_tem_arte(_traje, g):
		_traje = "aprendiz"
	_pintar_trajes()
	_atualizar_previa()


func _escolher_tom(i: int) -> void:
	_tom = i
	for k in _botoes_tom.size():
		var b: Button = _botoes_tom[k]
		var sel: bool = k == i
		for estado in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(estado, Tema.caixa(Pele.TONS[k], 32, Tema.OURO if sel else Color(1, 1, 1, 0.25), 4 if sel else 2, 0))
	_atualizar_previa()


func _atualizar_previa() -> void:
	if _prev_ref == null:
		return
	var id := Jogador.id_arte(_genero, "crianca")
	var base := "res://arte/personagens/" + id
	_prev_ref.texture = Pele.textura(base + "_frente.png", _tom)
	_prev_retrato.texture = Pele.textura(base + "_feliz.png", _tom)
	_prev_aviso.visible = _prev_ref.texture == null
	_prev_aviso.text = "A arte da %s ainda está sendo desenhada.\n\nVocê já pode escolher: quando a arte chegar, ela aparece no jogo sozinha." % ("menina" if _genero == "menina" else "criança")
	var folha := id if _traje == "aprendiz" or not Jogador.traje_tem_arte(_traje, _genero) else "traje_%s_%s" % [_traje, _genero]
	_prev_mapa.set_meta("folha", Pele.textura("res://arte/mapa/%s.png" % folha, _tom))
	_prev_mapa.queue_redraw()


## Personagem andando em círculo (frente, direita, costas, esquerda) na prévia.
func _desenhar_prev_mapa() -> void:
	if not _prev_mapa.has_meta("folha") or _prev_mapa.get_meta("folha") == null:
		return
	var tex: Texture2D = _prev_mapa.get_meta("folha")
	if tex == null:
		return
	var q := Vector2(tex.get_width() / 3.0, tex.get_height() / 4.0)
	var linha: int = [0, 2, 3, 1][int(_anda_t / 1.6) % 4]
	var quadro: int = [1, 0, 2, 0][int(_anda_t / 0.18) % 4]
	var tam := q * maxf(1.0, roundf(192.0 / q.y))  # mesma altura para folhas de 48 e de 96 px
	var pos := (_prev_mapa.size - tam) / 2.0
	_prev_mapa.draw_texture_rect_region(tex, Rect2(pos, tam), Rect2(Vector2(quadro, linha) * q, q))


# ================================================================ escolha inicial

var _cor := ""  # a Ordem: cor das torres que o jogador dominar
var _faixa_cores: Control


func _montar_cores() -> void:
	for c in _faixa_cores.get_children():
		c.queue_free()
	PecasGinasio.texto(_faixa_cores, "Sua cor nos ginásios:", 15, Tema.TEXTO_SUAVE, Rect2(0, 0, 160, 22))
	PecasGinasio.texto(_faixa_cores, Ginasios.nome_ordem(_cor), 16, Ginasios.cor_clara(_cor), Rect2(164, 0, 206, 22), 0, true)
	var i := 0
	for o in Ginasios.ordens():
		var b := Button.new()
		b.position = Vector2(i * 53, 28)
		b.size = Vector2(48, 48)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = Ginasios.nome_ordem(o)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, Tema.caixa(Ginasios.cor(o).darkened(0.25), 12, Tema.OURO if o == _cor else (Color.WHITE if s == "hover" else Color(0, 0, 0, 0.5)), 4 if o == _cor else 2, 0))
		b.pressed.connect(func():
			_cor = o
			Som.efeito("ui_clique")
			_montar_cores.call_deferred())
		PecasGinasio.figura(b, "res://arte/itens/tipo_%s.png" % o, Rect2(8, 8, 32, 32), false)
		_faixa_cores.add_child(b)
		i += 1


func _abrir_escolha() -> void:
	_tela_inicio.visible = false
	_tela_criacao.visible = false
	_tela_escolha.visible = true
	_tela_escolha.modulate.a = 0.0
	create_tween().tween_property(_tela_escolha, "modulate:a", 1.0, 0.3)
	_selecionar("brasalim")


func _montar_escolha() -> void:
	_tela_escolha = Control.new()
	_tela_escolha.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela_escolha)

	var topo := Tema.label("Escolha seu primeiro Místico", 38, Tema.OURO, true)
	topo.position = Vector2(40, 24)
	_tela_escolha.add_child(topo)
	var fala := Tema.label("Uma voz distante: \"Todo aprendiz começa com um vínculo. Escolha com o coração... e com a cabeça.\"", 18, Tema.TEXTO_SUAVE)
	fala.position = Vector2(42, 76)
	_tela_escolha.add_child(fala)

	var grade := HBoxContainer.new()
	grade.position = Vector2(40, 120)
	grade.add_theme_constant_override("separation", 12)
	_tela_escolha.add_child(grade)
	for el in Dados.reinos.reinos:
		var id: String = Dados.reinos.reinos[el].inicial
		var b := Button.new()
		b.custom_minimum_size = Vector2(162, 238)
		b.toggle_mode = false
		b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL, 14, Tema.cor_elemento(el).darkened(0.2), 2))
		b.add_theme_stylebox_override("hover", Tema.caixa(Tema.PAINEL_2, 14, Tema.cor_elemento(el), 3))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL_2, 14, Tema.OURO, 3))
		b.pressed.connect(_selecionar.bind(id))
		var arte := ArteCriatura.new()
		arte.especie_id = id
		arte.position = Vector2(6, 8)
		arte.size = Vector2(150, 150)
		arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(arte)
		var nome := Tema.label(Dados.especies[id].nome, 20, Tema.TEXTO, true)
		nome.position = Vector2(0, 160)
		nome.size = Vector2(162, 28)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(nome)
		var et: Control = Tema.etiqueta_elemento(el)
		var meio := CenterContainer.new()  # nome curto ou comprido, o selo fica no meio do cartão
		meio.position = Vector2(0, 192)
		meio.size = Vector2(162, 32)
		meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		et.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meio.add_child(et)
		b.add_child(meio)
		grade.add_child(b)
		_cartoes[id] = b

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Tema.BORDA, 2, 18))
	painel.position = Vector2(40, 378)
	painel.size = Vector2(800, 300)
	_tela_escolha.add_child(painel)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.add_theme_font_size_override("normal_font_size", 17)
	_info.add_theme_font_size_override("bold_font_size", 17)
	painel.add_child(_info)

	var lado := VBoxContainer.new()
	lado.position = Vector2(870, 384)
	lado.size = Vector2(370, 290)
	lado.add_theme_constant_override("separation", 12)
	_tela_escolha.add_child(lado)
	if Jogador.tem_save():
		var aviso := Tema.label("Começar um novo jogo substitui o progresso salvo.", 14, Tema.RUIM)
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aviso.custom_minimum_size = Vector2(370, 0)
		lado.add_child(aviso)
	_faixa_cores = Control.new()
	_faixa_cores.custom_minimum_size = Vector2(370, 80)
	lado.add_child(_faixa_cores)
	_confirmar = Tema.botao("Começar a jornada", _pedir_comecar, true)
	_confirmar.custom_minimum_size = Vector2(370, 58)
	lado.add_child(_confirmar)
	lado.add_child(Tema.botao("Voltar", func():
		_tela_escolha.visible = false
		_tela_criacao.visible = true))


func _selecionar(id: String) -> void:
	Som.voz(id)
	_escolhido = id
	_cor = String(Dados.especies[id].elementos[0])  # sugestão: a cor do inicial
	_montar_cores()
	for k in _cartoes:
		var b: Button = _cartoes[k]
		var sel: bool = k == id
		b.scale = Vector2.ONE
		b.pivot_offset = b.custom_minimum_size / 2
		b.modulate = Color.WHITE if sel else Color(0.75, 0.75, 0.85)
		if sel:
			var tw := create_tween()
			tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.12)
			tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.1)
	var e: Dictionary = Dados.especies[id]
	var el: String = e.elementos[0]
	var ordem := Campanha.ordem_reinos(el)
	var nomes := []
	for r in ordem:
		nomes.append("%s (%s)" % [Dados.reinos.reinos[r].get("capital", Dados.nome_elemento(r)), Dados.nome_elemento(r)])
	var linha := [id]
	var x := id
	while Dados.especies[x].has("evolucao"):
		x = Dados.especies[x].evolucao.para
		linha.append(x)
	var evol := []
	for i in linha:
		evol.append(Dados.especies[i].nome)
	var golpes := []
	for g in e.golpes:
		golpes.append(Dados.golpes[g].nome)
	var fortes := []
	for f in Dados.elementos[el].forte_contra:
		fortes.append(Dados.nome_elemento(f))
	var fracos := []
	for f in Dados.counters_de(el):
		fracos.append(Dados.nome_elemento(f))
	var cor := Tema.cor_elemento(el).lightened(0.25).to_html(false)
	_info.text = (
		"[b][color=#%s]%s[/color][/b]  ·  %s\n" % [cor, e.nome, Dados.reinos.reinos[el].nome]
		+ "[color=#a89fd0]Evolução:[/color] %s\n" % "  →  ".join(evol)
		+ "[color=#a89fd0]Golpes:[/color] %s\n" % ", ".join(golpes)
		+ "[color=#7dffa0]Forte contra:[/color] %s     [color=#ff8a7a]Fraco contra:[/color] %s\n\n" % [", ".join(fortes), ", ".join(fracos)]
		+ "[color=#a89fd0]Sua campanha:[/color] %s\n" % "  ›  ".join(nomes)
		+ "[color=#f2c14e]O último reino é o que mais ameaça o seu elemento.[/color]"
	)


## Com um jogo salvo, pergunta antes: apagar centenas de horas não pode ser um clique só.
func _pedir_comecar() -> void:
	var atual := Jogador.carregar() if Jogador.tem_save() else null
	if atual == null:
		_comecar()
		return
	JanelaSim.pedir(self, "Começar de novo?", "O jogo de %s (nível %d, com %s) sai do Continuar e dá lugar ao novo. Uma cópia dele fica guardada na pasta do jogo." % [atual.nome, atual.nivel, Rotina.conta(atual.estabulo.size(), "criatura")], "Começar de novo", _comecar)


func _comecar() -> void:
	Jogador.guardar_antigo()
	Som.efeito("login")
	var nome := _nome.text.strip_edges()
	if nome.is_empty():
		nome = "Aprendiz"
	var el: String = Dados.especies[_escolhido].elementos[0]
	var j := Jogador.novo(nome, el, rng)
	j.genero = _genero
	j.tom_pele = _tom
	j.traje = _traje
	Ginasios.escolher_ordem(j, _cor)
	j.salvar()
	get_tree().change_scene_to_file(CENA_MUNDO)
