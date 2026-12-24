class_name TelaEvolucao
extends Control
## Aba Evolução: à esquerda, as espécies que você tem (as prontas para evoluir primeiro) com os fragmentos;
## à direita, todas as suas criaturas daquela espécie em ordem de IV, com a coroa em quem chega ao maior PM e
## o escudo em quem rende mais nas ligas com limite de PM (1.000 e 2.000). Dá para evoluir daqui mesmo.
## Feita para estábulos enormes: só monta o que cabe na página, e as contas são feitas uma vez por abertura.

signal mudou
signal ver_ficha(uid: String)

const LINHAS_PAG := 7
const CRIATURAS_PAG := 5
const CRITERIOS := ["poder", "crescente", "plena"]

var jogador: Jogador
var mundo: Node = null  # para as abas trocarem de tela
var filtro := "prontas"  # prontas | repetidas | todas
var busca := ""
var elemento := ""
var criterio := "poder"
var base := ""  # linha escolhida
var pagina := 0
var pagina_c := 0
var botoes := {}  # testes: {"evoluir_<uid>": Button, ...}
var aba: Control  # confirmação ou animação por cima (o Esc fecha primeiro)
var _travada := false  # durante a animação o Esc não fecha
var _linhas := {}
var _prontas := {}
var _melhores := {}  # base -> {"poder": uid, "crescente": uid...}
var _corpo: Control
var _lista_vis: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.985)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_recontar()
	if _prontas.is_empty():
		filtro = "todas"
	_montar_topo()
	_corpo = Control.new()
	_corpo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corpo)
	atualizar()


func _recontar() -> void:
	_linhas = Avaliacao.linhas(jogador)
	_prontas = Avaliacao.prontas(jogador)
	_melhores = {}


func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg := 0.0, forte := false, centro := true) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centro else HORIZONTAL_ALIGNMENT_LEFT
		l.clip_text = true
		l.size = Vector2(larg, tam + 8)
		l.set_deferred("size", Vector2(larg, tam + 8))
	pai.add_child(l)
	return l


func _icone(id: String, p: Vector2, tam: float, pai: Control) -> Control:
	var i := Tema.icone_item(id, int(tam))
	i.position = p
	i.size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(i)
	return i


func _bt(texto: String, acao: Callable, p: Vector2, t: Vector2, pai: Control, fonte := 14, destaque := false) -> Button:
	var b := Tema.botao(texto, acao, destaque)
	b.add_theme_font_size_override("font_size", fonte)
	b.custom_minimum_size = Vector2.ZERO
	for e in ["normal", "hover", "pressed", "disabled"]:  # margem pequena: o texto cabe e a altura obedece
		var cx: StyleBox = (b.get_theme_stylebox(e) if b.has_theme_stylebox_override(e) else Tema.obter().get_stylebox(e, "Button")).duplicate()
		cx.content_margin_left = 6
		cx.content_margin_right = 6
		cx.content_margin_top = 2
		cx.content_margin_bottom = 2
		b.add_theme_stylebox_override(e, cx)
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = p
	b.size = t
	b.set_deferred("size", t)
	pai.add_child(b)
	return b


func _arte(id: String, p: Vector2, t: Vector2, pai: Control) -> TextureRect:
	var im := TextureRect.new()  # imagem parada: leve, mesmo com muitas na tela
	im.texture = load("res://arte/criaturas/%s.png" % id)
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.position = p
	im.size = t
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(im)
	return im


# ---------------------------------------------------------------- topo (fica: a busca não perde o foco)

