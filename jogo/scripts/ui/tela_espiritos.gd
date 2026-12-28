class_name TelaEspiritos
extends Control
## Tela dos Espíritos (Fase N, briefing 4.4), em duas abas no topo.
## Espíritos: o escolhido no pedestal à esquerda (efeitos, estrela, equipar); decks, equipados e coleção à direita.
## Relíquias: os encaixes do espírito à esquerda; a bolsa à direita, com os botões da relíquia escolhida embaixo.

signal mudou

const PAINEL := Rect2(600, 62, 660, 594)
const PLURAL := {"amuleto": "Amuletos", "anel": "Anéis", "cristal": "Cristais", "selo": "Selos"}

var jogador: Jogador
var sel := ""
var filtro := ""  # "" = todos, ou uma raridade
var so_meus := false
var aba := "espiritos"  # "espiritos" ou "reliquias"
var saindo := false  # escolhendo qual espírito equipado sai para o sel entrar
var fusao: TelaFusao  # testes
var encaixe := -1  # encaixe de relíquia escolhido no espírito sel (-1 = a tela escolhe)
var rel := ""  # uid da relíquia da bolsa escolhida
var peca := ""  # filtro da bolsa: "" = todas, ou amuleto, anel, cristal, selo
var _confirmar := ""  # o que o 2º toque confirma: uid (destrói a do encaixe) ou "d:uid" (desmontar)
var msg := ""
var _arte: TextureRect
var _arte_y := 0.0
var _tempo := 0.0
var _rolagem: ScrollContainer
var _rolado := {}  # onde cada lista estava, para não pular para o começo a cada toque
var btn_bau: Button  # testes
var btn_decks: Array = []  # testes
var btn_montar: Button  # testes
var btn_rel := {}  # testes: por, nivel, desmontar, tirar
var abertura: AberturaBau  # testes
var _rng_bau := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	if sel == "":
		sel = _primeiro()
	_montar()


func _primeiro() -> String:
	if not jogador.espiritos_equipados.is_empty():
		return String(jogador.espiritos_equipados[0])
	return String(jogador.espiritos.keys()[0]) if not jogador.espiritos.is_empty() else String(Espiritos.lista()[0].id)


func _process(dt: float) -> void:
	_tempo += dt
	if is_instance_valid(_arte):
		_arte.position.y = _arte_y + sin(_tempo * 1.6) * 6.0


static func arte(id: String) -> Texture2D:
	var p := "res://arte/criaturas/espirito_%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null


func _montar() -> void:
	if is_instance_valid(_rolagem) and not _rolagem.is_queued_for_deletion():
		_rolado[_rolagem.get_meta("lista")] = _rolagem.scroll_vertical
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
	btn_rel = {}
	btn_bau = null
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	if ResourceLoader.exists("res://arte/reinos/espiritos_fundo.png"):
		var f := TextureRect.new()
		f.texture = load("res://arte/reinos/espiritos_fundo.png")
		f.size = Vector2(1280, 720)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		f.modulate = Color(0.55, 0.55, 0.7)
		add_child(f)
	_montar_topo()
	var p := PecasGinasio.painel(self, PAINEL, Color(Tema.PAINEL, 0.94), Tema.BORDA, 2, 16)
	if aba == "reliquias":
		_preparar_reliquias()
		_montar_encaixes()
		_montar_bolsa(p)
	else:
		_montar_pedestal()
		_montar_lista(p)
	_botoes_de_baixo()
	if msg != "":
		var fita := PecasGinasio.painel(self, Rect2(24, 566, 560, 32), Color("#120c26", 0.9), Color(Tema.OURO, 0.6), 1, 10)
		var m := PecasGinasio.texto(fita, msg, 15, Tema.OURO, Rect2(8, 4, 544, 24), 1)
		m.autowrap_mode = TextServer.AUTOWRAP_OFF
		m.clip_text = true
		m.tooltip_text = msg


func _montar_topo() -> void:
	var topo := ColorRect.new()
	topo.color = Color(Tema.FUNDO, 0.72)
	topo.size = Vector2(1280, 56)
	add_child(topo)
	var k := 0
	for a in [["espiritos", "Espíritos"], ["reliquias", "Relíquias (%d)" % jogador.reliquias.size()]]:
		var b := PecasGinasio.botao(self, a[1], Rect2(24 + k * 190, 6, 182, 44), func():
			aba = a[0]
			saindo = false
			_confirmar = ""
			msg = ""
			_montar(), aba == a[0], 18)
		b.set_meta("aba", a[0])
		k += 1
	var moedas: Array = [["po_espiritual", _milhar(jogador.inventario.quantidade("po_espiritual")) + " Pó"]]
	if aba == "reliquias":
		moedas.append(["aco_negro", (_milhar(jogador.inventario.aco_negro) if jogador.inventario.aco_negro < 1000000 else Tema.curto(jogador.inventario.aco_negro)) + " Aço"])
	else:
		moedas.append(["essencia_arcana", _milhar(jogador.inventario.essencia_arcana) + " Gemas"])
	var x := 440.0
	for m in moedas:
		PecasGinasio.figura(self, "res://arte/itens/%s.png" % m[0], Rect2(x, 11, 34, 34), false)
		PecasGinasio.texto(self, m[1], 17, Tema.TEXTO, Rect2(x + 40, 16, 140, 26))
		x += 180.0
	PecasGinasio.texto(self, "Poder Espiritual %s: +%d%% no time" % [_milhar(Espiritos.poder(jogador)), roundi(Espiritos.bonus_poder(jogador) * 100)], 17, Tema.OURO, Rect2(860, 16, 396, 26), 2)


