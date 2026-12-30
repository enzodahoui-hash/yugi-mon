class_name EscolhaMisticos
extends Control
## Janela para escolher de 1 a `maximo` criaturas (ginásios). Emite `escolheu` com os uids ou `cancelou`.

signal escolheu(uids: Array)
signal cancelou

const POR_PAGINA := 15
const COR_VANTAGEM := Color("#7dff9a")
const COR_DESVANTAGEM := Color("#ff8a7a")

var lista: Array = []  # Mistico
var maximo := 1
var titulo := ""
var ajuda := ""
var texto_ok := "Escolher"
var cor := Tema.OURO
var escolhidos: Array = []
## Só na luta de torre: contra quem é (Ginasios.guardas_da_luta). Mostra as guardiãs, os tipos que ajudam, a marca de
## vantagem em cada carta e os botões que montam o grupo sozinhos.
var guardas: Array = []
var botoes := {}  # testes
var _ideal: Array = []
var _fortes: Array = []
var _situacao := {}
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
	if not guardas.is_empty() and not lista.is_empty():
		_situacao = TimeIdeal.situacoes(lista, guardas)
		_ideal = TimeIdeal.montar(lista, guardas, maximo).map(func(m): return m.uid)
		_fortes = lista.slice(0, maximo).map(func(m): return m.uid)
		escolhidos = _ideal.duplicate()
		_por_na_frente()
	_montar()


## O grupo marcado vai para o começo da primeira página; o resto segue do mais forte para o mais fraco.
func _por_na_frente() -> void:
	lista.sort_custom(func(a, b):
		var x := escolhidos.find(a.uid)
		var y := escolhidos.find(b.uid)
		if x >= 0 or y >= 0:
			return x >= 0 and (y < 0 or x < y)
		return a.pm() > b.pm())
	_pagina = 0


func usar(uids: Array) -> void:
	Som.efeito("ui_clique")
	escolhidos = uids.duplicate()
	_por_na_frente()
	_montar.call_deferred()


## Quem está na torre e com que tipos bater, no lugar do texto de ajuda.
func _contra() -> void:
	PecasGinasio.texto(_caixa, "Contra", 16, Tema.TEXTO_SUAVE, Rect2(28, 56, 60, 24))
	var x := 88.0
	for g in guardas:
		PecasGinasio.criatura(_caixa, g.m, Rect2(x, 48, 40, 40))
		x += 44.0
	var tipos := TimeIdeal.tipos_bons(guardas)
	if not tipos.is_empty():
		x += 16.0
		PecasGinasio.texto(_caixa, "Bom levar", 16, Tema.TEXTO_SUAVE, Rect2(x, 56, 84, 24))
		x += 86.0
		for e in tipos:
			PecasGinasio.figura(_caixa, "res://arte/itens/tipo_%s.png" % e, Rect2(x, 55, 26, 26), false)
			PecasGinasio.texto(_caixa, Dados.nome_elemento(String(e)), 16, Tema.cor_elemento(String(e)).lightened(0.35), Rect2(x + 31, 56, 84, 24), 0, true)
			x += 116.0
	for par in [["ideal", "Melhor time", _ideal, 640], ["fortes", "Mais fortes", _fortes, 832]]:
		var uids: Array = par[2]
		var ligado := uids.size() == escolhidos.size() and uids.all(func(u): return u in escolhidos)
		botoes[par[0]] = PecasGinasio.botao(_caixa, String(par[1]), Rect2(float(par[3]), 8, 180, 40), usar.bind(uids), ligado, 16)


## O resumo do grupo, ao lado das páginas.
func _resumo() -> void:
	var n := {1: 0, 0: 0, -1: 0}
	for u in escolhidos:
		n[int(_situacao.get(u, 0))] += 1
	var y := 562.0
	for l in [[1, "com vantagem", COR_VANTAGEM], [0, "em luta igual", Tema.TEXTO_SUAVE], [-1, "em desvantagem", COR_DESVANTAGEM]]:
		if n[l[0]] > 0:
			PecasGinasio.texto(_caixa, "%d %s" % [n[l[0]], l[1]], 15, l[2], Rect2(270, y, 270, 20), 0, true)
			y += 18.0


func _montar() -> void:
	if _caixa:
		_caixa.queue_free()
	_caixa = PecasGinasio.painel(self, Rect2(120, 40, 1040, 640), Color("#1d1430"), cor, 3)
	botoes = {}
	var contra := not guardas.is_empty() and not lista.is_empty()
	PecasGinasio.texto(_caixa, titulo, 26, Tema.OURO, Rect2(28, 8 if contra else 16, 600 if contra else 980, 34), 0, true)
	if contra:
		_contra()
	else:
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
		var sobe := 16 if contra else 0  # a linha da vantagem
		PecasGinasio.criatura(b, m, Rect2(50, 4, 88, 82 - sobe))
		PecasGinasio.texto(b, m.nome_exibido(), 15, Tema.TEXTO, Rect2(4, 88 - sobe, 180, 20), 1)
		PecasGinasio.texto(b, "PM %s · Nv %d" % [Tema.curto(m.pm()), m.nivel], 14, Tema.OURO, Rect2(4, 110 - sobe, 180, 20), 1)
		if contra:
			var st := int(_situacao.get(m.uid, 0))
			PecasGinasio.texto(b, "Leva vantagem" if st > 0 else "Em desvantagem" if st < 0 else "Luta igual", 14,
				COR_VANTAGEM if st > 0 else COR_DESVANTAGEM if st < 0 else Tema.TEXTO_SUAVE, Rect2(4, 114, 180, 20), 1)
		for k in m.elementos.size():
			PecasGinasio.figura(b, "res://arte/itens/tipo_%s.png" % m.elementos[k], Rect2(8, 8 + k * 30, 26, 26), false)
		if pos >= 0 and maximo > 1:
			var n := PecasGinasio.painel(b, Rect2(152, 8, 28, 28), cor, Color.WHITE, 2, 14)
			PecasGinasio.texto(n, str(pos + 1), 15, Color("#1a1028"), Rect2(0, 3, 28, 22), 1)
	if paginas > 1:
		PecasGinasio.botao(_caixa, "‹", Rect2(28, 560, 60, 52), func(): _virar(-1))
		PecasGinasio.texto(_caixa, "%d / %d" % [_pagina + 1, paginas], 16, Tema.TEXTO, Rect2(92, 574, 90, 26), 1)
		PecasGinasio.botao(_caixa, "›", Rect2(186, 560, 60, 52), func(): _virar(1))
	if contra and lista.size() < maximo:
		PecasGinasio.texto(_caixa, ajuda, 15, Tema.TEXTO_SUAVE, Rect2(28, 556, 510, 60))
	elif contra:
		_resumo()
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
