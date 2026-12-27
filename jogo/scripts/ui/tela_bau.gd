class_name TelaBau
extends Control
## Abrir um baú do mundo: primeiro o jogador escolhe que deck de espíritos puxa o prêmio, depois a tampa voa e os prêmios
## sobem um por um. Serve também para o tesouro enterrado (`enterrado`). O prêmio é entregue antes da animação.

signal fechou
const C := Vector2(640, 236)
const LADO := 210.0
const ARTE := {"simples": "bau_madeira", "guardado": "tesouro_ouro", "assombrado": "tesouro_cristal"}
const CORES := [Color("#ff7a5c"), Color("#e8a04a"), Color("#6fd0ff"), Color("#c79bff")]

var jogador: Jogador
var mapa_id := ""
var indice := 0
var enterrado := false
var rng: RandomNumberGenerator
var resultado := {}  # testes
var escolhas: Array = []  # testes: botões dos decks
var btn: Button
var _bau: TextureRect
var _caixa: TextureRect
var _tampa: TextureRect
var _escolha: Control
var _cor := Tema.OURO
var _t := 0.0
var _abriu := -1.0


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var tipo := "enterrado" if enterrado else String(BausMundo.do_mapa(jogador, mapa_id)[indice].tipo)
	var inf: Dictionary = {"nome": "Tesouro enterrado", "cor": "#ffcf4a"} if enterrado else BausMundo.cfg().tipos[tipo]
	_cor = Color(String(inf.cor))
	PecasGinasio.fundo(self, _cor)
	var luz := Control.new()
	luz.size = size
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	luz.draw.connect(func(): _raios(luz))
	add_child(luz)
	PecasGinasio.texto(self, String(inf.nome), 34, _cor.lightened(0.3), Rect2(240, 26, 800, 44), 1, true)
	var arte := "tesouro_grimorio" if enterrado else String(ARTE[tipo])
	_bau = PecasGinasio.figura(self, "res://arte/itens/%s.png" % arte, Rect2(C - Vector2(LADO, LADO) / 2.0, Vector2(LADO, LADO)))
	_bau.pivot_offset = Vector2(LADO / 2.0, LADO * 0.8)
	for nome in ["_caixa", "_tampa"]:
		var p := "res://arte/itens/%s%s.png" % [arte, nome]
		if ResourceLoader.exists(p):
			var f := PecasGinasio.figura(self, p, Rect2(_bau.position, _bau.size))
			f.visible = false
			f.pivot_offset = _bau.size / 2.0
			if nome == "_caixa":
				_caixa = f
			else:
				_tampa = f
	Som.efeito("bau_tremer", -4.0)
	if enterrado or not Espiritos.liberados(jogador):
		_escolher.call_deferred(-1)
	else:
		_montar_escolha()


## Esc: fecha do mesmo jeito que o botão, para o mundo atualizar o mapa.
func fechar_aba() -> bool:
	fechou.emit()
	return true


func _process(dt: float) -> void:
	_t += dt
	if _abriu < 0.0 and Config.animacoes_completas():
		_bau.rotation = sin(_t * 30.0) * 0.03 * maxf(0.0, sin(_t * 2.2) - 0.5)
	get_child(1).queue_redraw()


func _raios(c: Control) -> void:
	var f := 0.35 if _abriu < 0.0 else clampf((_t - _abriu) * 2.0, 0.35, 1.0)
	for i in 14:
		var a := i * TAU / 14.0 + _t * 0.12
		c.draw_polygon(PackedVector2Array([C, C + Vector2.from_angle(a - 0.09) * 460.0, C + Vector2.from_angle(a + 0.09) * 460.0]),
			PackedColorArray([Color(_cor, 0.34 * f), Color(_cor, 0.0), Color(_cor, 0.0)]))
	for i in 5:
		c.draw_circle(C, 150.0 - i * 26.0, Color(_cor, 0.05 * f))


# ================================================================ a escolha do deck

