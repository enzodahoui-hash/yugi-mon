class_name TelaGuilda
extends Control
## Salão da Guilda: Procurados do dia, serviços para quem está fora do time, o Posto do mago e o Balcão de Brasões.
## Regras em core/guilda.gd.

signal mudou
signal ir_ate_a_caca

const TINTA := Color("#3d2a18")
const TINTA2 := Color("#7a5a38")
const PAPEL := Color("#f6e8c8")
const VINHO := Color("#8e2436")
const ABAS := [["contratos", "Procurados"], ["servicos", "Serviços"], ["posto", "Posto"], ["balcao", "Balcão"]]
const MAX_CANDIDATAS := 40

var jogador: Jogador
var nivel_time := 10
var aba := "contratos"
var escolhendo := -1  # serviço para o qual se escolhe a criatura
var botoes := {}  # testes
var _msg := ""
var _msg_ruim := false
var _ate_relogio := 1.0
var _relogios: Array = []  # [Label, fim]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _process(dt: float) -> void:
	_ate_relogio -= dt
	if _ate_relogio > 0.0:
		return
	_ate_relogio = 1.0
	for r in _relogios:
		if is_instance_valid(r[0]):
			r[0].text = _falta(int(r[1]))


static func _falta(fim: int) -> String:
	var s := fim - Guilda.agora()
	if s <= 0:
		return "Voltando… feche esta tela"
	return "Volta em %s" % (("%dh %02dmin" % [s / 3600, s / 60 % 60]) if s >= 3600 else ("%dmin %02ds" % [s / 60, s % 60]))


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes = {}
	_relogios = []
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color("#5a3424")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.size = Vector2(1280, 720)
	fundo.draw.connect(func(): _madeira(fundo))
	add_child(fundo)
	move_child(fundo, 0)
	_topo()
	match aba:
		"servicos":
			_servicos()
		"posto":
			_posto()
		"balcao":
			_balcao()
		_:
			_contratos()
	if _msg != "":
		_texto(self, _msg, 17, Color("#ffb0a8") if _msg_ruim else Color("#b8ffb0"), Rect2(40, 674, 1060, 28), true, true)
	for n in get_children():  # o Fechar do mundo fica por cima
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _avisar(t: String, ruim: bool) -> void:
	_msg = t
	_msg_ruim = ruim
	Som.efeito("ui_erro" if ruim else "ui_clique")
	_montar.call_deferred()


func _madeira(p: Control) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 9:
		var y := i * 82.0
		p.draw_rect(Rect2(0, y, 1280, 82), Color("#6a3f2a").lerp(Color("#593322"), r.randf()))
		for k in 5:
			p.draw_rect(Rect2(r.randf() * 1100, y + 12 + r.randf() * 58, 60 + r.randf() * 160, 2), Color(0.2, 0.1, 0.06, 0.28))
		p.draw_rect(Rect2(0, y + 79, 1280, 3), Color("#331c12"))
		p.draw_rect(Rect2(0, y, 1280, 2), Color(1, 0.85, 0.65, 0.08))
	p.draw_rect(Rect2(0, 0, 1280, 82), Color("#3a1220", 0.96))
	p.draw_rect(Rect2(0, 80, 1280, 3), Color("#d9a441"))


# ================================================================ peças

func _texto(pai: Control, t: String, tam: int, cor: Color, r: Rect2, centro := false, sombra := false) -> Label:
	var l := Tema.label(t, tam, cor, sombra)
	l.position = r.position
	l.custom_minimum_size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)
	l.set_deferred("size", r.size)
	return l


func _papel(pai: Control, r: Rect2, borda := Color("#b98f56"), cor := PAPEL, tacha := true) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.custom_minimum_size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var cx := Tema.caixa(cor, 8, borda, 3, 0)
	cx.shadow_color = Color(0.1, 0.04, 0.02, 0.45)
	cx.shadow_size = 6
	cx.shadow_offset = Vector2(2, 5)
	p.add_theme_stylebox_override("panel", cx)
	if tacha:
		p.draw.connect(func():
			var c := Vector2(r.size.x / 2.0, 4)
			p.draw_circle(c + Vector2(1, 3), 8, Color(0, 0, 0, 0.25))
			p.draw_circle(c, 8, VINHO.darkened(0.2))
			p.draw_circle(c, 6, Color("#d8485f"))
			p.draw_circle(c + Vector2(-2, -2), 2, Color(1, 1, 1, 0.8)))
	pai.add_child(p)
	return p


