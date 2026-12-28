class_name TelaBatalhaGinasio
extends Control
## Luta de ginásio em tempo real (regras em core/batalha_ginasio.gd).
## Tocar na arena (ou segurar) = golpe rápido. Botão grande = golpe carregado. Deslizar para um lado, as setas ou os
## botões ◀ ▶ = esquivar. O golpe carregado da guardiã não tem aviso nenhum na tela (pedido do dono, 24/12): ela para de bater,
## se encolhe e treme; é olhar e desviar quando ela salta.

signal terminou(b: BatalhaGinasio)
signal fechou

## A minha criatura fica grande, bem na frente; a guardiã, do outro lado da arena.
const COR_SEGUNDA := Color("#ffe9a0")  # a segunda carga guardada
const MEU := Vector2(280, 690)   # onde ficam os pés
const DELA := Vector2(850, 500)
const LADO_MEU := 500.0
const LADO_DELA := 340.0

var pe_meu := MEU
var pe_dela := DELA
var lado_meu := LADO_MEU
var lado_dela := LADO_DELA
var time: Array = []     # Mistico
var guardas: Array = []  # [{m, fator, guarda}]
var reino := "inicial"
var nome_torre := ""
var titulo := ""  # no lugar de "Torre X" (duelo na rua)
var ordem_rival := ""
var minha_ordem := ""
var semente := -1
var pausada := false  # prints e testes

var b: BatalhaGinasio
var _arena: ArenaGinasio
var _arte: ArteCriatura
var _arte_ini: ArteCriatura
var _fx: Control
var _hud: Control
var _btn_carga: Button
var _tiras: Array = []
var _segurando := false
var _toque_de := Vector2.INF
var _deslizou := false
var _auto := false
var _btn_auto: Button
var _t := 0.0
var _vis_hp := 1.0      # barras descem macio
var _vis_ini := 1.0
var _tremor := 0.0
var _som := -1
var _tw_preparo: Tween
var _tw_meu: Tween       # o meu golpe carregado no ar
var _tw_esquiva: Tween
var _passo := 0.0        # quanto a minha criatura saiu do lugar no desvio
var _puxa := 0.0         # ela acompanha o dedo antes do deslize completar
var _puxa_vis := 0.0
var _sair_pedido := false
var _tipos := {}  # ícone de cada elemento, guardado aqui: load() dentro do _draw vira quadrado branco


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	b = _criar_luta()
	for el in Dados.elementos:
		var ic := "res://arte/itens/tipo_%s.png" % el
		if ResourceLoader.exists(ic):
			_tipos[el] = load(ic)
	_montar_fundo()
	var chao := Control.new()
	chao.size = size
	chao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chao.draw.connect(func(): _desenhar_chao(chao))
	add_child(chao)
	_arte_ini = _nova_arte(pe_dela, lado_dela, false)
	_por_ajuda()
	_arte = _nova_arte(pe_meu, lado_meu, true)
	_fx = Control.new()
	_fx.size = size
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	_hud = Control.new()
	_hud.size = size
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_desenhar_hud)
	_montar_botoes()
	add_child(_hud)  # por cima dos botões: as barras de vida ficam nas tiras
	_por(_arte, b.eu().m)
	_por(_arte_ini, b.ini().m)
	AnimAcao.entrada(_arte_ini)
	AnimAcao.entrada(_arte, 0.15)
	Som.voz_de(b.ini().m)
	_aviso("Lute!", Tema.OURO, 54)


func _criar_luta() -> BatalhaGinasio:
	return BatalhaGinasio.new(time, guardas, semente)


func _montar_fundo() -> void:
	Som.entrar(self, "batalha_ginasio")
	_arena = ArenaGinasio.criar(self, reino, Ginasios.cor(ordem_rival))


## A torcida se anima (só a arena da torre tem torcida).
func _vibrar(s: float) -> void:
	if _arena:
		_arena.vibrar(s)


## A raid põe aqui as criaturas dos aprendizes, atrás da do mago.
func _por_ajuda() -> void:
	pass


func _nova_arte(pe: Vector2, lado: float, espelha: bool) -> ArteCriatura:
	var a := ArteCriatura.new()
	a.size = Vector2(lado, lado)
	a.position = pe - Vector2(lado / 2.0, lado)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if espelha:  # a arte olha para a esquerda; a minha encara a guardiã
		a.pivot_offset = Vector2(lado / 2.0, lado)
		a.scale = Vector2(-1, 1)
	add_child(a)
	return a


func _por(a: ArteCriatura, m: Mistico) -> void:
	a.de_mistico(m)
	AnimAcao.zerar(a)
	a.modulate.a = 1.0


# ================================================================ botões