## Embaixo à esquerda: Fusão e, nos Espíritos, o Baú (nível 20+), que abre aqui com a abertura cinematográfica.
func _botoes_de_baixo() -> void:
	var de_rel := aba == "reliquias"
	var prontas := Reliquias.fusoes_prontas(jogador) if de_rel else Espiritos.fusoes_prontas(jogador)
	var bfu := PecasGinasio.botao(self, ("Fusão de Relíquias" if de_rel else "Fusão") + ("  (%d)" % prontas if prontas > 0 else ""), Rect2(24, 660, 560 if de_rel else 200, 46), func(): abrir_fusao(de_rel))
	bfu.tooltip_text = "Junte relíquias soltas para tentar uma mais rara." if de_rel else "Junte espíritos repetidos para tentar um mais raro."
	if prontas > 0:
		bfu.add_theme_color_override("font_color", Tema.OURO)
	if de_rel:
		return
	var n := BausEspirito.total(jogador)
	var dour := jogador.inventario.quantidade("bau_espiritual_dourado")
	btn_bau = PecasGinasio.botao(self, "Abrir Baú Espiritual  ×%d%s" % [n, ("  (%d dourado%s)" % [dour, "s" if dour > 1 else ""]) if dour > 0 else ""], Rect2(234, 660, 350, 46), _abrir_bau)
	btn_bau.disabled = n <= 0
	btn_bau.tooltip_text = "Do nível 20 do mago em diante, cada nível dá um Baú Espiritual; a cada 5 níveis, um Dourado."


## Abre a Fusão por cima desta tela.
func abrir_fusao(de_reliquias := false) -> void:
	if is_instance_valid(fusao):
		return
	fusao = TelaFusaoReliquias.new() if de_reliquias else TelaFusao.new()
	fusao.jogador = jogador
	add_child(fusao)
	fusao.mudou.connect(func(): mudou.emit())
	fusao.outra.connect(func():
		fusao.free()
		aba = "espiritos" if de_reliquias else "reliquias"
		abrir_fusao(not de_reliquias), CONNECT_DEFERRED)
	fusao.fechou.connect(func():
		fusao.queue_free()
		_montar())


func _abrir_bau() -> void:
	if is_instance_valid(abertura):
		return
	var tipo := "bau_espiritual_dourado" if jogador.inventario.quantidade("bau_espiritual_dourado") > 0 else "bau_espiritual"
	_rng_bau.randomize()
	var res := BausEspirito.abrir(jogador, tipo, _rng_bau)
	if res.is_empty():
		return
	mostrar_abertura(res)


## Toca a abertura de um resultado de baú (também usado pelos testes).
func mostrar_abertura(res: Dictionary) -> void:
	abertura = AberturaBau.new()
	abertura.resultado = res
	abertura.restam = BausEspirito.total(jogador)
	add_child(abertura)
	mudou.emit()  # salva já: o que saiu do baú não se perde se o jogo fechar na animação
	var fechar := func():
		abertura.free()
		if String(res.espirito) != "":
			sel = String(res.espirito)
		_montar()
	abertura.terminou.connect(fechar, CONNECT_DEFERRED)
	abertura.outro.connect(func():
		fechar.call()
		_abrir_bau(), CONNECT_DEFERRED)


func _milhar(n: int) -> String:
	return Rotina.milhar(n)


# ================================================================ espíritos: o escolhido

func _nome(id: String) -> String:
	return String(Espiritos.dados(id).nome)


func _curto(id: String) -> String:
	return _nome(id).get_slice(",", 0)


func _estrelas(id: String) -> String:
	var est := Espiritos.estrelas(jogador, id)
	return "★".repeat(est) + "☆".repeat(5 - est)


func _figura_espirito(id: String, r: Rect2, tem: bool) -> void:
	_arte = TextureRect.new()
	_arte.texture = arte(id)
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arte.position = r.position
	_arte.size = r.size
	_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arte_y = r.position.y
	if not tem:
		_arte.modulate = Color(0, 0, 0, 0.85)
	add_child(_arte)