func _montar_topo() -> void:
	AbasCriaturas.por(self, mundo, jogador, "criaturas", "prontas")
	var campo := LineEdit.new()
	campo.placeholder_text = "Buscar espécie..."
	campo.position = Vector2(466, 54)
	campo.size = Vector2(210, 36)
	campo.clear_button_enabled = true
	campo.text_changed.connect(func(t):
		busca = t
		pagina = 0
		base = ""
		atualizar())
	add_child(campo)
	var ob := OptionButton.new()
	ob.position = Vector2(686, 54)
	ob.size = Vector2(170, 36)
	ob.focus_mode = Control.FOCUS_NONE
	ob.add_item("Todo elemento")
	var els: Array = [""]
	for b in _linhas:
		for e in Dados.especies[b].elementos:
			if not e in els:
				els.append(e)
	for e in els.slice(1):
		ob.add_item(Dados.nome_elemento(e))
	ob.item_selected.connect(func(i):
		elemento = String(els[i])
		pagina = 0
		base = ""
		atualizar())
	add_child(ob)


func _filtradas() -> Array:
	var b := busca.to_lower()
	var r: Array = []
	for id in _linhas:
		if filtro == "prontas" and not _prontas.has(id):
			continue
		if filtro == "repetidas" and _linhas[id].size() < 2:
			continue
		if elemento != "" and not Dados.linha_de(id).any(func(x): return elemento in Dados.especies[x].elementos):
			continue
		if b != "" and not Dados.linha_de(id).any(func(x): return b in String(Dados.especies[x].nome).to_lower()):
			continue
		r.append(id)
	# as prontas primeiro; em cada grupo, por nome
	var peso := func(id): return 0 if _prontas.has(id) else 1
	var pares := r.map(func(id): return [peso.call(id), String(Dados.especies[id].nome), id])
	pares.sort()
	return pares.map(func(p): return p[2])


func _teto(c: String) -> int:
	return -1 if c == "poder" else Runas.teto(c)


## uid da melhor criatura da linha em cada critério (guardado: só calcula para o que aparece).
func _melhor(id: String, c: String) -> String:
	if not _melhores.has(id):
		_melhores[id] = {}
	if not _melhores[id].has(c):
		_melhores[id][c] = (Avaliacao.ordenar(_linhas[id], _teto(c))[0] as Mistico).uid
	return _melhores[id][c]


func atualizar() -> void:
	for n in _corpo.get_children():
		n.queue_free()
	botoes = {}
	_lista_vis = _filtradas()
	if base == "" or not base in _lista_vis:
		base = String(_lista_vis[0]) if not _lista_vis.is_empty() else ""
		pagina_c = 0
	var doces := jogador.inventario.quantidade("doce_universal")
	_icone("doce_universal", Vector2(1010, 12), 34, _corpo)
	_txt("Doce Universal ×%d" % doces, 17, Color("#d9a8ff"), Vector2(1050, 16), _corpo, 0.0, true)
	_txt("%s %s de %d %s" % [Rotina.milhar(jogador.estabulo.size()), "criatura" if jogador.estabulo.size() == 1 else "criaturas", _linhas.size(), "espécie" if _linhas.size() == 1 else "espécies"], 15, Tema.TEXTO_SUAVE, Vector2(640, 20), _corpo, 330)
	var x := 28.0
	for par in [["prontas", "Prontas (%d)" % _prontas.size()], ["repetidas", "Repetidas (%d)" % _linhas.values().filter(func(l): return l.size() > 1).size()], ["todas", "Todas (%d)" % _linhas.size()]]:
		var b := _bt(par[1], func():
			filtro = par[0]
			pagina = 0
			base = ""
			atualizar(), Vector2(x, 54), Vector2(138, 36), _corpo, 14, filtro == par[0])
		botoes["filtro_" + par[0]] = b
		x += 144
	_montar_lista()
	_montar_linha()


func _painel(r: Rect2, cor: Color, fundo := Tema.PAINEL, pai: Control = null) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Tema.caixa(fundo, 14, cor, 2, 0))
	(pai if pai else _corpo).add_child(p)
	return p


