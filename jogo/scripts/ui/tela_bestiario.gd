class_name TelaBestiario
extends Control
## Bestiário (refeito em 29/12): todas as espécies, por linha evolutiva, em páginas de 24, com a ficha à direita.
## Uma linha só de controles: busca, situação (Todas, Tenho, Faltam, Só evoluir) e o botão Filtros. O quadro dos filtros
## mostra quanto falta em cada tipo, raridade e grupo; a faixa de baixo mostra o mesmo para o que está na tela.
## Espécies ainda sem arte aparecem com o placeholder da ArteCriatura ("?").

var mundo: Node = null  # para a aba Rastreio
var jogador: Jogador = null
## Galerias de teste: mostra tudo revelado, sem a coleção em sombra (Fase M).
var revelar_tudo := false
var busca := ""
var situacao := "todas"
var tipo := ""
var raridade := ""
var grupo := ""  # "lutador", "inseto" ou "festa"
var pagina := 0
var selecionado := ""

var _ordem: Array = []  # ids na ordem do bestiário (linha por linha)
var _estado := {}  # id -> "nunca", "vista" ou "capturada" (contado uma vez, ao abrir)
var _antes := {}  # id -> a forma de que ela evolui
var _grade: Control
var _detalhe: VBoxContainer
var _contagem: Label
var _faixa: Control
var _botoes_situacao := {}
var _btn_filtros: Button
var _filtros: Control
var _campo: LineEdit
var _pag_ant: Button
var _pag_prox: Button
var _pag_txt: Label

const COLUNAS := 6
const POR_PAGINA := 24
const SITUACOES := [["todas", "Todas"], ["tenho", "Tenho"], ["faltam", "Faltam"], ["evoluir", "Só evoluir"]]
const TIPOS := ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano", "metal", "eletrico", "fantasma", "dragao", "neutro"]
const RARIDADES := ["comum", "incomum", "rara", "epica", "lendaria", "mitica"]
const GRUPOS := [["lutador", "Lutadores"], ["inseto", "Insetos"], ["festa", "Festas"]]
const NOME_CLASSE := {"dragao": "Dragão", "lutador": "Lutador", "inseto": "Inseto"}


func _ready() -> void:
	Dados.garantir()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # ocupa a tela toda, no modal ou sozinha
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.97)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	# desenho ainda não aprovado pelo dono: só aparece para quem já tem a criatura
	_ordem = ordem_bestiario().filter(func(id): return not Dados.especies[id].has("arte_pendente") or ArteCriatura.estado_especie(_quem(), id) != "nunca")

	for id in Dados.especies:
		var ev = Dados.especies[id].get("evolucao")
		if ev is Dictionary:
			_antes[String(ev.para)] = id
	for id in _ordem:
		_estado[id] = ArteCriatura.estado_especie(_quem(), id)

	AbasCriaturas.por(self, mundo, jogador, "bestiario", "especies")
	_contagem = PecasGinasio.texto(self, "", 15, Tema.TEXTO_SUAVE, Rect2(520, 14, 304, 24), 2)
	_contagem.mouse_filter = Control.MOUSE_FILTER_PASS
	_campo = LineEdit.new()
	_campo.placeholder_text = "Buscar por nome…"
	_campo.clear_button_enabled = true
	_campo.position = Vector2(24, 56)
	_campo.size = Vector2(212, 44)
	_campo.text_changed.connect(func(t: String):
		busca = t.strip_edges()
		pagina = 0
		atualizar())
	add_child(_campo)
	var x := 244.0
	for f in SITUACOES:
		var chave: String = f[0]
		var larg := 116.0 if chave == "evoluir" else 94.0
		_botoes_situacao[chave] = PecasGinasio.botao(self, f[1], Rect2(x, 56, larg, 44), func():
			situacao = chave
			pagina = 0
			atualizar(), false, 16)
		x += larg + 6
	_btn_filtros = PecasGinasio.botao(self, "Filtros", Rect2(x + 2, 56, 824 - x - 2, 44), _abrir_filtros, false, 16)
	_faixa = Control.new()
	_faixa.position = Vector2(24, 108)
	_faixa.size = Vector2(800, 44)
	add_child(_faixa)
	_grade = Control.new()
	_grade.position = Vector2(24, 160)
	_grade.size = Vector2(800, 494)
	_grade.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_grade)
	PecasGinasio.texto(self, "●", 15, Tema.BOM, Rect2(26, 675, 20, 24))
	PecasGinasio.texto(self, "você tem", 15, Tema.TEXTO_SUAVE, Rect2(46, 675, 90, 24))
	PecasGinasio.texto(self, "●", 15, Tema.OURO, Rect2(136, 675, 20, 24))
	PecasGinasio.texto(self, "já viu", 15, Tema.TEXTO_SUAVE, Rect2(156, 675, 90, 24))
	_pag_ant = PecasGinasio.botao(self, "◀", Rect2(556, 664, 56, 44), func(): _mudar_pagina(-1), false, 16)
	_pag_txt = PecasGinasio.texto(self, "", 15, Tema.TEXTO_SUAVE, Rect2(616, 675, 148, 24), 1)
	_pag_prox = PecasGinasio.botao(self, "▶", Rect2(768, 664, 56, 44), func(): _mudar_pagina(1), false, 16)

	var painel := PanelContainer.new()
	painel.position = Vector2(836, 20)
	painel.size = Vector2(424, 632)
	painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.BORDA, 2, 14))
	add_child(painel)
	_detalhe = VBoxContainer.new()
	_detalhe.add_theme_constant_override("separation", 6)
	painel.add_child(_detalhe)

	selecionado = _ordem[0] if not _ordem.is_empty() else ""
	atualizar()


