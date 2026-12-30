extends Control
## Tela de batalha (GDD 5 e 12.3).
## - Com `jogador` definido: usa o time e os selos do inventário e emite `terminou`.
## - Sem jogador (F6 nesta cena): modo de teste com escolha livre de 3 Místicos.
## As regras ficam em Batalha; aqui só há apresentação. Os eventos entram numa
## fila e são tocados em sequência (texto, dano, tremor, barras) para dar ritmo.

signal terminou(batalha: Batalha)

const RITMO := 0.55
const RAR_COR := {"comum": Color("#b8b2d6"), "incomum": Color("#6fd6a6"), "rara": Color("#5aa8ff"), "epica": Color("#c77dff"), "suprema": Color("#ffd23d")}
## Visual (de efeitos_batalha) usado por cada efeito novo de carta de elemento.
const VISUAL_CARTA := {"chama": "buff_atk", "mare": "cura", "escudo": "buff_def", "vento": "buff_atk",
	"congelar": "debuff_atk", "dreno": "cura", "veneno": "debuff_atk", "supremo": "fusao"}

var jogador: Jogador
var time_inicial: Array[Mistico] = []
var inimigo_inicial: Mistico
var local := "Bosque"
var fundo := ""  # cenário escolhido por quem abriu a luta (arte/batalha/<fundo>.png)
var guiada := false  # primeira batalha do jogo, com dicas na tela
var amigavel := false  # selvagem comum: golpe do inimigo tira no máximo 1/3 da vida
var fases: Array = []  # chefe de saga (core/sagas.gd)
var chefe_saga := {}  # {abertura, fundo}: luta de história, sem captura no fim
var dourado := false  # Alfa da Invasão Dourada: círculo e nome em ouro
var alfa := false  # Selvagem Alfa (core/alfa.gd): golpe carregado, prêmio triplo
var facil := false  # fraco demais: botão "Vencer já"
var btn_defender: Button
var btn_vencer: Button
var _circ := {}  # círculos rúnicos do chão ("ini" e "jog")
var dica_guiada: PanelContainer
var dica_guiada_lbl: Label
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
var estrela_jog: Label
var estrela_ini: Label
var sub_jog: Label
var sub_ini: Label
var hp_jog: ProgressBar
var hp_ini: ProgressBar
var hp_txt_jog: Label
var marcadores: HBoxContainer
var buffs_jog: RichTextLabel
var buffs_ini: RichTextLabel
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
var btn_fugir: Button
var btn_vel: Button
var btn_auto: Button
var perigo_lbl: Label
var resumo: ResumoBatalha
## Auto: o jogo escolhe por você. Fica ligado entre um encontro e outro até desligar (não vai para o save).
static var auto_ligado := false
var _ts_base := 1.0  # Engine.time_scale antes de tocar a fila (o ×2 e o ×3 multiplicam em cima)
var _previa := {}  # previsão do golpe sob o mouse: pisca na barra de HP do inimigo
var _previa_cv: Control
var deck_lbl: Label
var caixa_golpes: HBoxContainer
var caixa_troca: VBoxContainer
var log_lbl: RichTextLabel
var aviso: Label
var sobreposicao: Control
var _log_linhas: Array = []
# efeitos visuais (EfeitosBatalha): ambiente atrás das criaturas, golpes na frente, carta voando no topo
var camada_amb: Control
var camada_fx: Control
var camada_topo: Control
var _amb: CPUParticles2D
var _ultimo_el := ""
var palco: Control  # J3: céu, cenário, criaturas e efeitos; a câmera de cinema mexe só nele (não nos painéis)
var _cam_tw: Tween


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
	palco = Control.new()
	palco.size = Vector2(1280, 720)
	palco.pivot_offset = Vector2(640, 360)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(palco)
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
	palco.add_child(ceu)
	var cenario := Control.new()
	cenario.size = Vector2(1280, 720)
	cenario.draw.connect(func(): _desenhar_cenario(cenario))
	palco.add_child(cenario)
	_cenario_cv = cenario
	camada_amb = _camada(palco)

	arte_ini = ArteCriatura.new()
	arte_ini.position = Vector2(770, 148)  # as altas não podem entrar atrás do painel de vida
	arte_ini.size = Vector2(250, 250)
	palco.add_child(arte_ini)
	arte_jog = ArteCriatura.new()
	arte_jog.costas = true
	arte_jog.position = Vector2(150, 200)
	arte_jog.size = Vector2(330, 330)
	palco.add_child(arte_jog)
	for a in [arte_ini, arte_jog]:
		a.material = EfeitosBatalha.material_dissolver()
	camada_fx = _camada(palco)

	# painel do inimigo (topo direito)
	var pi := _painel(Vector2(840, 18), Vector2(420, 96))
	var vi := VBoxContainer.new()
	pi.add_child(vi)
	var hi := HBoxContainer.new()
	vi.add_child(hi)
	nome_ini = Tema.label("", 22, Tema.TEXTO, true)
	hi.add_child(nome_ini)
	estrela_ini = Tema.label(" ★", 22, Tema.OURO, true)  # Cintilante
	hi.add_child(estrela_ini)
	var esp_i := Control.new()
	esp_i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hi.add_child(esp_i)
	sub_ini = Tema.label("", 15, Tema.TEXTO_SUAVE)
	hi.add_child(sub_ini)
	hp_ini = _barra_hp()
	vi.add_child(_trilha(hp_ini))
	var hi2 := HBoxContainer.new()
	vi.add_child(hi2)
	els_ini = Tema.label("", 14, Tema.TEXTO_SUAVE)
	els_ini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hi2.add_child(els_ini)
	buffs_ini = _rotulo_estados()
	vi.add_child(buffs_ini)
	perigo_lbl = Tema.label("", 14, Color("#ffb0a0"))
	perigo_lbl.tooltip_text = "O golpe mais perigoso que ele pode usar agora em quem está em campo. Às vezes ele varia."
	perigo_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	vi.add_child(perigo_lbl)
	_previa_cv = Control.new()  # pedaço da barra que o golpe apontado deve tirar
	_previa_cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	_previa_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_previa_cv.draw.connect(_desenhar_previa)
	_trilha(hp_ini).add_child(_previa_cv)
	arte_ini.gui_input.connect(_toque_na_criatura.bind(false))
	arte_jog.gui_input.connect(_toque_na_criatura.bind(true))

	# painel do jogador (topo esquerdo)
	var pj := _painel(Vector2(20, 18), Vector2(420, 118))
	var vj := VBoxContainer.new()
	pj.add_child(vj)
	var hj := HBoxContainer.new()
	vj.add_child(hj)
	nome_jog = Tema.label("", 22, Tema.TEXTO, true)
	hj.add_child(nome_jog)
	estrela_jog = Tema.label(" ★", 22, Tema.OURO, true)  # Cintilante
	hj.add_child(estrela_jog)
	var esp_j := Control.new()
	esp_j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hj.add_child(esp_j)
	sub_jog = Tema.label("", 15, Tema.TEXTO_SUAVE)
	hj.add_child(sub_jog)
	hp_jog = _barra_hp()
	vj.add_child(_trilha(hp_jog))
	var hj2 := HBoxContainer.new()
	vj.add_child(hj2)
	hp_txt_jog = Tema.label("", 14, Tema.TEXTO_SUAVE)
	hp_txt_jog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hj2.add_child(hp_txt_jog)
	marcadores = HBoxContainer.new()
	hj2.add_child(marcadores)
	buffs_jog = _rotulo_estados()
	vj.add_child(buffs_jog)

	# registro (texto da ação atual)
	var pl := _painel(Vector2(20, 150), Vector2(420, 0))
	pl.add_theme_stylebox_override("panel", Tema.caixa(Color(0, 0, 0, 0.32), 12))
	log_lbl = RichTextLabel.new()
	log_lbl.bbcode_enabled = true
	log_lbl.fit_content = true
	log_lbl.custom_minimum_size = Vector2(390, 0)
	log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	log_lbl.scroll_active = false
	log_lbl.add_theme_font_size_override("normal_font_size", 14)
	log_lbl.add_theme_constant_override("outline_size", 4)
	log_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	pl.add_child(log_lbl)

	# barra inferior
	var base := _painel(Vector2(0, 560), Vector2(1280, 160))
	base.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 0, Tema.BORDA, 0, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	base.add_child(h)

	# carta
	carta_painel = PanelContainer.new()
	carta_painel.custom_minimum_size = Vector2(316, 136)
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
	carta_rar = Tema.label("", 14, Tema.TEXTO_SUAVE)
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
	btn_usar = Tema.botao("Usar carta", _usar_carta, true)
	vb.add_child(btn_usar)
	btn_descartar = Tema.botao("Descartar", func(): _agir(func(): batalha.descartar_carta()))
	vb.add_child(btn_descartar)
	if not guiada:  # na primeira batalha (guiada) não dá para fugir
		btn_fugir = Tema.botao_sair("Fugir", func():
			if batalha and batalha.estado == Batalha.Estado.CAPTURA:  # na captura: deixa ir e sai
				batalha.desistir_captura()
				_mostrar_fim()
			elif batalha and batalha.fugir():
				_verificar_fim())
		btn_fugir.custom_minimum_size = Vector2(120, 40)
		btn_fugir.position = Vector2(1146, 506)
		btn_fugir.focus_mode = Control.FOCUS_NONE
		btn_fugir.tooltip_text = "Sai da batalha sem recompensa"
		tela.add_child(btn_fugir)
	if alfa:
		btn_defender = Tema.botao("Defender", func(): _agir(func(): batalha.defender()), true)
		btn_defender.tooltip_text = "Gasta a vez para segurar o golpe que o Alfa está preparando (tecla D). O Auto não defende."
	elif facil:
		btn_vencer = Tema.botao("Vencer já", func(): _agir(func(): batalha.vencer_ja()), true)
		btn_vencer.tooltip_text = "Ele é fraco demais para o seu time: mesmo Aço e Pó, metade do XP (tecla J)."
	for bt in [btn_defender, btn_vencer]:
		if bt:
			bt.custom_minimum_size = Vector2(150, 40)
			bt.position = Vector2(820, 506)
			bt.focus_mode = Control.FOCUS_NONE
			tela.add_child(bt)
	btn_vel = Tema.botao("", _trocar_velocidade)
	btn_vel.custom_minimum_size = Vector2(58, 40)
	btn_vel.position = Vector2(1080, 506)
	btn_vel.focus_mode = Control.FOCUS_NONE
	btn_vel.tooltip_text = "Velocidade da batalha (tecla V)"
	tela.add_child(btn_vel)
	if not guiada:
		btn_auto = Tema.botao("Auto", _alternar_auto)
		btn_auto.custom_minimum_size = Vector2(92, 40)
		btn_auto.position = Vector2(980, 506)
		btn_auto.focus_mode = Control.FOCUS_NONE
		btn_auto.tooltip_text = "O jogo escolhe os golpes e as cartas por você até desligar (tecla R). A captura continua sendo sua."
		tela.add_child(btn_auto)
	_pintar_controles()
	deck_lbl = Tema.label("", 14, Tema.TEXTO_SUAVE)
	vb.add_child(deck_lbl)

	var vg := VBoxContainer.new()
	vg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(vg)
	vg.add_child(Tema.label("GOLPES", 14, Tema.TEXTO_SUAVE))
	caixa_golpes = HBoxContainer.new()
	caixa_golpes.add_theme_constant_override("separation", 10)
	vg.add_child(caixa_golpes)
	aviso = Tema.label("", 15, Tema.OURO)
	# sem quebrar a linha, o aviso longo empurrava a coluna TROCAR para fora da tela
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size = Vector2(120, 0)
	vg.add_child(aviso)

	caixa_troca = VBoxContainer.new()
	caixa_troca.custom_minimum_size = Vector2(250, 0)
	caixa_troca.clip_contents = true
	h.add_child(caixa_troca)

	camada_topo = _camada()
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
		"fantasma": {"ceu0": Color("#1a1230"), "ceu1": Color("#8f7fc4"), "monte": Color("#2d2348"), "colina": Color("#3d3160"), "chao": Color("#4a3d70"), "tufo": Color("#372c56"), "plat": Color("#7d6cb0"), "deco": "bolhas"},
		"dragao": {"ceu0": Color("#2a1030"), "ceu1": Color("#e08a7a"), "monte": Color("#4a2440"), "colina": Color("#6a3a4a"), "chao": Color("#8a5a5a"), "tufo": Color("#6f4348"), "plat": Color("#b98078"), "deco": "brasas"},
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
	if fundo != "":
		el = fundo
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
		if Config.efeitos_completos():
			# fundo vivo: o quadro desliza devagar atrás das criaturas e plataformas (parallax leve)
			var tp := Time.get_ticks_msec() / 1000.0
			var off := Vector2(sin(tp * 0.13) * 10.0, sin(tp * 0.21) * 4.0)
			c.draw_texture_rect(pintura, Rect2(off - Vector2(16, 9), Vector2(1312, 738)), false)
		else:
			c.draw_texture_rect(pintura, Rect2(0, 0, 1280, 720), false)
		var base: Color = tm.plat
		base.a = 0.55
		_plataforma(c, Vector2(895, 380), Vector2(170, 36), base)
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
	_plataforma(c, Vector2(895, 380), Vector2(170, 36), tm.plat)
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