func _paginador(p: Vector2, larg: float, atual: int, total: int, ir: Callable, chave: String) -> void:
	if total <= 1:
		return
	var a := _bt("◀", func(): ir.call(posmod(atual - 1, total)), p, Vector2(44, 32), _corpo, 16)
	var b := _bt("▶", func(): ir.call(posmod(atual + 1, total)), p + Vector2(larg - 44, 0), Vector2(44, 32), _corpo, 16)
	botoes[chave + "_ant"] = a
	botoes[chave + "_prox"] = b
	_txt("Página %d de %d" % [atual + 1, total], 14, Tema.TEXTO_SUAVE, p + Vector2(44, 5), _corpo, larg - 88)


# ---------------------------------------------------------------- esquerda: espécies

func _montar_lista() -> void:
	if _lista_vis.is_empty():
		var p := _painel(Rect2(28, 104, 420, 200), Tema.BORDA)
		var t := "Nenhuma espécie com esse nome." if busca != "" else ("Ninguém pronto para evoluir agora.\n\nSuba o nível e junte fragmentos: cada captura, ovo e batalha ajuda. Veja em \"Todas\" quanto falta." if filtro == "prontas" else "Nada por aqui ainda.")
		var l := _txt(t, 16, Tema.TEXTO_SUAVE, Vector2(20, 20), p)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = Vector2(380, 160)
		return
	var total := ceili(_lista_vis.size() / float(LINHAS_PAG))
	pagina = clampi(pagina, 0, total - 1)
	var y := 104.0
	for id in _lista_vis.slice(pagina * LINHAS_PAG, (pagina + 1) * LINHAS_PAG):
		_cartao_linha(String(id), Rect2(28, y, 420, 72))
		y += 77
	_paginador(Vector2(28, 650), 420, pagina, total, func(k):
		pagina = k
		base = String(_lista_vis[k * LINHAS_PAG])
		pagina_c = 0
		atualizar(), "lista")


func _cartao_linha(id: String, r: Rect2) -> void:
	var sel := id == base
	var cor := Tema.cor_elemento(Dados.especies[id].elementos[0])
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var borda := Tema.OURO if sel else (Tema.BOM.darkened(0.25) if _prontas.has(id) else cor.darkened(0.45))
	b.add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.62 if sel else 0.78), 12, borda, 3 if sel else 2, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.6), 12, Tema.OURO, 2, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.7), 12, Tema.OURO, 3, 0))
	b.pressed.connect(func():
		Som.efeito("ui_clique")
		base = id
		pagina_c = 0
		atualizar())
	_corpo.add_child(b)
	botoes["linha_" + id] = b
	var lista: Array = _linhas[id]
	_arte(id, Vector2(6, 3), Vector2(66, 66), b)
	_txt(String(Dados.especies[id].nome), 18, Tema.TEXTO, Vector2(80, 5), b, 200, true, false)
	_txt("×%d" % lista.size(), 15, cor.lightened(0.4), Vector2(80, 27), b)
	# fragmentos: barra até a próxima evolução que alguém da linha ainda pode fazer
	var tem := jogador.inventario.quantidade(Progressao.chave_fragmento(id))
	var pede := _fragmentos_pedidos(id, lista)
	if pede > 0:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = pede
		bar.value = mini(tem, pede)
		bar.position = Vector2(80, 54)
		bar.custom_minimum_size = Vector2(150, 8)
		bar.size = Vector2(150, 8)
		bar.set_deferred("size", Vector2(150, 8))
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", Tema.caixa(Color("#120e24"), 4, Color(0, 0, 0, 0), 0, 0))
		bar.add_theme_stylebox_override("fill", Tema.caixa(Tema.BOM if tem >= pede else cor, 4, Color(0, 0, 0, 0), 0, 0))
		b.add_child(bar)
		_txt("◆ %d/%d" % [tem, pede], 13, Tema.BOM if tem >= pede else Tema.TEXTO_SUAVE, Vector2(236, 47), b)
	else:
		_txt("◆ %d fragmentos" % tem, 13, Tema.TEXTO_SUAVE, Vector2(80, 47), b)
	var melhor := lista.filter(func(m): return m.uid == _melhor(id, "poder"))[0] as Mistico
	_icone("coroa_iv", Vector2(122, 28), 18, b)
	_txt("IV %d%%" % melhor.iv_porcento(), 13, Tema.OURO, Vector2(143, 28), b)
	if _prontas.has(id):
		var s := _painel(Rect2(296, 20, 112, 30), Tema.BOM, Color("#173a2a"), b)
		_txt("PRONTA!", 14, Tema.BOM, Vector2(0, 4), s, 112, true)