func _montar_botoes() -> void:
	_btn_carga = Button.new()
	_btn_carga.position = Vector2(552, 536)
	_btn_carga.size = Vector2(176, 176)
	_btn_carga.focus_mode = Control.FOCUS_NONE
	_btn_carga.flat = true
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		_btn_carga.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_btn_carga.draw.connect(_desenhar_carga)
	_btn_carga.button_down.connect(func(): carregar())
	add_child(_btn_carga)
	for s in [-1, 1]:
		var e := PecasGinasio.botao(self, "◀" if s < 0 else "▶", Rect2(456 if s < 0 else 740, 612, 84, 84), func(): pass, false, 34)
		e.tooltip_text = "Esquivar (deslize na arena ou use as setas)"
		e.button_down.connect(esquivar.bind(s))
	PecasGinasio.botao(self, "Sair", Rect2(16, 84, 96, 40), pedir_saida, false, 16)
	_btn_auto = PecasGinasio.botao(self, "", Rect2(1090, 84, 174, 40), func():
		_auto = not _auto
		_rotulo_auto(), false, 15)
	_btn_auto.tooltip_text = "Os golpes rápidos saem sozinhos; esquivar e carregar continuam com você"
	_rotulo_auto()
	for i in time.size():
		var t := Button.new()
		t.position = Vector2(1172, 136 + i * 84)
		t.size = Vector2(92, 78)
		t.focus_mode = Control.FOCUS_NONE
		t.pressed.connect(trocar.bind(i))
		add_child(t)
		PecasGinasio.criatura(t, time[i], Rect2(18, 0, 58, 58))
		_tiras.append(t)
	_atualizar_tiras()


func _rotulo_auto() -> void:
	_btn_auto.text = "Rápido: sozinho" if _auto else "Rápido: tocando"


func _atualizar_tiras() -> void:
	for i in _tiras.size():
		var t: Button = _tiras[i]
		var l: BatalhaGinasio.Lutador = b.time[i]
		var aqui := i == b.atual
		t.disabled = l.caiu()
		t.tooltip_text = "" if l.caiu() else ("Está lutando: só sai se cair" if aqui else "Entra quando a de agora cair")
		t.modulate = Color(0.55, 0.55, 0.6) if l.caiu() else Color.WHITE
		for s in ["normal", "hover", "disabled"]:
			t.add_theme_stylebox_override(s, Tema.caixa(Color("#1d1430", 0.86), 12, Tema.OURO if aqui else (Color.WHITE if s == "hover" else Color("#57447c")), 3 if aqui else 2, 0))
		t.queue_redraw()


# ================================================================ entrada

## Deslize curto já vale: DESLIZE px para o lado, medidos do ponto em que o dedo mudou de sentido. Sem levantar o dedo dá para
## desviar de novo, e quem segura continua atacando. Enquanto o dedo anda, a criatura se inclina junto.
const DESLIZE := 34.0

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_puxa = 0.0
		_deslizou = false
		if ev.pressed:
			_toque_de = ev.position
			_segurando = true
			tocar()
		else:
			_segurando = false
			_toque_de = Vector2.INF
	elif ev is InputEventMouseMotion and _segurando and _toque_de != Vector2.INF:
		var dx: float = ev.position.x - _toque_de.x
		if _deslizou:  # espera o dedo parar ou voltar para contar outro deslize
			if signf(ev.relative.x) != signf(dx) or absf(ev.velocity.x) < 60.0:
				_deslizou = false
				_toque_de = ev.position
			return
		_puxa = clampf(dx / DESLIZE, -1.0, 1.0)
		if absf(dx) >= DESLIZE and absf(dx) > absf(ev.position.y - _toque_de.y) * 0.7:
			_deslizou = true
			_puxa = 0.0
			_toque_de = ev.position
			esquivar(-1 if dx < 0.0 else 1)


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not is_visible_in_tree():
		return
	var k: Key = ev.physical_keycode
	if ev.pressed and not ev.echo:
		match k:
			KEY_LEFT, KEY_A:
				esquivar(-1)
			KEY_RIGHT, KEY_D:
				esquivar(1)
			KEY_E, KEY_ENTER, KEY_UP, KEY_W:
				carregar()
			KEY_SPACE:
				_segurando = true
				tocar()
			KEY_ESCAPE:
				pedir_saida()
			_:
				if k >= KEY_1 and k <= KEY_6:
					trocar(k - KEY_1)
				else:
					return
		get_viewport().set_input_as_handled()
	elif not ev.pressed and k == KEY_SPACE:
		_segurando = false
		get_viewport().set_input_as_handled()


func tocar() -> void:
	b.tocar()


func carregar() -> void:
	if not b.carregar() and not b.pode_carregar() and b.estado == BatalhaGinasio.Estado.LUTANDO:
		Som.efeito("ui_erro", -8.0)


func esquivar(lado: int) -> void:
	b.esquivar(lado)


func trocar(i: int) -> void:
	b.trocar(i)


## A sua caiu: cartões com quem ainda está de pé, o PM e se ela leva vantagem sobre a guardiã.
var _escolha: Control

