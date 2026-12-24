class_name TelaBauCasa
extends Control
## O baú da casa aberto ao lado da mochila. Cada lugar guarda a pilha inteira de um item. Um toque escolhe o item e mostra para
## que serve; embaixo, mover 1, 10 ou tudo (segundo toque no mesmo item: tudo). O que está guardado conta na forja e na cozinha
## e soma Aconchego. Regras em core/casa.gd; arte em ferramentas/gerar_bau_casa.py.

signal mudou

const FILTROS := [["", "Tudo"], ["selos", "Selos"], ["cura", "Poções"], ["frutas", "Frutas"], ["frag", "Fragmentos"], ["outros", "Outros"]]
const NOMES := {"madeira": "Baú de Madeira", "reforcado": "Baú Reforçado", "arcano": "Baú Arcano", "lendario": "Baú Lendário"}
const CEL := 80.0
const PASSO := 86.0
const LADOS := [Vector2(18, 26), Vector2(622, 26)]  # canto da mochila e do baú na tela
const MIOLO := [Vector2(32, 122), Vector2(62, 122)]

var jogador: Jogador
var nome_item: Callable  # o mundo sabe o nome de tudo
var filtro := ""
var sel := ""
var sel_lado := 0
var botoes := {}  # testes
var _caixas: Array = []  # [mochila, baú]: os desenhos, para o pulo
var _grades: Array = []
var _rolagens: Array = []
var _celulas := [{}, {}]
var _topo: Control
var _baixo: Control
var _aviso := ""
var _aviso_cor := Tema.BOM


