class_name FestaUI
extends RefCounted
## O que a festa da época mostra no mundo: a neve por cima do chão e dos telhados, a árvore que acende uma estrela
## por vez, a Nívea, o Téo, os montes de neve, os flocos caindo, os fogos dos dias especiais, a música perto da
## árvore e o botão do HUD. As regras ficam em core/festas.gd; a arte vem de ferramentas/gerar_neve_festa.py e
## gerar_arte_festa.py. Fora de época, nada disso existe e o mundo volta ao normal sozinho.

const PASTA := "res://arte/mapa/neve/"
const CORES := [Color("#ffd24a"), Color("#ff7a8a"), Color("#7fd0ff"), Color("#8ff0b0"), Color("#d9a8ff")]
const RAIO_MUSICA := 11.0  # em casas, a partir da árvore

var m  # o mundo (scripts/ui/mundo.gd)
var nevando := false
var botao: Button
var selo: Label
var _dias: Label
var chao_neve: Texture2D
var _mini: Image
var _tex: Dictionary = {}
var _arvore: Texture2D
var _pontos: Array = []
var _tocando := false
var _transp := 1.0
var _acesas_antes := -1
var _t_acendeu := -10.0
var _t_confere := 0.0


func _init(mundo) -> void:
	m = mundo


# ================================================================ HUD

func montar() -> void:
	botao = Button.new()
	botao.position = Vector2(604, 14)  # à direita do painel do mago, que chega a 595 px com números grandes
	botao.custom_minimum_size = Vector2(254, 58)
	botao.focus_mode = Control.FOCUS_NONE
	botao.add_theme_stylebox_override("normal", Tema.caixa(Color("#1d2f66", 0.94), 29, Color("#8fd8ff"), 2, 6))
	botao.add_theme_stylebox_override("hover", Tema.caixa(Color("#2a4288", 0.97), 29, Color.WHITE, 2, 6))
	botao.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16244f", 0.97), 29, Color("#ffd24a"), 2, 6))
	botao.tooltip_text = "Presente do dia, missões e loja da festa  [F]"
	botao.pressed.connect(abrir)
	var ic := Tema.icone_item("floco_estrela", 46)
	ic.position = Vector2(8, 6)
	ic.size = Vector2(46, 46)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(ic)
	var l := Tema.label("Festa do Inverno  [F]", 17, Color.WHITE, true)
	l.position = Vector2(62, 7)
	botao.add_child(l)
	_dias = Tema.label("", 14, Color("#bfe6ff"))
	_dias.position = Vector2(62, 30)
	botao.add_child(_dias)
	selo = Tema.label("!", 15, Color.WHITE, true)
	selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo.size = Vector2(24, 24)
	selo.position = Vector2(232, -6)
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selo.add_theme_stylebox_override("normal", Tema.caixa(Color("#e0414f"), 12, Color.WHITE, 2, 0))
	botao.add_child(selo)
	m.add_child(botao)
	if m.camada_modal:
		m.move_child(botao, m.camada_modal.get_index())  # as telas abertas ficam por cima
	atualizar()


func atualizar() -> void:
	if botao == null:
		return
	botao.visible = Festas.ativa() != "" and m.mapa != null and not Casa.eh_casa(m.mapa.id) and not m.novato()
	if not botao.visible:
		return
	var d := Festas.dias_restantes()
	_dias.text = "%s  ·  %s" % ["Último dia!" if d == 1 else "Faltam %d dias" % d, "%d Fichas" % Festas.fichas(m.jogador)]
	var n := Festas.pendencias(m.jogador)
	selo.visible = n > 0
	selo.text = str(n)


func abrir(aba := "festa") -> void:
	if m.bloqueado or Festas.ativa() == "":
		return
	var t := TelaFesta.new()
	t.jogador = m.jogador
	t.aba = aba
	t.perto = perto()
	t.tem_arvore = m.mapa.festa_area.size.x > 0
	t.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	t.ir_ate_arvore.connect(func():
		m._fechar_modal(t)
		ir_ate_arvore())
	t.ir_missao.connect(func(id):
		m._fechar_modal(t)
		ir_para_missao(id))
	m._abrir_modal(t)


