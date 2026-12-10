extends Control
## Tela de batalha (GDD 5 e 12.3).
## - Com `jogador` definido: usa o time e os selos do inventário e emite `terminou`.
## - Sem jogador (F6 nesta cena): modo de teste com escolha livre de 3 Místicos.
## As regras ficam em Batalha; aqui só há apresentação. Os eventos entram numa
## fila e são tocados em sequência (texto, dano, tremor, barras) para dar ritmo.

signal terminou(batalha: Batalha)

const RITMO := 0.55

var jogador: Jogador
var time_inicial: Array[Mistico] = []
var inimigo_inicial: Mistico
var local := "Bosque"
var rng := RandomNumberGenerator.new()
var batalha: Batalha
var _fila: Array = []
var _tocando := false
var _hp_vis := {"jog": [0, 1], "ini": [0, 1]}

# escolha (modo teste)
var tela_escolha: Control
var escolhidos: Array[String] = []
var inimigo_id := ""
var grade_escolha: GridContainer
var info_inimigo: Label
var els_ini: Label
var _cenario_cv: Control
var _grad_ceu: Gradient
var btn_comecar: Button

# batalha
var tela: Control
var arte_jog: ArteCriatura
var arte_ini: ArteCriatura
var nome_jog: Label
var nome_ini: Label
var sub_jog: Label
var sub_ini: Label
var hp_jog: ProgressBar
var hp_ini: ProgressBar
var hp_txt_jog: Label
var marcadores: HBoxContainer
var buffs_jog: Label
var buffs_ini: Label
var mana_orbes: HBoxContainer
var carta_painel: PanelContainer
var carta_nome: Label
var carta_custo: Label
var carta_texto: Label
var carta_rar: Label
var carta_vis: CartaVisual
var zoom_carta: CartaVisual
var _carta_mostrada := "-"
var btn_usar: Button
var btn_descartar: Button
var deck_lbl: Label
var caixa_golpes: HBoxContainer
var caixa_troca: VBoxContainer
var log_lbl: RichTextLabel
var aviso: Label
var sobreposicao: Control
var _log_linhas: Array = []


func _ready() -> void:
	rng.randomize()
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_montar_batalha()
	if jogador == null and inimigo_inicial == null:
		_montar_escolha()
		_sortear_inimigo()
	else:
		_iniciar(time_inicial, inimigo_inicial)


# =============================================================== modo teste

func _montar_escolha() -> void:
	tela.hide()
	tela_escolha = Control.new()
	tela_escolha.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tela_escolha)
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela_escolha.add_child(fundo)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 28)
	tela_escolha.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	v.add_child(Tema.label("Modo de teste: escolha 3 Místicos", 28, Tema.OURO, true))
	info_inimigo = Tema.label("", 17, Tema.TEXTO_SUAVE)
	v.add_child(info_inimigo)
	grade_escolha = GridContainer.new()
	grade_escolha.columns = 5
	grade_escolha.add_theme_constant_override("h_separation", 10)
	grade_escolha.add_theme_constant_override("v_separation", 10)
	v.add_child(grade_escolha)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	btn_comecar = Tema.botao("Começar batalha", _comecar_teste, true)
	h.add_child(btn_comecar)
	h.add_child(Tema.botao("Sortear outro inimigo", _sortear_inimigo))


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
	info_inimigo.text = "Inimigo: %s (%s)  ·  vence %s" % [e.nome, _els(e.elementos), ", ".join(vence)]
	for c in grade_escolha.get_children():
		c.queue_free()
	for id in Dados.especies:
		var esp: Dictionary = Dados.especies[id]
		var melhor := 0.0
		for g in esp.golpes:
			melhor = maxf(melhor, Dados.multiplicador(Dados.golpes[g].elemento, e.elementos))
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = id in escolhidos
		b.custom_minimum_size = Vector2(236, 180)
		b.text = "\n\n\n\n\n%s\n%s" % [esp.nome, "▲ vantagem" if melhor > 1 else ("▼ desvantagem" if melhor < 1 else "neutro")]
		b.toggled.connect(func(on: bool): _alternar(id, on))
		var a := ArteCriatura.new()
		a.especie_id = id
		a.position = Vector2(58, 4)
		a.size = Vector2(120, 110)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(a)
		grade_escolha.add_child(b)
	btn_comecar.disabled = escolhidos.size() != 3
	btn_comecar.text = "Começar batalha (%d/3)" % escolhidos.size()


func _alternar(id: String, on: bool) -> void:
	if on and not id in escolhidos and escolhidos.size() < 3:
		escolhidos.append(id)
	elif not on:
		escolhidos.erase(id)
	_atualizar_escolha()


func _comecar_teste() -> void:
	var t: Array[Mistico] = []
	for id in escolhidos:
		t.append(Mistico.criar(id, 12, rng))
	tela_escolha.hide()
	_iniciar(t, Campanha.criar_selvagem(inimigo_id, 12, 3, rng))


