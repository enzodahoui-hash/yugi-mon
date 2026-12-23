class_name TelaGuiaIV
extends Control
## "Por que ATQ 0 é melhor nas ligas com limite?": a conta do PM explicada com uma criatura do próprio jogador.
## À esquerda, quanto cada atributo encarece o PM; no meio, a mesma criatura com 0/15/15, 15/15/15 e o IV dela
## entrando na liga; embaixo, quando o ATQ 0 não é a melhor escolha.

signal fechou

const VERDE := Color("#6fe0a0")
const AZUL := Color("#8fd0ff")
const VERMELHO := Color("#ff8a8a")

var jogador: Jogador
var lista: Array = []  # criaturas para o exemplo (o time)
var indice := 0
var liga := "crescente"
var botoes := {}  # testes
var _t := 0.0
var _corpo: Control
var _barras: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.obter()
	if lista.is_empty() and jogador:
		lista = jogador.time() if not jogador.time().is_empty() else jogador.estabulo.slice(0, 3)
	var fundo := ColorRect.new()
	fundo.color = Color("#120d26")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_corpo = Control.new()
	_corpo.size = Vector2(1280, 720)
	add_child(_corpo)
	_montar()


func _process(dt: float) -> void:
	_t += dt
	var k := ease(clampf(_t / 0.6, 0.0, 1.0), 0.35)
	for b in _barras:
		if is_instance_valid(b[0]):
			b[0].size.x = maxf(1.0, float(b[1]) * k)


func _montar() -> void:
	for c in _corpo.get_children():
		c.queue_free()
	_barras = []
	botoes = {}
	_t = 0.0
	_txt("Por que ATQ 0 é melhor nas ligas com limite?", 28, Tema.OURO, Vector2(40, 16), 900, true, _corpo, false)
	_txt("O limite prende o PM. Quem gasta menos PM com ataque sobra com nível, defesa e vida.", 16, Tema.TEXTO, Vector2(40, 54), 900, false, _corpo, false)
	var f := Tema.botao("Fechar [Esc]", func(): fechou.emit())
	f.position = Vector2(1090, 22)
	f.custom_minimum_size = Vector2(150, 44)
	_corpo.add_child(f)
	botoes["fechar"] = f
	_conta()
	_exemplo()
	_excecoes()


func _txt(s: String, tam: int, c: Color, p: Vector2, larg: float, forte := false, pai: Control = null, centro := true, linhas := 1) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centro else HORIZONTAL_ALIGNMENT_LEFT
	if linhas > 1:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.clip_text = true
	var t := Vector2(larg, (tam + 7) * linhas)
	l.size = t
	l.set_deferred("size", t)
	(pai if pai else _corpo).add_child(l)
	return l


func _quadro(r: Rect2, cor: Color, fundo := Color("#1b1536")) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Tema.caixa(fundo, 14, cor, 2, 0))
	_corpo.add_child(p)
	return p


func _barra(pai: Control, p: Vector2, larg: float, cheio: float, cor: Color, alt := 14.0) -> void:
	var f := ColorRect.new()
	f.color = Color("#0c0819")
	f.position = p
	f.size = Vector2(larg, alt)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(f)
	var b := ColorRect.new()
	b.color = cor
	b.position = p
	b.size = Vector2(1, alt)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(b)
	_barras.append([b, larg * clampf(cheio, 0.0, 1.0)])


# ---------------------------------------------------------------- a conta do PM

