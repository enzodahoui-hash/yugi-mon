class_name TelaColecao
extends Control
## Criaturas ▸ Minhas criaturas (27/12, pedido do dono: "não é organizada e clara, quero poder descartar"): junta as antigas
## abas Time e Todas. À esquerda, uma página de cartas sem rolagem; à direita, o time e o que fazer com a criatura tocada.
## Busca, ordem e um botão Filtros em cima. "Descartar várias" troca a direita pelo descarte e as cartas viram marcáveis.
## O álbum de espécies em sombra fica no Bestiário. Regras do descarte em core/bolsa.gd.

var jogador: Jogador
var mundo: Node = null  # o mundo (para saber os reinos abertos); pode ser nulo nos testes

static var ordem_guardada := "poder"  # a ordem escolhida vale enquanto o jogo está aberto

var busca := ""
var uma_por_especie := false
var btn_uma: Button
var ordem := "poder"
var elemento := ""
var raridade := ""
var so_favoritos := false
var so_cintilantes := false
var so_extraordinarias := false
var so_lendarias := false

const COLUNAS := 5
const POR_PAGINA := 15  # só a página vira nó: com 1.500 criaturas a tela abre na hora
const CARTA := Vector2(166, 174)
var pagina := 0
var sel: Mistico          # a criatura tocada
var trocando := false     # time cheio: esperando tocar em quem sai
var descartando := false
var so_marcadas := false
var marcadas := {}        # Mistico -> true
var botoes := {}          # testes
var cartas := {}          # testes: uid -> Button
var janela: JanelaSim
var recado := ""
var recado_ruim := false

var _filtro_antes := ""
var _campo: LineEdit
var _grade: Control
var _direita: Control
var _filtros: Control
var _btn_filtros: Button
var _ordem_btn: OptionButton
var _ordem_antes := "poder"  # a que volta ao sair do descarte
var _btn_varias: Button
var _contagem: Label
var _pag_txt: Label
var _pag_ant: Button
var _pag_prox: Button
var _msg: Label
var _sub: Control = null  # tela por cima (criatura ou expedição)

const ORDENS := [["poder", "Mais fortes"], ["fracas", "Mais fracas"], ["iv", "Maior IV"], ["nivel", "Maior nível"], ["recente", "Mais recentes"], ["nome", "Nome (A a Z)"], ["numero", "Nº do Bestiário"]]
const RARIDADES := [["", "Todas"], ["comum", "Comum"], ["incomum", "Incomum"], ["rara", "Rara"], ["epica", "Épica"], ["lendaria", "Lendária"], ["mitica", "Mítica"]]
const ELEMENTOS := ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano", "metal", "eletrico", "fantasma", "dragao", "neutro"]
const RAPIDAS := [["ate50", "IV até 50%", 50], ["ate70", "IV até 70%", 70], ["ate89", "Todas as fracas", 89]]
const VERMELHO := Color("#ff7a6a")


func _ready() -> void:
	Dados.garantir()
	size = Vector2(1280, 720)
	theme = Tema.obter()
	ordem = ordem_guardada
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color("#150f2b")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	AbasCriaturas.por(self, mundo, jogador, "criaturas", "todas")
	_contagem = PecasGinasio.texto(self, "", 16, Tema.TEXTO_SUAVE, Rect2(660, 14, 270, 24), 1)
	# expedição e mochila
	var x := 950.0
	for par in [["expedicao", "Expedição", abrir_expedicao], ["bau_madeira", "Mochila", abrir_mochila]]:
		var b := PecasGinasio.botao(self, par[1], Rect2(x, 3, 149, 42), par[2], false, 16)
		b.icon = load("res://arte/itens/%s.png" % par[0])
		b.add_theme_constant_override("icon_max_width", 24)
		x += 157
	# uma linha só: buscar, ordem, filtros e uma de cada
	_campo = LineEdit.new()
	_campo.name = "BuscaCriaturas"
	_campo.placeholder_text = "Buscar por nome…"
	_campo.clear_button_enabled = true
	_campo.position = Vector2(24, 56)
	_campo.size = Vector2(250, 44)
	_campo.text_changed.connect(func(t: String):
		busca = t.strip_edges()
		atualizar())
	add_child(_campo)
	var ob := OptionButton.new()
	_ordem_btn = ob
	for o in ORDENS:
		ob.add_item(o[1])
	ob.position = Vector2(282, 56)
	ob.custom_minimum_size = Vector2(196, 44)
	ob.focus_mode = Control.FOCUS_NONE
	ob.tooltip_text = "Em que ordem mostrar"
	ob.item_selected.connect(func(i):
		ordem = ORDENS[i][0]
		if not descartando:
			ordem_guardada = ordem
		atualizar())
	add_child(ob)
	_btn_filtros = PecasGinasio.botao(self, "Filtros", Rect2(486, 56, 150, 44), _abrir_filtros, false, 16)
	btn_uma = PecasGinasio.botao(self, "Uma de cada espécie", Rect2(644, 56, 244, 44), func(): pass, false, 16)
	btn_uma.toggle_mode = true
	btn_uma.tooltip_text = "Esconde as repetidas: fica só a mais forte de cada espécie"
	btn_uma.toggled.connect(func(on):
		uma_por_especie = on
		atualizar())
	_grade = Control.new()
	_grade.position = Vector2(24, 112)
	_grade.size = Vector2(864, 540)
	_grade.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_grade)
	_direita = Control.new()
	_direita.position = Vector2(904, 56)
	_direita.size = Vector2(352, 596)
	add_child(_direita)
	# embaixo: descartar várias, recado e páginas
	_btn_varias = PecasGinasio.botao(self, "Descartar várias", Rect2(24, 664, 230, 44), func(): modo_descarte(not descartando), false, 16)
	_pag_ant = PecasGinasio.botao(self, "◀", Rect2(620, 664, 56, 44), func(): _mudar_pagina(-1), false, 16)
	_pag_txt = PecasGinasio.texto(self, "", 15, Tema.TEXTO_SUAVE, Rect2(680, 675, 148, 24), 1)
	_pag_prox = PecasGinasio.botao(self, "▶", Rect2(832, 664, 56, 44), func(): _mudar_pagina(1), false, 16)
	_msg = PecasGinasio.texto(self, "", 15, Tema.BOM, Rect2(266, 664, 346, 44), 0)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var t := jogador.time()
	sel = t[0] if not t.is_empty() else null
	atualizar()


