class_name MoveisUI
extends RefCounted
## O que os móveis com função fazem na tela: criaturas nadando no aquário, medalhas na parede, o piano, a lareira, o
## espelho, a mesa de duelo e o Relógio Arcano. As regras ficam em core/moveis_vivos.gd.

var m  # o mundo (scripts/ui/mundo.gd)
var _tex := {}
var _listas := {}       # elemento -> {ate, l}: a busca no estábulo não roda a cada quadro
var _ninando := 0.0     # segundos de notinhas saindo da Caixa de Música
var _vapor := 0.0       # espuma da banheira


func _init(mundo) -> void:
	m = mundo


## Interagir com um móvel. Devolve false se a ação não é daqui.
func acao(tipo: String, d: Dictionary) -> bool:
	match tipo:
		"lareira":
			_lareira()
		"banho":
			_banheira()
		"caixa_musica":
			_caixa_de_musica()
		"piano":
			_piano()
		"aquario":
			var t := TelaAquario.new()
			t.jogador = m.jogador
			m._abrir_modal(t)
		"poleiro":
			_poleiro()
		"parede_trofeus":
			m.abrir_ficha("conquistas")
		"estante_espiritos":
			m.abrir_espiritos()
		"telescopio":
			m.semana_ui.abrir()
		"tapete_voador":
			m.abrir_viagem(true)
		"espelho":
			_espelho()
		"duelo_mesa":
			_mesa_de_duelo()
		"agenda":
			_agenda(String(d.nome))
		"guarda_roupa":
			m.abrir_trajes()
		_:
			return false
	return true


func processar(dt: float) -> void:
	_ninando = maxf(0.0, _ninando - dt)
	_vapor = maxf(0.0, _vapor - dt)


# ================================================================ por cima do móvel, no mapa

func _vivas(elemento: String, n: int) -> Array:
	if not _listas.has(elemento) or float(_listas[elemento].ate) < m._t:
		_listas[elemento] = {"ate": m._t + 3.0, "l": MoveisVivos.criaturas(m.jogador, elemento, n)}
	return _listas[elemento].l


func _icone(caminho: String, alt: float) -> Texture2D:
	var k := "%s@%d" % [caminho, roundi(alt)]
	if not _tex.has(k):
		_tex[k] = TelaAquario._reduzir(caminho, alt)
	return _tex[k]


func sobre(c: CanvasItem, o: Dictionary) -> void:
	var ac: Dictionary = m.mapa.acoes.get("%d,%d" % [o.cel.x, o.cel.y], {})
	if String(ac.get("tipo", "")) != "movel":
		return
	var r := Rect2(o.rect.position - m.camera, o.rect.size)
	var t: float = m._t
	match String(Casa.movel(String(ac.id)).get("acao", "")):
		"aquario":
			var l := _vivas("agua", 3)
			for k in l.size():
				var tex := TelaAquario.reduzida(l[k].especie_id, 24, l[k].cor_giro if l[k].cintilante else 0.0)
				if tex:
					var f := t * (0.6 + 0.14 * k) + k * 2.1
					_criatura(c, tex, r.position + r.size * Vector2(0.5, 0.36) + Vector2(cos(f) * 14.0, sin(f * 1.7 + k) * 10.0), -sin(f) > 0.0, Color(0.8, 1, 1, 0.94))
			for k in 3:
				var f2 := fposmod(t * 0.45 + k * 0.37, 1.0)
				c.draw_arc(r.position + r.size * Vector2(0.34 + 0.15 * k, 0.6 - 0.46 * f2), 2.6, 0, TAU, 8, Color(1, 1, 1, 0.8 * (1.0 - f2)), 1.4)
		"poleiro":
			var l := _vivas("vento", 1)
			if not l.is_empty():
				var tex := TelaAquario.reduzida(l[0].especie_id, 50, l[0].cor_giro if l[0].cintilante else 0.0)
				if tex:
					var base := r.position + Vector2(r.size.x * 0.46, 15.0 + sin(t * 2.1) * 1.2)
					_criatura(c, tex, base - Vector2(0, tex.get_height() / 2.0), fposmod(t, 14.0) > 9.0, Color.WHITE)
		"parede_trofeus":
			var md := Conquistas.medalhas(m.jogador)
			var k := 0
			for tipo in ["platina", "ouro", "prata", "bronze"]:
				for q in mini(int(md.get(tipo, 0)), 3):
					var tex := _icone("res://arte/itens/medalha_%s.png" % tipo, 26)
					if tex and k < 8:
						c.draw_texture(tex, (r.position + Vector2(r.size.x * (0.15 + 0.235 * (k % 4)), 14.0 + 30.0 * (k / 4)) - Vector2(tex.get_width() / 2.0, 6)).round())
						k += 1
		"estante_espiritos":
			var k := 0
			for id in m.jogador.espiritos:
				var tex := _icone("res://arte/criaturas/espirito_%s.png" % id, 23)
				if tex and k < 4:
					var p := r.position + r.size * Vector2(0.32 + 0.36 * (k % 2), 0.36 + 0.29 * (k / 2)) + Vector2(0, sin(t * 1.8 + k * 1.4) * 1.6)
					c.draw_circle(p, 13, Color(Espiritos.cor(id), 0.25))
					c.draw_texture(tex, (p - tex.get_size() / 2.0).round())
				k += 1
		"lareira":
			var a := 0.13 + 0.05 * sin(t * 7.3) + 0.03 * sin(t * 13.1)
			c.draw_circle(r.position + r.size * Vector2(0.5, 0.72), 22.0 + sin(t * 9.0) * 1.5, Color(1.0, 0.62, 0.2, a))
		"caixa_musica":
			if _ninando > 0.0:
				_subindo(c, r, "♪", Color("#ffe08a"))
		"banho":
			if _vapor > 0.0:
				for k in 7:
					var f3 := fposmod(t * 0.4 + k * 0.143, 1.0)
					var p2 := r.position + Vector2(r.size.x * (0.14 + 0.12 * k), 10.0 - 46.0 * f3) + Vector2(sin(t * 2.0 + k) * 5.0, 0)
					c.draw_circle(p2, 5.0 + 3.0 * (k % 3), Color(1, 1, 1, 0.35 * (1.0 - f3)))
					c.draw_arc(p2, 5.0 + 3.0 * (k % 3), 0, TAU, 14, Color(1, 1, 1, 0.8 * (1.0 - f3)), 1.4)