func _montar_pedestal() -> void:
	var tem := jogador.espiritos.has(sel)
	var est := Espiritos.estrelas(jogador, sel)
	var cor := Espiritos.cor(sel)
	PecasGinasio.texto(self, _nome(sel) if tem else "???", 26, cor, Rect2(24, 62, 560, 36), 1, true)
	PecasGinasio.texto(self, "%s   %s" % [Espiritos.raridade(sel).nome, _estrelas(sel) if tem else ""], 18, cor, Rect2(24, 98, 560, 28), 1, true)
	var ped := PecasGinasio.figura(self, "res://arte/mapa/espiritos_pedestal.png", Rect2(174, 326, 260, 110))
	ped.modulate = Color(1, 1, 1) if tem else Color(0.6, 0.6, 0.7)
	_figura_espirito(sel, Rect2(164, 128, 280, 250), tem)
	if tem:
		_encaixes_pequenos()
	# efeitos: o de agora e, à direita, quanto fica na próxima estrela
	var textos := Espiritos.textos_efeitos(sel, maxi(1, est))
	var prox: Array = Espiritos.textos_efeitos(sel, est + 1) if tem and est < 5 else []
	var alt := 16.0 + textos.size() * 27.0
	var caixa := PecasGinasio.painel(self, Rect2(24, 560 - alt, 560, alt), Color(Tema.PAINEL, 0.92), Color(cor, 0.8), 2, 12)
	for i in textos.size():
		PecasGinasio.texto(caixa, String(textos[i]), 17, Tema.TEXTO, Rect2(16, 8 + i * 27, 400, 26))
		if i < prox.size():
			PecasGinasio.texto(caixa, "%d★: %s" % [est + 1, String(prox[i]).get_slice(" ", 0)], 17, Tema.BOM, Rect2(420, 8 + i * 27, 124, 26), 2)
	if not tem:
		PecasGinasio.texto(self, "Ainda não encontrado. Os incomuns caem em quase tudo: lutas, capturas, totens, torres, mina e baús. Os mais raros saem da Fusão, das raids e dos baús.", 16, Tema.TEXTO, Rect2(32, 574, 544, 76), 1)
		return
	_botao_estrela(est)
	_botao_equipar()


func _botao_estrela(est: int) -> void:
	var r := Rect2(24, 606, 330, 46)
	var c := Espiritos.custo_estrela(jogador, sel)
	if c.is_empty():
		PecasGinasio.botao(self, "★ 5 estrelas: no máximo", r, func(): pass, false, 16).disabled = true
		return
	var faltas: Array = []
	var fe: int = int(c.essencia) - jogador.inventario.essencia_arcana
	var fp: int = int(c.po) - jogador.inventario.quantidade("po_espiritual")
	if fe > 0:
		faltas.append("%d Gemas" % fe)
	if fp > 0:
		faltas.append("%d Pó" % fp)
	var t := "Subir para %d★ · %d Gemas + %d Pó" % [est + 1, c.essencia, c.po]
	if not faltas.is_empty():
		t = "Para %d★ faltam %s" % [est + 1, " e ".join(faltas)]
	var b := PecasGinasio.botao(self, t, r, func(): _fortalecer(), faltas.is_empty(), 16)
	b.disabled = not faltas.is_empty()


func _botao_equipar() -> void:
	var r := Rect2(364, 606, 220, 46)
	if sel in jogador.espiritos_equipados:
		PecasGinasio.botao(self, "Tirar do deck", r, func(): _remover(), false, 16)
		return
	var troca := Espiritos.podem_sair(jogador, sel)
	if troca.size() == 1:  # um só pode sair: troca na hora
		var bt := PecasGinasio.botao(self, "Trocar por %s" % _curto(String(troca[0])), r, func(): _trocar(String(troca[0])), true, 16)
		bt.clip_text = true
	elif troca.size() > 1:
		PecasGinasio.botao(self, "Cancelar a troca" if saindo else "Equipar no lugar de…", r, func():
			saindo = not saindo
			_montar(), not saindo, 16)
	else:
		var be := PecasGinasio.botao(self, "Equipar", r, func(): _equipar(), true, 16)
		var motivo := Espiritos.pode_equipar(jogador, sel)
		be.disabled = motivo != ""
		be.tooltip_text = motivo
		if motivo != "" and msg == "":
			msg = motivo


## Os encaixes ao lado do pedestal: tocar abre a aba Relíquias naquele encaixe.
func _encaixes_pequenos() -> void:
	var enc := Reliquias.encaixes(jogador, sel)
	for i in enc.size():
		var r := Reliquias.buscar(jogador, Reliquias.no_encaixe(jogador, sel, i))
		var borda: Color = Reliquias.cor(r.raridade) if not r.is_empty() else Tema.BORDA
		var b := _caixa(self, Rect2(506, 132 + i * 80, 72, 72), Color(Tema.PAINEL_2, 0.92), borda, 3, 36)
		if not r.is_empty():
			PecasGinasio.figura(b, "res://arte/itens/%s.png" % Reliquias.icone(r.id), Rect2(10, 10, 52, 52), false)
			b.tooltip_text = "%s\n%s" % [Reliquias.nome(r), Reliquias.texto_efeito(r)]
		elif enc[i].aberto:
			PecasGinasio.texto(b, "+", 30, Tema.TEXTO, Rect2(0, 13, 72, 44), 1)
			b.tooltip_text = "Encaixe livre: escolha uma relíquia"
		else:
			PecasGinasio.texto(b, "🔒\n%d★" % enc[i].estrela, 15, Tema.TEXTO_SUAVE, Rect2(0, 13, 72, 46), 1)
			b.tooltip_text = "Abre com %d estrelas" % enc[i].estrela
		b.pressed.connect(func():
			encaixe = i
			aba = "reliquias"
			_confirmar = ""
			msg = ""
			_montar())