## Fragmentos da próxima evolução da criatura mais adiantada que ainda evolui (0 = ninguém evolui mais).
func _fragmentos_pedidos(_id: String, lista: Array) -> int:
	var r := 0
	for m in lista:
		var ev = Dados.especies[m.especie_id].get("evolucao")
		if ev is Dictionary and (r == 0 or int(ev.get("fragmentos", 0)) < r):
			r = int(ev.get("fragmentos", 0))
	return r


## A de maior poder da linha que ainda evolui e não está ocupada (null = nenhuma).
func _melhor_para_andar(lista: Array) -> Mistico:
	for m in Avaliacao.ordenar(lista):
		if Dados.especies[m.especie_id].get("evolucao") is Dictionary and jogador.onde_esta(m.uid) == "":
			return m
	return null


# ---------------------------------------------------------------- direita: as criaturas da espécie

func _montar_linha() -> void:
	if base == "":
		return
	var lista: Array = _linhas[base]
	var cor := Tema.cor_elemento(Dados.especies[base].elementos[0])
	var p := _painel(Rect2(462, 104, 790, 546), cor.darkened(0.2))
	# a linha evolutiva
	var formas: Array = Dados.linha_de(base)
	var x := 14.0
	for i in formas.size():
		var id := String(formas[i])
		if i > 0:
			var ev: Dictionary = Dados.especies[formas[i - 1]].evolucao
			_txt("Nv %d" % int(ev.get("nivel", 0)), 13, Tema.TEXTO_SUAVE, Vector2(x, 14), p, 80)
			_txt("→", 22, cor.lightened(0.3), Vector2(x, 28), p, 80)
			_txt("◆ %d" % int(ev.get("fragmentos", 0)), 13, Tema.TEXTO_SUAVE, Vector2(x, 58), p, 80)
			x += 82
		_arte(id, Vector2(x, 4), Vector2(84, 70), p)
		_txt(String(Dados.especies[id].nome), 13, Tema.TEXTO, Vector2(x - 10, 74), p, 104)
		x += 92
	var tem := jogador.inventario.quantidade(Progressao.chave_fragmento(base))
	_txt("◆ %s fragmentos" % Rotina.milhar(tem), 18, Tema.OURO, Vector2(560, 10), p, 216, true)
	_txt("PM perfeito: %s" % Rotina.milhar(Avaliacao.pm_perfeito(base)), 14, Tema.TEXTO_SUAVE, Vector2(560, 35), p, 216)
	_txt("%d no seu estábulo" % lista.size(), 14, Tema.TEXTO_SUAVE, Vector2(560, 53), p, 216)
	# Doces Universais viram fragmentos desta espécie: só quando o jogador manda
	if jogador.inventario.quantidade("doce_universal") > 0 and formas.size() > 1:
		botoes["doces"] = _bt("Trocar Doces", abrir_doces, Vector2(670, 73), Vector2(104, 22), p, 12)
	# quem anda com o mago acha fragmentos: levar a melhor da linha que ainda evolui
	if formas.size() > 1:
		var junto := jogador.buscar(jogador.companheiro_uid)
		var ja := junto != null and lista.has(junto)
		var levar := _melhor_para_andar(lista)
		if ja or levar != null:
			var quem: Mistico = junto if ja else levar
			var ba := _bt("Anda com você" if ja else "Levar junto", func():
				jogador.companheiro_uid = quem.uid
				atualizar()
				mudou.emit(), Vector2(560, 73) if botoes.has("doces") else Vector2(588, 73), Vector2(104, 22) if botoes.has("doces") else Vector2(160, 22), p, 12)
			ba.disabled = ja
			ba.tooltip_text = "%s acha 1 fragmento a cada %d casas que vocês andam. Próximo em %d." % [quem.nome_exibido(), Companheiro.passos_por_fragmento(quem), Companheiro.passos_faltando(jogador, quem)]
			botoes["levar"] = ba
	# comparar por
	_txt("Melhor para:", 15, Tema.TEXTO, Vector2(16, 104), p)
	var bx := 118.0
	for c in CRITERIOS:
		var inf := Runas.info(c)
		var b := _bt("Poder máximo" if c == "poder" else "Liga %s" % Rotina.milhar(int(inf.teto)), func():
			criterio = c
			pagina_c = 0
			atualizar(), Vector2(bx, 98), Vector2(158, 34), p, 14, criterio == c)
		b.icon = load("res://arte/itens/%s.png" % ("coroa_iv" if c == "poder" else String(inf.icone)))
		b.add_theme_constant_override("icon_max_width", 22)
		b.tooltip_text = "Quem chega ao maior PM. Bom para raids, chefes e a Liga Aberta (sem limite): o ideal é IV 15/15/15." if c == "poder" \
			else "Duelo de magos na %s (limite de %s PM). O ideal é ATQ 0, DEF 15 e HP 15." % [inf.nome, Rotina.milhar(int(inf.teto))]
		botoes["criterio_" + c] = b
		bx += 164
	botoes["guia"] = _bt("Por que ATQ 0?", abrir_guia, Vector2(bx, 98), Vector2(160, 34), p, 14)
	botoes.guia.tooltip_text = "A conta do PM explicada com uma criatura sua."
	var ord := Avaliacao.ordenar(lista, _teto(criterio))
	var total := ceili(ord.size() / float(CRIATURAS_PAG))
	pagina_c = clampi(pagina_c, 0, total - 1)
	var y := 140.0
	for i in range(pagina_c * CRIATURAS_PAG, mini(ord.size(), (pagina_c + 1) * CRIATURAS_PAG)):
		_cartao_criatura(ord[i], i, Rect2(12, y, 766, 76), p)
		y += 80
	if total > 1:
		_paginador(Vector2(462, 654), 400, pagina_c, total, func(k):
			pagina_c = k
			atualizar(), "criaturas")