func _conta() -> void:
	var p := _quadro(Rect2(40, 92, 330, 400), Color("#4a3f7a"))
	_txt("A conta do PM", 20, Tema.OURO, Vector2(0, 12), 330, true, p)
	_txt("PM = ATQ × √(DEF × HP)", 21, Color.WHITE, Vector2(0, 46), 330, true, p)
	_txt("O ATQ entra inteiro. DEF e HP entram debaixo da raiz, então custam a metade.", 15, Tema.TEXTO_SUAVE, Vector2(20, 82), 290, false, p, true, 3)
	_txt("Subir 10% de cada um aumenta o PM em:", 14, Tema.TEXTO, Vector2(0, 160), 330, false, p)
	var y := 190.0
	for l in [["ATQ", 0.10, VERMELHO, "10%"], ["DEF", sqrt(1.1) - 1.0, VERDE, "4,9%"], ["HP", sqrt(1.1) - 1.0, VERDE, "4,9%"]]:
		_txt(l[0], 16, Tema.TEXTO, Vector2(18, y - 4), 50, true, p, false)
		_barra(p, Vector2(70, y), 170, float(l[1]) / 0.10, l[2], 16)
		_txt(l[3], 16, l[2], Vector2(248, y - 4), 66, true, p, false)
		y += 32
	_txt("Na luta é diferente: ATQ, DEF e HP valem o mesmo. Com o PM preso, compensa ter o que custa menos.", 15, AZUL, Vector2(18, 300), 294, false, p, true, 4)


# ---------------------------------------------------------------- o exemplo vivo

func _exemplo() -> void:
	var p := _quadro(Rect2(386, 92, 854, 400), Tema.OURO.darkened(0.25))
	if lista.is_empty():
		_txt("Capture uma criatura para ver o exemplo com ela.", 18, Tema.TEXTO_SUAVE, Vector2(0, 180), 854, false, p)
		return
	indice = posmod(indice, lista.size())
	var m: Mistico = lista[indice]
	var id := Avaliacao.forma_final(m.especie_id)
	var teto := Runas.teto(liga)
	# quem é o exemplo
	var im := TextureRect.new()
	im.texture = load("res://arte/criaturas/%s.png" % id)
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.position = Vector2(26, 66)
	im.size = Vector2(150, 150)
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(im)
	_txt(String(Dados.especies[id].nome), 19, Tema.TEXTO, Vector2(6, 218), 190, true, p)
	_txt("forma final, nível máximo %d" % Avaliacao.nivel_max(id), 12, Tema.TEXTO_SUAVE, Vector2(6, 244), 190, false, p)
	if lista.size() > 1:
		var b := Tema.botao("Outra criatura", func():
			indice += 1
			_montar())
		b.position = Vector2(26, 272)
		b.custom_minimum_size = Vector2(150, 36)
		b.add_theme_font_size_override("font_size", 14)
		p.add_child(b)
		botoes["outra"] = b
	# ligas
	var x := 214.0
	for l in Runas.ordem():
		var inf := Runas.info(l)
		var b := Tema.botao(Rotina.milhar(int(inf.teto)) if int(inf.teto) > 0 else "Sem limite", func():
			liga = l
			_montar(), liga == l)
		b.position = Vector2(x, 14)
		b.custom_minimum_size = Vector2(198, 40)
		b.icon = load("res://arte/itens/%s.png" % inf.icone)
		b.add_theme_constant_override("icon_max_width", 26)
		p.add_child(b)
		botoes["liga_" + String(l)] = b
		x += 208
	# três colunas: 0/15/15, 15/15/15 e a sua
	var casos := [["ATQ 0", {"atk": 0, "def": 15, "hp": 15}], ["Tudo 15", {"atk": 15, "def": 15, "hp": 15}], ["A sua", m.iv]]
	var dados: Array = []
	var maior := {"nivel": 0.0, "atk": 0.0, "def": 0.0, "hp": 0.0, "forca": 0.0}
	for c in casos:
		var d := Avaliacao.no_teto(id, c[1], teto)
		d["forca"] = Avaliacao.forca(id, c[1], teto)
		dados.append(d)
		for k in maior:
			maior[k] = maxf(maior[k], float(d[k]))
	var campea := 0 if dados[0].forca >= dados[1].forca else 1
	for i in 3:
		var cx := 214.0 + i * 208.0
		var venceu := i == campea
		var q := Panel.new()
		q.position = Vector2(cx, 66)
		q.size = Vector2(198, 262)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.add_theme_stylebox_override("panel", Tema.caixa(Color("#2c2350") if venceu else Color("#150f2a"), 12, Tema.OURO if venceu else Color("#3a3160"), 2 if venceu else 1, 0))
		p.add_child(q)
		var iv: Dictionary = casos[i][1]
		_txt(casos[i][0], 17, Tema.OURO if venceu else Tema.TEXTO, Vector2(0, 8), 198, true, q)
		_txt("%d / %d / %d" % [int(iv.atk), int(iv.def), int(iv.hp)], 18, Color.WHITE, Vector2(0, 32), 198, true, q)
		var d: Dictionary = dados[i]
		var y := 66.0
		for l in [["Nível", "nivel", AZUL], ["ATQ", "atk", VERMELHO], ["DEF", "def", VERDE], ["HP", "hp", VERDE]]:
			var v := float(d[l[1]])
			_txt(l[0], 13, Tema.TEXTO_SUAVE, Vector2(12, y - 3), 44, false, q, false)
			# a barra começa em 80% do maior: a diferença é pequena e precisa aparecer
			_barra(q, Vector2(56, y + 1), 84, 0.12 + 0.88 * clampf((v / float(maior[l[1]]) - 0.8) / 0.2, 0.0, 1.0), l[2], 11)
			_txt(("%.1f" % v).replace(".", ",") if l[1] == "nivel" else "%d" % roundi(v), 14, Tema.TEXTO, Vector2(146, y - 4), 48, true, q, false)
			y += 27
		_txt("PM %s" % Rotina.milhar(int(d.pm)), 14, Tema.TEXTO_SUAVE, Vector2(0, y + 2), 198, false, q)
		_txt("Força na luta", 13, Tema.TEXTO_SUAVE, Vector2(0, y + 26), 198, false, q)
		_txt("%d%%" % roundi(100.0 * float(d.forca) / float(dados[campea].forca)), 24, Tema.OURO if venceu else Tema.TEXTO, Vector2(0, y + 42), 198, true, q)
	var a: Dictionary = dados[0]
	var b2: Dictionary = dados[1]
	var frase := ""
	if teto > 0:
		frase = "Com %s de PM, a de ATQ 0 sobe até o nível %s e a de tudo 15 para no %s. Ela bate %d%% mais fraco, mas aguenta %d%% mais dano." % [Rotina.milhar(teto),
			("%.1f" % float(a.nivel)).replace(".", ","), ("%.1f" % float(b2.nivel)).replace(".", ","),
			roundi((1.0 - float(a.atk) / float(b2.atk)) * 100), roundi((float(a.def) * float(a.hp) / (float(b2.def) * float(b2.hp)) - 1.0) * 100)]
	else:
		frase = "Sem limite, as duas chegam ao nível máximo com a mesma DEF e HP. Aí só falta ataque para a de ATQ 0: a melhor é a 15/15/15."
	_txt(frase, 17, Color.WHITE, Vector2(30, 340), 794, true, p, true, 2)