func _caixa(pai: Control, r: Rect2, cor: Color, borda: Color, larg := 2, raio := 12) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	b.add_theme_stylebox_override("normal", Tema.caixa(cor, raio, borda, larg, 2))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2f72"), raio, Tema.OURO, larg, 2))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16122a"), raio, Tema.OURO, larg, 2))
	pai.add_child(b)
	return b


# ================================================================ espíritos: decks, equipados e coleção

func usar_deck(i: int) -> void:
	if not Espiritos.usar_deck(jogador, i):
		return
	saindo = false
	encaixe = -1
	msg = "Deck %s em uso." % Espiritos.DECKS[i][0] if not jogador.espiritos_equipados.is_empty() else "Deck %s vazio: equipe um por um ou toque em Montar sozinho." % Espiritos.DECKS[i][0]
	if not jogador.espiritos_equipados.is_empty():
		sel = String(jogador.espiritos_equipados[0])
	Som.efeito("bonus")
	mudou.emit()
	_montar()


func _montar_lista(p: Control) -> void:
	btn_decks = []
	var d := Espiritos.decks(jogador)
	for i in Espiritos.DECKS.size():
		var n: int = d.lista[i].size()
		var b := PecasGinasio.botao(p, "%s  %d" % [Espiritos.DECKS[i][0], n], Rect2(12 + i * 116, 10, 110, 42), usar_deck.bind(i), i == int(d.ativo), 16)
		b.tooltip_text = "Deck %s: %s" % [Espiritos.DECKS[i][0], ", ".join(d.lista[i].map(func(id): return _curto(String(id)))) if n > 0 else "vazio"]
		btn_decks.append(b)
	btn_montar = PecasGinasio.botao(p, "Montar sozinho", Rect2(480, 10, 168, 42), func():
		Espiritos.montar_deck(jogador)
		saindo = false
		msg = "Deck %s montado com os melhores que você tem." % Espiritos.DECKS[int(Espiritos.decks(jogador).ativo)][0]
		Som.efeito("bonus")
		mudou.emit()
		_montar(), false, 16)
	btn_montar.disabled = jogador.espiritos.is_empty() or Espiritos.espacos(jogador) == 0
	btn_montar.tooltip_text = "Escolhe os melhores espíritos para o deck aberto."
	PecasGinasio.texto(p, "Toque em quem vai sair" if saindo else "Equipados: %d de %d" % [jogador.espiritos_equipados.size(), Espiritos.espacos(jogador)], 17, Tema.BOM if saindo else Tema.OURO, Rect2(16, 60, 600, 26))
	var total := maxi(6, Espiritos.espacos(jogador))  # o marco Quarto Espírito da Árvore Arcana dá um 7º
	for i in total:
		_espaco(p, i, Rect2(14 + i * (106 if total <= 6 else 91), 90, 76, 76))
	# filtros
	var donos := Espiritos.lista().filter(func(e): return jogador.espiritos.has(String(e.id))).size()
	var x := 12.0
	for f in ["", "incomum", "raro", "epico", "lendario"]:
		var nome: String = "Todos %d/%d" % [donos, Espiritos.lista().size()] if f == "" else String(Espiritos.cfg().raridades[f].nome)
		var larg := 118.0 if f == "" else 92.0
		_filtro(p, nome, Rect2(x, 178, larg, 40), f == filtro, func(): filtro = f)
		x += larg + 6.0
	_filtro(p, "Só os meus", Rect2(x, 178, 648 - x, 40), so_meus, func(): so_meus = not so_meus)
	var g := _rolo(p, "espiritos_%s_%s" % [filtro, so_meus], Rect2(12, 228, 640, 354), 5)
	var ids: Array = []
	for dono in [true, false]:  # primeiro os seus, do mais raro ao mais simples; depois os que faltam
		if so_meus and not dono:
			continue
		var ordem: Array = Espiritos.ORDEM.duplicate()
		if dono:
			ordem.reverse()
		for rar in ordem:
			if filtro == "" or filtro == rar:
				for e in Espiritos.lista():
					if String(e.raridade) == rar and jogador.espiritos.has(String(e.id)) == dono:
						ids.append(String(e.id))
	for id in ids:
		_carta(g, id)
	if ids.is_empty():
		var l := Tema.label("Você ainda não tem nenhum destes.", 17, Tema.TEXTO_SUAVE)
		g.columns = 1
		g.add_child(l)


func _filtro(p: Control, t: String, r: Rect2, ligado: bool, fn: Callable) -> void:
	var b := _caixa(p, r, Color("#4a2f86") if ligado else Tema.PAINEL_2, Tema.OURO if ligado else Tema.BORDA, 2, 10)
	b.text = t
	b.add_theme_font_size_override("font_size", 15)
	b.set_meta("filtro", t)
	b.pressed.connect(func():
		fn.call()
		_montar())


## Lista que rola e lembra onde estava depois de cada toque.
func _rolo(p: Control, lista: String, r: Rect2, colunas: int) -> GridContainer:
	_rolagem = ScrollContainer.new()
	_rolagem.set_meta("lista", lista)
	_rolagem.position = r.position
	_rolagem.size = r.size
	_rolagem.custom_minimum_size = r.size
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(_rolagem)
	var g := GridContainer.new()
	g.columns = colunas
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_rolagem.add_child(g)
	if int(_rolado.get(lista, 0)) > 0:
		_voltar_rolagem(_rolagem, int(_rolado[lista]))
	return g