func _cartao_criatura(m: Mistico, i: int, r: Rect2, pai: Control) -> void:
	var cor := Tema.cor_elemento(m.elementos[0])
	var rei: bool = m.uid == _melhor(base, "poder")
	var c_duelo := "crescente" if criterio == "poder" else criterio
	var duelista: bool = m.uid == _melhor(base, c_duelo)
	var lider := i == 0
	var p := _painel(r, Tema.OURO if lider else cor.darkened(0.45), Color("#2b2142") if lider else Tema.PAINEL_2.darkened(0.25), pai)
	_txt("%d" % (i + 1), 18, Tema.OURO if lider else Tema.TEXTO_SUAVE, Vector2(2, 24), p, 34, true)
	var a := ArteCriatura.new()
	a.animar = false
	a.position = Vector2(34, 5)
	a.size = Vector2(72, 66)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(a)
	a.de_mistico(m)
	_txt(m.nome_exibido() + m.marcas(), 16, Tema.TEXTO, Vector2(112, 4), p, 160, true, false)
	_txt("Nv %d  ·  PM %s" % [m.nivel, Rotina.milhar(m.pm())], 13, Tema.TEXTO_SUAVE, Vector2(112, 27), p, 160, false, false)
	var ix := 112.0
	if rei:
		_icone("coroa_iv", Vector2(ix, 48), 22, p)
		_txt("Maior poder", 12, Tema.OURO, Vector2(ix + 24, 50), p)
		ix += 102
	if duelista:
		_icone("escudo_duelo", Vector2(ix, 48), 22, p)
		_txt("Duelo", 12, Color("#8fd0ff"), Vector2(ix + 24, 50), p)
	if not rei and not duelista:
		var s := Avaliacao.selo(m)
		if not s.is_empty():
			_icone(String(s.icone), Vector2(ix, 48), 22, p)
			_txt(String(s.nome), 12, Color(String(s.cor)), Vector2(ix + 24, 50), p)
	# IV: três barras
	for k in 3:
		var ch: String = ["atk", "def", "hp"][k]
		var v := int(m.iv[ch])
		var by := 9.0 + k * 21
		_txt(["ATQ", "DEF", "HP"][k], 11, Tema.TEXTO_SUAVE, Vector2(282, by - 3), p)
		var fundo_b := ColorRect.new()
		fundo_b.color = Color("#120e24")
		fundo_b.position = Vector2(314, by + 2)
		fundo_b.size = Vector2(92, 9)
		fundo_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(fundo_b)
		var bar := ColorRect.new()
		bar.color = Color("#ffcf4a") if v == 15 else (Color("#5fc98a") if v >= 11 else (Color("#6f9be0") if v >= 6 else Color("#b06a78")))
		bar.position = fundo_b.position
		bar.size = Vector2(92.0 * v / 15.0, 9)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(bar)
		_txt("%d" % v, 12, Tema.TEXTO, Vector2(411, by - 4), p)
	_txt("%d%%" % m.iv_porcento(), 20, Tema.OURO if m.iv_porcento() >= 90 else Tema.TEXTO, Vector2(434, 12), p, 64, true)
	_txt("IV", 12, Tema.TEXTO_SUAVE, Vector2(434, 40), p, 64)
	# até onde chega
	if criterio == "poder":
		_txt(Rotina.milhar(Avaliacao.pm_maximo(m)), 22, Tema.OURO if lider else Tema.TEXTO, Vector2(500, 9), p, 104, true)
		_txt("PM no nível %d" % Avaliacao.nivel_max(m.especie_id), 12, Tema.TEXTO_SUAVE, Vector2(500, 40), p, 104)
	else:
		_txt("%d" % Avaliacao.nota_duelo(m, _teto(criterio)), 22, Color("#8fd0ff"), Vector2(500, 9), p, 104, true)
		_txt("nota de duelo", 12, Tema.TEXTO_SUAVE, Vector2(500, 36), p, 104)
		_txt("%sº de 4.096" % Rotina.milhar(Avaliacao.posicao(m, _teto(criterio))), 11, Tema.TEXTO_SUAVE, Vector2(500, 52), p, 104)
	# ações
	var ev := Progressao.checar_evolucao(m, jogador.inventario)
	if ev.para == "":
		_txt("Forma final", 14, Tema.TEXTO_SUAVE, Vector2(608, 10), p, 150)
	elif ev.pode:
		var b := _bt("Evoluir", func(): pedir_evolucao(m), Vector2(608, 5), Vector2(150, 36), p, 14, true)
		b.tooltip_text = "PM %s → %s" % [Rotina.milhar(m.pm()), Rotina.milhar(Avaliacao.pm_se_evoluir(m))]
		botoes["evoluir_" + m.uid] = b
	else:
		for k in ev.faltando.size():
			_txt(("Falta " if k == 0 else "e mais ") + String(ev.faltando[k]), 12, Tema.TEXTO_SUAVE, Vector2(604, 4 + k * 17 + (9 if ev.faltando.size() == 1 else 0)), p, 158)
	botoes["ficha_" + m.uid] = _bt("Ver ficha", func(): ver_ficha.emit(m.uid), Vector2(608, 45), Vector2(150, 26), p, 12)


