class_name TelaBestiario
extends Control
## Bestiário: todas as espécies cadastradas, agrupadas por linha evolutiva, com filtro por
## elemento e por classe. Mostra o que o jogador já viu e capturou (diário do save).
## Espécies ainda sem arte aparecem com o placeholder da ArteCriatura ("?").

var mundo: Node = null  # para a aba Rastreio
var jogador: Jogador = null
## Galerias de teste: mostra tudo revelado, sem a coleção em sombra (Fase M).
var revelar_tudo := false
var filtro := "todos"
var selecionado := ""

var _ordem: Array = []  # ids na ordem do bestiário (linha por linha)
var _grade: GridContainer
var _detalhe: VBoxContainer
var _contagem: Label
var _botoes_filtro := {}

const FILTROS := [
	["todos", "Todos"], ["falta", "Faltam"], ["fogo", "Fogo"], ["agua", "Água"], ["floresta", "Floresta"], ["pedra", "Pedra"],
	["vento", "Vento"], ["neve", "Neve"], ["pantano", "Pântano"], ["dragao", "Dragões"],
	["lutador", "Lutadores"], ["inseto", "Insetos"], ["lendaria", "Lendárias"], ["mitica", "Míticas"], ["festa", "Festas"],
]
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

	AbasCriaturas.por(self, mundo, jogador, "bestiario", "especies")
	_contagem = Tema.label("", 14, Tema.TEXTO_SUAVE)
	_contagem.position = Vector2(500, 20)
	_contagem.size = Vector2(326, 22)
	_contagem.clip_text = true
	_contagem.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_contagem)

	var filtros := HFlowContainer.new()
	filtros.position = Vector2(24, 60)
	filtros.size = Vector2(800, 96)
	filtros.add_theme_constant_override("h_separation", 6)
	filtros.add_theme_constant_override("v_separation", 6)
	add_child(filtros)
	for f in FILTROS:
		var b := Button.new()
		b.text = f[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 15)
		var chave: String = f[0]
		b.pressed.connect(func(): mudar_filtro(chave))
		filtros.add_child(b)
		_botoes_filtro[chave] = b

	var rolagem := ScrollContainer.new()
	rolagem.position = Vector2(20, 166)
	rolagem.size = Vector2(800, 486)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolagem)
	_grade = GridContainer.new()
	_grade.columns = 6
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	rolagem.add_child(_grade)

	var painel := PanelContainer.new()
	painel.position = Vector2(836, 20)
	painel.size = Vector2(424, 632)
	painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.BORDA, 2, 14))
	add_child(painel)
	_detalhe = VBoxContainer.new()
	_detalhe.add_theme_constant_override("separation", 6)
	painel.add_child(_detalhe)

	selecionado = _ordem[0] if not _ordem.is_empty() else ""
	mudar_filtro(filtro)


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


static func passa_filtro(id: String, f: String) -> bool:
	var e: Dictionary = Dados.especies[id]
	match f:
		"todos":
			return true
		"dragao":
			return "dragao" in e.elementos
		"lutador", "inseto":
			return String(e.get("classe", "")) == f
		"festa":
			return Festas.eh_da_festa(id)
		"lendaria", "mitica":
			return e.raridade == f
		_:
			return f in e.elementos


func ids_filtrados() -> Array:
	if filtro == "falta":  # o álbum: o que ainda não foi capturado
		return _ordem.filter(func(id): return ArteCriatura.estado_especie(jogador, id) != "capturada")
	return _ordem.filter(func(id): return passa_filtro(id, filtro))


func mudar_filtro(f: String) -> void:
	filtro = f
	for k in _botoes_filtro:
		_botoes_filtro[k].set_pressed_no_signal(k == f)
	for c in _grade.get_children():
		c.queue_free()
	var ids := ids_filtrados()
	for id in ids:
		_grade.add_child(_cartao(id))
	if not selecionado in ids and not ids.is_empty():
		selecionado = ids[0]
	var vistas := 0
	var capt := 0
	var cv := 0
	var cc := 0
	if jogador:
		var viu: Dictionary = jogador.diario.especies_vistas.duplicate()
		viu.merge(jogador.diario.especies_capturadas)  # quem veio de ovo, evolução ou prêmio também foi visto
		vistas = viu.size()
		capt = jogador.diario.especies_capturadas.size()
		cv = _cintilantes("cintilantes_vistos", "")
		cc = _cintilantes("cintilantes_capturados", "")
	_contagem.text = "vistas %d  ·  capturadas %d  ·  ★ %d/%d  ·  Maestria %d" % [vistas, capt, cc, cv, Maestria.total(jogador) if jogador else 0]
	_contagem.tooltip_text = "%d na lista, %d espécies no jogo. ★ Cintilantes capturados / vistos. Maestria: graus somados de todas as espécies" % [ids.size(), _ordem.size()]
	mostrar(selecionado)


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