## Perto o bastante da árvore para abrir o presente e trocar Fichas?
func perto() -> bool:
	var a: Rect2i = m.mapa.festa_area
	return a.size.x > 0 and Vector2(m.pos).distance_to(Vector2(a.position) + Vector2(a.size) / 2.0) <= 6.0


func ir_ate_arvore() -> void:
	var a: Rect2i = m.mapa.festa_area
	if a.size.x == 0:
		m._toast("Aqui dentro não há árvore. Saia para a rua: cada reino tem a sua.", Tema.TEXTO_SUAVE)
		return
	var frente := Vector2i(a.position.x + a.size.x / 2, a.end.y)
	if m.pos == frente or m.andar_ate(frente):
		m._toast("Indo até a árvore da festa…", Tema.BOM)


## Botão "Ir" de uma missão da festa: o mago sai andando até onde ela se faz.
func ir_para_missao(id: String) -> void:
	var a := {}
	match id:
		"montes":
			a = {"celulas": m.mapa.extras.keys().filter(func(c): return m.mapa.extras[c] == "monte"), "interagir": true, "onde": "o monte de neve mais perto"}
			if a.celulas.is_empty() and m.mapa.exterior:
				m._toast("Os montes daqui já foram cavados. Os outros reinos têm mais 5 cada.", Tema.TEXTO_SUAVE)
				return
		"guerra":
			a = {"celulas": m.mapa.extras.keys().filter(func(c): return m.mapa.extras[c] == "teo"), "interagir": true, "onde": "o Téo"}
		"totens":
			a = {"celulas": m.mapa.encontrar("@").filter(func(c): return Colecao.totem_pronto(m.jogador, m._ks(c))), "interagir": true, "onde": "um totem aceso"}
			if a.celulas.is_empty() and m.mapa.exterior:
				m._toast("Nenhum totem aceso neste reino agora. Eles voltam a brilhar em alguns minutos.", Tema.TEXTO_SUAVE)
				return
		_:
			a = {"celulas": m.mapa.encontrar("\""), "interagir": false, "onde": "a grama alta"}
	if not m.ir_ate_alvos(a):
		m._toast("Saia para a rua: isso se faz lá fora." if not m.mapa.exterior else "Não achei caminho até lá daqui.", Tema.TEXTO_SUAVE)


# ================================================================ entrada no mapa

func ao_entrar() -> void:
	Festas.aplicar(m.jogador, m.mapa)
	nevando = Festas.ativa() != "" and m.mapa.exterior
	chao_neve = null
	_mini = null
	_tocando = false
	_acesas_antes = -1
	if nevando:
		var p := PASTA + "chao_%s.png" % m.mapa.id
		if ResourceLoader.exists(p):
			chao_neve = load(p)
			_mini = chao_neve.get_image()
			if _mini.is_compressed():
				_mini.decompress()
			_mini.convert(Image.FORMAT_RGBA8)
			_mini.resize(m.mapa.largura, m.mapa.altura, Image.INTERPOLATE_BILINEAR)
		_carregar_arvore()
	atualizar()


## A festa acabou desde a última vez? As Fichas que sobraram viram Aço Negro.
func conferir_fim() -> void:
	if m.novato():  # o convite espera a primeira captura (volta em atualizar)
		return
	var aco := Festas.encerrar(m.jogador)
	if aco > 0:
		m._recompensa("aco_negro", "A festa acabou!", "Suas Fichas da Festa viraram %s de Aço Negro. Até o ano que vem!" % Rotina.milhar(aco), Color("#8fd8ff"))
	elif Festas.ativa() != "" and not bool(Festas.estado(m.jogador).get("avisada", false)):
		Festas.estado(m.jogador)["avisada"] = true
		m._recompensa("floco_estrela", "Festa do Inverno Estrelado!", "Fale com a Nívea, ao lado da árvore da praça.", Color("#8fd8ff"))