# =============================================================== montagem

func _montar_batalha() -> void:
	tela = Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tela)
	# céu e chão
	var ceu := TextureRect.new()
	var grad := Gradient.new()
	var tema := _tema_cenario()
	grad.set_color(0, tema.ceu0)
	grad.set_color(1, tema.ceu1)
	_grad_ceu = grad
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	ceu.texture = gt
	ceu.size = Vector2(1280, 330)
	tela.add_child(ceu)
	var cenario := Control.new()
	cenario.size = Vector2(1280, 720)
	cenario.draw.connect(func(): _desenhar_cenario(cenario))
	tela.add_child(cenario)
	_cenario_cv = cenario

	arte_ini = ArteCriatura.new()
	arte_ini.position = Vector2(770, 120)
	arte_ini.size = Vector2(250, 250)
	tela.add_child(arte_ini)
	arte_jog = ArteCriatura.new()
	arte_jog.costas = true
	arte_jog.position = Vector2(150, 200)
	arte_jog.size = Vector2(330, 330)
	tela.add_child(arte_jog)

	# painel do inimigo (topo direito)
	var pi := _painel(Vector2(840, 18), Vector2(420, 96))
	var vi := VBoxContainer.new()
	pi.add_child(vi)
	var hi := HBoxContainer.new()
	vi.add_child(hi)
	nome_ini = Tema.label("", 22, Tema.TEXTO, true)
	nome_ini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hi.add_child(nome_ini)
	sub_ini = Tema.label("", 15, Tema.TEXTO_SUAVE)
	hi.add_child(sub_ini)
	hp_ini = _barra_hp()
	vi.add_child(hp_ini)
	var hi2 := HBoxContainer.new()
	vi.add_child(hi2)
	els_ini = Tema.label("", 14, Tema.TEXTO_SUAVE)
	els_ini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hi2.add_child(els_ini)
	buffs_ini = Tema.label("", 14, Tema.OURO)
	hi2.add_child(buffs_ini)

	# painel do jogador (topo esquerdo)
	var pj := _painel(Vector2(20, 18), Vector2(420, 118))
	var vj := VBoxContainer.new()
	pj.add_child(vj)
	var hj := HBoxContainer.new()
	vj.add_child(hj)
	nome_jog = Tema.label("", 22, Tema.TEXTO, true)
	nome_jog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hj.add_child(nome_jog)
	sub_jog = Tema.label("", 15, Tema.TEXTO_SUAVE)
	hj.add_child(sub_jog)
	hp_jog = _barra_hp()
	vj.add_child(hp_jog)
	var hj2 := HBoxContainer.new()
	vj.add_child(hj2)
	hp_txt_jog = Tema.label("", 14, Tema.TEXTO_SUAVE)
	hp_txt_jog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hj2.add_child(hp_txt_jog)
	marcadores = HBoxContainer.new()
	hj2.add_child(marcadores)
	buffs_jog = Tema.label("", 14, Tema.OURO)
	vj.add_child(buffs_jog)

	# registro (texto da ação atual)
	var pl := _painel(Vector2(20, 150), Vector2(470, 0))
	pl.add_theme_stylebox_override("panel", Tema.caixa(Color(0, 0, 0, 0.45), 12))
	log_lbl = RichTextLabel.new()
	log_lbl.bbcode_enabled = true
	log_lbl.fit_content = true
	log_lbl.custom_minimum_size = Vector2(440, 0)
	log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	log_lbl.scroll_active = false
	log_lbl.add_theme_font_size_override("normal_font_size", 15)
	pl.add_child(log_lbl)

	# barra inferior
	var base := _painel(Vector2(0, 560), Vector2(1280, 160))
	base.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 0, Tema.BORDA, 0, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	base.add_child(h)

	# carta
	carta_painel = PanelContainer.new()
	carta_painel.custom_minimum_size = Vector2(330, 136)
	h.add_child(carta_painel)
	var hcarta := HBoxContainer.new()
	hcarta.add_theme_constant_override("separation", 10)
	carta_painel.add_child(hcarta)
	var suporte := Control.new()
	suporte.custom_minimum_size = Vector2(80, 120)
	hcarta.add_child(suporte)
	carta_vis = CartaVisual.new()
	carta_vis.size = Vector2(80, 120)
	carta_vis.virada = true
	carta_vis.mouse_entered.connect(_mostrar_zoom_carta.bind(true))
	carta_vis.mouse_exited.connect(_mostrar_zoom_carta.bind(false))
	suporte.add_child(carta_vis)
	var vc := VBoxContainer.new()
	vc.add_theme_constant_override("separation", 2)
	vc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hcarta.add_child(vc)
	var hc := HBoxContainer.new()
	vc.add_child(hc)
	carta_nome = Tema.label("", 16, Tema.OURO, true)
	carta_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc.add_child(carta_nome)
	carta_custo = Tema.label("", 18, Color.WHITE)
	carta_custo.add_theme_stylebox_override("normal", Tema.caixa(Tema.MANA, 14, Color.WHITE, 1, 2))
	hc.add_child(carta_custo)
	carta_rar = Tema.label("", 12, Tema.TEXTO_SUAVE)
	vc.add_child(carta_rar)
	carta_texto = Tema.label("", 13)
	carta_texto.autowrap_mode = TextServer.AUTOWRAP_WORD
	carta_texto.custom_minimum_size = Vector2(214, 0)
	vc.add_child(carta_texto)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(170, 0)
	h.add_child(vb)
	mana_orbes = HBoxContainer.new()
	mana_orbes.add_theme_constant_override("separation", 3)
	vb.add_child(mana_orbes)
	btn_usar = Tema.botao("Usar carta", func(): _agir(func(): batalha.usar_carta()), true)
	vb.add_child(btn_usar)
	btn_descartar = Tema.botao("Descartar", func(): _agir(func(): batalha.descartar_carta()))
	vb.add_child(btn_descartar)
	deck_lbl = Tema.label("", 12, Tema.TEXTO_SUAVE)
	vb.add_child(deck_lbl)

	var vg := VBoxContainer.new()
	vg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(vg)
	vg.add_child(Tema.label("GOLPES", 13, Tema.TEXTO_SUAVE))
	caixa_golpes = HBoxContainer.new()
	caixa_golpes.add_theme_constant_override("separation", 10)
	vg.add_child(caixa_golpes)
	aviso = Tema.label("", 15, Tema.OURO)
	vg.add_child(aviso)

	caixa_troca = VBoxContainer.new()
	caixa_troca.custom_minimum_size = Vector2(190, 0)
	h.add_child(caixa_troca)

	sobreposicao = Control.new()
	sobreposicao.set_anchors_preset(Control.PRESET_FULL_RECT)
	sobreposicao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(sobreposicao)