func _ready() -> void:
	Dados.garantir()
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cor := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	cor.color = Color("#0e0914")
	cor.size = size
	add_child(cor)
	PecasGinasio.figura(self, "res://arte/ui/bau_casa_fundo.png", Rect2(0, 0, 1280, 720), false)
	for lado in 2:
		var c := Control.new()
		c.position = LADOS[lado]
		c.size = Vector2(580 if lado == 0 else 640, 600)
		c.pivot_offset = Vector2(c.size.x * 0.5, 590)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		_caixas.append(c)
		PecasGinasio.figura(c, "res://arte/ui/bau_casa_%s.png" % ("mochila" if lado == 0 else Casa.tipo_do_bau(jogador)), Rect2(Vector2.ZERO, c.size), false)
		var r := ScrollContainer.new()
		r.position = MIOLO[lado]
		r.size = Vector2(516, 420)
		r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		r.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		c.add_child(r)
		_rolagens.append(r)
		var g := Control.new()
		r.add_child(g)
		_grades.append(g)
	_topo = _camada()
	_baixo = _camada()
	atualizar()
	# o baú abre com um pulinho
	var cx: Control = _caixas[1]
	cx.scale = Vector2(1.04, 0.86)
	cx.create_tween().tween_property(cx, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.efeito("ui_abrir")


func _camada() -> Control:
	var c := Control.new()
	c.size = Vector2(1280, 720)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _nome(id: String) -> String:
	return String(nome_item.call(id)) if nome_item.is_valid() else TelaMochila.nome(id)


func _fonte(lado: int) -> Dictionary:
	return jogador.inventario.itens if lado == 0 else Casa.estado(jogador).bau


static func _passa(id: String, f: String) -> bool:
	if f == "":
		return true
	var cat := Colecao.categoria(id)
	if f in ["selos", "cura", "frutas"]:
		return cat == f
	if f == "frag":
		return id.begins_with("frag_")
	return not cat in ["selos", "cura", "frutas"] and not id.begins_with("frag_")


## Os itens de um lado, na ordem dos filtros e depois pelo nome.
func lista(lado: int) -> Array:
	var ids: Array = []
	for id in _fonte(lado):
		if int(_fonte(lado)[id]) > 0 and _passa(String(id), filtro):
			ids.append(String(id))
	var peso := func(id: String) -> int:
		for i in range(1, FILTROS.size()):
			if _passa(id, FILTROS[i][0]):
				return i if FILTROS[i][0] != "frag" else 9
		return 8
	ids.sort_custom(func(a, b):
		var pa: int = peso.call(a)
		var pb: int = peso.call(b)
		return pa < pb if pa != pb else _nome(a).naturalnocasecmp_to(_nome(b)) < 0)
	return ids


func atualizar() -> void:
	if sel != "" and int(_fonte(sel_lado).get(sel, 0)) <= 0:
		sel = ""
	for lado in 2:
		_montar_grade(lado)
	_montar_topo()
	_montar_baixo()


func _montar_grade(lado: int) -> void:
	var g: Control = _grades[lado]
	for c in g.get_children():
		c.queue_free()
	_celulas[lado] = {}
	var ids := lista(lado)
	var vagas := ids.size() if lado == 0 else (maxi(Casa.capacidade(jogador), ids.size()) if filtro == "" else ids.size())
	vagas = maxi(30, ceili(vagas / 6.0) * 6)
	var cap := Casa.capacidade(jogador)
	for i in vagas:
		var p := Vector2((i % 6) * PASSO + 3, (i / 6) * PASSO + 4)
		if i < ids.size():
			_celula(g, lado, ids[i], p)
		else:
			var aberta := lado == 0 or filtro != "" or i < cap
			PecasGinasio.painel(g, Rect2(p, Vector2(CEL, CEL)), Color(0, 0, 0, 0.26 if aberta else 0.5), Color(1, 1, 1, 0.09 if aberta else 0.03), 2, 10)
			if not aberta:
				PecasGinasio.texto(g, "×", 24, Color(1, 1, 1, 0.13), Rect2(p + Vector2(0, 22), Vector2(CEL, 34)), 1)
	g.custom_minimum_size = Vector2(516, ceili(vagas / 6.0) * PASSO + 6)
	if ids.is_empty():
		var t := PecasGinasio.painel(g, Rect2(58, 142, 400, 96), Color(0, 0, 0, 0.62), Color(1, 1, 1, 0.12), 2, 14)
		PecasGinasio.texto(t, ("Nada aqui neste filtro." if filtro != "" else ("Mochila vazia." if lado == 0 else "O baú está vazio.")), 19, Color.WHITE, Rect2(10, 16, 380, 28), 1, true)
		PecasGinasio.texto(t, "Toque num item da mochila para guardar." if lado == 1 else "Toque num item do baú para pegar de volta.", 14, Color("#d8cbe8"), Rect2(10, 50, 380, 24), 1)


static func cor_da(id: String) -> Color:
	if id.begins_with("frag_"):
		var e: Dictionary = Dados.especies.get(id.substr(5), {})
		return Tema.cor_elemento(String(e.elementos[0])) if e.has("elementos") else Color("#8a7fc0")
	return {"selos": Color("#f2c14e"), "cura": Color("#ff7d9a"), "frutas": Color("#8ee06a")}.get(Colecao.categoria(id), Color("#9d8cff"))


## Desenho do item: a criatura da linha para os fragmentos, o ícone para o resto.
static func icone(pai: Control, id: String, r: Rect2) -> void:
	if id.begins_with("frag_") and Dados.especies.has(id.substr(5)):
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture = PecasGinasio.recorte(id.substr(5), 60)
		t.position = r.position
		t.size = r.size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pai.add_child(t)
		PecasGinasio.texto(pai, "◆", 17, cor_da(id).lightened(0.35), Rect2(r.position + Vector2(-6, -6), Vector2(20, 22)), 1, true)
		return
	var ic := Tema.icone_item(id, int(r.size.x))
	ic.position = r.position
	pai.add_child(ic)
	ic.set_deferred("size", r.size)


func _celula(g: Control, lado: int, id: String, p: Vector2) -> void:
	var marcada := sel == id and sel_lado == lado
	var cor := cor_da(id)
	var b := Button.new()
	b.position = p
	b.size = Vector2(CEL, CEL)
	b.pivot_offset = b.size * 0.5
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = _nome(id)
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # arrastar com o dedo em cima do item também rola
	b.add_theme_stylebox_override("normal", Tema.caixa(Color("#2b2140").lerp(cor, 0.34 if marcada else 0.14), 10, Color.WHITE if marcada else cor.darkened(0.25), 3 if marcada else 2, 2))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#2b2140").lerp(cor, 0.3), 10, cor.lightened(0.3), 3, 2))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#201830").lerp(cor, 0.3), 10, Color.WHITE, 3, 2))
	b.pressed.connect(func(): tocar(lado, id))
	g.add_child(b)
	icone(b, id, Rect2(14, 8, 52, 52))
	var q := PecasGinasio.texto(b, Tema.curto(int(_fonte(lado)[id])), 15, Color.WHITE, Rect2(4, 57, 71, 20), 2, true)
	q.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	q.add_theme_constant_override("outline_size", 6)
	_celulas[lado][id] = b


func tocar(lado: int, id: String) -> void:
	if sel == id and sel_lado == lado:
		mover(int(_fonte(lado).get(id, 0)))
		return
	sel = id
	sel_lado = lado
	Som.efeito("ui_clique")
	atualizar()


func _montar_topo() -> void:
	for c in _topo.get_children():
		c.queue_free()
	# filtros na aba da mochila
	var x := 58.0
	for f in FILTROS:
		var larg := 62.0 if f[1].length() <= 6 else 108.0
		if f[1] in ["Poções", "Frutas", "Outros"]:
			larg = 74.0
		var b := PecasGinasio.botao(_topo, f[1], Rect2(x, 92, larg, 32), func():
			filtro = f[0]
			sel = ""
			for r in _rolagens:
				r.scroll_vertical = 0
			atualizar(), false, 14)
		b.add_theme_stylebox_override("normal", Tema.caixa(Color("#f2c14e") if filtro == f[0] else Color("#4a2a1c"), 9, Color("#ffe6a0") if filtro == f[0] else Color("#8a5a38"), 2, 2))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#ffd67a") if filtro == f[0] else Color("#6a3e28"), 9, Color("#ffe6a0"), 2, 2))
		b.add_theme_color_override("font_color", Color("#3a1c08") if filtro == f[0] else Color("#ffe9cf"))
		b.add_theme_color_override("font_hover_color", Color("#3a1c08") if filtro == f[0] else Color.WHITE)
		botoes["f_" + String(f[0])] = b
		x += larg + 6
	# nome e lotação na tampa do baú
	var tem := Casa.itens_no_bau(jogador)
	var cap := Casa.capacidade(jogador)
	PecasGinasio.texto(_topo, NOMES[Casa.tipo_do_bau(jogador)], 21, Color("#ffe6a0"), Rect2(700, 62, 260, 30), 0, true)
	PecasGinasio.texto(_topo, "%d de %d lugares" % [tem, cap], 16, Color("#ff9d8a") if tem >= cap else Color.WHITE, Rect2(960, 65, 224, 26), 2, true)
	PecasGinasio.barra(_topo, Rect2(700, 98, 300, 12), clampf(float(tem) / maxi(1, cap), 0, 1), Color("#ff7a6a") if tem >= cap else Color("#f2c14e"))
	PecasGinasio.texto(_topo, "Aconchego +%d" % Casa.aconchego_do_bau(jogador), 15, Color("#ffd98a"), Rect2(1010, 92, 174, 24), 2, true)


func _montar_baixo() -> void:
	for c in _baixo.get_children():
		c.queue_free()
	var p := PecasGinasio.painel(_baixo, Rect2(18, 632, 1084, 80), Color("#1a1128", 0.96), Color("#6b4a34"), 2, 14)
	if sel == "":
		PecasGinasio.texto(p, _aviso if _aviso != "" else "Toque num item para ver para que serve e mover.", 18, _aviso_cor if _aviso != "" else Color.WHITE, Rect2(22, 12, 640, 28), 0, true)
		PecasGinasio.texto(p, "O que está no baú conta sozinho na Forja e na Cozinha. Cada lugar guarda a pilha inteira.", 14, Tema.TEXTO_SUAVE, Rect2(22, 44, 660, 24))
		var n := juntaveis().size()
		var a := PecasGinasio.botao(p, "Juntar pilhas (%d)" % n, Rect2(690, 16, 180, 48), juntar, n > 0, 16)
		a.tooltip_text = "Guarda tudo que já tem lugar no baú."
		a.disabled = n == 0
		botoes["juntar"] = a
		var m := PecasGinasio.botao(p, "Guardar materiais", Rect2(880, 16, 188, 48), materiais, true, 16)
		m.tooltip_text = "Ervas, minérios e outros materiais de ofício."
		botoes["materiais"] = m
		return
	var tem := int(_fonte(sel_lado).get(sel, 0))
	icone(p, sel, Rect2(16, 12, 56, 56))
	PecasGinasio.texto(p, "%s   ×%s" % [_nome(sel), Rotina.milhar(tem)], 19, cor_da(sel).lightened(0.35), Rect2(88, 8, 540, 28), 0, true)
	var s := TelaMochila.serve(sel) if not sel.begins_with("frag_") else "Evolui e fortalece a linha de %s. Para usar, tire do baú." % Dados.especies.get(sel.substr(5), {}).get("nome", "?")
	var l := PecasGinasio.texto(p, s, 14, Color("#e2d8f2"), Rect2(88, 37, 540, 40))
	l.max_lines_visible = 2
	var verbo := "Guardar" if sel_lado == 0 else "Pegar"
	var x := 640.0
	for q in [1, 10, tem]:
		var tudo: bool = q == tem and x > 880.0
		var b := PecasGinasio.botao(p, "%s %s" % [verbo, "tudo" if tudo else str(q)], Rect2(x, 16, 128 if not tudo else 158, 48), mover.bind(q), tudo, 17)
		b.disabled = not tudo and q > tem
		botoes["tudo" if tudo else "q%d" % q] = b
		x += 136


## Move da mochila para o baú (ou de volta) o item escolhido.
func mover(q: int) -> void:
	var id := sel
	var de := sel_lado
	var b: Button = _celulas[de].get(id)
	var origem := b.global_position if b else Vector2(640, 360)
	var foi := Casa.guardar_item(jogador, id, q) if de == 0 else Casa.retirar_item(jogador, id, q)
	if foi == 0:
		_dizer("Sem lugar livre: ponha mais baús (Loja de Móveis) ou compre o Baú Extra no Mural da Oficina." if de == 0 else "A mochila está cheia.", false)
		sel = ""
		atualizar()
		return
	_dizer("%s ×%s %s." % [_nome(id), Rotina.milhar(foi), "no baú" if de == 0 else "na mochila"], true)
	mudou.emit()
	atualizar()
	_voar(id, origem, 1 - de)


func _dizer(t: String, bom: bool) -> void:
	_aviso = t
	_aviso_cor = Tema.BOM if bom else Tema.RUIM
	Som.efeito("ui_fechar" if bom else "ui_erro")


## O item sai do lugar dele, faz um arco e cai no outro lado, que dá um pulinho.
func _voar(id: String, origem: Vector2, lado: int, atraso := 0.0) -> void:
	if not is_inside_tree():
		return
	var alvo: Vector2 = LADOS[lado] + MIOLO[lado] + Vector2(218, 170)
	var cel: Button = _celulas[lado].get(id)
	if cel:
		var y := cel.position.y
		_rolagens[lado].scroll_vertical = int(clampf(_rolagens[lado].scroll_vertical, y - 330, y))
		alvo = LADOS[lado] + MIOLO[lado] + cel.position - Vector2(0, _rolagens[lado].scroll_vertical)
	var v := Control.new()
	v.size = Vector2(CEL, CEL)
	v.pivot_offset = v.size * 0.5
	v.position = origem
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone(v, id, Rect2(12, 8, 56, 56))
	add_child(v)
	var topo := minf(origem.y, alvo.y) - 90.0
	var tw := v.create_tween()
	tw.tween_interval(atraso)
	tw.tween_method(func(k: float):
		v.position = origem.lerp(Vector2((origem.x + alvo.x) * 0.5, topo), k).lerp(Vector2((origem.x + alvo.x) * 0.5, topo).lerp(alvo, k), k)
		v.scale = Vector2.ONE * (1.0 + sin(k * PI) * 0.35)
		v.rotation = sin(k * PI) * 0.35 * (1 if lado == 1 else -1), 0.0, 1.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		v.queue_free()
		var c: Control = _caixas[lado]
		var p := c.create_tween()
		p.tween_property(c, "scale", Vector2(1.012, 0.985), 0.06)
		p.tween_property(c, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var alvo_b: Button = _celulas[lado].get(id)
		if alvo_b:
			var z := alvo_b.create_tween()
			z.tween_property(alvo_b, "scale", Vector2(1.16, 1.16), 0.07)
			z.tween_property(alvo_b, "scale", Vector2.ONE, 0.16))


## Itens da mochila que já têm lugar no baú.
func juntaveis() -> Array:
	return Casa.estado(jogador).bau.keys().filter(func(id): return int(jogador.inventario.itens.get(id, 0)) > 0)


func juntar() -> void:
	_levar(juntaveis())


func materiais() -> void:
	_levar(jogador.inventario.itens.keys().filter(func(id): return Casa.eh_material(String(id)) and int(jogador.inventario.itens[id]) > 0))


func _levar(ids: Array) -> void:
	var de := {}
	for id in ids:
		var b: Button = _celulas[0].get(id)
		if b:
			de[id] = b.global_position
	var foram: Array = []
	for id in ids:
		if Casa.guardar_item(jogador, String(id), int(jogador.inventario.itens.get(id, 0))) > 0:
			foram.append(String(id))
	var faltou := ids.size() - foram.size()
	_dizer("Nada para guardar agora." if ids.is_empty() else ("%d pilha%s no baú.%s" % [foram.size(), "" if foram.size() == 1 else "s", " %d sem lugar." % faltou if faltou > 0 else ""]), faltou == 0)
	mudou.emit()
	atualizar()
	for i in mini(8, foram.size()):
		_voar(foram[i], de.get(foram[i], Vector2(280, 330)), 1, i * 0.05)