func _voltar_rolagem(rol: ScrollContainer, y: int) -> void:
	await get_tree().process_frame  # a lista só sabe a altura dela no quadro seguinte
	if is_instance_valid(rol):
		rol.scroll_vertical = y


func _espaco(p: Control, i: int, r: Rect2) -> void:
	var aberto := i < Espiritos.espacos(jogador)
	var id := String(jogador.espiritos_equipados[i]) if i < jogador.espiritos_equipados.size() else ""
	var borda := Tema.BORDA
	if id != "":
		borda = Tema.OURO if saindo or id == sel else Espiritos.cor(id)
	var b := _caixa(p, r, Tema.PAINEL_2, borda, 4 if id != "" and (saindo or id == sel) else 2, 38)
	if id != "":
		b.set_meta("espaco", id)
		var tr := PecasGinasio.figura(b, "", Rect2(7, 7, 62, 62), false)
		tr.texture = arte(id)
		b.pressed.connect(tocar_espaco.bind(id))
		b.tooltip_text = ("Trocar " if saindo else "Ver ") + _nome(id)
	elif aberto:
		PecasGinasio.texto(b, "livre", 15, Tema.TEXTO_SUAVE, Rect2(0, 26, r.size.x, 24), 1)
		b.tooltip_text = "Espaço livre: escolha um espírito e toque em Equipar"
	else:
		PecasGinasio.texto(b, "nível\n%d" % Espiritos.nivel_do_espaco(i), 15, Tema.TEXTO_SUAVE, Rect2(0, 15, r.size.x, 46), 1)
		b.tooltip_text = "Abre no nível %d do mago" % Espiritos.nivel_do_espaco(i)


func _carta(g: Control, id: String) -> void:
	var tem := jogador.espiritos.has(id)
	var cor := Espiritos.cor(id)
	var usa := id in jogador.espiritos_equipados
	var b := _caixa(g, Rect2(0, 0, 118, 158), Color("#24352b") if usa else Tema.PAINEL_2, Tema.OURO if id == sel else (cor if tem else Color(cor, 0.35)), 4 if id == sel else 2, 10)
	b.set_meta("espirito", id)
	b.pressed.connect(func():
		sel = id
		saindo = false
		encaixe = -1
		msg = ""
		_montar())
	var tr := PecasGinasio.figura(b, "", Rect2(17, 4, 84, 84), false)
	tr.texture = arte(id)
	if not tem:
		tr.modulate = Color(0, 0, 0, 0.8)
	var n := PecasGinasio.texto(b, _curto(id) if tem else "???", 15, Tema.TEXTO if tem else Tema.TEXTO_SUAVE, Rect2(3, 88, 112, 42), 1)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_theme_constant_override("line_spacing", -3)
	PecasGinasio.texto(b, "★".repeat(Espiritos.estrelas(jogador, id)) if tem else String(Espiritos.raridade(id).nome), 15, cor, Rect2(3, 131, 112, 22), 1)
	if usa:
		PecasGinasio.texto(b, "✓", 20, Tema.BOM, Rect2(8, 2, 26, 26), 0, true)
	var cop := Espiritos.copias(jogador, id)
	if cop > 0:  # repetidos guardados para a Fusão
		var lc := PecasGinasio.texto(b, "×%d" % cop, 16, Tema.OURO, Rect2(58, 4, 54, 22), 2, true)
		lc.add_theme_constant_override("outline_size", 5)
		lc.add_theme_color_override("font_outline_color", Color("#120c26"))
	b.tooltip_text = _nome(id) if tem else "Ainda não encontrado"


## Toque num espaço equipado: na troca, é ele quem sai; fora dela, mostra o espírito (com "Tirar do espaço").
func tocar_espaco(id: String) -> void:
	if saindo:
		_trocar(id)
		return
	sel = id
	encaixe = -1
	msg = ""
	_montar()


func _trocar(sai: String) -> void:
	saindo = false
	if Espiritos.trocar(jogador, sel, sai):
		msg = "%s entrou no lugar de %s." % [Espiritos.dados(sel).nome, Espiritos.dados(sai).nome]
		Som.efeito("bonus")
		mudou.emit()
	_montar()


func _fortalecer() -> void:
	var e := Espiritos.fortalecer(jogador, sel)
	msg = e if e != "" else "%s subiu para %d★!" % [Espiritos.dados(sel).nome, Espiritos.estrelas(jogador, sel)]
	Som.efeito("nivel" if e == "" else "ui_erro")
	if e == "":
		mudou.emit()
	_montar()


func _equipar() -> void:
	if Espiritos.equipar(jogador, sel) == "":
		mudou.emit()
	_montar()


func _remover() -> void:
	Espiritos.remover(jogador, sel)
	mudou.emit()
	_montar()


# ================================================================ relíquias

