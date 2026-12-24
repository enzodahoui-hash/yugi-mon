class_name TelaCreche
extends Control
## Creche dos Místicos: à esquerda, as famílias em que você tem macho e fêmea livres; à direita, o casal no ninho,
## o ovo que vem vindo e o que o filhote pode herdar; embaixo, todos os machos e fêmeas da família para trocar.

signal mudou
signal abrir_ovos

const ROSA := Color("#ffb3d9")
const AZUL := Color("#8fc4ff")
const NOMES := {"hp": "HP", "atk": "ATK", "def": "DEF"}
const POR_LINHA := 40  # cartões por sexo; os de melhor IV vêm primeiro

var jogador: Jogador
var base := ""  # família aberta
var botoes := {}  # testes
var _msg := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.985)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := Creche.pais(jogador)
	if not p.is_empty():
		base = Progressao.especie_base(p[0].especie_id)
	atualizar()


func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg := 0.0, forte := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.size = Vector2(larg, tam + 8)
		l.set_deferred("size", Vector2(larg, tam + 8))
	pai.add_child(l)
	return l


func _botao(b: Button, p: Vector2, tam: Vector2, pai: Control) -> void:
	b.position = p
	b.custom_minimum_size = tam
	b.clip_text = true
	b.set_deferred("size", tam)
	pai.add_child(b)


func _painel(r: Rect2, cor: Color, borda := 2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#15112a").lerp(cor, 0.08), 16, Color(cor, 0.8), borda, 0))
	add_child(p)
	return p


func _arte(id: String, r: Rect2, pai: Control, m: Mistico = null) -> void:
	if m:  # um indivíduo: com a arte de fêmea e a cor de Cintilante dele
		var a := ArteCriatura.new()
		a.animar = false
		a.de_mistico(m)
		a.position = r.position
		a.size = r.size
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pai.add_child(a)
		return
	var im := TextureRect.new()
	im.texture = load("res://arte/criaturas/%s.png" % id) if ResourceLoader.exists("res://arte/criaturas/%s.png" % id) else null
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.position = r.position
	im.size = r.size
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(im)


func _clicavel(p: Control, f: Callable) -> void:
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			f.call())


func atualizar() -> void:
	for n in get_children().slice(1):
		if not n.has_meta("fechar_modal"):
			n.queue_free()
	botoes = {}
	var linhas := Creche.linhas(jogador)
	if base == "" and not linhas.is_empty():
		base = String(linhas[0].base)
	_txt("Creche dos Místicos", 30, Tema.OURO, Vector2(40, 8), self, 0.0, true)
	_txt("O casal bota ovos enquanto você anda jogando. O filhote puxa aos pais.", 15, Tema.TEXTO_SUAVE, Vector2(372, 22), self)
	var ov := Tema.botao("Meus ovos", func(): abrir_ovos.emit())
	ov.icon = DesenhoOvo.tex("ovo_comum")
	ov.add_theme_constant_override("icon_max_width", 24)
	_botao(ov, Vector2(964, 10), Vector2(170, 40), self)
	botoes["ovos"] = ov
	var linha := {}
	for l in linhas:
		if String(l.base) == base:
			linha = l
	_montar_familias(linhas)
	_montar_ninho(linha)
	_montar_troca(linha)
	for n in get_children():  # o Fechar do mundo fica por cima
		if n.has_meta("fechar_modal") and not n.is_queued_for_deletion():
			move_child(n, -1)


# ---------------------------------------------------------------- famílias