## Cenário da batalha conforme o elemento principal do Místico selvagem.
func _tema_cenario() -> Dictionary:
	var el := "floresta"
	if batalha and batalha.inimigo and not batalha.inimigo.elementos.is_empty():
		el = String(batalha.inimigo.elementos[0])
	var temas := {
		"fogo": {"ceu0": Color("#3a1730"), "ceu1": Color("#f08a4b"), "monte": Color("#5a2f2f"), "colina": Color("#8a5a3a"), "chao": Color("#b98a55"), "tufo": Color("#9a6b3f"), "plat": Color("#d4a76a"), "deco": "brasas"},
		"agua": {"ceu0": Color("#1f4f8f"), "ceu1": Color("#bfe6f5"), "monte": Color("#4f7fa8"), "colina": Color("#e8d49a"), "chao": Color("#e9d8a6"), "tufo": Color("#cdb77c"), "plat": Color("#f3e6bb"), "deco": "ondas"},
		"floresta": {"ceu0": Color("#2b3f7a"), "ceu1": Color("#a8d4ee"), "monte": Color("#3f6f55"), "colina": Color("#4f8a4a"), "chao": Color("#6fae5f"), "tufo": Color("#5d9a50"), "plat": Color("#8ccf78"), "deco": "arvores"},
		"neve": {"ceu0": Color("#5a6f9a"), "ceu1": Color("#e4eef8"), "monte": Color("#9fb3cc"), "colina": Color("#dfe8f2"), "chao": Color("#eef4fa"), "tufo": Color("#c9d6e6"), "plat": Color("#ffffff"), "deco": "neve"},
		"pantano": {"ceu0": Color("#2c3a2f"), "ceu1": Color("#a8b88a"), "monte": Color("#3f5240"), "colina": Color("#56683f"), "chao": Color("#6b7a45"), "tufo": Color("#4f5f35"), "plat": Color("#8a9a5a"), "deco": "bolhas"},
		"vento": {"ceu0": Color("#3d6fb0"), "ceu1": Color("#d8f0ff"), "monte": Color("#7fa0c8"), "colina": Color("#8cc07a"), "chao": Color("#9fd08a"), "tufo": Color("#86bb72"), "plat": Color("#b6e3a2"), "deco": "nuvens"},
		"pedra": {"ceu0": Color("#4a4458"), "ceu1": Color("#d8c8a8"), "monte": Color("#6a5f58"), "colina": Color("#8a7a68"), "chao": Color("#a8977e"), "tufo": Color("#8f7f68"), "plat": Color("#c4b49a"), "deco": "rochas"},
	}
	return temas.get(el, temas.floresta)


var _fundos_pintados := {}