## A arte do sprite com a capa de neve por cima (null = este sprite não tem capa).
func textura(nome: String) -> Texture2D:
	if not nevando:
		return null
	if not _tex.has(nome):
		_tex[nome] = null
		var capa := PASTA + nome + ".png"
		var base := "res://arte/mapa/" + nome + ".png"
		if ResourceLoader.exists(capa) and ResourceLoader.exists(base):
			var a: Image = (load(base) as Texture2D).get_image()
			var b: Image = (load(capa) as Texture2D).get_image()
			for im in [a, b]:
				if im.is_compressed():
					im.decompress()
				im.convert(Image.FORMAT_RGBA8)
			if a.get_size() == b.get_size():
				a.blend_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i.ZERO)
				_tex[nome] = ImageTexture.create_from_image(a)
	return _tex[nome]


## Cor do minimapa com a neve.
func cor_mini(c: Vector2i, cor: Color) -> Color:
	return cor.lerp(Color("#f4faff"), _mini.get_pixelv(c).a * 0.85) if _mini else cor


func _carregar_arvore() -> void:
	if _arvore == null:
		_arvore = load(PASTA + "arvore_festa.png")
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/arvore_festa.json"))
		_pontos = d.pontos if d is Dictionary else []


# ================================================================ desenho

## O que entra na lista do mundo, ordenado pela base.
func lista() -> Array:
	var r: Array = []
	var a: Rect2i = m.mapa.festa_area
	if a.size.x > 0:
		r.append({"y": a.end.y * m.T - 3.0, "tipo": "festa", "k": "arvore"})
	for c in m.mapa.extras:
		if m.mapa.extras[c] != "arvore":
			r.append({"y": (c.y + 1) * m.T - 1.0, "tipo": "festa", "k": m.mapa.extras[c], "cel": c})
	return r


func desenhar(c: CanvasItem, o: Dictionary) -> void:
	match String(o.k):
		"arvore":
			var pe: Vector2 = _pe_da_arvore()
			var mago: Vector2 = m.pos_vis * m.T + Vector2(m.T, m.T) / 2.0
			var atras: bool = mago.y < pe.y - m.T * 1.5 and Rect2(pe.x - 90, pe.y - 330, 180, 330).has_point(mago)
			_transp = move_toward(_transp, 0.45 if atras else 1.0, 0.06)  # o mago atrás da árvore continua à vista
			desenhar_arvore(c, pe - m.camera, 1.0, Festas.estrelas(m.jogador), m._t, _transp)
		"guardia":
			m._desenhar_pessoa(c, "guardia_estrela", Vector2(o.cel), m._olhar_npc(o.cel, 0), 0, false, Vector2.ZERO, m._respiro(o.cel))
			if Festas.pendencias(m.jogador) > 0 or not bool(Festas.estado(m.jogador).get("chegou", false)):
				m._balao(c, Vector2(o.cel) * m.T - m.camera + Vector2(m.T / 2.0, -m.T * 0.55 + sin(m._t * 3) * 3), "!")
		"teo":
			m._desenhar_pessoa(c, "teo_neve", Vector2(o.cel), m._olhar_npc(o.cel, 0), 0, false, Vector2.ZERO, m._respiro(o.cel))
		"monte":
			# pelo cache do mundo: carregada aqui dentro, a imagem seria solta antes de chegar à tela (quadrado branco)
			var tex: Texture2D = m._textura("neve/monte")
			c.draw_texture_rect(tex, Rect2(Vector2(o.cel) * m.T - m.camera, Vector2(m.T, m.T)), false)


func _pe_da_arvore() -> Vector2:
	var a: Rect2i = m.mapa.festa_area
	return Vector2((a.position.x + a.size.x / 2.0) * m.T, a.end.y * m.T + 8.0)