## Acerta o que estava escolhido: um espírito seu, um encaixe dele e uma relíquia que ainda está na bolsa.
func _preparar_reliquias() -> void:
	if not jogador.espiritos.has(sel) and not jogador.espiritos.is_empty():
		sel = _primeiro()
		encaixe = -1
	var enc := Reliquias.encaixes(jogador, sel) if jogador.espiritos.has(sel) else []
	if encaixe >= enc.size():
		encaixe = -1
	if encaixe < 0:  # o primeiro aberto e vazio; sem nenhum, o primeiro
		for i in enc.size():
			if enc[i].aberto and Reliquias.no_encaixe(jogador, sel, i) == "":
				encaixe = i
				break
		if encaixe < 0 and not enc.is_empty():
			encaixe = 0
	if rel != "" and (Reliquias.buscar(jogador, rel).is_empty() or not Reliquias.onde(jogador, rel).is_empty()):
		rel = ""


## À esquerda: quem recebe as relíquias, os encaixes em linhas e os botões do encaixe escolhido.
func _montar_encaixes() -> void:
	if not jogador.espiritos.has(sel):
		PecasGinasio.texto(self, "As relíquias são presas nos espíritos, e você ainda não tem nenhum.", 18, Tema.TEXTO, Rect2(44, 280, 520, 60), 1)
		return
	var eq: Array = jogador.espiritos_equipados.duplicate()
	if not sel in eq:  # escolhido na coleção: entra na fila mesmo fora do deck
		eq.push_front(sel)
	for i in mini(eq.size(), 8):
		var id := String(eq[i])
		var bq := _caixa(self, Rect2(24 + i * 70, 64, 62, 62), Tema.PAINEL_2, Tema.OURO if id == sel else Color(Espiritos.cor(id), 0.6), 4 if id == sel else 2, 31)
		bq.set_meta("dono", id)
		var tr := PecasGinasio.figura(bq, "", Rect2(6, 6, 50, 50), false)
		tr.texture = arte(id)
		bq.tooltip_text = _nome(id)
		bq.pressed.connect(func():
			sel = id
			encaixe = -1
			_confirmar = ""
			msg = ""
			_montar())
	var cor := Espiritos.cor(sel)
	_figura_espirito(sel, Rect2(34, 138, 140, 140), true)
	PecasGinasio.texto(self, _curto(sel), 26, cor, Rect2(200, 138, 384, 36), 0, true)
	PecasGinasio.texto(self, "%s   %s" % [Espiritos.raridade(sel).nome, _estrelas(sel)], 17, cor, Rect2(200, 174, 384, 26), 0, true)
	var conj := Reliquias.conjuntos_ativos(jogador, sel)
	PecasGinasio.texto(self, "\n".join(conj.map(func(c): return "✓ " + Reliquias.texto_conjunto(c))) if not conj.is_empty() else "Duas peças do mesmo conjunto dão um bônus extra.", 16, Tema.BOM if not conj.is_empty() else Tema.TEXTO, Rect2(200, 206, 384, 78))
	var enc := Reliquias.encaixes(jogador, sel)
	for i in enc.size():
		_linha_encaixe(i, enc[i], Rect2(24, 302 + i * 86, 560, 78))
	var uid := Reliquias.no_encaixe(jogador, sel, encaixe)
	if uid == "":
		return
	var r := Reliquias.buscar(jogador, uid)
	btn_rel["nivel_preso"] = _botao_nivel(self, r, Rect2(24, 606, 330, 46))
	var custo := int(Reliquias.cfg().custo_tirar_aco)
	btn_rel["tirar"] = PecasGinasio.botao(self, "Tirar · %s Aço" % Rotina.milhar(custo), Rect2(364, 606, 220, 46), func():
		_resultado(Reliquias.tirar(jogador, sel, encaixe), "Relíquia de volta à bolsa."), false, 16)
	btn_rel["tirar"].disabled = jogador.inventario.aco_negro < custo


func _linha_encaixe(i: int, e: Dictionary, ret: Rect2) -> void:
	var r := Reliquias.buscar(jogador, Reliquias.no_encaixe(jogador, sel, i))
	var ligado := i == encaixe
	var b := _caixa(self, ret, Color("#3a2f5c") if ligado else Color(Tema.PAINEL, 0.92), Tema.OURO if ligado else (Reliquias.cor(r.raridade) if not r.is_empty() else Tema.BORDA), 3 if ligado else 2)
	b.set_meta("encaixe", i)
	b.pressed.connect(func():
		encaixe = i
		_confirmar = ""
		msg = ""
		_montar())
	if r.is_empty():
		PecasGinasio.texto(b, "+" if e.aberto else "🔒", 30, Tema.TEXTO_SUAVE, Rect2(8, 16, 64, 46), 1)
		PecasGinasio.texto(b, "Encaixe %d livre" % (i + 1) if e.aberto else "Encaixe %d fechado" % (i + 1), 18, Tema.TEXTO, Rect2(84, 12, 460, 28))
		PecasGinasio.texto(b, "Escolha uma relíquia na bolsa ao lado." if e.aberto else "Abre quando este espírito chegar a %d★." % e.estrela, 16, Tema.TEXTO_SUAVE, Rect2(84, 40, 460, 26))
		return
	PecasGinasio.figura(b, "res://arte/itens/%s.png" % Reliquias.icone(r.id), Rect2(10, 9, 60, 60), false)
	PecasGinasio.texto(b, String(Reliquias.peca(r.id).nome), 18, Reliquias.cor(r.raridade), Rect2(84, 10, 330, 28))
	PecasGinasio.texto(b, "nível %d" % int(r.nivel), 16, Tema.OURO, Rect2(420, 12, 126, 26), 2)
	PecasGinasio.texto(b, Reliquias.texto_efeito(r), 16, Tema.TEXTO, Rect2(84, 40, 462, 26))