## Pintura de fundo: arte/batalha/<elemento>.png ou, sem ela, arte/batalha/inicial.png.
## Sem nenhuma das duas, o cenário é desenhado pelo código com as cores do elemento.
func _fundo_pintado() -> Texture2D:
	var el := "inicial"
	if batalha and batalha.inimigo and not batalha.inimigo.elementos.is_empty():
		el = String(batalha.inimigo.elementos[0])
	if not _fundos_pintados.has(el):
		_fundos_pintados[el] = null
		# primeiro o fundo do elemento do inimigo; senão, o do reino inicial
		for k in [el, "inicial"]:
			var caminho := "res://arte/batalha/%s.png" % k
			if ResourceLoader.exists(caminho):
				_fundos_pintados[el] = load(caminho)
				break
	return _fundos_pintados[el]


func _desenhar_cenario(c: Control) -> void:
	var tm := _tema_cenario()
	var pintura := _fundo_pintado()
	if pintura:
		c.draw_texture_rect(pintura, Rect2(0, 0, 1280, 720), false)
		var base: Color = tm.plat
		base.a = 0.55
		_plataforma(c, Vector2(895, 352), Vector2(170, 36), base)
		_plataforma(c, Vector2(315, 515), Vector2(240, 46), base)
		return
	var t := Time.get_ticks_msec() / 1000.0
	# sol / brilho
	c.draw_circle(Vector2(1040, 110), 120, Color(1, 1, 0.9, 0.08))
	c.draw_circle(Vector2(1040, 110), 60, Color(1, 1, 0.9, 0.12))
	# nuvens lentas
	for i in 5:
		var nx := fmod(i * 310.0 + t * (8 + i * 2), 1600.0) - 160
		var ny := 50.0 + i * 34
		for k in 4:
			c.draw_circle(Vector2(nx + k * 34, ny + (k % 2) * 6), 26 - abs(k - 1.5) * 4, Color(1, 1, 1, 0.22))
	# montanhas distantes
	var m := PackedVector2Array([Vector2(0, 330)])
	for i in 17:
		m.append(Vector2(i * 80, 230 + (55 if i % 2 == 0 else 0) + sin(i * 1.3) * 25))
	m.append(Vector2(1280, 330))
	c.draw_colored_polygon(m, tm.monte.darkened(0.05))
	# colinas
	var pts := PackedVector2Array([Vector2(0, 340)])
	for i in 33:
		pts.append(Vector2(i * 40, 296 + sin(i * 0.7) * 14 + cos(i * 1.9) * 6))
	pts.append(Vector2(1280, 340))
	c.draw_colored_polygon(pts, tm.colina)
	# decoração no horizonte
	match String(tm.deco):
		"arvores":
			for i in 14:
				var x := 30 + i * 92 + (i % 3) * 17
				var y := 300 + sin(i * 0.7) * 10
				c.draw_rect(Rect2(x - 4, y - 6, 8, 18), Color("#4a3426"))
				c.draw_circle(Vector2(x, y - 22), 22 + (i % 3) * 4, Color("#2f6a3e"))
				c.draw_circle(Vector2(x - 8, y - 30), 12, Color("#3f8a4e"))
		"rochas":
			for i in 9:
				var x := 60 + i * 140
				c.draw_colored_polygon(PackedVector2Array([Vector2(x - 40, 320), Vector2(x - 18, 268 - (i % 3) * 14), Vector2(x + 14, 276), Vector2(x + 40, 320)]), Color("#6f6258"))
		"neve":
			for i in 50:
				var sx := fmod(i * 131.0 + sin(t + i) * 20, 1280.0)
				var sy := fmod(i * 47.0 + t * 30, 560.0)
				c.draw_circle(Vector2(sx, sy), 2 + (i % 3), Color(1, 1, 1, 0.8))
		"brasas":
			for i in 30:
				var bx := fmod(i * 173.0 + sin(t * 2 + i) * 10, 1280.0)
				var by := 560 - fmod(i * 61.0 + t * 40, 520.0)
				c.draw_circle(Vector2(bx, by), 2 + (i % 2), Color(1, 0.6, 0.2, 0.7))
		"ondas":
			c.draw_rect(Rect2(0, 300, 1280, 36), Color("#4aa0d8"))
			for i in 20:
				var wx := fmod(i * 70.0 + t * 20, 1300.0)
				c.draw_line(Vector2(wx, 312 + (i % 3) * 7), Vector2(wx + 26, 312 + (i % 3) * 7), Color(1, 1, 1, 0.6), 2)
		"bolhas":
			for i in 14:
				var bx := 40 + i * 90
				var fase := fmod(t * 0.6 + i * 0.37, 1.0)
				c.draw_arc(Vector2(bx, 420 - fase * 60), 4 + fase * 5, 0, TAU, 12, Color(0.8, 1, 0.6, 1.0 - fase), 2)
		"nuvens":
			for i in 8:
				var vx := fmod(i * 190.0 + t * 60, 1400.0) - 60
				c.draw_line(Vector2(vx, 200 + i * 40), Vector2(vx + 80, 200 + i * 40), Color(1, 1, 1, 0.35), 3)
	# chão
	c.draw_rect(Rect2(0, 334, 1280, 240), tm.chao)
	for i in 70:
		var x := fmod(i * 97.0, 1280.0)
		var y := 345 + fmod(i * 53.0, 205.0)
		c.draw_line(Vector2(x, y), Vector2(x + 3, y - 9), tm.tufo, 2)
		c.draw_line(Vector2(x + 5, y), Vector2(x + 7, y - 7), tm.tufo, 2)
	# plataformas
	_plataforma(c, Vector2(895, 352), Vector2(170, 36), tm.plat)
	_plataforma(c, Vector2(315, 515), Vector2(240, 46), tm.plat)


