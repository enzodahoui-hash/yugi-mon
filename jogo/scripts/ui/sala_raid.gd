class_name SalaRaid
extends Control
## A sala antes da Raid Lendária (30/12, pedido do dono): o chefe gigante ao fundo e os magos chegando um a um para lutar
## com você. Com a sala cheia, a contagem corre e a luta começa. "Começar já" chama os que faltam na hora.
## Só mostra: quem entra vem pronto de mundo.gd e os números estão em raids.json → "lendaria" → "sala".

signal terminou(comecar: bool)

const LARG := 134.0
const ALTO_CARTA := 236.0

var jogador: Jogador
var fenda := {}
var reino := "inicial"
var lider: Mistico           # a primeira do grupo do jogador
var magos: Array = []        # {nome, nivel, ordem, m: Mistico, sprite, tom} ou {…, aprendiz: id}
var chegaram := 0
var pronto := false          # testes
var btn_ja: Button
var btn_sair: Button
var _falta := 1.0
var _conta := 0.0
var _vagas: Array = []
var _rng := RandomNumberGenerator.new()
var _placar: Label
var _hora: Label
var _t := 0.0
var _frases: Array = []
var _som := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_rng.randomize()
	_frases = (_c().frases as Array).duplicate()
	_frases.shuffle()
	var arq := "res://arte/batalha/%s.png" % reino
	PecasGinasio.figura(self, arq if ResourceLoader.exists(arq) else "res://arte/batalha/inicial.png", Rect2(-20, -12, 1320, 744), false).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var chefe := Mistico.criar(String(fenda.chefe), 30, RandomNumberGenerator.new())
	chefe.ajustar_sexo()
	var cor := Tema.cor_elemento(String(chefe.elementos[0]))
	var luz := Control.new()
	luz.size = size
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	luz.draw.connect(func():
		luz.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.02, 0.12, 0.5))
		for k in 6:
			luz.draw_circle(Vector2(640, 220), 280.0 - k * 38.0 + sin(_t * 1.6) * 8.0, Color(cor, 0.07))
		luz.draw_set_transform(Vector2(640, 338), 0.0, Vector2(1.0, 0.22))
		luz.draw_arc(Vector2.ZERO, 210, 0, TAU, 64, Color(cor.lightened(0.3), 0.7), 6.0)
		luz.draw_set_transform(Vector2.ZERO)
		luz.draw_rect(Rect2(0, 378, 1280, 342), Color(0.05, 0.03, 0.1, 0.72)))
	add_child(luz)
	get_tree().process_frame.connect(luz.queue_redraw)
	PecasGinasio.criatura(self, chefe, Rect2(480, 24, 320, 320), true)
	PecasGinasio.texto(self, "Raid Lendária", 34, Tema.OURO, Rect2(32, 22, 420, 46), 0, true)
	PecasGinasio.texto(self, "%s gigante" % chefe.nome, 25, Color.WHITE, Rect2(32, 70, 420, 36), 0, true)
	for k in chefe.elementos.size():
		PecasGinasio.figura(self, "res://arte/itens/tipo_%s.png" % chefe.elementos[k], Rect2(32 + k * 40, 112, 32, 32), false)
	_placar = PecasGinasio.texto(self, "", 21, Color.WHITE, Rect2(870, 26, 378, 32), 2, true)
	_hora = PecasGinasio.texto(self, "", 18, Tema.OURO, Rect2(870, 60, 378, 28), 2, true)
	_vagas = []
	var n := magos.size() + 1
	var passo := minf(LARG + 6.0, 1248.0 / n)
	for i in n:
		_vagas.append(PecasGinasio.painel(self, Rect2(640.0 - passo * n / 2.0 + i * passo + (passo - LARG) / 2.0, 402, LARG, ALTO_CARTA), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.2), 2))
		if i > 0:
			PecasGinasio.texto(_vagas[i], "Esperando…", 15, Tema.TEXTO_SUAVE, Rect2(0, 106, LARG, 24), 1)
	_carta(0, {"nome": "Você", "nivel": jogador.nivel, "ordem": Ginasios.ordem(jogador), "m": lider})
	btn_sair = PecasGinasio.botao(self, "Sair", Rect2(32, 656, 180, 50), func(): _fim(false), false, 18)
	btn_ja = PecasGinasio.botao(self, "Começar já", Rect2(1028, 656, 220, 50), comecar_ja, true, 18)
	PecasGinasio.texto(self, "O pergaminho só é gasto quando a luta começa.", 15, Tema.TEXTO_SUAVE, Rect2(230, 669, 780, 24), 1)
	_falta = 0.7
	_escrever()
	Som.voz_de(chefe, 1.0, 0.65)


func _c() -> Dictionary:
	return Raids.dados().lendaria.sala


