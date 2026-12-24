class_name TelaSemana
extends Control
## Semana dos Reinos [Q]: o mural de avisos com o tipo de cada dia, o evento do fim de semana, os próximos e a troca
## de Medalhas do Torneio. Regras em core/eventos.gd.

signal mudou
signal ir_ate_pregoeiro
signal convite_usado

const TINTA := Color("#3d2a18")
const TINTA2 := Color("#7a5a38")
const PAPEL := Color("#f6e8c8")

var jogador: Jogador
var aba := "calendario"  # "calendario" ou "loja"
var _msg := ""
var _msg_ruim := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	var fundo := ColorRect.new()
	fundo.color = Color("#6b432a")
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	var palco := Control.new()
	palco.size = Vector2(1280, 720)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.draw.connect(_desenhar_madeira.bind(palco))
	add_child(palco)
	_topo()
	if aba == "loja":
		_loja()
	else:
		_dias()
		_fim_de_semana()
		_hoje()
		_proximos()
		_hora_especie()
	_rodape()
	call_deferred("_fechar_na_frente")


func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)


func _desenhar_madeira(p: Control) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 9:
		var y := i * 82.0
		p.draw_rect(Rect2(0, y, 1280, 82), Color("#7a4e31").lerp(Color("#694129"), r.randf()))
		for k in 5:
			var x := r.randf() * 1100
			p.draw_rect(Rect2(x, y + 12 + r.randf() * 58, 60 + r.randf() * 160, 2), Color(0.25, 0.14, 0.08, 0.28))
		p.draw_rect(Rect2(0, y + 79, 1280, 3), Color("#3f2616"))
		p.draw_rect(Rect2(0, y, 1280, 2), Color(1, 0.85, 0.65, 0.10))
	p.draw_rect(Rect2(0, 0, 1280, 82), Color("#2a1524", 0.94))
	p.draw_rect(Rect2(0, 80, 1280, 3), Color("#d9a441"))


# ================================================================ peças

func _texto(pai: Control, t: String, tam: int, cor: Color, r: Rect2, centro := false, sombra := false) -> Label:
	var l := Tema.label(t, tam, cor, sombra)
	l.position = r.position
	l.custom_minimum_size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)
	l.set_deferred("size", r.size)
	return l


## Papel preso no mural, com sombra e tachinha.
func _papel(r: Rect2, borda := Color("#b98f56"), tacha := Color("#d8485f"), cor := PAPEL) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cx := Tema.caixa(cor, 8, borda, 3, 0)
	cx.shadow_color = Color(0.1, 0.04, 0.02, 0.45)
	cx.shadow_size = 6
	cx.shadow_offset = Vector2(2, 5)
	p.add_theme_stylebox_override("panel", cx)
	p.draw.connect(func():
		var c := Vector2(r.size.x / 2.0, 4)
		p.draw_circle(c + Vector2(1, 3), 8, Color(0, 0, 0, 0.25))
		p.draw_circle(c, 8, tacha.darkened(0.35))
		p.draw_circle(c, 6, tacha)
		p.draw_circle(c + Vector2(-2, -2), 2, Color(1, 1, 1, 0.8)))
	add_child(p)
	return p