func _plataforma(c: Control, centro: Vector2, r: Vector2, cor: Color = Color("#8ccf78")) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(centro + Vector2(cos(a) * r.x, sin(a) * r.y))
	c.draw_colored_polygon(pts, cor)
	c.draw_polyline(pts, cor.darkened(0.35), 4, true)
	var pts2 := PackedVector2Array()
	for p in pts:
		pts2.append(centro + (p - centro) * 0.75)
	c.draw_colored_polygon(pts2, cor.lightened(0.15))


func _painel(pos: Vector2, tam: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = tam
	tela.add_child(p)
	return p


func _barra_hp() -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, 14)
	b.show_percentage = false
	return b


# =============================================================== batalha

func _iniciar(t: Array[Mistico], ini: Mistico) -> void:
	tela.show()
	var deck: Array = jogador.deck if jogador else Dados.config_cartas.deck_inicial_teste
	batalha = Batalha.new(t, ini, deck)
	var tema := _tema_cenario()
	_grad_ceu.set_color(0, tema.ceu0)
	_grad_ceu.set_color(1, tema.ceu1)
	batalha.evento.connect(func(txt, tipo): _fila.append({"tipo": "texto", "texto": txt, "cor": tipo}))
	batalha.golpe_acertou.connect(func(alvo_ini, valor, mult, hp, hpm): _fila.append({"tipo": "dano", "ini": alvo_ini, "valor": valor, "mult": mult, "hp": hp, "max": hpm}))
	batalha.troca.connect(func(i): _fila.append({"tipo": "troca", "i": i}))
	_hp_vis.jog = [batalha.mistico_ativo().hp, batalha.mistico_ativo().hp_max]
	_hp_vis.ini = [ini.hp, ini.hp_max]
	_atualizar()
	batalha.comecar()
	_tocar_fila()


## Executa uma ação do jogador e toca a fila de eventos gerada.
func _agir(acao: Callable) -> void:
	if _tocando or batalha == null:
		return
	acao.call()
	_tocar_fila()


