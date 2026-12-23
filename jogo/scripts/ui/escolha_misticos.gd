class_name EscolhaMisticos
extends Control
## Janela para escolher de 1 a `maximo` criaturas (ginásios). Emite `escolheu` com os uids ou `cancelou`.

signal escolheu(uids: Array)
signal cancelou

const POR_PAGINA := 15

var lista: Array = []  # Mistico
var maximo := 1
var titulo := ""
var ajuda := ""
var texto_ok := "Escolher"
var cor := Tema.OURO
var escolhidos: Array = []
var _pagina := 0
var _caixa: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := ColorRect.new()
	v.color = Color(0.02, 0.01, 0.05, 0.78)
	v.size = size
	add_child(v)
	_montar()


func _montar() -> void:
	if _caixa:
		_caixa.queue_free()
	_caixa = PecasGinasio.painel(self, Rect2(120, 40, 1040, 640), Color("#1d1430"), cor, 3)
	PecasGinasio.texto(_caixa, titulo, 26, Tema.OURO, Rect2(28, 16, 980, 34), 0, true)
	PecasGinasio.texto(_caixa, ajuda, 16, Tema.TEXTO_SUAVE, Rect2(28, 54, 980, 26))
	var paginas := maxi(1, ceili(lista.size() / float(POR_PAGINA)))
	_pagina = clampi(_pagina, 0, paginas - 1)
	if lista.is_empty():
		PecasGinasio.texto(_caixa, "Nenhuma criatura livre agora. Quem está no time, em serviço, na creche, com aprendiz ou como pet não pode ir.", 18, Tema.TEXTO, Rect2(80, 260, 880, 60), 1)
	for i in mini(POR_PAGINA, lista.size() - _pagina * POR_PAGINA):
		var m: Mistico = lista[_pagina * POR_PAGINA + i]
		var pos := escolhidos.find(m.uid)
		var b := Button.new()
		b.position = Vector2(28 + (i % 5) * 197, 92 + (i / 5) * 146)
		b.custom_minimum_size = Vector2(188, 138)
		b.size = b.custom_minimum_size
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", Tema.caixa(Color("#2c2046") if pos < 0 else Color("#3a2c5c"), 12, Color("#57447c") if pos < 0 else cor, 2 if pos < 0 else 4, 0))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2c5c"), 12, Color.WHITE if pos < 0 else cor, 2 if pos < 0 else 4, 0))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#3a2c5c"), 12, cor, 4, 0))
		b.pressed.connect(tocar.bind(m.uid))
		_caixa.add_child(b)
		PecasGinasio.criatura(b, m, Rect2(50, 4, 88, 82))
		PecasGinasio.texto(b, m.nome_exibido(), 15, Tema.TEXTO, Rect2(4, 88, 180, 20), 1)
		PecasGinasio.texto(b, "PM %s · Nv %d" % [Tema.curto(m.pm()), m.nivel], 14, Tema.OURO, Rect2(4, 110, 180, 20), 1)
		for k in m.elementos.size():
			PecasGinasio.figura(b, "res://arte/itens/tipo_%s.png" % m.elementos[k], Rect2(8, 8 + k * 30, 26, 26), false)
		if pos >= 0 and maximo > 1:
			var n := PecasGinasio.painel(b, Rect2(152, 8, 28, 28), cor, Color.WHITE, 2, 14)
			PecasGinasio.texto(n, str(pos + 1), 15, Color("#1a1028"), Rect2(0, 3, 28, 22), 1)
	if paginas > 1:
		PecasGinasio.botao(_caixa, "‹", Rect2(28, 560, 60, 52), func(): _virar(-1))
		PecasGinasio.texto(_caixa, "%d / %d" % [_pagina + 1, paginas], 16, Tema.TEXTO, Rect2(92, 574, 90, 26), 1)
		PecasGinasio.botao(_caixa, "›", Rect2(186, 560, 60, 52), func(): _virar(1))
	PecasGinasio.botao(_caixa, "Agora não", Rect2(560, 560, 180, 52), func(): cancelou.emit())
	var ok := PecasGinasio.botao(_caixa, texto_ok if maximo == 1 else "%s (%d/%d)" % [texto_ok, escolhidos.size(), maximo], Rect2(756, 560, 256, 52), func(): escolheu.emit(escolhidos.duplicate()), true)
	ok.disabled = escolhidos.is_empty()


func _virar(d: int) -> void:
	_pagina += d
	_montar.call_deferred()


func tocar(uid: String) -> void:
	Som.efeito("ui_clique")
	if uid in escolhidos:
		escolhidos.erase(uid)
	elif maximo == 1:
		escolhidos = [uid]
	elif escolhidos.size() < maximo:
		escolhidos.append(uid)
	_montar.call_deferred()