func _figura(pai: Control, arq: String, r: Rect2, dica := "") -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(arq) if ResourceLoader.exists(arq) else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.tooltip_text = dica
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE if dica == "" else Control.MOUSE_FILTER_PASS
	pai.add_child(t)
	return t


func _item(pai: Control, id: String, r: Rect2, dica := "") -> TextureRect:
	return _figura(pai, "res://arte/itens/%s.png" % id, r, dica)


func _criatura(pai: Control, id: String, r: Rect2) -> TextureRect:
	return _figura(pai, "res://arte/criaturas/%s.png" % id, r)


func _botao(pai: Control, chave: String, t: String, r: Rect2, f: Callable, destaque := false) -> Button:
	var b := Tema.botao(t, f, destaque)
	b.position = r.position
	b.custom_minimum_size = r.size
	b.clip_text = true
	pai.add_child(b)
	b.set_deferred("size", r.size)
	botoes[chave] = b
	return b


## Fileira de prêmios: ícone e quantidade, centrada em x.
func _premios(pai: Control, itens: Array, brasoes: int, meio: float, y: float, lado := 44) -> void:
	var l: Array = []
	if brasoes > 0:
		l.append(["brasao_guilda", brasoes, "Brasões da Guilda"])
	for it in itens:
		l.append([Rotina.icone_item(String(it[0])), int(it[1]), Rotina.nome_item(String(it[0]))])
	var passo := lado + 34
	var x := meio - passo * l.size() / 2.0
	for it in l:
		_item(pai, it[0], Rect2(x, y, lado, lado), it[2])
		_texto(pai, "×%d" % it[1], 15, TINTA, Rect2(x + lado - 2, y + lado / 2.0 - 10, 34, 20)).autowrap_mode = TextServer.AUTOWRAP_OFF
		x += passo


func _topo() -> void:
	_item(self, "brasao_guilda", Rect2(24, 8, 62, 62))
	_texto(self, "Salão da Guilda", 29, Color.WHITE, Rect2(96, 8, 330, 38), false, true)
	_texto(self, "Posto: %s" % Guilda.info_posto(Guilda.posto(jogador)).nome, 16, Color("#ffd9a0"), Rect2(98, 48, 320, 24))
	for i in ABAS.size():
		var ch := String(ABAS[i][0])
		_botao(self, "aba_" + ch, String(ABAS[i][1]), Rect2(432 + i * 158, 18, 150, 46), func():
			aba = ch
			escolhendo = -1
			_msg = ""
			_montar.call_deferred(), aba == ch)
	var p := Panel.new()
	p.position = Vector2(1088, 14)
	p.size = Vector2(168, 52)
	p.tooltip_text = "Brasões da Guilda: ganhe cumprindo contratos e serviços"
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#4a1a2c"), 26, Tema.OURO, 2, 0))
	add_child(p)
	_item(p, "brasao_guilda", Rect2(16, 7, 38, 38))
	_texto(p, Rotina.milhar(Guilda.brasoes(jogador)), 24, Tema.OURO, Rect2(58, 9, 96, 34), true, true)


# ================================================================ Procurados