## A roda do mouse passa as páginas.
func _gui_input(ev: InputEvent) -> void:
	if _sub == null and ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_mudar_pagina(-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		accept_event()


func _mudar_pagina(d: int) -> void:
	pagina += d
	atualizar()


func dizer(t: String, ruim := false) -> void:
	recado = t
	recado_ruim = ruim
	_msg.text = t
	_msg.add_theme_color_override("font_color", VERMELHO if ruim else Tema.BOM)


# ================================================================ lista de Místicos

## Poder mostrado na carta: o PM (já junta ATK, DEF, HP e nível).
static func poder(m: Mistico) -> int:
	return m.pm()


func filtrados() -> Array:
	var r: Array = []
	for m in jogador.estabulo:
		if not Bolsa.bate_nome(m, busca):
			continue
		if elemento != "" and not elemento in m.elementos:
			continue
		if raridade != "" and m.raridade != raridade:
			continue
		if so_favoritos and not m.favorito:
			continue
		if so_cintilantes and not m.cintilante:
			continue
		if so_lendarias and not m.raridade in Dados.LENDARIAS:
			continue
		if so_extraordinarias and Extraordinaria.grau(m) < 2:
			continue
		if so_marcadas and not marcadas.has(m):
			continue
		r.append(m)
	if uma_por_especie:
		r = Bolsa.mais_forte_de_cada(r)
	match ordem:
		"poder":
			r.sort_custom(func(a, b): return a.pm() > b.pm())
		"fracas":
			r.sort_custom(func(a, b): return a.pm() < b.pm())
		"iv":
			r.sort_custom(func(a, b): return a.iv_porcento() > b.iv_porcento() if a.iv_porcento() != b.iv_porcento() else a.pm() > b.pm())
		"nivel":
			r.sort_custom(func(a, b): return a.nivel > b.nivel if a.nivel != b.nivel else a.pm() > b.pm())
		"recente":
			r.reverse()
		"nome":
			r.sort_custom(func(a, b): return a.nome_exibido().naturalnocasecmp_to(b.nome_exibido()) < 0)
		"numero":
			var num := TelaBestiario.ordem_bestiario()
			r.sort_custom(func(a, b): return num.find(a.especie_id) < num.find(b.especie_id))
	return r


## Quantos filtros do botão Filtros estão ligados.
func filtros_ligados() -> int:
	return [elemento != "", raridade != "", so_favoritos, so_cintilantes, so_lendarias, so_extraordinarias].count(true)


func limpar_filtros() -> void:
	elemento = ""
	raridade = ""
	so_favoritos = false
	so_cintilantes = false
	so_lendarias = false
	so_extraordinarias = false


func atualizar() -> void:
	_ordem_btn.select(ORDENS.map(func(o): return o[0]).find(ordem))
	_contagem.text = "Bolsa: %d de %d" % [jogador.estabulo.size(), Bolsa.limite(jogador)]
	_contagem.add_theme_color_override("font_color", Tema.RUIM if Bolsa.cheia(jogador) else Tema.TEXTO_SUAVE)
	if sel != null and not sel in jogador.estabulo:
		sel = null
	var n_f := filtros_ligados()
	_btn_filtros.text = "Filtros (%d)" % n_f if n_f > 0 else "Filtros"
	_aceso(_btn_filtros, n_f > 0)
	_aceso(btn_uma, uma_por_especie)
	_btn_varias.text = "Sair do descarte" if descartando else "Descartar várias"
	var filtro := str([busca, ordem, elemento, raridade, so_favoritos, so_cintilantes, so_lendarias, so_extraordinarias, uma_por_especie, so_marcadas, descartando])
	if filtro != _filtro_antes:  # filtro novo começa da primeira página
		pagina = 0
		_filtro_antes = filtro
	for c in _grade.get_children():
		_grade.remove_child(c)
		c.queue_free()
	cartas = {}
	var lista := filtrados()
	var n := maxi(1, ceili(lista.size() / float(POR_PAGINA)))
	pagina = clampi(pagina, 0, n - 1)
	_pag_txt.text = "Página %d de %d" % [pagina + 1, n]
	_pag_ant.disabled = pagina == 0
	_pag_prox.disabled = pagina >= n - 1
	for x in [_pag_ant, _pag_prox, _pag_txt]:
		x.visible = n > 1
	var uso := Bolsa._em_uso(jogador) if descartando else ""
	var i := 0
	for m in lista.slice(pagina * POR_PAGINA, (pagina + 1) * POR_PAGINA):
		var b := _carta(m, uso)
		b.position = Vector2((i % COLUNAS) * (CARTA.x + 8.5), (i / COLUNAS) * (CARTA.y + 9))
		cartas[m.uid] = b
		i += 1
	if lista.is_empty():
		var v := PecasGinasio.painel(_grade, Rect2(0, 0, 864, 540), Color("#1d1636"), Tema.BORDA, 2)
		PecasGinasio.texto(v, "Nenhuma criatura marcada." if so_marcadas else "Nenhuma criatura com esses filtros.", 21, Color.WHITE, Rect2(40, 210, 784, 32), 1, true)
		PecasGinasio.botao(v, "Mostrar todas", Rect2(322, 260, 220, 48), func():
			limpar_filtros()
			so_marcadas = false
			busca = ""
			_campo.text = ""
			btn_uma.set_pressed_no_signal(false)
			uma_por_especie = false
			atualizar(), true, 17)
	_montar_direita()


static func _aceso(b: Button, on: bool) -> void:
	for e in ["normal", "pressed", "hover"]:
		if on:
			b.add_theme_stylebox_override(e, Tema.caixa(Color("#7b45d6"), 12, Tema.OURO, 2))
		else:
			b.remove_theme_stylebox_override(e)


func _carta(m: Mistico, uso: String) -> Button:
	var no_time: int = jogador.time_ids.find(m.uid)
	var preso := Bolsa.motivo_ficar(jogador, m, uso) if descartando else ""
	var vai: bool = descartando and marcadas.has(m)
	var cor := Tema.cor_elemento(String(m.elementos[0]) if not m.elementos.is_empty() else "")
	var borda := cor.darkened(0.2)
	var larg := 2
	if vai:
		borda = VERMELHO
		larg = 4
	elif not descartando and m == sel:
		borda = Color.WHITE
		larg = 4
	elif no_time >= 0:
		borda = Tema.OURO
		larg = 3
	var b := Button.new()
	b.size = CARTA
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var chao := Color("#3a1c33") if vai else Tema.PAINEL_2.lerp(cor, 0.12)
	b.add_theme_stylebox_override("normal", Tema.caixa(chao, 12, borda, larg, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(chao.lightened(0.08), 12, borda.lightened(0.2), maxi(3, larg), 4))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL, 12, borda, maxi(3, larg), 4))
	b.pressed.connect(tocar.bind(m))
	_grade.add_child(b)
	PecasGinasio.criatura(b, m, Rect2(25, 26, 116, 88))
	PecasGinasio.texto(b, str(poder(m)), 21, Tema.OURO, Rect2(9, 3, 80, 28), 0, true)
	PecasGinasio.texto(b, "IV %d%%" % m.iv_porcento(), 15, TelaDescarte.cor_iv(m.iv_porcento()), Rect2(84, 7, 73, 22), 2, true)
	if m.favorito:
		PecasGinasio.texto(b, "★", 19, Tema.OURO, Rect2(9, 30, 24, 24), 0, true)
	if m.cintilante:
		PecasGinasio.texto(b, "✦", 19, Color("#ff9df2") if m.prismatica() else Color("#8fe8ff"), Rect2(133, 30, 24, 24), 2, true)
	PecasGinasio.texto(b, m.nome_exibido(), 16, Color.WHITE, Rect2(6, 113, 154, 23), 1, true).clip_text = true
	# a última linha diz uma coisa só, a mais importante agora
	var fora := uid_fora(m.uid)
	var linha := ""
	var cl := Tema.TEXTO_SUAVE
	if descartando:
		linha = "Vai sair" if vai else (preso if preso != "" else "Toque para marcar")
		cl = Color("#ffb3a8") if vai else Tema.TEXTO_SUAVE
	elif no_time >= 0:
		linha = "%dº do time" % (no_time + 1)
		cl = Tema.OURO
	elif fora != "":
		linha = fora
		cl = Color("#ffb3a8")
	elif m.caido():
		linha = "Caída"
		cl = Color("#ffb3a8")
	if linha != "":
		PecasGinasio.texto(b, linha, 14, cl, Rect2(6, 141, 154, 22), 1, vai)
	else:
		PecasGinasio.texto(b, "Nv %d" % m.nivel, 15, Tema.TEXTO_SUAVE, Rect2(12, 141, 60, 22), 0)
		var selo := SeloRaridade.criar(m.raridade, 11)
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(selo)
		_a_direita(selo, CARTA.x - 9, 140)
	if vai:
		var x := PecasGinasio.painel(b, Rect2(69, 52, 34, 34), Color("#c93a3a"), Color.WHITE, 2, 17)
		PecasGinasio.texto(x, "✕", 18, Color.WHITE, Rect2(0, 4, 34, 26), 1, true)
	elif preso != "":
		b.modulate = Color(1, 1, 1, 0.5)
	return b


