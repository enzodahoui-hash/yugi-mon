class_name TelaColecao
extends Control
## Tela de Coleção (Fase K8, docs/briefings/exploracao-e-colecao.md): à esquerda os Místicos em grade de
## 3 colunas (Poder, nome, favorito, Cintilante, HP), com busca, filtros e ordem; a aba "Espécies" mostra
## todas as espécies do Bestiário, as que o jogador não tem EM SOMBRA. À direita a Mochila por categorias
## (usar Vela/Chá, marcar o selo padrão, lixeira) e o botão da Expedição (K7).

var jogador: Jogador
var mundo: Node = null  # o mundo (para saber os reinos abertos); pode ser nulo nos testes

var busca := ""
var ordem := "poder"
var elemento := ""
var raridade := ""
var so_favoritos := false
var so_cintilantes := false
var so_lendarias := false
var aba := "misticos"  # "misticos" ou "especies"

const POR_PAGINA := 30  # só a página vira nó: com 1.500 criaturas a tela abre na hora
var pagina := 0
var _filtro_antes := ""
var _pag_txt: Label
var _pag_ant: Button
var _pag_prox: Button
var _rolagem: ScrollContainer
var _grade: GridContainer
var _contagem: Label
var _mochila: VBoxContainer
var _mochila_titulo: Label
var _msg: Label
var _sub: Control = null  # tela por cima (criatura ou expedição)

const ORDENS := [["poder", "Poder"], ["nivel", "Nível"], ["recente", "Recente"], ["nome", "Nome"], ["numero", "Nº do bestiário"]]
const RARIDADES := [["", "Todas"], ["comum", "Comum"], ["incomum", "Incomum"], ["rara", "Rara"], ["epica", "Épica"], ["lendaria", "Lendária"]]
const ELEMENTOS := ["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano", "metal"]