func _contratos() -> void:
	var l := Guilda.contratos(jogador)
	for i in l.size():
		_cartaz(l[i], i, Rect2(40 + i * 408, 98, 384, 506))
	var feitos := l.filter(func(c): return String(c.estado) == "feito").size()
	var p := _papel(self, Rect2(40, 616, 1062, 52), Color("#b98f56"), Color("#ecd9ae"), false)
	var b: Dictionary = Guilda.cfg().os_tres
	_texto(p, "Ande na grama alta da zona marcada. Com 3 pistas, o Procurado aparece." if feitos < 3 else "Os três do dia foram cumpridos. Amanhã tem mais!",
		15, TINTA, Rect2(16, 15, 660, 24))
	_texto(p, "Os três: %d/3" % feitos, 16, VINHO, Rect2(694, 14, 110, 24)).autowrap_mode = TextServer.AUTOWRAP_OFF
	_premios(p, b.itens, int(b.brasoes), 920, 6, 38)


func _cartaz(c: Dictionary, i: int, r: Rect2) -> void:
	var inf: Dictionary = Guilda.cfg().contratos[c.dif]
	var cor := Color(String(inf.cor))
	var ativo := String(c.estado) == "ativo"
	var feito := String(c.estado) == "feito"
	var motivo := Guilda.motivo_contrato(jogador, c)
	var p := _papel(self, r, Tema.OURO if ativo else Color("#b98f56"), PAPEL.darkened(0.12) if feito else PAPEL)
	var e: Dictionary = Dados.especies[c.especie]
	_texto(p, "PROCURADO", 28, VINHO, Rect2(0, 14, 384, 38), true)
	var quadro := Panel.new()
	quadro.position = Vector2(97, 56)
	quadro.size = Vector2(190, 172)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.add_theme_stylebox_override("panel", Tema.caixa(Color("#dcc08c"), 4, TINTA2, 2, 0))
	p.add_child(quadro)
	_criatura(quadro, String(c.especie), Rect2(11, 4, 168, 164))
	var faixa := Panel.new()
	faixa.position = Vector2(132, 214)
	faixa.size = Vector2(120, 28)
	faixa.add_theme_stylebox_override("panel", Tema.caixa(cor.darkened(0.45), 14, cor, 2, 0))
	p.add_child(faixa)
	_texto(faixa, String(inf.nome), 15, Color.WHITE, Rect2(0, 3, 120, 22), true)
	_texto(p, String(c.alcunha), 25, TINTA, Rect2(8, 246, 368, 34), true)
	_texto(p, "%s  ·  %s  ·  nível %d" % [e.nome, " e ".join(e.elementos.map(func(x): return Dados.nome_elemento(x))), clampi(nivel_time + int(inf.nivel), 3, 50)],
		15, TINTA2, Rect2(8, 280, 368, 22), true)
	_texto(p, "“%s”" % c.crime, 15, TINTA, Rect2(26, 304, 332, 42), true)
	_texto(p, "%s, %s" % [c.zona, Rastreio.nome_reino(String(c.mapa))], 16, VINHO, Rect2(8, 350, 368, 24), true)
	_premios(p, inf.itens, int(inf.brasoes), 192, 378)
	if feito:
		var s := _texto(p, "CAPTURADO" if c.get("capturado", false) else "CUMPRIDO", 40, Color("#c0283c", 0.9), Rect2(52, 118, 280, 56), true)
		s.pivot_offset = Vector2(140, 28)
		s.rotation = -0.22
		s.add_theme_constant_override("outline_size", 8)
		s.add_theme_color_override("font_outline_color", PAPEL)
		_texto(p, "Contrato cumprido", 18, Color("#3d7a34"), Rect2(8, 448, 368, 28), true)
	elif ativo:
		_texto(p, "Pistas  %d de %d" % [int(c.pistas), int(Guilda.cfg().pistas)], 17, Color("#3d7a34"), Rect2(8, 428, 368, 24), true)
		_botao(p, "ir", "Ir até lá", Rect2(22, 454, 220, 42), func(): ir_ate_a_caca.emit(), true)
		_botao(p, "largar", "Largar", Rect2(252, 454, 110, 42), func():
			Guilda.largar(jogador)
			mudou.emit()
			_avisar("Contrato devolvido ao mural. As pistas ficam guardadas.", false))
	elif motivo != "":
		_texto(p, motivo, 16, TINTA2, Rect2(8, 456, 368, 26), true)
	else:
		_botao(p, "aceitar_%d" % i, "Aceitar contrato", Rect2(72, 446, 240, 46), func():
			var mot := Guilda.aceitar(jogador, i)
			mudou.emit()
			_avisar(mot if mot != "" else "Contrato aceito! Procure %s em %s." % [c.alcunha, c.zona], mot != ""), true)