## Encosta o selo na borda direita, seja qual for a largura do nome da raridade.
static func _a_direita(c: Control, x: float, y: float) -> void:
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.position = Vector2(x, y)
	c.offset_right = x


## Toque numa carta: no descarte marca ou desmarca; senão escolhe, e o segundo toque na mesma abre a ficha.
func tocar(m: Mistico) -> void:
	Som.efeito("ui_clique")
	if descartando:
		var por := Bolsa.motivo_ficar(jogador, m)
		if por != "":
			dizer("%s fica: %s." % [m.nome_exibido(), por.to_lower()], true)
		elif marcadas.has(m):
			marcadas.erase(m)
			dizer("")
		else:
			marcadas[m] = true
			dizer("")
		atualizar()
		return
	if m == sel and not trocando:
		abrir_criatura(m)
		return
	sel = m
	trocando = false
	dizer("")
	atualizar()


# ================================================================ à direita: o time e a criatura tocada

func _montar_direita() -> void:
	for c in _direita.get_children():
		_direita.remove_child(c)
		c.queue_free()
	botoes = {}
	if descartando:
		_lado_descarte()
	else:
		_lado_time()
		_lado_escolhida()


func _lado_time() -> void:
	var p := PecasGinasio.painel(_direita, Rect2(0, 0, 352, 300), Color("#1f1740"), VERMELHO if trocando else Tema.BORDA, 3 if trocando else 2)
	PecasGinasio.texto(p, "Quem sai?" if trocando else "Seu time", 20, Tema.OURO, Rect2(16, 9, 190, 28), 0, true)
	botoes["auto"] = PecasGinasio.botao(p, "Cancelar" if trocando else "Os 3 mais fortes", Rect2(180, 5, 162, 42), func():
		if trocando:
			trocando = false
		else:
			jogador.time_automatico()
			dizer("Time montado com os 3 mais fortes.")
		atualizar(), false, 14)
	var time := jogador.time()
	for i in 3:
		var y := 52 + i * 81
		var q := PecasGinasio.painel(p, Rect2(10, y, 332, 74), Color("#2a2052") if i < time.size() else Color("#1b1436"), Color(Tema.OURO, 0.8) if i == 0 and i < time.size() else Tema.BORDA, 2, 12)
		if i >= time.size():
			PecasGinasio.texto(q, "Vaga livre", 16, Tema.TEXTO_SUAVE, Rect2(0, 24, 332, 26), 1)
			continue
		var m: Mistico = time[i]
		q.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not trocando:
				sel = m
				atualizar.call_deferred())
		q.mouse_filter = Control.MOUSE_FILTER_STOP
		PecasGinasio.criatura(q, m, Rect2(6, 6, 66, 62))
		PecasGinasio.texto(q, m.nome_exibido(), 16, Color.WHITE, Rect2(78, 5, 136, 23), 0, true).clip_text = true
		PecasGinasio.texto(q, "PM %d" % m.pm(), 15, Tema.OURO, Rect2(78, 27, 136, 21), 0)
		PecasGinasio.texto(q, "Entra primeiro" if i == 0 else "%dº da fila" % (i + 1), 14, Tema.TEXTO_SUAVE, Rect2(78, 47, 136, 20), 0)
		if trocando:
			botoes["sai_%d" % i] = PecasGinasio.botao(q, "Sai esta", Rect2(222, 15, 102, 44), func(): _trocar(m), true, 15)
			continue
		if i > 0:
			var f := PecasGinasio.botao(q, "1º", Rect2(214, 15, 44, 44), func():
				jogador.por_na_frente(m.uid)
				atualizar(), false, 15)
			f.tooltip_text = "Entrar primeiro na luta"
			botoes["frente_%d" % i] = f
		var tirar := PecasGinasio.botao(q, "Tirar", Rect2(262, 15, 64, 44), func(): _time(m), false, 14)
		tirar.disabled = time.size() <= 1
		botoes["tirar_%d" % i] = tirar