func _criatura(c: CanvasItem, tex: Texture2D, centro: Vector2, para_direita: bool, cor: Color) -> void:
	var tam := tex.get_size()
	c.draw_texture_rect(tex, Rect2(centro - tam / 2.0, Vector2(-tam.x if para_direita else tam.x, tam.y)), false, cor)


func _subindo(c: CanvasItem, r: Rect2, txt: String, cor: Color) -> void:
	for k in 4:
		var f := fposmod(m._t * 0.5 + k * 0.25, 1.0)
		var p := r.position + Vector2(r.size.x * 0.5 + sin(m._t * 2.2 + k * 1.9) * 20.0 - 6.0, 6.0 - 58.0 * f)
		c.draw_string_outline(m.get_theme_default_font(), p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(0.15, 0.08, 0.2, 1.0 - f))
		c.draw_string(m.get_theme_default_font(), p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(cor, 1.0 - f))


# ================================================================ ações simples

func _lareira() -> void:
	var j: Jogador = m.jogador
	var tinha := MoveisVivos.descanso_s(j) > 0
	MoveisVivos.descansar(j)
	m.casa_ui.pet_vem_para(m.pos)
	m._atualizar_efeitos_hud()
	m._toast("O calor da lareira renovou o descanso." if tinha else "Você descansou na lareira: suas criaturas ganham +5% de XP por 1 hora.", Tema.BOM)
	m._autosalvar()


func _banheira() -> void:
	var j: Jogador = m.jogador
	var n := MoveisVivos.banho(j)
	_vapor = 7.0
	Som.efeito("cura")
	m._toast("Banho de espuma! Time curado e +%d de amizade para %d criatura%s." % [MoveisVivos.AMIZADE_BANHO, n, "" if n == 1 else "s"] if n > 0
		else "Água quentinha: o time está curado. A amizade do banho volta amanhã.", Tema.BOM)
	m._autosalvar()