## A árvore com as estrelas acesas; `pe` é o ponto do chão no meio dela. Também usada na tela da festa.
func desenhar_arvore(c: CanvasItem, pe: Vector2, esc: float, acesas: int, t: float, alfa := 1.0) -> void:
	_carregar_arvore()
	var tam := _arvore.get_size() * esc
	var canto := pe - Vector2(tam.x / 2.0, tam.y)
	c.draw_texture_rect(_arvore, Rect2(canto, tam), false, Color(1, 1, 1, alfa))
	var total := _pontos.size()
	for i in mini(acesas, total):
		var p := canto + Vector2(float(_pontos[i][0]), float(_pontos[i][1])) * esc
		var pisca := 0.75 + 0.25 * sin(t * (1.6 + (i % 5) * 0.35) + i * 1.9)
		if i == total - 1:
			continue
		var cor: Color = CORES[i % CORES.size()]
		c.draw_circle(p, 13.0 * esc, Color(cor, 0.16 * pisca))
		c.draw_circle(p, 8.5 * esc, Color(cor, 0.32 * pisca))
		c.draw_circle(p, 4.6 * esc, Color(cor, alfa))
		c.draw_circle(p + Vector2(-1.4, -1.6) * esc, 1.7 * esc, Color(1, 1, 1, 0.95 * alfa))
	# a estrela do topo vai ganhando cor; com todas acesas, brilha de verdade
	if total > 0 and acesas > 0:
		var topo := canto + Vector2(float(_pontos[-1][0]), float(_pontos[-1][1])) * esc
		var f := clampf(float(acesas) / total, 0.0, 1.0)
		if f >= 1.0:
			for i in 8:
				var a := t * 0.5 + TAU * i / 8.0
				c.draw_line(topo + Vector2.from_angle(a) * 24.0 * esc, topo + Vector2.from_angle(a) * (44.0 + 6.0 * sin(t * 3.0 + i)) * esc, Color(1, 0.9, 0.5, 0.55), 3.0 * esc)
		c.draw_circle(topo, 40.0 * esc, Color(1, 0.86, 0.4, 0.05 + 0.13 * f))
		c.draw_colored_polygon(_estrela(topo, 19.0 * esc), Color(Color("#ffd24a"), 0.25 + 0.75 * f))
		c.draw_colored_polygon(_estrela(topo + Vector2(-2, -2) * esc, 8.5 * esc), Color(1, 0.98, 0.82, 0.3 + 0.7 * f))


static func _estrela(p: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * 0.46))
	return pts


## Por cima de tudo: luz em volta da árvore, montes que brilham, flocos caindo e os fogos.
func efeitos(c: CanvasItem) -> void:
	if not nevando:
		return
	var t: float = m._t
	var tela: Vector2 = m.size
	if m.mapa.festa_area.size.x > 0:
		var pe: Vector2 = _pe_da_arvore() - m.camera
		if Rect2(-300, -500, tela.x + 600, tela.y + 1000).has_point(pe):
			var f := clampf(Festas.estrelas(m.jogador) / float(maxi(1, _pontos.size())), 0.0, 1.0)
			for i in 4:
				c.draw_circle(pe - Vector2(0, 130), 210.0 - i * 45.0, Color(1, 0.86, 0.5, (0.012 + 0.022 * f)))
			if t - _t_acendeu < 1.6:  # estrela nova: um anel de luz sobe pela árvore
				var k := (t - _t_acendeu) / 1.6
				c.draw_arc(pe - Vector2(0, 40 + 260 * k), 120.0 * (1.0 - k * 0.7), 0, TAU, 40, Color(1, 0.92, 0.6, 0.8 * (1.0 - k)), 4)
			if bool(Festas.especial().get("fogos", false)):
				_fogos(c, pe - Vector2(0, 380), t)
	for cel in m.mapa.extras:
		if m.mapa.extras[cel] == "monte":
			var p: Vector2 = Vector2(cel) * m.T - m.camera + Vector2(m.T / 2.0, m.T * 0.45)
			if p.x < -40 or p.y < -40 or p.x > tela.x + 40 or p.y > tela.y + 40 or _escondido(cel):
				continue
			var q := 0.5 + 0.5 * sin(t * 2.6 + cel.x)
			c.draw_circle(p, 26.0, Color(1, 0.9, 0.55, 0.07 + 0.07 * q))
			var b: Vector2 = p + Vector2(12 * sin(t * 1.4 + cel.y), -16 - 4 * q)
			c.draw_line(b - Vector2(5, 0), b + Vector2(5, 0), Color(1, 1, 1, q), 2)
			c.draw_line(b - Vector2(0, 5), b + Vector2(0, 5), Color(1, 1, 1, q), 2)
	# neve em 3 distâncias: longe (pequena e lenta) até perto (grande e rápida)
	for camada in 3:
		var n: int = [44, 30, 14][camada]
		var tam: float = [2.0, 3.0, 5.0][camada]
		var vel: float = [26.0, 44.0, 74.0][camada]
		var par: float = [0.35, 0.6, 1.0][camada]
		var area := tela + Vector2(60, 60)
		for i in n:
			var h := absi(hash(Vector2i(i, camada * 91 + 5)))
			var x: float = float(h % 1009) / 1009.0 * area.x + sin(t * 0.7 + i) * 18.0 + t * 9.0 * (camada + 1)
			var y: float = float((h >> 9) % 997) / 997.0 * area.y + t * (vel + h % 13)
			var p: Vector2 = Vector2(fposmod(x - m.camera.x * par, area.x), fposmod(y - m.camera.y * par, area.y)) - Vector2(30, 30)
			c.draw_rect(Rect2(p, Vector2(tam, tam)), Color(1, 1, 1, [0.5, 0.65, 0.75][camada]))