func _abrir_escolha() -> void:
	_fechar_escolha()
	_segurando = false
	var vivas := range(b.time.size()).filter(func(i): return not b.time[i].caiu())
	_escolha = Control.new()
	_escolha.size = size
	_escolha.modulate.a = 0.0
	add_child(_escolha)
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.01, 0.08, 0.6)
	veu.size = size
	_escolha.add_child(veu)
	var tit := Tema.label("Quem entra agora?", 38, Tema.OURO, true)
	tit.position = Vector2(0, 196)
	tit.size = Vector2(size.x, 50)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_escolha.add_child(tit)
	var barra := Control.new()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.draw.connect(func():
		var f := clampf(b.escolha / float(b._c.escolha_s), 0.0, 1.0)
		barra.draw_rect(Rect2(440, 254, 400, 8), Color(1, 1, 1, 0.18))
		barra.draw_rect(Rect2(640 - 200 * f, 254, 400 * f, 8), Tema.OURO))
	_escolha.add_child(barra)
	get_tree().process_frame.connect(barra.queue_redraw)
	var larg := 186.0
	var x0 := (size.x - vivas.size() * larg - (vivas.size() - 1) * 14.0) / 2.0
	for k in vivas.size():
		var i: int = vivas[k]
		var mi: Mistico = b.time[i].m
		var el: Array = mi.elementos
		var da := 0.0  # o melhor golpe dela contra a guardiã
		for g in [b.time[i].rapido, b.time[i].carregado]:
			da = maxf(da, Dados.multiplicador(String(g.elemento), b.ini().m.elementos))
		var leva := 0.0
		for e in b.ini().m.elementos:
			leva = maxf(leva, Dados.multiplicador(String(e), el))
		var c := Button.new()
		c.name = "entra_%d" % i
		c.position = Vector2(x0 + k * (larg + 14.0), 282)
		c.size = Vector2(larg, 226)
		c.focus_mode = Control.FOCUS_NONE
		var cor := Color("#7dff9a") if da > 1.0 and leva <= 1.0 else (Color("#ff8a7a") if leva > 1.0 and da <= 1.0 else Color("#8a74b8"))
		c.add_theme_stylebox_override("normal", Tema.caixa(Color("#1d1430", 0.96), 14, cor, 3, 0))
		c.add_theme_stylebox_override("hover", Tema.caixa(Color("#33235a", 0.98), 14, Color.WHITE, 4, 0))
		c.add_theme_stylebox_override("pressed", Tema.caixa(Color("#120b20", 0.98), 14, Tema.OURO, 4, 0))
		c.pressed.connect(trocar.bind(i))
		_escolha.add_child(c)
		PecasGinasio.criatura(c, mi, Rect2(33, 6, 120, 120))
		var linhas := [[mi.nome_exibido(), 16, Tema.TEXTO, 128], ["PM %d" % mi.pm(), 19, Tema.OURO, 150],
			["Leva vantagem" if cor == Color("#7dff9a") else ("Em desvantagem" if cor == Color("#ff8a7a") else "Luta igual"), 15, cor.lightened(0.2), 178]]
		for l in linhas:
			var lb := Tema.label(String(l[0]), int(l[1]), l[2], true)
			lb.position = Vector2(4, float(l[3]))
			lb.size = Vector2(larg - 8, 24)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.clip_text = true
			lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(lb)
		var hp := ColorRect.new()
		hp.color = Color("#4fd06a")
		hp.position = Vector2(16, 206)
		hp.size = Vector2((larg - 32) * b.time[i].hp / b.time[i].hp_max, 7)
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(hp)
	_escolha.create_tween().tween_property(_escolha, "modulate:a", 1.0, 0.25).set_delay(0.45)  # primeiro ela cai


func _fechar_escolha() -> void:
	if is_instance_valid(_escolha):
		_escolha.queue_free()
	_escolha = null


## Primeiro clique avisa; o segundo sai (e conta como derrota).
func pedir_saida() -> void:
	if b.estado != BatalhaGinasio.Estado.LUTANDO:
		return
	if _sair_pedido:
		b.desistir()
		return
	_sair_pedido = true
	_aviso("Sair de novo para desistir", Color("#ffb0a8"), 28)
	get_tree().create_timer(3.0).timeout.connect(func(): _sair_pedido = false)


# ================================================================ quadro a quadro

func _process(dt: float) -> void:
	_t += dt
	if not pausada:
		avancar(dt)
	_vis_hp = move_toward(_vis_hp, b.eu().hp / b.eu().hp_max, dt * 1.2)
	_vis_ini = move_toward(_vis_ini, b.ini().hp / b.ini().hp_max, dt * 1.2)
	_tremor = maxf(0.0, _tremor - dt * 30.0)
	position = Vector2(randf_range(-_tremor, _tremor), randf_range(-_tremor, _tremor)) if _tremor > 0.0 and not Config.qualidade_baixa() else Vector2.ZERO
	_puxa_vis = lerpf(_puxa_vis, _puxa, 1.0 - exp(-dt * 18.0))
	_arte.position.x = pe_meu.x - lado_meu / 2.0 + _passo + _puxa_vis * 16.0
	_arte.brilho = 0.8 if b.pode_carregar() else 0.0
	_hud.queue_redraw()
	_btn_carga.queue_redraw()


func avancar(dt: float) -> void:
	if _segurando or _auto:
		b.tocar()
	b.tick(minf(dt, 0.1))
	var evs := b.eventos.duplicate()
	b.eventos.clear()
	for ev in evs:
		_mostrar(ev)


func _centro(a: ArteCriatura) -> Vector2:
	return a.position + a.size * Vector2(0.5, 0.55)