# ---------------------------------------------------------------- evoluir

## Fecha a confirmação, se estiver aberta (o Esc do mundo pergunta antes de fechar a tela).
func fechar_aba() -> bool:
	if _travada:
		return true
	if not is_instance_valid(aba) or aba.is_queued_for_deletion():
		return false
	aba.queue_free()
	aba = null
	return true


func _nova_aba(escuro := 0.8) -> Control:
	fechar_aba()
	aba = Control.new()
	aba.z_index = 20
	aba.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aba.mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.05, escuro)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aba.add_child(f)
	add_child(aba)
	return aba


## A explicação do 0/15/15, com as melhores desta linha no exemplo.
func abrir_guia() -> void:
	fechar_aba()
	var g := TelaGuiaIV.new()
	g.jogador = jogador
	g.liga = "crescente" if criterio == "poder" else criterio
	g.lista = Avaliacao.ordenar(_linhas.get(base, []), _teto(criterio)).slice(0, 3)
	g.z_index = 20
	g.fechou.connect(fechar_aba)
	aba = g
	add_child(aba)


## Troca de Doces Universais por fragmentos da linha escolhida.
func abrir_doces() -> void:
	fechar_aba()
	var t := TrocaDoce.new()
	t.jogador = jogador
	t.especie_id = base
	t.pede = _fragmentos_pedidos(base, _linhas[base])
	t.trocou.connect(func(_g):
		_recontar()
		atualizar()
		mudou.emit())
	aba = t
	add_child(t)