func _tocar_fila() -> void:
	if _tocando:
		return
	_tocando = true
	_atualizar()
	while not _fila.is_empty():
		var ev: Dictionary = _fila.pop_front()
		match ev.tipo:
			"texto":
				_adicionar_log(ev.texto, ev.cor)
				if ev.texto.begins_with("—"):
					continue
				await get_tree().create_timer(RITMO * 0.6).timeout
			"dano":
				await _animar_dano(ev)
			"troca":
				arte_jog.especie_id = batalha.time[ev.i].especie_id
				_hp_vis.jog = [batalha.time[ev.i].hp, batalha.time[ev.i].hp_max]
				arte_jog.scale = Vector2(0.2, 0.2)
				arte_jog.pivot_offset = arte_jog.size / 2
				var tw := create_tween()
				tw.tween_property(arte_jog, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
				await tw.finished
		_atualizar()
	_tocando = false
	_atualizar()
	_verificar_fim()


func _animar_dano(ev: Dictionary) -> void:
	var alvo: ArteCriatura = arte_ini if ev.ini else arte_jog
	var atac: ArteCriatura = arte_jog if ev.ini else arte_ini
	# avanço do atacante
	var orig_a := atac.position
	var dir := (alvo.position - atac.position).normalized() * 40
	var tw := create_tween()
	tw.tween_property(atac, "position", orig_a + dir, 0.12)
	tw.tween_property(atac, "position", orig_a, 0.16)
	await get_tree().create_timer(0.12).timeout
	# tremor e flash no alvo
	var orig := alvo.position
	var tw2 := create_tween()
	for i in 4:
		tw2.tween_property(alvo, "position", orig + Vector2(10 if i % 2 == 0 else -10, 0), 0.04)
	tw2.tween_property(alvo, "position", orig, 0.04)
	alvo.modulate = Color(2, 2, 2)
	create_tween().tween_property(alvo, "modulate", Color.WHITE, 0.3)
	# número flutuante
	var n := Tema.label(str(ev.valor), 34 if ev.mult > 1 else 26, Color("#ffe066") if ev.mult > 1 else (Color("#b0b0c0") if ev.mult < 1 else Color.WHITE), true)
	n.position = alvo.position + Vector2(alvo.size.x * 0.45, alvo.size.y * 0.15)
	sobreposicao.add_child(n)
	var tw3 := create_tween().set_parallel()
	tw3.tween_property(n, "position:y", n.position.y - 60, 0.8)
	tw3.tween_property(n, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw3.chain().tween_callback(n.queue_free)
	# barra de HP animada
	var chave := "ini" if ev.ini else "jog"
	_hp_vis[chave] = [ev.hp, ev.max]
	var barra := hp_ini if ev.ini else hp_jog
	create_tween().tween_property(barra, "value", float(ev.hp), 0.35)
	if ev.hp <= 0:
		alvo.caido = true
	await get_tree().create_timer(RITMO).timeout


func _adicionar_log(texto: String, tipo: String) -> void:
	var cor: String = {"info": "#efeaff", "bom": "#7dffa0", "ruim": "#ff9d8f", "sistema": "#f2c14e"}.get(tipo, "#efeaff")
	_log_linhas.append("[color=%s]%s[/color]" % [cor, texto])
	while _log_linhas.size() > 3:
		_log_linhas.pop_front()
	log_lbl.text = "\n".join(_log_linhas)


func _atualizar() -> void:
	if batalha == null:
		return
	var a := batalha.mistico_ativo()
	var ini := batalha.inimigo
	if arte_jog.especie_id != a.especie_id and not _tocando:
		arte_jog.especie_id = a.especie_id
	if arte_ini.especie_id != ini.especie_id:
		arte_ini.especie_id = ini.especie_id
	arte_jog.caido = _hp_vis.jog[0] <= 0
	arte_ini.caido = _hp_vis.ini[0] <= 0
	nome_jog.text = a.nome_exibido()
	sub_jog.text = "Nv %d · PM %d" % [a.nivel, a.pm()]
	nome_ini.text = ini.nome
	sub_ini.text = "Nv %d · PM %d%s" % [ini.nivel, ini.pm(), "  · aprisionado" if batalha.aprisionado else ""]
	els_ini.text = "%s   ·   %s" % [_els(ini.elementos), ini.raridade.capitalize()]
	_barra(hp_jog, _hp_vis.jog[0], _hp_vis.jog[1], not _tocando)
	_barra(hp_ini, _hp_vis.ini[0], _hp_vis.ini[1], not _tocando)
	hp_txt_jog.text = "HP %d / %d   ·   %s" % [_hp_vis.jog[0], _hp_vis.jog[1], _els(a.elementos)]
	for c in marcadores.get_children():
		c.queue_free()
	for m in batalha.time:
		var o := Panel.new()
		o.custom_minimum_size = Vector2(16, 16)
		o.add_theme_stylebox_override("panel", Tema.caixa(Color("#555") if m.caido() else Tema.cor_elemento(m.elementos[0]), 8, Color.WHITE, 1, 0))
		marcadores.add_child(o)
	buffs_jog.text = _buffs(a)
	buffs_ini.text = _buffs(ini)

	for c in mana_orbes.get_children():
		c.queue_free()
	for i in batalha.mana_max:
		var o := Panel.new()
		o.custom_minimum_size = Vector2(13, 13)
		o.add_theme_stylebox_override("panel", Tema.caixa(Tema.MANA if i < batalha.mana else Color(1, 1, 1, 0.1), 7, Color(1, 1, 1, 0.3), 1, 0))
		mana_orbes.add_child(o)

	var c := batalha.carta()
	var rar_cor := {"comum": Color("#b8b2d6"), "incomum": Color("#6fd6a6"), "rara": Color("#5aa8ff"), "epica": Color("#c77dff")}
	var cid: String = batalha.carta_atual
	if cid != _carta_mostrada:
		_carta_mostrada = cid
		carta_vis.carta_id = cid
		if cid != "":
			carta_vis.virar_para_frente()
		else:
			carta_vis.virada = true
	carta_vis.apagada = cid == "" or batalha.carta_usada_no_turno
	if zoom_carta and zoom_carta.visible:
		zoom_carta.carta_id = cid
	if c.is_empty():
		carta_nome.text = "Deck vazio"
		carta_custo.text = ""
		carta_rar.text = ""
		carta_texto.text = "Você usou todas as cartas desta batalha."
		carta_painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 14, Tema.BORDA, 2))
	else:
		carta_nome.text = c.nome
		carta_custo.text = " %d " % c.custo
		carta_rar.text = String(c.raridade).to_upper()
		carta_texto.text = c.texto
		var rc: Color = rar_cor.get(c.raridade, Tema.OURO)
		carta_painel.add_theme_stylebox_override("panel", Tema.caixa(Color("#2b1f55"), 14, rc, 3))
		carta_rar.add_theme_color_override("font_color", rc)
	var livre := not _tocando
	btn_usar.disabled = not livre or not batalha.pode_usar_carta()
	btn_usar.text = "Carta já usada" if batalha.carta_usada_no_turno else ("Usar carta" if c.is_empty() or batalha.mana >= int(c.get("custo", 0)) else "Mana insuficiente")
	btn_descartar.disabled = not livre or c.is_empty() or batalha.descartes <= 0 or batalha.carta_usada_no_turno or not batalha.pode_agir()
	btn_descartar.text = "Descartar (%d)" % batalha.descartes
	deck_lbl.text = "Mana %d/%d (+%d)  ·  Deck %d" % [batalha.mana, batalha.mana_max, batalha.mana_por_turno, batalha.deck.size()]

	for n in caixa_golpes.get_children():
		n.queue_free()
	for i in a.golpes.size():
		var g: Dictionary = Dados.golpes[a.golpes[i]]
		var m := Dados.multiplicador(g.elemento, ini.elementos)
		var b := Tema.botao("%s\n%s · poder %d%s" % [g.nome, Dados.nome_elemento(g.elemento), g.poder, "  ▲ eficaz" if m > 1 else ("  ▼ fraco" if m < 1 else "")], func(): _agir(func(): batalha.jogador_golpe(i)))
		b.custom_minimum_size = Vector2(250, 76)
		var cor := Tema.cor_elemento(g.elemento)
		b.add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.55), 12, cor, 3))
		b.add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.4), 12, Tema.OURO, 3))
		b.disabled = not livre or not batalha.pode_agir()
		caixa_golpes.add_child(b)

	for n in caixa_troca.get_children():
		n.queue_free()
	var obrig := batalha.estado == Batalha.Estado.TROCA_OBRIGATORIA
	caixa_troca.add_child(Tema.label("ESCOLHA QUEM ENTRA" if obrig else "TROCAR", 13, Tema.OURO if obrig else Tema.TEXTO_SUAVE))
	for i in batalha.time.size():
		var m: Mistico = batalha.time[i]
		var b := Tema.botao("%s  %s" % [m.nome_exibido(), "caído" if m.caido() else "%d/%d" % [m.hp, m.hp_max]], func(): _agir(func(): batalha.jogador_trocar(i)))
		b.custom_minimum_size = Vector2(0, 30)
		b.add_theme_font_size_override("font_size", 14)
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			b.add_theme_stylebox_override(st, sb)
		b.disabled = not livre or i == batalha.ativo or m.caido() or not (batalha.pode_agir() or obrig)
		caixa_troca.add_child(b)
	aviso.text = "" if livre else "…"
	if livre and batalha.pode_agir():
		aviso.text = "Seu turno: use uma carta (opcional) e escolha um golpe ou troque."


