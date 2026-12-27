class_name TelaEstrategica
extends Control
## Tela da batalha estratégica: arena lateral em diagonal, cada lado com uma grade 3x3
## (frente, meio, trás). Antes da luta o jogador arrasta os Místicos para as casas; na luta,
## cada um age na sua vez (ordem pela velocidade): golpe + alvo, ou mover de casa.
## Regras em scripts/core/batalha_estrategica.gd.

signal terminou(b: BatalhaEstrategica)

const TAM := 214.0  # tamanho base da arte de cada criatura
const AZUL := Color("#5aa8ff")
const VERMELHO := Color("#ff6b6b")

var jogador: Jogador
var time_jogador: Array[Mistico] = []
var time_inimigo: Array[Mistico] = []
var modo: Dictionary = {}
var nome_adversario := "Adversário"
var fundo_elemento := ""
var deck_inimigo: Array = []
## Aprendiz de reforço (H5): o Místico dele (cópia de batalha) e Aprendizes.info_batalha().
var reforco: Mistico
var reforco_info: Dictionary = {}
## Raid (H6): o chefe, Raids.info() e os aprendizes [[Místico, info, reserva], ...].
var raid_chefe: Mistico
var raid_info: Dictionary = {}
var reforcos_raid: Array = []
## Batalha final (H8): o Grimorix que Ozne guarda para a última fase; e o fundo da torre.
var final_supremo: Mistico
var fundo_caminho := ""
var musica := "batalha_mago"  ## duelos de ginásio e chefes trocam
## Duelo contra um mago: {id, sprite, titulo, legenda, grupo, nome?}. Vazio = sem apresentação nem reação no fim.
var rival := {}
var apresentacao: ApresentacaoDuelo
var pode_revanche := false  ## no fim de uma derrota aparecem Revanche e Trocar o time
var pedido := ""  ## o que o jogador pediu ao sair: "", "revanche" ou "time"
var premio := {}  ## o que a vitória dá de verdade: {aco, xp}. Vazio = as recompensas do modo
## J2: as criaturas caem do alto ao abrir a tela (os testes de print podem desligar).
var entrada_animada := true
## Resolve os desvios sozinho com este resultado (prints e testes); vazio = o jogador desliza.
var auto_desvio := ""
const ESC_CHEFE := 2.0  # o chefe gigante: ~2,7x um Místico na linha do meio da raid
const PE_CHEFE := Vector2(1052, 498)  # o chefe luta sozinho: fica na direita e o time usa o resto da arena
var barra_chefe: Control
var _escudo_vis := [0, 0]
var _fase_vis := 1
var desvio_na_tela := false  # o aviso de desvio está aberto (prints)
var btn_carta: Button
## Duelo contra mago: o nível fixo do rival (Rivais.nivel; "" = raid e Ozne), a regra das ligas com limite e se o Auto foi usado.
var nivel_rival := ""
var ajuste_rival := {}  # {forca, esperteza} no lugar dos números do nível (Circuito)
var regra_liga := false
var usou_auto := false
var enigma := {}  ## luta do Enigma de Duelo (EnigmaDuelo): sem sorte, sem Auto e só com o que está nela
var licao := false  # primeiro duelo do jogo: Auto desligado só nele e três dicas curtas
var _dica_licao: PanelContainer
var painel_carta: PanelContainer
var _carta_mirando := false
var batalha: BatalhaEstrategica
var tocando := false
var no_impacto := false
var combo_na_tela := false  # a faixa "COMBO!" está aparecendo (prints)
var conv_no_pico := false  # pico da Convergência (prints)
var camada_clima: Control
var _clima_vis := ""  # clima mostrado (segue a fila de animações)
var _clima_part: Array = []  # partículas do clima: [pos, vel, tam, fase]
var _medidor_vis := {false: 0.0, true: 0.0}
var _lbl_mana := {}
var _barras_medidor := {}  # verdadeiro no instante do impacto de um golpe (prints)

var _arte := {}   # Mistico -> ArteCriatura
var _barra := {}  # Mistico -> Control (barrinha sobre a criatura)
var _hp_vis := {}  # Mistico -> [hp, max]
var _fila: Array = []
var _formacao := true
var _arrastando: Mistico
var _golpe_escolhido := -1
var _modo_mover := false
var _velocidade := 1.0
var resumo: ResumoBatalha
var automatico := false  # botão Auto: as suas criaturas atacam sozinhas pelo plano de cada uma (o desvio das raids continua seu)
var painel_plano: PainelPlano
var btn_auto: Button
var _t := 0.0

var fundo: TextureRect
## J3: câmera (palco), paralaxe e marcas que acompanham as criaturas.
var palco: Control
var camada_marcas: Control
var camada_frente: Control
var _cam_tw: Tween
const PAINEL_Y := 566.0
const FUNDO_TAM := Vector2(1400, 788)
const FUNDO_POS := Vector2(-60, -34)
var camada_chao: Control
var camada_criaturas: Control
var camada_fx: Control
var camada_ui: Control
var lbl_rodada: Label
var barra_objetivo: Control  # Torre sem Fim: portão ou relíquia, em cima da arena
var _obj_vis := {}  # o objetivo como já apareceu na tela (não adianta a animação)
var faixa_ordem: HBoxContainer
var painel: PanelContainer
var painel_v: VBoxContainer
var log_lbl: RichTextLabel
var dica_lbl: Label
var btn_vel: Button
var _log: Array = []
var _rotulos_alvo: Array = []


func _ready() -> void:
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	if raid_chefe:
		time_inimigo = [raid_chefe] as Array[Mistico]
		nome_adversario = "%s gigante" % raid_chefe.nome
	if time_inimigo.is_empty():
		return
	Espiritos.limpar_bonus(time_jogador)  # o bônus de uma luta anterior não entra nesta: duelo contra mago é sem Espíritos
	terminou.connect(func(_b): Espiritos.limpar_bonus(time_jogador))
	Som.entrar(self, "batalha_raid" if raid_chefe else ("batalha_ozne" if final_supremo else musica))
	if raid_chefe:
		Som.voz_de(raid_chefe, 3.0, 0.65)  # gigante: grito grave
		if jogador:
			for m in time_jogador:
				m.bonus_esp = Espiritos.bonus_criatura(jogador, m)
		batalha = BatalhaRaid.new(time_jogador, raid_chefe, modo, raid_info, -1, jogador.deck if jogador else [])
		if jogador and batalha is Batalha:
			batalha.talentos_jog = Talentos.efeitos_batalha(jogador)
		for r in reforcos_raid:
			batalha.adicionar_reforco(r[0], r[1], r[2])
	elif not enigma.is_empty():
		batalha = BatalhaEstrategica.new(time_jogador, time_inimigo, modo, int(enigma.semente), enigma.deck, enigma.deck_rival)
		EnigmaDuelo.preparar(batalha)
	elif final_supremo:
		batalha = BatalhaFinal.new(time_jogador, time_inimigo, final_supremo, modo, -1, jogador.deck if jogador else [], deck_inimigo)
	else:
		var deck_meu: Array = [] if not jogador else (jogador.deck_liga() if regra_liga else jogador.deck)
		batalha = BatalhaEstrategica.new(time_jogador, time_inimigo, modo, -1, deck_meu, deck_inimigo)
		batalha.esperteza = float(BatalhaEstrategica.NIVEIS_RIVAL.get(nivel_rival, -1.0))
		batalha.forca_rival = float(BatalhaEstrategica.FORCA_RIVAL.get(nivel_rival, 1.0))
		if not ajuste_rival.is_empty():
			batalha.esperteza = float(ajuste_rival.esperteza)
			batalha.forca_rival = float(ajuste_rival.forca)
	if jogador and not regra_liga and enigma.is_empty():  # nas ligas com limite, nada de fora entra
		Atributos.aplicar_batalha(jogador, batalha)
	if jogador and raid_chefe:  # a armadura vale na raid, nunca contra outro mago
		Armadura.aplicar_batalha(jogador, batalha)
	resumo = ResumoBatalha.new(batalha)
	batalha.nome_adversario = nome_adversario
	batalha.nome_jogador = jogador.nome if jogador else "Você"
	if reforco:
		batalha.adicionar_reforco(reforco, reforco_info)
	_montar()
	var k := 0
	for m in time_jogador + time_inimigo:
		_hp_vis[m] = [m.hp, m.hp_max]
		_criar_criatura(m)
		if entrada_animada and rival.is_empty():
			AnimAcao.entrada(_arte[m], k * 0.07)  # J2: caem do alto, uma depois da outra
		k += 1
	if raid_chefe:
		_montar_barra_chefe()
	_mostrar_formacao()
	if not rival.is_empty():
		_apresentar()


## Abertura do duelo; as criaturas só caem na arena quando ela termina.
func _apresentar() -> void:
	var a := ApresentacaoDuelo.new()
	a.jogador = jogador
	a.rival = String(rival.get("nome", nome_adversario))
	a.rival_id = String(rival.get("id", ""))
	a.rival_sprite = String(rival.get("sprite", ""))
	a.legenda = String(rival.get("legenda", ""))
	var grupo := String(rival.get("grupo", "geral"))
	a.titulo_rival = String(rival.get("titulo", ApresentacaoDuelo.ficha(a.rival_id, grupo).get("titulo", "")))
	a.fala = ApresentacaoDuelo.sortear_fala(a.rival_id, "entrada", grupo)
	a.time_eu = time_jogador.duplicate()
	a.time_ele = time_inimigo.duplicate()
	apresentacao = a
	add_child(a)
	await a.terminou
	apresentacao = null
	var tw := create_tween()
	tw.tween_property(a, "modulate:a", 0.0, 0.18)
	tw.tween_callback(a.queue_free)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entrada_animada:
		var k := 0
		for m in time_jogador + time_inimigo:
			if _arte.has(m):
				AnimAcao.entrada(_arte[m], k * 0.07)
				k += 1


## No fim do duelo o rival reage: o rosto dele e uma fala, ao lado do resultado.
## `resumo` (o prêmio) entra na mesma linha para o painel não passar da tela.
func _reacao_do_rival(venceu: bool, resumo: Label) -> void:
	var id := String(rival.get("id", ""))
	var tex := Retratos.rosto(id, "perdeu" if venceu else "venceu")
	var pixel := false
	if tex == null:
		tex = Retratos.do_boneco(String(rival.get("sprite", "")))
		pixel = true
	var frase := ApresentacaoDuelo.sortear_fala(id, "perdeu" if venceu else "venceu", String(rival.get("grupo", "geral")))
	if frase == "":
		painel_v.add_child(resumo)
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.set_meta("reacao", true)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(76, 76)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
		h.add_child(tr)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Tema.label(String(rival.get("nome", nome_adversario)), 16, Tema.OURO, true))
	v.add_child(Tema.label("\"%s\"" % frase, 18))
	v.add_child(resumo)
	painel_v.add_child(h)


func eh_chefe(m: Mistico) -> bool:
	return raid_chefe != null and m == raid_chefe


## Escala da arte: a da casa, e o chefe da raid bem maior.
func _escala(m: Mistico) -> float:
	return ESC_CHEFE if eh_chefe(m) else escala_casa(batalha.casa[m])


## Barra grande do chefe no alto: estrelas, nome, fase, vida e escudo.
func _montar_barra_chefe() -> void:
	barra_chefe = Control.new()
	barra_chefe.position = Vector2(776, 118)
	barra_chefe.size = Vector2(480, 56)
	barra_chefe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra_chefe.draw.connect(func():
		var b := barra_chefe
		var f := get_theme_default_font()
		var hv: Array = _hp_vis.get(raid_chefe, [raid_chefe.hp, raid_chefe.hp_max])
		var fr := clampf(float(hv[0]) / maxf(1.0, float(hv[1])), 0.0, 1.0)
		var t := "%s  %s%s" % ["★".repeat(int(raid_info.get("estrelas", 1))), raid_chefe.nome, ("  ·  Fase %d/%d" % [_fase_vis, int(raid_info.fases)]) if int(raid_info.get("fases", 1)) > 1 else ""]
		b.draw_string_outline(f, Vector2(0, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.9))
		b.draw_string(f, Vector2(0, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Tema.OURO)
		b.draw_rect(Rect2(0, 24, 480, 16), Color(0, 0, 0, 0.75))
		b.draw_rect(Rect2(2, 26, 476 * fr, 12), Color("#ff5a5a"))
		var txt := "%d / %d" % [int(hv[0]), int(hv[1])]
		if int(_escudo_vis[0]) > 0:
			var fe := clampf(float(_escudo_vis[0]) / maxf(1.0, float(_escudo_vis[1])), 0.0, 1.0)
			b.draw_rect(Rect2(2, 42, 476 * fe, 8), Color("#7fd0ff"))
			txt += "   ·   escudo %d" % int(_escudo_vis[0])
		b.draw_string_outline(f, Vector2(8, 37), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		b.draw_string(f, Vector2(8, 37), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE))
	camada_ui.add_child(barra_chefe)
	_escudo_vis = [0, 0]


## Andar com objetivo: o que falta fazer, e a vida do portão ou o caminho da relíquia.
func _montar_barra_objetivo() -> void:
	_obj_vis = batalha.objetivo.duplicate()
	_obj_vis["mostra"] = float(_obj_vis.get("vida", 0))
	_obj_vis["texto"] = batalha.texto_objetivo()
	barra_objetivo = Control.new()
	barra_objetivo.position = Vector2(410, 122)
	barra_objetivo.size = Vector2(460, 50)
	barra_objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra_objetivo.draw.connect(func():
		var b := barra_objetivo
		var f := get_theme_default_font()
		b.draw_style_box(Tema.caixa(Color(0.06, 0.04, 0.14, 0.88), 10, Tema.OURO, 2, 0), Rect2(Vector2.ZERO, b.size))
		var portao: bool = _obj_vis.tipo == "portao"
		b.draw_string(f, Vector2(12, 19), String(_obj_vis.texto), HORIZONTAL_ALIGNMENT_CENTER, 436, 15, Tema.OURO)
		if portao:
			var fr := clampf(float(_obj_vis.mostra) / float(_obj_vis.vida_max), 0.0, 1.0)
			b.draw_rect(Rect2(14, 27, 432, 15), Color(0, 0, 0, 0.8))
			b.draw_rect(Rect2(16, 29, 428 * fr, 11), Color("#c98a4a"))
			for i in range(1, 9):  # tábuas do portão
				b.draw_rect(Rect2(16 + i * 47.5, 29, 2, 11), Color(0, 0, 0, 0.45))
			var t := "%s / %s" % [Rotina.milhar(roundi(float(_obj_vis.mostra))), Rotina.milhar(int(_obj_vis.vida_max))]
			b.draw_string_outline(f, Vector2(14, 40), t, HORIZONTAL_ALIGNMENT_CENTER, 432, 12, 4, Color(0, 0, 0, 0.9))
			b.draw_string(f, Vector2(14, 40), t, HORIZONTAL_ALIGNMENT_CENTER, 432, 12, Color.WHITE)
		else:  # três passos: derrubar, pegar, entregar
			var feito := 0 if _obj_vis.leva == null else 2
			var nomes := ["Derrubar", "Pegar", "Trazer de volta"]
			for i in 3:
				var x := 40.0 + i * 138.0
				b.draw_circle(Vector2(x, 34), 6, Tema.OURO if i < feito else Color(1, 1, 1, 0.22))
				b.draw_string(f, Vector2(x + 12, 39), nomes[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.TEXTO if i <= feito else Tema.TEXTO_SUAVE))
	camada_ui.add_child(barra_objetivo)


## A relíquia em cima de quem a guarda ou a carrega.
func _desenhar_reliquia(bar: Control) -> void:
	var o := Vector2(65, -20 + 3.0 * sin(_t * 3.0))
	bar.draw_circle(o, 17.0 + 2.0 * sin(_t * 4.0), Color(Tema.OURO, 0.25))
	bar.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -15), o + Vector2(11, 0), o + Vector2(0, 15), o + Vector2(-11, 0)]), Color("#3a1e00"))
	bar.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -12), o + Vector2(8, 0), o + Vector2(0, 12), o + Vector2(-8, 0)]), Tema.OURO)
	bar.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -12), o + Vector2(8, 0), o]), Color("#fff3c0"))