## Rodinha do mouse sobre a lista vira a página.
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.position.x < 830:
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_mudar_pagina(1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_mudar_pagina(-1)


func _mudar_pagina(d: int) -> void:
	var p := clampi(pagina + d, 0, _paginas() - 1)
	if p != pagina:
		pagina = p
		atualizar()


## Ordem do bestiário: cada primeira forma seguida das evoluções, na ordem do especies.json.
static func ordem_bestiario() -> Array:
	Dados.garantir()
	var r: Array = []
	for id in Dados.especies:
		if Progressao.especie_base(id) != id:
			continue
		var atual: String = id
		while atual != "" and not atual in r:
			r.append(atual)
			var ev = Dados.especies[atual].get("evolucao")
			atual = String(ev.para) if ev is Dictionary and Dados.especies.has(ev.para) else ""
	for id in Dados.especies:  # segurança: nada fica de fora
		if not id in r:
			r.append(id)
	return r


## `f`: um tipo, uma raridade ou um grupo; vazio passa sempre.
static func passa_filtro(id: String, f: String) -> bool:
	var e: Dictionary = Dados.especies[id]
	if f == "":
		return true
	if f in RARIDADES:
		return e.raridade == f
	match f:
		"lutador", "inseto":
			return String(e.get("classe", "")) == f
		"festa":
			return Festas.eh_da_festa(id)
		_:
			return f in e.elementos


## O que os filtros do quadro deixam passar, sem olhar a busca nem a situação.
func _do_quadro() -> Array:
	return _ordem.filter(func(id): return passa_filtro(id, tipo) and passa_filtro(id, raridade) and passa_filtro(id, grupo))


## Só falta evoluir: o jogador não tem esta forma, mas tem a de antes.
func so_evoluir(id: String) -> bool:
	return _estado[id] != "capturada" and _antes.has(id) and _estado.get(_antes[id], "nunca") == "capturada"


func ids_filtrados() -> Array:
	var alvo := TelaMochila._simples(busca)
	return _do_quadro().filter(func(id):
		if alvo != "" and (_estado[id] == "nunca" or not (alvo in TelaMochila._simples(String(Dados.especies[id].nome)) or String(id).begins_with(alvo))):
			return false  # nome de quem nunca foi vista não se entrega
		match situacao:
			"tenho":
				return _estado[id] == "capturada"
			"faltam":
				return _estado[id] != "capturada"
			"evoluir":
				return so_evoluir(id)
		return true)


## [quantas tem, quantas são]. As de festa só contam para quem já pegou, como na conquista do Bestiário.
func contar(ids: Array) -> Array:
	var tem := 0
	var total := 0
	for id in ids:
		if _estado[id] == "capturada":
			tem += 1
			total += 1
		elif not Dados.especies[id].has("festa"):
			total += 1
	return [tem, total]


## Troca para um filtro só (um tipo, uma raridade, um grupo ou "todos") e limpa o resto.
func mudar_filtro(f: String) -> void:
	limpar_filtros()
	if f in RARIDADES:
		raridade = f
	elif f in TIPOS:
		tipo = f
	elif f != "todos":
		grupo = f
	atualizar()


func limpar_filtros() -> void:
	tipo = ""
	raridade = ""
	grupo = ""
	busca = ""
	situacao = "todas"
	pagina = 0
	if _campo:
		_campo.text = ""


func filtros_ligados() -> int:
	return int(tipo != "") + int(raridade != "") + int(grupo != "")


func _paginas() -> int:
	return maxi(1, ceili(ids_filtrados().size() / float(POR_PAGINA)))


## Refaz as cartas, a faixa e os botões. O campo de busca nunca é refeito, para o cursor não sair.
func atualizar() -> void:
	var ids := ids_filtrados()
	var paginas := maxi(1, ceili(ids.size() / float(POR_PAGINA)))
	pagina = clampi(pagina, 0, paginas - 1)
	for k in _botoes_situacao:
		TelaColecao._aceso(_botoes_situacao[k], k == situacao)
	var n := filtros_ligados()
	_btn_filtros.text = "Filtros (%d)" % n if n > 0 else "Filtros"
	TelaColecao._aceso(_btn_filtros, n > 0)
	for c in _grade.get_children():
		_grade.remove_child(c)
		c.queue_free()
	var desta := ids.slice(pagina * POR_PAGINA, (pagina + 1) * POR_PAGINA)
	for i in desta.size():
		var b := _cartao(desta[i])
		b.position = Vector2((i % COLUNAS) * 134, (i / COLUNAS) * 124)
		_grade.add_child(b)
	if ids.is_empty():
		_vazio()
	_pag_ant.visible = paginas > 1
	_pag_prox.visible = paginas > 1
	_pag_txt.visible = paginas > 1
	_pag_ant.disabled = pagina == 0
	_pag_prox.disabled = pagina == paginas - 1
	_pag_txt.text = "Página %d de %d" % [pagina + 1, paginas]
	_montar_faixa()
	if jogador:
		_contagem.text = "★ %d cintilante%s  ·  Maestria %d" % [_cintilantes("cintilantes_capturados", ""), "" if _cintilantes("cintilantes_capturados", "") == 1 else "s", Maestria.total(jogador)]
		_contagem.tooltip_text = "Cintilantes capturados (você já viu %d). Maestria: graus somados de todas as espécies" % _cintilantes("cintilantes_vistos", "")
	if not selecionado in desta and not desta.is_empty():
		selecionado = desta[0]
		_ouvir = false
	mostrar(selecionado)


func _vazio() -> void:
	var t := "Nenhuma espécie com esses filtros."
	if situacao == "evoluir":
		t = "Nenhuma falta só evoluir por aqui. Capture mais espécies!"
	elif situacao == "faltam" and busca == "":
		t = "Completo! Você tem todas daqui."
	PecasGinasio.texto(_grade, t, 20, Color.WHITE, Rect2(0, 180, 800, 32), 1, true)
	PecasGinasio.botao(_grade, "Limpar filtros", Rect2(310, 226, 180, 46), func():
		limpar_filtros()
		atualizar(), true, 16)


## O nome do que está filtrado: "Bestiário inteiro", "Fogo", "Fogo, Raras".
func nome_do_filtro() -> String:
	var partes: Array = []
	if tipo != "":
		partes.append(Dados.nome_elemento(tipo))
	if raridade != "":
		partes.append(SeloRaridade.nome(raridade))
	for g in GRUPOS:
		if g[0] == grupo:
			partes.append(g[1])
	return "Bestiário inteiro" if partes.is_empty() else ", ".join(partes)


## A faixa de progresso: quantas tem, quantas são e quantas faltam no que está filtrado.
func _montar_faixa() -> void:
	for c in _faixa.get_children():
		c.queue_free()
	var n := contar(_do_quadro())
	var cheio: bool = n[1] > 0 and n[0] == n[1]
	var cor := Tema.OURO if tipo == "" or cheio else Tema.cor_elemento(tipo)
	PecasGinasio.painel(_faixa, Rect2(0, 0, 800, 44), Tema.PAINEL, Tema.OURO if cheio else Tema.BORDA, 2, 10)
	PecasGinasio.texto(_faixa, nome_do_filtro(), 17, cor.lightened(0.25), Rect2(14, 9, 210, 26), 0, true).clip_text = true
	PecasGinasio.barra(_faixa, Rect2(232, 15, 280, 14), n[0] / maxf(1.0, n[1]), cor)
	PecasGinasio.texto(_faixa, "Tem %d de %d" % n, 16, Color.WHITE, Rect2(524, 10, 130, 24))
	PecasGinasio.texto(_faixa, "Completo!" if cheio else "Falta 1" if n[1] - n[0] == 1 else "Faltam %d" % (n[1] - n[0]), 17, Tema.BOM if cheio else Tema.OURO, Rect2(656, 9, 130, 26), 2, true)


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
	if not is_instance_valid(_filtros):
		return
	for c in _filtros.get_children():
		c.queue_free()
	var p := PecasGinasio.painel(_filtros, Rect2(24, 106, 800, 548), Color("#241a48"), Tema.OURO, 2)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	PecasGinasio.texto(p, "Tipo", 17, Tema.OURO, Rect2(18, 10, 100, 26), 0, true)
	PecasGinasio.texto(p, "quantas você tem de cada", 15, Tema.TEXTO_SUAVE, Rect2(74, 12, 300, 24))
	var i := 0
	for t in TIPOS:
		_ficha_filtro(p, "tipo", t, Dados.nome_elemento(t), Rect2(16 + (i % 4) * 194, 40 + (i / 4) * 68, 186, 60), Tema.cor_elemento(t))
		i += 1
	PecasGinasio.texto(p, "Raridade", 17, Tema.OURO, Rect2(18, 248, 200, 26), 0, true)
	i = 0
	for q in RARIDADES:
		_ficha_filtro(p, "raridade", q, SeloRaridade.nome(q), Rect2(16 + i * 129, 278, 123, 60), SeloRaridade.cor(q))
		i += 1
	PecasGinasio.texto(p, "Grupo", 17, Tema.OURO, Rect2(18, 350, 200, 26), 0, true)
	i = 0
	for g in GRUPOS:
		if not _ordem.any(func(id): return passa_filtro(id, g[0])):
			continue  # sem nenhuma na lista (festas que ainda não chegaram)
		_ficha_filtro(p, "grupo", g[0], g[1], Rect2(16 + i * 194, 380, 186, 60), Color("#b9a4e8"))
		i += 1
	var n := ids_filtrados().size()
	PecasGinasio.texto(p, "%d espécie%s na lista" % [n, "" if n == 1 else "s"], 16, Color.WHITE, Rect2(20, 486, 300, 26))
	PecasGinasio.botao(p, "Limpar", Rect2(484, 484, 144, 48), func():
		limpar_filtros()
		atualizar()
		_montar_filtros.call_deferred(), false, 16)
	PecasGinasio.botao(p, "Pronto", Rect2(640, 484, 144, 48), _fechar_filtros, true, 16)


## Uma peça do quadro: nome, "tem/total" e barrinha. Tocar liga; tocar de novo desliga.
func _ficha_filtro(pai: Control, campo: String, valor: String, nome: String, r: Rect2, cor: Color) -> void:
	var on: bool = get(campo) == valor
	var n := contar(_ordem.filter(func(id): return passa_filtro(id, valor)))
	var cheio: bool = n[1] > 0 and n[0] == n[1]
	var b := PecasGinasio.botao(pai, "", r, func():
		set(campo, "" if get(campo) == valor else valor)
		pagina = 0
		atualizar()
		_montar_filtros.call_deferred(), false, 15)
	b.set_meta("filtro", valor)
	b.add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.4) if on else cor.darkened(0.78), 11, Color.WHITE if on else (Tema.OURO if cheio else cor.darkened(0.25)), 3 if on else 2, 6))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.5), 11, cor, 3, 6))
	b.tooltip_text = "Completo!" if cheio else "Faltam %d" % (n[1] - n[0])
	var fina := r.size.x < 150  # sem lugar para o número ao lado do nome: ele desce para a linha da barra
	PecasGinasio.texto(b, nome, 16, Color.WHITE if on else cor.lightened(0.4), Rect2(10, 7, r.size.x - (20 if fina else 66), 24))
	PecasGinasio.texto(b, "%d/%d" % n, 15, Tema.OURO if cheio else Color.WHITE, Rect2(r.size.x - 70, 31 if fina else 7, 60, 24), 2)
	PecasGinasio.barra(b, Rect2(10, 38, r.size.x - (70 if fina else 20), 10), n[0] / maxf(1.0, n[1]), Tema.OURO if cheio else cor)


