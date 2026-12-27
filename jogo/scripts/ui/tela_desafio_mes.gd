class_name TelaDesafioMes
extends Control
## Desafio do Mês: os 12 andares, a regra do andar escolhido, o time que vai lutar e os prêmios por estrelas.
## Regras em core/desafio_mes.gd.

signal mudou
signal lutar(andar: Dictionary, time: Array)

const MESES := ["Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"]
const ACESA := Color("#ffd84a")
const APAGADA := Color(1, 1, 1, 0.18)

var jogador: Jogador
var andar := -1  ## o andar aberto à direita (-1 = o próximo a vencer)
var resultado := {}  ## a luta que acabou agora: {venceu, caidos, rodadas, estrelas, antes, melhorou}
var time: Array[Mistico] = []
var btn_lutar: Button  # testes
var _andares: Array = []
var _corpo: Control
var _escolha: Control
var _msg := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = size
	add_child(fundo)
	_andares = DesafioMes.andares()
	if andar < 0:
		andar = 0
		for k in 12:
			if DesafioMes.aberto(jogador, k):
				andar = k
	_corpo = Control.new()
	_corpo.size = size
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corpo)
	_abrir_andar(andar)


## Esc: fecha primeiro a escolha do time.
func fechar_aba() -> bool:
	if is_instance_valid(_escolha) and not _escolha.is_queued_for_deletion():
		_fechar_escolha()
		return true
	return false


func _abrir_andar(k: int) -> void:
	andar = k
	var a: Dictionary = _andares[k]
	time.clear()
	for uid in (DesafioMes._andar(jogador, k).get("time", []) as Array):  # já venceu: o time daquela vez
		var m := jogador.buscar(String(uid))
		if m and DesafioMes.barra(jogador, m, a) == "":
			time.append(m)
	if time.size() != int(a.n):
		time = DesafioMes.sugerir(jogador, a)
	_montar()


func _montar() -> void:
	for c in _corpo.get_children():
		c.queue_free()
	_topo()
	for k in 12:
		_cartao(k)
	_premios()
	_detalhe(_andares[andar])


# ================================================================ peças

func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg: float, forte := false, meio := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	if meio:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_deferred("size", Vector2(larg, tam + 9))
	pai.add_child(l)
	return l


func _paragrafo(s: String, tam: int, c: Color, p: Vector2, pai: Control, tam_caixa: Vector2) -> Label:
	var l := Tema.label(s, tam, c)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = tam_caixa
	l.set_deferred("size", tam_caixa)
	pai.add_child(l)
	return l


func _caixa(p: Vector2, t: Vector2, cor: Color, borda: Color, larg := 1, pai: Control = null) -> Panel:
	var c := Panel.new()
	c.position = p
	c.size = t
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_stylebox_override("panel", Tema.caixa(cor, 12, borda, larg, 0))
	(pai if pai else _corpo).add_child(c)
	return c


static func _estrela(c: Control, p: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		pts.append(p + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.45))
	c.draw_colored_polygon(pts, cor)


## n estrelas acesas de 3, desenhadas num Control próprio.
func _estrelas(n: int, p: Vector2, r: float, passo: float, pai: Control) -> void:
	var c := Control.new()
	c.position = p
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in 3:
			_estrela(c, Vector2(i * passo, 0), r, ACESA if i < n else APAGADA))
	pai.add_child(c)


func _rosto(id: String, r: Rect2, pai: Control) -> void:
	var inf := Rivais.info(id)
	var tex := Retratos.rosto(Retratos.id_de(String(inf.nome)), "neutro")
	var pixel := tex == null
	if pixel:
		tex = Retratos.do_boneco(String(inf.get("sprite", "")))
	if tex == null:
		return
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture = tex
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)


func _criatura(m: Mistico, r: Rect2, pai: Control) -> ArteCriatura:
	var a := ArteCriatura.new()
	a.especie_id = m.especie_id
	a.animar = false
	a.position = r.position
	a.size = r.size
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(a)
	if m.cintilante:
		a.cintilante = true
		a.cor_giro = m.cor_giro
		a._aplicar_giro()
	return a