func _botao_nivel(pai: Control, r: Dictionary, ret: Rect2) -> Button:
	var cn := Reliquias.custo_nivel(r)
	var uid := String(r.uid)
	var pode := cn > 0 and jogador.inventario.aco_negro >= cn
	var b := PecasGinasio.botao(pai, "Nível %d · %s Aço" % [int(r.nivel) + 1, Rotina.milhar(cn)] if cn > 0 else "Nível máximo", ret, func():
		_resultado(Reliquias.fortalecer(jogador, uid), _texto_nivel(uid, int(r.nivel) + 1)), false, 16)
	b.disabled = not pode
	b.tooltip_text = "Falta Aço Negro." if cn > 0 and not pode else "Cada nível soma 10% do valor da relíquia."
	return b


## Relíquias soltas, iguais de nível 1 numa carta só: [{r, n, motivo}], primeiro as que entram no encaixe.
func _pilhas() -> Array:
	var pilhas := {}
	for r in jogador.reliquias:
		if not Reliquias.onde(jogador, String(r.uid)).is_empty() or (peca != "" and String(Reliquias.peca(r.id).peca) != peca):
			continue
		var k := "%s|%s" % [r.id, r.raridade] if int(r.nivel) <= 1 else String(r.uid)
		if not pilhas.has(k):
			var m := Reliquias.pode_por(jogador, sel, encaixe, String(r.uid)) if jogador.espiritos.has(sel) and encaixe >= 0 else ""
			pilhas[k] = {"r": r, "n": 0, "motivo": m}
		pilhas[k].n += 1
	var l := pilhas.values()
	l.sort_custom(func(a, b):
		if (a.motivo == "") != (b.motivo == ""):
			return a.motivo == ""
		var ra := Reliquias.RARIDADES.find(String(a.r.raridade))
		var rb := Reliquias.RARIDADES.find(String(b.r.raridade))
		if ra != rb:
			return ra > rb
		return int(a.r.nivel) > int(b.r.nivel) if int(a.r.nivel) != int(b.r.nivel) else String(a.r.id) < String(b.r.id))
	return l


## Esta relíquia, no encaixe escolhido, fecha um conjunto com outra que já está no espírito?
func _fecha_conjunto(r: Dictionary) -> bool:
	if not jogador.espiritos.has(sel) or encaixe < 0:
		return false
	for i in Reliquias.encaixes(jogador, sel).size():
		var o := Reliquias.buscar(jogador, Reliquias.no_encaixe(jogador, sel, i))
		if i != encaixe and not o.is_empty() and Reliquias.peca(o.id).conjunto == Reliquias.peca(r.id).conjunto:
			return true
	return false


func _montar_bolsa(p: Control) -> void:
	var soltas := jogador.reliquias.filter(func(r): return Reliquias.onde(jogador, String(r.uid)).is_empty()).size()
	PecasGinasio.texto(p, "Bolsa: %d solta%s" % [soltas, "" if soltas == 1 else "s"], 19, Tema.OURO, Rect2(16, 12, 300, 28), 0, true)
	if jogador.espiritos.has(sel):
		PecasGinasio.texto(p, "para o encaixe %d de %s" % [encaixe + 1, _curto(sel)], 16, Tema.TEXTO_SUAVE, Rect2(270, 14, 374, 26), 2)
	var k := 0
	for f in ["", "amuleto", "anel", "cristal", "selo"]:
		_filtro(p, "Todas" if f == "" else String(PLURAL[f]), Rect2(12 + k * 128, 46, 122, 40), peca == f, func():
			peca = f
			rel = "")
		k += 1
	var l := _pilhas()
	var g := _rolo(p, "reliquias_" + peca, Rect2(12, 96, 640, 334), 2)
	if l.is_empty():
		g.columns = 1
		var n := Tema.label("Nada aqui ainda. Relíquias caem em lutas, torres, raids (o conjunto do reino), na mina, nos totens e nos baús.", 17, Tema.TEXTO)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(610, 0)
		g.add_child(n)
	if rel == "" and not l.is_empty():
		rel = String(l[0].r.uid)
	for x in l:
		_carta_reliquia(g, x)
	_montar_acoes(p)