func _caixa_de_musica() -> void:
	var quem := MoveisVivos.ninar(m.jogador)
	_ninando = 40.0
	var tocador := Node.new()  # enquanto este nó existir, a canção toca no lugar da música da casa
	m.add_child(tocador)
	Som.entrar(tocador, Som.existente("casa_ninar"))
	m.get_tree().create_timer(40.0).timeout.connect(func():
		if is_instance_valid(tocador):
			tocador.queue_free())
	if quem.is_empty():
		m._toast("A caixa toca a canção de ninar." if Companheiro.atual(m.jogador) or Lar.pet(m.jogador)
			else "A caixa toca a canção de ninar. Com um companheiro ou pet em casa, eles ganhariam amizade.", Tema.TEXTO_SUAVE)
		return
	m.casa_ui.pet_balao = "♥"
	m.casa_ui.pet_balao_t = 6.0
	m._toast("%s ouviu a canção de ninar: +%d de amizade." % [" e ".join(quem), MoveisVivos.AMIZADE_NINAR], Tema.BOM)
	m._autosalvar()


func _poleiro() -> void:
	var l := MoveisVivos.criaturas(m.jogador, "vento", 1)
	if l.is_empty():
		m._dialogo(["O poleiro está vazio. Capture uma criatura de Vento e ela pousa aqui."])
		return
	Som.voz_de(l[0])
	m._dialogo(["%s estica as asas e olha para você. (Pousa aqui a sua criatura de Vento favorita, ou a mais forte.)" % l[0].nome_exibido()])


func _piano() -> void:
	var atual := MoveisVivos.musica(m.jogador)
	var ops: Array = []
	for x in MoveisVivos.MUSICAS:
		ops.append({"texto": ("♪  " if x[0] == atual else "") + String(x[1]), "sub": String(x[2]) + (" · tocando agora" if x[0] == atual else "")})
	var i: int = await m._acoes.menu("Piano Encantado", "As teclas se mexem sozinhas. O que ele vai tocar na sua casa?", ops)
	if i < 0:
		return
	MoveisVivos.escolher_musica(m.jogador, String(MoveisVivos.MUSICAS[i][0]))
	Som.base(m.musica_daqui())
	m._toast("Tocando em casa: %s." % MoveisVivos.MUSICAS[i][1], Tema.BOM)
	m._autosalvar()


func _mesa_de_duelo() -> void:
	var j: Jogador = m.jogador
	var especies := MoveisVivos.time_da_mesa(Escola.nivel_npc(j, 0))
	var nomes: Array = especies.map(func(id): return String(Dados.especies[id].nome))
	var livre := MoveisVivos.disponivel(j, "mesa_duelo")
	var i: int = await m._acoes.menu("Mesa de Duelo", "As runas da mesa conjuram um time novo por dia. Hoje: %s.\n%s" % [", ".join(nomes),
		"Primeira vitória do dia: 1 Baú de Prata, 3 Selos de Prata e %d de Aço Negro." % MoveisVivos.DUELO_ACO if livre else "O prêmio de hoje já é seu; ainda dá para treinar por XP."],
		[{"texto": "Duelar", "sub": "Três contra três, no seu nível"}])
	if i < 0:
		return
	var liga: String = await m.escolher_runa("Mesa de Duelo", j.time())
	if liga == "":
		return
	var venceu: bool = await m._acoes.duelo({"nome": "Mesa de Duelo", "especies": especies, "n": 3, "nivel_rel": 0, "runa": liga, "titulo": "Treino em casa", "legenda": "Mesa de Duelo"})
	if not venceu:
		m._toast("As runas apagam. O mesmo time espera por você até a meia-noite.", Tema.TEXTO_SUAVE)
		return
	var itens := MoveisVivos.premio_mesa(j)
	if itens.is_empty():
		m._toast("Vitória na Mesa de Duelo!", Tema.BOM)
	else:
		m._recompensa("ev_torneio", "Mesa de Duelo vencida!", Rotina.texto_itens(itens) + ". O baú está na Rotina [Y].", Color("#ffcf4a"))
	m._autosalvar()


# ================================================================ Relógio Arcano

func _agenda(titulo: String) -> void:
	var raiz := _janela(titulo, "O que está pronto agora no seu dia", Vector2(620, 0))
	var v: VBoxContainer = raiz.get_meta("v")
	var l := MoveisVivos.agenda(m.jogador)
	l.sort_custom(func(a, b): return a.pronto and not b.pronto)
	for e in l:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Tema.caixa(Color("#2c2450") if e.pronto else Color("#1a1530"), 10, Tema.OURO if e.pronto else Color("#3a3260"), 2 if e.pronto else 1, 6))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		p.add_child(h)
		h.add_child(Tema.icone_item(String(e.icone), 38))
		var tx := VBoxContainer.new()
		tx.add_theme_constant_override("separation", 0)
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.add_child(Tema.label(String(e.titulo), 17, Color.WHITE if e.pronto else Tema.TEXTO_SUAVE))
		tx.add_child(Tema.label(String(e.texto), 14, Color("#ffe08a") if e.pronto else Tema.TEXTO_SUAVE))
		h.add_child(tx)
		h.add_child(Tema.label("Pronto" if e.pronto else "", 15, Tema.BOM))
		v.add_child(p)
	var falta := Rotina.falta_para_amanha(Rotina.agora())
	v.add_child(Tema.label("O dia vira em %d h %02d min." % [falta / 3600, (falta % 3600) / 60], 14, Tema.TEXTO_SUAVE))
	m._abrir_modal(raiz)