func _barra(b: ProgressBar, hp: int, mx: int, aplicar_valor: bool) -> void:
	b.max_value = mx
	if aplicar_valor:
		b.value = hp
	var pct := float(hp) / maxf(1.0, mx)
	var cor := Color("#3ddc84") if pct > 0.5 else (Color("#ffc23d") if pct > 0.2 else Color("#ff4d4d"))
	b.add_theme_stylebox_override("fill", Tema.caixa(cor, 8, Color(0, 0, 0, 0), 0, 0))


# =============================================================== captura e fim

func _verificar_fim() -> void:
	match batalha.estado:
		Batalha.Estado.CAPTURA:
			_mostrar_captura()
		Batalha.Estado.CAPTURADO, Batalha.Estado.FUGIU, Batalha.Estado.DERROTA:
			_mostrar_fim()


func _janela(titulo: String) -> VBoxContainer:
	for c in sobreposicao.get_children():
		c.queue_free()
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.55)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	sobreposicao.add_child(veu)
	sobreposicao.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.position = Vector2(390, 170)
	p.size = Vector2(500, 300)
	sobreposicao.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t := Tema.label(titulo, 26, Tema.OURO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v


func _mostrar_captura() -> void:
	var v := _janela("%s está enfraquecido!" % batalha.inimigo.nome)
	v.add_child(Tema.label("Escolha um selo. Tentativas restantes: %d" % (int(Dados.config_cartas.captura_max_tentativas) - batalha.falhas_captura), 16, Tema.TEXTO_SUAVE))
	var tem_selo := false
	for sid in Dados.config_cartas.selos:
		var s: Dictionary = Dados.config_cartas.selos[sid]
		var qtd := jogador.inventario.quantidade("selo_" + sid) if jogador else 99
		var b := Tema.botao("%s   ×%d   ·   %d%% de chance" % [s.nome, qtd, roundi(batalha.chance_captura(sid) * 100)], func(): _tentar(sid))
		b.disabled = qtd <= 0
		tem_selo = tem_selo or qtd > 0
		v.add_child(b)
	v.add_child(Tema.botao("Deixar ir", func(): batalha.desistir_captura(); _mostrar_fim()))
	if not tem_selo:
		v.add_child(Tema.label("Você não tem selos!", 15, Tema.RUIM))


func _tentar(sid: String) -> void:
	if jogador:
		if not jogador.inventario.remover("selo_" + sid):
			return
	for c in sobreposicao.get_children():
		c.queue_free()
	# animação do selo balançando
	var selo := Panel.new()
	selo.size = Vector2(70, 70)
	selo.position = arte_ini.position + arte_ini.size / 2 - Vector2(35, 35)
	selo.pivot_offset = Vector2(35, 35)
	var cor: Color = {"cobre": Color("#c87533"), "prata": Color("#d8dde6"), "ouro": Color("#f2c14e")}[sid]
	selo.add_theme_stylebox_override("panel", Tema.caixa(cor, 35, Color.WHITE, 3, 0))
	sobreposicao.add_child(selo)
	arte_ini.visible = false
	var r := batalha.tentar_captura(sid)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(selo, "rotation", 0.35, 0.15)
		tw.tween_property(selo, "rotation", -0.35, 0.15)
		tw.tween_property(selo, "rotation", 0.0, 0.1)
		tw.tween_interval(0.25)
	await tw.finished
	selo.queue_free()
	if r == "capturado":
		_mostrar_fim()
	else:
		arte_ini.visible = r != "fugiu"
		_fila.clear()
		_adicionar_log("%s escapou do selo!" % batalha.inimigo.nome if r == "escapou" else "%s fugiu!" % batalha.inimigo.nome, "ruim")
		if r == "fugiu":
			_mostrar_fim()
		else:
			_mostrar_captura()


func _mostrar_fim() -> void:
	var titulo: String = {Batalha.Estado.CAPTURADO: "Captura!", Batalha.Estado.FUGIU: "Vitória", Batalha.Estado.DERROTA: "Derrota"}.get(batalha.estado, "Fim")
	var v := _janela(titulo)
	var txt := ""
	match batalha.estado:
		Batalha.Estado.CAPTURADO:
			txt = "%s entrou para o seu estábulo." % batalha.inimigo.nome
			var a := ArteCriatura.new()
			a.especie_id = batalha.inimigo.especie_id
			a.custom_minimum_size = Vector2(160, 140)
			v.add_child(a)
		Batalha.Estado.FUGIU:
			txt = "Você venceu, mas %s foi embora." % batalha.inimigo.nome
		Batalha.Estado.DERROTA:
			txt = "Seus Místicos caíram. Você volta para casa para se recuperar, sem perder itens."
	var l := Tema.label(txt, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(460, 0)
	v.add_child(l)
	v.add_child(Tema.botao("Continuar", _sair, true))


func _sair() -> void:
	if jogador:
		terminou.emit(batalha)
	else:
		for c in sobreposicao.get_children():
			c.queue_free()
		sobreposicao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arte_ini.visible = true
		arte_ini.caido = false
		batalha = null
		tela.hide()
		tela_escolha.show()
		_sortear_inimigo()


# =============================================================== util

func _els(els: Array) -> String:
	var n: Array = []
	for e in els:
		n.append(Dados.nome_elemento(e))
	return " / ".join(n)


func _buffs(m: Mistico) -> String:
	var nomes := {"buff_atk": "ATK ↑", "buff_def": "DEF ↑", "debuff_atk": "ATK ↓", "fusao": "Fusão"}
	var t: Array = []
	for k in m.buffs:
		var extra := (" " + Dados.nome_elemento(m.buffs[k].elemento)) if k == "fusao" else ""
		t.append("%s%s (%d)" % [nomes[k], extra, m.buffs[k].turnos])
	return "   ".join(t)


func _process(_dt: float) -> void:
	if _cenario_cv and is_instance_valid(_cenario_cv) and _cenario_cv.is_visible_in_tree():
		_cenario_cv.queue_redraw()


## Carta grande ao passar o mouse sobre a carta pequena.
func _mostrar_zoom_carta(mostrar: bool) -> void:
	if zoom_carta == null:
		zoom_carta = CartaVisual.new()
		zoom_carta.size = Vector2(240, 360)
		zoom_carta.position = Vector2(20, 190)
		zoom_carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zoom_carta.z_index = 20
		tela.add_child(zoom_carta)
	zoom_carta.visible = mostrar and batalha != null and batalha.carta_atual != ""
	if zoom_carta.visible:
		zoom_carta.carta_id = batalha.carta_atual
		zoom_carta.apagada = batalha.carta_usada_no_turno
		zoom_carta.scale = Vector2(0.9, 0.9)
		zoom_carta.pivot_offset = Vector2(0, zoom_carta.size.y)
		create_tween().tween_property(zoom_carta, "scale", Vector2.ONE, 0.12)