# ---------------------------------------------------------------- quando não vale

func _excecoes() -> void:
	_txt("Quando ATQ 0 não é o melhor", 19, VERMELHO, Vector2(40, 504), 600, true, _corpo, false)
	var itens := [
		["runa_livre", "Liga Aberta", "Sem limite de PM, vence o máximo de tudo: 15/15/15."],
		["escudo_duelo", "Raids, chefes e mato", "Não têm limite. Derrubar rápido vale mais: prefira ATQ alto."],
		["botas_vento", "Empate de velocidade", "Se as duas têm a mesma velocidade, age antes quem tem mais ATQ."],
		["evolucao_espiral", "Ainda abaixo do limite", "O IV só decide quando ela bate no teto. Antes disso, suba de nível e evolua."],
	]
	for i in itens.size():
		var p := _quadro(Rect2(40 + i * 302, 536, 292, 150), Color("#4a3f7a"))
		if ResourceLoader.exists("res://arte/itens/%s.png" % itens[i][0]):
			var ic := Tema.icone_item(itens[i][0], 40)
			ic.position = Vector2(12, 10)
			ic.size = Vector2(40, 40)
			p.add_child(ic)
		_txt(itens[i][1], 16, Tema.OURO, Vector2(58, 18), 228, true, p, false)
		_txt(itens[i][2], 15, Tema.TEXTO, Vector2(14, 58), 264, false, p, false, 4)