func _ready() -> void:
	Dados.garantir()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.97)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var titulo := Tema.label("Coleção", 32, Tema.OURO, true)
	titulo.position = Vector2(24, 10)
	add_child(titulo)
	_contagem = Tema.label("", 16, Tema.TEXTO_SUAVE)
	_contagem.position = Vector2(180, 22)
	add_child(_contagem)

	# abas
	var abas := HBoxContainer.new()
	abas.position = Vector2(560, 14)
	abas.add_theme_constant_override("separation", 6)
	add_child(abas)
	for a in [["misticos", "Meus Místicos"], ["especies", "Espécies"]]:
		var b := Button.new()
		b.text = a[1]
		b.toggle_mode = true
		b.button_pressed = aba == a[0]
		var chave: String = a[0]
		b.pressed.connect(func():
			aba = chave
			for x in abas.get_children():
				x.set_pressed_no_signal(x == b)
			atualizar())
		abas.add_child(b)

	# busca e ordem
	var linha1 := HBoxContainer.new()
	linha1.position = Vector2(24, 52)
	linha1.add_theme_constant_override("separation", 8)
	add_child(linha1)
	var campo := LineEdit.new()
	campo.placeholder_text = "Buscar por nome…"
	campo.custom_minimum_size = Vector2(230, 36)
	campo.text_changed.connect(func(t): busca = t; atualizar())
	linha1.add_child(campo)
	linha1.add_child(Tema.label("Ordem:", 15, Tema.TEXTO_SUAVE))
	var ob := OptionButton.new()
	for o in ORDENS:
		ob.add_item(o[1])
	ob.item_selected.connect(func(i): ordem = ORDENS[i][0]; atualizar())
	linha1.add_child(ob)
	linha1.add_child(Tema.label("Raridade:", 15, Tema.TEXTO_SUAVE))
	var orr := OptionButton.new()
	for r in RARIDADES:
		orr.add_item(r[1])
	orr.item_selected.connect(func(i): raridade = RARIDADES[i][0]; atualizar())
	linha1.add_child(orr)

	# filtros: 7 elementos + favoritos, cintilantes, lendárias
	var linha2 := HFlowContainer.new()
	linha2.position = Vector2(24, 100)
	linha2.size = Vector2(790, 80)
	linha2.add_theme_constant_override("h_separation", 5)
	add_child(linha2)
	for el in ELEMENTOS:
		var b := Button.new()
		b.text = Dados.nome_elemento(el)
		b.toggle_mode = true
		b.add_theme_color_override("font_color", Tema.cor_elemento(el))
		b.add_theme_font_size_override("font_size", 14)
		var e: String = el
		b.pressed.connect(func():
			elemento = "" if elemento == e else e
			for x in linha2.get_children():
				if x.has_meta("el"):
					x.set_pressed_no_signal(String(x.get_meta("el")) == elemento)
			atualizar())
		b.set_meta("el", el)
		linha2.add_child(b)
	for f in [["fav", "★ Favoritos"], ["cint", "✦ Cintilantes"], ["lend", "Lendárias"]]:
		var b := Button.new()
		b.text = f[1]
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 14)
		var k: String = f[0]
		b.toggled.connect(func(on):
			match k:
				"fav": so_favoritos = on
				"cint": so_cintilantes = on
				"lend": so_lendarias = on
			atualizar())
		linha2.add_child(b)

	var rolagem := ScrollContainer.new()
	rolagem.position = Vector2(20, 186)
	rolagem.size = Vector2(790, 474)
	_rolagem = rolagem
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolagem)
	_grade = GridContainer.new()
	_grade.columns = 3
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 8)
	rolagem.add_child(_grade)
	_pag_ant = Tema.botao("◀", func(): pagina -= 1; atualizar())
	_pag_ant.position = Vector2(250, 668)
	add_child(_pag_ant)
	_pag_txt = Tema.label("", 15, Tema.TEXTO_SUAVE)
	_pag_txt.position = Vector2(310, 676)
	_pag_txt.size = Vector2(250, 24)
	_pag_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_pag_txt)
	_pag_prox = Tema.botao("▶", func(): pagina += 1; atualizar())
	_pag_prox.position = Vector2(572, 668)
	add_child(_pag_prox)
	for x in [_pag_ant, _pag_prox]:
		x.custom_minimum_size = Vector2(48, 38)

	# mochila
	var painel := PanelContainer.new()
	painel.position = Vector2(826, 14)
	painel.size = Vector2(440, 640)
	painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.BORDA, 2, 12))
	add_child(painel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	painel.add_child(pv)
	var topo := HBoxContainer.new()
	pv.add_child(topo)
	_mochila_titulo = Tema.label("", 22, Tema.OURO, true)
	_mochila_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_mochila_titulo)
	topo.add_child(Tema.botao("Expedição", abrir_expedicao))
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(412, 520)
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(rol2)
	_mochila = VBoxContainer.new()
	_mochila.add_theme_constant_override("separation", 4)
	_mochila.custom_minimum_size = Vector2(400, 0)
	rol2.add_child(_mochila)
	_msg = Tema.label("", 14, Tema.OURO)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	_msg.custom_minimum_size = Vector2(410, 0)
	pv.add_child(_msg)
	atualizar()


# ================================================================ lista de Místicos

## Poder mostrado na carta: o PM (já junta ATK, DEF, HP e nível).
static func poder(m: Mistico) -> int:
	return m.pm()


func filtrados() -> Array:
	var r: Array = []
	var num := TelaBestiario.ordem_bestiario()
	for m in jogador.estabulo:
		if busca != "" and not m.nome_exibido().to_lower().contains(busca.to_lower()) and not m.nome.to_lower().contains(busca.to_lower()):
			continue
		if elemento != "" and not elemento in m.elementos:
			continue
		if raridade != "" and m.raridade != raridade:
			continue
		if so_favoritos and not m.favorito:
			continue
		if so_cintilantes and not m.cintilante:
			continue
		if so_lendarias and not m.raridade in ["lendaria", "suprema"]:
			continue
		r.append(m)
	var idx := {}
	for i in jogador.estabulo.size():
		idx[jogador.estabulo[i]] = i
	match ordem:
		"poder":
			r.sort_custom(func(a, b): return a.pm() > b.pm())
		"nivel":
			r.sort_custom(func(a, b): return a.nivel > b.nivel if a.nivel != b.nivel else a.pm() > b.pm())
		"recente":
			r.sort_custom(func(a, b): return idx[a] > idx[b])
		"nome":
			r.sort_custom(func(a, b): return a.nome_exibido().naturalnocasecmp_to(b.nome_exibido()) < 0)
		"numero":
			r.sort_custom(func(a, b): return num.find(a.especie_id) < num.find(b.especie_id))
	return r