func _cartao(id: String) -> Control:
	var e: Dictionary = Dados.especies[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(126, 132)
	b.toggle_mode = true
	b.button_pressed = id == selecionado
	# nunca vista: sem a cor do elemento na borda (a sombra não entrega o elemento)
	var cor_el: Color = Tema.BORDA if ArteCriatura.estado_especie(_quem(), id) == "nunca" else Tema.cor_elemento(e.elementos[0])
	var mg := Maestria.grau(jogador, Progressao.especie_base(id)) if ArteCriatura.estado_especie(_quem(), id) == "capturada" else 0
	b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL, 10, cor_el.darkened(0.35) if mg < 2 else Color(String(Maestria.info(mg).cor)), 2 if mg < 2 else 3, 4))
	if mg >= 1:  # moldura e estrelas da Maestria
		b.draw.connect(_desenhar_graus.bind(b, mg))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL_2, 10, Tema.OURO, 3, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(Tema.PAINEL_2, 10, cor_el, 2, 4))
	b.pressed.connect(func(): mostrar(id))
	var a := ArteCriatura.new()
	a.especie_id = id
	a.animar = false
	a.position = Vector2(13, 4)
	a.size = Vector2(100, 92)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(a)
	a.sombra = ArteCriatura.sombra_de(_quem(), id)  # coleção em sombra (Fase M)
	var n := Tema.label("%03d" % (_ordem.find(id) + 1), 14, Tema.TEXTO_SUAVE)
	n.position = Vector2(6, 2)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(n)
	var marca := _marca(id)
	if marca != "":
		var m := Tema.label(marca, 14, Tema.BOM)
		m.position = Vector2(104, 2)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(m)
	var l := Tema.label(String(e.nome) if ArteCriatura.estado_especie(_quem(), id) != "nunca" else "???", 14, Tema.TEXTO)
	l.position = Vector2(2, 100)
	l.size = Vector2(122, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b


## ● capturada, ◦ vista (pela espécie base da linha, como o diário conta).
func _quem() -> Jogador:
	return null if revelar_tudo else jogador


func _marca(id: String) -> String:
	if jogador == null:
		return ""
	var base := Progressao.especie_base(id)
	if jogador.diario.especies_capturadas.has(base):
		return "●"
	if jogador.diario.especies_vistas.has(base):
		return "◦"
	return ""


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
		if c is Button:
			c.set_pressed_no_signal(false)
	var i := ids_filtrados().find(id)
	if i >= 0 and i < _grade.get_child_count():
		(_grade.get_child(i) as Button).set_pressed_no_signal(true)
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
	arte.custom_minimum_size = Vector2(390, 160 if est == "capturada" and (aba_ficha == "diario" or _tem_chamado(id)) else 210)
	_detalhe.add_child(arte)
	arte.sombra = ArteCriatura.sombra_de(_quem(), id)
	if est == "nunca":
		var l0 := Tema.label("Você ainda não viu esta criatura. Ela só aparece na %s." % Festas.quando(String(Dados.especies[id].festa)) if Dados.especies[id].has("festa") else Raids.onde_mitica(id) if e.raridade == "mitica" else Rastreio.dica_de_origem(id), 15, Tema.TEXTO_SUAVE)
		l0.autowrap_mode = TextServer.AUTOWRAP_WORD
		l0.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(l0)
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

	if est == "vista":
		var zs := Rastreio.zonas_da_especie(id, jogador.nivel)
		var onde: Array = []
		for z in zs.slice(0, 3):
			onde.append("%s, %s" % [z.reino, z.zona])
		var lv := Tema.label("Vista em: %s" % (", ".join(onde) if not onde.is_empty() else ("uma Fenda Mítica" if e.raridade == "mitica" else "um lugar que você não lembra")), 15, Tema.TEXTO)
		lv.autowrap_mode = TextServer.AUTOWRAP_WORD
		lv.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(lv)
		_detalhe.add_child(Tema.label("Capture para ver a arte, os atributos e a linha evolutiva.", 14, Tema.TEXTO_SUAVE))
		_botao_alfa(id)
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

	for par in [["HP", "hp"], ["ATK", "atk"], ["DEF", "def"], ["VEL", "vel"]]:
		_detalhe.add_child(_barra(par[0], int(e.get(par[1], 50))))

	_detalhe.add_child(Tema.label(_texto_linha(id), 14, Tema.TEXTO_SUAVE))
	if jogador:
		_detalhe.add_child(Tema.label("★ Cintilantes: vistos %d  ·  capturados %d" % [_cintilantes("cintilantes_vistos", id), _cintilantes("cintilantes_capturados", id)], 14, Tema.OURO))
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
			hc.add_child(Tema.label("Cintilante", 14, Tema.OURO))
		else:
			ac.sombra = ArteCriatura.Sombra.DOURADA
			hc.add_child(Tema.label("Cintilante: ???", 14, Tema.OURO))
	var extra: Array = []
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
	barra.custom_minimum_size = Vector2(290, 14)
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