func _mostrar(ev: Dictionary) -> void:
	match String(ev.tipo):
		"dano":
			var meu: bool = ev.em == "eu"  # quem apanhou
			var de := _arte_ini if meu else _arte
			var em := _arte if meu else _arte_ini
			var el := String(ev.golpe.elemento)
			var alvo := _centro(em)
			if not meu and not ev.forte:  # o meu golpe rápido: o bote sai agora e o número aparece quando a faísca chega
				_bote(de, 34.0)
				_risco(_centro(de), alvo, Tema.cor_elemento(el), 1.0)
				await get_tree().create_timer(VOO).timeout
				if not is_inside_tree():
					return
			if ev.forte and ev.esquivou:  # caiu no lugar onde ela estava
				EfeitosBatalha.impacto(_fx, pe_meu - Vector2(0, 40), el, 1.1, _centro(de))
				_vibrar(0.5)
				_usou(b.ini().m, ev.golpe)
			elif ev.forte:
				EfeitosBatalha.impacto(_fx, alvo, el, 1.8, _centro(de))
				Som.golpe(el)
				_tremor = 9.0
				_vibrar(0.8)
				_usou((b.eu() if not meu else b.ini()).m, ev.golpe)
			else:
				EfeitosBatalha.clarao(_fx, alvo + Vector2(randf_range(-24, 24), randf_range(-30, 30)), Tema.cor_elemento(el).lightened(0.3), 46.0, 0.18)
				Som.golpe(el, -9.0, randf_range(0.95, 1.12))
			if ev.esquivou and ev.forte:
				_numero(alvo, "Desviou!" if int(ev.dano) == 0 else "Desviou! −%d" % int(ev.dano), Color("#9ff0ff"), 38)
				Som.efeito("conquista", -10.0, 1.4)
			elif ev.esquivou:
				_numero(alvo, "Desviou! −%d" % int(ev.dano), Color("#9ff0ff"), 24)
			else:
				if em == _arte_ini and _tw_preparo and _tw_preparo.is_running():
					_piscar(em)  # apanhar não esconde o movimento que avisa o golpe dela
				else:
					AnimAcao.levar_dano(em, false, ev.forte)
				var cor := Color("#ff7a66") if meu else (Color("#ffe27a") if float(ev.mult) > 1.0 else Color.WHITE)
				_numero(alvo, str(int(ev.dano)), cor, 40 if ev.forte else 26)
				if float(ev.mult) > 1.0 and ev.forte:
					_numero(alvo + Vector2(0, 34), "Forte contra!" if not meu else "Doeu!", cor, 20)
				elif float(ev.mult) < 1.0 and ev.forte:
					_numero(alvo + Vector2(0, 34), "Resistiu", Tema.TEXTO_SUAVE, 18)
			_atualizar_tiras()
		"preparo":
			_encolher(float(ev.s), String(ev.golpe.elemento))
		"bote":
			_bote_dela(float(ev.s), Tema.cor_elemento(String(ev.golpe.elemento)))
		"carregando":
			EfeitosBatalha.aura(_fx, pe_meu, _centro(_arte), String(ev.golpe.elemento), float(b._c.carregado_s))
			_numero(_centro(_arte) + Vector2(0, -150), String(ev.golpe.nome) + "!", Tema.OURO, 26)
			Som.voz_de(b.eu().m)
			var sai := float(b._c.carregado_s) - VOO_FORTE  # sai antes para bater na hora do dano
			_tw_meu = _arte.create_tween()
			_tw_meu.tween_property(_arte, "pose_desloc", Vector2(26, 4), sai * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_tw_meu.parallel().tween_property(_arte, "pose_esmaga", Vector2(1.08, 0.9), sai * 0.7)
			_tw_meu.tween_interval(sai * 0.3)
			_tw_meu.tween_callback(func(): EfeitosBatalha.projetil(_fx, _centro(_arte), _centro(_arte_ini), String(ev.golpe.elemento), 1.6))
			_tw_meu.tween_property(_arte, "pose_desloc", Vector2(-50, 0), 0.1).set_ease(Tween.EASE_OUT)
			_tw_meu.parallel().tween_property(_arte, "pose_esmaga", Vector2.ONE, 0.1)
			_tw_meu.tween_property(_arte, "pose_desloc", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_SINE)
		"esquiva":
			_animar_esquiva(float(ev.lado))
		"escolha":
			if b.escolha > 0.0:
				_abrir_escolha()
		"troca":
			_fechar_escolha()
			_vis_hp = b.eu().hp / b.eu().hp_max
			_por(_arte, b.eu().m)
			AnimAcao.entrada(_arte)
			Som.voz_de(b.eu().m)
			_atualizar_tiras()
		"caiu":
			var a := _arte if ev.quem == "eu" else _arte_ini
			if _tw_meu and ev.quem == "eu":
				_tw_meu.kill()
			if _tw_preparo and ev.quem == "ini":
				_tw_preparo.kill()
			Som.efeito("desmaio")
			_vibrar(1.6)
			_numero(_centro(a) + Vector2(0, -60), "Caiu!", Color("#ff8a7a") if ev.quem == "eu" else Color("#9dff9a"), 34)
			AnimAcao.desmaiar(a)
		"proxima":
			await get_tree().create_timer(0.5).timeout
			if not is_inside_tree():
				return
			_vis_ini = 1.0
			_por(_arte_ini, b.ini().m)
			AnimAcao.entrada(_arte_ini)
			Som.voz_de(b.ini().m)
		"tempo":
			_aviso("O tempo acabou", Color("#ffb0a8"), 40)
		"fim":
			_segurando = false
			if ev.venceu:
				AnimAcao.vitoria(_arte)
				_vibrar(4.0)
			Som.jingle("vitoria" if ev.venceu else "derrota")
			await get_tree().create_timer(1.1).timeout
			if is_inside_tree():
				terminou.emit(b)


## Um passo largo e macio: sai depressa, desliza até o fim da janela que protege e volta sem tranco.
func _animar_esquiva(lado: float) -> void:
	if _tw_esquiva:
		_tw_esquiva.kill()
	var vai := 0.17
	var fica := maxf(0.05, float(b._c.esquiva_s) - vai)
	var longe := lado * lado_meu * 0.24
	_tw_esquiva = create_tween()
	_tw_esquiva.tween_property(self, "_passo", longe, vai).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tw_esquiva.parallel().tween_property(_arte, "pose_giro", lado * 0.16, vai).set_ease(Tween.EASE_OUT)
	_tw_esquiva.parallel().tween_property(_arte, "elevar", 16.0, vai * 0.6).set_ease(Tween.EASE_OUT)
	_tw_esquiva.tween_property(self, "_passo", longe * 1.08, fica)
	_tw_esquiva.parallel().tween_property(_arte, "elevar", 0.0, 0.14).set_ease(Tween.EASE_IN)
	_tw_esquiva.tween_property(self, "_passo", 0.0, 0.26).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_tw_esquiva.parallel().tween_property(_arte, "pose_giro", 0.0, 0.26).set_ease(Tween.EASE_IN_OUT)
	_poeira(pe_meu, lado)
	Som.efeito("arremesso", -8.0, 1.3)


func _piscar(a: ArteCriatura) -> void:
	a.self_modulate = Color(1.9, 1.7, 1.7)
	a.create_tween().tween_property(a, "self_modulate", Color.WHITE, 0.14)


## Riscos no chão atrás do passo.
func _poeira(pe: Vector2, lado: float) -> void:
	var n := Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est := {"f": 0.0}
	n.draw.connect(func():
		var f: float = est.f
		for i in 5:
			var y := pe.y - 26.0 - i * 13.0
			var x := pe.x - lado * (30.0 - i * 9.0) + lado * f * 60.0
			n.draw_line(Vector2(x, y), Vector2(x - lado * (110.0 - i * 12.0) * (1.0 - f), y), Color(1, 1, 1, 0.4 * (1.0 - f)), 5.0 - i * 0.6))
	add_child(n)
	move_child(n, _arte.get_index())  # atrás dela
	var tw := n.create_tween()
	tw.tween_method(func(v: float):
		est.f = v
		n.queue_redraw(), 0.0, 1.0, 0.32)
	tw.tween_callback(n.queue_free)


const VOO := 0.13        # a faísca do golpe rápido
const VOO_FORTE := 0.24  # EfeitosBatalha.projetil

## O golpe rápido dela, de olho no relógio da luta: recua, salta e a faísca chega em `s`, junto com o dano.
func _bote_dela(s: float, cor: Color) -> void:
	if _tw_preparo:
		_tw_preparo.kill()
	var recua := maxf(0.02, s - VOO)
	var fundo := clampf(s / 0.6, 0.35, 1.0)  # quanto mais tempo, mais claro o gesto
	_tw_preparo = _arte_ini.create_tween()
	_tw_preparo.tween_property(_arte_ini, "pose_desloc", Vector2(34, 4) * fundo, recua).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_esmaga", Vector2.ONE.lerp(Vector2(1.08, 0.9), fundo), recua).set_ease(Tween.EASE_OUT)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_giro", 0.07 * fundo, recua)
	_tw_preparo.tween_callback(func(): _risco(_centro(_arte_ini), pe_meu - Vector2(0, lado_meu * 0.45), cor, 1.0))
	_tw_preparo.tween_property(_arte_ini, "pose_desloc", Vector2(-44, 0), VOO).set_ease(Tween.EASE_IN)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_esmaga", Vector2(0.96, 1.05), VOO)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_giro", -0.05, VOO)
	_soltar_pose()