# ================================================================ topo, andares e prêmios

func _topo() -> void:
	var d := Festas.data(Eventos.agora())
	_txt("Desafio do Mês", 32, Tema.OURO, Vector2(28, 10), _corpo, 420, true)
	_txt("%s  ·  acaba em %s  ·  cada criatura vence em até %d andares" % [MESES[int(d.month) - 1], Eventos.duracao(DesafioMes.falta()), int(DesafioMes.cfg().usos)], 15, Tema.TEXTO_SUAVE, Vector2(28, 52), _corpo, 780)
	var c := _caixa(Vector2(1076, 18), Vector2(176, 50), Color("#2a2210"), Tema.OURO, 2)
	c.draw.connect(func(): _estrela(c, Vector2(30, 26), 15, ACESA))
	_txt("%d de 36" % DesafioMes.total(jogador), 21, Color("#ffe08a"), Vector2(54, 10), c, 118, true)


func _cartao(k: int) -> void:
	var a: Dictionary = _andares[k]
	var aberto := DesafioMes.aberto(jogador, k)
	var b := Button.new()
	b.name = "Andar%d" % (k + 1)
	b.position = Vector2(28 + (k % 4) * 201, 88 + (k / 4) * 156)
	b.size = Vector2(193, 148)
	b.focus_mode = Control.FOCUS_NONE
	var cor := Color("#ff7a8a") if a.chefe else Color("#6a58b0")
	var sel := k == andar
	b.add_theme_stylebox_override("normal", Tema.caixa(Color("#2a2050") if sel else Color("#171230"), 12, Tema.OURO if sel else cor.darkened(0.2), 3 if sel else 1, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#2a2050"), 12, Tema.OURO if sel else cor, 3 if sel else 2, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#100c22"), 12, Tema.OURO, 3, 0))
	b.pressed.connect(func():
		resultado = {}
		_abrir_andar(k))
	_corpo.add_child(b)
	_txt("Andar %d" % (k + 1), 14, Tema.OURO if sel else Tema.TEXTO_SUAVE, Vector2(12, 6), b, 90, true)
	if a.chefe:
		_txt("chefe", 13, cor, Vector2(110, 7), b, 72, true, true)
	_rosto(String(a.rival), Rect2(10, 28, 72, 72), b)
	_paragrafo(String(a.nome), 15, Tema.TEXTO, Vector2(88, 34), b, Vector2(98, 60))
	if aberto:
		_estrelas(DesafioMes.estrelas(jogador, k), Vector2(58, 122), 13, 38, b)
	else:
		_txt("Vença o andar %d" % k, 13, Tema.TEXTO_SUAVE, Vector2(0, 110), b, 193, false, true)
		b.modulate = Color(0.62, 0.6, 0.72)


func _premios() -> void:
	var c := _caixa(Vector2(28, 560), Vector2(796, 96), Color("#171230"), Color(1, 1, 1, 0.13))
	var tot := DesafioMes.total(jogador)
	var k := 0
	for p in DesafioMes.cfg().premios:
		var pronto := DesafioMes.premio_pronto(jogador, p)
		var ja := DesafioMes.recebido(jogador, p)
		var b := Button.new()
		b.name = "Premio%d" % int(p.estrelas)
		b.position = Vector2(8 + k * 131, 8)
		b.size = Vector2(125, 80)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not pronto
		b.tooltip_text = Rotina.texto_itens(p.itens)
		var st := Tema.caixa(Color("#3a2c10") if pronto else Color("#100c22"), 10, Tema.OURO if pronto else Color(1, 1, 1, 0.12), 2 if pronto else 1, 0)
		for e in ["normal", "disabled", "pressed"]:
			b.add_theme_stylebox_override(e, st)
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#5a4418"), 10, Color.WHITE, 2, 0))
		b.pressed.connect(_pegar.bind(p))
		c.add_child(b)
		b.draw.connect(func(): _estrela(b, Vector2(17, 16), 9, ACESA if tot >= int(p.estrelas) else APAGADA))
		_txt("%d" % int(p.estrelas), 15, Tema.TEXTO, Vector2(30, 5), b, 40, true)
		for i in (p.itens as Array).size():
			var ic := Tema.icone_item(Rotina.icone_item(String(p.itens[i][0])), 32)
			ic.position = Vector2(26 + i * 40, 25)
			ic.size = Vector2(32, 32)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ic)
		_txt("recebido" if ja else ("Pegar" if pronto else "faltam %d" % (int(p.estrelas) - tot)), 13, Tema.BOM if ja else (Tema.OURO if pronto else Tema.TEXTO_SUAVE), Vector2(0, 57), b, 125, pronto, true)
		if ja:
			b.modulate.a = 0.6
		k += 1
	_txt(_msg, 15, Tema.OURO, Vector2(28, 664), _corpo, 1060, true)


func _pegar(p: Dictionary) -> void:
	var it := DesafioMes.pegar(jogador, p)
	if it.is_empty():
		return
	Som.efeito("recompensa")
	_msg = "Você recebeu: %s." % Rotina.texto_itens(it)
	mudou.emit()
	_montar()
	ColunaLuz.festejar(self, it)


# ================================================================ o andar aberto

func _detalhe(a: Dictionary) -> void:
	var c := _caixa(Vector2(840, 88), Vector2(412, 568), Color("#171230"), Color("#ff7a8a") if a.chefe else Color("#6a58b0"), 2)
	_rosto(String(a.rival), Rect2(14, 12, 84, 84), c)
	_txt("Andar %d" % (int(a.k) + 1), 15, Tema.TEXTO_SUAVE, Vector2(112, 12), c, 280)
	_txt(String(Rivais.info(a.rival).nome), 22, Tema.TEXTO, Vector2(112, 32), c, 286, true)
	var est := Rivais.estilo(String(a.rival))
	_txt("estilo %s  ·  nível %d" % [est.nome, DesafioMes.nivel_rival(time, a, DesafioMes.ajuda(jogador, int(a.k)))] if not time.is_empty() else "estilo %s" % est.nome, 14, Tema.TEXTO_SUAVE, Vector2(112, 66), c, 286)
	var rg := _caixa(Vector2(14, 106), Vector2(384, 104), Color("#2a2050"), Color("#8f7be0"), 1, c)
	_txt("Regra: %s" % a.nome, 18, Tema.OURO, Vector2(12, 6), rg, 360, true)
	_paragrafo(String(a.texto), 14, Tema.TEXTO, Vector2(12, 34), rg, Vector2(362, 62))
	var n := int(resultado.get("estrelas", DesafioMes.estrelas(jogador, int(a.k))))
	var tit := ""
	if not resultado.is_empty():
		tit = "Vitória na rodada %d!" % int(resultado.rodadas) if resultado.venceu else "Não foi desta vez. Troque o time ou tente de novo."
	else:
		tit = "Estrelas"
	_txt(tit, 16, Tema.BOM if resultado.get("venceu", false) else Tema.TEXTO, Vector2(16, 220), c, 384, true)
	var linhas: Array = ["Vencer a luta", "Nenhuma criatura cair", "Vencer até a rodada %d" % int(a.rodadas)]
	var feitas: Array = []
	if not resultado.is_empty():  # mostra qual foi ganha nesta luta
		feitas = [resultado.venceu, resultado.venceu and int(resultado.caidos) == 0, resultado.venceu and int(resultado.rodadas) <= int(a.rodadas)]
		if resultado.get("facilitou", false):
			feitas = [resultado.venceu, false, false]
	var lc := Control.new()
	lc.position = Vector2(16, 248)
	lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lc.draw.connect(func():
		for i in 3:
			_estrela(lc, Vector2(10, 12 + i * 25), 10, ACESA if (feitas[i] if not feitas.is_empty() else n == 3) else APAGADA))
	c.add_child(lc)
	for i in 3:
		_txt(linhas[i], 15, Tema.TEXTO, Vector2(46, 249 + i * 25), c, 340)
	if resultado.is_empty() and n in [1, 2]:
		_txt("melhor: %d de 3" % n, 14, Tema.OURO, Vector2(270, 222), c, 130, true, true)
	var rec := Recordes.do_desafio(jogador, int(a.k))
	if rec > 0:
		_txt("Novo recorde!" if String(resultado.get("recorde", "")).begins_with("Novo") else "recorde: rodada %d" % rec, 13, Tema.OURO, Vector2(256, 301), c, 142)
	_txt("Seu time", 16, Tema.TEXTO, Vector2(16, 330), c, 90, true)
	var aj := DesafioMes.ajuda(jogador, int(a.k))
	if aj > 0:
		_txt("Rival 1 nível mais fraco: vale 1 estrela" if aj == 1 else "Rival %d níveis mais fraco: vale 1 estrela" % aj, 13, Tema.OURO, Vector2(110, 333), c, 288, true)
	var larg := 124.0
	for i in int(a.n):
		_vaga(c, Vector2(14 + i * 130, 356), larg, time[i] if i < time.size() else null, a)
	var pr := DesafioMes.problemas(jogador, time, a)
	var aberto := DesafioMes.aberto(jogador, int(a.k))
	if not aberto:
		pr = ["Vença o andar %d para abrir este." % int(a.k)]
	elif time.is_empty():
		pr = ["Nenhuma criatura sua cabe nesta regra agora."]
	if not pr.is_empty():
		_txt(String(pr[0]), 14, Color("#ff9d8f"), Vector2(16, 484), c, 384, true)
	var bt := Tema.botao("Escolher time", _abrir_escolha)
	bt.name = "Escolher"
	bt.position = Vector2(14, 510)
	bt.custom_minimum_size = Vector2(186, 46)
	bt.disabled = not aberto
	c.add_child(bt)
	btn_lutar = Tema.botao("Lutar", func(): lutar.emit(a, time.duplicate()), true)
	btn_lutar.position = Vector2(212, 510)
	btn_lutar.custom_minimum_size = Vector2(186, 46)
	btn_lutar.disabled = not pr.is_empty()
	c.add_child(btn_lutar)


func _vaga(c: Control, p: Vector2, larg: float, m: Mistico, a: Dictionary) -> void:
	var v := _caixa(p, Vector2(larg, 122), Color("#100c22"), Color(1, 1, 1, 0.16) if m == null else Tema.cor_elemento(m.elementos[0]).darkened(0.2), 1 if m == null else 2, c)
	if m == null:
		_txt("vazio", 14, Tema.TEXTO_SUAVE, Vector2(0, 48), v, larg, false, true)
		return
	_criatura(m, Rect2(20, 4, larg - 40, 72), v)
	_txt(m.nome_exibido(), 13, Tema.TEXTO, Vector2(4, 76), v, larg - 8, true, true)
	_txt("PM %s" % Rotina.milhar(m.pm()), 13, Tema.TEXTO_SUAVE, Vector2(0, 95), v, larg, false, true)
	_pontos(v, Vector2(larg - 12, 12), DesafioMes.usos_em(jogador, m.uid, a))


## Três bolinhas em pé: em quantos andares a criatura já venceu.
func _pontos(pai: Control, p: Vector2, n: int) -> void:
	var c := Control.new()
	c.position = p
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in int(DesafioMes.cfg().usos):
			c.draw_circle(Vector2(0, i * 13), 5, Color("#ff9a4a") if i < n else Color(1, 1, 1, 0.16)))
	pai.add_child(c)