## Cintilantes do diário: total (id vazio) ou de uma espécie.
func _cintilantes(chave: String, id: String) -> int:
	if jogador == null:
		return 0
	var d: Dictionary = jogador.diario.get(chave, {})
	if id != "":
		return int(d.get(id, 0))
	var t := 0
	for k in d:
		t += int(d[k])
	return t


func _cartao(id: String) -> Button:
	var e: Dictionary = Dados.especies[id]
	var est: String = _estado[id]
	var b := Button.new()
	b.set_meta("id", id)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(128, 118)
	b.toggle_mode = true
	b.button_pressed = id == selecionado
	# nunca vista: sem a cor do elemento na borda (a sombra não entrega o elemento)
	var cor_el: Color = Tema.BORDA if est == "nunca" else Tema.cor_elemento(e.elementos[0])
	var mg := Maestria.grau(jogador, Progressao.especie_base(id)) if est == "capturada" else 0
	b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL, 10, cor_el.darkened(0.35) if mg < 2 else Color(String(Maestria.info(mg).cor)), 2 if mg < 2 else 3, 4))
	if mg >= 1:  # moldura e estrelas da Maestria
		b.draw.connect(_desenhar_graus.bind(b, mg, Vector2(64, 86)))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL_2, 10, Tema.OURO, 3, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(Tema.PAINEL_2, 10, cor_el, 2, 4))
	b.pressed.connect(func(): mostrar(id))
	var a := ArteCriatura.new()
	a.especie_id = id
	a.animar = false
	a.position = Vector2(19, 4)
	a.size = Vector2(90, 82)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(a)
	a.sombra = ArteCriatura.sombra_de(_quem(), id)  # coleção em sombra (Fase M)
	var n := Tema.label("%03d" % (_ordem.find(id) + 1), 14, Tema.TEXTO_SUAVE)
	n.position = Vector2(6, 2)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(n)
	var marca := _marca(id)
	if marca != "":
		var m := Tema.label(marca, 14, Tema.BOM if est == "capturada" else Tema.OURO)
		m.position = Vector2(110, 2)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(m)
	var l := Tema.label(String(e.nome) if est != "nunca" else "???", 14, Tema.TEXTO)
	l.position = Vector2(3, 90)
	l.size = Vector2(122, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b


func _quem() -> Jogador:
	return null if revelar_tudo else jogador


## ● verde: tem esta forma; dourado: já viu.
func _marca(id: String) -> String:
	if jogador == null:
		return ""
	return {"capturada": "●", "vista": "●"}.get(ArteCriatura.estado_especie(jogador, id), "")


var btn_alfa: Button  # testes


## F19: chamar um Alfa desta espécie com Pó Arcano, uma vez por dia.
func _tem_chamado(id: String) -> bool:
	return mundo != null and jogador != null and jogador.nivel >= int(Alfa.cfg().nivel_min) and Alfa.atende(id)


func _botao_alfa(id: String) -> void:
	if not _tem_chamado(id):
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_detalhe.add_child(h)
	var barra := Alfa.barra_chamado(jogador, id, Rotina.agora())
	btn_alfa = Tema.botao("Chamar Alfa  ·  %s" % Rotina.milhar(int(Alfa.cfg().chamado_po)), _pedir_alfa.bind(id))
	btn_alfa.icon = load("res://arte/itens/po_arcano.png")
	btn_alfa.expand_icon = true
	btn_alfa.add_theme_constant_override("icon_max_width", 24)
	btn_alfa.add_theme_font_size_override("font_size", 15)
	btn_alfa.custom_minimum_size = Vector2(390 if barra == "" else 200, 36)
	btn_alfa.disabled = barra != ""
	h.add_child(btn_alfa)
	if barra != "":
		var l := Tema.label(barra, 14, Tema.TEXTO_SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(180, 36)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)


func _pedir_alfa(id: String) -> void:
	var base := Progressao.especie_base(id)
	var nivel := mini(maxi(3, mundo._nivel_medio_time()) + int(Alfa.cfg().niveis_a_mais), int(Dados.progressao.mistico.nivel_max_super))
	var forma := Alfa._forma(base, nivel)
	var vem := String(Dados.especies[forma].nome) if ArteCriatura.estado_especie(_quem(), forma) != "nunca" else "Uma forma evoluída"
	JanelaSim.pedir(self, "Chamar um Alfa?", "%s vem no nível %d, mais forte que o seu time, e paga 3 vezes mais.\n\nCusta %s de Pó Arcano, só se você aceitar a luta.\nUm por dia." % [vem, nivel, Rotina.milhar(int(Alfa.cfg().chamado_po))], "Chamar", func():
		var m = mundo
		m._fechar_modal(self)
		m.chamar_alfa.call_deferred(id), "Cancelar")


## Cinco losangos embaixo da arte: os graus de Maestria.
func _desenhar_graus(c: Control, g: int, meio := Vector2(63, 95), passo := 12.0, r := 4.0) -> void:
	for i in 5:
		var p := meio + Vector2((i - 2) * passo, 0)
		var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
		c.draw_colored_polygon(pts, Color(String(Maestria.info(i + 1).cor)) if i < g else Color(0, 0, 0, 0.45))
		pts.append(pts[0])
		c.draw_polyline(pts, Color(0, 0, 0, 0.6), 1.0)


var _ouvir := false
var aba_ficha := "ficha"  # "ficha" ou "diario"


func mostrar(id: String) -> void:
	if id == "" or not Dados.especies.has(id):
		return
	selecionado = id
	for c in _grade.get_children():
		if c is Button and c.has_meta("id"):
			c.set_pressed_no_signal(c.get_meta("id") == id)
	for c in _detalhe.get_children():
		c.queue_free()
	var e: Dictionary = Dados.especies[id]
	var est := ArteCriatura.estado_especie(_quem(), id)
	if est != "nunca" and is_inside_tree() and _ouvir:
		Som.voz(id)
	_ouvir = true  # a primeira ficha, ao abrir a tela, entra calada
	var topo := HBoxContainer.new()
	_detalhe.add_child(topo)
	var nome := Tema.label(String(e.nome) if est != "nunca" else "???", 26, Tema.OURO, true)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(nome)
	topo.add_child(Tema.label("Nº %03d" % (_ordem.find(id) + 1), 16, Tema.TEXTO_SUAVE))

	var arte := ArteCriatura.new()
	arte.especie_id = id
	arte.custom_minimum_size = Vector2(390, 210 if est != "capturada" else 150 if aba_ficha == "diario" or _tem_chamado(id) else 176)
	_detalhe.add_child(arte)
	arte.sombra = ArteCriatura.sombra_de(_quem(), id)
	if est == "nunca":
		var l0 := Tema.label("Você ainda não viu esta criatura. Ela só aparece na %s." % Festas.quando(String(Dados.especies[id].festa)) if Dados.especies[id].has("festa") else Raids.onde_mitica(id) if e.raridade == "mitica" else Rastreio.dica_de_origem(id), 15, Tema.TEXTO_SUAVE)
		l0.autowrap_mode = TextServer.AUTOWRAP_WORD
		l0.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(l0)
		_falta_evoluir(id)
		return

	var els := HBoxContainer.new()
	els.add_theme_constant_override("separation", 6)
	_detalhe.add_child(els)
	for el in e.elementos:
		els.add_child(Tema.etiqueta_elemento(el))
	els.add_child(SeloRaridade.criar(String(e.raridade)))
	var info: Array = []
	if e.has("classe"):
		info.append(NOME_CLASSE.get(e.classe, String(e.classe)))
	match String(e.get("sexo", "")):
		"so_macho":
			info.append("só macho")
		"unico":
			info.append("versão única")
	els.add_child(Tema.label("  " + "  ·  ".join(info), 15, Tema.TEXTO_SUAVE))

	if est == "vista" and _falta_evoluir(id):
		return
	if est == "vista":
		var zs := Rastreio.zonas_da_especie(id, jogador.nivel)
		var onde: Array = []
		for z in zs.slice(0, 3):
			onde.append("%s (%s)" % [z.zona, z.reino])
		var lv := Tema.label("Onde achar: %s." % ("; ".join(onde) if not onde.is_empty() else ("uma Fenda Mítica" if e.raridade == "mitica" else "encontros raros" if e.raridade == "lendaria" else "um lugar que você não lembra")), 15, Tema.TEXTO)
		lv.autowrap_mode = TextServer.AUTOWRAP_WORD
		lv.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(lv)
		_detalhe.add_child(Tema.label("Capture para ver a arte, os atributos e a linha evolutiva.", 14, Tema.TEXTO_SUAVE))
		_botao_alfa(id)
		if mundo and not zs.is_empty() and Rastreio.desbloqueado(jogador):
			var br := Tema.botao("Ver no Rastreio", func():
				var m = mundo
				m._fechar_modal(self)
				m.abrir_rastreio(id))
			br.custom_minimum_size = Vector2(390, 44)
			br.add_theme_font_size_override("font_size", 16)
			_detalhe.add_child(br)
		return
	if jogador and not revelar_tudo:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		_detalhe.add_child(hb)
		for par in [["ficha", "Ficha"], ["diario", "Diário e Maestria"]]:
			var ch := String(par[0])
			var ba := Tema.botao(String(par[1]), func():
				aba_ficha = ch
				_ouvir = false
				mostrar(id), aba_ficha == ch)
			ba.custom_minimum_size = Vector2(120 if ch == "ficha" else 262, 38)
			ba.add_theme_font_size_override("font_size", 16)
			hb.add_child(ba)
		_botao_alfa(id)
		if aba_ficha == "diario":
			_diario(Progressao.especie_base(id))
			return
	var desc := Tema.label(String(e.get("descricao", "Uma das criaturas que acompanham os aprendizes desde o começo.")), 15)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.custom_minimum_size = Vector2(390, 0)
	_detalhe.add_child(desc)
	if e.has("inspiracao"):
		_detalhe.add_child(Tema.label("Inspirada em: %s" % e.inspiracao, 14, Tema.TEXTO_SUAVE))

	var barras := GridContainer.new()
	barras.columns = 2
	barras.add_theme_constant_override("h_separation", 14)
	_detalhe.add_child(barras)
	for par in [["HP", "hp"], ["ATK", "atk"], ["DEF", "def"], ["VEL", "vel"]]:
		barras.add_child(_barra(par[0], int(e.get(par[1], 50))))

	_detalhe.add_child(Tema.label(_texto_linha(id), 14, Tema.TEXTO_SUAVE))
	if jogador:
		# o espaço do Cintilante: sombra dourada "???" até capturar um; depois, a cor especial
		var hc := HBoxContainer.new()
		_detalhe.add_child(hc)
		var ac := ArteCriatura.new()
		ac.especie_id = id
		ac.animar = false
		ac.custom_minimum_size = Vector2(70, 60)
		hc.add_child(ac)
		if _cintilantes("cintilantes_capturados", id) > 0:
			ac.cintilante = true
			ac.cor_giro = 0.5
			ac._aplicar_giro()
		else:
			ac.sombra = ArteCriatura.Sombra.DOURADA
		hc.add_child(Tema.label("★ Cintilantes: %d vistos  ·  %d seus" % [_cintilantes("cintilantes_vistos", id), _cintilantes("cintilantes_capturados", id)], 15, Tema.OURO))
	var extra: Array = []
	if Raids.reino_da_lendaria(id) != "":
		extra.append(Raids.texto_lendaria(id))
	if String(e.raridade) == "mitica" and not e.get("unico_por_save", false):
		extra.append("Fenda Mítica: uma por semana, do nível %d em diante" % int(e.nivel_minimo_jogador))
	elif e.has("nivel_minimo_jogador"):
		extra.append("Na natureza só a partir do nível %d do mago" % int(e.nivel_minimo_jogador))
	if e.get("unico_por_save", false):
		extra.append("Única: só ao vencer Ozne")
	if ArteCriatura.falta_arte(id):
		extra.append("Ainda sem retrato no Bestiário")
	if not extra.is_empty():
		var x := Tema.label(" · ".join(extra), 14, Tema.OURO)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD
		x.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(x)


## Quem já tem a forma de antes só precisa evoluir: diz quem, o nível e os fragmentos.
func _falta_evoluir(id: String) -> bool:
	if jogador == null or not so_evoluir(id):
		return false
	var de: String = _antes[id]
	var ev: Dictionary = Dados.especies[de].evolucao
	var fr := jogador.inventario.quantidade(Progressao.chave_fragmento(de))
	_detalhe.add_child(Tema.label("Só falta evoluir!", 20, Tema.BOM, true))
	var l := Tema.label("Leve %s ao nível %d e junte %s fragmentos da família. Você tem %s." % [Dados.especies[de].nome, int(ev.nivel), Rotina.milhar(int(ev.fragmentos)), Rotina.milhar(fr)], 16, Tema.TEXTO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(390, 0)
	_detalhe.add_child(l)
	return true


## Os cinco graus, o que falta e as três páginas do diário de campo.
func _diario(base: String) -> void:
	Maestria.conferir(jogador, base)
	var g := Maestria.grau(jogador, base)
	var topo := Control.new()
	topo.custom_minimum_size = Vector2(390, 66)
	_detalhe.add_child(topo)
	var cor := Color(String(Maestria.info(g).cor)) if g > 0 else Tema.TEXTO_SUAVE
	var t := Tema.label("%s · grau %d de 5" % [Maestria.info(g).nome, g] if g > 0 else "Sem grau ainda", 19, cor, true)
	topo.add_child(t)
	topo.draw.connect(func(): _desenhar_graus(topo, g, Vector2(66, 46), 30.0, 11.0))
	var q := Tema.label("%d capturas" % Maestria.capturas(jogador, base), 15, Tema.TEXTO)
	q.position = Vector2(160, 35)
	topo.add_child(q)
	var f := Tema.label(Maestria.falta(jogador, base), 14, Tema.TEXTO_SUAVE)
	f.autowrap_mode = TextServer.AUTOWRAP_WORD
	f.custom_minimum_size = Vector2(390, 0)
	_detalhe.add_child(f)
	var metas := Maestria.metas(base)
	for p in Maestria.paginas(jogador, base):
		var folha := PanelContainer.new()
		folha.add_theme_stylebox_override("panel", Tema.caixa(Color("#f6e8c8") if p.aberta else Color("#2a2140"), 8, Color(String(Maestria.info(p.grau).cor)).darkened(0.15), 2, 6))
		_detalhe.add_child(folha)
		var l := Tema.label(p.texto if p.aberta else "Página fechada. Abre no grau %d, com %d capturas." % [p.grau, int(metas[p.grau - 1])], 15, Color("#3d2a18") if p.aberta else Tema.TEXTO_SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(360, 0)
		folha.add_child(l)


func _barra(nome: String, valor: int) -> Control:
	var h := HBoxContainer.new()
	var l := Tema.label(nome, 14, Tema.TEXTO_SUAVE)
	l.custom_minimum_size = Vector2(44, 0)
	h.add_child(l)
	var barra := ProgressBar.new()
	barra.max_value = 220
	barra.value = valor
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(98, 14)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(barra)
	h.add_child(Tema.label(" %d" % valor, 14))
	return h


func _texto_linha(id: String) -> String:
	var base := Progressao.especie_base(id)
	var nomes: Array = []
	var atual := base
	while atual != "":
		var e: Dictionary = Dados.especies[atual]
		nomes.append(("[%s]" % e.nome) if atual == id else String(e.nome))
		var ev = e.get("evolucao")
		if ev is Dictionary:
			nomes.append("→ nv %d →" % int(ev.nivel))
			atual = String(ev.para)
		else:
			atual = ""
	return "Não evolui." if nomes.size() == 1 else " ".join(nomes)