## Há outra criatura na mesma forma com IV melhor? Então pergunta antes de gastar os fragmentos.
func pedir_evolucao(m: Mistico) -> void:
	var rivais: Array = _linhas[base].filter(func(x): return x.especie_id == m.especie_id)
	var top: Mistico = Avaliacao.ordenar(rivais, _teto(criterio))[0]
	if top == m or is_equal_approx(Avaliacao.valor(top, _teto(criterio)), Avaliacao.valor(m, _teto(criterio))):
		evoluir(m)
		return
	var a := _nova_aba()
	var p := _painel(Rect2(310, 150, 660, 400), Tema.OURO, Tema.PAINEL, a)
	_txt("Espere! Outra tem IV melhor", 26, Tema.OURO, Vector2(0, 16), p, 660, true)
	_txt("Os fragmentos são da espécie: quem evoluir gasta.", 15, Tema.TEXTO_SUAVE, Vector2(0, 54), p, 660)
	for k in 2:
		var q: Mistico = [m, top][k]
		var c := _painel(Rect2(24 + k * 312, 88, 300, 226), Tema.BORDA if k == 0 else Tema.OURO, Tema.PAINEL_2, p)
		_txt("Você escolheu" if k == 0 else "A melhor", 14, Tema.TEXTO_SUAVE if k == 0 else Tema.OURO, Vector2(0, 8), c, 300, true)
		_arte(q.especie_id, Vector2(90, 30), Vector2(120, 100), c)
		_txt("%s  ·  Nv %d" % [q.nome_exibido() + q.marcas(), q.nivel], 16, Tema.TEXTO, Vector2(0, 132), c, 300, true)
		_txt("ATQ %d  ·  DEF %d  ·  HP %d  ·  IV %d%%" % [q.iv.atk, q.iv.def, q.iv.hp, q.iv_porcento()], 13, Tema.TEXTO_SUAVE, Vector2(0, 158), c, 300)
		_txt("Chega a %s de PM" % Rotina.milhar(Avaliacao.pm_maximo(q)) if criterio == "poder" else "Nota de duelo %d" % Avaliacao.nota_duelo(q, _teto(criterio)), 17, Tema.OURO if k == 1 else Tema.TEXTO, Vector2(0, 184), c, 300, true)
	botoes["mesmo_assim"] = _bt("Evoluir a que escolhi", func():
		fechar_aba()
		evoluir(m), Vector2(24, 334), Vector2(200, 44), p, 15)
	_bt("Cancelar", func(): fechar_aba(), Vector2(232, 334), Vector2(120, 44), p, 15)
	if Progressao.checar_evolucao(top, jogador.inventario).pode:
		botoes["evoluir_melhor"] = _bt("Evoluir a melhor", func():
			fechar_aba()
			evoluir(top), Vector2(360, 334), Vector2(276, 44), p, 16, true)
	else:
		_txt("A melhor ainda precisa de: " + ", ".join(Progressao.checar_evolucao(top, jogador.inventario).faltando), 13, Tema.TEXTO_SUAVE, Vector2(360, 346), p, 276)