func _lado_escolhida() -> void:
	var p := PecasGinasio.painel(_direita, Rect2(0, 310, 352, 286), Color("#1f1740"), Tema.BORDA, 2)
	if sel == null:
		PecasGinasio.texto(p, "Toque numa criatura", 20, Tema.OURO, Rect2(16, 100, 320, 28), 1, true)
		PecasGinasio.texto(p, "Aqui aparece o que fazer com ela.", 15, Tema.TEXTO_SUAVE, Rect2(16, 130, 320, 24), 1)
		return
	var m := sel
	PecasGinasio.criatura(p, m, Rect2(8, 10, 112, 104), true)
	PecasGinasio.texto(p, m.nome_exibido(), 20, Color.WHITE, Rect2(126, 8, 216, 28), 0, true).clip_text = true
	PecasGinasio.texto(p, "PM %d  ·  Nv %d" % [m.pm(), m.nivel], 15, Tema.OURO, Rect2(126, 36, 216, 22), 0)
	PecasGinasio.texto(p, "IV %d%%" % m.iv_porcento(), 15, TelaDescarte.cor_iv(m.iv_porcento()), Rect2(126, 57, 90, 22), 0, true)
	var selo := SeloRaridade.criar(m.raridade, 12)
	p.add_child(selo)
	_a_direita(selo, 340, 57)
	var els := HBoxContainer.new()
	els.add_theme_constant_override("separation", 4)
	els.position = Vector2(126, 84)
	p.add_child(els)
	for e in m.elementos:
		els.add_child(Tema.etiqueta_elemento(e))
	var fora := uid_fora(m.uid)
	var no_time: bool = m.uid in jogador.time_ids
	var bt := PecasGinasio.botao(p, "Tirar do time" if no_time else (fora if fora != "" else "Pôr no time"), Rect2(12, 124, 328, 48), func(): _time(m), true, 18)
	bt.disabled = (fora != "" and not no_time) or (no_time and jogador.time_ids.size() <= 1)
	botoes["time"] = bt
	botoes["ficha"] = PecasGinasio.botao(p, "Ver ficha", Rect2(12, 178, 160, 46), func(): abrir_criatura(m), false, 16)
	botoes["favorita"] = PecasGinasio.botao(p, "★ Favorita" if m.favorito else "Favoritar", Rect2(180, 178, 160, 46), func():
		m.favorito = not m.favorito
		dizer("%s agora é favorita: não pode ser descartada." % m.nome_exibido() if m.favorito else "%s deixou de ser favorita." % m.nome_exibido())
		atualizar(), false, 16)
	_aceso(botoes.favorita, m.favorito)
	var por := Bolsa.motivo_ficar(jogador, m)
	var d := PecasGinasio.botao(p, "Descartar" if por == "" else "Não dá para descartar: %s" % por.to_lower(), Rect2(12, 230, 328, 46), func(): pedir_descarte([m]), false, 16 if por == "" else 13)
	d.disabled = por != ""
	if por == "":
		d.add_theme_color_override("font_color", Color("#ffb3a8"))
		d.add_theme_stylebox_override("normal", Tema.caixa(Color("#3a1c33"), 12, Color("#a84a4a"), 2))
	botoes["descartar"] = d