func _camada(pai: Control = null) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(pai if pai else tela).add_child(c)
	if pai:
		c.size = pai.size
	return c


## J3: câmera de cinema na batalha comum. Aproxima o palco de um ponto sem nunca mostrar a borda
## e sem prender a fila (tween solto). Desligada com animações reduzidas ou efeitos simples.
func _camera(foco: Vector2, zoom: float, dur := 0.3) -> void:
	if palco == null or not Config.animacoes_completas() or not Config.efeitos_completos():
		return
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	var folga := Vector2(640, 360) * (zoom - 1.0)
	var pos := (-(foco - Vector2(640, 360)) * (zoom - 1.0)).clamp(-folga, folga)
	_cam_tw = create_tween().set_parallel()
	_cam_tw.tween_property(palco, "scale", Vector2(zoom, zoom), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tw.tween_property(palco, "position", pos, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _camera_volta(dur := 0.45) -> void:
	if palco == null:
		return
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	if palco.scale == Vector2.ONE and palco.position == Vector2.ZERO:
		return
	_cam_tw = create_tween().set_parallel()
	_cam_tw.tween_property(palco, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(palco, "position", Vector2.ZERO, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _painel(pos: Vector2, tam: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = tam
	tela.add_child(p)
	return p


## Barra de HP com trilha branca por trás: no dano, a barra cai na hora e a trilha desce
## devagar, mostrando quanto foi perdido.
func _barra_hp() -> ProgressBar:
	var trilha := ProgressBar.new()
	trilha.custom_minimum_size = Vector2(0, 14)
	trilha.show_percentage = false
	trilha.add_theme_stylebox_override("fill", Tema.caixa(Color(1, 1, 1, 0.85), 8, Color(0, 0, 0, 0), 0, 0))
	var b := ProgressBar.new()
	b.show_percentage = false
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	b.set_meta("trilha", trilha)
	trilha.add_child(b)
	return b


func _trilha(b: ProgressBar) -> ProgressBar:
	return b.get_meta("trilha")


# =============================================================== batalha

func _iniciar(t: Array[Mistico], ini: Mistico) -> void:
	if not terminou.is_connected(_limpar_bonus):
		terminou.connect(_limpar_bonus)
	tela.show()
	var deck: Array = jogador.deck if jogador else Dados.config_cartas.deck_inicial_teste
	batalha = Batalha.new(t, ini, deck)
	batalha.amigavel = amigavel
	batalha.alfa = alfa
	batalha.facil = facil
	batalha.fases = fases.duplicate(true)
	batalha.sem_captura = not chefe_saga.is_empty()
	batalha.abertura = String(chefe_saga.get("abertura", ""))
	if alfa:
		batalha.abertura = "Um %s ALFA apareceu! Quando ele juntar força, defenda." % ini.nome
	if jogador:
		for m in t:
			m.bonus_esp = Espiritos.bonus_criatura(jogador, m)
		batalha.bonus_captura = Captura.bonus_do_mago(jogador)
		Atributos.aplicar_batalha(jogador, batalha)
		if not guiada:
			Armadura.aplicar_batalha(jogador, batalha)
		batalha.talentos_jog = Talentos.efeitos_batalha(jogador)
	if guiada:
		batalha.guiada = true
		# a primeira carta é a Fúria Arcana, para ensinar a usar carta logo no 1º turno
		var i := batalha.deck.find("furia_arcana")
		if i > 0:
			batalha.deck.remove_at(i)
			batalha.deck.push_front("furia_arcana")
		_montar_dica_guiada()
	var tema := _tema_cenario()
	_grad_ceu.set_color(0, tema.ceu0)
	_grad_ceu.set_color(1, tema.ceu1)
	resumo = ResumoBatalha.new(batalha)
	batalha.evento.connect(func(txt, tipo): _fila.append({"tipo": "texto", "texto": txt, "cor": tipo}))
	batalha.golpe_elemento.connect(func(el, _alvo_ini): _ultimo_el = el)
	batalha.golpe_acertou.connect(func(alvo_ini, valor, mult, hp, hpm): _fila.append({"tipo": "dano", "ini": alvo_ini, "valor": valor, "mult": mult, "hp": hp, "max": hpm, "el": _ultimo_el,
		"especial": int(batalha.ultimo_golpe.get("poder", 0)) >= PODER_ESPECIAL or batalha.ultimo_golpe.get("assinatura", false),
		"supremo": batalha.ultimo_golpe.get("supremo", false), "gid": String(batalha.ultimo_golpe.get("_id", "")),
		"nome": String(batalha.ultimo_golpe.get("nome", "")), "lendario": batalha.ultimo_golpe.get("lendario", false),
		"assin": batalha.ultimo_golpe.get("assinatura", false),
		"gtipo": String(batalha.ultimo_golpe.get("tipo", "projetil")), "i": int(batalha.ultimo_golpe.get("_i", 0)),
		"n": int(batalha.ultimo_golpe.get("_n", 1)), "tique": batalha.ultimo_golpe.get("tique", false),
		"anim": String(batalha.ultimo_golpe.get("anim", "varre")), "critico": batalha.ultimo_golpe.get("_critico", false)}))
	batalha.golpe_carregando.connect(func(do_jog, el): _fila.append({"tipo": "carregando", "jog": do_jog, "el": el}))
	batalha.golpe_suporte.connect(func(m, g): _fila.append({"tipo": "apoio", "jog": m != batalha.inimigo, "el": String(g.elemento), "nome": String(g.nome)}))
	batalha.hp_mudou.connect(func(alvo_ini, valor, hp, hpm): _fila.append({"tipo": "hp", "ini": alvo_ini, "valor": valor, "hp": hp, "max": hpm}))
	batalha.troca.connect(func(i): _fila.append({"tipo": "troca", "i": i}))
	_hp_vis.jog = [batalha.mistico_ativo().hp, batalha.mistico_ativo().hp_max]
	_hp_vis.ini = [ini.hp, ini.hp_max]
	_atualizar()
	_preparar_ambiente()
	Som.entrar(self, "batalha_selvagem")
	Som.voz_de(ini)
	_entrada(arte_ini, ini.elementos[0])
	_entrada(arte_jog, batalha.mistico_ativo().elementos[0])
	if ini.cintilante:
		arte_ini.brilhar()
	batalha.comecar()
	if ini.cintilante:  # depois de "Um ... selvagem apareceu!"
		_fila.insert(mini(1, _fila.size()), {"tipo": "texto", "texto": "Um Místico Cintilante apareceu!", "cor": "sistema"})
	if Captura.lendaria(ini) and chefe_saga.is_empty():
		_fila.insert(mini(1, _fila.size()), {"tipo": "texto", "texto": "É uma LENDÁRIA! Com Selo de Ouro e fruta ela quase nunca foge.", "cor": "sistema"})
	_tocar_fila()


## Executa uma ação do jogador e toca a fila de eventos gerada.
func _agir(acao: Callable) -> void:
	if _tocando or batalha == null:
		return
	_previa = {}
	FichaBatalha.fechar(tela)
	acao.call()
	_tocar_fila()


func _tocar_fila() -> void:
	if _tocando:
		return
	_tocando = true
	_ts_base = Engine.time_scale
	Engine.time_scale = _ts_base * Config.velocidade_batalha()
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
				arte_jog.de_mistico(batalha.time[ev.i])
				arte_jog.set_meta("m", batalha.time[ev.i])
				_hp_vis.jog = [batalha.time[ev.i].hp, batalha.time[ev.i].hp_max]
				arte_jog.caido = false
				if _circ.has("jog") and is_instance_valid(_circ.jog):
					_circ.jog.set_meta("cor", Tema.cor_elemento(String(batalha.time[ev.i].elementos[0])))
				Som.voz_de(batalha.time[ev.i])
				await _entrada(arte_jog, batalha.time[ev.i].elementos[0]).finished
			"carta":
				await _animar_carta(ev)
			"hp":
				await _animar_cura(ev)
			"carregando":
				await _animar_carregando(ev)
			"apoio":
				await _animar_apoio(ev)
		_atualizar()
	_tocando = false
	Engine.time_scale = _ts_base
	_atualizar()
	_verificar_fim()
	_passo_auto()


## Auto ligado: espera um instante (dá tempo de desligar) e faz a próxima jogada.
func _passo_auto() -> void:
	if not auto_ligado or guiada or batalha == null or not (batalha.pode_agir() or batalha.estado == Batalha.Estado.TROCA_OBRIGATORIA):
		return
	await get_tree().create_timer(0.3 / Config.velocidade_batalha()).timeout
	if auto_ligado and not _tocando and batalha and (batalha.pode_agir() or batalha.estado == Batalha.Estado.TROCA_OBRIGATORIA):
		_agir(func(): batalha.acao_automatica())


func _alternar_auto() -> void:
	auto_ligado = not auto_ligado
	Som.efeito("ui_clique")
	_pintar_controles()
	if not _tocando:
		_passo_auto()


func _trocar_velocidade() -> void:
	Config.definir_velocidade_batalha(Config.velocidade_batalha() % 3 + 1)
	Som.efeito("ui_clique")
	if _tocando:
		Engine.time_scale = _ts_base * Config.velocidade_batalha()
	_pintar_controles()


func _pintar_controles() -> void:
	btn_vel.text = "×%d" % Config.velocidade_batalha()
	btn_vel.add_theme_color_override("font_color", Tema.OURO if Config.velocidade_batalha() > 1 else Color.WHITE)
	if btn_auto:
		btn_auto.add_theme_stylebox_override("normal", Tema.caixa(Color("#8a5a00") if auto_ligado else Color("#2b1f55"), 12, Tema.OURO if auto_ligado else Color("#6a58b0"), 2))
		btn_auto.text = "Auto: sim" if auto_ligado else "Auto"
		btn_auto.add_theme_font_size_override("font_size", 14 if auto_ligado else 17)


func _exit_tree() -> void:
	if _tocando:  # saiu no meio de uma animação: a velocidade do jogo volta ao normal
		Engine.time_scale = _ts_base


## Toque na criatura: ficha com fraquezas, golpes e estados.
func _toque_na_criatura(ev: InputEvent, do_jogador: bool) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or batalha == null or _tocando:
		return
	if not (batalha.pode_agir() or batalha.estado == Batalha.Estado.TROCA_OBRIGATORIA):
		return
	if not FichaBatalha.fechar(tela):
		FichaBatalha.abrir(tela, batalha.mistico_ativo() if do_jogador else batalha.inimigo, do_jogador, "", -1 if do_jogador else _pm_ini())


## Atalhos: 1 a 4 golpes, C carta, V velocidade, R automático, Esc fecha a ficha.
func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo) or batalha == null or not tela.visible or sobreposicao.mouse_filter == Control.MOUSE_FILTER_STOP:
		return
	var k: int = ev.physical_keycode
	if k == KEY_V:
		_trocar_velocidade()
	elif k == KEY_R and btn_auto:
		_alternar_auto()
	elif k == KEY_ESCAPE and FichaBatalha.fechar(tela):
		pass
	elif k == KEY_D and btn_defender and not btn_defender.disabled:
		btn_defender.pressed.emit()
	elif k == KEY_J and btn_vencer and not btn_vencer.disabled:
		btn_vencer.pressed.emit()
	elif k == KEY_C and not btn_usar.disabled:
		_usar_carta()
	elif k >= KEY_1 and k <= KEY_4:
		var bs := caixa_golpes.get_children().filter(func(n): return n is BotaoGolpe and not n.is_queued_for_deletion())
		var i := k - KEY_1
		if i < bs.size() and not bs[i].disabled:
			bs[i].pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _desenhar_previa() -> void:
	if _previa.is_empty() or int(_previa.get("media", 0)) <= 0:
		return
	var mx := maxf(1.0, float(_hp_vis.ini[1]))
	var fim := clampf(float(_hp_vis.ini[0]) / mx, 0.0, 1.0) * _previa_cv.size.x
	var ini := clampf(float(_hp_vis.ini[0] - int(_previa.media)) / mx, 0.0, 1.0) * _previa_cv.size.x
	var br := 0.45 + 0.4 * sin(Time.get_ticks_msec() / 110.0)
	_previa_cv.draw_rect(Rect2(ini, 1, maxf(2.0, fim - ini), _previa_cv.size.y - 2), Color(1.0, 0.95, 0.75, br))
	_previa_cv.draw_rect(Rect2(ini, 0, 2, _previa_cv.size.y), Tema.OURO)


## O golpe que derruba o selvagem: câmera colada nele e um instante de câmera lenta.
func _golpe_final(alvo: ArteCriatura) -> void:
	if not Config.efeitos_completos() or not Config.animacoes_completas():
		return
	_camera(_centro(alvo), 1.24, 0.18)
	_texto_flutuante(alvo, "GOLPE FINAL!", Tema.OURO, 34)
	Engine.time_scale = _ts_base * 0.3
	await get_tree().create_timer(0.45, true, false, true).timeout
	Engine.time_scale = _ts_base * Config.velocidade_batalha()
	_camera_volta(0.6)


## Cura (carta, maré, dreno): número verde subindo e a barra enchendo.
func _animar_cura(ev: Dictionary) -> void:
	Som.efeito("cura")
	var alvo: ArteCriatura = arte_ini if ev.ini else arte_jog
	var chave := "ini" if ev.ini else "jog"
	_hp_vis[chave] = [ev.hp, ev.max]
	var barra := hp_ini if ev.ini else hp_jog
	create_tween().tween_property(barra, "value", float(ev.hp), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_trilha(barra).value = maxf(_trilha(barra).value, float(ev.hp))
	var n := Tema.label("+%d" % ev.valor, 34, Color("#7dffa0"), true)
	n.add_theme_constant_override("outline_size", 6)
	n.add_theme_color_override("font_outline_color", Color("#0f3a24"))
	n.position = alvo.position + Vector2(alvo.size.x * 0.4, alvo.size.y * 0.2)
	sobreposicao.add_child(n)
	var tw := create_tween().set_parallel()
	tw.tween_property(n, "position:y", n.position.y - 50, 0.9)
	tw.tween_property(n, "modulate:a", 0.0, 0.5).set_delay(0.5)
	tw.chain().tween_callback(n.queue_free)
	if Config.efeitos_completos():
		EfeitosBatalha.luz(camada_fx, "brilho", _centro(alvo), Color("#5fe08a", 0.5), 120, 320, 0.6, true)
	await get_tree().create_timer(0.45).timeout


## Golpe supremo, parte 1: a tela escurece quase toda, a câmera vai no atacante, uma aura
## gigante sobe e o céu da arena ganha raios girando. Retorna o véu escuro (some no fim).
func _carga_suprema(atac: ArteCriatura, alvo: ArteCriatura, el: String, completo: bool, anim := "varre") -> ColorRect:
	Som.efeito("supremo")
	Som.voz_de(atac.get_meta("m", null) if atac.has_meta("m") else (batalha.inimigo if atac == arte_ini else batalha.mistico_ativo()), 2.0, 0.8)
	var escuro := ColorRect.new()
	escuro.color = Color(0.01, 0.0, 0.04, 0.0)
	escuro.size = Vector2(1280, 720)
	escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_amb.add_child(escuro)
	var cor := Tema.cor_elemento(el)
	var c := _centro(atac)
	var tw := create_tween().set_parallel()
	tw.tween_property(escuro, "color:a", 0.86 if completo else 0.6, 0.3)
	if not completo:
		EfeitosBatalha.luz(camada_fx, "brilho", c, Color(cor, 0.8), 100, 420, 0.6, true)
		await get_tree().create_timer(0.45).timeout
		return escuro
	tela.pivot_offset = c
	tw.tween_property(tela, "scale", Vector2(1.22, 1.22), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# aura gigante em duas ondas e raios enormes atrás do atacante
	EfeitosBatalha.aura(camada_amb, _base(atac), c, el, 1.1)
	EfeitosBatalha.luz(camada_amb, "raios", c, Color(cor.lightened(0.3), 0.9), 200, 1500, 1.6, true, 1.2)
	EfeitosBatalha.luz(camada_amb, "brilho", c, Color(cor, 0.9), 120, 900, 1.4, true)
	for i in 3:
		get_tree().create_timer(0.2 + i * 0.25).timeout.connect(func():
			EfeitosBatalha.luz(camada_amb, "anel", _base(atac), Color(cor.lightened(0.4), 0.9), 60, 900, 0.7, true, 0.0, 0.32))
	EfeitosBatalha.particulas(camada_amb, _base(atac), {"m": "brilho", "qtd": 70, "vida": 1.3, "dir": Vector2.UP, "abertura": 40.0,
		"vel": [260, 620], "raio": 90.0, "escala": [0.15, 0.4], "add": true, "cores": [Color.WHITE, cor, Color(cor, 0)]})
	await get_tree().create_timer(1.0).timeout
	# a câmera corre do atacante para o alvo enquanto o golpe atravessa a tela
	tela.pivot_offset = Vector2(640, 360)
	create_tween().tween_property(tela, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var ca := _centro(alvo)
	var forma: String = EfeitosBatalha.FORMA.get(el, "brilho")
	match anim:
		"ceu":  # um astro gigante do elemento cai do céu sobre o alvo
			var topo := Vector2(ca.x - 260, -220)
			EfeitosBatalha.luz(camada_fx, "raios", Vector2(ca.x, 0), Color(cor.lightened(0.3), 0.8), 300, 1400, 0.9, true, 0.8)
			var dur_c := EfeitosBatalha.projetil(camada_fx, topo, ca, el, 4.0)
			EfeitosBatalha.particulas(camada_fx, topo, {"m": forma, "qtd": 50, "vida": 0.9, "dir": (ca - topo).normalized(), "abertura": 12.0,
				"vel": [700, 1100], "raio": 80.0, "escala": [0.6, 1.3], "cores": [Color.WHITE, cor, Color(cor, 0)]})
			await get_tree().create_timer(dur_c).timeout
		"chao":  # o elemento irrompe do chão numa coluna enorme
			var b := _base(alvo)
			for i in 3:
				EfeitosBatalha.luz(camada_fx, "anel", b, Color(cor.lightened(0.2 * i), 0.9), 80, 1100 - i * 200, 0.6, true, 0.0, 0.3)
			await get_tree().create_timer(0.3).timeout
			EfeitosBatalha.luz(camada_fx, "brilho", b + Vector2(0, -300), Color(cor, 0.85), 400, 900, 0.9, true, 0.0, 2.6)
			EfeitosBatalha.particulas(camada_fx, b, {"m": forma, "qtd": 90, "vida": 1.0, "dir": Vector2.UP, "abertura": 10.0,
				"vel": [900, 1500], "raio": 120.0, "escala": [0.7, 1.6], "amort": [200, 400], "cores": [Color.WHITE, cor, Color(cor, 0)]})
			EfeitosBatalha.particulas(camada_fx, b, {"m": "lasca", "qtd": 30, "vida": 1.1, "dir": Vector2.UP, "abertura": 60.0,
				"vel": [400, 900], "grav": Vector2(0, 1200), "escala": [0.3, 0.6], "cores": [cor.darkened(0.2), cor.darkened(0.6)]})
			await get_tree().create_timer(0.25).timeout
		_:  # varre a tela inteira, da esquerda para a direita
			var faixa := EfeitosBatalha.luz(camada_fx, "risco", Vector2(-200, ca.y), Color(cor.lightened(0.3), 0.95), 1400, 1600, 0.7, true, 0.0, 0.55)
			create_tween().tween_property(faixa, "position:x", 1500.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			var dur := EfeitosBatalha.projetil(camada_fx, c, ca, el, 3.0)
			EfeitosBatalha.particulas(camada_fx, Vector2(-40, ca.y), {"m": forma, "qtd": 70, "vida": 0.9, "dir": Vector2.RIGHT, "abertura": 14.0,
				"vel": [1200, 1900], "raio": 160.0, "escala": [0.6, 1.4], "cores": [Color.WHITE, cor, Color(cor, 0)]})
			await get_tree().create_timer(dur).timeout
	return escuro


## Golpe supremo, parte 2: o impacto ocupa a tela inteira, câmera lenta de 0,3 s e flash branco.
func _impacto_supremo(centro: Vector2, el: String, completo: bool, anim := "varre") -> void:
	Som.efeito("bau_estouro", 2.0, 0.8)
	var cor := Tema.cor_elemento(el)
	# flash bem curto: um lampejo claro e logo a COR DO ELEMENTO domina a tela
	var flash := ColorRect.new()
	flash.color = Color(cor.lightened(0.6), 0.75 if completo else 0.4)
	flash.size = Vector2(1280, 720)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_topo.add_child(flash)
	var tf0 := create_tween().set_ignore_time_scale(true)
	tf0.tween_property(flash, "color", Color(cor.darkened(0.1), 0.42 if completo else 0.2), 0.06)
	tf0.tween_property(flash, "color:a", 0.0, 0.4 if completo else 0.18)
	get_tree().create_timer(0.9).timeout.connect(flash.queue_free)
	if not completo:
		EfeitosBatalha.impacto(camada_fx, centro, el, 2.0)
		await get_tree().create_timer(0.12).timeout
		return
	# o alvo vira silhueta escura contra a explosão colorida
	var alvo_s: ArteCriatura = arte_ini if centro.distance_to(_centro(arte_ini)) < centro.distance_to(_centro(arte_jog)) else arte_jog
	alvo_s.modulate = Color(0.06, 0.04, 0.1)
	# o pico tem a forma do estilo do supremo; a explosão fica ATRÁS da silhueta do alvo
	var forma: String = EfeitosBatalha.FORMA.get(el, "brilho")
	var base := _base(alvo_s)
	EfeitosBatalha.impacto(camada_amb, centro, el, 1.6)
	match anim:
		"ceu":  # pilar de luz que desce do céu e cratera no chão
			var pilar := EfeitosBatalha.luz(camada_amb, "risco", Vector2(centro.x, centro.y - 300), Color(cor.lightened(0.25), 0.95), 1300, 1500, 1.1, true, 0.0, 0.42)
			pilar.rotation = PI / 2
			for i in 3:
				EfeitosBatalha.luz(camada_amb, "anel", base, Color(cor.lightened(0.2 * i), 0.9), 120, 1500 - i * 300, 0.9, true, 0.0, 0.26)
			EfeitosBatalha.particulas(camada_fx, Vector2(centro.x, -40), {"m": forma, "qtd": 60, "vida": 0.9, "dir": Vector2.DOWN, "abertura": 18.0,
				"vel": [900, 1500], "raio": 160.0, "escala": [0.5, 1.2], "cores": [cor.lightened(0.5), cor, Color(cor, 0)]})
			EfeitosBatalha.particulas(camada_fx, base, {"m": "lasca", "qtd": 40, "vida": 1.2, "dir": Vector2.UP, "abertura": 70.0,
				"vel": [400, 900], "grav": Vector2(0, 1400), "escala": [0.3, 0.7], "cores": [cor.darkened(0.1), cor.darkened(0.6)]})
		"chao":  # coluna que irrompe do chão com espinhos do elemento
			var coluna := EfeitosBatalha.luz(camada_amb, "risco", Vector2(centro.x, base.y - 420), Color(cor.lightened(0.2), 0.95), 900, 1100, 1.1, true, 0.0, 0.7)
			coluna.rotation = PI / 2
			for i in 4:
				EfeitosBatalha.luz(camada_amb, "anel", base, Color(cor.lightened(0.15 * i), 0.9), 100, 1800 - i * 300, 0.8 + i * 0.1, true, 0.0, 0.22)
			EfeitosBatalha.particulas(camada_fx, base, {"m": forma, "qtd": 110, "vida": 1.1, "dir": Vector2.UP, "abertura": 22.0,
				"vel": [800, 1600], "raio": 260.0, "escala": [0.6, 1.5], "amort": [200, 400], "cores": [cor.lightened(0.5), cor, Color(cor, 0)]})
		_:  # faixa que varre a tela inteira na horizontal
			var faixa := EfeitosBatalha.luz(camada_amb, "risco", Vector2(640, centro.y), Color(cor.lightened(0.25), 0.95), 2600, 2800, 1.1, true, 0.0, 0.5)
			faixa.rotation = 0.0
			EfeitosBatalha.luz(camada_amb, "brilho", Vector2(640, centro.y), Color(cor, 0.7), 1600, 2400, 1.2, false, 0.0, 0.32)
			EfeitosBatalha.particulas(camada_fx, Vector2(-60, centro.y), {"m": forma, "qtd": 120, "vida": 1.0, "dir": Vector2.RIGHT, "abertura": 16.0,
				"vel": [1400, 2200], "raio": 220.0, "escala": [0.6, 1.5], "giro": [-200, 200], "cores": [cor.lightened(0.5), cor, Color(cor, 0)]})
	EfeitosBatalha.luz(camada_amb, "raios", centro, Color(cor.lightened(0.15), 0.8), 300, 1900, 1.0, true, 1.5)
	EfeitosBatalha.particulas(camada_fx, centro, {"m": "faisca", "qtd": 70, "vida": 1.0, "vel": [700, 1600], "amort": [300, 600],
		"escala": [0.3, 0.6], "add": true, "cores": [cor.lightened(0.5), cor.lightened(0.2), Color(cor, 0)]})
	# o cenário vibra junto
	var fundo_orig := camada_amb.position
	var tf := create_tween()
	for i in 10:
		tf.tween_property(camada_amb, "position", fundo_orig + Vector2(randf_range(-14, 14), randf_range(-10, 10)), 0.04)
	tf.tween_property(camada_amb, "position", fundo_orig, 0.04)
	# câmera lenta de 0,3 s (tempo real) no instante do impacto
	Engine.time_scale = 0.25
	await get_tree().create_timer(0.3, true, false, true).timeout
	Engine.time_scale = _ts_base * (Config.velocidade_batalha() if _tocando else 1)


## Golpes com este poder ou mais ganham a animação de golpe especial.
const PODER_ESPECIAL := 80


## Golpe especial: a tela escurece, a câmera aproxima o atacante e a aura cresce antes do golpe.
func _carga_especial(atac: ArteCriatura, el: String) -> ColorRect:
	Som.efeito("buff", -2.0, 0.8)
	var escuro := ColorRect.new()
	escuro.color = Color(0.02, 0.0, 0.06, 0.0)
	escuro.size = Vector2(1280, 720)
	escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_amb.add_child(escuro)
	var c := _centro(atac)
	tela.pivot_offset = c
	var tw := create_tween().set_parallel()
	tw.tween_property(escuro, "color:a", 0.62, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(tela, "scale", Vector2(1.1, 1.1), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	EfeitosBatalha.aura(camada_amb, _base(atac), c, el, 0.55)
	await get_tree().create_timer(0.7).timeout
	create_tween().tween_property(tela, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return escuro


func _animar_dano(ev: Dictionary) -> void:
	var alvo: ArteCriatura = arte_ini if ev.ini else arte_jog
	var atac: ArteCriatura = arte_jog if ev.ini else arte_ini
	var el: String = ev.get("el", "")
	var completo := Config.efeitos_completos()
	var forte: bool = ev.mult > 1.0
	var fraco: bool = ev.mult < 1.0
	var c_alvo := _centro(alvo)
	var c_atac := _centro(atac)
	if ev.get("tique", false):
		await _animar_tique(ev, alvo)
		return
	var supremo: bool = ev.get("supremo", false) and el != ""
	var tipo: String = ev.get("gtipo", "projetil")
	var seguinte: bool = int(ev.get("i", 0)) > 0  # 2º, 3º… acerto de uma sequência
	var especial: bool = (ev.get("especial", false) or supremo) and completo and el != "" and not seguinte
	var escuro: ColorRect = null
	if supremo:
		escuro = await _carga_suprema(atac, alvo, el, completo, String(ev.get("anim", "varre")))
		if ev.get("lendario", false) and completo:  # golpe de lendária: nome e o motivo próprio
			AnimGolpes.faixa_nome(camada_topo, String(ev.nome), Tema.cor_elemento(el), true)
			await get_tree().create_timer(AnimGolpes.motivo(camada_fx, String(ev.gid), _centro(atac), c_alvo, _base(alvo), el)).timeout
	elif especial:
		if ev.get("assin", false):
			AnimGolpes.faixa_nome(camada_topo, String(ev.nome), Tema.cor_elemento(el))
		escuro = await _carga_especial(atac, el)
	# J2: antecipação (encolhe para trás; gesto da classe) e disparo
	var corpo_a_corpo: bool = tipo == "corpo" and completo and el != "" and not supremo
	if not seguinte and not supremo:
		_camera(c_atac, 1.12 if especial else 1.07, 0.25)  # foco no atacante enquanto ele prepara
		var m_atac: Mistico = batalha.mistico_ativo() if ev.ini else batalha.inimigo
		await get_tree().create_timer(AnimAcao.antecipar(atac, m_atac, corpo_a_corpo)).timeout
		AnimAcao.disparar(atac, corpo_a_corpo)
	# avanço do atacante (o corpo a corpo vai até o alvo)
	if not seguinte and not (tipo == "corpo" and completo and not supremo):
		var orig_a := atac.position
		var dir := (alvo.position - atac.position).normalized() * 40
		var tw := create_tween()
		tw.tween_property(atac, "position", orig_a + dir, 0.12)
		tw.tween_property(atac, "position", orig_a, 0.16)
		await get_tree().create_timer(0.12).timeout
	# o golpe chega ao alvo do jeito do seu TIPO, na forma do elemento
	if not seguinte and not supremo:
		_camera(c_alvo, 1.14 if (especial or forte) else 1.09, 0.28)  # e corre até o alvo
	if completo and el != "" and not supremo:
		await _entrega_golpe(tipo, atac, alvo, el, especial, seguinte)
	var forca := (1.5 if forte else (0.75 if fraco else 1.0)) * (1.5 if especial else 1.0) * (1.5 if supremo else 1.0) * (0.7 if seguinte or tipo == "sequencia" else 1.0)
	if completo and el != "":
		EfeitosBatalha.impacto(camada_fx, c_alvo, el, forca, c_atac)
	# pausa de impacto (60–100 ms) com o alvo estourado de luz; crítico congela 0,1 s a mais
	alvo.modulate = Color(3, 3, 3)
	var critico: bool = ev.get("critico", false)
	if not (completo and el != ""):  # sem a explosão na tela, o som do golpe sai daqui
		Som.golpe(el if el != "" else "neutro")
	if critico:
		Som.efeito("critico")
	AnimAcao.levar_dano(alvo, critico, forte)
	if not seguinte and not supremo:
		AnimAcao.voltar(atac)
	if supremo:
		await _impacto_supremo(c_alvo, el, completo, String(ev.get("anim", "varre")))
	else:
		await get_tree().create_timer((0.1 if (forte or especial) else 0.06) + (0.1 if critico else 0.0)).timeout
	# tremor de tela proporcional ao dano e recuo do alvo
	var frac := clampf(float(ev.valor) / maxf(1.0, float(ev.max)), 0.0, 1.0)
	if supremo:
		_tremer_tela(34.0 if completo else 14.0, 0.7 if completo else 0.35)
	elif completo:
		_tremer_tela(clampf(4.0 + frac * 40.0, 4.0, 22.0) * (1.4 if especial else 1.0), 0.22 + frac * 0.25)
	_camera_volta(0.5)
	var orig := alvo.position
	var recuo := (c_alvo - c_atac).normalized() * (18.0 + frac * 40.0) * (0.5 if fraco else 1.0)
	var tw2 := create_tween()
	tw2.tween_property(alvo, "position", orig + recuo, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw2.tween_property(alvo, "position", orig, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if escuro:
		var te := create_tween()
		te.tween_property(escuro, "color:a", 0.0, 0.5).set_delay(0.2)
		te.tween_callback(escuro.queue_free)
	var flash := Color(2, 2, 2)
	if el != "":
		var ce := Tema.cor_elemento(el)
		flash = Color(1.4 + ce.r, 1.4 + ce.g, 1.4 + ce.b)
	alvo.modulate = flash
	create_tween().tween_property(alvo, "modulate", Color.WHITE, 0.3)
	# número flutuante: dourado e grande no super efetivo, pequeno e cinza no pouco efetivo
	var cor_n := Color("#ffd23d") if forte else (Color("#9a9aac") if fraco else Color.WHITE)
	if supremo:
		cor_n = Tema.cor_elemento(el).lightened(0.55)
	if ev.get("critico", false) and not supremo:
		cor_n = Color("#ff6b5a")
	var n := Tema.label(str(ev.valor), 124 if supremo else (64 if especial else (46 if forte else (22 if fraco else 30))), cor_n, true)
	n.add_theme_constant_override("outline_size", 18 if supremo else (10 if especial else (8 if forte else 5)))
	n.add_theme_color_override("font_outline_color", Color("#5a2a00") if forte else Color(0, 0, 0, 0.8))
	n.position = alvo.position + Vector2(alvo.size.x * 0.45, alvo.size.y * 0.15)
	n.pivot_offset = Vector2(20, 24)
	if supremo:
		n.add_theme_color_override("font_outline_color", Color("#5a1a00"))
		n.position = alvo.position + Vector2(alvo.size.x * 0.5 - 90, alvo.size.y * 0.05)
		n.pivot_offset = Vector2(90, 70)
	sobreposicao.add_child(n)
	var tw3 := create_tween().set_parallel()
	var vida_n := 1.6 if supremo else 0.8
	if forte or especial:
		n.scale = Vector2(0.4, 0.4) if not supremo else Vector2(2.4, 2.4)
		tw3.tween_property(n, "scale", Vector2.ONE, 0.25 if not supremo else 0.3).set_trans(Tween.TRANS_BACK)
	tw3.tween_property(n, "position:y", n.position.y - 60, vida_n)
	tw3.tween_property(n, "modulate:a", 0.0, 0.8).set_delay(vida_n - 0.5)
	tw3.chain().tween_callback(n.queue_free)
	if forte or fraco:
		_texto_efetividade(alvo, forte)
	# barra de HP animada
	var chave := "ini" if ev.ini else "jog"
	_hp_vis[chave] = [ev.hp, ev.max]
	var barra := hp_ini if ev.ini else hp_jog
	create_tween().tween_property(barra, "value", float(ev.hp), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_trilha(barra), "value", float(ev.hp), 0.5).set_delay(0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if ev.hp <= 0:
		alvo.caido = true
		_desmaiar(alvo, ev.ini)
	if ev.get("critico", false):
		_texto_flutuante(alvo, "CRÍTICO!", Color("#ff6b5a"), 26)
	if ev.hp <= 0 and ev.ini and _tocando:
		await _golpe_final(alvo)
	var fim_n := int(ev.get("n", 1))
	if fim_n > 1 and int(ev.get("i", 0)) < fim_n - 1 and ev.hp > 0:
		await get_tree().create_timer(RITMO * 0.3).timeout  # sequência: acertos em ritmo rápido
	else:
		await get_tree().create_timer(RITMO).timeout


## Como cada TIPO de golpe chega ao alvo (projétil, raio, corpo a corpo, área, chuva, chão,
## sequência e carga), sempre com a cor e a forma do elemento.
func _entrega_golpe(tipo: String, atac: ArteCriatura, alvo: ArteCriatura, el: String, especial: bool, seguinte: bool) -> void:
	var c_atac := _centro(atac)
	var c_alvo := _centro(alvo)
	var cor := Tema.cor_elemento(el)
	var forma: String = EfeitosBatalha.FORMA.get(el, "brilho")
	var base := _base(alvo)
	match tipo:
		"raio":  # feixe contínuo que liga os dois por um instante
			var meio := (c_atac + c_alvo) / 2
			var dist := c_atac.distance_to(c_alvo)
			var ang := (c_alvo - c_atac).angle()
			var feixe := EfeitosBatalha.luz(camada_fx, "risco", meio, Color(cor.lightened(0.3), 0.95), dist * 1.15, dist * 1.25, 0.55, true, 0.0, 0.16)
			feixe.rotation = ang
			var nucleo := EfeitosBatalha.luz(camada_fx, "risco", meio, Color(1, 1, 1, 0.8), dist * 1.1, dist * 1.15, 0.45, true, 0.0, 0.05)
			nucleo.rotation = ang
			EfeitosBatalha.luz(camada_fx, "brilho", c_atac, Color(cor, 0.8), 80, 200, 0.5, true)
			var p := EfeitosBatalha.particulas(camada_fx, c_atac, {"m": forma, "qtd": 30, "vida": 0.4, "dir": Vector2.from_angle(ang),
				"abertura": 8.0, "vel": [dist * 1.6, dist * 2.2], "escala": [0.25, 0.5], "cores": [Color.WHITE, cor, Color(cor, 0)]})
			p.explosiveness = 0.2
			await get_tree().create_timer(0.28).timeout
		"corpo":  # o atacante avança até o alvo e golpeia
			var orig := atac.position
			var perto := orig + (alvo.position - atac.position) * 0.62
			var tw := create_tween()
			tw.tween_property(atac, "position", perto, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(AnimAcao.bater.bind(atac))
			tw.tween_interval(0.06)
			tw.tween_property(atac, "position", orig, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await get_tree().create_timer(0.16).timeout
			EfeitosBatalha.luz(camada_fx, "corte", c_alvo, Color(cor.lightened(0.3), 0.95), 120, 320, 0.3, true, 0.0, 0.5).rotation = -0.6
			EfeitosBatalha.luz(camada_fx, "corte", c_alvo, Color(cor, 0.9), 100, 280, 0.3, true, 0.0, 0.5).rotation = 0.5
		"area":  # ondas no chão sob o alvo e o elemento subindo
			for i in 3:
				EfeitosBatalha.luz(camada_fx, "anel", base, Color(cor.lightened(0.2 * i), 0.9), 60, 520 - i * 80, 0.5 + i * 0.1, true, 0.0, 0.28)
			EfeitosBatalha.luz(camada_fx, "brilho", base, Color(cor, 0.7), 100, 460, 0.6, true, 0.0, 0.35)
			EfeitosBatalha.particulas(camada_fx, base, {"m": forma, "qtd": 34, "vida": 0.8, "dir": Vector2.UP, "abertura": 30.0,
				"vel": [180, 420], "raio": 120.0, "escala": [0.35, 0.7], "grav": Vector2(0, 300), "cores": [cor.lightened(0.4), cor, Color(cor, 0)]})
			await get_tree().create_timer(0.3).timeout
		"chuva":  # vários golpes caem do céu sobre o alvo
			for i in 5:
				var x := c_alvo.x + randf_range(-110, 110)
				EfeitosBatalha.projetil(camada_fx, Vector2(x - 120, -60), Vector2(x, c_alvo.y + randf_range(-40, 50)), el, 0.7)
				await get_tree().create_timer(0.07).timeout
			await get_tree().create_timer(0.2).timeout
		"chao":  # o elemento irrompe do chão debaixo do alvo
			EfeitosBatalha.luz(camada_fx, "brilho", base, Color(cor, 0.8), 80, 380, 0.4, true, 0.0, 0.3)
			await get_tree().create_timer(0.12).timeout
			EfeitosBatalha.luz(camada_fx, "raios", base, Color(cor.lightened(0.3), 0.9), 120, 520, 0.5, true, 0.0, 0.45)
			EfeitosBatalha.particulas(camada_fx, base, {"m": forma, "qtd": 40, "vida": 0.7, "dir": Vector2.UP, "abertura": 14.0,
				"vel": [420, 820], "raio": 70.0, "escala": [0.4, 0.9], "amort": [300, 500], "cores": [Color.WHITE, cor, Color(cor, 0)]})
			EfeitosBatalha.particulas(camada_fx, base, {"m": "lasca", "qtd": 16, "vida": 0.8, "dir": Vector2.UP, "abertura": 50.0,
				"vel": [200, 480], "grav": Vector2(0, 900), "escala": [0.2, 0.4], "cores": [cor.darkened(0.2), cor.darkened(0.5)]})
			await get_tree().create_timer(0.12).timeout
		"sequencia":  # golpes curtos e rápidos
			await get_tree().create_timer(EfeitosBatalha.projetil(camada_fx, c_atac + Vector2(0, randf_range(-30, 30)), c_alvo + Vector2(randf_range(-30, 30), randf_range(-30, 30)), el, 0.65) * 0.7).timeout
		"carga":  # energia acumulada solta num disparo enorme
			EfeitosBatalha.luz(camada_fx, "brilho", c_atac, Color(cor, 0.9), 100, 420, 0.4, true)
			await get_tree().create_timer(EfeitosBatalha.projetil(camada_fx, c_atac, c_alvo, el, 1.8)).timeout
		_:
			await get_tree().create_timer(EfeitosBatalha.projetil(camada_fx, c_atac, c_alvo, el, 1.4 if especial else 1.0)).timeout


## Golpe de carga, turno 1: a criatura concentra energia (aura e brilho) e espera.
## Golpe de apoio (sem dano): nome do golpe e aura em quem usou.
func _animar_apoio(ev: Dictionary) -> void:
	Som.efeito("buff")
	var quem: ArteCriatura = arte_jog if ev.jog else arte_ini
	_texto_flutuante(quem, String(ev.nome), Tema.cor_elemento(String(ev.el) if ev.el != "neutro" else "vento").lightened(0.4), 24)
	if Config.efeitos_completos():
		AnimGolpes.apoio(camada_fx, _centro(quem), _base(quem), String(ev.el))
	await get_tree().create_timer(0.7).timeout


func _animar_carregando(ev: Dictionary) -> void:
	Som.efeito("buff", -2.0, 0.7)
	var quem: ArteCriatura = arte_jog if ev.jog else arte_ini
	var cor := Tema.cor_elemento(String(ev.el))
	_texto_flutuante(quem, "Concentrando…", cor.lightened(0.4), 24)
	if Config.efeitos_completos():
		EfeitosBatalha.aura(camada_fx, _base(quem), _centro(quem), String(ev.el), 0.8)
	quem.modulate = Color(1.6, 1.6, 1.6)
	create_tween().tween_property(quem, "modulate", Color.WHITE, 0.6)
	await get_tree().create_timer(0.8).timeout


## Dano de queimadura, veneno ou recuo: só um piscar, o número e a barra.
func _animar_tique(ev: Dictionary, alvo: ArteCriatura) -> void:
	Som.golpe(String(ev.get("el", "fogo")), -9.0, 1.3)
	var cor := Tema.cor_elemento(String(ev.get("el", "fogo")))
	alvo.modulate = Color(1.0 + cor.r, 1.0 + cor.g, 1.0 + cor.b)
	create_tween().tween_property(alvo, "modulate", Color.WHITE, 0.35)
	var n := Tema.label(str(ev.valor), 26, cor.lightened(0.3), true)
	n.add_theme_constant_override("outline_size", 5)
	n.position = alvo.position + Vector2(alvo.size.x * 0.5, alvo.size.y * 0.25)
	sobreposicao.add_child(n)
	var tw := create_tween().set_parallel()
	tw.tween_property(n, "position:y", n.position.y - 40, 0.7)
	tw.tween_property(n, "modulate:a", 0.0, 0.4).set_delay(0.3)
	tw.chain().tween_callback(n.queue_free)
	var chave := "ini" if ev.ini else "jog"
	_hp_vis[chave] = [ev.hp, ev.max]
	var barra := hp_ini if ev.ini else hp_jog
	create_tween().tween_property(barra, "value", float(ev.hp), 0.2)
	create_tween().tween_property(_trilha(barra), "value", float(ev.hp), 0.4).set_delay(0.3)
	if ev.hp <= 0:
		alvo.caido = true
		_desmaiar(alvo, ev.ini)
	await get_tree().create_timer(0.5).timeout


## Texto curto que salta sobre uma criatura ("CRÍTICO!", "Concentrando…").
func _texto_flutuante(alvo: ArteCriatura, txt: String, cor: Color, tam: int) -> void:
	var t := Tema.label(txt, tam, cor, true)
	t.add_theme_constant_override("outline_size", 6)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(300, 40)
	t.position = alvo.position + Vector2(alvo.size.x / 2 - 150, -6)
	sobreposicao.add_child(t)
	var tw := create_tween()
	tw.tween_property(t, "position:y", t.position.y - 26, 0.7)
	tw.parallel().tween_property(t, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.tween_callback(t.queue_free)


## "Super efetivo!" (dourado, salta) ou "Pouco efetivo…" (cinza, discreto) sobre o alvo.
func _texto_efetividade(alvo: ArteCriatura, forte: bool) -> void:
	var t := Tema.label("Super efetivo!" if forte else "Pouco efetivo…", 30 if forte else 18, Tema.OURO if forte else Color("#a0a0b4"), true)
	t.add_theme_constant_override("outline_size", 8 if forte else 4)
	t.add_theme_color_override("font_outline_color", Color("#3a1450") if forte else Color(0, 0, 0, 0.7))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(300, 44)
	t.pivot_offset = t.size / 2
	t.position = alvo.position + Vector2(alvo.size.x / 2 - 150, 12)
	sobreposicao.add_child(t)
	var tw := create_tween()
	if forte:
		t.scale = Vector2(0.3, 0.3)
		tw.tween_property(t, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK)
		tw.tween_property(t, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.6)
	tw.tween_property(t, "modulate:a", 0.0, 0.3)
	tw.tween_callback(t.queue_free)


func _tremer_tela(forca: float, dur: float) -> void:
	var tw := create_tween()
	var passos := int(dur / 0.03)
	for i in passos:
		var f := forca * (1.0 - float(i) / passos)
		tw.tween_property(tela, "position", Vector2(randf_range(-f, f), randf_range(-f, f)), 0.03)
	tw.tween_property(tela, "position", Vector2.ZERO, 0.03)


func _centro(a: Control) -> Vector2:
	return a.position + a.size * Vector2(0.5, 0.55)


func _base(a: Control) -> Vector2:
	return a.position + a.size * Vector2(0.5, 0.92)


func _dissolver(v: float, a: ArteCriatura) -> void:
	var m := a.material as ShaderMaterial
	if m:
		m.set_shader_parameter("progresso", v)


const COR_CAIDO := Color(0.5, 0.48, 0.62)

## Desmaio: a criatura se desfaz em blocos de pixel; o inimigo fica escurecido e caído (enfraquecido).
func _desmaiar(a: ArteCriatura, inimigo: bool) -> void:
	var m := batalha.inimigo if inimigo else batalha.mistico_ativo()
	Som.voz_de(m, -2.0, 0.78)  # o grito cai junto com ela
	Som.efeito("desmaio")
	var cs := EfeitosBatalha.cores(String(m.elementos[0]))
	(a.material as ShaderMaterial).set_shader_parameter("cor_borda", cs[0])
	var tw := create_tween()
	tw.tween_interval(0.25)
	if inimigo:
		# o inimigo não some: fica escurecido e tombado, claramente "enfraquecido" (pode ser selado)
		a.pivot_offset = Vector2(a.size.x / 2, a.size.y * 0.92)
		tw.set_parallel()
		tw.tween_property(a, "modulate", COR_CAIDO, 0.6).set_delay(0.25)
		tw.tween_property(a, "rotation", 0.22, 0.6).set_delay(0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(a, "scale", Vector2(1.04, 0.9), 0.6).set_delay(0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		return
	AnimAcao.desmaiar(a)  # J2: tomba de lado e perde a cor antes de se desfazer
	tw.tween_method(_dissolver.bind(a), 0.0, 1.0, 0.9)
	if Config.efeitos_completos():
		EfeitosBatalha.poeira_dissolucao(camada_fx, Rect2(a.position + a.size * Vector2(0.25, 0.25), a.size * Vector2(0.5, 0.65)), cs[1])


## Entrada da criatura: círculo rúnico no chão e a criatura surge da luz.
func _entrada(a: ArteCriatura, el: String) -> Tween:
	_dissolver(0.0, a)
	AnimAcao.zerar(a)
	a.visible = true
	a.pivot_offset = Vector2(a.size.x / 2, a.size.y * 0.92)
	a.scale = Vector2(0.2, 0.2)
	a.modulate = Color(3, 3, 3, 0)
	var cs := EfeitosBatalha.cores(el)
	var base := _base(a)
	EfeitosBatalha.circulo_runico(camada_amb, base, a.size.x * 0.42, cs[1], 1.0)
	if Config.efeitos_completos():
		EfeitosBatalha.particulas(camada_fx, base, {"tex": "faisca", "qtd": 30, "vida": 0.8, "explosao": 0.3,
			"dir": Vector2.UP, "abertura": 10.0, "vel": [120, 260], "caixa": Vector2(a.size.x * 0.3, 6),
			"cores": [cs[0], cs[1], Color(cs[2], 0)]})
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(a, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "modulate", Color.WHITE, 0.45)
	if Config.efeitos_completos():  # J2: poeira quando pousa
		tw.tween_callback(func(): EfeitosBatalha.particulas(camada_fx, base, {"m": "fumaca", "qtd": 14, "vida": 0.6, "dir": Vector2.UP,
			"abertura": 80.0, "vel": [40, 120], "caixa": Vector2(a.size.x * 0.3, 4), "escala": [0.3, 0.6],
			"cores": [Color(0.85, 0.78, 0.65, 0.5), Color(0.85, 0.78, 0.65, 0)]}))
	return tw


func _preparar_ambiente() -> void:
	if _amb and is_instance_valid(_amb):
		_amb.queue_free()
	_amb = null
	var el := "floresta"
	if batalha and not batalha.inimigo.elementos.is_empty():
		el = String(batalha.inimigo.elementos[0])
	_amb = EfeitosBatalha.ambiente(camada_amb, el, Config.efeitos_completos())
	# círculos rúnicos no chão de cada criatura, na cor do elemento dela
	for k in ["ini", "jog"]:
		if _circ.has(k) and is_instance_valid(_circ[k]):
			_circ[k].queue_free()
	if batalha:
		var aj := arte_jog
		_circ.ini = EfeitosBatalha.circulo_chao(camada_amb, _base(arte_ini), arte_ini.size.x * (0.56 if alfa else 0.46), (InvasaoUI.OURO if dourado else JanelaAlfa.VERMELHO) if alfa else Tema.cor_elemento(el))
		_circ.jog = EfeitosBatalha.circulo_chao(camada_amb, _base(aj), aj.size.x * 0.46, Tema.cor_elemento(String(batalha.mistico_ativo().elementos[0])))


# =============================================================== cartas

## Usa a carta (regra em Batalha) e põe a animação dela antes dos textos que a carta gerou.
func _usar_carta() -> void:
	if _tocando or batalha == null or not batalha.pode_usar_carta():
		return
	var cid := batalha.carta_atual
	var c := batalha.carta()
	var antes := _fila.size()
	batalha.usar_carta()
	var fus := ""
	if c.efeito == "fusao" and batalha.mistico_ativo().buffs.has("fusao"):
		fus = String(batalha.mistico_ativo().buffs.fusao.elemento)
	_fila.insert(antes, {"tipo": "carta", "id": cid, "efeito": c.efeito, "raridade": c.raridade, "fusao": fus})
	_tocar_fila()


## A carta voa até o centro, brilha na cor da raridade e solta o efeito na criatura.
func _animar_carta(ev: Dictionary) -> void:
	Som.efeito("carta")
	if String(ev.efeito).begins_with("debuff") or ev.efeito in ["prisao", "congelar", "veneno"]:
		Som.efeito("debuff")
	elif ev.efeito == "cura":
		Som.efeito("cura")
	elif ev.efeito != "supremo":
		Som.efeito("buff")
	var rc: Color = RAR_COR.get(ev.raridade, Tema.OURO)
	var no_inimigo: bool = ev.efeito in ["debuff_atk", "prisao", "congelar", "veneno", "supremo"]
	var alvo: ArteCriatura = arte_ini if no_inimigo else arte_jog
	var el_a := String(batalha.mistico_ativo().elementos[0])
	var el_c := String(Dados.cartas.get(ev.id, {}).get("elemento", ""))
	var cor_a := Tema.cor_elemento(el_c if el_c != "" else el_a)
	var cor_b := Tema.cor_elemento(ev.fusao) if ev.fusao != "" else cor_a
	if ev.efeito == "supremo":
		await _carta_suprema(ev, rc, cor_a)
		return
	if not Config.efeitos_completos():
		alvo.modulate = Color(1.0 + rc.r, 1.0 + rc.g, 1.0 + rc.b)
		var t0 := create_tween()
		t0.tween_property(alvo, "modulate", Color.WHITE, 0.35)
		await t0.finished
		return
	var voo := Control.new()
	voo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voo.size = Vector2(80, 120)
	voo.pivot_offset = voo.size / 2
	voo.position = carta_vis.get_global_rect().position - tela.get_global_rect().position
	camada_topo.add_child(voo)
	var brilho := EfeitosBatalha.desenho(voo, func(c: Control, t: float): EfeitosBatalha.brilho_carta(c, Vector2(80, 120), rc, t), 0)
	brilho.modulate.a = 0.0
	var cv := CartaVisual.new()
	cv.size = Vector2(80, 120)
	cv.carta_id = ev.id
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voo.add_child(cv)
	var tw := create_tween().set_parallel()
	tw.tween_property(voo, "position", Vector2(600, 150), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(voo, "scale", Vector2(2.0, 2.0), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(voo, "rotation", TAU, 0.4).from(-0.3)
	tw.tween_property(brilho, "modulate:a", 1.0, 0.3)
	await tw.finished
	voo.rotation = 0.0
	# carta é momento especial: tela escurece, câmera aproxima e a aura cresce antes do efeito
	var escuro := await _carga_especial(alvo, el_c if el_c != "" else el_a)
	EfeitosBatalha.efeito_carta(camada_fx, VISUAL_CARTA.get(ev.efeito, ev.efeito), _centro(alvo), _base(alvo), cor_a, cor_b)
	var te := create_tween()
	te.tween_property(escuro, "color:a", 0.0, 0.5).set_delay(0.3)
	te.tween_callback(escuro.queue_free)
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(voo, "scale", Vector2(2.5, 2.5), 0.3)
	tw2.tween_property(voo, "modulate:a", 0.0, 0.3)
	tw2.chain().tween_callback(voo.queue_free)
	await get_tree().create_timer(0.6).timeout


## Golpe supremo: a carta sobe ao centro, gira, cresce e se desfaz em luz (o golpe vem em seguida).
func _carta_suprema(ev: Dictionary, rc: Color, cor: Color) -> void:
	var voo := Control.new()
	voo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voo.size = Vector2(80, 120)
	voo.pivot_offset = voo.size / 2
	voo.position = carta_vis.get_global_rect().position - tela.get_global_rect().position
	camada_topo.add_child(voo)
	var cv := CartaVisual.new()
	cv.size = Vector2(80, 120)
	cv.carta_id = ev.id
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voo.add_child(cv)
	var nome := Tema.label(String(Dados.cartas[ev.id].nome), 44, rc, true)
	nome.add_theme_constant_override("outline_size", 12)
	nome.add_theme_color_override("font_outline_color", Color("#2a0f00"))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.size = Vector2(1280, 60)
	nome.position = Vector2(0, 560)
	nome.modulate.a = 0.0
	camada_topo.add_child(nome)
	var completo := Config.efeitos_completos()
	var tw := create_tween().set_parallel()
	tw.tween_property(voo, "position", Vector2(600, 250), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(voo, "scale", Vector2(2.8, 2.8), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(voo, "rotation", TAU * 2, 0.45).from(0.0)
	tw.tween_property(nome, "modulate:a", 1.0, 0.3)
	await tw.finished
	voo.rotation = 0.0
	if completo:
		await get_tree().create_timer(0.35).timeout
		# a carta se desfaz em luz
		var c := voo.position + voo.size / 2
		EfeitosBatalha.luz(camada_topo, "brilho", c, Color(rc, 0.9), 200, 900, 0.7, true)
		EfeitosBatalha.luz(camada_topo, "raios", c, Color(cor.lightened(0.4), 0.9), 200, 1000, 0.8, true, 2.0)
		EfeitosBatalha.particulas(camada_topo, c, {"m": "brilho", "qtd": 80, "vida": 1.1, "vel": [120, 520], "raio": 110.0,
			"grav": Vector2(0, -200), "escala": [0.12, 0.35], "add": true, "cores": [Color.WHITE, rc, Color(cor, 0)]})
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(voo, "scale", Vector2(3.6, 3.6), 0.35)
	tw2.tween_property(voo, "modulate", Color(4, 4, 4, 0), 0.35)
	tw2.tween_property(nome, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw2.chain().tween_callback(func(): voo.queue_free(); nome.queue_free())
	await get_tree().create_timer(0.3).timeout


func _adicionar_log(texto: String, tipo: String) -> void:
	var cor: String = {"info": "#efeaff", "bom": "#7dffa0", "ruim": "#ff9d8f", "sistema": "#f2c14e"}.get(tipo, "#efeaff")
	if texto.begins_with("Carta "):
		cor = "#d9b3ff"  # cartas em lilás
	elif "super eficaz" in texto:
		cor = "#ffd23d"  # bônus de elemento em dourado
	_log_linhas.append("[color=%s]%s[/color]" % [cor, texto])
	while _log_linhas.size() > 3:
		_log_linhas.pop_front()
	log_lbl.text = "\n".join(_log_linhas)


func _atualizar() -> void:
	if batalha == null:
		return
	var a := batalha.mistico_ativo()
	var ini := batalha.inimigo
	if (arte_jog.get_meta("m") if arte_jog.has_meta("m") else null) != a and not _tocando:
		arte_jog.de_mistico(a)
		arte_jog.set_meta("m", a)
	if (arte_ini.get_meta("m") if arte_ini.has_meta("m") else null) != ini:
		arte_ini.de_mistico(ini)
		arte_ini.set_meta("m", ini)
	arte_jog.caido = _hp_vis.jog[0] <= 0
	arte_ini.caido = _hp_vis.ini[0] <= 0
	nome_jog.text = a.nome_exibido() + a.marcas(false)
	estrela_jog.visible = a.cintilante
	sub_jog.text = "Nv %d · PM %d" % [a.nivel, a.pm()]
	nome_ini.text = ini.nome_exibido() + ini.marcas(false)
	estrela_ini.visible = ini.cintilante
	nome_ini.add_theme_font_size_override("font_size", 22 if nome_ini.text.length() < 11 else 19)  # nome comprido não empurra o PM
	sub_ini.text = "Nv %d%s · PM %d" % [ini.nivel, _nivel_que_chega(), _pm_ini()]
	sub_ini.tooltip_text = _dica_pm()
	sub_ini.mouse_filter = Control.MOUSE_FILTER_PASS
	els_ini.text = _linha_ini(ini)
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
	buffs_jog.text = IconesEstado.bbcode(a)
	buffs_ini.text = IconesEstado.bbcode(ini)

	for c in mana_orbes.get_children():
		c.queue_free()
	var lado_orbe := minf(13.0, (127.0 - 3.0 * (batalha.mana_max - 1)) / batalha.mana_max)  # com Arcano, mais orbes no mesmo espaço
	for i in batalha.mana_max:
		var o := Panel.new()
		o.custom_minimum_size = Vector2(lado_orbe, lado_orbe)
		o.add_theme_stylebox_override("panel", Tema.caixa(Tema.MANA if i < batalha.mana else Color(1, 1, 1, 0.1), 7, Color(1, 1, 1, 0.3), 1, 0))
		mana_orbes.add_child(o)

	var c := batalha.carta()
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
		carta_painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 14, Tema.BORDA, 2, 8))
	else:
		carta_nome.text = c.nome
		carta_custo.text = " %d " % c.custo
		carta_rar.text = String(CartaVisual.NOME_RARIDADE.get(c.raridade, c.raridade)).to_upper()
		carta_texto.text = c.texto
		var longa: bool = String(c.texto).length() > 70  # letra menor: a carta comprida saía por baixo da tela
		carta_texto.add_theme_font_size_override("font_size", 12 if longa else 13)
		carta_texto.add_theme_constant_override("line_spacing", -2 if longa else 3)
		var rc: Color = RAR_COR.get(c.raridade, Tema.OURO)
		carta_painel.add_theme_stylebox_override("panel", Tema.caixa(Color("#2b1f55"), 14, rc, 3, 8))
		carta_rar.add_theme_color_override("font_color", rc)
	var livre := not _tocando
	btn_usar.disabled = not livre or not batalha.pode_usar_carta()
	btn_usar.text = "Carta já usada" if batalha.carta_usada_no_turno else ("Usar carta" if c.is_empty() or batalha.mana >= int(c.get("custo", 0)) else "Mana insuficiente")
	btn_descartar.disabled = not livre or c.is_empty() or batalha.descartes <= 0 or batalha.carta_usada_no_turno or not batalha.pode_agir()
	btn_descartar.text = "Descartar (%d)" % batalha.descartes
	if btn_fugir:
		btn_fugir.disabled = not livre or not batalha.pode_agir()
	if btn_defender:
		btn_defender.disabled = not livre or not batalha.pode_defender()
		btn_defender.visible = batalha.estado == Batalha.Estado.AGUARDANDO_JOGADOR
	if btn_vencer:
		btn_vencer.disabled = not livre or not batalha.pode_agir()
		btn_vencer.visible = batalha.estado == Batalha.Estado.AGUARDANDO_JOGADOR
	deck_lbl.text = "Mana %d/%d (+%d)  ·  Deck %d" % [batalha.mana, batalha.mana_max, batalha.mana_por_turno, batalha.deck.size()]

	for n in caixa_golpes.get_children():
		n.queue_free()
	for i in a.golpes.size():
		var gid: String = a.golpes[i]
		var g: Dictionary = Dados.golpes[gid]
		var improviso := batalha.sem_golpe_usavel(a, ini)
		var pronto := batalha.golpe_usavel(a, gid, ini) or improviso
		var carregado: bool = a.buffs.has("carga")
		var gid_sai: String = String(a.buffs.carga.golpe) if carregado else gid
		var b := BotaoGolpe.criar(Dados.golpes[gid_sai] if carregado else g, batalha.previsao(a, ini, gid_sai), i + 1, func(): _agir(func(): batalha.jogador_golpe(i)))
		if carregado:
			b.titulo = "Soltar %s!" % Dados.golpes[gid_sai].nome
		elif improviso:
			b.nota = "sem golpe livre: sai uma Investida"
		elif not pronto:
			b.motivo = _motivo_bloqueio(a, gid, ini)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not livre or not batalha.pode_agir() or (not pronto and not carregado)
		b.mouse_entered.connect(func(): _previa = b.previsao if not b.disabled else {})
		b.mouse_exited.connect(func(): _previa = {})
		caixa_golpes.add_child(b)

	for n in caixa_troca.get_children():
		n.queue_free()
	var obrig := batalha.estado == Batalha.Estado.TROCA_OBRIGATORIA
	caixa_troca.add_child(Tema.label("ESCOLHA QUEM ENTRA" if obrig else "TROCAR", 14, Tema.OURO if obrig else Tema.TEXTO_SUAVE))
	for i in batalha.time.size():
		var m: Mistico = batalha.time[i]
		var b := Tema.botao("%s%s" % [m.nome_exibido(), m.marcas()], func(): _agir(func(): batalha.jogador_trocar(i)))
		b.custom_minimum_size = Vector2(0, 40 if ControleToque.ativo else 30)  # no dedo precisa ser maior
		b.add_theme_font_size_override("font_size", 14)
		# o texto longo (nome, PM e HP) empurrava a lista para fora da janela: corta com "…" e mostra tudo na dica
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var vida := Tema.label("em campo" if i == batalha.ativo and not m.caido() else ("caído" if m.caido() else "PM %d · %d/%d" % [m.pm(), m.hp, m.hp_max]), 14, Tema.TEXTO_SUAVE)
		vida.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		vida.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		vida.grow_vertical = Control.GROW_DIRECTION_BOTH
		vida.offset_right = -10
		vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(vida)
		b.tooltip_text = "%s  ·  PM %d  ·  HP %d/%d" % [b.text, m.pm(), m.hp, m.hp_max]
		if not m.caido() and i != batalha.ativo:  # vale a pena chamar este contra o inimigo?
			var vt := batalha.vantagem(m, ini)
			var bom := vt.x > 1.0 and vt.y <= 1.0
			if bom or (vt.y > 1.0 and vt.x <= 1.0):
				var sv := Tema.label("▲" if bom else "▼", 15, Color("#7dffa0") if bom else Color("#ff9d8f"), true)
				sv.set_anchors_preset(Control.PRESET_CENTER_LEFT)
				sv.position = Vector2(6, -11)
				sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(sv)
				b.tooltip_text += "\n" + ("▲ Bom contra ele: bate forte e aguenta os golpes." if bom else "▼ Ruim contra ele: apanha forte.")
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			sb.content_margin_left = 24  # lugar da seta de vantagem
			sb.content_margin_right = 16 + get_theme_default_font().get_string_size(vida.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x  # o nome para antes da vida
			b.add_theme_stylebox_override(st, sb)
		b.disabled = not livre or i == batalha.ativo or m.caido() or not (batalha.pode_agir() or obrig)
		caixa_troca.add_child(b)
	var am := batalha.ameaca() if livre and batalha.pode_agir() else {}
	perigo_lbl.visible = not am.is_empty() and int(am.previsao.media) > 0
	if perigo_lbl.visible:
		var pa: Dictionary = am.previsao
		perigo_lbl.text = "Cuidado: %s tira %d%s%s" % [Dados.golpes[am.gid].nome, int(pa.media), " ▲" if pa.mult > 1.0 else (" ▼" if pa.mult < 1.0 else ""),
			" · pode derrubar!" if pa.nocaute != "" and not batalha.guiada else ""]
		if perigo_lbl.text.length() > 50:  # nome comprido não empurra o painel para fora da tela
			perigo_lbl.text = perigo_lbl.text.trim_prefix("Cuidado: ")
		perigo_lbl.add_theme_font_size_override("font_size", 14 if perigo_lbl.text.length() <= 50 else 12)
		perigo_lbl.add_theme_color_override("font_color", Color("#ff7a6a") if pa.nocaute != "" else (Color("#ffb0a0") if pa.mult >= 1.0 else Tema.TEXTO_SUAVE))
	if livre and batalha.pode_defender():
		perigo_lbl.visible = true
		perigo_lbl.text = "%s: tira %d · defendendo, %d" % [Dados.golpes[batalha.alfa_preparo].nome, batalha.dano_do_alfa(), batalha.dano_do_alfa(true)]
		perigo_lbl.add_theme_font_size_override("font_size", 15 if perigo_lbl.text.length() <= 46 else 12)
		perigo_lbl.add_theme_color_override("font_color", Color("#ff7a6a"))
	aviso.text = "" if livre else "…"
	if livre and batalha.pode_agir():
		aviso.text = "Ele está juntando força! Toque em Defender." if batalha.pode_defender() else "Sua vez! Toque numa criatura para ver a ficha dela."
	_atualizar_dica_guiada(livre)


func _montar_dica_guiada() -> void:
	dica_guiada = PanelContainer.new()
	dica_guiada.position = Vector2(450, 20)
	dica_guiada.custom_minimum_size = Vector2(380, 0)
	dica_guiada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dica_guiada.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.FUNDO, 0.92), 12, Tema.OURO, 2, 12))
	tela.add_child(dica_guiada)
	var v := VBoxContainer.new()
	dica_guiada.add_child(v)
	v.add_child(Tema.label("Primeira batalha", 14, Tema.OURO, true))
	dica_guiada_lbl = Tema.label("", 16)
	dica_guiada_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica_guiada_lbl.custom_minimum_size = Vector2(356, 0)
	v.add_child(dica_guiada_lbl)


func _atualizar_dica_guiada(livre: bool) -> void:
	if dica_guiada == null:
		return
	dica_guiada.visible = livre and batalha.pode_agir()
	if batalha.turno <= 1 and not batalha.carta_usada_no_turno and batalha.pode_usar_carta():
		dica_guiada_lbl.text = "1. Cartas: clique em \"Usar carta\". A Fúria Arcana gasta mana e deixa seu Místico mais forte por 3 turnos. Todo turno traz mana e uma carta nova."
	else:
		dica_guiada_lbl.text = "2. Golpes: escolha um golpe. O elemento conta: ▲ eficaz causa mais dano, ▼ fraco causa menos. Derrote o selvagem para poder selá-lo."


func _barra(b: ProgressBar, hp: int, mx: int, aplicar_valor: bool) -> void:
	b.max_value = mx
	var tr := _trilha(b)
	tr.max_value = mx
	if aplicar_valor:
		b.value = hp
		tr.value = hp
	elif tr.value < b.value:
		tr.value = b.value  # cura: a trilha acompanha na hora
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


## `ao_lado`: janela à esquerda e véu leve, deixando o Místico inimigo à vista (captura).
func _janela(titulo: String, ao_lado := false) -> VBoxContainer:
	for c in sobreposicao.get_children():
		c.queue_free()
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.2 if ao_lado else 0.55)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	sobreposicao.add_child(veu)
	sobreposicao.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.position = Vector2(150, 150) if ao_lado else Vector2(390, 170)
	p.size = Vector2(500, 300)
	sobreposicao.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t := Tema.label(titulo, 26, Tema.OURO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v


## Captura com arremesso (H7) em vez do painel de selos: com a opção ligada, ou contra lendária.
func usa_arremesso() -> bool:
	if batalha.guiada or not jogador:
		return false
	return Config.captura_arremesso() or Captura.lendaria(batalha.inimigo)


## Quem abriu a luta aplica o resultado aqui e devolve {ganhos, linhas}: o painel do fim mostra os prêmios.
var premiar := Callable()
var premio := {}
var antes_premio := {}  # o que o jogador tinha antes dos prêmios da captura
var captura_extras: Array = []
var _fruta_perguntada := false
var btn_abrir_lugar: Button  # testes
var btn_fruta_sem: Button  # testes  # textos da captura com arremesso, para o mundo mostrar


func _tem_fruta() -> bool:
	if jogador == null or batalha.guiada:
		return false
	for fid in Captura.dados().frutas:
		if jogador.inventario.quantidade(fid) > 0:
			return true
	return false


## Antes de arremessar: escolher uma fruta (ou seguir sem). A escolha vale para o próximo selo.
func _perguntar_fruta() -> void:
	var v := _janela("Usar uma fruta antes do selo?")
	var info := Tema.label("%s está enfraquecido. Se o selo errar, você não perde a fruta." % batalha.inimigo.nome_exibido(), 16, Tema.TEXTO_SUAVE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.custom_minimum_size = Vector2(460, 0)
	v.add_child(info)
	var fr: Dictionary = Captura.dados().frutas
	for fid in fr:
		var qtd := jogador.inventario.quantidade(fid)
		if qtd <= 0:
			continue
		var efeito := "fragmentos ×%d" % int(fr[fid].get("fragmentos_x", 1)) if int(fr[fid].get("fragmentos_x", 1)) > 1 \
			else "chance ×%s" % str(snappedf(float(fr[fid].get("mult", 1.0)), 0.1))
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		linha.add_child(Tema.icone_item(fid, 44))
		var id_fruta: String = fid
		var b := Tema.botao("%s ×%d   ·   %s" % [Dados.itens.get(fid, {}).get("nome", fid), qtd, efeito], func():
			batalha.fruta_captura = id_fruta
			_mostrar_captura())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(b)
		v.add_child(linha)
	v.add_child(Tema.botao("Seguir sem fruta", func():
		batalha.fruta_captura = ""
		_mostrar_captura()))
	btn_fruta_sem = v.get_child(v.get_child_count() - 1)
	v.add_child(Tema.botao_sair("✕  Sair da batalha (deixar ir)", func(): batalha.desistir_captura(); _mostrar_fim()))


## Vida, elementos, raridade e marcas do inimigo. Sem espaço para tudo, a raridade sai daqui (continua na ficha).
func _linha_ini(ini: Mistico) -> String:
	var p := ["HP %d / %d" % [_hp_vis.ini[0], _hp_vis.ini[1]], _els(ini.elementos), SeloRaridade.nome(ini.raridade)]
	if alfa or dourado:
		p.append("ALFA DOURADO" if dourado else "ALFA")
	if batalha.aprisionado:
		p.append("presa")
	var larg := func(sep: String) -> float: return els_ini.get_theme_font("font").get_string_size(sep.join(p), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	if larg.call("  ·  ") <= 376.0:
		return "  ·  ".join(p)
	p.remove_at(2)
	if larg.call("  ·  ") <= 376.0:
		return "  ·  ".join(p)
	if larg.call(" · ") > 376.0 and dourado:
		p[2] = "ALFA"
	return " · ".join(p)


## O PM com que a criatura chega na bolsa. A vida e o ataque a mais que ela tem na luta não contam.
func _pm_ini() -> int:
	return Progressao.pm_na_bolsa(batalha.inimigo, "selvagem", batalha.sem_captura)


func _dica_pm() -> String:
	if batalha.sem_captura:
		return "Na luta ela tem mais vida e ataque que o normal."
	return "PM que ela vai ter com você. Na luta ela tem mais vida e ataque."


## Selvagem acima do teto chega mais baixa: sem isto o PM parece pequeno para o nível.
func _nivel_que_chega() -> String:
	var nv := Progressao.nivel_chegada(batalha.inimigo.especie_id, "selvagem", batalha.inimigo.nivel)
	return " (vem no %d)" % nv if nv < batalha.inimigo.nivel and not batalha.sem_captura else ""


func _captura_arremesso() -> void:
	for c in sobreposicao.get_children():
		c.queue_free()
	sobreposicao.mouse_filter = Control.MOUSE_FILTER_STOP
	var n := int(Dados.config_cartas.captura_max_tentativas)  # contra lendária não conta: Captura.fica
	var tc := TelaCaptura.new()
	tc.jogador = jogador
	tc.sessao = Captura.new(batalha.inimigo, n)
	tc.usa_selos_do_jogador = true
	if batalha.fruta_captura != "" and jogador.inventario.quantidade(batalha.fruta_captura) > 0:
		tc.fruta = batalha.fruta_captura
	tc.titulo = "%s está enfraquecido!  ·  PM %d" % [batalha.inimigo.nome_exibido(), _pm_ini()]
	sobreposicao.add_child(tc)
	await tc.terminou
	antes_premio = PremioRaid.retrato(jogador)
	captura_extras = tc.sessao.aplicar_extras(jogador)
	batalha.concluir_captura(tc.sessao.resultado == "capturado")
	tc.queue_free()
	_mostrar_fim()


## K3: arremesso automático do selo padrão (com a opção ligada, fora da batalha guiada e das lendárias).
func usa_automatica() -> bool:
	return jogador != null and not batalha.guiada and Config.captura_automatica() and not usa_arremesso()


## O selo do arremesso automático: o padrão da mochila; sem ele, o mais barato que houver.
func selo_automatico() -> String:
	if jogador.inventario.quantidade("selo_" + jogador.selo_padrao) > 0:
		return jogador.selo_padrao
	for s in Captura.SELOS:
		if jogador.inventario.quantidade("selo_" + s) > 0:
			return s
	return ""


func _mostrar_captura() -> void:
	if jogador and not batalha.guiada and Bolsa.trava_captura(jogador, batalha.inimigo):
		_janela_bolsa_cheia()
		return
	# antes do primeiro selo: pergunta se quer usar uma fruta (só quando há fruta na mochila e a janela
	# clássica não vai aparecer, porque nela a fruta já fica na tela)
	if (usa_arremesso() or usa_automatica()) and not _fruta_perguntada and _tem_fruta():
		_fruta_perguntada = true
		_perguntar_fruta()
		return
	if usa_arremesso():
		_captura_arremesso()
		return
	if usa_automatica():
		var sid := selo_automatico()
		if sid != "":
			_adicionar_log("Arremesso automático: %s" % Dados.config_cartas.selos[sid].nome, "sistema")
			_tentar(sid)
			return
	_janela_captura()


## Sem lugar na Bolsa de Criaturas: descartar na hora ou deixar ir. O selo só é gasto depois de abrir vaga.
func _janela_bolsa_cheia() -> void:
	var v := _janela("Bolsa de Criaturas cheia")
	var t := Tema.label("Você tem %d de %d criaturas. Descarte repetidas fracas para abrir lugar: %s espera." % [jogador.estabulo.size(), Bolsa.limite(jogador), batalha.inimigo.nome_exibido()], 16, Tema.TEXTO_SUAVE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	t.custom_minimum_size = Vector2(460, 0)
	v.add_child(t)
	btn_abrir_lugar = Tema.botao("Descartar e abrir lugar", func():
		var d := TelaDescarte.new()
		d.jogador = jogador
		d.fechar.connect(func():
			d.queue_free()
			_mostrar_captura())
		sobreposicao.add_child(d), true)
	v.add_child(btn_abrir_lugar)
	v.add_child(Tema.botao_sair("✕  Sair da batalha (deixar ir)", func(): batalha.desistir_captura(); _mostrar_fim()))


## Janela da captura clássica: escolha da fruta (antes do selo) e dos selos com a chance já com a fruta.
func _janela_captura() -> void:
	var v := _janela("%s está enfraquecido!" % batalha.inimigo.nome_exibido(), true)
	if batalha.guiada:
		var d := Tema.label("3. Captura: escolha um selo para prender o Místico enfraquecido. Nesta primeira vez a captura é garantida.", 16, Tema.OURO)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		d.custom_minimum_size = Vector2(440, 0)
		v.add_child(d)
	v.add_child(Tema.label("Escolha um selo. Tentativas restantes: %d" % (int(Dados.config_cartas.captura_max_tentativas) - batalha.falhas_captura), 16, Tema.TEXTO_SUAVE))
	if jogador and not batalha.guiada:
		_linha_frutas(v)
	var tem_selo := false
	for sid in Dados.config_cartas.selos:
		var s: Dictionary = Dados.config_cartas.selos[sid]
		var qtd := jogador.inventario.quantidade("selo_" + sid) if jogador else 99
		var b := Tema.botao("%s   ×%d   ·   %d%% de chance" % [s.nome, qtd, roundi(batalha.chance_captura(sid) * 100)], func(): _tentar(sid))
		b.disabled = qtd <= 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tem_selo = tem_selo or qtd > 0
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		var cor_selo: Color = Captura.COR_SELO.get(sid, Tema.OURO)
		var icone := EfeitosBatalha.desenho(linha, func(c: Control, t: float): EfeitosBatalha.desenhar_selo(c, Vector2(24, 24), 20, cor_selo, t), 0)
		icone.custom_minimum_size = Vector2(48, 48)
		icone.modulate.a = 0.45 if qtd <= 0 else 1.0
		linha.add_child(b)
		v.add_child(linha)
	v.add_child(Tema.botao_sair("✕  Sair da batalha (deixar ir)", func(): batalha.desistir_captura(); _mostrar_fim()))
	if not tem_selo:
		v.add_child(Tema.label("Você não tem selos!", 15, Tema.RUIM))


## Botões das frutas de captura: clique para escolher (clique de novo para tirar). Gasta 1 no próximo selo.
func _linha_frutas(v: VBoxContainer) -> void:
	var fr: Dictionary = Captura.dados().frutas
	if batalha.fruta_captura != "" and jogador.inventario.quantidade(batalha.fruta_captura) <= 0:
		batalha.fruta_captura = ""
	v.add_child(Tema.label("Fruta antes do selo (gasta 1 no próximo arremesso):", 14, Tema.TEXTO_SUAVE))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	v.add_child(linha)
	for fid in fr:
		var qtd := jogador.inventario.quantidade(fid)
		var efeito := "fragmentos ×%d" % int(fr[fid].get("fragmentos_x", 1)) if int(fr[fid].get("fragmentos_x", 1)) > 1 \
			else "chance ×%s" % str(snappedf(float(fr[fid].get("mult", 1.0)), 0.1))
		var nome: String = String(Dados.itens.get(fid, {}).get("nome", fid)).split(" ")[0]
		var marcada: bool = batalha.fruta_captura == fid
		var b := Tema.botao("%s%s ×%d\n%s" % ["✓ " if marcada else "", nome, qtd, efeito], func():
			batalha.fruta_captura = "" if batalha.fruta_captura == fid else fid
			_janela_captura())
		if qtd <= 0:  # sem nenhuma: o botão compra 1 e já escolhe
			var of := Mercado.fruta_rapida(jogador, fid)
			b = Tema.botao("%s\n+1 por %s %s" % [nome, Rotina.milhar(int(of.preco)), "sobras" if of.sobra else "Aço"], func():
				if Mercado.comprar_fruta(jogador, fid) == "":
					batalha.fruta_captura = fid
					Som.efeito("doce")
				_janela_captura())
			b.disabled = Mercado.saldo(jogador, of) < int(of.preco)
		b.add_theme_font_size_override("font_size", 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if marcada:
			b.modulate = Color(1.15, 1.1, 0.7)
		linha.add_child(b)


func _tentar(sid: String) -> void:
	if jogador:
		if not jogador.inventario.remover("selo_" + sid):
			return
	var fruta_usada := ""
	if jogador and batalha.fruta_captura != "":
		if jogador.inventario.remover(batalha.fruta_captura):
			fruta_usada = batalha.fruta_captura
			jogador.diario["frutas_usadas"] = int(jogador.diario.get("frutas_usadas", 0)) + 1
			_adicionar_log("Você ofereceu %s." % String(Dados.itens.get(fruta_usada, {}).get("nome", fruta_usada)), "sistema")
		else:
			batalha.fruta_captura = ""
	for c in sobreposicao.get_children():
		c.queue_free()
	var completo := Config.efeitos_completos()
	var cor: Color = Captura.COR_SELO[sid]
	var centro := _centro(arte_ini)
	# o selo sai do seu lado em arco, bate, quica para trás e puxa a criatura (a mesma peça da tela de arremesso)
	var selo := SeloVoador.new(cor)
	selo.pos = _centro(arte_jog) + Vector2(0, -20)
	sobreposicao.add_child(selo)
	var y_chao: float = _base(arte_ini).y + 6.0
	Som.efeito("arremesso")
	await selo.voar(centro, y_chao, 0.6, 150.0, 0.62)
	arte_ini.pivot_offset = arte_ini.size * Vector2(0.5, 0.55)
	await selo.impacto(arte_ini)
	await selo.puxar(arte_ini, centro + Vector2(-20, -120))
	arte_ini.visible = false
	arte_ini.scale = Vector2.ONE
	arte_ini.modulate = Color.WHITE
	await selo.cair(y_chao)
	var r := batalha.tentar_captura(sid)
	batalha.fruta_captura = ""
	if r == "capturado" and fruta_usada != "" and jogador:
		var fx := int(Captura.dados().frutas.get(fruta_usada, {}).get("fragmentos_x", 1))
		if fx > 1:
			jogador.inventario.adicionar(Progressao.chave_fragmento(batalha.inimigo.especie_id), 3 * (fx - 1))
			_adicionar_log("Cajá Gêmeo: +%d fragmentos extras!" % (3 * (fx - 1)), "sistema")
	for i in 3:
		await selo.balancar(i, 1.0 if i % 2 == 0 else -1.0)
	if r == "capturado":
		Som.entrar(self, "")
		Som.jingle("captura")
		if completo:
			EfeitosBatalha.estouro_estrelas(sobreposicao, selo.pos)
		selo.fechar()
		await get_tree().create_timer(0.9).timeout
		_mostrar_fim()
	else:
		# o selo racha e a criatura escapa num clarão
		Som.voz_de(batalha.inimigo)
		await selo.quebrar(arte_ini, Vector2(1.04, 0.9) if arte_ini.caido else Vector2.ONE)
		arte_ini.visible = r != "fugiu"
		if arte_ini.caido:
			arte_ini.rotation = 0.22
			arte_ini.modulate = COR_CAIDO
		_fila.clear()
		_adicionar_log("%s escapou do selo!" % batalha.inimigo.nome_exibido() if r == "escapou" else "%s fugiu!" % batalha.inimigo.nome_exibido(), "ruim")
		await get_tree().create_timer(0.4).timeout
		if r == "fugiu":
			_mostrar_fim()
		else:
			_mostrar_captura()


func _mostrar_fim() -> void:
	var titulo: String = {Batalha.Estado.CAPTURADO: "Captura!", Batalha.Estado.FUGIU: "Vitória", Batalha.Estado.DERROTA: "Derrota"}.get(batalha.estado, "Fim")
	if batalha.jogador_fugiu:
		titulo = "Você fugiu"
	Som.entrar(self, "")
	if batalha.estado == Batalha.Estado.DERROTA:
		Som.jingle("derrota")
	elif batalha.estado == Batalha.Estado.FUGIU and not batalha.jogador_fugiu:
		Som.jingle("vitoria")
	var v := _janela(titulo)
	var txt := ""
	match batalha.estado:
		Batalha.Estado.CAPTURADO:
			txt = "%s %s" % [batalha.inimigo.nome_exibido(), "entrou no seu time!" if jogador and jogador.time_ids.size() < 3 else "foi para o seu estábulo."]
			var a := ArteCriatura.new()
			a.de_mistico(batalha.inimigo)
			a.custom_minimum_size = Vector2(160, 140)
			v.add_child(a)
			# Fase M: na primeira captura da espécie, a sombra do Bestiário "revela" a criatura
			var base := Progressao.especie_base(batalha.inimigo.especie_id)
			if jogador and int(jogador.diario.especies_capturadas.get(base, 0)) == 0:  # o prêmio ainda não foi aplicado
				txt = "Nova espécie no Bestiário! " + txt
				a.sombra = ArteCriatura.Sombra.SOMBRA
				get_tree().create_timer(0.5).timeout.connect(func(): if is_instance_valid(a): a.revelar())
		Batalha.Estado.FUGIU:
			if batalha.jogador_fugiu:
				txt = "Você saiu da batalha. %s ficou para trás (sem recompensas)." % batalha.inimigo.nome_exibido()
			else:
				txt = "Você venceu, mas %s foi embora." % batalha.inimigo.nome_exibido() if chefe_saga.is_empty() else "%s se acalmou. Veja o que ele faz agora." % batalha.inimigo.nome_exibido()
				AnimAcao.vitoria(arte_jog)  # J2: pulos de comemoração
		Batalha.Estado.DERROTA:
			txt = "Seus Místicos caíram. Você volta para casa para se recuperar, sem perder itens." if chefe_saga.is_empty() \
				else "Seus Místicos caíram, mas %s também cansou: na próxima ele tem menos vida." % batalha.inimigo.nome_exibido()
	var l := Tema.label(txt, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(460, 0)
	v.add_child(l)
	if resumo and batalha.estado == Batalha.Estado.DERROTA:  # F16: a lição da derrota, também na grama
		var cx := PanelContainer.new()
		cx.name = "Licao"
		cx.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a1a34"), 10, Color("#ff9d8f", 0.7), 1, 8))
		var vl := VBoxContainer.new()
		vl.add_theme_constant_override("separation", 2)
		cx.add_child(vl)
		vl.add_child(Tema.label("Por que perdi", 16, Color("#ffb4a6"), true))
		for f in LicaoDuelo.frases_selvagem(batalha, resumo):
			var lf := Tema.label("• " + String(f), 15)
			lf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lf.custom_minimum_size = Vector2(440, 0)
			vl.add_child(lf)
		v.add_child(cx)
	if resumo and not batalha.jogador_fugiu:
		v.add_child(PainelResumo.criar(resumo, batalha.time, "%d turno%s" % [batalha.turno, "" if batalha.turno == 1 else "s"], 460.0))
	if premiar.is_valid() and premio.is_empty():
		premio = premiar.call(batalha)
	if not (premio.get("ganhos", []) as Array).is_empty() or not (premio.get("linhas", []) as Array).is_empty():
		_por_premio(v)
	v.add_child(Tema.botao("Continuar", _sair, true))


## Prêmios à direita do resumo da luta, no mesmo painel.
func _por_premio(v: VBoxContainer) -> void:
	var dentro: Array = v.get_children().slice(1)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 10)
	esq.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(esq)
	for c in dentro:
		c.reparent(esq, false)
	h.add_child(VSeparator.new())
	h.add_child(PremioLuta.criar(premio.ganhos, premio.linhas))
	var p: PanelContainer = v.get_parent()
	(func():
		p.reset_size()
		p.position = ((Vector2(1280, 720) - p.size) / 2.0).round()).call_deferred()


## O bônus dos Espíritos vale só nesta luta: sem isto ele ia junto para o duelo seguinte.
func _limpar_bonus(b: Batalha) -> void:
	Espiritos.limpar_bonus(b.time)


func _sair() -> void:
	if jogador:
		terminou.emit(batalha)
	else:
		for c in sobreposicao.get_children():
			c.queue_free()
		sobreposicao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arte_ini.visible = true
		arte_ini.caido = false
		arte_ini.scale = Vector2.ONE
		arte_ini.rotation = 0.0
		arte_ini.modulate = Color.WHITE
		_dissolver(0.0, arte_ini)
		_dissolver(0.0, arte_jog)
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


## Por que o golpe não pode ser usado agora (texto do botão).
func _motivo_bloqueio(a: Mistico, gid: String, alvo: Mistico) -> String:
	var falta := batalha.recarga_restante(a, gid)
	if falta > 0:
		return "recarga: %d turno%s" % [falta, "s" if falta > 1 else ""]
	if a.buffs.has("medo") and Dados.golpes[gid].get("carga", false):
		return "com medo: não concentra"
	if alvo and Dados.golpes[gid].has("so_alvo_fraco"):
		return "alvo forte demais"
	return "indisponível"


## Linha de estados com ícone e cor (painel da criatura).
func _rotulo_estados() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(380, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", 14)
	r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	r.add_theme_constant_override("outline_size", 4)
	return r


func _process(_dt: float) -> void:
	if _previa_cv and is_instance_valid(_previa_cv):
		_previa_cv.queue_redraw()
	if _cenario_cv and is_instance_valid(_cenario_cv) and _cenario_cv.is_visible_in_tree():
		_cenario_cv.queue_redraw()
	if batalha and arte_jog and arte_ini:  # J1: contorno do elemento com buff ou golpe carregando
		arte_jog.brilho = 1.0 if ArteCriatura.deve_brilhar(batalha.mistico_ativo()) else 0.0
		arte_ini.brilho = 1.0 if ArteCriatura.deve_brilhar(batalha.inimigo) else 0.0
		arte_jog.elevar = move_toward(arte_jog.elevar, 110.0 if Batalha.no_ar(batalha.mistico_ativo()) else 0.0, get_process_delta_time() * 420.0)
		arte_ini.elevar = move_toward(arte_ini.elevar, 110.0 if Batalha.no_ar(batalha.inimigo) else 0.0, get_process_delta_time() * 420.0)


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