func _process(dt: float) -> void:
	if barra_objetivo and barra_objetivo.visible:
		if not tocando:
			_obj_vis.merge(batalha.objetivo, true)
			_obj_vis.texto = batalha.texto_objetivo()
		if _obj_vis.tipo == "portao":
			_obj_vis.mostra = move_toward(float(_obj_vis.mostra), float(_obj_vis.vida), dt * float(_obj_vis.vida_max) * 0.7)
		barra_objetivo.queue_redraw()
	if licao and batalha != null and not _formacao:
		_atualizar_dica_licao()
	_t += dt
	if camada_chao:
		camada_chao.queue_redraw()
	if batalha and _barras_medidor.size() == 2:
		for lado in [false, true]:
			var alvo := float(batalha.medidor[lado])
			_medidor_vis[lado] = move_toward(_medidor_vis[lado], alvo, dt * 120.0)
			(_barras_medidor[lado] as Control).queue_redraw()
	_atualizar_clima(dt)
	_paralaxe()
	if batalha:  # J1: contorno do elemento com buff, golpe carregando ou Medidor cheio
		for m in _arte:
			var am := _arte[m] as ArteCriatura
			am.brilho = 1.0 if ArteCriatura.deve_brilhar(m, int(batalha.medidor[batalha._eh_ini(m)]) >= 100) else 0.0
			am.elevar = move_toward(am.elevar, 90.0 if Batalha.no_ar(m) else 0.0, dt * 360.0)
	for m in _barra:
		var a: Control = _arte[m]
		var bar: Control = _barra[m]
		bar.position = a.position + Vector2(a.size.x * absf(a.scale.x) * 0.5 - bar.size.x / 2 + (0.0 if a.scale.x > 0 else -a.size.x * absf(a.scale.x)), -6)
		bar.visible = a.visible and a.modulate.a > 0.3 and not eh_chefe(m)
		bar.queue_redraw()  # estados mudam a qualquer momento (bolinhas de estado)


# ================================================================ montagem

func _montar() -> void:
	var el := fundo_elemento if fundo_elemento != "" else String(time_inimigo[0].elementos[0])
	fundo = TextureRect.new()
	var p := fundo_caminho if fundo_caminho != "" else "res://arte/batalha/%s.png" % el
	if not ResourceLoader.exists(p):
		p = "res://arte/batalha/inicial.png"
	fundo.texture = load(p)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# J3: o fundo é maior que a tela para a paralaxe não mostrar a borda
	fundo.size = FUNDO_TAM
	fundo.position = FUNDO_POS
	fundo.pivot_offset = FUNDO_TAM / 2
	fundo.modulate = Color(0.42, 0.4, 0.52)  # escuro e com profundidade, para os efeitos brilharem
	# J3: o palco é o que a câmera move; painel, topo e faixas ficam fora dele, parados
	palco = Control.new()
	palco.size = Vector2(1280, 720)
	palco.pivot_offset = Vector2(640, 360)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(palco)
	palco.add_child(fundo)
	var veu := ColorRect.new()
	veu.size = FUNDO_TAM
	veu.position = FUNDO_POS
	veu.color = Color(0.02, 0.0, 0.08, 0.28)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(veu)
	camada_chao = Control.new()
	camada_chao.size = Vector2(1280, 720)
	camada_chao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_chao.draw.connect(_desenhar_chao)
	palco.add_child(camada_chao)
	camada_criaturas = Control.new()
	camada_criaturas.size = Vector2(1280, 720)
	camada_criaturas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(camada_criaturas)
	camada_clima = Control.new()
	camada_clima.size = Vector2(1280, 720)
	camada_clima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_clima.draw.connect(_desenhar_clima)
	palco.add_child(camada_clima)
	camada_fx = Control.new()
	camada_fx.size = Vector2(1280, 720)
	camada_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(camada_fx)
	camada_marcas = Control.new()  # barras, números e rótulos que seguem as criaturas
	camada_marcas.size = Vector2(1280, 720)
	camada_marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(camada_marcas)
	camada_frente = Control.new()  # J3: névoa da frente, a camada de paralaxe mais rápida
	camada_frente.size = FUNDO_TAM
	camada_frente.position = FUNDO_POS
	camada_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_frente.draw.connect(_desenhar_frente)
	palco.add_child(camada_frente)
	camada_ui = Control.new()
	camada_ui.size = Vector2(1280, 720)
	camada_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(camada_ui)
	# as criaturas usam z_index pela linha (0 a 2); clima, efeitos e interface ficam sempre por cima
	camada_clima.z_index = 3
	camada_marcas.z_index = 3  # barras de vida na frente de chifres e caudas
	camada_fx.z_index = 4
	camada_ui.z_index = 5
	_montar_topo()
	if not batalha.objetivo.is_empty():
		_montar_barra_objetivo()
	# painel de ações (baixo, à esquerda)
	painel = PanelContainer.new()
	painel.position = Vector2(16, PAINEL_Y)
	painel.size = Vector2(1000, 144)
	painel.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16, 0.92), 16, Color(1, 1, 1, 0.12), 2, 12))
	camada_ui.add_child(painel)
	painel_v = VBoxContainer.new()
	painel_v.add_theme_constant_override("separation", 6)
	painel.add_child(painel_v)
	# registro de eventos (canto esquerdo, abaixo da faixa do topo)
	log_lbl = RichTextLabel.new()
	log_lbl.bbcode_enabled = true
	log_lbl.position = Vector2(16, 120)
	log_lbl.size = Vector2(196, 250) if raid_chefe else Vector2(380, 110)  # na raid o time ocupa o centro
	log_lbl.scroll_following = true
	log_lbl.scroll_active = false
	log_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_lbl.add_theme_font_size_override("normal_font_size", 14)
	log_lbl.add_theme_constant_override("outline_size", 4)
	log_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	camada_ui.add_child(log_lbl)
	dica_lbl = Tema.label("", 18, Tema.OURO, true)
	dica_lbl.position = Vector2(0, PAINEL_Y - 36)
	dica_lbl.size = Vector2(1280, 30)
	dica_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica_lbl.add_theme_constant_override("outline_size", 6)
	dica_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	camada_ui.add_child(dica_lbl)
	# botão redondo de velocidade (canto de baixo, à direita)
	_velocidade = Config.velocidade_batalha()
	if raid_chefe:  # a raid começa em ×2 (o desvio roda sempre em ×1); a escolha guardada do jogador não muda
		_velocidade = maxi(2, int(_velocidade))
	btn_vel = _botao_redondo("×%d" % int(_velocidade), _trocar_velocidade)
	btn_vel.position = Vector2(1202, 602)
	btn_vel.tooltip_text = "Velocidade da batalha (tecla V)"
	camada_ui.add_child(btn_vel)
	btn_auto = _botao_redondo("Auto", _alternar_auto)
	btn_auto.position = Vector2(1044, 602)
	btn_auto.add_theme_font_size_override("font_size", 16)
	btn_auto.tooltip_text = "Ataques automáticos: cada criatura usa o golpe do plano dela em quem está de frente (tecla R liga e desliga)"
	_pintar_auto()
	camada_ui.add_child(btn_auto)
	btn_auto.visible = enigma.is_empty()
	# botão redondo das cartas (abre a carta da mão)
	btn_carta = _botao_redondo("Carta", _alternar_carta)
	btn_carta.position = Vector2(1123, 602)
	btn_carta.add_theme_font_size_override("font_size", 16)
	btn_carta.visible = modo.get("cartas", true)
	if not btn_carta.visible:
		btn_auto.position.x = btn_carta.position.x
	camada_ui.add_child(btn_carta)


func _montar_topo() -> void:
	var faixa := Control.new()
	faixa.size = Vector2(1280, 110)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_ui.add_child(faixa)
	var fd := ColorRect.new()
	fd.size = Vector2(1280, 56)
	fd.color = Color(0.03, 0.02, 0.08, 0.75)
	faixa.add_child(fd)
	var tit := Conquistas.titulo(jogador) if jogador else ""
	var esq := Tema.label(batalha.nome_jogador + (",  %s" % tit if tit != "" else ""), 26, AZUL, true)
	esq.position = Vector2(24, 10)
	esq.size = Vector2(500, 36)
	esq.add_theme_constant_override("outline_size", 6)
	faixa.add_child(esq)
	var dir := Tema.label(nome_adversario, 26, VERMELHO, true)
	dir.position = Vector2(756, 10)
	dir.size = Vector2(500, 36)
	dir.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dir.add_theme_constant_override("outline_size", 6)
	faixa.add_child(dir)
	var vs := Tema.label("VS", 38, Tema.OURO, true)
	vs.position = Vector2(590, 2)
	vs.size = Vector2(100, 50)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.add_theme_constant_override("outline_size", 8)
	vs.add_theme_color_override("font_outline_color", Color("#5a1a00"))
	faixa.add_child(vs)
	# sinergias ativas de cada lado, logo abaixo dos nomes
	for lado in [false, true]:
		var lista: Array = batalha.sinergias_inimigo if lado else batalha.sinergias_jogador
		var nomes: Array = []
		var tam := 0
		for sg in lista:  # cabe ~60 caracteres em meia tela; o resto vira "+N" (o tooltip mostra todas)
			if tam + String(sg.nome).length() > 52 and not nomes.is_empty():
				nomes.append("+%d" % (lista.size() - nomes.size()))
				break
			nomes.append(String(sg.nome))
			tam += String(sg.nome).length() + 3
		var ls := Tema.label(("✦ " + " · ".join(nomes)) if not nomes.is_empty() else "", 14, Color("#ffe9a8"), true)
		ls.add_theme_constant_override("outline_size", 4)
		ls.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		ls.position = Vector2(756 if lado else 24, 58)
		ls.size = Vector2(500, 22)
		if lado:
			ls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ls.tooltip_text = "\n".join(lista.map(func(sg): return "%s: %s" % [sg.nome, BatalhaEstrategica.texto_sinergia(sg)]))
		ls.mouse_filter = Control.MOUSE_FILTER_PASS
		faixa.add_child(ls)
	# Medidor de Sinergia de cada lado (enche com acertos, super efetivos e combos)
	for lado in [false, true]:
		var bm := Control.new()
		bm.size = Vector2(250, 22)
		bm.position = Vector2(1006 if lado else 24, 84)
		bm.mouse_filter = Control.MOUSE_FILTER_PASS
		bm.tooltip_text = "Medidor de Sinergia: enche com acertos, golpes super efetivos e combos. Cheio e com os 3 de pé, libera a Convergência."
		bm.draw.connect(_desenhar_medidor.bind(bm, lado))
		faixa.add_child(bm)
		_barras_medidor[lado] = bm
	if raid_chefe == null and modo.get("cartas", true):  # mana e cartas de cada lado: dá para prever a suprema
		for lado in [false, true]:
			var lm := Tema.label("", 14, Color("#9fd8ff"), true)
			lm.position = Vector2(1006 if lado else 24, 104)
			lm.size = Vector2(250, 20)
			lm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if lado else HORIZONTAL_ALIGNMENT_LEFT
			lm.add_theme_constant_override("outline_size", 5)
			lm.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			faixa.add_child(lm)
			_lbl_mana[lado] = lm
	lbl_rodada = Tema.label("", 17, Color.WHITE, true)
	lbl_rodada.position = Vector2(440, 54)
	lbl_rodada.size = Vector2(400, 24)
	lbl_rodada.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_rodada.add_theme_constant_override("outline_size", 5)
	faixa.add_child(lbl_rodada)
	# barra de ordem: retratos na ordem da rodada
	faixa_ordem = HBoxContainer.new()
	faixa_ordem.position = Vector2(440, 78)
	faixa_ordem.size = Vector2(400, 40)
	if raid_chefe:  # 9 Místicos e as ações do chefe: a fila cresce para os dois lados
		faixa_ordem.position.x = 310
		faixa_ordem.size.x = 660
	faixa_ordem.alignment = BoxContainer.ALIGNMENT_CENTER
	faixa_ordem.add_theme_constant_override("separation", 6)
	faixa.add_child(faixa_ordem)


func _desenhar_medidor(bm: Control, lado: bool) -> void:
	var v: float = _medidor_vis[lado] / 100.0
	var cheio := v >= 0.999
	var w := bm.size.x - 30.0
	var x0 := 0.0 if not lado else 30.0
	bm.draw_rect(Rect2(Vector2(x0, 6), Vector2(w, 12)), Color(0, 0, 0, 0.7))
	var cor := Tema.OURO if cheio else Color("#8f7bff")
	if cheio:
		cor = cor.lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 8.0))
	var larg := w * v
	bm.draw_rect(Rect2(Vector2(x0 + (w - larg if lado else 0.0), 7), Vector2(larg, 10)), cor)
	bm.draw_rect(Rect2(Vector2(x0, 6), Vector2(w, 12)), Color(1, 1, 1, 0.35), false, 1.0)
	var fonte := get_theme_default_font()
	var px := w + 4.0 if not lado else 0.0
	bm.draw_string_outline(fonte, Vector2(px, 17), "%d" % roundi(_medidor_vis[lado]), HORIZONTAL_ALIGNMENT_LEFT, 28, 13, 4, Color(0, 0, 0, 0.9))
	bm.draw_string(fonte, Vector2(px, 17), "%d" % roundi(_medidor_vis[lado]), HORIZONTAL_ALIGNMENT_LEFT, 28, 13, Tema.OURO if cheio else Color.WHITE)