## Evolui e mostra a cena: a forma antiga vira luz e a nova aparece com o PM de antes e depois.
func evoluir(m: Mistico) -> bool:
	var id_antes := m.especie_id
	var nome_antes := m.nome
	var pm_antes := m.pm()
	if not Progressao.evoluir(m, jogador.inventario):
		return false
	var xp_txt := Colecao.ao_evoluir(jogador, m.especie_id)
	_recontar()
	mudou.emit()
	Som.efeito("evolucao")
	var a := _nova_aba(0.94)
	_travada = true
	var cor := Tema.cor_elemento(m.elementos[0])
	var raios := Control.new()
	raios.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raios.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t0 := Time.get_ticks_msec()
	raios.draw.connect(func():
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var c := Vector2(640, 300)
		for i in 16:
			var ang := t * 0.35 + TAU * i / 16.0
			raios.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(ang - 0.07) * 900, c + Vector2.from_angle(ang + 0.07) * 900]), Color(cor, minf(0.13, t * 0.1)))
		for i in 40:
			var fase := fposmod(t * 0.5 + i * 0.137, 1.0)
			var ang := i * 2.4
			raios.draw_circle(c + Vector2.from_angle(ang) * (320.0 * (1.0 - fase) if t < 1.3 else 420.0 * fase), 2.0 + i % 3, Color(cor.lightened(0.5), sin(fase * PI) * 0.8)))
	a.add_child(raios)
	var pulso := create_tween().set_loops()
	pulso.tween_callback(raios.queue_redraw)
	pulso.tween_interval(0.016)
	raios.tree_exiting.connect(func(): pulso.kill())
	var arte := ArteCriatura.new()
	arte.position = Vector2(470, 140)
	arte.size = Vector2(340, 320)
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_child(arte)
	arte.de_mistico(m)
	arte.especie_id = id_antes
	var titulo := _txt("%s está evoluindo..." % nome_antes, 28, Color.WHITE, Vector2(0, 60), a, 1280, true)
	var brilho := ColorRect.new()
	brilho.color = Color(1, 1, 1, 0)
	brilho.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_child(brilho)
	var tempos: Array = AnimAcao.evoluir(arte)
	var tw := a.create_tween()
	tw.tween_interval(float(tempos[0]) - 0.25)
	tw.tween_property(brilho, "color:a", 1.0, 0.25)
	tw.tween_callback(func():
		arte.de_mistico(m)
		Som.jingle("evolucao_jingle")
		Som.voz_de(m, 2.0)
		titulo.text = "%s evoluiu para %s!" % [nome_antes, m.nome]
		titulo.add_theme_color_override("font_color", Tema.OURO)
		_txt("PM %s  →  %s" % [Rotina.milhar(pm_antes), Rotina.milhar(m.pm())], 30, Tema.TEXTO, Vector2(0, 480), a, 1280, true)
		_txt("Chega a %s de PM no nível %d" % [Rotina.milhar(Avaliacao.pm_maximo(m)), Avaliacao.nivel_max(m.especie_id)], 17, cor.lightened(0.45), Vector2(0, 526), a, 1280)
		_txt("  ·  ".join(xp_txt), 15, Tema.TEXTO_SUAVE, Vector2(0, 556), a, 1280)
		botoes["continuar"] = _bt("Continuar", func():
			_travada = false
			fechar_aba()
			atualizar(), Vector2(540, 604), Vector2(200, 48), a, 18, true)
		brilho.move_to_front())
	tw.tween_property(brilho, "color:a", 0.0, 0.6)
	tw.tween_callback(func(): _travada = false)
	return true