# ================================================================ Serviços

func _servicos() -> void:
	var l := Guilda.oferta(jogador)
	var e := Guilda.estado(jogador)
	for i in l.size():
		var s: Dictionary = l[i]
		var inf := Guilda.info_servico(String(s.id))
		var sel := i == escolhendo
		var p := _papel(self, Rect2(40, 96 + i * 94, 734, 86), Tema.OURO if sel else Color("#b98f56"), PAPEL.darkened(0.16) if s.feito else PAPEL, false)
		_item(p, "tipo_" + String(inf.elemento), Rect2(14, 15, 54, 54), "Tipo certo: %s" % Dados.nome_elemento(String(inf.elemento)))
		_texto(p, String(inf.nome), 18, TINTA, Rect2(82, 7, 400, 26))
		_texto(p, String(inf.texto), 14, TINTA2, Rect2(82, 32, 400, 22))
		_texto(p, "%d hora%s  ·  %s  ·  PM %s" % [int(s.h), "" if int(s.h) == 1 else "s", Dados.nome_elemento(String(inf.elemento)), Rotina.milhar(Guilda.pm_recomendado(jogador, int(s.h)))],
			15, VINHO, Rect2(82, 55, 400, 24))
		if s.feito:
			_texto(p, "Já saiu", 16, TINTA2, Rect2(556, 30, 164, 26), true)
			continue
		var pg := Guilda.pagamento(jogador, s, 1.0)
		_texto(p, "%s Aço" % Rotina.milhar(int(pg.aco)), 16, TINTA, Rect2(486, 10, 96, 22))
		_item(p, "brasao_guilda", Rect2(484, 42, 28, 28), "Brasões")
		_texto(p, "×%d" % int(pg.brasoes), 15, TINTA, Rect2(512, 46, 28, 22))
		_item(p, Rotina.icone_item(String(pg.itens[0][0])), Rect2(538, 42, 28, 28), Rotina.nome_item(String(pg.itens[0][0])))
		_texto(p, "×%d" % int(pg.itens[0][1]), 15, TINTA, Rect2(567, 46, 40, 22)).autowrap_mode = TextServer.AUTOWRAP_OFF
		_botao(p, "servico_%d" % i, "Cancelar" if sel else "Escolher", Rect2(606, 20, 116, 46), func():
			escolhendo = -1 if sel else i
			_msg = ""
			_montar.call_deferred(), sel)
	if escolhendo >= 0:
		_candidatas(l[escolhendo])
	else:
		_em_andamento(e)


func _em_andamento(e: Dictionary) -> void:
	var p := _papel(self, Rect2(796, 96, 444, 556), Color("#b98f56"), Color("#ecd9ae"))
	var vagas := Guilda.vagas(jogador)
	_texto(p, "Em serviço  %d de %d" % [e.servicos.size(), vagas], 21, VINHO, Rect2(0, 18, 444, 30), true)
	for k in vagas:
		var y := 58 + k * 100
		var cx := _papel(p, Rect2(16, y, 412, 92), Color("#b98f56"), PAPEL, false)
		if k >= e.servicos.size():
			_texto(cx, "Vaga livre: escolha um serviço ao lado.", 15, TINTA2, Rect2(0, 34, 412, 24), true)
			continue
		var s: Dictionary = e.servicos[k]
		var m := jogador.buscar(String(s.uid))
		if m:
			_criatura(cx, m.especie_id, Rect2(8, 6, 80, 80))
		_texto(cx, m.nome_exibido() if m else "Criatura", 17, TINTA, Rect2(98, 6, 200, 24))
		_texto(cx, String(Guilda.info_servico(String(s.id)).nome), 13, TINTA2, Rect2(98, 30, 304, 20))
		_relogios.append([_texto(cx, _falta(int(s.fim)), 16, Color("#3d7a34"), Rect2(98, 56, 210, 24)), int(s.fim)])
		var uid := String(s.uid)
		var b := _botao(cx, "voltar_%d" % k, "Chamar", Rect2(296, 48, 106, 36), func():
			Guilda.chamar_de_volta(jogador, uid)
			mudou.emit()
			_avisar("Voltou antes da hora, sem pagamento.", false))
		b.tooltip_text = "Volta agora, sem receber nada"
	_texto(p, "Quem sai volta sozinho com Aço, itens, Brasões e fragmentos da própria espécie. Pode fechar o jogo.\nTipo certo e PM pedido: cada um rende +50%.",
		14, TINTA, Rect2(20, 468, 404, 80), true)