func _time(m: Mistico) -> void:
	if not m.uid in jogador.time_ids and jogador.time_ids.size() >= 3 and uid_fora(m.uid) == "":
		trocando = true
		sel = m
		dizer("")
		atualizar()
		return
	var estava: bool = m.uid in jogador.time_ids
	var e := jogador.alternar_time(m.uid)
	dizer(e if e != "" else ("%s saiu do time." if estava else "%s entrou no time.") % m.nome_exibido(), e != "")
	atualizar()


func _trocar(sai: Mistico) -> void:
	var e := jogador.trocar_no_time(sai.uid, sel.uid)
	trocando = false
	dizer(e if e != "" else "%s entrou no lugar de %s." % [sel.nome_exibido(), sai.nome_exibido()], e != "")
	atualizar()


# ================================================================ descarte

func modo_descarte(on: bool) -> void:
	if on != descartando:  # no descarte, as mais fracas primeiro; ao sair, a ordem de antes
		if on:
			_ordem_antes = ordem
		ordem = "fracas" if on else _ordem_antes
	descartando = on
	trocando = false
	so_marcadas = false
	marcadas.clear()
	dizer("")
	atualizar()


## Marca de uma vez as repetidas fracas (Bolsa.fracas) e mostra só elas, para conferir antes.
func marcar_fracas(iv_max: int) -> void:
	marcadas.clear()
	for x in Bolsa.fracas(jogador, iv_max):
		marcadas[x.m] = true
	limpar_filtros()
	busca = ""
	_campo.text = ""
	uma_por_especie = false
	btn_uma.set_pressed_no_signal(false)
	so_marcadas = not marcadas.is_empty()
	dizer("Confira: estas saem. Toque numa para ela ficar." if so_marcadas else "Nenhuma repetida fraca nessa faixa.")
	atualizar()