func _montar_escolha() -> void:
	if _escolha:
		_escolha.queue_free()
	escolhas = []
	_escolha = Control.new()
	_escolha.size = size
	_escolha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_escolha)
	PecasGinasio.texto(_escolha, "Que deck de espíritos puxa o prêmio?", 22, Color.WHITE, Rect2(240, 356, 800, 30), 1)
	for i in Espiritos.DECKS.size():
		var ch := BausMundo.chamas(jogador, i)
		var resta := BausMundo.puxadas(jogador, i)
		var pode := ch > 0 and resta > 0
		var r := Rect2(64 + i * 292, 396, 276, 208)
		var cor: Color = CORES[i]
		var p := PecasGinasio.painel(_escolha, r, Color("#1d1436").lerp(cor, 0.14 if pode else 0.03), cor if pode else Color("#5a5170"), 3, 16)
		PecasGinasio.texto(p, "Deck " + String(Espiritos.DECKS[i][0]), 21, cor.lightened(0.35), Rect2(18, 10, 170, 30))
		for k in 3:
			_chama(p, Vector2(196 + k * 25, 40), k < ch, cor)
		var ids := BausMundo.deck(jogador, i)
		for k in 4:
			var a := Rect2(18 + k * 61, 48, 56, 56)
			PecasGinasio.painel(p, a, Color("#130c26"), Color(cor, 0.5), 1, 10).mouse_filter = Control.MOUSE_FILTER_IGNORE
			if k < ids.size():
				PecasGinasio.figura(p, "res://arte/criaturas/espirito_%s.png" % ids[k], a.grow(-3), false)
		var puxa: Dictionary = BausMundo.cfg().deck.puxa[i]
		PecasGinasio.texto(p, "Puxa " + String(puxa.texto), 16, Color.WHITE, Rect2(18, 110, 244, 24))
		if ch == 0:
			PecasGinasio.botao(p, "Montar este deck", Rect2(18, 146, 240, 48), func():
				BausMundo.montar(jogador, i)
				if BausMundo.chamas(jogador, i) == 0:
					PecasGinasio.texto(_escolha, "Você ainda não tem espírito para este deck.", 16, Tema.RUIM, Rect2(240, 614, 800, 24), 1)
				else:
					_montar_escolha(), false, 16)
			escolhas.append(null)
		else:
			var b := PecasGinasio.botao(p, "Abrir com este  ·  %d hoje" % resta if resta > 0 else "Volta amanhã", Rect2(18, 146, 240, 48), _escolher.bind(i), true, 16)
			b.disabled = resta <= 0
			escolhas.append(b)
	PecasGinasio.texto(_escolha, "Mais chamas, mais prêmio: suba a raridade e as estrelas dos espíritos.", 15, Tema.TEXTO_SUAVE, Rect2(64, 652, 700, 24))
	PecasGinasio.botao(_escolha, "Abrir sem deck", Rect2(880, 652, 216, 48), _escolher.bind(-1), false, 16)


func _chama(p: Control, pe: Vector2, acesa: bool, cor: Color) -> void:
	var f := Control.new()
	f.position = pe
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.draw.connect(func():
		var c := cor if acesa else Color("#3a3154")
		f.draw_colored_polygon(PackedVector2Array([Vector2(0, -26), Vector2(8, -12), Vector2(7, -3), Vector2(0, 0), Vector2(-7, -3), Vector2(-8, -11), Vector2(-3, -15)]), c)
		if acesa:
			f.draw_colored_polygon(PackedVector2Array([Vector2(0, -15), Vector2(4, -6), Vector2(0, -2), Vector2(-4, -6)]), Color("#fff3c4")))
	p.add_child(f)


# ================================================================ abrir