func atualizar() -> void:
	for c in _grade.get_children():
		c.queue_free()
	var tem := especies_que_tem()
	var total_especies := Dados.total_bestiario(tem)
	_contagem.text = "Místicos %d   ·   Espécies %d/%d" % [jogador.estabulo.size(), tem.size(), total_especies]
	var filtro := str([aba, busca, ordem, elemento, raridade, so_favoritos, so_cintilantes, so_lendarias])
	if filtro != _filtro_antes:  # filtro novo começa da primeira página
		pagina = 0
		_filtro_antes = filtro
	if aba == "especies":
		_montar_especies(tem)
	else:
		var lista := _paginar(filtrados())
		for m in lista:
			_grade.add_child(_carta(m))
		if lista.is_empty():
			_grade.add_child(Tema.label("Nenhum Místico com esses filtros.", 16, Tema.TEXTO_SUAVE))
	_montar_mochila()


## Recorta a página atual e atualiza a barra de páginas.
func _paginar(lista: Array) -> Array:
	var n := maxi(1, ceili(lista.size() / float(POR_PAGINA)))
	pagina = clampi(pagina, 0, n - 1)
	_pag_txt.text = "Página %d de %d  ·  %d no filtro" % [pagina + 1, n, lista.size()]
	_pag_ant.disabled = pagina == 0
	_pag_prox.disabled = pagina >= n - 1
	for x in [_pag_ant, _pag_prox, _pag_txt]:
		x.visible = n > 1
	_rolagem.scroll_vertical = 0
	return lista.slice(pagina * POR_PAGINA, (pagina + 1) * POR_PAGINA)


func especies_que_tem() -> Dictionary:
	var r := {}
	for m in jogador.estabulo:
		r[m.especie_id] = true
	return r


func _carta(m: Mistico) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(254, 196)
	var cor := Tema.cor_elemento(String(m.elementos[0]) if not m.elementos.is_empty() else "")
	b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2, 14, Tema.OURO if m.cintilante else cor.darkened(0.2), 2, 6))
	b.add_theme_stylebox_override("hover", Tema.caixa(Tema.PAINEL_2.lightened(0.08), 14, cor, 3, 6))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL, 14, cor, 3, 6))
	b.pressed.connect(func(): abrir_criatura(m))
	var a := ArteCriatura.new()
	a.de_mistico(m)
	a.position = Vector2(60, 30)
	a.size = Vector2(134, 112)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(a)
	var pw := Tema.label("%d" % poder(m), 26, Tema.OURO, true)
	pw.position = Vector2(12, 4)
	b.add_child(pw)
	var pl := Tema.label("PODER", 10, Tema.TEXTO_SUAVE)
	pl.position = Vector2(14, 34)
	b.add_child(pl)
	var nv := Tema.label("Nv %d" % m.nivel, 14, Tema.TEXTO_SUAVE)
	nv.position = Vector2(196, 8)
	b.add_child(nv)
	if m.favorito:
		var f := Tema.label("★", 20, Tema.OURO, true)
		f.position = Vector2(222, 150)
		b.add_child(f)
	if m.cintilante:
		var ci := Tema.label("✦ Cintilante", 12, Tema.OURO, true)
		ci.position = Vector2(150, 30)
		b.add_child(ci)
	var nome := Tema.label(m.nome_exibido(), 16, Tema.TEXTO, true)
	nome.position = Vector2(12, 146)
	nome.size = Vector2(206, 22)
	nome.clip_text = true
	b.add_child(nome)
	# barrinha de HP (duas faixas: fundo e vida)
	var pct := clampf(float(m.hp) / maxf(1.0, m.hp_max), 0.0, 1.0)
	var fundo_hp := ColorRect.new()
	fundo_hp.color = Color(0, 0, 0, 0.45)
	fundo_hp.position = Vector2(12, 176)
	fundo_hp.size = Vector2(228, 7)
	fundo_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fundo_hp)
	var vida := ColorRect.new()
	vida.color = Color("#3ddc84") if pct > 0.5 else (Color("#ffc23d") if pct > 0.2 else Color("#ff4d4d"))
	vida.position = Vector2(12, 176)
	vida.size = Vector2(228 * pct, 7)
	vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vida)
	if uid_fora(m.uid) != "":
		var fo := Tema.label(uid_fora(m.uid), 11, Tema.RUIM)
		fo.position = Vector2(12, 56)
		b.add_child(fo)
	return b