static func _texto_premio(p: Dictionary) -> Array:
	var r := [["po_arcano", "%s de Pó Arcano" % Rotina.milhar(int(p.po))], ["evolucao_espiral", "%s fragmentos das espécies" % Rotina.milhar(int(p.total))]]
	r.append(["doce_universal", "%d Doce%s Universa%s" % [p.doces, "" if int(p.doces) == 1 else "s", "l" if int(p.doces) == 1 else "is"]])
	return r


func _lado_descarte() -> void:
	var vao: Array = marcadas.keys()
	var p := PecasGinasio.painel(_direita, Rect2(0, 0, 352, 440), Color("#2a1630"), Color("#a84a4a"), 2)
	PecasGinasio.texto(p, "Descartar criaturas", 20, Color("#ffb3a8"), Rect2(16, 9, 320, 28), 0, true)
	PecasGinasio.texto(p, "Toque nas cartas ou marque de uma vez:", 14, Tema.TEXTO_SUAVE, Rect2(16, 38, 322, 22), 0)
	var y := 64.0
	for r in RAPIDAS:
		var n := Bolsa.fracas(jogador, int(r[2])).size()
		var b := PecasGinasio.botao(p, "Repetidas com %s (%d)" % [r[1], n] if r[0] != "ate89" else "Todas as repetidas fracas (%d)" % n, Rect2(12, y, 328, 42), marcar_fracas.bind(int(r[2])), false, 15)
		b.disabled = n == 0
		botoes[r[0]] = b
		y += 47
	PecasGinasio.texto(p, "Sempre ficam a mais forte e a de melhor IV.", 14, Tema.TEXTO_SUAVE, Rect2(16, 206, 322, 22), 0)
	PecasGinasio.texto(p, "Você recebe", 16, Tema.OURO, Rect2(16, 236, 200, 24), 0, true)
	y = 264.0
	for l in _texto_premio(Bolsa.premio(jogador, vao)):
		var ic := Tema.icone_item(l[0], 28)
		ic.position = Vector2(16, y)
		p.add_child(ic)
		PecasGinasio.texto(p, l[1], 16, Color.WHITE if not vao.is_empty() else Tema.TEXTO_SUAVE, Rect2(54, y + 2, 288, 24))
		y += 32
	var ver := PecasGinasio.botao(p, "Ver todas" if so_marcadas else "Ver marcadas", Rect2(180, 232, 160, 30), func():
		so_marcadas = not so_marcadas
		atualizar(), false, 14)
	for e in ["normal", "hover", "pressed", "disabled"]:  # baixo: divide a linha com o título
		var cx: StyleBox = ver.get_theme_stylebox(e).duplicate()
		cx.content_margin_top = 2
		cx.content_margin_bottom = 2
		ver.add_theme_stylebox_override(e, cx)
	ver.disabled = vao.is_empty() and not so_marcadas
	botoes["ver"] = ver
	var d := PecasGinasio.botao(p, "Descartar %d" % vao.size() if not vao.is_empty() else "Nenhuma marcada", Rect2(12, 370, 328, 58), func(): pedir_descarte(marcadas.keys()), true, 20)
	d.disabled = vao.is_empty()
	if not vao.is_empty():
		d.add_theme_stylebox_override("normal", Tema.caixa(Color("#b53a3a"), 14, Color("#ffb3a8"), 2))
		d.add_theme_stylebox_override("hover", Tema.caixa(Color("#cf4a4a"), 14, Color.WHITE, 2))
	botoes["descartar"] = d
	# tamanho da bolsa
	var q := PecasGinasio.painel(_direita, Rect2(0, 450, 352, 146), Color("#1f1740"), Tema.BORDA, 2)
	var tem := jogador.estabulo.size()
	var cabe := Bolsa.limite(jogador)
	PecasGinasio.texto(q, "Bolsa: %d de %d lugares" % [tem, cabe], 16, Color.WHITE, Rect2(16, 10, 320, 24), 0, true)
	PecasGinasio.barra(q, Rect2(16, 38, 320, 12), clampf(float(tem) / cabe, 0, 1), VERMELHO if tem >= cabe else (Tema.OURO if tem > cabe * 0.85 else Tema.BOM))
	var pc := Bolsa.preco(jogador)
	var am := PecasGinasio.botao(q, "+%d lugares por %d Lumes" % [int(Bolsa.cfg().lumes.lugares), pc] if pc > 0 else "Todas as ampliações feitas", Rect2(12, 60, 328, 44), func():
		var e := Bolsa.ampliar(jogador)
		dizer(e if e != "" else "Bolsa ampliada para %d lugares!" % Bolsa.limite(jogador), e != "")
		Som.efeito("ui_erro" if e != "" else "conquista")
		atualizar(), false, 16)
	am.disabled = pc == 0 or Ginasios.lumes(jogador) < pc
	botoes["ampliar"] = am
	PecasGinasio.texto(q, "Você tem %d Lumes (vêm dos ginásios)." % Ginasios.lumes(jogador), 14, Tema.TEXTO_SUAVE, Rect2(16, 112, 324, 22), 0)