func _escondido(cel: Vector2i) -> bool:
	return not m.revelado.is_empty() and m.revelado[cel.y * m.mapa.largura + cel.x] == 0


func _fogos(c: CanvasItem, centro: Vector2, t: float) -> void:
	for i in 5:
		var ciclo := 2.6 + i * 0.37
		var k := fposmod(t + i * 1.13, ciclo) / ciclo
		var vez := int((t + i * 1.13) / ciclo)
		var h := absi(hash(Vector2i(vez, i)))
		var alvo := centro + Vector2(float(h % 520) - 260.0, float((h >> 8) % 170) - 85.0)
		var cor: Color = CORES[h % CORES.size()]
		if k < 0.3:
			var s := k / 0.3
			var p := alvo + Vector2(0, 320.0 * (1.0 - s))
			c.draw_line(p, p + Vector2(0, 22), Color(cor, 0.8), 3)
		else:
			var e := (k - 0.3) / 0.7
			var r := 96.0 * (1.0 - pow(1.0 - e, 3.0))
			for q in 16:
				var d := Vector2.from_angle(TAU * q / 16.0 + h % 7)
				var p2 := alvo + d * r * (1.0 if q % 2 else 0.62) + Vector2(0, 40.0 * e * e)
				c.draw_circle(p2, 4.0 * (1.0 - e) + 1.0, Color(cor if q % 2 else Color.WHITE, 1.0 - e))


# ================================================================ a cada quadro

func processar(dt: float) -> void:
	if not nevando:
		return
	_t_confere -= dt
	if _t_confere > 0.0:
		return
	_t_confere = 0.4
	var n := Festas.estrelas(m.jogador)
	if _acesas_antes >= 0 and n > _acesas_antes:
		_t_acendeu = m._t
	_acesas_antes = n
	var a: Rect2i = m.mapa.festa_area
	if a.size.x > 0:  # a música da festa toca perto da árvore; longe, volta a do reino
		var d := Vector2(m.pos).distance_to(Vector2(a.position) + Vector2(a.size) / 2.0)
		if not _tocando and d < RAIO_MUSICA:
			_tocando = true
			Som.base(Som.existente("festa_inverno"))
		elif _tocando and d > RAIO_MUSICA + 4.0:
			_tocando = false
			Som.base(m.musica_daqui())


## Confere as missões da festa (chamado junto com os Desafios do Dia).
func verificar() -> void:
	if Festas.ativa() == "":
		return
	var novas := Festas.verificar(m.jogador)
	for n in novas:
		if bool(n.completo):
			m._recompensa("tesouro_prata", "Missões da festa completas!", "+" + Festas.texto_itens(n.itens) + " e 1 estrela na árvore", Color("#8fd8ff"))
		else:
			m._recompensa("floco_estrela", "Missão da festa!", "%s  ·  +%s" % [n.texto, Festas.texto_itens(n.itens)], Color("#8fd8ff"))
	if not novas.is_empty():
		m._autosalvar()
		m._atualizar_hud()


# ================================================================ interações

func dica(k: String) -> String:
	match k:
		"arvore":
			return "[E] Abrir o presente do dia" if Festas.presente_disponivel(m.jogador) else "[E] Olhar a árvore da festa"
		"guardia":
			return "[E] Conversar com Nívea"
		"teo":
			return "[E] Conversar com Téo"
		"monte":
			return "[E] Cavar o monte de neve"
	return ""


