extends Control
## Tela inicial: título animado, Continuar / Novo jogo, e a escolha do
## Místico inicial (que define o reino de origem e a ordem da campanha).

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


func _ready() -> void:
	rng.randomize()
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in 90:
		_estrelas.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.6, 2.2), rng.randf() * TAU])
	for el in Dados.reinos.reinos:
		_vitrine_ids.append(Dados.reinos.reinos[el].inicial)
	_montar_inicio()
	_montar_escolha()
	_tela_escolha.visible = false


func _process(dt: float) -> void:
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
	draw_circle(Vector2(tam.x * 0.82 + 20, tam.y * 0.2 - 10), 52, Color("#1c1442", 0.55))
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
	var tem_save := FileAccess.file_exists(Jogador.CAMINHO_SAVE)
	if tem_save:
		var j := Jogador.carregar()
		var txt := "Continuar"
		if j:
			txt = "Continuar  ·  %s, Nv %d" % [j.nome, j.nivel]
		var b := Tema.botao(txt, _continuar, true)
		b.custom_minimum_size = Vector2(300, 54)
		caixa.add_child(b)
	var bn := Tema.botao("Novo jogo", _abrir_escolha, not tem_save)
	bn.custom_minimum_size = Vector2(300, 54)
	caixa.add_child(bn)
	var bs := Tema.botao("Sair", func(): get_tree().quit())
	bs.custom_minimum_size = Vector2(300, 46)
	caixa.add_child(bs)

	var rodape := Tema.label("versão de desenvolvimento  ·  nome provisório", 14, Tema.TEXTO_SUAVE)
	rodape.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rodape.position = Vector2(-360, -34)
	rodape.size = Vector2(340, 24)
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tela_inicio.add_child(rodape)


func _trocar_vitrine() -> void:
	_vitrine_i = (_vitrine_i + 1) % _vitrine_ids.size()
	var tw := create_tween()
	tw.tween_property(_vitrine, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func(): _vitrine.especie_id = _vitrine_ids[_vitrine_i])
	tw.tween_property(_vitrine, "modulate:a", 1.0, 0.35)


func _continuar() -> void:
	get_tree().change_scene_to_file(CENA_MUNDO)


# ================================================================ escolha inicial

func _abrir_escolha() -> void:
	_tela_inicio.visible = false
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
	var fala := Tema.label("Ozne: \"Todo aprendiz começa com um vínculo. Escolha com o coração... e com a cabeça.\"", 18, Tema.TEXTO_SUAVE)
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
		et.position = Vector2(81 - 40, 194)
		b.add_child(et)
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
	lado.add_child(Tema.label("Seu nome de mago", 18, Tema.TEXTO_SUAVE))
	_nome = LineEdit.new()
	_nome.placeholder_text = "Aprendiz"
	_nome.max_length = 16
	_nome.custom_minimum_size = Vector2(370, 48)
	_nome.add_theme_font_size_override("font_size", 22)
	lado.add_child(_nome)
	if FileAccess.file_exists(Jogador.CAMINHO_SAVE):
		var aviso := Tema.label("Começar um novo jogo substitui o progresso salvo.", 14, Tema.RUIM)
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aviso.custom_minimum_size = Vector2(370, 0)
		lado.add_child(aviso)
	_confirmar = Tema.botao("Começar a jornada", _comecar, true)
	_confirmar.custom_minimum_size = Vector2(370, 58)
	lado.add_child(_confirmar)
	lado.add_child(Tema.botao("Voltar", func():
		_tela_escolha.visible = false
		_tela_inicio.visible = true))


func _selecionar(id: String) -> void:
	_escolhido = id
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
		nomes.append(Dados.reinos.reinos[r].nome.replace("Reino ", "").replace("do ", "").replace("da ", ""))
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


func _comecar() -> void:
	var nome := _nome.text.strip_edges()
	if nome.is_empty():
		nome = "Aprendiz"
	var el: String = Dados.especies[_escolhido].elementos[0]
	var j := Jogador.novo(nome, el, rng)
	j.salvar()
	get_tree().change_scene_to_file(CENA_MUNDO)