func _candidatas(s: Dictionary) -> void:
	var p := _papel(self, Rect2(796, 96, 444, 556), Tema.OURO, Color("#ecd9ae"))
	_texto(p, "Quem vai?", 21, VINHO, Rect2(0, 16, 444, 30), true)
	var l := Guilda.candidatas(jogador, s)
	if l.is_empty():
		_texto(p, "Ninguém livre. Quem está no time, com aprendiz, na Creche, em expedição ou é pet da casa não pode ir.", 16, TINTA2, Rect2(30, 80, 384, 100), true)
		return
	var sc := ScrollContainer.new()
	sc.position = Vector2(14, 52)
	sc.size = Vector2(418, 490)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	for k in mini(l.size(), MAX_CANDIDATAS):
		var m: Mistico = l[k][0]
		var rend: float = l[k][1]
		var pg := Guilda.pagamento(jogador, s, rend)
		var c := _papel(v, Rect2(0, 0, 402, 74), Color("#b98f56"), PAPEL, false)
		_criatura(c, m.especie_id, Rect2(6, 5, 64, 64))
		_texto(c, m.nome_exibido(), 16, TINTA, Rect2(78, 5, 212, 22))
		_texto(c, "PM %s  ·  %s" % [Rotina.milhar(m.pm()), " e ".join(m.elementos.map(func(x): return Dados.nome_elemento(x)))], 13, TINTA2, Rect2(78, 27, 212, 20))
		_texto(c, "Rende %d%%  ·  %s Aço" % [int(rend * 100), Rotina.milhar(int(pg.aco))], 14, Color("#3d7a34") if rend > 1.0 else TINTA2, Rect2(78, 47, 212, 20))
		_botao(c, "enviar_%d" % k, "Enviar", Rect2(300, 17, 92, 40), func():
			var mot := Guilda.enviar(jogador, escolhendo, m)
			if mot == "":
				escolhendo = -1
				mudou.emit()
			_avisar(mot if mot != "" else "%s saiu para o serviço: volta em %d hora%s." % [m.nome_exibido(), int(s.h), "" if int(s.h) == 1 else "s"], mot != ""), true)


# ================================================================ Posto