func pedir_descarte(lista: Array) -> void:
	if lista.is_empty():
		return
	var pr: Array = _texto_premio(Bolsa.premio(jogador, lista)).map(func(l): return l[1])
	if String(pr[2]).begins_with("0 "):
		pr.pop_back()
	var boas: int = lista.filter(func(m): return m.iv_porcento() >= 90).size()
	var txt := "Você recebe %s. Não dá para desfazer." % " e ".join(pr) if pr.size() == 2 else "Você recebe %s, %s e %s. Não dá para desfazer." % pr
	if boas > 0:
		txt += "\nAtenção: %s" % ("ela tem IV de 90% ou mais." if lista.size() == 1 else "%d com IV de 90%% ou mais." % boas)
	janela = JanelaSim.pedir(self, "Descartar %s?" % (lista[0].nome_exibido() if lista.size() == 1 else "%d criaturas" % lista.size()), txt, "Descartar", _descartar.bind(lista))


func _descartar(lista: Array) -> void:
	var p := Bolsa.descartar(jogador, lista)
	marcadas.clear()
	so_marcadas = false
	Som.efeito("conquista")
	dizer("%d descartada%s: +%s Pó e +%d fragmentos%s." % [p.quantas, "" if int(p.quantas) == 1 else "s", Rotina.milhar(int(p.po)), p.total,
			", +%d Doces" % p.doces if int(p.doces) > 0 else ""])
	if mundo and mundo.has_method("_atualizar_hud"):
		mundo._atualizar_hud()
	atualizar()


# ================================================================ filtros

func _abrir_filtros() -> void:
	if is_instance_valid(_filtros):
		_fechar_filtros()
		return
	_filtros = Control.new()
	_filtros.size = Vector2(1280, 720)
	_filtros.mouse_filter = Control.MOUSE_FILTER_STOP  # tocar fora fecha
	_filtros.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_fechar_filtros())
	add_child(_filtros)
	_montar_filtros()


func _fechar_filtros() -> void:
	if is_instance_valid(_filtros):
		_filtros.queue_free()
	_filtros = null


func _montar_filtros() -> void:
	for c in _filtros.get_children():
		c.queue_free()
	var p := PecasGinasio.painel(_filtros, Rect2(24, 106, 864, 372), Color("#241a48"), Tema.OURO, 2)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var mudar := func(f: Callable):
		f.call()
		atualizar()
		_montar_filtros.call_deferred()
	PecasGinasio.texto(p, "Tipo", 17, Tema.OURO, Rect2(20, 12, 200, 26), 0, true)
	var i := 0
	for el in [""] + ELEMENTOS:
		var e: String = el
		_ficha_filtro(p, "Todos" if e == "" else Dados.nome_elemento(e), Rect2(18 + (i % 7) * 119, 42 + (i / 7) * 50, 113, 44), elemento == e, Tema.OURO if e == "" else Tema.cor_elemento(e),
				mudar.bind(func(): elemento = e))
		i += 1
	PecasGinasio.texto(p, "Raridade", 17, Tema.OURO, Rect2(20, 148, 200, 26), 0, true)
	i = 0
	for r in RARIDADES:
		var id: String = r[0]
		_ficha_filtro(p, r[1], Rect2(18 + i * 119, 178, 113, 44), raridade == id, Tema.OURO if id == "" else SeloRaridade.cor(id), mudar.bind(func(): raridade = id))
		i += 1
	PecasGinasio.texto(p, "Mostrar só", 17, Tema.OURO, Rect2(20, 234, 200, 26), 0, true)
	i = 0
	for f in [["so_favoritos", "★ Favoritas"], ["so_cintilantes", "✦ Cintilantes"], ["so_lendarias", "Lendárias e míticas"], ["so_extraordinarias", "Extraordinárias"]]:
		var k: String = f[0]
		_ficha_filtro(p, f[1], Rect2(18 + i * 209, 264, 201, 44), bool(get(k)), Tema.OURO, mudar.bind(func(): set(k, not bool(get(k)))))
		i += 1
	PecasGinasio.texto(p, "%s criatura%s no filtro" % [Rotina.milhar(filtrados().size()), "" if filtrados().size() == 1 else "s"], 16, Color.WHITE, Rect2(20, 328, 300, 26), 0)
	PecasGinasio.botao(p, "Limpar", Rect2(560, 318, 136, 44), mudar.bind(limpar_filtros), false, 16)
	PecasGinasio.botao(p, "Pronto", Rect2(708, 318, 136, 44), _fechar_filtros, true, 16)