## Volta ao lugar depois de um golpe.
func _soltar_pose() -> void:
	_tw_preparo.tween_property(_arte_ini, "pose_desloc", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_SINE)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_esmaga", Vector2.ONE, 0.2)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_giro", 0.0, 0.2)


## O preparo do golpe carregado: ela recua, abaixa, treme cada vez mais, segura um instante e salta. O golpe cai em `s`.
func _encolher(s: float, el: String) -> void:
	if _tw_preparo:
		_tw_preparo.kill()
	var salto := VOO_FORTE  # quem espera pelo salto ainda desvia
	var desce := s * 0.45
	_tw_preparo = _arte_ini.create_tween()
	_tw_preparo.tween_property(_arte_ini, "pose_desloc", Vector2(52, 10), desce).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_esmaga", Vector2(1.14, 0.78), desce).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tw_preparo.parallel().tween_method(func(k: float): _arte_ini.pose_giro = 0.09 * k + sin(k * 46.0) * 0.03 * k, 0.0, 1.0, s - salto)
	_tw_preparo.tween_callback(func(): EfeitosBatalha.projetil(_fx, _centro(_arte_ini), pe_meu - Vector2(0, lado_meu * 0.4), el, 1.6))
	_tw_preparo.tween_property(_arte_ini, "pose_desloc", Vector2(-110, -26), salto).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_esmaga", Vector2(0.94, 1.08), salto)
	_tw_preparo.parallel().tween_property(_arte_ini, "pose_giro", -0.08, salto)
	_soltar_pose()