func _posto() -> void:
	var e := Guilda.estado(jogador)
	var atual := Guilda.posto(jogador)
	var postos: Array = Guilda.cfg().postos
	for i in postos.size():
		var q: Dictionary = postos[i]
		var tem := i <= atual
		var p := _papel(self, Rect2(40, 96 + i * 94, 590, 86), Tema.OURO if i == atual else Color("#b98f56"), PAPEL if tem else PAPEL.darkened(0.16), false)
		_item(p, "brasao_guilda", Rect2(14, 13, 58, 58)).modulate = Color.WHITE if tem else Color(0.35, 0.3, 0.3, 0.7)
		_texto(p, String(q.nome), 20, VINHO if tem else TINTA2, Rect2(86, 6, 250, 28))
		var falta := int(q.total) - int(e.ganhos)
		_texto(p, "Seu posto agora" if i == atual else ("Conquistado" if tem else "Faltam %s Brasões" % Rotina.milhar(falta)), 14, TINTA2, Rect2(86, 34, 250, 20))
		if String(q.get("abre", "")) != "":
			_texto(p, "Abre: %s" % q.abre, 14, Color("#3d7a34"), Rect2(86, 56, 270, 22))
		if q.premio.is_empty():
			_texto(p, "Boas-vindas à Guilda!", 15, TINTA2, Rect2(350, 32, 230, 24), true)
		else:
			_premios(p, q.premio, 0, 464, 22, 42)
	var mural := _papel(self, Rect2(652, 96, 588, 556), Color("#b98f56"), Color("#ecd9ae"))
	_texto(mural, "Mural de troféus", 21, VINHO, Rect2(0, 16, 588, 30), true)
	_texto(mural, "%d contratos cumpridos  ·  %d serviços feitos  ·  %s Brasões ganhos" % [int(jogador.diario.get("contratos_guilda", 0)),
		int(jogador.diario.get("servicos_guilda", 0)), Rotina.milhar(int(e.ganhos))], 15, TINTA2, Rect2(0, 48, 588, 22), true)
	if e.mural.is_empty():
		_texto(mural, "Ainda vazio. O primeiro Procurado que você vencer fica pregado aqui.", 16, TINTA2, Rect2(60, 230, 468, 60), true)
	for i in e.mural.size():
		var f: Dictionary = e.mural[i]
		if not Dados.especies.has(f.especie):
			continue
		var cx := _papel(mural, Rect2(18 + i % 6 * 93, 78 + i / 6 * 118, 87, 112), Color(String(Guilda.cfg().contratos[f.dif].cor)).darkened(0.2), PAPEL, false)
		cx.tooltip_text = "%s, o %s%s" % [f.alcunha, Dados.especies[f.especie].nome, " (capturado)" if f.capturado else ""]
		_criatura(cx, String(f.especie), Rect2(8, 4, 71, 68))
		_texto(cx, String(f.alcunha), 12, TINTA, Rect2(2, 74, 83, 34), true)


# ================================================================ Balcão

func _balcao() -> void:
	var l: Array = Guilda.cfg().loja
	for i in l.size():
		var o: Dictionary = l[i]
		var p := _papel(self, Rect2(40 + i % 4 * 304, 98 + i / 4 * 282, 288, 268), Tema.OURO if o.has("movel") else Color("#b98f56"))
		var nome := ""
		var sub := ""
		if o.has("movel"):
			var mv := Casa.movel(String(o.movel))
			nome = String(mv.nome)
			var tem := Casa.guardados(jogador, String(o.movel))
			sub = "Móvel de casa, só da Guilda" if tem == 0 else "Móvel de casa  ·  %d no estoque" % tem
			_figura(p, "res://arte/mapa/%s_hd.png" % String(mv.sprite), Rect2(84, 18, 120, 116)).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		else:
			nome = Rotina.nome_item(String(o.item))
			sub = "%d unidades" % int(o.qtd) if int(o.qtd) > 1 else "1 unidade"
			_item(p, Rotina.icone_item(String(o.item)), Rect2(90, 20, 108, 112))
		_texto(p, nome, 18, TINTA, Rect2(6, 140, 276, 26), true)
		_texto(p, sub, 14, TINTA2, Rect2(6, 168, 276, 22), true)
		var mot := Guilda.motivo_troca(jogador, o)
		_item(p, "brasao_guilda", Rect2(18, 208, 40, 40))
		_texto(p, str(int(o.preco)), 23, VINHO, Rect2(62, 211, 48, 34))
		var b := _botao(p, "trocar_%d" % i, "Trocar" if mot == "" else mot.trim_suffix(" Brasões").trim_suffix(" Brasão"), Rect2(112, 206, 164, 44), func():
			var r := Guilda.trocar(jogador, o)
			mudou.emit()
			_avisar(r if r != "" else "Trocado: %s." % nome, r != ""), mot == "")
		b.disabled = mot != ""
		b.tooltip_text = mot
		b.add_theme_color_override("font_disabled_color", Color("#e8dcff"))
		b.add_theme_font_size_override("font_size", 16 if mot.length() < 16 else 14)