func _montar_familias(linhas: Array) -> void:
	var p := _painel(Rect2(40, 60, 380, 640), Tema.BORDA)
	_txt("Famílias com casal", 19, Tema.TEXTO, Vector2(0, 8), p, 380, true)
	if linhas.is_empty():
		var l := Tema.label("Você ainda não tem um casal livre.\n\nCapture um macho ♂ e uma fêmea ♀ da mesma família: pode ser um Místico novo com um já evoluído.\n\nQuem está no time, treinando com aprendiz ou em expedição não aparece aqui.", 16, Tema.TEXTO_SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(24, 60)
		l.custom_minimum_size = Vector2(332, 0)
		l.set_deferred("size", Vector2(332, 300))
		p.add_child(l)
		return
	var sc := ScrollContainer.new()
	sc.position = Vector2(12, 42)
	sc.size = Vector2(358, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	var na_creche := Creche.pais(jogador).map(func(m): return Progressao.especie_base(m.especie_id))
	for l in linhas:
		var id := String(l.base)
		var rar := Creche.raridade(id)
		var cor := Color(String(Ovos.info(rar).cor))
		var c := Panel.new()
		c.custom_minimum_size = Vector2(342, 66)
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.add_theme_stylebox_override("panel", Tema.caixa(Color("#0f0b20").lerp(cor, 0.12), 12, Tema.OURO if id == base else Color(cor, 0.6), 3 if id == base else 1, 0))
		_arte(id, Rect2(6, 4, 58, 58), c)
		_txt(String(Dados.especies[id].nome), 17, Tema.TEXTO, Vector2(74, 7), c, 0.0, true)
		_txt("♂ %d" % l.machos.size(), 15, AZUL, Vector2(74, 34), c, 0.0, true)
		_txt("♀ %d" % l.femeas.size(), 15, ROSA, Vector2(124, 34), c, 0.0, true)
		_txt("no ninho" if id in na_creche else "%s passos" % Rotina.milhar(int(Creche.passos_do_ovo(id))), 14, Tema.BOM if id in na_creche else cor.lightened(0.2), Vector2(196, 35), c)
		_clicavel(c, func():
			base = id
			_msg = ""
			Som.efeito("ui_clique")
			atualizar.call_deferred())
		v.add_child(c)
		botoes["familia_" + id] = c
	_txt("Time, aprendizes e expedição ficam de fora.", 13, Tema.TEXTO_SUAVE, Vector2(0, 610), p, 380)


# ---------------------------------------------------------------- o ninho

func _montar_ninho(linha: Dictionary) -> void:
	var p := _painel(Rect2(434, 60, 806, 318), ROSA, 2)
	var par := {}
	for m in Creche.pais(jogador):
		par[m.sexo] = m
	for i in 2:
		var sexo: String = ["macho", "femea"][i]
		var cor: Color = [AZUL, ROSA][i]
		var s := Panel.new()
		s.position = Vector2(16 if i == 0 else 594, 14)
		s.size = Vector2(196, 236)
		s.add_theme_stylebox_override("panel", Tema.caixa(Color("#0f0b20").lerp(cor, 0.12), 14, Color(cor, 0.9), 2, 0))
		p.add_child(s)
		var m: Mistico = par.get(sexo, null)
		if m == null:
			_txt("♂" if i == 0 else "♀", 72, Color(cor, 0.45), Vector2(0, 56), s, 196, true)
			_txt("Escolha embaixo", 15, Tema.TEXTO_SUAVE, Vector2(0, 160), s, 196)
			continue
		_arte(m.especie_id, Rect2(28, 6, 140, 132), s, m)
		_txt(m.nome_exibido() + m.marcas(), 16, Tema.TEXTO, Vector2(4, 138), s, 188, true)
		_txt("PM %s  ·  IV %d%%" % [Rotina.milhar(m.pm()), m.iv_porcento()], 14, Tema.OURO, Vector2(4, 162), s, 188)
		var t := Tema.botao("Buscar", _tirar.bind(m.uid), false)
		t.add_theme_font_size_override("font_size", 14)
		_botao(t, Vector2(38, 190), Vector2(120, 38), s)
		botoes["tirar_" + sexo] = t
	# no meio, o ovo que vem vindo
	var falta := Creche.faltam(jogador)
	var meio := Control.new()
	meio.position = Vector2(222, 10)
	meio.size = Vector2(362, 240)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(meio)
	if falta < 0:
		_txt("♥", 46, Color(ROSA, 0.35), Vector2(0, 40), meio, 362, true)
		_txt("O ninho está vazio" if par.is_empty() else "Falta o par", 20, Tema.TEXTO, Vector2(0, 110), meio, 362, true)
		if not linha.is_empty():
			_txt("Um ovo a cada %s passos" % Rotina.milhar(int(Creche.passos_do_ovo(base))), 15, Tema.TEXTO_SUAVE, Vector2(0, 140), meio, 362)
	else:
		var b := Progressao.especie_base((par.macho as Mistico).especie_id)
		var cor := Color(String(Ovos.info(Creche.raridade(b)).cor))
		var total := Creche.passos_do_ovo(b)
		_txt("Ovo de %s" % Dados.especies[b].nome, 20, cor.lightened(0.3), Vector2(0, 0), meio, 362, true)
		var d := DesenhoOvo.new()
		d.raridade = Creche.raridade(b)
		d.position = Vector2(130, 28)
		d.size = Vector2(102, 102)
		meio.add_child(d)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.add_theme_stylebox_override("fill", Tema.caixa(ROSA, 6, Color(0, 0, 0, 0), 0, 0))
		barra.add_theme_stylebox_override("background", Tema.caixa(Color("#0d0a1c"), 6, Tema.BORDA, 1, 0))
		barra.max_value = total
		barra.value = total - falta
		barra.position = Vector2(31, 134)
		barra.set_deferred("size", Vector2(300, 14))
		meio.add_child(barra)
		_txt("Faltam %s passos" % Rotina.milhar(falta) if falta > 0 else "Pronto! Abra espaço nos seus ovos", 16, Tema.TEXTO if falta > 0 else Tema.OURO, Vector2(0, 150), meio, 362, true)
		var x := 0
		for k in ["hp", "atk", "def"]:  # o que o filhote pode herdar
			var a := int((par.macho as Mistico).iv[k])
			var f := int((par.femea as Mistico).iv[k])
			var q := Panel.new()
			q.position = Vector2(x * 122, 182)
			q.size = Vector2(116, 52)
			q.add_theme_stylebox_override("panel", Tema.caixa(Color("#0d0a1c"), 10, Tema.BORDA, 1, 0))
			meio.add_child(q)
			_txt("IV de " + String(NOMES[k]), 12, Tema.TEXTO_SUAVE, Vector2(0, 3), q, 116)
			_txt("%d" % a if a == f else "%d ou %d" % [a, f], 18, Tema.OURO if mini(a, f) >= 14 else Tema.TEXTO, Vector2(0, 21), q, 116, true)
			x += 1
	var regra := "Dois desses IVs vêm dos pais; o terceiro é sorteado de 0 a 15."
	if falta >= 0 and Creche.pais(jogador).any(func(m): return m.cintilante):
		regra += " Pai ou mãe Cintilante: 3 em 100 nascem Cintilante!"
	_txt(_msg if _msg != "" else regra, 14, Tema.RUIM if _msg != "" else Tema.TEXTO_SUAVE, Vector2(10, 254), p, 786)
	if linha.is_empty():
		return
	var melhor := Tema.botao("Deixar o casal de melhor IV", _melhor.bind(linha, false))
	melhor.add_theme_font_size_override("font_size", 14)
	_botao(melhor, Vector2(150, 273), Vector2(246, 36), p)
	botoes["melhor"] = melhor
	var ligas := Tema.botao("Casal para ligas (ATK baixo)", _melhor.bind(linha, true), false)
	ligas.add_theme_font_size_override("font_size", 14)
	_botao(ligas, Vector2(410, 273), Vector2(246, 36), p)
	botoes["ligas"] = ligas


# ---------------------------------------------------------------- trocar

func _montar_troca(linha: Dictionary) -> void:
	var p := _painel(Rect2(434, 388, 806, 312), Tema.BORDA)
	if linha.is_empty():
		_txt("Os machos e as fêmeas da família aparecem aqui.", 16, Tema.TEXTO_SUAVE, Vector2(0, 140), p, 806)
		return
	var ids: Array = Creche.estado(jogador).pais
	for i in 2:
		var lista: Array = linha[["machos", "femeas"][i]]
		var cor: Color = [AZUL, ROSA][i]
		_txt("♂" if i == 0 else "♀", 34, cor, Vector2(4, 48 + i * 150), p, 44, true)
		_txt(str(lista.size()), 14, Tema.TEXTO_SUAVE, Vector2(4, 92 + i * 150), p, 44)
		var sc := ScrollContainer.new()
		sc.position = Vector2(50, 8 + i * 150)
		sc.size = Vector2(746, 148)
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		p.add_child(sc)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		sc.add_child(h)
		for m in lista.slice(0, POR_LINHA):
			var dentro: bool = m.uid in ids
			var c := Panel.new()
			c.custom_minimum_size = Vector2(112, 134)
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			c.add_theme_stylebox_override("panel", Tema.caixa(Color("#0f0b20").lerp(cor, 0.22 if dentro else 0.06), 10, Tema.OURO if dentro else Color(cor, 0.5), 3 if dentro else 1, 0))
			_arte(m.especie_id, Rect2(21, 4, 70, 66), c, m)
			_txt(m.nome_exibido() + (" ★" if m.cintilante else ""), 12, Tema.TEXTO, Vector2(2, 70), c, 108, true)
			_txt("IV %d%%" % m.iv_porcento(), 15, Tema.OURO if m.iv_porcento() >= 80 else Tema.TEXTO, Vector2(2, 86), c, 108, true)
			_txt("%d · %d · %d" % [m.iv.hp, m.iv.atk, m.iv.def], 13, Tema.TEXTO_SUAVE, Vector2(2, 108), c, 108)
			c.tooltip_text = "IV: HP %d, ATK %d, DEF %d  ·  PM %d  ·  nível %d" % [m.iv.hp, m.iv.atk, m.iv.def, m.pm(), m.nivel]
			_clicavel(c, _deixar.bind(m))
			h.add_child(c)
			botoes["m_" + m.uid] = c


func _depois(erro: String, som := "conquista") -> void:
	_msg = erro
	Som.efeito("ui_erro" if erro != "" else som)
	if erro == "":
		mudou.emit()
	atualizar.call_deferred()


func _deixar(m: Mistico) -> void:
	if m.uid in Creche.estado(jogador).pais:
		return
	_depois(Creche.deixar(jogador, m))


func _tirar(uid: String) -> void:
	Creche.tirar(jogador, uid)
	_depois("", "ui_clique")


func _melhor(linha: Dictionary, para_ligas: bool) -> void:
	Creche.melhor_casal(jogador, linha, para_ligas)
	_depois("")