func _icone(pai: Control, id: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(id if id.begins_with("res://") else "res://arte/itens/%s.png" % id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	return t


static func _data(t: int) -> String:
	var d := Festas.data(t)
	return "%02d/%02d" % [int(d.day), int(d.month)]


# ================================================================ topo e rodapé

func _topo() -> void:
	_texto(self, "Semana dos Reinos", 31, Color.WHITE, Rect2(28, 8, 560, 40), false, true)
	var t := Eventos.agora()
	_texto(self, "%s, %s  ·  tudo aqui segue o relógio do seu computador" % [Eventos.DIAS[Eventos.dia_da_semana(t)], _data(t)], 15, Color("#ffd9a0"), Rect2(30, 50, 600, 24))
	var hb := HBoxContainer.new()
	hb.position = Vector2(650, 18)
	hb.add_theme_constant_override("separation", 8)
	add_child(hb)
	for par in [["calendario", "Calendário"], ["loja", "Prêmios do Torneio"]]:
		var ch := String(par[0])
		var b := Tema.botao(String(par[1]), func():
			aba = ch
			_msg = ""
			_montar(), aba == ch)
		b.custom_minimum_size = Vector2(170, 46)
		hb.add_child(b)
	var p := PanelContainer.new()
	p.position = Vector2(1046, 14)
	p.custom_minimum_size = Vector2(206, 52)
	p.tooltip_text = "Medalhas do Torneio: ganhe vencendo alunos no Torneio da Escola"
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#4a1a2c"), 26, Tema.OURO, 2, 6))
	add_child(p)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	h.add_child(Tema.icone_item("medalha_torneio", 36))
	var n := Eventos.medalhas(jogador)
	h.add_child(Tema.label("%d Medalha%s" % [n, "" if n == 1 else "s"], 18, Color("#ffe08a"), true))


func _rodape() -> void:
	var carta := Eventos.carta_disponivel(jogador)
	if aba == "loja":
		var l := _texto(self, _msg, 18, Color("#ffb3a6") if _msg_ruim else Color("#b9ffcf"), Rect2(40, 672, 1040, 28), true, true)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color("#2a1524"))
		return
	var b := Tema.botao("Ir até o Pregoeiro", func(): ir_ate_pregoeiro.emit(), carta)
	b.position = Vector2(28, 664)
	b.custom_minimum_size = Vector2(210, 46)
	add_child(b)
	_icone(self, "carta_semana", Rect2(252, 664, 46, 46)).modulate = Color.WHITE if carta else Color(1, 1, 1, 0.55)
	var q := "A carta desta semana espera por você: %s." % Festas.texto_itens(Eventos.cfg().carta.itens) if carta else "Você já pegou a carta desta semana. Na segunda-feira chega outra."
	var l := _texto(self, q, 15, Color.WHITE if carta else Color("#ffd9a0"), Rect2(308, 664, 790, 46), false, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


# ================================================================ calendário

func _dias() -> void:
	var t := Eventos.agora()
	var hoje := Eventos.dia_da_semana(t)
	var tipos := Eventos.ordem(Eventos.semana(t))
	for i in 4:
		var tp := String(tipos[i])
		var eh_hoje := i == hoje
		var p := _papel(Rect2(28 + i * 162, 102, 150, 226), Tema.OURO if eh_hoje else Color("#b98f56"), Tema.cor_elemento(tp), Color("#fff6dc") if eh_hoje else PAPEL)
		_texto(p, Eventos.DIAS[i], 18, TINTA, Rect2(4, 14, 142, 26), true)
		_texto(p, _data(t + (i - hoje) * 86400), 13, TINTA2, Rect2(4, 38, 142, 20), true)
		_icone(p, "tipo_" + tp, Rect2(31, 62, 88, 88))
		_texto(p, Dados.nome_elemento(tp), 20, TINTA, Rect2(4, 153, 142, 28), true)
		if eh_hoje:
			var s := Panel.new()
			s.position = Vector2(29, 186)
			s.size = Vector2(92, 28)
			s.add_theme_stylebox_override("panel", Tema.caixa(Color("#b8344f"), 14, Tema.OURO, 2, 0))
			p.add_child(s)
			_texto(s, "Hoje", 15, Color.WHITE, Rect2(0, 3, 92, 22), true)
		else:
			_texto(p, "já passou" if i < hoje else "3× mais comum", 14, TINTA2, Rect2(4, 188, 142, 22), true)
		if i < hoje:
			p.modulate = Color(0.78, 0.74, 0.7)


func _fim_de_semana() -> void:
	var t := Eventos.agora()
	var id := Eventos.evento_da_semana(t)
	var i := Eventos.info(id)
	var valendo := Eventos.ativo(t) != ""
	var cor := Color(String(i.cor))
	var p := _papel(Rect2(686, 102, 566, 226), Tema.OURO if valendo else cor.darkened(0.25), cor, Color("#fff6dc") if valendo else PAPEL)
	_icone(p, String(i.icone), Rect2(16, 34, 132, 132))
	var tp := Eventos.tipo_da_cacada(t) if id == "cacada" else ""
	_texto(p, String(i.nome) + (": " + Dados.nome_elemento(tp) if tp != "" else ""), 26 if tp == "" else 23, TINTA, Rect2(164, 14, 390, 36))
	var ini := Eventos.inicio_evento(t)
	_texto(p, "Sexta %s às %dh até domingo %s, 23h59" % [_data(ini), int(Eventos.cfg().inicio_h), _data(ini + 2 * 86400)], 14, TINTA2, Rect2(164, 50, 390, 22))
	_texto(p, String(i.texto), 16, TINTA, Rect2(164, 76, 388, 72))
	if tp != "":  # o tipo da vez vai no canto do ícone; o texto dela ocupa as 3 linhas
		_icone(p, "tipo_" + tp, Rect2(98, 118, 58, 58))
	else:
		_texto(p, String(i.dica), 14, TINTA2, Rect2(164, 150, 388, 40))
	var s := Panel.new()
	s.position = Vector2(14, 184)
	s.size = Vector2(538, 32)
	s.add_theme_stylebox_override("panel", Tema.caixa(Color("#2f7d4f") if valendo else Color("#4a3358"), 16, Color(1, 1, 1, 0.35), 1, 0))
	p.add_child(s)
	_texto(s, "Valendo agora! Termina em %s" % Eventos.duracao(Eventos.fim_evento(t) - t) if valendo else "Começa em %s" % Eventos.duracao(ini - t), 16, Color.WHITE, Rect2(0, 4, 538, 24), true)


## O que vale agora, com as criaturas do tipo (em sombra as que o mago ainda não viu).
func _hoje() -> void:
	var p := _papel(Rect2(28, 344, 636, 306))
	var t := Eventos.agora()
	var ev := Eventos.ativo(t)
	var tp := Eventos.tipo_da_cacada(t) if ev == "cacada" else Eventos.tipo_do_dia(t)
	if tp == "":
		var i := Eventos.info(ev if ev != "" else Eventos.evento_da_semana(t))
		_texto(p, "Neste fim de semana" if ev != "" else "Hoje à noite", 21, TINTA, Rect2(18, 14, 600, 30))
		_icone(p, String(i.icone), Rect2(238, 52, 160, 160))
		_texto(p, String(i.curto), 24, TINTA, Rect2(18, 216, 600, 36), true)
		_texto(p, String(i.dica), 16, TINTA2, Rect2(30, 254, 576, 44), true)
		return
	_texto(p, "Hoje saem da grama" if ev == "" else "Só estas saem da grama", 21, TINTA, Rect2(18, 14, 600, 30))
	var txt := "Criaturas de %s aparecem 3× mais em todos os reinos, e às vezes um filhote aparece longe de casa. Capturar uma dá +25%% de Seiva Arcana." % Dados.nome_elemento(tp)
	if ev == "cacada":
		txt = "Até domingo, só criaturas de %s aparecem na grama alta, em qualquer reino. Capturar uma dá +50%% de Seiva Arcana." % Dados.nome_elemento(tp)
	_texto(p, txt, 15, TINTA2, Rect2(18, 44, 600, 46))
	var l := Eventos.visitantes(tp)
	var rng := RandomNumberGenerator.new()
	rng.seed = Eventos.dia(t)
	for i in range(l.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = l[i]
		l[i] = l[k]
		l[k] = x
	var vistas: Dictionary = jogador.diario.especies_vistas
	for i in mini(10, l.size()):
		var id := String(l[i])
		var visto := vistas.has(id) or int(jogador.diario.especies_capturadas.get(id, 0)) > 0
		var r := Rect2(20 + (i % 5) * 120, 94 + (i / 5) * 102, 116, 78)
		var arte := "res://arte/criaturas/%s.png" % id
		if ResourceLoader.exists(arte):
			_icone(p, arte, r).modulate = Color.WHITE if visto else Color(0.16, 0.1, 0.12, 0.85)
		_texto(p, String(Dados.especies[id].nome) if visto else "???", 13, TINTA, Rect2(r.position.x, r.end.y, 116, 20), true)


func _proximos() -> void:
	var p := _papel(Rect2(686, 344, 566, 146))
	_texto(p, "Próximos fins de semana", 21, TINTA, Rect2(18, 14, 530, 30))
	var t := Eventos.agora()
	for i in 2:
		var id := Eventos.evento_da_semana(t, i + 1)
		var e := Eventos.info(id)
		var y := 44 + i * 49
		var q := ColorRect.new()
		q.color = Color(0.45, 0.28, 0.12, 0.10 if i % 2 == 0 else 0.0)
		q.position = Vector2(12, y)
		q.size = Vector2(542, 48)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(q)
		_icone(p, String(e.icone), Rect2(20, y + 3, 42, 42))
		_texto(p, _data(Eventos.inicio_evento(t) + (i + 1) * 7 * 86400), 17, TINTA, Rect2(74, y + 12, 60, 24))
		_texto(p, String(e.nome), 17, TINTA, Rect2(138, y + 3, 400, 24))
		_texto(p, String(e.curto) + (": " + Dados.nome_elemento(Eventos.tipo_da_cacada(t, i + 1)) if id == "cacada" else ""), 14, TINTA2, Rect2(138, y + 24, 400, 22))


## Hora da Espécie: a que vale agora ou a próxima, e o convite da semana.
func _hora_especie() -> void:
	var t := Eventos.agora()
	var a := HoraEspecie.agora(t)
	var prox := HoraEspecie.proxima(t)
	var id := String((a if not a.is_empty() else prox).especie)
	var p := _papel(Rect2(686, 504, 566, 146), Tema.OURO if not a.is_empty() else Color("#b98f56"), Color("#ffb34d"), Color("#fff6dc") if not a.is_empty() else PAPEL)
	_icone(p, "res://arte/criaturas/%s.png" % id, Rect2(14, 18, 112, 112))
	_texto(p, "Hora da Espécie: %s" % Dados.especies[id].nome, 20, TINTA, Rect2(140, 10, 416, 28))
	var quando := "Valendo agora! Termina em %s." % Eventos.duracao(int(a.get("fim", t)) - t) if not a.is_empty() else ("Sábado, %s, o dia todo." % _data(int(prox.ini)) if prox.sabado else "Quarta, %s, das %dh às %dh." % [_data(int(prox.ini)), int(HoraEspecie.cfg().de), int(HoraEspecie.cfg().ate)])
	_texto(p, quando, 15, Color("#1f6b3f") if not a.is_empty() else TINTA2, Rect2(140, 38, 416, 22))
	_texto(p, "Domina a grama: fragmentos em dobro, %d× mais cintilantes." % int(HoraEspecie.cfg().cintilante), 14, TINTA2, Rect2(140, 60, 416, 22))
	var tem := HoraEspecie.tem_convite(jogador, t)
	var b := Tema.botao("Usar o convite da semana (1 hora)" if tem else "Convite usado. Outro na segunda", _usar_convite, tem and a.is_empty())
	b.name = "Convite"
	b.disabled = not tem or not a.is_empty()
	b.position = Vector2(140, 92)
	b.custom_minimum_size = Vector2(412, 42)
	b.add_theme_font_size_override("font_size", 16)
	p.add_child(b)


func _usar_convite() -> void:
	var id := HoraEspecie.da_semana(Eventos.agora())
	JanelaSim.pedir(self, "Começar a Hora da Espécie?", "%s domina a grama alta por 1 hora a partir de agora. Há um convite por semana." % Dados.especies[id].nome, "Começar agora", func():
		if HoraEspecie.usar_convite(jogador) == "":
			mudou.emit()
			convite_usado.emit())


# ================================================================ prêmios do Torneio

func _loja() -> void:
	var valendo := Eventos.ativo() == "torneio"
	var p := _papel(Rect2(28, 102, 1224, 70), Color("#b98f56"), Color("#ff7a8a"))
	_icone(p, "ev_torneio", Rect2(16, 10, 52, 52))
	_texto(p, "Valendo agora: cada vitória contra um aluno no pátio das escolas dá Medalhas." if valendo
		else "Medalhas saem no Torneio da Escola, vencendo os alunos no pátio. O próximo começa em %s." % _data(_proximo_torneio()), 17, TINTA, Rect2(82, 12, 1120, 24))
	_texto(p, "Liga Aberta: 2 medalhas. Liga Crescente: 3. Liga Plena: 4. A 1ª vitória do dia contra cada aluno dá mais 2. Elas não vencem: junte à vontade.", 14, TINTA2, Rect2(82, 37, 1120, 24))
	var k := 0
	for o in Eventos.cfg().loja:
		_oferta(o, Rect2(28 + (k % 4) * 309, 190 + (k / 4) * 236, 297, 222))
		k += 1


func _proximo_torneio() -> int:
	var t := Eventos.agora()
	for i in 12:
		if Eventos.evento_da_semana(t, i) == "torneio":
			return Eventos.inicio_evento(t) + i * 7 * 86400
	return t


func _oferta(o: Dictionary, r: Rect2) -> void:
	var id := Eventos.id_oferta(o)
	var p := _papel(r, Color("#8f6bb0") if o.has("movel") else (Tema.OURO if o.has("traje") else Color("#b98f56")))
	var nome := ""
	var tipo := "Prêmio"
	if o.has("traje"):
		nome = String(Dados.trajes[id].nome)
		tipo = "Traje"
		var arq := "res://arte/mapa/traje_%s_%s.png" % [id, "menina" if jogador.genero == "menina" else "menino"]
		var at := AtlasTexture.new()
		at.atlas = load(arq)
		at.region = Rect2(0, 0, at.atlas.get_width() / 3.0, at.atlas.get_height() / 4.0)
		var tr := _icone(p, "medalha_torneio", Rect2(86, 16, 124, 104))
		tr.texture = at
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elif o.has("movel"):
		nome = String(Casa.movel(id).nome)
		tipo = "Móvel de casa"
		_icone(p, "res://arte/mapa/%s.png" % String(Casa.movel(id).sprite), Rect2(86, 18, 124, 100)).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		nome = Rotina.nome_item(id)
		_icone(p, Rotina.icone_item(id), Rect2(94, 18, 108, 98))
	_texto(p, nome, 17, TINTA, Rect2(6, 122, r.size.x - 12, 24), true)
	_texto(p, tipo, 13, TINTA2, Rect2(6, 145, r.size.x - 12, 20), true)
	var fim := Eventos.esgotada(jogador, o)
	var b := Tema.botao("Já é seu" if fim else "%d Medalhas" % int(o.preco), func(): _trocar(o, nome), not fim and Eventos.medalhas(jogador) >= int(o.preco))
	b.disabled = fim or Eventos.medalhas(jogador) < int(o.preco)
	b.position = Vector2(48, 168)
	b.custom_minimum_size = Vector2(r.size.x - 96, 44)
	p.add_child(b)


func _trocar(o: Dictionary, nome: String) -> void:
	var e := Eventos.comprar(jogador, o)
	_msg_ruim = e != ""
	_msg = e
	if e == "":
		_msg = "%s é seu! %s" % [nome, "Vista em Mago › Trajes [V]." if o.has("traje") else ("Está no armazém da casa." if o.has("movel") else ("Abra na Rotina [Y]." if Tesouros.eh(String(o.item)) else ""))]
	Som.efeito("ui_erro" if e != "" else "moeda")
	if e == "":
		mudou.emit()
	_montar()