# ================================================================ a escolha do time

func _fechar_escolha() -> void:
	if is_instance_valid(_escolha):
		_escolha.queue_free()
	_montar()


func _abrir_escolha() -> void:
	resultado = {}
	if is_instance_valid(_escolha):
		_escolha.queue_free()
	var a: Dictionary = _andares[andar]
	_escolha = Panel.new()
	_escolha.position = Vector2(28, 88)
	_escolha.size = Vector2(1224, 568)
	_escolha.add_theme_stylebox_override("panel", Tema.caixa(Color("#120d26"), 14, Tema.OURO, 2, 0))
	add_child(_escolha)
	_txt("%s %d  ·  %s" % ["Fase" if a.has("cerco") else "Andar", int(a.k) + 1, a.nome], 21, Tema.OURO, Vector2(20, 10), _escolha, 560, true)
	_txt("Quem vence uma fase descansa nas outras: guarde força para o Salão do Trono." if a.has("cerco") else "As bolinhas laranja contam os andares que a criatura já venceu %s." % ("nesta semana" if a.has("torre") else "neste mês"), 14, Tema.TEXTO_SUAVE, Vector2(20, 42), _escolha, 640)
	var conta := _txt("", 17, Tema.TEXTO, Vector2(700, 18), _escolha, 150, true, true)
	var sug := Tema.botao("Sugerir", func():
		time = DesafioMes.sugerir(jogador, a)
		_abrir_escolha())
	sug.position = Vector2(862, 12)
	sug.custom_minimum_size = Vector2(160, 46)
	_escolha.add_child(sug)
	var ok := Tema.botao("Pronto", _fechar_escolha, true)
	ok.position = Vector2(1036, 12)
	ok.custom_minimum_size = Vector2(172, 46)
	_escolha.add_child(ok)
	var rol := ScrollContainer.new()
	rol.position = Vector2(16, 74)
	rol.size = Vector2(1194, 480)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_escolha.add_child(rol)
	var g := GridContainer.new()
	g.columns = 9
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	rol.add_child(g)
	var pode: Array = jogador.estabulo.filter(func(m): return DesafioMes.barra(jogador, m, a) == "")
	pode.sort_custom(func(x, y): return x.pm() > y.pm())
	var botoes := {}
	var pintar := func():
		conta.text = "%d de %d" % [time.size(), int(a.n)]
		conta.add_theme_color_override("font_color", Tema.BOM if time.size() == int(a.n) else Tema.TEXTO)
		for m in botoes:
			var on: bool = m in time
			for e in ["normal", "hover", "pressed"]:
				botoes[m].add_theme_stylebox_override(e, Tema.caixa(Color("#3a2c60") if on else Color("#1b1536"), 10, Tema.OURO if on else Tema.cor_elemento(m.elementos[0]).darkened(0.4), 3 if on else 1, 0))
	for m in pode.slice(0, 120):  # as 120 mais fortes bastam para qualquer regra
		var b := Button.new()
		b.custom_minimum_size = Vector2(125, 126)
		b.focus_mode = Control.FOCUS_NONE
		g.add_child(b)
		botoes[m] = b
		_criatura(m, Rect2(18, 4, 89, 74), b)
		_txt(m.nome_exibido(), 13, Tema.TEXTO, Vector2(4, 78), b, 117, true, true)
		_txt("Nv %d  ·  PM %s" % [m.nivel, Rotina.milhar(m.pm())], 12, Tema.TEXTO_SUAVE, Vector2(2, 99), b, 121, false, true)
		_pontos(b, Vector2(113, 12), DesafioMes.usos_em(jogador, m.uid, a))
		b.pressed.connect(func():
			if m in time:
				time.erase(m)
			else:
				if time.size() >= int(a.n):
					time.pop_back()
				time.append(m)
			Som.efeito("ui_clique")
			pintar.call())
	if pode.is_empty():
		_txt("Nenhuma criatura sua cabe nesta regra agora.", 17, Color("#ff9d8f"), Vector2(0, 260), _escolha, 1224, true, true)
	pintar.call()
	for x in get_children():
		if x.has_meta("fechar_modal"):
			move_child(x, -1)