func _ficha_filtro(pai: Control, t: String, r: Rect2, on: bool, cor: Color, acao: Callable) -> void:
	var b := PecasGinasio.botao(pai, t, r, acao, false, 15)
	b.set_meta("filtro", t)
	b.add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.35) if on else cor.darkened(0.75), 11, Color.WHITE if on else cor.darkened(0.25), 3 if on else 2, 6))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.45), 11, cor, 3, 6))
	b.add_theme_color_override("font_color", Color.WHITE if on else cor.lightened(0.35))


## Onde está o Místico, se não está disponível (expedição, aprendiz ou serviço).
func uid_fora(uid: String) -> String:
	return jogador.onde_esta(uid)


func abrir_criatura(m: Mistico) -> void:
	var cena: Control = load("res://scenes/criatura.tscn").instantiate()
	cena.jogador = jogador
	cena.indice = jogador.estabulo.find(m)
	_abrir_sub(cena)  # a faixa de baixo da ficha é livre para os botões de voltar


func _abrir_sub(cena: Control, onde := Vector2(930, 666)) -> void:
	if _sub:
		_sub.queue_free()
	_sub = cena
	add_child(cena)
	var voltar := Tema.botao("Voltar às Criaturas", func():
		cena.queue_free()
		_sub = null
		atualizar())
	voltar.position = onde
	cena.add_child(voltar)


## A Mochila é uma tela só: a mesma da tecla B.
func abrir_mochila() -> void:
	if mundo and mundo.has_method("abrir_mochila"):
		var m := mundo
		m._fechar_modal(self)
		m.abrir_mochila()
		return
	var t := TelaMochila.new()
	t.jogador = jogador
	_abrir_sub(t)


# ================================================================ expedição (K7)

func reinos_abertos() -> Array:
	if mundo and mundo.has_method("_destinos_viagem"):
		return mundo._destinos_viagem().filter(func(d): return d.aberto)
	return [{"id": "reino_inicial", "tema": "", "nome": "Reino de Ozne", "aberto": true}]


func abrir_expedicao() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.75)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(240, 70)
	p.size = Vector2(800, 560)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 20))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(Tema.icone_item("expedicao", 56))
	h.add_child(Tema.label("Expedição", 30, Tema.OURO, true))
	v.add_child(h)
	var cfg: Dictionary = Colecao.dados().expedicao
	var expl := Tema.label("Mande um Místico batedor para um reino aberto. Enquanto o jogo estiver FECHADO, ele encontra 1 Místico comum ou incomum a cada %d min (até %d horas). Ao voltar ao jogo, cada um gasta 1 selo da mochila (o padrão primeiro) com a chance normal do selo. Expedição não dá XP." % [int(cfg.intervalo_min), int(cfg.max_horas)], 15, Tema.TEXTO_SUAVE)
	expl.autowrap_mode = TextServer.AUTOWRAP_WORD
	expl.custom_minimum_size = Vector2(740, 0)
	v.add_child(expl)
	if Colecao.expedicao_ativa(jogador):
		var bt := jogador.buscar(String(jogador.expedicao.batedor))
		var reino := String(jogador.expedicao.get("reino", ""))
		v.add_child(Tema.label("%s está explorando: %s." % [bt.nome_exibido(), "Reino de Ozne" if reino == "" else String(Dados.reinos.reinos.get(reino, {}).get("nome", reino))], 18, Tema.BOM))
		v.add_child(Tema.botao("Chamar o batedor de volta", func():
			Colecao.encerrar_expedicao(jogador)
			raiz.queue_free()
			_sub = null
			dizer("O batedor voltou para casa.")
			atualizar(), true))
	else:
		v.add_child(Tema.label("Batedor:", 17))
		var ob := OptionButton.new()
		var uids: Array = []
		var lista := jogador.estabulo.duplicate()
		lista.sort_custom(func(a, b): return a.pm() > b.pm())
		for m in lista:
			if Aprendizes.com_quem(jogador, m.uid) != "" or Guilda.em_servico(jogador, m.uid) or Ginasios.defendendo(jogador, m.uid):
				continue
			uids.append(m.uid)
			ob.add_item("%s  ·  Nv %d%s" % [m.nome_exibido(), m.nivel, "  (time)" if m.uid in jogador.time_ids else ""])
		v.add_child(ob)
		v.add_child(Tema.label("Reino:", 17))
		var orr := OptionButton.new()
		var reinos := reinos_abertos()
		for d in reinos:
			orr.add_item(String(d.nome))
		v.add_child(orr)
		var aviso := Tema.label("", 15, Tema.RUIM)
		v.add_child(aviso)
		v.add_child(Tema.botao("Mandar em expedição", func():
			if uids.is_empty():
				aviso.text = "Você não tem Místicos livres."
				return
			var r := Colecao.iniciar_expedicao(jogador, uids[ob.selected], String(reinos[orr.selected].tema))
			if r != "":
				aviso.text = r
				return
			raiz.queue_free()
			_sub = null
			dizer("Expedição a caminho! Feche o jogo e volte depois.")
			atualizar(), true))
	_abrir_sub(raiz)