func _escolher(i: int) -> void:
	if _abriu >= 0.0:
		return
	if enterrado:
		resultado = {"itens": BausMundo.cavar(jogador, rng), "puxados": [], "pedaco": false, "marco": []}
	else:
		resultado = BausMundo.abrir(jogador, mapa_id, indice, i, rng)
	if resultado.is_empty():
		fechou.emit()
		return
	_abriu = _t
	jogador.salvar()
	if _escolha:
		_escolha.queue_free()
		_escolha = null
	for c in get_children():
		if c.has_meta("fechar_modal"):  # depois de aberto, o botão grande já fecha
			c.queue_free()
	Som.efeito("bau_abrir")
	_bau.rotation = 0.0
	if _caixa and _tampa:
		_bau.visible = false
		_caixa.visible = true
		_tampa.visible = true
		var tw := create_tween().set_parallel()
		tw.tween_property(_tampa, "position", _tampa.position + Vector2(120, -170), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_tampa, "rotation", 1.4, 0.55)
		tw.tween_property(_tampa, "modulate:a", 0.0, 0.55).set_delay(0.2)
	else:
		var tw := create_tween()
		tw.tween_property(_bau, "scale", Vector2(1.15, 0.86), 0.1)
		tw.tween_property(_bau, "scale", Vector2(0.95, 1.12), 0.12)
		tw.tween_property(_bau, "scale", Vector2.ONE, 0.16)
	Som.efeito("bau_estouro", -3.0)
	_mostrar(i)


func _mostrar(i_deck: int) -> void:
	var cartas: Array = resultado.itens.map(func(x): return [x[0], x[1], -1])
	cartas.append_array(resultado.puxados.map(func(x): return [x[0], x[1], i_deck]))
	var n := cartas.size() + int(resultado.pedaco)
	var larg := minf(150.0, 1160.0 / n)
	var x0 := 640.0 - n * larg / 2.0
	for k in n:
		var do_mapa := k >= cartas.size()
		var d := -1 if do_mapa else int(cartas[k][2])
		var cor: Color = Color("#ffcf4a") if do_mapa else (CORES[d] if d >= 0 else Color("#8a7cc0"))
		var p := PecasGinasio.painel(self, Rect2(x0 + k * larg + 5, 388, larg - 10, 152), Color("#1b1233"), cor, 2, 14)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var meio := Vector2((larg - 10) / 2.0 - 56, 14)
		if do_mapa:
			PecasGinasio.figura(p, "res://arte/itens/mapa_tesouro.png", Rect2(meio + Vector2(30, 0), Vector2(52, 52)))
			PecasGinasio.texto(p, "Pedaço de mapa", 14, Color("#ffe27a"), Rect2(4, 72, larg - 18, 40), 1)
		else:
			PremioRaid.item(p, String(cartas[k][0]), int(cartas[k][1]), meio, 0.5 + k * 0.18)
		if d >= 0:
			PecasGinasio.texto(p, "Deck " + String(Espiritos.DECKS[d][0]), 13, cor.lightened(0.3), Rect2(0, 122, larg - 10, 20), 1)
		p.pivot_offset = p.size / 2.0
		p.scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_interval(0.35 + k * 0.18)
		tw.tween_callback(func(): Som.efeito("carta", -6.0))
		tw.tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	PecasGinasio.texto(self, _frase(), 17, Color.WHITE, Rect2(140, 556, 1000, 52), 1)
	btn = PecasGinasio.botao(self, "Continuar", Rect2(530, 632, 220, 56), func(): fechou.emit(), true, 20)


func _frase() -> String:
	if enterrado:
		return "Junte mais 4 pedaços nos baús para achar o próximo tesouro."
	var l: Array = []
	if not (resultado.marco as Array).is_empty():
		l.append("%d baús hoje! Você ganhou também: %s." % [int(BausMundo.estado(jogador).abertos), Rotina.texto_itens(resultado.marco)])
	else:
		var m := BausMundo.proximo_marco(jogador)
		if not m.is_empty():
			l.append("%d de %d baús hoje para ganhar %s." % [int(BausMundo.estado(jogador).abertos), int(m[0]), Rotina.conta(int(m[2]), Rotina.nome_item(String(m[1])))])
	if resultado.pedaco:
		var tem := int(BausMundo.estado(jogador).pedacos)
		var de := int(BausMundo.cfg().mapa.pedacos)
		l.append("Mapa do Tesouro: %d de %d pedaços." % [mini(tem, de), de])
	return "\n".join(l)