## Onde está o Místico, se não está disponível (expedição, aprendiz ou serviço).
func uid_fora(uid: String) -> String:
	return jogador.onde_esta(uid)


## Aba "Espécies": todas, na ordem do Bestiário; as que o jogador não tem ficam em sombra.
func _montar_especies(tem: Dictionary) -> void:
	var num := TelaBestiario.ordem_bestiario()
	var passam: Array = []
	for id in num:
		var e: Dictionary = Dados.especies[id]
		if elemento != "" and not elemento in e.elementos:
			continue
		if raridade != "" and e.raridade != raridade:
			continue
		if so_lendarias and not e.raridade in ["lendaria", "suprema"]:
			continue
		var visto := int(jogador.diario.especies_vistas.get(Progressao.especie_base(id), 0)) > 0
		var nome: String = e.nome if (tem.has(id) or visto) else "???"
		if busca != "" and not nome.to_lower().contains(busca.to_lower()):
			continue
		passam.append([id, nome])
	for par in _paginar(passam):
		var id: String = par[0]
		var nome: String = par[1]
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(254, 150)
		p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2 if tem.has(id) else Color(Tema.PAINEL, 0.8), 14, Tema.BORDA, 1, 6))
		var c := Control.new()
		p.add_child(c)
		var a := ArteCriatura.new()
		a.especie_id = id
		a.position = Vector2(60, 4)
		a.size = Vector2(120, 100)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(a)
		if not tem.has(id):
			a.sombra = ArteCriatura.sombra_de(jogador, id) if ArteCriatura.estado_especie(jogador, id) != "capturada" else ArteCriatura.Sombra.SOMBRA
		var n := Tema.label("#%d  %s" % [num.find(id) + 1, nome], 15, Tema.TEXTO if tem.has(id) else Tema.TEXTO_SUAVE, tem.has(id))
		n.position = Vector2(6, 108)
		c.add_child(n)
		_grade.add_child(p)


func abrir_criatura(m: Mistico) -> void:
	var cena: Control = load("res://scenes/criatura.tscn").instantiate()
	cena.jogador = jogador
	cena.indice = jogador.estabulo.find(m)
	_abrir_sub(cena, Vector2(30, 58))  # em cima à esquerda: embaixo cobria os botões da ficha


func _abrir_sub(cena: Control, onde := Vector2(930, 666)) -> void:
	if _sub:
		_sub.queue_free()
	_sub = cena
	add_child(cena)
	var voltar := Tema.botao("Voltar à Coleção", func():
		cena.queue_free()
		_sub = null
		atualizar())
	voltar.position = onde
	cena.add_child(voltar)


# ================================================================ mochila

func _montar_mochila() -> void:
	for c in _mochila.get_children():
		c.queue_free()
	_mochila_titulo.text = ("Mochila %d/%d" % [Colecao.itens_na_mochila(jogador), Colecao.limite_mochila()]) if Colecao.limite_mochila() > 0 \
		else "Mochila  (%d itens)" % Colecao.itens_na_mochila(jogador)
	var por_cat := {}
	var ids: Array = jogador.inventario.itens.keys()
	ids.sort()
	for id in ids:
		if int(jogador.inventario.itens[id]) <= 0 or String(id).begins_with("frag_"):
			continue
		var cat := Colecao.categoria(id)
		if not por_cat.has(cat):
			por_cat[cat] = []
		por_cat[cat].append(id)
	for cat in ["cura", "selos", "frutas", "incensos", "cartas", "materiais"]:
		if not por_cat.has(cat):
			continue
		_mochila.add_child(Tema.label(Colecao.NOME_CATEGORIA[cat] + ("  (★ = padrão)" if cat == "selos" else ""), 17, Tema.OURO, true))
		for id in por_cat[cat]:
			_mochila.add_child(_linha_item(id))
	var frags := 0
	for id in ids:
		if String(id).begins_with("frag_"):
			frags += int(jogador.inventario.itens[id])
	if frags > 0:
		_mochila.add_child(Tema.label("Fragmentos de espécie: %d (na ficha de cada Místico)" % frags, 14, Tema.TEXTO_SUAVE))


