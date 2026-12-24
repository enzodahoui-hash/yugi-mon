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
	["lutador", "Lutadores"], ["inseto", "Insetos"], ["lendaria", "Lendárias"], ["festa", "Festas"],
]
const NOME_CLASSE := {"dragao": "Dragão", "lutador": "Lutador", "inseto": "Inseto"}
const NOME_RARIDADE := {"comum": "Comum", "incomum": "Incomum", "rara": "Rara", "epica": "Épica",
	"lendaria": "Lendária", "suprema": "Suprema"}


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
		"dragao", "lutador", "inseto":
			return String(e.get("classe", "")) == f
		"festa":
			return Festas.eh_da_festa(id)
		"lendaria":
			return e.raridade in ["lendaria", "suprema"]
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
	_contagem.text = "%d na lista  ·  vistas %d  ·  capturadas %d  ·  ★ %d/%d" % [ids.size(), vistas, capt, cc, cv]
	_contagem.tooltip_text = "%d espécies no jogo. ★ Cintilantes capturados / vistos" % _ordem.size()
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
	b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL, 10, cor_el.darkened(0.35), 2, 4))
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
	var n := Tema.label("%03d" % (_ordem.find(id) + 1), 12, Tema.TEXTO_SUAVE)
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


var _ouvir := false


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
	arte.custom_minimum_size = Vector2(390, 210)
	_detalhe.add_child(arte)
	arte.sombra = ArteCriatura.sombra_de(_quem(), id)
	if est == "nunca":
		var l0 := Tema.label("Você ainda não viu esta criatura. Ela só aparece na Festa do Inverno Estrelado, de 15/12 a 6/01." if Dados.especies[id].has("festa") else "Você ainda não viu esta criatura. Explore os reinos para descobrir quem se esconde nesta sombra.", 15, Tema.TEXTO_SUAVE)
		l0.autowrap_mode = TextServer.AUTOWRAP_WORD
		l0.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(l0)
		return

	var els := HBoxContainer.new()
	els.add_theme_constant_override("separation", 6)
	_detalhe.add_child(els)
	for el in e.elementos:
		els.add_child(Tema.etiqueta_elemento(el))
	var info: Array = [NOME_RARIDADE.get(e.raridade, String(e.raridade).capitalize())]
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
		var lv := Tema.label("Vista em: %s" % (", ".join(onde) if not onde.is_empty() else "um lugar que você não lembra"), 15, Tema.TEXTO)
		lv.autowrap_mode = TextServer.AUTOWRAP_WORD
		lv.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(lv)
		_detalhe.add_child(Tema.label("Capture para ver a arte, os atributos e a linha evolutiva.", 14, Tema.TEXTO_SUAVE))
		return
	var desc := Tema.label(String(e.get("descricao", "Uma das criaturas que acompanham os aprendizes desde o começo.")), 15)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.custom_minimum_size = Vector2(390, 0)
	_detalhe.add_child(desc)
	if e.has("inspiracao"):
		_detalhe.add_child(Tema.label("Inspirada em: %s" % e.inspiracao, 13, Tema.TEXTO_SUAVE))

	for par in [["HP", "hp"], ["ATK", "atk"], ["DEF", "def"], ["VEL", "vel"]]:
		_detalhe.add_child(_barra(par[0], int(e.get(par[1], 50))))

	_detalhe.add_child(Tema.label(_texto_linha(id), 14, Tema.TEXTO_SUAVE))
	if jogador:
		_detalhe.add_child(Tema.label("★ Cintilantes: vistos %d  ·  capturados %d" % [_cintilantes("cintilantes_vistos", id), _cintilantes("cintilantes_capturados", id)], 13, Tema.OURO))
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
	if e.has("nivel_minimo_jogador"):
		extra.append("Na natureza só a partir do nível %d do mago" % int(e.nivel_minimo_jogador))
	if e.get("unico_por_save", false):
		extra.append("Única: só ao vencer Ozne")
	if ArteCriatura.falta_arte(id):
		extra.append("Ainda sem retrato no Bestiário")
	if not extra.is_empty():
		var x := Tema.label(" · ".join(extra), 13, Tema.OURO)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD
		x.custom_minimum_size = Vector2(390, 0)
		_detalhe.add_child(x)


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