func _atualizar_mana() -> void:
	for lado in _lbl_mana:
		var n: int = batalha.cartas_do_rival() if lado else batalha.mao.size() + batalha.deck.size()
		(_lbl_mana[lado] as Label).text = "Mana %d/%d  ·  %d carta%s" % [batalha.mana_ini if lado else batalha.mana, int(Dados.config_cartas.mana.maximo) if lado else batalha.mana_max, n, "" if n == 1 else "s"]


func _alternar_carta() -> void:
	if painel_carta and is_instance_valid(painel_carta):
		painel_carta.queue_free()
		painel_carta = null
		return
	if _formacao or batalha.carta_atual == "":
		return
	painel_carta = PanelContainer.new()
	painel_carta.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16, 0.96), 16, Tema.OURO, 2, 12))
	var n := batalha.mao.size()
	painel_carta.position = Vector2(1256 - 24 - n * 170 + 12, 140)
	camada_ui.add_child(painel_carta)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	painel_carta.add_child(v)
	v.add_child(Tema.label("Mana %d/%d  ·  %s  ·  descartes: %d" % [batalha.mana, batalha.mana_max, "1 carta por rodada" if n > 1 else "sua carta", batalha.descartes], 15, Tema.TEXTO_SUAVE))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	v.add_child(fila)
	var antes := batalha.indice_mao()
	for i in n:
		batalha.escolher_carta(i)
		var pode := batalha.pode_usar_carta() and not tocando
		var alvo := batalha.carta_precisa_alvo()
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		fila.add_child(col)
		var cv := CartaVisual.new()
		cv.carta_id = String(batalha.mao[i])
		cv.custom_minimum_size = Vector2(158, 240)
		cv.modulate = Color.WHITE if pode else Color(0.62, 0.62, 0.7)
		col.add_child(cv)
		var usar := Tema.botao("Usar (%d)%s" % [int(batalha.carta().get("custo", 0)), " ◎" if alvo else ""], func():
			batalha.escolher_carta(i)
			if alvo:
				_carta_mirando = true
				_golpe_escolhido = -1
				dica_lbl.text = "Clique no inimigo que vai receber a carta · botão direito cancela"
			else:
				_agir(func(): batalha.jogador_carta())
			_alternar_carta(), true)
		usar.name = "Usar%d" % i
		usar.tooltip_text = String(batalha.carta().get("texto", ""))
		usar.disabled = not pode
		col.add_child(usar)
		var desc := Tema.botao("Descartar", func():
			batalha.escolher_carta(i)
			batalha.descartar_carta()
			_alternar_carta()
			_atualizar_painel(), false)
		desc.disabled = batalha.descartes <= 0 or batalha.carta_usada_no_turno or not batalha.pode_agir() or tocando
		col.add_child(desc)
	batalha.escolher_carta(antes)


## Uma carta aparece grande do lado de quem a usou.
func _animar_carta(ev: Dictionary) -> void:
	Som.efeito("carta")
	var cv := CartaVisual.new()
	cv.carta_id = String(ev.id)
	cv.size = Vector2(150, 225)
	cv.position = Vector2(1060 if ev.ini else 70, 150)
	cv.pivot_offset = Vector2(75, 112)
	cv.scale = Vector2(0.3, 0.3)
	camada_ui.add_child(cv)
	var tw := create_tween()
	tw.tween_property(cv, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.6)
	tw.tween_property(cv, "modulate:a", 0.0, 0.25)
	tw.tween_callback(cv.queue_free)
	if Config.efeitos_completos():
		EfeitosBatalha.luz(camada_fx, "brilho", cv.position + Vector2(75, 112), Color(Tema.OURO, 0.5), 60, 320, 0.5, true)
	await get_tree().create_timer(0.7).timeout


func _botao_redondo(t: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(74, 74)
	b.size = Vector2(74, 74)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := Tema.caixa(Color("#2b1f55") if st != "hover" else Color("#3d2c78"), 37, Tema.OURO, 3, 2)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(acao)
	return b


# ================================================================ posições

## Pé da criatura numa casa (lado esquerdo = jogador). Coluna 0 é a frente (perto do centro).
func pos_casa(do_jogador: bool, c: Vector2i) -> Vector2:
	return _pos_f(do_jogador, float(c.x), float(c.y))


## J3: chão em perspectiva (trapézio). Linha de trás (y = 0) mais alta, menor e mais junta;
## a da frente (y = 2) maior e mais aberta. Aceita frações para desenhar a grade do chão.
func _pos_f(do_jogador: bool, fx: float, fy: float) -> Vector2:
	if raid_chefe:
		# raid: até 9 de um lado só. A linha do meio avança meia casa, como tijolos: ninguém fica atrás de ninguém
		var meia := 1.0 - absf(fy - 1.0)
		return Vector2(664.0 + 92.0 * meia - fx * 184.0, 266.0 + fy * 120.0)
	# colunas afastadas e linhas em diagonal (a de baixo mais para o centro): ninguém tampa ninguém
	var dx := (142.0 + fx * 186.0) * _esc_f(fy) + (1.0 - fy) * 22.0
	var y := 318.0 + fy * 96.0
	return Vector2(640.0 - dx if do_jogador else 640.0 + dx, y)


func _esc_f(fy: float) -> float:
	if raid_chefe:
		return 0.68 + fy * 0.05
	return 0.82 + fy * 0.09


func escala_casa(c: Vector2i) -> float:
	return _esc_f(float(c.y))


func _criar_criatura(m: Mistico) -> void:
	var a := ArteCriatura.new()
	a.de_mistico(m)
	a.size = Vector2(TAM, TAM)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.material = EfeitosBatalha.material_dissolver()
	camada_criaturas.add_child(a)
	_arte[m] = a
	var bar := Control.new()
	bar.size = Vector2(112, 42)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_desenhar_barra.bind(bar, m))
	camada_marcas.add_child(bar)
	_barra[m] = bar
	_colocar(m, false)