func _linha_item(id: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_child(Tema.icone_item(id, 40))
	var nome := Tema.label(_nome_item(id), 15)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	h.add_child(nome)
	h.add_child(Tema.label("×%d" % jogador.inventario.quantidade(id), 15, Tema.OURO))
	if id in Colecao.INCENSOS:
		var restante := Colecao.efeito_restante(jogador, id)
		var b := Tema.botao("Usar" if restante <= 0 else "+30 min", func(): usar(id))
		b.tooltip_text = "Acesa: %d min restantes" % ceili(restante / 60.0) if restante > 0 else ""
		h.add_child(b)
	if id.begins_with("selo_"):
		var s := id.substr(5)
		var b2 := Button.new()
		b2.text = "★" if jogador.selo_padrao == s else "☆"  # a frase inteira espremia o nome do selo
		b2.tooltip_text = "Este é o selo padrão" if jogador.selo_padrao == s else "Usar como selo padrão"
		b2.custom_minimum_size = Vector2(44, 0)
		b2.add_theme_color_override("font_disabled_color", Tema.OURO)
		b2.disabled = jogador.selo_padrao == s
		b2.add_theme_font_size_override("font_size", 13)
		b2.pressed.connect(func(): jogador.selo_padrao = s; _msg.text = "Selo padrão: %s." % _nome_item(id); atualizar())
		h.add_child(b2)
	if Colecao.categoria(id) != "materiais":
		var preco := Colecao.preco_venda(id)
		var v1 := Button.new()
		v1.text = "Vender 1"
		v1.tooltip_text = "+%d Aço Negro" % preco
		v1.add_theme_font_size_override("font_size", 13)
		v1.pressed.connect(func(): vender(id, 1))
		h.add_child(v1)
		var vt := Button.new()
		vt.text = "Tudo"
		vt.tooltip_text = "Vender todos: +%d Aço Negro" % (preco * jogador.inventario.quantidade(id))
		vt.add_theme_font_size_override("font_size", 13)
		vt.pressed.connect(func(): vender(id, -1))
		h.add_child(vt)
	return h


func _nome_item(id: String) -> String:
	if Dados.itens.has(id):
		return String(Dados.itens[id].nome)
	if id.begins_with("pedra_"):
		return "Pedra de " + Dados.nome_elemento(id.substr(6))
	return id


func usar(id: String) -> void:
	var r := Colecao.usar_efeito(jogador, id)
	_msg.text = r if r != "" else "%s acesa: %d min." % [_nome_item(id), ceili(Colecao.efeito_restante(jogador, id) / 60.0)]
	if mundo and mundo.has_method("_atualizar_efeitos_hud"):
		mundo._atualizar_efeitos_hud()
	atualizar()


func vender(id: String, qtd: int) -> void:
	var n := jogador.inventario.quantidade(id) if qtd < 0 else mini(qtd, jogador.inventario.quantidade(id))
	var ganho := Colecao.vender(jogador, id, qtd)
	if ganho > 0:
		_msg.text = "Vendeu %d× %s: +%d Aço Negro." % [n, _nome_item(id), ganho]
	if mundo and mundo.has_method("_atualizar_hud"):
		mundo._atualizar_hud()
	atualizar()


func descartar(id: String) -> void:
	if Colecao.descartar(jogador, id, 1):
		_msg.text = "Descartou 1× %s." % _nome_item(id)
	atualizar()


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
			_msg.text = "O batedor voltou para casa."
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
			_msg.text = "Expedição a caminho! Feche o jogo e volte depois."
			atualizar(), true))
	_abrir_sub(raiz)