func _janela(titulo: String, sub: String, tam: Vector2) -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.62)
	fundo.size = Vector2(1280, 720)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.OURO, 2, 18))
	p.position = Vector2((1280 - tam.x) / 2.0, 34)
	p.custom_minimum_size = tam
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	v.add_child(Tema.label(titulo, 27, Tema.OURO, true))
	v.add_child(Tema.label(sub, 15, Tema.TEXTO_SUAVE))
	raiz.set_meta("v", v)
	return raiz


# ================================================================ Espelho Mágico

func _espelho() -> void:
	var raiz := _janela("Espelho Mágico", "O espelho mostra quem você quiser ser. Trocar é grátis, quantas vezes quiser.", Vector2(760, 0))
	var v: VBoxContainer = raiz.get_meta("v")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	var vidro := PanelContainer.new()
	vidro.custom_minimum_size = Vector2(290, 430)
	var moldura := Tema.caixa(Color("#8fb4d8"), 130, Color("#d9a441"), 8, 10)
	moldura.corner_detail = 20  # sem isto a curva grande sai facetada
	vidro.add_theme_stylebox_override("panel", moldura)
	h.add_child(vidro)
	var img := TextureRect.new()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vidro.add_child(img)
	var lado := VBoxContainer.new()
	lado.custom_minimum_size = Vector2(400, 0)
	lado.add_theme_constant_override("separation", 10)
	h.add_child(lado)
	var j: Jogador = m.jogador
	var botoes := {}
	var tons: Array = []
	var pintar := func():
		var tex := Pele.textura("res://arte/mapa/%s.png" % j.sprite_mapa(), j.tom_pele)
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, 0, tex.get_width() / 3.0, tex.get_height() / 4.0)
		img.texture = at
		for g in botoes:
			botoes[g].add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2 if j.genero == g else Tema.PAINEL, 12, Tema.OURO if j.genero == g else Tema.BORDA, 3 if j.genero == g else 2))
		for i in tons.size():
			for est in ["normal", "hover", "pressed"]:
				tons[i].add_theme_stylebox_override(est, Tema.caixa(Pele.TONS[i], 26, Tema.OURO if i == j.tom_pele else Color(1, 1, 1, 0.25), 4 if i == j.tom_pele else 2, 0))
		m._autosalvar()
		m.mundo_cv.queue_redraw()
	lado.add_child(Tema.label("Aparência", 18, Tema.TEXTO_SUAVE))
	var hg := HBoxContainer.new()
	hg.add_theme_constant_override("separation", 10)
	lado.add_child(hg)
	for par in [["menino", "Menino"], ["menina", "Menina"]]:
		var g := String(par[0])
		var b := Tema.botao(String(par[1]), func():
			j.mudar_aparencia(g, j.tom_pele)
			pintar.call())
		b.custom_minimum_size = Vector2(194, 50)
		hg.add_child(b)
		botoes[g] = b
	lado.add_child(Tema.label("Tom de pele", 18, Tema.TEXTO_SUAVE))
	var ht := HBoxContainer.new()
	ht.add_theme_constant_override("separation", 10)
	lado.add_child(ht)
	for i in Pele.TONS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 52)
		b.pressed.connect(func():
			j.mudar_aparencia(j.genero, i)
			pintar.call())
		ht.add_child(b)
		tons.append(b)
	lado.add_child(Tema.label("Roupa", 18, Tema.TEXTO_SUAVE))
	lado.add_child(Tema.label("Vestindo: %s" % String(Dados.trajes.get(j.traje, {}).get("nome", "Aprendiz")), 16, Tema.TEXTO))
	lado.add_child(Tema.botao("Abrir os trajes", func():
		m._fechar_modal(raiz)
		m.abrir_trajes(), true))
	raiz.set_meta("img", img)
	pintar.call()
	m._abrir_modal(raiz)