func _carta_reliquia(g: Control, x: Dictionary) -> void:
	var r: Dictionary = x.r
	var uid := String(r.uid)
	var cor := Reliquias.cor(r.raridade)
	var b := _caixa(g, Rect2(0, 0, 306, 106), Color("#3a2f5c") if uid == rel else Tema.PAINEL_2, Tema.OURO if uid == rel else cor, 4 if uid == rel else 2, 10)
	b.set_meta("reliquia", uid)
	b.pressed.connect(func():
		rel = uid
		_confirmar = ""
		msg = ""
		_montar())
	var fig := PecasGinasio.figura(b, "res://arte/itens/%s.png" % Reliquias.icone(r.id), Rect2(10, 21, 64, 64), false)
	var preso := String(x.motivo) != ""
	if preso:
		fig.modulate = Color(0.6, 0.6, 0.66)
	PecasGinasio.texto(b, String(Reliquias.peca(r.id).nome), 17, cor, Rect2(84, 7, 214, 26))
	PecasGinasio.texto(b, Reliquias.texto_efeito(r), 15, Tema.TEXTO, Rect2(84, 32, 214, 44))
	var baixo := "nível %d" % int(r.nivel) + ("  ·  ×%d" % x.n if int(x.n) > 1 else "")
	PecasGinasio.texto(b, baixo, 15, Tema.OURO if int(r.nivel) > 1 or int(x.n) > 1 else Tema.TEXTO_SUAVE, Rect2(84, 78, 110, 22))
	if not preso and _fecha_conjunto(r):
		PecasGinasio.texto(b, "conjunto!", 15, Tema.BOM, Rect2(190, 78, 108, 22), 2)


## A relíquia escolhida na bolsa: o que ela dá, contra a que está no encaixe, e os três botões.
func _montar_acoes(p: Control) -> void:
	var barra := PecasGinasio.painel(p, Rect2(12, 438, 636, 146), Color("#120c26", 0.85), Tema.BORDA, 2, 12)
	var r := Reliquias.buscar(jogador, rel)
	if r.is_empty():
		PecasGinasio.texto(barra, "Escolha uma relíquia para ver o que dá para fazer com ela.", 16, Tema.TEXTO_SUAVE, Rect2(16, 56, 604, 28), 1)
		return
	var uid := String(r.uid)
	PecasGinasio.texto(barra, "%s: %s" % [Reliquias.peca(r.id).nome, Reliquias.texto_efeito(r)], 17, Reliquias.cor(r.raridade), Rect2(14, 8, 610, 26))
	var dono := jogador.espiritos.has(sel) and encaixe >= 0
	var atual := Reliquias.buscar(jogador, Reliquias.no_encaixe(jogador, sel, encaixe)) if dono else {}
	var motivo := Reliquias.pode_por(jogador, sel, encaixe, uid) if dono else "Você ainda não tem um espírito."
	if motivo != "":
		PecasGinasio.texto(barra, motivo, 16, Tema.RUIM, Rect2(14, 34, 610, 24))
	elif not atual.is_empty():
		PecasGinasio.texto(barra, "No encaixe agora: %s" % Reliquias.texto_efeito(atual), 16, Tema.TEXTO, Rect2(14, 34, 610, 24))
	else:
		PecasGinasio.texto(barra, "O encaixe %d está livre." % (encaixe + 1), 16, Tema.TEXTO, Rect2(14, 34, 610, 24))
	var fecha := motivo == "" and _fecha_conjunto(r)
	PecasGinasio.texto(barra, ("Fecha o conjunto! " if fecha else "") + Reliquias.texto_conjunto(String(Reliquias.peca(r.id).conjunto)), 15, Tema.BOM if fecha else Tema.TEXTO_SUAVE, Rect2(14, 59, 610, 24))
	var certeza := _confirmar == uid
	var bp := PecasGinasio.botao(barra, "Pôr no encaixe" if atual.is_empty() else ("Destruir e trocar" if certeza else "Trocar"), Rect2(12, 92, 204, 44), func():
		if not atual.is_empty() and _confirmar != uid:
			_confirmar = uid
			msg = "A do encaixe será destruída. Toque de novo, ou use Tirar antes."
			_montar()
			return
		_confirmar = ""
		_resultado(Reliquias.por(jogador, sel, encaixe, uid), "Relíquia presa ao espírito."), motivo == "", 16)
	bp.disabled = motivo != ""
	btn_rel["por"] = bp
	btn_rel["nivel"] = _botao_nivel(barra, r, Rect2(224, 92, 204, 44))
	var valiosa := int(r.nivel) > 1 or String(r.raridade) in ["epica", "lendaria"]  # essas pedem o segundo toque
	var chave := "d:" + uid
	btn_rel["desmontar"] = PecasGinasio.botao(barra, "Desmontar mesmo" if _confirmar == chave else "Desmontar · +%d Pó" % int(Reliquias.cfg().raridades[r.raridade].po_desmontar), Rect2(436, 92, 188, 44), func():
		if valiosa and _confirmar != chave:
			_confirmar = chave
			msg = "Ela some da bolsa. Toque de novo para desmontar."
			_montar()
			return
		_confirmar = ""
		msg = Reliquias.desmontar(jogador, uid)
		mudou.emit()
		_montar(), false, 16)


func _resultado(erro: String, ok: String) -> void:
	msg = erro if erro != "" else ok
	if erro == "":
		mudou.emit()
	_montar()


## O botão "Fechar [Esc]" do mundo volta para a frente depois de remontar a tela.
func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)


## Nos níveis 7, 9 e 10 de uma relíquia equipada a aura do mago acende ou cresce.
func _texto_nivel(uid: String, n: int) -> String:
	var t := "Relíquia no nível %d." % n
	if n in AuraMago.NIVEIS and String(AuraMago.fonte(jogador).get("uid", "")) == uid:
		t += [" A aura do mago acendeu!", " A aura do mago ficou mais forte!", " A aura do mago está no máximo!"][AuraMago.grau_do_nivel(n) - 1]
	return t