## Investida curta para a frente (a arte olha para a esquerda: x < 0 é a frente dela).
func _bote(a: ArteCriatura, quanto: float) -> void:
	var tw := a.create_tween()
	tw.tween_property(a, "pose_desloc", Vector2(-quanto, 0), 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "pose_desloc", Vector2.ZERO, 0.14)


## Golpe rápido: uma faísca comprida que corre de uma até a outra.
func _risco(de: Vector2, ate: Vector2, cor: Color, _forca: float) -> void:
	var n := Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est := {"f": 0.0}
	n.draw.connect(func():
		var f: float = est.f
		var p := de.lerp(ate, f)
		var q := de.lerp(ate, maxf(0.0, f - 0.35))
		n.draw_line(q, p, Color(cor, 0.5), 12.0)
		n.draw_line(q.lerp(p, 0.4), p, Color.WHITE, 5.0)
		n.draw_circle(p, 9.0, cor.lightened(0.4)))
	_fx.add_child(n)
	var tw := n.create_tween()
	tw.tween_method(func(v: float):
		est.f = v
		n.queue_redraw(), 0.0, 1.0, 0.13)
	tw.tween_callback(n.queue_free)


func _numero(p: Vector2, txt: String, cor: Color, tam: int) -> void:
	var n := Tema.label(txt, tam, cor, true)
	n.add_theme_constant_override("outline_size", 7)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size = Vector2(360, 50)
	n.position = p + Vector2(-180 + randf_range(-26, 26), -90)
	n.position.x = clampf(n.position.x, -70.0, 990.0)  # nunca cortado na borda
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(n)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "position:y", n.position.y - 56, 0.75)
	tw.tween_property(n, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(n.queue_free)


func _aviso(txt: String, cor: Color, tam: int) -> void:
	var n := Tema.label(txt, tam, cor, true)
	n.add_theme_constant_override("outline_size", 10)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size = Vector2(900, 70)
	n.position = Vector2(190, 176)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(n)
	var tw := n.create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(n, "modulate:a", 0.0, 0.3)
	tw.tween_callback(n.queue_free)


## "Fulano usou tal golpe", do lado de quem olha, por um instante.
func _usou(m: Mistico, golpe: Dictionary) -> void:
	var p := PecasGinasio.painel(_fx, Rect2(836, 556, 324, 36), Color("#150e26", 0.88), Tema.cor_elemento(String(golpe.elemento)), 2, 10)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PecasGinasio.texto(p, "%s usou %s!" % [m.nome_exibido(), golpe.nome], 15, Color.WHITE, Rect2(6, 6, 312, 24), 1, true)
	var tw := p.create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


# ================================================================ desenho

## Um aro na cor de cada lado, no piso.
func _desenhar_chao(c: Control) -> void:
	for par in [[pe_meu - Vector2(0, lado_meu * 0.08), 190.0, minha_ordem], [pe_dela - Vector2(0, lado_dela * 0.08), 140.0, ordem_rival]]:
		var cor: Color = Ginasios.cor(String(par[2]))
		var raio: float = par[1]
		c.draw_set_transform(par[0], 0.0, Vector2(1.0, 0.3))
		c.draw_circle(Vector2.ZERO, raio, Color(0.06, 0.03, 0.12, 0.35))
		c.draw_arc(Vector2.ZERO, raio, 0, TAU, 64, Color(0.06, 0.03, 0.12, 0.8), 13.0)
		c.draw_arc(Vector2.ZERO, raio, 0, TAU, 64, cor.lightened(0.2), 7.0)
		c.draw_set_transform(Vector2.ZERO)


## Nome, PM e tipos no canto. A vida fica em cima de cada criatura.
func _placa(p: Vector2, l: BatalhaGinasio.Lutador, cor: Color, rival: bool) -> void:
	var f := get_theme_default_font()
	_hud.draw_style_box(Tema.caixa(Color("#150e26", 0.88), 14, cor, 2, 0), Rect2(p, Vector2(360, 64)))
	var al := HORIZONTAL_ALIGNMENT_RIGHT if rival else HORIZONTAL_ALIGNMENT_LEFT
	var pm := roundi(l.m.pm() * (Ginasios.fator(100.0) if not rival else float(guardas[b.ini_atual].fator)))
	_hud.draw_string(f, p + Vector2(16, 25), l.m.nome_exibido(), al, 328, 18, Color.WHITE)
	_hud.draw_string(f, p + Vector2(16, 54), "PM %d" % pm, al, 328, 26, Tema.OURO)
	for k in l.m.elementos.size():
		var tex: Texture2D = _tipos.get(l.m.elementos[k])
		if tex:
			_hud.draw_texture_rect(tex, Rect2(p + Vector2(18 + k * 34 if rival else 314 - k * 34, 18), Vector2(28, 28)), false)


## A barra de vida em cima da cabeça.
func _vida(a: ArteCriatura, l: BatalhaGinasio.Lutador, vis: float, larg: float) -> void:
	if l.caiu():
		return
	var f := get_theme_default_font()
	var y := maxf(a.position.y + PecasGinasio.topo(l.m, a.size.y) - 30.0, 150.0)
	var r := Rect2(a.position.x + a.size.x / 2.0 - larg / 2.0, y, larg, 18)
	var frac := l.hp / l.hp_max
	_hud.draw_rect(r.grow(4), Color(0.08, 0.04, 0.14, 0.9))
	_hud.draw_rect(r.grow(2), Color.WHITE)
	_hud.draw_rect(r, Color("#2a2138"))
	_hud.draw_rect(Rect2(r.position, Vector2(larg * vis, 18)), Color("#fff2b0"))
	_hud.draw_rect(Rect2(r.position, Vector2(larg * minf(vis, frac), 18)), Color("#35c65a") if frac > 0.5 else (Color("#f2b53a") if frac > 0.2 else Color("#f0504a")))
	_hud.draw_rect(Rect2(r.position, Vector2(larg * minf(vis, frac), 6)), Color(1, 1, 1, 0.28))
	var txt := "%d / %d" % [ceili(l.hp), ceili(l.hp_max)]
	_hud.draw_string_outline(f, r.position + Vector2(0, 14), txt, HORIZONTAL_ALIGNMENT_CENTER, larg, 13, 5, Color(0, 0, 0, 0.85))
	_hud.draw_string(f, r.position + Vector2(0, 14), txt, HORIZONTAL_ALIGNMENT_CENTER, larg, 13, Color.WHITE)


## Relógio redondo: a fatia mostra quanto tempo resta.
func _relogio(c: Vector2, raio: float) -> void:
	var f := get_theme_default_font()
	var pouco := b.restante < 30.0
	var fr := clampf(b.restante / float(b._c.tempo_max), 0.0, 1.0)
	_hud.draw_circle(c, raio + 5, Color(0.08, 0.04, 0.14, 0.9))
	_hud.draw_circle(c, raio + 2, Color("#ff8a4a") if pouco else Color.WHITE)
	_hud.draw_circle(c, raio - 1, Color("#3b3154"))
	if fr > 0.01:
		var pts := PackedVector2Array([c])
		for i in 49:
			var a := -PI / 2.0 - TAU * fr * i / 48.0
			pts.append(c + Vector2(cos(a), sin(a)) * (raio - 1))
		if fr > 0.995:
			_hud.draw_circle(c, raio - 1, Color("#7d5fe0"))
		else:
			_hud.draw_colored_polygon(pts, Color("#d8482f") if pouco else Color("#7d5fe0"))
	var txt := str(ceili(b.restante))
	_hud.draw_string_outline(f, c + Vector2(-60, 12), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, 8, Color(0.08, 0.04, 0.14, 0.9))
	_hud.draw_string(f, c + Vector2(-60, 12), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, Color.WHITE)


func _desenhar_hud() -> void:
	var f := get_theme_default_font()
	_placa(Vector2(16, 12), b.eu(), Ginasios.cor(minha_ordem), false)
	_placa(Vector2(904, 12), b.ini(), Ginasios.cor(ordem_rival), true)
	_vida(_arte_ini, b.ini(), _vis_ini, 220.0)
	_vida(_arte, b.eu(), _vis_hp, 250.0)
	_relogio(Vector2(640, 56), 42.0)
	var onde := titulo if titulo != "" else "Torre %s" % nome_torre
	_hud.draw_string_outline(f, Vector2(440, 146), onde, HORIZONTAL_ALIGNMENT_CENTER, 400, 16, 6, Color(0, 0, 0, 0.85))
	_hud.draw_string(f, Vector2(440, 146), onde, HORIZONTAL_ALIGNMENT_CENTER, 400, 16, Tema.OURO)
	for i in b.guardas.size():  # quantas guardiãs faltam
		var p := Vector2(640 - (b.guardas.size() - 1) * 14 + i * 28, 117)
		var viva := not b.guardas[i].caiu()
		var pts := PackedVector2Array([p + Vector2(0, -11), p + Vector2(9, 0), p + Vector2(0, 11), p + Vector2(-9, 0)])
		_hud.draw_colored_polygon(pts, Ginasios.cor(ordem_rival) if viva else Color(0.2, 0.18, 0.26, 0.9))
		pts.append(pts[0])
		_hud.draw_polyline(pts, Color.WHITE if i == b.ini_atual else Color(0, 0, 0, 0.8), 2.5)
	_vida_das_tiras()
	if _t < 6.0:
		_hud.draw_style_box(Tema.caixa(Color("#150e26", 0.8 * clampf(6.0 - _t, 0.0, 1.0)), 10, Color(0, 0, 0, 0), 0, 0), Rect2(836, 632, 324, 64))
		var linhas := ["Toque para atacar (segure para repetir)", "Ela se encolheu? Deslize para o lado!"]
		for i in 2:
			_hud.draw_string(f, Vector2(836, 658 + i * 25), linhas[i], HORIZONTAL_ALIGNMENT_CENTER, 324, 15, Color(1, 1, 1, clampf(6.0 - _t, 0.0, 1.0)))


## A vida e a energia de cada criatura, nas tiras do lado.
func _vida_das_tiras() -> void:
	var f := get_theme_default_font()
	for i in _tiras.size():
		var l: BatalhaGinasio.Lutador = b.time[i]
		var r := Rect2(_tiras[i].position + Vector2(10, 59), Vector2(72, 8))
		_hud.draw_rect(r, Color(0, 0, 0, 0.65))
		_hud.draw_rect(Rect2(r.position, Vector2(72.0 * l.hp / l.hp_max, 8)), Color("#4fd06a") if l.hp > l.hp_max * 0.4 else Color("#f0604a"))
		_hud.draw_rect(Rect2(r.position + Vector2(0, 9), Vector2(72.0 * minf(1.0, l.energia / 100.0), 4)), Color("#6ac8ff"))
		if l.energia > 100.0:
			_hud.draw_rect(Rect2(r.position + Vector2(0, 9), Vector2(72.0 * (l.energia - 100.0) / 100.0, 4)), COR_SEGUNDA)
		_hud.draw_string_outline(f, _tiras[i].position + Vector2(7, 18), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
		_hud.draw_string(f, _tiras[i].position + Vector2(7, 18), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tema.TEXTO_SUAVE)


## O botão do golpe carregado enche de baixo para cima na cor do golpe. Cheio, enche de novo por cima, num tom mais claro:
## é a segunda carga. Dois toques soltam um golpe atrás do outro.
func _desenhar_carga() -> void:
	var f := get_theme_default_font()
	var c := Vector2(88, 88)
	var g: Dictionary = b.eu().carregado
	var cor := Tema.cor_elemento(String(g.elemento))
	var e := b.eu().energia / 100.0
	var pronto := e >= 1.0
	if pronto:
		_btn_carga.draw_circle(c, 88.0 + 3.0 * sin(_t * 8.0), Color(cor, 0.4))
	_btn_carga.draw_circle(c, 80, Color("#150e26", 0.94))
	_liquido(c, minf(e, 1.0), Color(cor, 0.9) if pronto else Color(cor.darkened(0.25), 0.9))
	if e > 1.0:
		var clara := cor.lerp(COR_SEGUNDA, 0.55)
		_liquido(c, e - 1.0, clara)
		if e < 2.0:  # a linha de cima do líquido, para ver a segunda subindo
			var y := lerpf(74.0, -74.0, e - 1.0)
			var x := sqrt(maxf(0.0, 74.0 * 74.0 - y * y))
			_btn_carga.draw_line(c + Vector2(-x, y), c + Vector2(x, y), Color(1, 1, 1, 0.8), 3.0)
	_btn_carga.draw_arc(c, 80, 0, TAU, 64, Color.WHITE if pronto else Color("#7a6a9c"), 5.0, true)
	for i in int(b._c.cargas_max):  # uma pedra acesa por golpe guardado
		var p := c + Vector2(-13 + i * 26, 62)
		_btn_carga.draw_circle(p, 9.0, Color(0.08, 0.04, 0.14, 0.95))
		_btn_carga.draw_circle(p, 6.5, (Color.WHITE if i == 0 else COR_SEGUNDA) if b.cargas() > i else Color("#4a3f66"))
	var tex: Texture2D = _tipos.get(String(g.elemento))
	if tex:
		_btn_carga.draw_texture_rect(tex, Rect2(c - Vector2(30, 46), Vector2(60, 60)), false, Color.WHITE if pronto else Color(1, 1, 1, 0.55))
	_btn_carga.draw_string_outline(f, Vector2(4, 132), String(g.nome), HORIZONTAL_ALIGNMENT_CENTER, 168, 15, 9, Color(0.05, 0.02, 0.1))
	_btn_carga.draw_string(f, Vector2(4, 132), String(g.nome), HORIZONTAL_ALIGNMENT_CENTER, 168, 15, Color.WHITE)


func _liquido(c: Vector2, e: float, cor: Color) -> void:
	if e >= 0.999:
		_btn_carga.draw_circle(c, 74.0, cor)
		return
	var y := lerpf(74.0, -74.0, e)
	if e <= 0.0 or absf(y) >= 73.9:
		return
	var a0 := asin(y / 74.0)
	var pts := PackedVector2Array()
	for i in 33:
		var a := lerpf(a0, PI - a0, i / 32.0)
		pts.append(c + Vector2(cos(a), sin(a)) * 74.0)
	_btn_carga.draw_colored_polygon(pts, cor)


# ================================================================ resultado

func resultado(venceu: bool, tomou: bool, textos: Array, sub_proprio := "") -> void:
	var cor := Ginasios.cor(minha_ordem) if venceu else Color("#8d86a0")
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.01, 0.07, 0.7)
	veu.size = Vector2(1280, 720)
	add_child(veu)
	var p := PecasGinasio.painel(veu, Rect2(340, 130, 600, 440), Color("#1d1430"), cor, 4, 20)
	PecasGinasio.texto(p, "Torre livre!" if tomou else ("Vitória!" if venceu else "Não foi desta vez"), 40, Tema.OURO if venceu else Tema.TEXTO, Rect2(0, 22, 600, 54), 1, true)
	var sub := "Deixe uma criatura para ela ficar com a sua cor." if tomou else ("As guardiãs perderam ânimo. Mais uma vitória derruba quem sobrou." if venceu else "O ânimo que você tirou continua contando. Troque o grupo ou esquive mais.")
	if sub_proprio != "":
		sub = sub_proprio
	PecasGinasio.texto(p, sub, 17, Color.WHITE, Rect2(40, 82, 520, 50), 1)
	for i in mini(textos.size(), 7):
		PecasGinasio.texto(p, String(textos[i]), 18, Color("#ffe27a") if i == 0 else Tema.TEXTO, Rect2(30, 142 + i * 30, 540, 28), 1)
	PecasGinasio.botao(p, "Continuar", Rect2(190, 366, 220, 54), func(): fechou.emit(), true, 20)