func _process(dt: float) -> void:
	_t += dt
	if pronto:
		return
	if chegaram < magos.size():
		_falta -= dt
		if _falta <= 0.0:
			_chegar()
			_falta = _rng.randf_range(float(_c().chega_s[0]), float(_c().chega_s[1])) if _conta <= 0.0 else 0.08
			if chegaram >= magos.size() and _conta <= 0.0:
				_conta = float(_c().conta_s)
			_escrever()
		return
	_conta -= dt
	var s := ceili(_conta)
	if s != _som and s > 0 and s <= 3:
		Som.efeito("ui_clique", 0.0, 1.0 + 0.15 * (3 - s))
	_som = s
	_escrever()
	if _conta <= 0.0:
		_fim(true)


## Quem falta entra correndo e a contagem fica curta.
func comecar_ja() -> void:
	if pronto:
		return
	Som.efeito("ui_clique")
	btn_ja.disabled = true
	_conta = 1.4
	_falta = 0.0


func _fim(vai: bool) -> void:
	if pronto:
		return
	pronto = true
	Som.efeito("encontro" if vai else "ui_fechar")
	terminou.emit(vai)


func _escrever() -> void:
	_placar.text = "%d de %d magos na sala" % [chegaram + 1, magos.size() + 1]
	_hora.text = "Começa em %d" % maxi(1, ceili(_conta)) if chegaram >= magos.size() else "Chamando mais magos"


func _chegar() -> void:
	chegaram += 1
	var x: Dictionary = magos[chegaram - 1]
	_carta(chegaram, x)
	Som.efeito("porta", -6.0, _rng.randf_range(0.95, 1.2))
	if _conta <= 0.0 and chegaram % 2 == 1 and not _frases.is_empty():
		_balao(_vagas[chegaram], String(_frases.pop_back()))


## Mago de corpo inteiro com a criatura dele na frente; a borda é a cor da Ordem.
func _carta(i: int, x: Dictionary) -> void:
	var v: Panel = _vagas[i]
	for c in v.get_children():
		c.queue_free()
	var cor := Tema.OURO if i == 0 else Ginasios.cor(String(x.ordem))
	v.add_theme_stylebox_override("panel", Tema.caixa(Color("#1d1430").lerp(cor, 0.22), 14, cor.lightened(0.1), 4 if i == 0 else 3, 0))
	var tudo := Control.new()
	tudo.size = v.size
	tudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tudo)
	var tex: Texture2D = null
	if i == 0:
		tex = Pele.textura("res://arte/personagens/%s_frente.png" % Jogador.id_arte(jogador.genero, jogador.fase_vida()), jogador.tom_pele)
	elif x.has("aprendiz"):
		var r := TelaAprendizes.retrato(String(x.aprendiz), 96)
		r.position = Vector2(LARG / 2.0 - 48, 26)
		tudo.add_child(r)
	else:
		tex = Retratos.do_boneco(String(x.sprite), false)
	if tex:
		var alt := 150.0
		var k := minf(alt / tex.get_height(), (LARG - 8.0) / tex.get_width())
		var tam := Vector2(tex.get_size()) * k
		PecasGinasio.figura(tudo, "", Rect2(Vector2(LARG * 0.42 - tam.x / 2.0, 160 - tam.y), tam), tex.get_height() < 200).texture = tex
	if x.get("m") != null:
		PecasGinasio.criatura(tudo, x.m, Rect2(LARG - 78, 94, 74, 74))
	PecasGinasio.texto(tudo, String(x.nome), 17, Color.WHITE, Rect2(4, 172, LARG - 8, 24), 1, true)
	PecasGinasio.texto(tudo, "Nível %d" % int(x.nivel), 14, Tema.OURO, Rect2(4, 194, LARG - 8, 20), 1)
	PecasGinasio.texto(tudo, "Aprendiz" if x.has("aprendiz") else String(Ginasios.nome_ordem(String(x.ordem))), 14, Ginasios.cor_clara(String(x.ordem)) if String(x.ordem) != "" else Tema.TEXTO_SUAVE, Rect2(2, 212, LARG - 4, 20), 1)
	if i > 0:
		tudo.modulate.a = 0.0
		tudo.position.y = 26.0
		var tw := tudo.create_tween().set_parallel()
		tw.tween_property(tudo, "modulate:a", 1.0, 0.18)
		tw.tween_property(tudo, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _balao(v: Panel, t: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#fff6e0"), 10, Color("#2a1c40"), 2, 7))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Tema.label(t, 15, Color("#2a1c40")))
	add_child(p)
	p.reset_size()
	p.position = Vector2(clampf(v.position.x + LARG / 2.0 - p.size.x / 2.0, 8, 1272 - p.size.x), v.position.y - 32)
	var tw := p.create_tween()
	tw.tween_interval(1.9)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_callback(p.queue_free)