## Põe a criatura na casa dela (animado ou não). Linhas de baixo ficam na frente (ordem por Y).
func _colocar(m: Mistico, animar: bool, dur := 0.35) -> void:
	var a: ArteCriatura = _arte[m]
	var jog := not batalha._eh_ini(m)
	var c: Vector2i = batalha.casa[m]
	var s := _escala(m)
	var pe := _pe(m)
	var alvo := pe - Vector2(TAM * s * 0.5, TAM * s * 0.92)
	var esc := Vector2(s, s)
	if jog:  # o time do jogador olha para a direita
		esc.x = -s
		alvo.x += TAM * s
	a.z_index = 2 if eh_chefe(m) else c.y
	if animar:
		var tw := create_tween().set_parallel()
		tw.tween_property(a, "position", alvo, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(a, "scale", esc, dur)
	else:
		a.position = alvo
		a.scale = esc


func _centro(m: Mistico) -> Vector2:
	var c: Vector2i = batalha.casa[m]
	if eh_chefe(m):
		return PE_CHEFE - Vector2(0, TAM * ESC_CHEFE * 0.42)
	return pos_casa(not batalha._eh_ini(m), c) - Vector2(0, TAM * escala_casa(c) * 0.42)


func _desenhar_barra(bar: Control, m: Mistico) -> void:
	var hv: Array = _hp_vis.get(m, [m.hp, m.hp_max])
	var f := clampf(float(hv[0]) / maxf(1.0, float(hv[1])), 0.0, 1.0)
	var cor_el := Tema.cor_elemento(String(m.elementos[0]))
	bar.draw_rect(Rect2(Vector2(20, 7), Vector2(90, 10)), Color(0, 0, 0, 0.7))
	var cor_hp := Color("#4fd67a") if f > 0.5 else (Color("#f2c14e") if f > 0.25 else Color("#ff6b5a"))
	bar.draw_rect(Rect2(Vector2(21, 8), Vector2(88 * f, 8)), cor_hp)
	if _golpe_escolhido >= 0 and not tocando and batalha._eh_ini(m) and batalha.pode_agir() and m in batalha.alvos_validos(batalha.atual, _gid_escolhido()):
		var tira := float(batalha.previsao(batalha.atual, m, _gid_escolhido(), _extra_combo(m, _gid_escolhido())).media) / maxf(1.0, float(hv[1]))
		var de := maxf(0.0, f - tira)  # o pedaço que o golpe deve tirar pisca
		bar.draw_rect(Rect2(Vector2(21 + 88 * de, 8), Vector2(maxf(2.0, 88 * (f - de)), 8)), Color(1, 0.96, 0.8, 0.5 + 0.4 * sin(_t * 9.0)))
	bar.draw_circle(Vector2(10, 12), 10, Color(0, 0, 0, 0.7))
	bar.draw_circle(Vector2(10, 12), 8, cor_el)
	var fonte := get_theme_default_font()
	# liga com limite: o nível engana (todos encolhem até o mesmo PM), então aparece o PM
	var forca := "%s PM" % Rotina.milhar(m.pm()) if m.teto_pm > 0 else "Nv %d" % m.nivel
	bar.draw_string_outline(fonte, Vector2(24, 5), forca, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
	bar.draw_string(fonte, Vector2(24, 5), forca, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	if batalha.atual == m and not _formacao:
		bar.draw_rect(Rect2(Vector2(19, 6), Vector2(92, 12)), Tema.OURO, false, 2.0)
	if batalha.eh_reforco(m):  # o Místico do aprendiz leva o nome dele em dourado
		var quem := String(batalha.info_de(m).get("nome", "Aprendiz"))
		bar.draw_string_outline(fonte, Vector2(64, 5), quem, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		bar.draw_string(fonte, Vector2(64, 5), quem, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.OURO)
	IconesEstado.desenhar(bar, Vector2(14, 22), m, fonte)
	if not _obj_vis.is_empty() and _obj_vis.tipo == "reliquia" and m == (_obj_vis.leva if _obj_vis.leva else _obj_vis.guarda) and not m.caido():
		_desenhar_reliquia(bar)
	if m.buffs.has("carga") and batalha._eh_ini(m) and not m.caido():  # vai soltar um golpe forte na próxima vez dela
		var bal := Vector2(65, -26 + 3.0 * sin(_t * 6.0))
		bar.draw_rect(Rect2(bal - Vector2(62, 13), Vector2(124, 20)), Color("#7a1414"))
		bar.draw_rect(Rect2(bal - Vector2(62, 13), Vector2(124, 20)), Color("#ffd76a"), false, 2.0)
		bar.draw_string(fonte, bal + Vector2(-62, 2), "! Golpe forte", HORIZONTAL_ALIGNMENT_CENTER, 124, 13, Color.WHITE)


## Círculos rúnicos de cada casa: apagados se vazios; acesos se ocupados; dourados se são alvo.
func _desenhar_chao() -> void:
	var alvos: Array = []
	if _golpe_escolhido >= 0 and batalha.pode_agir():
		alvos = batalha.alvos_validos(batalha.atual, _gid_escolhido())
	# J3: grade do chão em trapézio (as linhas fogem para o fundo) e a luz de quem age
	for jog in ([] if raid_chefe else [true, false]):  # na raid as casas são desencontradas: só os círculos
		var cor_g := Color(1, 1, 1, 0.07)
		for k in 4:
			var fy := k - 0.5
			camada_chao.draw_line(_pos_f(jog, -0.5, fy), _pos_f(jog, 2.5, fy), cor_g, 1.5, true)
			var fx := k - 0.5
			camada_chao.draw_line(_pos_f(jog, fx, -0.5), _pos_f(jog, fx, 2.5), cor_g, 1.5, true)
	if batalha.atual and batalha.casa.has(batalha.atual) and not _formacao and batalha.atual.hp > 0:
		var pa := _pe(batalha.atual)
		var ce := Tema.cor_elemento(String(batalha.atual.elementos[0]))
		var sa := _escala(batalha.atual)
		for i in 5:
			var k := 1.0 - i / 5.0
			_elipse_cheia(pa, Vector2(110, 34) * sa * (0.5 + k * 0.7), Color(ce, 0.05 + 0.03 * sin(_t * 3.0)))
	if raid_chefe and not raid_chefe.caido():  # o chefe tem um círculo só, do tamanho dele
		var cc := Color(Tema.cor_elemento(String(raid_chefe.elementos[0])), 0.55)
		if raid_chefe in alvos:
			cc = Color(Tema.OURO, 0.6 + 0.35 * sin(_t * 6.0))
		_elipse(PE_CHEFE, Vector2(190, 44), cc, 4.0)
		_elipse(PE_CHEFE, Vector2(150, 33), Color(cc, cc.a * 0.6), 2.0)
		for i in 10:
			var an := -_t * 0.3 + TAU * i / 10.0
			camada_chao.draw_circle(PE_CHEFE + Vector2(cos(an) * 170.0, sin(an) * 38.5), 4.0, Color(cc, cc.a * 0.9))
	for jog in ([true] if raid_chefe else [true, false]):
		var lado: Array[Mistico] = time_jogador if jog else time_inimigo
		for x in 3:
			for y in 3:
				var c := Vector2i(x, y)
				var p := pos_casa(jog, c)
				var s := escala_casa(c)
				var r := Vector2(62, 18) * s * 1.3
				var quem := batalha.quem_esta(lado, c)
				var cor := Color(1, 1, 1, 0.12)
				if quem:
					cor = Color(Tema.cor_elemento(String(quem.elementos[0])), 0.55)
				if quem and quem in alvos:
					cor = Color(Tema.OURO, 0.6 + 0.35 * sin(_t * 6.0))
				if (_formacao or _modo_mover) and jog:
					cor = Color(AZUL, 0.35 + 0.15 * sin(_t * 4.0)) if not quem else cor
				if quem and quem == batalha.atual and not _formacao:
					cor = Color(1, 1, 1, 0.75)
				_elipse(p, r, cor, 3.0)
				_elipse(p, r * 0.72, Color(cor, cor.a * 0.6), 2.0)
				for i in 6:
					var ang := _t * 0.4 * (1 if jog else -1) + TAU * i / 6.0
					camada_chao.draw_circle(p + Vector2(cos(ang) * r.x * 0.86, sin(ang) * r.y * 0.86), 2.5 * s, Color(cor, cor.a * 0.9))


func _elipse_cheia(c: Vector2, r: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var ang := TAU * i / 32.0
		pts.append(c + Vector2(cos(ang) * r.x, sin(ang) * r.y))
	camada_chao.draw_colored_polygon(pts, cor)


func _elipse(c: Vector2, r: Vector2, cor: Color, larg: float) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	camada_chao.draw_polyline(pts, cor, larg, true)


# ================================================================ formação

func _mostrar_formacao() -> void:
	_formacao = true
	painel.position.y = (540 if reforco == null else 512) - (22 if automatico else 0)  # o reforço e o plano precisam de espaço
	dica_lbl.position.y = painel.position.y - 40
	lbl_rodada.text = "Formação"
	_limpar_painel()
	if automatico:
		painel_v.add_child(Tema.label(("Todas atacam o chefe." if raid_chefe else "Arraste para escolher quem cada uma enfrenta.") + " Toque no botão dela para trocar o golpe: elas atacam sozinhas.", 15, Tema.TEXTO_SUAVE))
	else:
		painel_v.add_child(Tema.label("Arraste seus Místicos para as casas. Frente: +%d%% corpo a corpo e é quem apanha primeiro. Trás: −%d%% de dano recebido." % [roundi(batalha.bonus_frente * 100), roundi(batalha.defesa_tras * 100)], 15, Tema.TEXTO_SUAVE))
	if reforco:
		painel_v.add_child(Tema.label("Reforço: %s (%s) luta com %s, nível %d. Ele age sozinho e usa as próprias cartas." % [
			reforco_info.get("nome", "Aprendiz"), reforco_info.get("posto", ""), reforco.nome_exibido(), reforco.nivel], 15, Tema.OURO))
	var partes: Array = []
	var max_sg := 2 if automatico else 5  # com o plano na tela só cabe uma linha; com 7 a 9 Místicos (raid) a lista inteira empurraria os botões para fora da tela
	for sg in batalha.sinergias_jogador.slice(0, max_sg):
		partes.append("[color=#ffd76a]%s[/color] (%s%s)" % [sg.nome, BatalhaEstrategica.texto_sinergia(sg), ("; combo " + String(sg.combo)) if sg.has("combo") and not automatico else ""])
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.custom_minimum_size = Vector2(990, 0)
	rt.add_theme_font_size_override("normal_font_size", 14)
	if batalha.sinergias_jogador.size() > max_sg:
		partes.append("[color=#b8b0d8]e mais %d[/color]" % (batalha.sinergias_jogador.size() - max_sg))
	rt.text = ("Sinergias do seu time: " + " · ".join(partes)) if not partes.is_empty() else "[color=#b8b0d8]Sem sinergia: misture Místicos de elementos que combinam (por exemplo Fogo + Vento) para ganhar bônus.[/color]"
	painel_v.add_child(rt)
	if automatico:  # o golpe de cada uma é escolhido antes da luta
		painel_plano = PainelPlano.criar(batalha, batalha.proprios(), 62)
		painel_v.add_child(painel_plano)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	painel_v.add_child(h)
	var b := Tema.botao("Lutar!", comecar_luta, true)
	b.custom_minimum_size = Vector2(220, 46 if automatico else 52)
	h.add_child(b)
	var inv := Tema.botao("Formação padrão", func():
		batalha.formacao_padrao(time_jogador)
		for m in time_jogador:
			_colocar(m, true)
		if is_instance_valid(painel_plano):
			painel_plano.atualizar(), false)
	inv.custom_minimum_size = Vector2(220, 46 if automatico else 52)
	h.add_child(inv)
	dica_lbl.text = "" if raid_chefe else "Prepare a formação"  # na raid ela taparia as casas de baixo


## Troca a casa de um Místico na formação (o que estiver lá vai para a casa antiga).
func mover_na_formacao(m: Mistico, para: Vector2i) -> void:
	var de: Vector2i = batalha.casa[m]
	var outro := batalha.quem_esta(time_jogador, para)
	batalha.casa[m] = para
	if outro and outro != m:
		batalha.casa[outro] = de
		_colocar(outro, true)
	_colocar(m, true)
	if is_instance_valid(painel_plano):
		painel_plano.atualizar()  # mudou quem está de frente


func _casa_sob(pos: Vector2, jog: bool) -> Vector2i:
	var melhor := Vector2i(-1, -1)
	var d := 80.0
	for x in 3:
		for y in 3:
			var dd := pos.distance_to(pos_casa(jog, Vector2i(x, y)) - Vector2(0, 30))
			if dd < d:
				d = dd
				melhor = Vector2i(x, y)
	return melhor


func _criatura_sob(pos: Vector2, lado: Array[Mistico]) -> Mistico:
	var melhor: Mistico = null
	var menor := INF
	for m in lado:
		if m.caido():
			continue
		var d := pos.distance_to(_centro(m))
		if d < (200.0 if eh_chefe(m) else 80.0) and d < menor:  # a mais perto do toque, não a primeira da lista
			menor = d
			melhor = m
	return melhor


func _input(ev: InputEvent) -> void:
	if batalha == null:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = ev.position
		if _formacao:
			if ev.pressed:
				_arrastando = _criatura_sob(p, time_jogador)
			elif _arrastando:
				var c := _casa_sob(p, true)
				if c.x >= 0:
					mover_na_formacao(_arrastando, c)
				else:
					_colocar(_arrastando, true)
				_arrastando = null
			return
		if not ev.pressed or tocando or not batalha.pode_agir():
			return
		if _carta_mirando:
			var alvo_c := _criatura_sob(p, time_inimigo)
			if alvo_c:
				_carta_mirando = false
				_agir(func(): batalha.jogador_carta(alvo_c))
			return
		if _modo_mover:
			var c := _casa_sob(p, true)
			if c.x >= 0:
				_modo_mover = false
				_agir(func(): batalha.jogador_mover(c))
			return
		if _golpe_escolhido >= 0:
			var alvo := _criatura_sob(p, time_inimigo)
			if alvo:
				clicar_alvo(alvo)
			return
		if not FichaBatalha.fechar(camada_ui) and p.y > 125 and p.y < PAINEL_Y and painel_carta == null:
			for lado in [time_inimigo, batalha.time]:
				var quem := _criatura_sob(p, lado)
				if quem:
					FichaBatalha.abrir(camada_ui, quem, not batalha._eh_ini(quem), " · vel %d" % batalha.vel_efetiva(quem))
					break
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
		FichaBatalha.fechar(camada_ui)
		_cancelar_escolha()
	elif ev is InputEventMouseMotion and _arrastando:
		var a: ArteCriatura = _arte[_arrastando]
		a.position = ev.position - Vector2(-TAM * absf(a.scale.x) * 0.5, TAM * absf(a.scale.y) * 0.55)


# ================================================================ luta

func comecar_luta() -> void:
	if not _formacao:
		return
	_formacao = false
	painel_plano = null  # o da formação é mais baixo; a luta monta o dela
	painel.position.y = PAINEL_Y
	painel.size.y = 144
	dica_lbl.position.y = PAINEL_Y - 36
	batalha.evento.connect(func(txt, tipo): _fila.append({"tipo": "texto", "texto": txt, "cor": tipo}))
	batalha.golpe_elemento.connect(func(_el, _i): pass)
	batalha.golpe_acertou.connect(func(_ai, valor, mult, hp, hpm): _fila.append({"tipo": "dano", "atac": batalha.ultimo_atac,
		"alvo": batalha.ultimo_alvo, "valor": valor, "mult": mult, "hp": hp, "max": hpm, "g": batalha.ultimo_golpe.duplicate()}))
	batalha.hp_mudou.connect(func(_ai, valor, hp, hpm): _fila.append({"tipo": "cura", "m": batalha.ultimo_curado, "valor": valor, "hp": hp, "max": hpm}))
	batalha.golpe_carregando.connect(func(_dj, el): _fila.append({"tipo": "carga", "m": batalha.atual, "el": el}))
	batalha.dupla.connect(func(nome, quem, _di): _fila.append({"tipo": "dupla", "nome": nome, "quem": quem}))
	batalha.golpe_suporte.connect(func(m, g): _fila.append({"tipo": "apoio", "m": m, "el": String(g.elemento), "nome": String(g.nome)}))
	batalha.moveu.connect(func(m, _de, _para): _fila.append({"tipo": "mover", "m": m}))
	batalha.vez_mudou.connect(func(m): _fila.append({"tipo": "vez", "m": m}))
	batalha.convergencia.connect(func(di, conv, quem): _fila.append({"tipo": "convergencia", "ini": di, "conv": conv, "quem": quem}))
	batalha.clima_mudou.connect(func(id): _fila.append({"tipo": "clima", "id": id}))
	batalha.carta_usada.connect(func(di, cid): _fila.append({"tipo": "carta", "ini": di, "id": cid}))
	batalha.combo.connect(func(nome, e1, e2): _fila.append({"tipo": "combo", "nome": nome, "el1": e1, "el2": e2, "alvo": batalha.ultimo_alvo}))
	batalha.rodada_mudou.connect(func(n): _fila.append({"tipo": "rodada", "n": n}))
	if batalha is BatalhaFinal:
		(batalha as BatalhaFinal).grimorio_aberto.connect(func(s): _fila.append({"tipo": "combo", "titulo": "O GRIMÓRIO SE ABRE!", "nome": s.nome, "el1": "neutro", "el2": "vento", "alvo": null}))
	batalha.reforco_entrou.connect(func(novo, antigo): _fila.append({"tipo": "entrou", "m": novo, "antigo": antigo}))
	if batalha is BatalhaRaid:
		var br: BatalhaRaid = batalha
		br.especial_preparado.connect(func(nome, dir, alvo): _fila.append({"tipo": "desvio", "nome": nome, "dir": dir, "alvo": alvo}))
		br.escudo_mudou.connect(func(v, mx): _fila.append({"tipo": "escudo", "v": v, "max": mx}))
		br.contragolpe.connect(func(v, hp): _fila.append({"tipo": "contragolpe", "v": v, "hp": hp}))
		br.fase_mudou.connect(func(f): _fila.append({"tipo": "fase", "f": f}))
		_escudo_vis = [br.escudo_chefe, br.escudo_max]
	_rival_pelo_plano()
	usou_auto = usou_auto or automatico
	batalha.comecar()
	_tocar_fila()


func _agir(acao: Callable) -> void:
	if tocando:
		return
	_golpe_escolhido = -1
	FichaBatalha.fechar(camada_ui)
	acao.call()
	_tocar_fila()


func jogar_automatico() -> void:
	usou_auto = true
	_agir(func(): batalha.acao_automatica())


func _alternar_auto() -> void:
	if not enigma.is_empty():
		return
	automatico = not automatico
	if not licao:  # a escolha feita na lição não muda a preferência do jogador
		Config.definir_batalha_automatica(automatico)
	Som.efeito("ui_clique")
	_pintar_auto()
	if _formacao:
		_mostrar_formacao()
		return
	usou_auto = usou_auto or automatico
	_rival_pelo_plano()
	_atualizar_painel()
	if not tocando:
		_passo_auto()


## Duelo sem nível de rival: com os ataques automáticos ele segue a mesma regra que você (com nível, vale Batalha.esperteza); o chefe da raid e Ozne continuam jogando como sempre.
func _rival_pelo_plano() -> void:
	if not enigma.is_empty():  # ele já segue o plano, e sempre o mesmo
		return
	batalha.rival_pelo_plano = automatico and raid_chefe == null and final_supremo == null


func _pintar_auto() -> void:
	btn_auto.text = "Auto\nligado" if automatico else "Auto"
	btn_auto.add_theme_font_size_override("font_size", 13 if automatico else 16)
	btn_auto.add_theme_color_override("font_color", Tema.OURO if automatico else Color.WHITE)
	btn_auto.add_theme_stylebox_override("normal", Tema.caixa(Color("#8a5a00") if automatico else Color("#2b1f55"), 37, Tema.OURO, 3, 2))


## Auto ligado: um respiro (dá tempo de desligar) e a próxima jogada.
func _passo_auto() -> void:
	if not automatico or not batalha.pode_agir():
		return
	await get_tree().create_timer(0.3 / _velocidade).timeout
	if automatico and not tocando and batalha.pode_agir():
		_golpe_escolhido = -1
		_modo_mover = false
		_carta_mirando = false
		if painel_carta and is_instance_valid(painel_carta):
			_alternar_carta()
		_agir(func(): batalha.acao_do_plano())


func _trocar_velocidade() -> void:
	_velocidade = int(_velocidade) % 3 + 1
	if raid_chefe == null:
		Config.definir_velocidade_batalha(int(_velocidade))
	Som.efeito("ui_clique")
	btn_vel.text = "×%d" % int(_velocidade)
	if tocando:
		Engine.time_scale = _velocidade


## Atalhos: 1 a 4 escolhe o golpe (de novo: ataca o alvo sugerido), C carta, V velocidade, R automático, Esc cancela.
func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo) or batalha == null or _formacao or apresentacao != null and is_instance_valid(apresentacao):
		return
	var k: int = ev.physical_keycode
	if k == KEY_V:
		_trocar_velocidade()
	elif k == KEY_R:
		_alternar_auto()
	elif tocando or not batalha.pode_agir():
		return
	elif k == KEY_C and btn_carta.visible:
		_alternar_carta()
	elif k == KEY_ESCAPE:
		FichaBatalha.fechar(camada_ui)
		_cancelar_escolha()
	elif k >= KEY_1 and k <= KEY_4 and k - KEY_1 < batalha.atual.golpes.size():
		_apertar_golpe(k - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()


func _cancelar_escolha() -> void:
	_golpe_escolhido = -1
	_modo_mover = false
	_carta_mirando = false
	_atualizar_painel()


## Botão do golpe: escolhe; se já estava escolhido, ou se só existe um alvo, ataca direto.
func _apertar_golpe(i: int) -> void:
	var gid := String(batalha.atual.golpes[i])
	if not batalha.atual.buffs.has("carga") and not batalha.golpe_usavel(batalha.atual, gid) and not batalha.sem_golpe_usavel(batalha.atual):
		return
	var repetiu := _golpe_escolhido == i
	escolher_golpe(i)
	var alvos := batalha.alvos_validos(batalha.atual, _gid_escolhido())
	if alvos.size() == 1 or (repetiu and not alvos.is_empty()):
		var m := alvo_sugerido(_gid_escolhido())
		if m:
			clicar_alvo(m)


func _extra_combo(alvo: Mistico, gid: String) -> float:
	return 1.0 if batalha.combo_possivel(batalha.atual, alvo, gid).is_empty() else 1.0 + float(BatalhaEstrategica.tabela().get("bonus_combo", 0.25))


## O melhor alvo deste golpe: quem cai com ele; senão, quem perde a maior parte da vida.
func alvo_sugerido(gid: String) -> Mistico:
	var melhor: Mistico = null
	var nota := -1.0
	for m in batalha.alvos_validos(batalha.atual, gid):
		var p := batalha.previsao(batalha.atual, m, gid, _extra_combo(m, gid))
		var n := float(p.media) / maxf(1.0, float(m.hp)) + (10.0 if p.nocaute == "certo" else 0.0)
		if n > nota:
			nota = n
			melhor = m
	return melhor


func escolher_golpe(i: int) -> void:
	_golpe_escolhido = i
	_modo_mover = false
	_atualizar_painel()


func clicar_alvo(alvo: Mistico) -> void:
	if _golpe_escolhido < 0:
		return
	var i := _golpe_escolhido
	_agir(func(): batalha.jogador_golpe_em(i, alvo))


func _gid_escolhido() -> String:
	var a := batalha.atual
	if a.buffs.has("carga"):
		return String(a.buffs.carga.golpe)
	return String(a.golpes[clampi(_golpe_escolhido, 0, a.golpes.size() - 1)])


func _tocar_fila() -> void:
	if tocando:
		return
	tocando = true
	Engine.time_scale = _velocidade
	_atualizar_painel()
	while not _fila.is_empty():
		var ev: Dictionary = _fila.pop_front()
		match ev.tipo:
			"texto":
				_adicionar_log(ev.texto, ev.cor)
			"rodada":
				_texto_rodada(ev.n)
				_montar_ordem()
				await get_tree().create_timer(0.35).timeout
			"vez":
				_destacar_ordem(ev.m)
				await get_tree().create_timer(0.12).timeout
			"dano":
				await _animar_dano(ev)
			"cura":
				await _animar_cura(ev)
			"carga":
				await _animar_carga(ev)
			"apoio":
				if ev.m and _arte.has(ev.m):
					_rotulo(ev.m, String(ev.nome), Tema.cor_elemento(String(ev.el) if ev.el != "neutro" else "vento").lightened(0.4))
					if Config.efeitos_completos():
						AnimGolpes.apoio(camada_fx, _centro(ev.m), _pe(ev.m), String(ev.el))
					await get_tree().create_timer(0.6).timeout
			"combo":
				await _animar_combo(ev)
			"dupla":
				await _animar_dupla(ev)
			"carta":
				await _animar_carta(ev)
			"convergencia":
				await _animar_convergencia(ev)
			"clima":
				await _animar_clima(ev.id)
			"mover":
				_colocar(ev.m, true)
				await get_tree().create_timer(0.38).timeout
			"entrou":
				if not _arte.has(ev.m):
					_hp_vis[ev.m] = [ev.m.hp, ev.m.hp_max]
					_criar_criatura(ev.m)
					AnimAcao.entrada(_arte[ev.m])
					_poeira(_pe(ev.m))
					_rotulo(ev.m, "Entrou!", Tema.OURO)
					_montar_ordem()
					await get_tree().create_timer(0.4).timeout
			"escudo":
				_escudo_vis = [ev.v, ev.max]
				if barra_chefe:
					barra_chefe.queue_redraw()
			"contragolpe":
				_hp_vis[raid_chefe] = [ev.hp, raid_chefe.hp_max]
				if barra_chefe:
					barra_chefe.queue_redraw()
				_rotulo(raid_chefe, "Contragolpe −%d" % int(ev.v), Tema.OURO)
			"fase":
				_fase_vis = int(ev.f)
				_hp_vis[raid_chefe] = [raid_chefe.hp_max, raid_chefe.hp_max]
				_arte[raid_chefe].visible = true
				(_arte[raid_chefe].material as ShaderMaterial).set_shader_parameter("progresso", 0.0)
				_rotulo(raid_chefe, "FASE %d!" % _fase_vis, VERMELHO)
				_tremer(14.0)
				await get_tree().create_timer(0.9).timeout
			"desvio":
				await _desvio(ev)
	tocando = false
	Engine.time_scale = 1.0
	_atualizar_painel()
	_passo_auto()
	if batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
		_mostrar_fim()


# ================================================================ animações

## Golpe especial do chefe: abre o aviso de desvio, espera o deslize e resolve na batalha.
func _desvio(ev: Dictionary) -> void:
	var vel := Engine.time_scale
	Engine.time_scale = 1.0
	var p := PromptDesvio.new()
	p.centro = _centro(ev.alvo) if ev.alvo and _arte.has(ev.alvo) else Vector2(400, 330)
	p.direcao = ev.dir
	p.nome_golpe = String(ev.nome)
	p.janela_maior = Config.janela_maior()
	p.auto = auto_desvio
	camada_ui.add_child(p)
	desvio_na_tela = true
	var res: String = await p.resolvido
	p.queue_free()
	desvio_na_tela = false
	var txt: String = {"perfeito": "Perfeito!", "parcial": "Desvio!"}.get(res, "Acertou em cheio!")
	var l := Tema.label(txt, 64 if res == "perfeito" else 44, Tema.OURO if res == "perfeito" else (Tema.BOM if res == "parcial" else VERMELHO), true)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, 90)
	l.position = Vector2(0, 200)
	camada_ui.add_child(l)
	create_tween().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.6)
	get_tree().create_timer(1.6).timeout.connect(l.queue_free)
	(batalha as BatalhaRaid).resolver_desvio(res)
	Som.efeito("bonus" if res == "perfeito" else ("arremesso" if res == "parcial" else "captura_falha"))
	if res == "perfeito":  # câmera lenta curta
		Engine.time_scale = 0.3
		await get_tree().create_timer(0.45 * 0.3).timeout
	Engine.time_scale = vel

func _animar_dano(ev: Dictionary) -> void:
	var alvo: Mistico = ev.alvo
	var atac: Mistico = ev.atac
	var g: Dictionary = ev.g
	var a_alvo: ArteCriatura = _arte[alvo]
	var el := String(g.get("elemento", alvo.elementos[0]))
	var completo := Config.efeitos_completos()
	var c_alvo := _centro(alvo)
	if g.get("convergencia", false):
		Som.golpe(el, 2.0, 0.85)
		_piscar(a_alvo, Tema.cor_elemento(el))
		_numero(alvo, ev.valor, Tema.OURO, 52)
		_atualizar_hp(alvo, ev.hp, ev.max)
		if ev.hp <= 0:
			_desmaiar(alvo)
		await get_tree().create_timer(0.22).timeout
		return
	if g.get("tique", false):
		Som.golpe(el, -9.0, 1.3)
		_piscar(a_alvo, Tema.cor_elemento(el))
		_numero(alvo, ev.valor, Tema.cor_elemento(el).lightened(0.3), 26)
		_atualizar_hp(alvo, ev.hp, ev.max)
		await get_tree().create_timer(0.45).timeout
		return
	var seguinte := int(g.get("_i", 0)) > 0
	var tipo := String(g.get("tipo", "projetil"))
	var a_atac: ArteCriatura = _arte[atac] if atac and _arte.has(atac) else null
	if not seguinte and completo and atac and (g.get("lendario", false) or g.get("assinatura", false)):
		# assinatura e golpe de lendária: nome na tela; a lendária ainda escurece a arena e faz o motivo dela
		AnimGolpes.faixa_nome(camada_ui, String(g.get("nome", "")), Tema.cor_elemento(el), g.get("lendario", false))
		Som.voz_de(atac, 1.0, 0.9)
		if g.get("lendario", false):
			Som.efeito("supremo")
			var veu := ColorRect.new()
			veu.color = Color(0.01, 0.0, 0.04, 0.0)
			veu.size = Vector2(1280, 720)
			veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
			camada_fx.add_child(veu)
			camada_fx.move_child(veu, 0)
			var tv := create_tween()
			tv.tween_property(veu, "color:a", 0.6, 0.25)
			EfeitosBatalha.aura(camada_fx, _pe(atac), _centro(atac), el, 0.8)
			await get_tree().create_timer(0.4).timeout
			await get_tree().create_timer(AnimGolpes.motivo(camada_fx, String(g.get("_id", "")), _centro(atac), c_alvo, _pe(alvo), el)).timeout
			var tv2 := create_tween()
			tv2.tween_interval(0.5)
			tv2.tween_property(veu, "color:a", 0.0, 0.3)
			tv2.tween_callback(veu.queue_free)
	var volta := Vector2.ZERO
	if a_atac and not seguinte:
		volta = a_atac.position
		# J3: a câmera chega perto; assinatura e golpe de lendária pedem mais zoom e um leve giro
		if g.get("lendario", false) or g.get("assinatura", false):
			_camera(_centro(atac).lerp(c_alvo, 0.35), 1.13, 0.025 * (1.0 if batalha._eh_ini(atac) else -1.0), 0.3)
		else:
			_camera(_centro(atac).lerp(c_alvo, 0.5), 1.045, 0.0, 0.3)
		var corpo: bool = tipo in BatalhaEstrategica.TIPOS_CORPO or not completo
		# J2: antecipação (encolhe para trás; gesto da classe) e disparo
		await get_tree().create_timer(AnimAcao.antecipar(a_atac, atac, corpo)).timeout
		AnimAcao.disparar(a_atac, corpo)
		if completo and String(atac.raridade) in Dados.LENDARIAS and not g.get("lendario", false):
			_veu_lendario()  # lendária escurece um pouco o cenário ao atacar
		if corpo:
			# corre até o alvo (para no meio do caminho do alvo), golpeia e depois volta
			var perto := a_atac.position + (c_alvo - _centro(atac)) * 0.78
			_poeira(_pe(atac))
			var tw := create_tween()
			tw.tween_property(a_atac, "position", perto, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await tw.finished
			AnimAcao.bater(a_atac)
		else:
			var tw2 := create_tween()
			tw2.tween_property(a_atac, "position", volta + (c_alvo - _centro(atac)).normalized() * 36.0, 0.12)
			await tw2.finished
			if completo:
				await get_tree().create_timer(EfeitosBatalha.projetil(camada_fx, _centro(atac), c_alvo, el, 1.3 if int(g.get("poder", 0)) >= 80 else 1.0)).timeout
	elif seguinte and completo:
		await get_tree().create_timer(EfeitosBatalha.projetil(camada_fx, _centro(atac) if atac else c_alvo, c_alvo, el, 0.6) * 0.6).timeout
	# impacto grande e brilhante: anel de energia girando, faíscas, maior que as criaturas
	no_impacto = true
	var el_combo := String(g.get("_combo_el", ""))
	if el_combo != "" and completo:
		# combo: o impacto mistura as duas cores (o elemento do aliado entra junto)
		EfeitosBatalha.impacto(camada_fx, c_alvo, el_combo, 1.3, _centro(atac) if atac else Vector2.ZERO)
		EfeitosBatalha.luz(camada_fx, "anel", c_alvo, Color(Tema.cor_elemento(el_combo).lightened(0.3), 0.9), 80, 460, 0.55, true, 4.0)
	var forte: bool = float(ev.mult) > 1.0
	var fraco: bool = float(ev.mult) < 1.0
	if completo:
		EfeitosBatalha.impacto(camada_fx, c_alvo, el, (1.4 if forte else (0.8 if fraco else 1.1)) * (0.7 if seguinte else 1.0), _centro(atac) if atac else Vector2.ZERO)
		EfeitosBatalha.luz(camada_fx, "anel", c_alvo, Color(Tema.cor_elemento(el).lightened(0.3), 0.9), 60, 360, 0.45, true, 3.0)
	else:
		Som.golpe(el)
	if g.get("_critico", false):
		Som.efeito("critico")
	a_alvo.modulate = Color(3, 3, 3)
	if completo and el != "":  # J3: a luz do elemento acende o chão sob o alvo
		EfeitosBatalha.luz(camada_chao, "brilho", _pe(alvo), Color(Tema.cor_elemento(el), 0.55), 90, 300, 0.5, true, 0.0, 0.35)
	AnimAcao.levar_dano(a_alvo, g.get("_critico", false), forte)
	await get_tree().create_timer(0.18 if g.get("_critico", false) else 0.08).timeout  # crítico congela 0,1 s
	_piscar(a_alvo, Tema.cor_elemento(el))
	_tremer(clampf(4.0 + float(ev.valor) / maxf(1.0, float(ev.max)) * 30.0, 4.0, 16.0))
	var cor_n := Color("#ffd23d") if forte else (Color("#a0a0b4") if fraco else Color.WHITE)
	if g.get("_critico", false):
		cor_n = Color("#ff6b5a")
	_numero(alvo, ev.valor, cor_n, 44 if forte else (24 if fraco else 32))
	if forte or fraco:
		_rotulo(alvo, "Super efetivo!" if forte else "Pouco efetivo…", Tema.OURO if forte else Color("#a0a0b4"))
	_atualizar_hp(alvo, ev.hp, ev.max)
	no_impacto = false
	if ev.hp <= 0:
		_desmaiar(alvo)
		if tocando and batalha.estado == Batalha.Estado.VITORIA and _fila.filter(func(e): return e.tipo == "dano").is_empty():
			await _golpe_final(alvo)
	if a_atac and not seguinte:
		await get_tree().create_timer(0.12).timeout
		var tw3 := create_tween()
		_camera_volta()
		AnimAcao.voltar(a_atac)
		tw3.tween_property(a_atac, "position", volta, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_poeira(_pe(alvo) + Vector2(0, -4))
		await tw3.finished
		_poeira(_pe(atac))
	var n := int(g.get("_n", 1))
	await get_tree().create_timer(0.18 if n > 1 and int(g.get("_i", 0)) < n - 1 else 0.4).timeout


## Faixa "COMBO!" com o nome e as duas cores, antes do golpe combinado.
func _animar_combo(ev: Dictionary) -> void:
	Som.efeito("bonus")
	var c1 := Tema.cor_elemento(String(ev.el1))
	var c2 := Tema.cor_elemento(String(ev.el2))
	var faixa := Control.new()
	faixa.size = Vector2(1280, 110)
	faixa.position = Vector2(0, 150)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.draw.connect(func():
		for i in 64:
			var t := i / 63.0
			var cor := c1.lerp(c2, t)
			cor.a = 0.75 * sin(t * PI)
			faixa.draw_rect(Rect2(Vector2(t * 1280.0, 18), Vector2(21, 74)), cor))
	camada_ui.add_child(faixa)
	var titulo := Tema.label(String(ev.get("titulo", "COMBO!")) + "  " + String(ev.nome), 40, Color.WHITE, true)
	titulo.add_theme_constant_override("outline_size", 10)
	titulo.add_theme_color_override("font_outline_color", c1.darkened(0.6))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.size = Vector2(1280, 60)
	titulo.position = Vector2(0, 25)
	faixa.add_child(titulo)
	faixa.pivot_offset = Vector2(640, 55)
	faixa.scale = Vector2(1.0, 0.1)
	var tw := create_tween()
	tw.tween_property(faixa, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func(): combo_na_tela = true)
	tw.tween_interval(0.6)
	tw.tween_property(faixa, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		combo_na_tela = false
		faixa.queue_free())
	if Config.efeitos_completos() and ev.alvo and _arte.has(ev.alvo):
		EfeitosBatalha.luz(camada_fx, "brilho", _centro(ev.alvo), Color(c1, 0.6), 120, 420, 0.6, true)
		EfeitosBatalha.luz(camada_fx, "brilho", _centro(ev.alvo), Color(c2, 0.6), 80, 360, 0.6, true)
	await get_tree().create_timer(0.55).timeout


## Golpe em dupla: os dois brilham, uma linha de energia os liga e a faixa mostra o nome.
func _animar_dupla(ev: Dictionary) -> void:
	var quem: Array = ev.quem
	var a: Mistico = quem[0]
	var b: Mistico = quem[1]
	if Config.efeitos_completos() and _arte.has(a) and _arte.has(b):
		for m in quem:
			EfeitosBatalha.aura(camada_fx, _pe(m), _centro(m), String(m.elementos[0]), 0.7)
		var ca := _centro(a)
		var cb := _centro(b)
		var c1 := Tema.cor_elemento(String(a.elementos[0]))
		var c2 := Tema.cor_elemento(String(b.elementos[0]))
		var _f := func(c: Control, t: float):
			var col := c1.lerp(c2, t)
			col.a = 1.0 - t
			c.draw_line(ca, cb, col, 10.0 * (1.0 - t * 0.5))
			c.draw_line(ca, cb, Color(1, 1, 1, (1.0 - t) * 0.8), 3.0)
		EfeitosBatalha.desenho(camada_fx, _f, 0.8)
	await _animar_combo({"titulo": "EM DUPLA!", "nome": ev.nome, "el1": String(a.elementos[0]), "el2": String(b.elementos[0]), "alvo": null})


## Convergência: os 3 brilham, linhas de energia os ligam, a arena escurece e o golpe de equipe
## cai sobre o outro lado com uma forma por tipo (triplo, par, trio) e uma camada por elemento.
func _animar_convergencia(ev: Dictionary) -> void:
	Som.efeito("supremo")
	var conv: Dictionary = ev.conv
	var quem: Array = ev.quem
	var completo := Config.efeitos_completos()
	var cor_dom := Tema.cor_elemento(String(conv.dominante))
	# alvos pela vida mostrada na tela (a lógica já aplicou o dano que esta animação vai mostrar)
	var deles: Array = (time_jogador if ev.ini else time_inimigo).filter(func(m): return int(_hp_vis.get(m, [m.hp])[0]) > 0)
	var centros: Array = quem.map(func(m): return _centro(m))
	var meio := Vector2.ZERO
	for c in centros:
		meio += c
	meio /= maxf(1.0, centros.size())
	var alvo_c := Vector2.ZERO
	for m in deles:
		alvo_c += _centro(m)
	alvo_c /= maxf(1.0, deles.size())
	# 1) escurece a arena e mostra o nome
	var veu := ColorRect.new()
	veu.size = Vector2(1280, 720)
	veu.color = Color(0.02, 0.0, 0.06, 0.0)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_chao.add_child(veu)
	create_tween().tween_property(veu, "color:a", 0.62, 0.3)
	var cores_camadas: Array = conv.camadas.map(func(e): return Tema.cor_elemento(String(e)))
	var faixa := Control.new()
	faixa.size = Vector2(1280, 120)
	faixa.position = Vector2(0, 120)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.draw.connect(func():
		for i in 80:
			var t := i / 79.0
			var k := t * (cores_camadas.size() - 1)
			var c0: Color = cores_camadas[int(floor(k))]
			var c1: Color = cores_camadas[mini(int(floor(k)) + 1, cores_camadas.size() - 1)]
			var cor := c0.lerp(c1, k - floor(k))
			cor.a = 0.8 * sin(t * PI)
			faixa.draw_rect(Rect2(Vector2(t * 1280.0, 14), Vector2(17, 92)), cor))
	camada_ui.add_child(faixa)
	var t1 := Tema.label("CONVERGÊNCIA", 22, Tema.OURO, true)
	t1.add_theme_constant_override("outline_size", 6)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.size = Vector2(1280, 30)
	t1.position = Vector2(0, 16)
	faixa.add_child(t1)
	var t2 := Tema.label(String(conv.nome), 44, Color.WHITE, true)
	t2.add_theme_constant_override("outline_size", 10)
	t2.add_theme_color_override("font_outline_color", cor_dom.darkened(0.65))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.size = Vector2(1280, 60)
	t2.position = Vector2(0, 42)
	faixa.add_child(t2)
	faixa.pivot_offset = Vector2(640, 60)
	faixa.scale = Vector2(1.0, 0.05)
	create_tween().tween_property(faixa, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	# 2) os 3 brilham e linhas de energia ligam os três
	for i in quem.size():
		var m: Mistico = quem[i]
		var a: ArteCriatura = _arte[m]
		var cm := Tema.cor_elemento(String(m.elementos[0]))
		create_tween().tween_property(a, "modulate", Color(1.5 + cm.r, 1.5 + cm.g, 1.5 + cm.b), 0.3)
		if completo:
			EfeitosBatalha.aura(camada_fx, _pe(m), centros[i], String(m.elementos[0]), 1.1)
	var linhas := Control.new()
	linhas.size = Vector2(1280, 720)
	linhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inicio := _t
	linhas.draw.connect(func():
		var f := clampf((_t - inicio) / 0.5, 0.0, 1.0)
		for i in centros.size():
			var a0: Vector2 = centros[i]
			var a1: Vector2 = centros[(i + 1) % centros.size()]
			var cor: Color = Tema.cor_elemento(String(quem[i].elementos[0]))
			linhas.draw_line(a0, a0.lerp(a1, f), Color(cor, 0.35), 14.0, true)
			linhas.draw_line(a0, a0.lerp(a1, f), Color(cor.lightened(0.6), 0.95), 4.0, true)
			linhas.draw_line(a0, a0.lerp(meio, f), Color(Color.WHITE, 0.7), 2.0, true))
	camada_fx.add_child(linhas)
	_camera(meio, 1.12, -0.03 if ev.ini else 0.03, 0.4)  # J3: a câmera entra na Convergência
	var tw_l := create_tween().set_loops(40)
	tw_l.tween_callback(linhas.queue_redraw).set_delay(0.03)
	await get_tree().create_timer(0.75 if completo else 0.35).timeout
	# 3) a energia se junta no meio dos três
	if completo:
		EfeitosBatalha.luz(camada_fx, "brilho", meio, Color(cor_dom.lightened(0.4), 0.9), 40, 260, 0.45, true)
		EfeitosBatalha.luz(camada_fx, "anel", meio, Color(Color.WHITE, 0.8), 300, 30, 0.4, true, 4.0)
		await get_tree().create_timer(0.4).timeout
	tw_l.kill()
	linhas.queue_free()
	for m in quem:
		create_tween().tween_property(_arte[m], "modulate", Color.WHITE, 0.4)
	# 4) a forma do golpe: assinatura (animação própria) ou pelo tipo da combinação
	if completo and Assinaturas.eh_assinatura(String(conv.nome)):
		var ctx := {"de": meio, "alvo": alvo_c, "alvos": deles.map(func(m): return _centro(m)),
			"pes": deles.map(func(m): return _pe(m)), "dir": -1.0 if ev.ini else 1.0}
		var dur_a := Assinaturas.tocar(String(conv.nome), camada_fx, ctx)
		await get_tree().create_timer(dur_a * 0.78).timeout
		conv_no_pico = true  # o desenho da assinatura no auge, antes do clarão
		await get_tree().create_timer(dur_a * 0.22).timeout
	elif completo:
		match String(conv.forma):
			"triplo":  # um só golpe gigante no centro do time inimigo
				EfeitosBatalha.luz(camada_fx, "brilho", alvo_c, Color(cor_dom, 0.95), 60, 900, 0.7, true)
				EfeitosBatalha.luz(camada_fx, "anel", alvo_c, Color(cor_dom.lightened(0.5), 1.0), 80, 1000, 0.7, true, 5.0)
				EfeitosBatalha.impacto(camada_fx, alvo_c, String(conv.dominante), 2.6, meio)
			"par":  # ondas que varrem o outro lado, da frente para trás
				for k in 3:
					var px := alvo_c + Vector2((k - 1) * 150.0 * (-1.0 if ev.ini else 1.0), 0)
					EfeitosBatalha.impacto(camada_fx, px, String(conv.camadas[k % conv.camadas.size()]), 1.8, meio)
					EfeitosBatalha.luz(camada_fx, "anel", px, Color(Tema.cor_elemento(String(conv.camadas[k % conv.camadas.size()])), 0.9), 60, 520, 0.5, true, 3.0)
					await get_tree().create_timer(0.14).timeout
			_:  # trio: três raios, um de cada Místico, que se cruzam no alvo
				var dur := 0.0
				for i in quem.size():
					dur = maxf(dur, EfeitosBatalha.projetil(camada_fx, centros[i], alvo_c, String(quem[i].elementos[0]), 1.8))
				await get_tree().create_timer(dur).timeout
				EfeitosBatalha.impacto(camada_fx, alvo_c, String(conv.dominante), 2.2, meio)
		# camadas: cada inimigo explode com as cores dos elementos da combinação
		for i in deles.size():
			var el := String(conv.camadas[i % conv.camadas.size()])
			EfeitosBatalha.impacto(camada_fx, _centro(deles[i]), el, 1.3, alvo_c)
	conv_no_pico = true
	var flash := ColorRect.new()
	flash.size = Vector2(1280, 720)
	flash.color = Color(cor_dom.lightened(0.2), 0.5)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_fx.add_child(flash)
	var twf := create_tween()
	twf.tween_property(flash, "color:a", 0.0, 0.35)
	twf.tween_callback(flash.queue_free)
	_camera_volta()
	_tremer(18.0)
	await get_tree().create_timer(0.35).timeout
	conv_no_pico = false
	var twv := create_tween()
	twv.tween_property(veu, "color:a", 0.0, 0.4)
	twv.tween_callback(veu.queue_free)
	var twb := create_tween()
	twb.tween_interval(0.5)
	twb.tween_property(faixa, "modulate:a", 0.0, 0.3)
	twb.tween_callback(faixa.queue_free)


func _texto_rodada(n := -1) -> void:
	if n < 0:
		n = batalha.rodada
	var txt := "Rodada %d/%d" % [n, batalha.max_rodadas]
	if _clima_vis != "":
		txt += "  \u00b7  " + String(BatalhaEstrategica.clima_info(_clima_vis).nome)
	lbl_rodada.text = txt


## Mudança de clima: faixa com o nome e o efeito; o fundo e as partículas mudam.
func _animar_clima(id: String) -> void:
	_clima_vis = id
	_clima_part.clear()
	_texto_rodada()
	var tint := Color(0.42, 0.4, 0.52)
	match id:
		"calor": tint = Color(0.62, 0.38, 0.3)
		"chuva": tint = Color(0.3, 0.36, 0.5)
		"floresta_viva": tint = Color(0.34, 0.5, 0.36)
		"nevasca": tint = Color(0.5, 0.56, 0.66)
		"nevoa_toxica": tint = Color(0.36, 0.42, 0.3)
		"ventania": tint = Color(0.46, 0.5, 0.58)
		"tempestade_areia": tint = Color(0.6, 0.5, 0.36)
	create_tween().tween_property(fundo, "modulate", tint, 0.8)
	if id == "":
		return
	var c := BatalhaEstrategica.clima_info(id)
	var t := Tema.label("Clima: %s" % c.nome, 30, Color.WHITE, true)
	t.add_theme_constant_override("outline_size", 8)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(1280, 40)
	t.position = Vector2(0, 250)
	camada_ui.add_child(t)
	var t2 := Tema.label(String(c.texto), 17, Color("#ffe9a8"), true)
	t2.add_theme_constant_override("outline_size", 5)
	t2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.size = Vector2(1280, 26)
	t2.position = Vector2(0, 292)
	camada_ui.add_child(t2)
	for n in [t, t2]:
		var tw := create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(n, "modulate:a", 0.0, 0.4)
		tw.tween_callback(n.queue_free)
	await get_tree().create_timer(0.7).timeout


## Partículas do clima, desenhadas por cima das criaturas (chuva, neve, areia, névoa, folhas, brasas, vento).
func _atualizar_clima(dt: float) -> void:
	if camada_clima == null:
		return
	if _clima_vis == "":
		if not _clima_part.is_empty():
			_clima_part.clear()
			camada_clima.queue_redraw()
		return
	var alvo_qtd: int = {"chuva": 140, "nevasca": 120, "tempestade_areia": 160, "nevoa_toxica": 26, "floresta_viva": 40, "calor": 60, "ventania": 50}.get(_clima_vis, 60)
	if not Config.efeitos_completos():
		alvo_qtd = int(alvo_qtd / 3)
	while _clima_part.size() < alvo_qtd:
		_clima_part.append(_nova_particula(true))
	for i in _clima_part.size():
		var p: Array = _clima_part[i]
		p[0] += p[1] * dt
		p[3] += dt
		if p[0].y > 740 or p[0].y < -40 or p[0].x < -60 or p[0].x > 1340:
			_clima_part[i] = _nova_particula(false)
	camada_clima.queue_redraw()


func _nova_particula(qualquer_lugar: bool) -> Array:
	var pos := Vector2(randf_range(-40, 1320), randf_range(-30, 720) if qualquer_lugar else -20.0)
	var vel := Vector2.ZERO
	var tam := 1.0
	match _clima_vis:
		"chuva":
			vel = Vector2(-120, 900) * randf_range(0.8, 1.2)
		"nevasca":
			vel = Vector2(randf_range(-160, -60), randf_range(80, 160))
			tam = randf_range(1.5, 4.0)
		"tempestade_areia":
			pos = Vector2(1300 if not qualquer_lugar else randf_range(0, 1280), randf_range(60, 700))
			vel = Vector2(randf_range(-700, -400), randf_range(-30, 30))
			tam = randf_range(1.0, 2.5)
		"nevoa_toxica":
			pos = Vector2(randf_range(-100, 1280) if qualquer_lugar else -120.0, randf_range(250, 560))
			vel = Vector2(randf_range(15, 40), 0)
			tam = randf_range(80, 160)
		"floresta_viva":
			pos.y = randf_range(0, 720) if qualquer_lugar else -20.0
			vel = Vector2(randf_range(-40, 40), randf_range(40, 90))
			tam = randf_range(3, 6)
		"calor":
			pos = Vector2(randf_range(0, 1280), randf_range(200, 720) if qualquer_lugar else 740.0)
			vel = Vector2(randf_range(-20, 20), randf_range(-120, -50))
			tam = randf_range(1.5, 3.5)
		"ventania":
			pos = Vector2(-50 if not qualquer_lugar else randf_range(0, 1280), randf_range(80, 600))
			vel = Vector2(randf_range(700, 1100), randf_range(-20, 20))
			tam = randf_range(30, 90)
	return [pos, vel, tam, randf() * 6.0]


func _desenhar_clima() -> void:
	for p in _clima_part:
		var pos: Vector2 = p[0]
		match _clima_vis:
			"chuva":
				camada_clima.draw_line(pos, pos + Vector2(-5, 26), Color(0.7, 0.8, 1.0, 0.45), 1.5)
			"nevasca":
				camada_clima.draw_circle(pos, p[2], Color(1, 1, 1, 0.8))
			"tempestade_areia":
				camada_clima.draw_line(pos, pos + Vector2(14, 0), Color(0.9, 0.75, 0.5, 0.55), p[2])
			"nevoa_toxica":
				camada_clima.draw_circle(pos, p[2], Color(0.55, 0.75, 0.35, 0.07))
			"floresta_viva":
				var cor := Color(0.55, 0.95, 0.45, 0.8) if int(p[3] * 2) % 2 == 0 else Color(0.9, 1.0, 0.6, 0.8)
				camada_clima.draw_circle(pos + Vector2(sin(p[3] * 3.0) * 8.0, 0), p[2], cor)
			"calor":
				camada_clima.draw_circle(pos, p[2], Color(1.0, 0.6, 0.2, 0.75))
			"ventania":
				camada_clima.draw_line(pos, pos + Vector2(p[2], 0), Color(1, 1, 1, 0.3), 2.0)


func _pe(m: Mistico) -> Vector2:
	if eh_chefe(m):
		return PE_CHEFE
	return pos_casa(not batalha._eh_ini(m), batalha.casa[m])


func _poeira(p: Vector2) -> void:
	if not Config.efeitos_completos():
		return
	EfeitosBatalha.particulas(camada_fx, p, {"m": "fumaca", "qtd": 8, "vida": 0.6, "dir": Vector2.UP, "abertura": 70.0,
		"vel": [30, 90], "raio": 26.0, "escala": [0.25, 0.5], "cores": [Color(0.8, 0.75, 0.7, 0.0), Color(0.75, 0.7, 0.65, 0.5), Color(0.6, 0.55, 0.5, 0)]})


func _animar_cura(ev: Dictionary) -> void:
	var m: Mistico = ev.m
	if m == null or not _arte.has(m):
		return
	Som.efeito("cura")
	_numero(m, ev.valor, Color("#7dffa0"), 28, "+")
	_atualizar_hp(m, ev.hp, ev.max)
	if Config.efeitos_completos():
		EfeitosBatalha.luz(camada_fx, "brilho", _centro(m), Color("#5fe08a", 0.5), 100, 260, 0.6, true)
	await get_tree().create_timer(0.4).timeout


func _animar_carga(ev: Dictionary) -> void:
	var m: Mistico = ev.m
	if m == null or not _arte.has(m):
		return
	Som.efeito("buff", -2.0, 0.7)
	_rotulo(m, "Concentrando…", Tema.cor_elemento(String(ev.el)).lightened(0.4))
	if Config.efeitos_completos():
		EfeitosBatalha.aura(camada_fx, _pe(m), _centro(m), String(ev.el), 0.7)
	await get_tree().create_timer(0.75).timeout


func _desmaiar(m: Mistico) -> void:
	Som.voz_de(m, -2.0, 0.6 if m == raid_chefe else 0.78)
	Som.efeito("desmaio")
	var a: ArteCriatura = _arte[m]
	var cs := EfeitosBatalha.cores(String(m.elementos[0]))
	(a.material as ShaderMaterial).set_shader_parameter("cor_borda", cs[0])
	AnimAcao.desmaiar(a)  # J2: tomba de lado, perde a cor e afunda
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_method(func(v): (a.material as ShaderMaterial).set_shader_parameter("progresso", v), 0.0, 1.0, 0.7)
	tw.tween_callback(func(): a.visible = false)
	if Config.efeitos_completos():
		EfeitosBatalha.poeira_dissolucao(camada_fx, Rect2(_centro(m) - Vector2(60, 60), Vector2(120, 140)), cs[1])


## O golpe que decide o duelo: câmera colada no alvo e um instante de câmera lenta.
func _golpe_final(alvo: Mistico) -> void:
	if not Config.efeitos_completos() or not Config.animacoes_completas():
		return
	_camera(_centro(alvo), 1.26, 0.02, 0.18)
	_rotulo(alvo, "GOLPE FINAL!", Tema.OURO)
	Engine.time_scale = 0.3
	await get_tree().create_timer(0.5, true, false, true).timeout
	Engine.time_scale = _velocidade


func _piscar(a: ArteCriatura, cor: Color) -> void:
	a.modulate = Color(1.4 + cor.r, 1.4 + cor.g, 1.4 + cor.b)
	create_tween().tween_property(a, "modulate", Color.WHITE, 0.3)


func _numero(m: Mistico, valor: int, cor: Color, tam: int, prefixo := "") -> void:
	var n := Tema.label(prefixo + str(valor), tam, cor, true)
	n.add_theme_constant_override("outline_size", 6)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	n.position = _centro(m) + Vector2(-20, -70)
	camada_marcas.add_child(n)
	var tw := create_tween().set_parallel()
	n.scale = Vector2(0.5, 0.5)
	tw.tween_property(n, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_property(n, "position:y", n.position.y - 50, 0.8)
	tw.tween_property(n, "modulate:a", 0.0, 0.35).set_delay(0.5)
	tw.chain().tween_callback(n.queue_free)


func _rotulo(m: Mistico, txt: String, cor: Color) -> void:
	var t := Tema.label(txt, 20, cor, true)
	t.add_theme_constant_override("outline_size", 6)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(240, 30)
	t.position = _centro(m) + Vector2(-120, -120)
	camada_marcas.add_child(t)
	var tw := create_tween()
	tw.tween_property(t, "position:y", t.position.y - 20, 0.7)
	tw.parallel().tween_property(t, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.tween_callback(t.queue_free)


func _tremer(forca: float) -> void:
	if not Config.efeitos_completos():
		return
	var tw := create_tween()
	for i in 6:
		var f := forca * (1.0 - i / 6.0)
		tw.tween_property(self, "position", Vector2(randf_range(-f, f), randf_range(-f, f)), 0.03)
	tw.tween_property(self, "position", Vector2.ZERO, 0.03)


func _atualizar_hp(m: Mistico, hp: int, mx: int) -> void:
	_hp_vis[m] = [hp, mx]
	if _barra.has(m):
		(_barra[m] as Control).queue_redraw()


# ================================================================ painel e barra de ordem

func _montar_ordem() -> void:
	for c in faixa_ordem.get_children():
		c.queue_free()
	for m in batalha.ordem_rodada:
		var cx := PanelContainer.new()
		cx.custom_minimum_size = Vector2(40, 40)
		cx.add_theme_stylebox_override("panel", Tema.caixa(Color(0.05, 0.04, 0.1, 0.9), 20, VERMELHO if batalha._eh_ini(m) else (Tema.OURO if batalha.eh_reforco(m) else AZUL), 2, 0))
		var mini_arte := ArteCriatura.new()
		mini_arte.de_mistico(m)
		mini_arte.custom_minimum_size = Vector2(40, 40)
		mini_arte.animar = false
		mini_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cx.add_child(mini_arte)
		cx.tooltip_text = "%s%s · vel %d%s" % [m.nome, m.marcas(), batalha.vel_efetiva(m), (" · de %s" % batalha.info_de(m).get("nome", "")) if batalha.eh_reforco(m) else ""]
		cx.set_meta("m", m)
		faixa_ordem.add_child(cx)


func _destacar_ordem(atual: Mistico) -> void:
	for c in faixa_ordem.get_children():
		var m: Mistico = c.get_meta("m")
		c.modulate = Color(1, 1, 1, 0.35) if m.caido() else Color.WHITE
		c.scale = Vector2(1.18, 1.18) if m == atual else Vector2.ONE
		c.pivot_offset = Vector2(20, 20)
	for m in _barra:
		(_barra[m] as Control).queue_redraw()


## A dica da vez no primeiro duelo: golpe eficaz, carta e casa. Some no Auto e quando não é a sua vez.
func _atualizar_dica_licao() -> void:
	if not licao:
		return
	if _dica_licao == null:
		_dica_licao = PanelContainer.new()
		_dica_licao.position = Vector2(300, 412)
		_dica_licao.custom_minimum_size = Vector2(680, 0)
		_dica_licao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dica_licao.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.FUNDO, 0.94), 12, Tema.OURO, 2, 12))
		var l := Tema.label("", 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(650, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_dica_licao.add_child(l)
		camada_ui.add_child(_dica_licao)
	const DICAS := [
		"1 de 3  ·  Toque num golpe e depois no inimigo. ▲ eficaz causa mais dano, ▼ fraco causa menos.",
		"2 de 3  ·  Abra Carta: se a mana der, use uma. Ela não gasta a vez da criatura.",
		"3 de 3  ·  Quem está na frente protege quem está atrás. Mover troca de casa, mas gasta a vez."]
	const DICAS_RAID := [
		"1 de 3  ·  O chefe é um só e aguenta muito: bata com todos. ▲ eficaz causa mais dano, ▼ fraco causa menos.",
		"2 de 3  ·  Ele ergue um escudo no começo, em 60% e em 30% da vida. O escudo precisa cair antes da vida.",
		"3 de 3  ·  Agora vem o golpe especial. Quando o aviso abrir, deslize para o lado da seta quando o anel fechar. Desvio perfeito fere o chefe e dá 1 de mana."]
	var dicas: Array = DICAS_RAID if raid_chefe else DICAS
	var i := batalha.rodada - 1
	_dica_licao.visible = not automatico and not tocando and batalha.pode_agir() and i >= 0 and i < dicas.size() and not (painel_carta and is_instance_valid(painel_carta))
	if _dica_licao.visible:
		(_dica_licao.get_child(0) as Label).text = dicas[i]


func _limpar_painel() -> void:
	painel_plano = null
	for c in painel_v.get_children():
		c.visible = false  # sai da conta da altura já, e não só no próximo quadro
		c.queue_free()
	painel.set_deferred("size", Vector2(1000, 144))  # encolhe; cresce sozinho se o conteúdo pedir
	for r in _rotulos_alvo:
		if is_instance_valid(r):
			r.queue_free()
	_rotulos_alvo.clear()


## Ataques automáticos ligados: o painel mostra o plano de cada criatura e dá para trocar a qualquer hora, até no
## meio de uma animação (por isso os botões ficam de pé e só se atualizam).
func _painel_automatico() -> void:
	dica_lbl.text = ""
	if not is_instance_valid(painel_plano):
		_limpar_painel()
		painel_v.add_child(Tema.label("Elas atacam sozinhas. Toque numa para trocar o golpe; o botão Auto devolve o controle a você.", 15, Tema.TEXTO_SUAVE))
		painel_plano = PainelPlano.criar(batalha, batalha.proprios(), 84)
		painel_v.add_child(painel_plano)
	painel_plano.atualizar()


func _atualizar_painel() -> void:
	if _formacao or batalha == null:
		return
	if automatico and not batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA]:
		_painel_automatico()
		return
	_limpar_painel()
	_atualizar_mana()
	if btn_carta:
		btn_carta.text = "Carta\n%d/%d" % [batalha.mana, batalha.mana_max] if batalha.carta_atual != "" else "Sem\ncarta"
		btn_carta.add_theme_color_override("font_color", Tema.OURO if batalha.pode_usar_carta() else Color(0.7, 0.7, 0.8))
	if tocando or not batalha.pode_agir():
		dica_lbl.text = ""
		painel_v.add_child(Tema.label("…" if not batalha.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA] else "", 16, Tema.TEXTO_SUAVE))
		return
	var a := batalha.atual
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	painel_v.add_child(topo)
	topo.add_child(Tema.label("Vez de %s%s" % [a.nome_exibido(), a.marcas()], 20, Tema.OURO, true))
	topo.add_child(Tema.label("%s · %s · HP %d/%d · vel %d" % [_els(a), ["frente", "meio", "trás"][batalha.casa[a].x], a.hp, a.hp_max, batalha.vel_efetiva(a)], 15, Tema.TEXTO_SUAVE))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	painel_v.add_child(h)
	# dupla (a de maior poder) e Convergência dividem a linha com os golpes: os botões encolhem
	var duplas_a := batalha.duplas_de(a)
	duplas_a.sort_custom(func(x, y): return int(Dados.golpes[x.golpe].poder) > int(Dados.golpes[y.golpe].poder))
	var extras := (1 if not duplas_a.is_empty() else 0) + (1 if batalha.pode_convergir(false) else 0)
	var larg_golpe: int = [330, 250, 200][extras]
	if a.golpes.size() > 2:
		larg_golpe = int((960.0 - (170.0 if extras < 2 else 130.0) - 210.0 * extras) / a.golpes.size()) - 10
	for i in a.golpes.size():
		var gid: String = a.golpes[i]
		var g: Dictionary = Dados.golpes[gid]
		var improviso := batalha.sem_golpe_usavel(a)
		var pronto := batalha.golpe_usavel(a, gid) or improviso
		var carregado: bool = a.buffs.has("carga")
		var gid_sai: String = String(a.buffs.carga.golpe) if carregado else gid
		var sug := alvo_sugerido(gid_sai)
		var b := BotaoGolpe.criar(Dados.golpes[gid_sai] if carregado else g, batalha.previsao(a, sug, gid_sai, _extra_combo(sug, gid_sai)) if sug else {}, i + 1, _apertar_golpe.bind(i))
		if carregado:
			b.titulo = "Soltar %s!" % Dados.golpes[gid_sai].nome
		elif improviso:
			b.nota = "sem golpe livre: sai uma Investida"
		elif not pronto:
			var falta := batalha.recarga_restante(a, gid)
			b.motivo = ("recarga: %d turno%s" % [falta, "s" if falta > 1 else ""]) if falta > 0 else "com medo: não concentra"
		elif sug == null:
			b.motivo = "ninguém ao alcance"
		if sug:
			b.alvo_nome = sug.nome
			b.tooltip_text += "\nPrevisão contra %s, o melhor alvo dele agora." % sug.nome_exibido()
		b.custom_minimum_size = Vector2(larg_golpe, 84)
		b.estilo(i == _golpe_escolhido)
		b.disabled = not pronto and not carregado
		h.add_child(b)
	for d in duplas_a.slice(0, 1):  # golpe em dupla (H4): gasta a ação dos dois e metade do medidor
		var gd: Dictionary = Dados.golpes[d.golpe]
		var bd := Tema.botao("Dupla: %s\ncom %s · medidor %d" % [d.nome, d.parceiro.nome_exibido(), BatalhaEstrategica.CUSTO_DUPLA],
			func(): _agir(func(): batalha.jogador_dupla(String(d.golpe), d.parceiro)), true)
		bd.custom_minimum_size = Vector2(210 if extras < 2 else 200, 84)
		bd.add_theme_font_size_override("font_size", 14)
		bd.tooltip_text = "%s (poder %d)\n%s\nUsa a ação dos dois nesta rodada." % [gd.nome, int(gd.poder), gd.get("texto", "")]
		var cd := Tema.cor_elemento(String(gd.elemento) if gd.elemento != "neutro" else "vento")
		bd.add_theme_stylebox_override("normal", Tema.caixa(cd.darkened(0.5), 12, Tema.OURO, 2))
		bd.disabled = not batalha.pode_dupla(false)
		h.add_child(bd)
	if batalha.pode_convergir(false):
		var conv := batalha.convergencia_de(false)
		var bc := Tema.botao("CONVERGÊNCIA!\n%s" % conv.nome, func(): _agir(func(): batalha.jogador_convergencia()), true)
		bc.custom_minimum_size = Vector2(210 if extras < 2 else 200, 84)
		bc.add_theme_font_size_override("font_size", 15)
		bc.tooltip_text = String(conv.texto)
		bc.add_theme_stylebox_override("normal", Tema.caixa(Color("#7a4a00"), 12, Tema.OURO, 3))
		h.add_child(bc)
	var bm := Tema.botao("Mover\n(gasta a vez)", func():
		_modo_mover = true
		_golpe_escolhido = -1
		dica_lbl.text = "Clique numa casa do seu lado (troca com quem estiver lá) · botão direito cancela", _modo_mover)
	bm.custom_minimum_size = Vector2(160 if extras < 2 else 120, 84)
	bm.add_theme_font_size_override("font_size", 15)
	h.add_child(bm)
	if _golpe_escolhido >= 0:
		dica_lbl.text = "Escolha o alvo (dourado), ou aperte o golpe de novo para atacar o sugerido"
		_mostrar_efetividade()
	elif not _modo_mover:
		dica_lbl.text = "Escolha um golpe de %s · toque numa criatura para ver a ficha" % a.nome_exibido()


## Sobre cada inimigo: dano estimado e efetividade do golpe escolhido (ou "fora de alcance").
func _mostrar_efetividade() -> void:
	var a := batalha.atual
	var gid := _gid_escolhido()
	var alvos := batalha.alvos_validos(a, gid)
	for m in batalha.vivos(time_inimigo):
		var txt := "fora de alcance"
		var cor := Color(0.7, 0.7, 0.8)
		if m in alvos:
			var cb := batalha.combo_possivel(a, m, gid)
			var p := batalha.previsao(a, m, gid, _extra_combo(m, gid))
			if p.apoio:
				txt = "alvo do efeito"
			elif String(p.motivo) != "":
				txt = String(p.motivo)
			else:
				txt = "%d a %d%s%s" % [p.min, p.max, " ▲" if p.mult > 1.0 else (" ▼" if p.mult < 1.0 else ""), ("\nCOMBO " + String(cb.nome)) if not cb.is_empty() else ""]
				if p.nocaute == "certo":
					txt = "NOCAUTE!\n" + txt
				cor = Color("#ff8a6a") if p.nocaute == "certo" else (Tema.OURO if p.mult > 1.0 else (Color("#a0a0b4") if p.mult < 1.0 else Color.WHITE))
		var l := Tema.label(txt, 16, cor, true)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var linhas := txt.count("\n") + 1
		l.size = Vector2(200, 24 * linhas)
		l.add_theme_constant_override("line_spacing", -2)
		l.position = _centro(m) + Vector2(-100, -TAM * _escala(m) * 0.62 - 6 - 23 * linhas)
		if eh_chefe(m):  # o chefe é tão alto que o texto subiria para cima do nome: fica logo abaixo da barra dele
			l.position.y = maxf(l.position.y, 172.0)
		l.z_index = 2
		camada_ui.add_child(l)
		_rotulos_alvo.append(l)


func _els(m: Mistico) -> String:
	var r: Array = []
	for e in m.elementos:
		r.append(Dados.nome_elemento(e))
	return "/".join(r)


func _adicionar_log(texto: String, tipo: String) -> void:
	if texto.begins_with("—"):
		return
	var cor: String = {"info": "#efeaff", "bom": "#7dffa0", "ruim": "#ff9d8f", "sistema": "#f2c14e"}.get(tipo, "#efeaff")
	_log.append("[color=%s]%s[/color]" % [cor, texto])
	if _log.size() > 6:
		_log.pop_front()
	log_lbl.text = "\n".join(_log)


func _mostrar_fim() -> void:
	_limpar_painel()
	dica_lbl.text = ""
	var venceu := batalha.estado == Batalha.Estado.VITORIA
	Som.entrar(self, "")
	Som.jingle("vitoria" if venceu else "derrota")
	if venceu:  # J2: pulos de comemoração
		var k := 0
		for m in batalha.vivos(batalha.time):
			if _arte.has(m):
				AnimAcao.vitoria(_arte[m], k * 0.12)
				k += 1
	var t := Tema.label("VITÓRIA!" if venceu else "DERROTA", 64, Tema.OURO if venceu else VERMELHO, true)
	t.add_theme_constant_override("outline_size", 12)
	t.add_theme_color_override("font_outline_color", Color("#2a0f00"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(1280, 90)
	t.position = Vector2(0, 122)
	var faixa := ColorRect.new()
	faixa.color = Color(0.03, 0.02, 0.08, 0.7)
	faixa.size = Vector2(1280, 100)
	faixa.position = Vector2(0, 117)
	camada_ui.add_child(faixa)
	camada_ui.add_child(t)
	t.pivot_offset = Vector2(640, 45)
	t.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(t, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	for b in [btn_vel, btn_auto, btn_carta]:
		b.visible = false
	log_lbl.visible = false
	_mostrar_resumo(venceu)
	var rec: Dictionary = modo.get("recompensas", {})
	if batalha is BatalhaRaid:
		var br: BatalhaRaid = batalha
		var t2 := "Desvios perfeitos: %d · Rodadas: %d/%d" % [br.desvios_perfeitos, br.rodada, br.max_rodadas]
		painel_v.add_child(Tema.label(("Raid vencida! " if venceu else "A fenda se fechou. ") + t2, 17, Tema.OURO if venceu else Tema.TEXTO_SUAVE))
		var bc := Tema.botao("Continuar", func(): terminou.emit(batalha), true)
		bc.custom_minimum_size = Vector2(220, 50)
		painel_v.add_child(bc)
		_subir_painel_do_fim.call_deferred()
		return
	if batalha is BatalhaFinal:
		var tf := "Ozne caiu de joelhos. O Grimorix olha para você…" if venceu else "Ozne fecha o grimório: \"Volte quando estiver pronto.\" Nada foi perdido."
		var lf := Tema.label(tf, 17, Tema.OURO if venceu else Tema.TEXTO_SUAVE)
		if rival.is_empty():
			painel_v.add_child(lf)
		else:
			_reacao_do_rival(venceu, lf)
		var bf := Tema.botao("Continuar", func(): terminou.emit(batalha), true)
		bf.custom_minimum_size = Vector2(220, 50)
		painel_v.add_child(bf)
		_subir_painel_do_fim.call_deferred()
		return
	var aco := int(premio.get("aco", 0 if not premio.is_empty() else rec.get("aco_negro", 0)))
	var mao := aco > 0 and not usou_auto and nivel_rival != ""
	var txt := "Recompensas: %s%d XP para cada Místico" % ["%s de Aço Negro%s · " % [Rotina.milhar(roundi(aco * (1.25 if mao else 1.0))), " (+25% por vencer na mão)" if mao else ""] if aco > 0 else "", int(premio.get("xp", rec.get("xp_misticos", 0)))] if venceu else "Seu time já está curado."
	var lt := Tema.label(txt, 17, Tema.OURO if venceu else Tema.TEXTO_SUAVE)
	if rival.is_empty():
		painel_v.add_child(lt)
	else:
		_reacao_do_rival(venceu, lt)
	if not enigma.is_empty():
		lt.text = "Enigma resolvido!" if venceu else "Tente de novo quantas vezes quiser: a mesma jogada dá sempre o mesmo resultado."
	elif not venceu:
		_mostrar_licao()
	if jogador and nivel_rival != "" and enigma.is_empty() and not licao:
		EnigmaDuelo.anotar(jogador, usou_auto, venceu)
		var comp := EnigmaDuelo.comparar(jogador)
		if comp != "":
			var lc := Tema.label(comp, 15, Color("#9fd8ff"))
			lc.name = "AutoMao"
			painel_v.add_child(lc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	painel_v.add_child(hb)
	if not venceu and pode_revanche:
		for op in [["revanche", "Revanche"], ["time", "Trocar o time"]]:
			var br := Tema.botao(String(op[1]), func():
				pedido = String(op[0])
				terminou.emit(batalha), op[0] == "revanche")
			br.name = String(op[0])
			br.custom_minimum_size = Vector2(220, 50)
			hb.add_child(br)
	var b := Tema.botao("Continuar", func(): terminou.emit(batalha), venceu or not pode_revanche)
	b.custom_minimum_size = Vector2(220, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(b)
	_subir_painel_do_fim.call_deferred()


## "Por que perdi": até 2 frases tiradas desta luta.
func _mostrar_licao() -> void:
	var cx := PanelContainer.new()
	cx.name = "Licao"
	cx.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a1a34"), 10, Color("#ff9d8f", 0.7), 1, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	cx.add_child(v)
	v.add_child(Tema.label("Por que perdi", 16, Color("#ffb4a6"), true))
	for f in LicaoDuelo.frases(batalha, resumo):
		var l := Tema.label("• " + String(f), 15)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(940, 0)
		v.add_child(l)
	painel_v.add_child(cx)


## A fala do rival deixa o painel do fim mais alto: ele sobe para o "Continuar" não passar da borda de baixo.
func _subir_painel_do_fim() -> void:
	painel.reset_size()
	painel.size.x = 1000
	painel.position.y = minf(PAINEL_Y, 708.0 - painel.size.y)


## Resumo da luta do lado que ficou vazio: à direita na vitória, à esquerda na derrota.
func _mostrar_resumo(venceu: bool) -> void:
	if barra_chefe:
		barra_chefe.visible = false
	if barra_objetivo:
		barra_objetivo.visible = false
	if resumo.por.is_empty():
		return
	var px := PanelContainer.new()
	px.name = "Resumo"
	px.add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.05, 0.15, 0.93), 16, Tema.OURO if venceu else Color("#6a58b0"), 2, 12))
	px.add_child(PainelResumo.criar(resumo, batalha.time, "%d rodada%s" % [batalha.rodada, "" if batalha.rodada == 1 else "s"], 390.0 if raid_chefe else 460.0))
	px.position = Vector2((834 if raid_chefe else 760) if venceu else 28, 224)  # na raid o time vai até o meio da tela
	camada_ui.add_child(px)
	px.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(px, "modulate:a", 1.0, 0.3).set_delay(0.35)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Lendária atacando: o cenário escurece um pouco (rápido, sem esperar).
func _veu_lendario() -> void:
	var veu := ColorRect.new()
	veu.color = Color(0.01, 0.0, 0.04, 0.0)
	veu.size = Vector2(1280, 720)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_fx.add_child(veu)
	camada_fx.move_child(veu, 0)
	var tv := create_tween()
	tv.tween_property(veu, "color:a", 0.35, 0.15)
	tv.tween_interval(0.5)
	tv.tween_property(veu, "color:a", 0.0, 0.3)
	tv.tween_callback(veu.queue_free)


# ================================================================ J3: câmera e paralaxe

## Câmera de cinema: aproxima (zoom), gira de leve e puxa o foco para o meio, sem nunca mostrar a
## borda do palco. Desligada com animações reduzidas ou efeitos simples.
func _camera(foco: Vector2, zoom: float, giro := 0.0, dur := 0.35) -> void:
	if palco == null or not Config.animacoes_completas() or not Config.efeitos_completos():
		return
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	var c := Vector2(640, 360)
	var pos := -(foco - c) * zoom * 0.5
	var folga := Vector2(maxf(0.0, (zoom - 1.0) * 640.0 - absf(giro) * 400.0), maxf(0.0, (zoom - 1.0) * 360.0 - absf(giro) * 660.0))
	pos = pos.clamp(-folga, folga)
	_cam_tw = create_tween().set_parallel()
	_cam_tw.tween_property(palco, "scale", Vector2(zoom, zoom), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tw.tween_property(palco, "position", pos, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tw.tween_property(palco, "rotation", giro, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _camera_volta(dur := 0.4) -> void:
	if palco == null:
		return
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	if palco.scale == Vector2.ONE and palco.position == Vector2.ZERO and palco.rotation == 0.0:
		return
	_cam_tw = create_tween().set_parallel()
	_cam_tw.tween_property(palco, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(palco, "position", Vector2.ZERO, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(palco, "rotation", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Paralaxe: o fundo anda menos que o palco (e respira devagar); a névoa da frente anda mais.
func _paralaxe() -> void:
	if fundo == null or palco == null:
		return
	if not Config.animacoes_completas():
		fundo.position = FUNDO_POS
		fundo.scale = Vector2.ONE
		camada_frente.position = FUNDO_POS
		return
	var z := palco.scale.x
	var deriva := Vector2(sin(_t * 0.11) * 8.0, sin(_t * 0.07) * 4.0)
	fundo.scale = Vector2.ONE * (1.0 - (z - 1.0) * 0.55)
	fundo.position = FUNDO_POS - palco.position * 0.45 / z + deriva
	camada_frente.position = FUNDO_POS + palco.position * 0.3 / z - deriva * 1.6


## Névoa escura na frente, em faixas, embaixo e nos cantos: dá profundidade quando a câmera anda.
func _desenhar_frente() -> void:
	var f := camada_frente
	for i in 7:
		var x := 120.0 + i * 200.0 + sin(_t * 0.2 + i) * 30.0
		f.draw_circle(Vector2(x, 790.0), 170.0, Color(0.02, 0.0, 0.06, 0.16))
	f.draw_circle(Vector2(0, 790), 260.0, Color(0.02, 0.0, 0.06, 0.18))
	f.draw_circle(Vector2(1400, 790), 260.0, Color(0.02, 0.0, 0.06, 0.18))