func interagir(c: Vector2i) -> void:
	match String(m.mapa.extras.get(c, "")):
		"arvore":
			await _boas_vindas()
			abrir("festa")
		"guardia":
			if not await _boas_vindas():
				var falas := ["Cada estrela acesa é um dia que você passou com a gente. Quero ver a do topo brilhar!",
					"Os montes de neve mudam de lugar toda noite. Cave antes que derretam!",
					"Com esta neve, as criaturas do gelo descem para todos os reinos. Procure na grama alta.",
					"Suas Fichas só valem até o dia 6. O que sobrar eu troco por Aço Negro, combinado?"]
				await m._dialogo(["{sorrindo}Nívea: \"%s\"" % falas[m.rng.randi_range(0, falas.size() - 1)]])
			abrir("loja")
		"teo":
			await _conversar_teo()
		"monte":
			_cavar(c)


## Primeira conversa: a Nívea se apresenta e entrega as Fichas de boas-vindas. Devolve se falou.
func _boas_vindas() -> bool:
	if bool(Festas.estado(m.jogador).get("chegou", false)):
		return false
	await m._dialogo(["{sorrindo}Nívea: \"Que bom que você veio! Sou a Nívea, guardiã da Estrela do Inverno.\"",
		"{sorrindo}Nívea: \"Todo ano, por 23 dias, a neve cobre os reinos e a árvore de cada praça espera por luz.\"",
		"{sorrindo}Nívea: \"Abra o presente do dia e faça as missões: cada uma acende uma estrela. Acenda as 40 e o topo desperta!\"",
		"{sorrindo}Nívea: \"Tome estas Fichas da Festa para começar. Troque comigo por prêmios que só existem aqui.\""])
	var n := Festas.boas_vindas(m.jogador)
	if n > 0:
		m._recompensa("ficha_festa", "Boas-vindas!", "+%d Fichas da Festa" % n, Color("#ffd24a"))
	m._autosalvar()
	m._atualizar_hud()
	return true


func _conversar_teo() -> void:
	var pagas := Festas.guerras_pagas(m.jogador)
	var g: Dictionary = Festas.info().guerra
	var linha := "Ainda valem Fichas: %d partida%s hoje." % [pagas, "" if pagas == 1 else "s"] if pagas > 0 else "As Fichas de hoje acabaram, mas dá para jogar por diversão e pelo recorde."
	await m._dialogo(["{sorrindo}Téo: \"Guerra de Neve! Você tem %d segundos para acertar tudo o que aparecer.\"" % int(g.segundos),
		"{sorrindo}Téo: \"Gorro azul vale 10, gorro verde 20, estrela cadente 40. Só não acerta a lanterna! %s\"" % linha])
	abrir_guerra()


func abrir_guerra() -> void:
	if m.bloqueado:
		return
	var t := TelaGuerraNeve.new()
	t.jogador = m.jogador
	t.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	m._abrir_modal(t)


func _cavar(c: Vector2i) -> void:
	var r := Festas.cavar(m.jogador, m.mapa.id, c, m.rng)
	m.mapa.extras.erase(c)
	if r.is_empty():
		return
	Som.efeito("batida_mina", -5.0, 0.7)
	if r.has("criatura"):
		m._toast("O monte se mexeu… tem alguém aí dentro!", Tema.OURO)
		await m._encontro(String(r.criatura))
	else:
		var itens: Array = r.itens
		var melhor: Array = itens[-1]
		m._recompensa(Rotina.icone_item(String(melhor[0])), "Achou na neve!", "+" + Festas.texto_itens(itens), Color("#8fd8ff"))
	m._autosalvar()
	m._atualizar_hud()


## Depois de uma batalha ou captura no mato: as Fichas ganhas.
func depois_da_batalha(especie_id: String, ganhou: bool) -> void:
	var n := Festas.fichas_da_batalha(m.jogador, especie_id, ganhou, m.rng)
	if n > 0:
		m._recompensa("ficha_festa", "Fichas da Festa!", "+%d Fichas" % n, Color("#ffd24a"))
