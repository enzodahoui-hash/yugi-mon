class_name TelaChoque
extends Control
## Choque de Magos na tela (regras em core/duelo_choque.gd, o rival em core/mago_choque.gd).
## Preparo (quem luta, o que ganha de quê, as manias já conhecidas) → escolha em segredo com 5 segundos → os dois selos
## viram juntos → o golpe → no fim, o placar. Teclas: 1, 2, 3 escolhem; 4 e 5 trocam; Z, X, C separam a carta; D pede dobro.

signal terminou(d: DueloChoque)  # depois do duelo, com a tela ainda aberta: quem abriu paga e chama resultado()
signal fechou(pedido: String)    # "", "revanche" ou "saiu" (saiu antes de lutar)
signal _escolha_feita
signal _resposta(sim: bool)
signal _entrou(i: int)

const MEU := Vector2(420, 540)    # onde ficam os pés
const DELA := Vector2(862, 446)
const LADO_MEU := 350.0
const LADO_DELA := 280.0
const Y_PAINEL := 560.0
const TECLAS := {KEY_1: "atacar", KEY_2: "carregar", KEY_3: "contra"}

var jogador: Jogador
var time: Array = []       # Mistico: o time inteiro; você escolhe três
var rivais: Array = []     # Mistico
var rival_id := "treinadora_vela"
var info := {}             # ficha do rival já ajustada (DueloChoque.no_circuito); vazia = a ficha dele
var sprite := ""           # boneco do rival, se a ficha não tiver
var legenda := ""          # onde é o duelo e o limite de PM
var musica := "batalha_mago"
var cor := Color("#c9a0ff")
var pode_treinar := false  # só na Arena: treino sem relógio e sem prêmio
var pode_revanche := true
var reino := "inicial"
var semente := -1
var pausada := false       # prints e testes: o relógio não anda
var escolhidos: Array = [] # posições em `time`, na ordem de entrada
var valendo := true
var ritmo := 1.0           # testes: > 1 acelera as animações

var d: DueloChoque
var vela: MagoChoque
var _info: Dictionary
var _arena: ArenaGinasio
var _veu_folego: ColorRect
var _arte: Array = [null, null]
var _mago: Array = [null, null]
var _mago_y: Array = [0.0, 0.0]
var _fx: Control
var _hud: Control
var _painel: Control
var _preparo: Control
var _escolhendo := false
var _relogio := 0.0
var _carta := -1
var _vis: Array = [1.0, 1.0]
var _foto := {}           # a mesa como a tela já mostrou (DueloChoque.foto): as regras andam na frente da animação
var _tremor := 0.0
var _t := 0.0
var _toques := 0.0
var _segurando := false
var _disputa := {}
var _icones := {}
var _tipos := {}
var _tex_cartas := {}
var _som_folego: Node
var _saindo := false


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_info = info if not info.is_empty() else DueloChoque.mago(rival_id)
	for n in ["atacar", "carregar", "contra", "supremo", "trocar", "verso"]:
		_icones[n] = load("res://arte/ui/choque/%s.png" % n)
	for el in Dados.elementos:
		var ic := "res://arte/itens/tipo_%s.png" % el
		if ResourceLoader.exists(ic):
			_tipos[el] = load(ic)
	Som.entrar(self, musica)
	_arena = ArenaGinasio.criar(self, reino, cor)
	_veu_folego = ColorRect.new()
	_veu_folego.color = Color(0.05, 0.0, 0.12, 0.62)
	_veu_folego.size = size
	_veu_folego.modulate.a = 0.0
	_veu_folego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veu_folego)
	if escolhidos.is_empty():
		escolhidos = range(mini(time.size(), int(DueloChoque.dados().regras.criaturas)))
	_montar_preparo()


# ================================================================ preparo

func _montar_preparo() -> void:
	if is_instance_valid(_preparo):
		_preparo.queue_free()
	_preparo = Control.new()
	_preparo.size = size
	add_child(_preparo)
	var p := PecasGinasio.painel(_preparo, Rect2(70, 34, 1140, 652), Color("#1a1130", 0.97), Color("#c9a0ff"), 3, 20)
	PecasGinasio.texto(p, "Choque de Magos", 38, Tema.OURO, Rect2(0, 14, 1140, 50), 1, true)
	PecasGinasio.texto(p, "Os dois escolhem em segredo. As escolhas aparecem juntas.", 18, Color.WHITE, Rect2(0, 64, 1140, 28), 1)
	var x := 40.0
	for a in ["atacar", "carregar", "contra"]:  # quem ganha de quem, em três frases
		var info: Dictionary = DueloChoque.dados().acoes[a]
		var cx := PecasGinasio.painel(p, Rect2(x, 104, 340, 104), Color("#120b22"), Color("#57447c"), 2, 14)
		_figura(cx, _icones[a], Rect2(12, 12, 80, 80))
		PecasGinasio.texto(cx, String(info.nome), 20, Color.WHITE, Rect2(104, 12, 226, 28), 0, true)
		PecasGinasio.texto(cx, "Ganha de %s" % DueloChoque.dados().acoes[info.ganha].nome, 16, Color("#9dffb0"), Rect2(104, 42, 226, 24))
		PecasGinasio.texto(cx, String(info.texto), 14, Tema.TEXTO_SUAVE, Rect2(104, 66, 230, 24))
		x += 360.0
	PecasGinasio.texto(p, "Dois ataques juntos viram Choque: toque rápido para empurrar. No meio do duelo dá para pedir o dobro dos pontos.", 16, Tema.TEXTO, Rect2(40, 218, 1060, 26), 1)
	PecasGinasio.texto(p, "Escolha três, na ordem de entrada" if time.size() > 3 else "Seu time, na ordem de entrada", 18, Tema.OURO, Rect2(40, 256, 640, 28), 0, true)
	var n := mini(time.size(), 6)
	for i in n:
		_carta_time(p, i, Rect2(40 + i * 118, 290, 110, 178))
	# o rival e o que você já sabe dele
	var r := PecasGinasio.painel(p, Rect2(772, 256, 328, 268), Color("#120b22"), Color("#c0453a"), 2, 14)
	PecasGinasio.texto(r, String(_info.nome), 20, Color("#ffb7a8"), Rect2(14, 8, 200, 28), 0, true)
	if _info.has("estilo"):  # as manias saem do estilo: quem já enfrentou um igual sabe o que esperar
		PecasGinasio.texto(r, String(Rivais.dados().estilos[_info.estilo].nome), 15, Tema.TEXTO_SUAVE, Rect2(194, 12, 120, 24), 2)
	for i in mini(rivais.size(), 3):
		PecasGinasio.criatura(r, rivais[i], Rect2(14 + i * 102, 38, 88, 88))
	var ms: Array = _info.get("manias", [])
	var ve := DueloChoque.manias_vistas(jogador, rival_id) if jogador else 0
	PecasGinasio.texto(r, "Manias que você já percebeu: %d de %d" % [ve, ms.size()], 15, Tema.OURO, Rect2(14, 130, 304, 24))
	for i in ms.size():
		var l := PecasGinasio.texto(r, String(ms[i].texto) if i < ve else "???", 14, Color.WHITE if i < ve else Tema.TEXTO_SUAVE, Rect2(14, 156 + i * 27, 304, 26))
		l.clip_text = false
	if jogador:
		var f := DueloChoque.ficha(jogador)
		PecasGinasio.texto(p, "Seus pontos: %d   Recorde: %d   Vitórias: %d   Derrotas: %d" % [f.pontos, f.recorde, f.vitorias, f.derrotas], 16, Tema.TEXTO_SUAVE, Rect2(40, 486, 700, 26))
	if legenda != "":
		PecasGinasio.texto(p, legenda, 16, Color("#9fe0ff"), Rect2(40, 512, 700, 26))
	PecasGinasio.botao(p, "Voltar", Rect2(40, 568, 170, 56), func(): fechou.emit("saiu"), false, 18)
	var va := PecasGinasio.botao(p, "Valendo pontos" if pode_treinar else "Começar o duelo", Rect2(800, 568, 300, 56), func(): comecar(true), true, 20)
	PecasGinasio.texto(p, "Treino não dá prêmio nem pontos. Valendo, são 5 segundos por escolha." if pode_treinar else "São 5 segundos por escolha.", 14, Tema.TEXTO_SUAVE, Rect2(520, 536, 580, 24), 2)
	var falta := escolhidos.size() < mini(time.size(), int(DueloChoque.dados().regras.criaturas))
	if pode_treinar:
		PecasGinasio.botao(p, "Treinar sem relógio", Rect2(520, 568, 260, 56), func(): comecar(false), false, 18).disabled = falta
	va.disabled = falta


func _carta_time(p: Control, i: int, r: Rect2) -> void:
	var m: Mistico = time[i]
	var pos := escolhidos.find(i)
	var b := Button.new()
	b.name = "time_%d" % i
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, Tema.caixa(Color("#33235a") if s == "hover" else Color("#241742"), 12, Tema.OURO if pos >= 0 else Color("#57447c"), 3 if pos >= 0 else 2, 0))
	b.pressed.connect(func(): marcar(i))
	p.add_child(b)
	PecasGinasio.criatura(b, m, Rect2(10, 8, 90, 90))
	var nome := PecasGinasio.texto(b, m.nome_exibido(), 14, Color.WHITE, Rect2(4, 100, 102, 22), 1)
	nome.clip_text = true
	PecasGinasio.texto(b, "PM %d" % m.pm(), 16, Tema.OURO, Rect2(4, 122, 102, 24), 1)
	for k in m.elementos.size():
		if _tipos.has(m.elementos[k]):
			_figura(b, _tipos[m.elementos[k]], Rect2(55 - m.elementos.size() * 13 + k * 26, 148, 24, 24))
	if pos >= 0:
		var s := PecasGinasio.painel(b, Rect2(4, 4, 28, 28), Tema.OURO, Color("#2a1840"), 2, 14)
		PecasGinasio.texto(s, str(pos + 1), 17, Color("#2a1840"), Rect2(0, 1, 28, 26), 1)


func marcar(i: int) -> void:
	if i in escolhidos:
		escolhidos.erase(i)
	elif escolhidos.size() < int(DueloChoque.dados().regras.criaturas):
		escolhidos.append(i)
	else:
		Som.efeito("ui_erro", -8.0)
		return
	Som.efeito("ui_clique")
	_montar_preparo()


func _figura(pai: Control, tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	return t


# ================================================================ a luta

func comecar(vale: bool) -> void:
	if d or escolhidos.is_empty():
		return
	valendo = vale
	_preparo.queue_free()
	var meus := escolhidos.map(func(i): return time[i])
	var deck: Array = (jogador.deck if jogador else []).duplicate()
	d = DueloChoque.new(meus, rivais, deck, _info.deck, semente)
	vela = MagoChoque.new(d, 1, _info, semente)
	_foto = d.foto()
	var chao := Control.new()
	chao.size = size
	chao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chao.draw.connect(func(): _desenhar_chao(chao))
	add_child(chao)
	_por_magos()
	_arte[1] = _nova_arte(DELA, LADO_DELA, false)
	_arte[0] = _nova_arte(MEU, LADO_MEU, true)
	_fx = Control.new()
	_fx.size = size
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	_hud = Control.new()
	_hud.size = size
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_desenhar_hud)
	add_child(_hud)
	move_child(_fx, -1)
	_painel = Control.new()
	_painel.size = size
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_painel)
	for q in 2:
		_por(q)
		AnimAcao.entrada(_arte[q], 0.15 * q)
	Som.voz_de(_lado(0).eu().m)
	_aviso("Choque de Magos!", Tema.OURO, 54)
	_rodar()


func _lado(q: int) -> DueloChoque.Lado:
	return d.lados[q]


## Quem está em campo do lado `q` no momento mostrado, e com quanta vida.
func _em_campo(q: int) -> DueloChoque.Lutador:
	return _lado(q).time[int(_foto.lados[q].atual)]


func _hp(q: int) -> float:
	return float(_foto.lados[q].hp[int(_foto.lados[q].atual)])


## Você de costas, bem perto; o rival do outro lado da arena.
func _por_magos() -> void:
	var eu: Texture2D = null
	if jogador:
		eu = Pele.textura("res://arte/personagens/%s_costas.png" % Jogador.id_arte(jogador.genero, jogador.fase_vida()), jogador.tom_pele)
	if eu:
		_mago[0] = _figura(self, eu, Rect2(60, 212, 220, 430))
	var ele := Retratos.corpo(Retratos.id_de(String(_info.nome)))
	if ele:
		_mago[1] = _figura(self, ele, Rect2(1040, 170, 160, 290))
	else:
		ele = Retratos.do_boneco(String(_info.sprite) if String(_info.sprite) != "" else sprite, false)
		if ele:
			var k := maxf(1.0, floorf(230.0 / ele.get_height()))
			var tam := Vector2(ele.get_size()) * k
			_mago[1] = _figura(self, ele, Rect2(Vector2(1120.0 - tam.x / 2.0, 440.0 - tam.y), tam))
			_mago[1].texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for q in 2:
		if _mago[q]:
			_mago_y[q] = _mago[q].position.y


func _nova_arte(pe: Vector2, lado: float, espelha: bool) -> ArteCriatura:
	var a := ArteCriatura.new()
	a.size = Vector2(lado, lado)
	a.position = pe - Vector2(lado / 2.0, lado)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if espelha:
		a.pivot_offset = Vector2(lado / 2.0, lado)
		a.scale = Vector2(-1, 1)
	add_child(a)
	return a


func _por(q: int) -> void:
	var a: ArteCriatura = _arte[q]
	a.de_mistico(_em_campo(q).m)
	AnimAcao.zerar(a)
	a.modulate.a = 1.0
	_vis[q] = _frac(q)


func _frac(q: int) -> float:
	return _hp(q) / _em_campo(q).hp_max


func _centro(q: int) -> Vector2:
	return _arte[q].position + _arte[q].size * Vector2(0.5, 0.55)


func _espera(s: float) -> void:
	await get_tree().create_timer(maxf(0.01, s / ritmo)).timeout


## O laço do duelo: escolhe, revela, mostra, até acabar.
func _rodar() -> void:
	await _espera(1.1)
	while is_inside_tree() and d.estado != DueloChoque.Estado.FIM:
		match d.estado:
			DueloChoque.Estado.ESCOLHA:
				if vela.quer_dobro():
					d.pedir(1)
					continue
				await _fase_escolha()
			DueloChoque.Estado.PEDIDO:
				await _fase_pedido()
			DueloChoque.Estado.CHOQUE:
				await _fase_choque()
			DueloChoque.Estado.TROCA:
				await _fase_troca()
		if not is_inside_tree():
			return
		await _mostrar_eventos()
	if not is_inside_tree():
		return
	await _mostrar_eventos()
	await _espera(1.0)
	if is_inside_tree():
		terminou.emit(d)


func _fase_escolha() -> void:
	_carta = -1
	_relogio = float(d.c.segundos)
	_escolhendo = true
	_montar_painel()
	await _escolha_feita
	_escolhendo = false
	_limpar_painel()


## A sua escolha da rodada. O rival escolhe logo depois, sem ver a sua.
func escolher(acao: String, alvo := -1) -> bool:
	if not _escolhendo or not d.jogar(0, acao, alvo, _carta):
		if _escolhendo:
			Som.efeito("ui_erro", -8.0)
		return false
	Som.efeito("selo_gravar", -4.0)
	vela.jogar()
	_escolha_feita.emit()
	return true


func pedir_dobro() -> void:
	if _escolhendo and d.pedir(0):
		_escolha_feita.emit()


func _fase_pedido() -> void:
	if d.pendente == 0:
		await _mostrar_eventos()
		await _espera(0.7)
		d.responder(1, vela.aceita_dobro())
		return
	await _mostrar_eventos()
	var cx := PecasGinasio.painel(_painel, Rect2(390, 214, 500, 226), Color("#1a1130", 0.97), Tema.OURO, 4, 18)
	PecasGinasio.texto(cx, "%s pede o dobro!" % _info.nome, 28, Tema.OURO, Rect2(0, 16, 500, 44), 1, true)
	PecasGinasio.texto(cx, "Aceitar: o duelo passa a valer %d.\nCorrer: você perde agora, por %d." % [d.valor * 2, d.valor], 18, Color.WHITE, Rect2(20, 70, 460, 60), 1)
	PecasGinasio.botao(cx, "Correr", Rect2(30, 150, 200, 56), func(): responder(false), false, 20)
	PecasGinasio.botao(cx, "Aceitar", Rect2(270, 150, 200, 56), func(): responder(true), true, 20)
	var sim: bool = await _resposta
	d.responder(0, sim)
	_limpar_painel()


func responder(sim: bool) -> void:
	if d and d.estado == DueloChoque.Estado.PEDIDO and d.pendente == 1:
		_resposta.emit(sim)


func _fase_troca() -> void:
	if d.falta_entrar(1):
		d.entrar(1, vela.melhor_reserva())
	if d.falta_entrar(0):
		await _mostrar_eventos()
		var rs := d.reservas(0)
		var w := 210.0
		var x0 := 640.0 - (rs.size() * w + (rs.size() - 1) * 20.0) / 2.0
		var veu := ColorRect.new()
		veu.color = Color(0.03, 0.01, 0.08, 0.6)
		veu.size = size
		_painel.add_child(veu)
		PecasGinasio.texto(_painel, "Quem entra agora?", 36, Tema.OURO, Rect2(0, 170, 1280, 50), 1, true)
		for k in rs.size():
			_botao_reserva(int(rs[k]), Rect2(x0 + k * (w + 20.0), 232, w, 220), func(): entrar(int(rs[k])))
		var i: int = await _entrou
		d.entrar(0, i)
		_limpar_painel()


func entrar(i: int) -> void:
	if d and d.falta_entrar(0) and i in d.reservas(0):
		_entrou.emit(i)


func _limpar_painel() -> void:
	for n in _painel.get_children():
		n.queue_free()


# ================================================================ o painel de escolha

func _montar_painel() -> void:
	_limpar_painel()
	var fundo := PecasGinasio.painel(_painel, Rect2(0, Y_PAINEL, 1280, 160), Color("#150e26", 0.94), Color("#57447c"), 2, 0)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	_montar_cartas()
	var pode := d.acoes(0)
	var x := 396.0
	for a in ["atacar", "supremo" if "supremo" in pode else "carregar", "contra"]:
		_botao_acao(a, Rect2(x, 566, 156, 150), a in pode)
		x += 166.0
	var rs := d.reservas(0)
	for k in rs.size():
		var i: int = rs[k]
		_botao_reserva(i, Rect2(912 + k * 126, 572, 118, 140), func(): escolher("trocar", i))
	if rs.is_empty():
		PecasGinasio.texto(_painel, "Sem reservas", 16, Tema.TEXTO_SUAVE, Rect2(912, 626, 244, 26), 1)
	var b := PecasGinasio.botao(_painel, "Pedir\ndobro", Rect2(1168, 572, 98, 84), pedir_dobro, d.pode_pedir(0), 17)
	b.disabled = not d.pode_pedir(0) or not valendo
	b.tooltip_text = "O duelo passa a valer o dobro. O rival aceita ou corre." if valendo else "No treino não há pontos para dobrar"
	PecasGinasio.botao(_painel, "Sair", Rect2(1168, 666, 98, 44), pedir_saida, false, 15)


func _montar_cartas() -> void:
	var l := _lado(0)
	for i in l.mao.size():
		var id := String(l.mao[i])
		var pode := d.pode_carta(0, i)
		var sobe := 14.0 if i == _carta else 0.0
		var b := Button.new()
		b.name = "carta_%d" % i
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(16 + i * 124, 574 - sobe)
		b.size = Vector2(116, 140)
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(s, Tema.caixa(Color("#3a2766") if s == "hover" else Color("#241742"), 12, Tema.OURO if i == _carta else Color("#6b55a0"), 3 if i == _carta else 2, 0))
		b.disabled = not pode
		b.pressed.connect(func(): separar_carta(i))
		_painel.add_child(b)
		var arq := "res://arte/cartas/%s.png" % String(Dados.cartas[id].get("arte", id))
		if not _tex_cartas.has(id):
			_tex_cartas[id] = load(arq) if ResourceLoader.exists(arq) else _icones.verso
		var f := _figura(b, _tex_cartas[id], Rect2(6, 6, 104, 62))
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		f.clip_contents = true
		var t := PecasGinasio.texto(b, String(Dados.cartas[id].nome), 14, Color.WHITE, Rect2(4, 70, 108, 40), 1)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		PecasGinasio.texto(b, "%d mana" % int(Dados.cartas[id].custo), 15, Color("#8fd0ff") if pode else Color("#ff9a8a"), Rect2(4, 112, 108, 22), 1)
		if not pode:
			b.modulate = Color(0.62, 0.62, 0.68)
	if _carta >= 0:
		var faixa := PecasGinasio.painel(_painel, Rect2(16, 516, 500, 36), Color("#150e26", 0.94), Tema.OURO, 2, 10)
		PecasGinasio.texto(faixa, DueloChoque.texto_carta(String(l.mao[_carta])), 16, Color.WHITE, Rect2(10, 5, 484, 26))


## Separa (ou devolve) a carta que vai junto com a escolha.
func separar_carta(i: int) -> void:
	if not _escolhendo or not d.pode_carta(0, i):
		return
	_carta = -1 if _carta == i else i
	Som.efeito("carta", -4.0)
	_montar_painel()


func _botao_acao(a: String, r: Rect2, pode: bool) -> void:
	var b := Button.new()
	b.name = "acao_" + a
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	var cor: Color = {"atacar": Color("#ff7a54"), "carregar": Color("#ffd35c"), "contra": Color("#78cdff"), "supremo": Color("#f096ff")}[a]
	for s in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(s, Tema.caixa(Color(cor.darkened(0.55), 0.95) if s == "hover" else Color("#241742"), 16, cor, 4 if s == "hover" or a == "supremo" else 2, 0))
	b.disabled = not pode
	b.pressed.connect(func(): escolher(a))
	_painel.add_child(b)
	var ic := _figura(b, _icones[a], Rect2(33, 4, 90, 90))
	PecasGinasio.texto(b, String(DueloChoque.dados().acoes[a].nome), 16, Color.WHITE, Rect2(2, 94, 152, 24), 1, true)
	var sub := ""
	var cs := Tema.TEXTO_SUAVE
	match a:
		"atacar", "supremo":
			var k := d.rende(0, a == "supremo")
			sub = "Rende em dobro" if k > 1.0 else ("Rende pouco" if k < 1.0 else "Golpe normal")
			cs = Color("#9dffb0") if k > 1.0 else (Color("#ffb0a0") if k < 1.0 else Tema.TEXTO_SUAVE)
		"carregar":
			sub = "Congelado" if not pode else "Carga %d de %d" % [_lado(0).carga, int(d.c.carga_max)]
		"contra":
			sub = "Ganha de Atacar"
	PecasGinasio.texto(b, sub, 14, cs, Rect2(2, 119, 152, 22), 1)
	if not pode:
		b.modulate = Color(0.55, 0.55, 0.62)
	elif a == "supremo" and Config.animacoes_completas():
		ic.pivot_offset = Vector2(45, 45)
		var tw := ic.create_tween().set_loops()
		tw.tween_property(ic, "scale", Vector2(1.1, 1.1), 0.35)
		tw.tween_property(ic, "scale", Vector2.ONE, 0.35)


func _botao_reserva(i: int, r: Rect2, acao: Callable) -> void:
	var l: DueloChoque.Lutador = _lado(0).time[i]
	var b := Button.new()
	b.name = "reserva_%d" % i
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, Tema.caixa(Color("#1f4a3e") if s == "hover" else Color("#241742", 0.97), 14, Color("#7ff0b8") if s == "hover" else Color("#3f8a70"), 2, 0))
	b.pressed.connect(acao)
	_painel.add_child(b)
	var lado := r.size.y - 66.0
	PecasGinasio.criatura(b, l.m, Rect2((r.size.x - lado) / 2.0, 4, lado, lado))
	var n := PecasGinasio.texto(b, l.m.nome_exibido(), 14, Color.WHITE, Rect2(4, r.size.y - 62, r.size.x - 8, 22), 1)
	n.clip_text = true
	PecasGinasio.barra(b, Rect2(12, r.size.y - 38, r.size.x - 24, 8), l.hp / l.hp_max, Color("#4fd06a"))
	var ele := _lado(1).eu().m
	var da := Dados.multiplicador(String(l.rapido.elemento), ele.elementos)
	var leva := Dados.multiplicador(String(_lado(1).eu().rapido.elemento), l.m.elementos)
	var nota := "Leva vantagem" if da > leva else ("Em desvantagem" if da < leva else "Trocar")
	PecasGinasio.texto(b, nota, 14, Color("#9dffb0") if da > leva else (Color("#ffb0a0") if da < leva else Tema.TEXTO_SUAVE), Rect2(0, r.size.y - 27, r.size.x, 22), 1)


## O primeiro clique avisa; o segundo entrega o duelo.
func pedir_saida() -> void:
	if not _escolhendo:
		return
	if _saindo:
		d.desistir(0)
		_escolha_feita.emit()
		return
	_saindo = true
	_aviso("Sair de novo entrega o duelo", Color("#ffb0a8"), 28)
	get_tree().create_timer(3.0).timeout.connect(func(): _saindo = false)


# ================================================================ entrada

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_segurando = ev.pressed
		if ev.pressed:
			tocar()


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or ev.echo or not is_visible_in_tree():
		return
	var k: Key = ev.physical_keycode
	if k == KEY_SPACE:
		_segurando = ev.pressed
		if ev.pressed:
			tocar()
	elif not ev.pressed:
		return
	elif k == KEY_ESCAPE:
		if d == null:
			fechou.emit("saiu")
		else:
			pedir_saida()
	elif _escolhendo and TECLAS.has(k):
		var a: String = TECLAS[k]
		escolher("supremo" if a == "carregar" and "supremo" in d.acoes(0) else a)
	elif _escolhendo and k in [KEY_4, KEY_5]:
		var rs := d.reservas(0)
		if k - KEY_4 < rs.size():
			escolher("trocar", int(rs[k - KEY_4]))
	elif _escolhendo and k in [KEY_Z, KEY_X, KEY_C]:
		separar_carta([KEY_Z, KEY_X, KEY_C].find(k))
	elif _escolhendo and k == KEY_D and valendo:
		pedir_dobro()
	else:
		return
	get_viewport().set_input_as_handled()


## Um toque na disputa de força.
func tocar() -> void:
	if not _disputa.is_empty():
		_toques += 1.0
		_tremor = maxf(_tremor, 3.0)
		Som.efeito("batida_mina", -14.0, 1.2 + _toques * 0.03)


func _process(dt: float) -> void:
	_t += dt
	if d == null or _hud == null:
		return
	if _escolhendo and valendo and not pausada:
		var antes := ceili(_relogio)
		_relogio -= dt
		if ceili(_relogio) != antes and _relogio < 3.0 and _relogio > 0.0:
			Som.efeito("batimento", -6.0, 1.1)
		if _relogio <= 0.0:  # quem não escolhe ataca
			escolher("atacar")
	if not _disputa.is_empty() and _segurando:
		_toques += dt * 4.0  # segurar também empurra, mais devagar do que tocar
	for q in 2:
		_vis[q] = move_toward(_vis[q], _frac(q), dt * 0.9)
		_arte[q].brilho = 0.8 if int(_foto.lados[q].carga) >= int(d.c.carga_max) else (0.35 if int(_foto.lados[q].carga) > 0 else 0.0)
		if _mago[q] and Config.animacoes_completas():
			_mago[q].position.y = _mago_y[q] + roundf(sin(_t * 2.0 + q * 1.7) * 2.0)
	_tremor = maxf(0.0, _tremor - dt * 30.0)
	position = Vector2(randf_range(-_tremor, _tremor), randf_range(-_tremor, _tremor)) if _tremor > 0.0 and Config.animacoes_completas() else Vector2.ZERO
	_hud.queue_redraw()


# ================================================================ os eventos viram cena

func _mostrar_eventos() -> void:
	while not d.eventos.is_empty() and is_inside_tree():
		var ev: Dictionary = d.eventos.pop_front()
		if not String(ev.tipo) in ["revela", "dano"]:  # estes dois mudam a mesa no meio da cena
			_foto = ev.foto
		match String(ev.tipo):
			"revela":
				await _revelar(ev)
				_foto = ev.foto
			"entra":
				_por(ev.de)
				AnimAcao.entrada(_arte[ev.de])
				Som.voz_de(_em_campo(ev.de).m)
				await _espera(0.45)
			"carta":
				await _mostrar_carta(ev)
			"dano":
				await _mostrar_dano(ev)
			"queima":
				_numero(_centro(ev.em), "−%d" % ev.dano, Color("#ff9a5a"), 26)
				EfeitosBatalha.clarao(_fx, _centro(ev.em), Color("#ff9a5a"), 80.0, 0.3)
				await _espera(0.35)
			"cura":
				_numero(_centro(ev.em), "+%d" % ev.cura, Color("#7dff9a"), 28)
				EfeitosBatalha.aura(_fx, _pe(ev.em), _centro(ev.em), "floresta", 0.5)
				Som.efeito("cura", -6.0)
				await _espera(0.35)
			"carga":
				EfeitosBatalha.aura(_fx, _pe(ev.de), _centro(ev.de), "eletrico", 0.7)
				EfeitosBatalha.anel(_fx, _centro(ev.de), Color("#ffd35c"), 150.0, 0.5)
				_numero(_centro(ev.de) + Vector2(0, -50), "Golpe supremo pronto!" if ev.carga >= int(d.c.carga_max) else "Carga %d" % ev.carga, Color("#ffd35c"), 26)
				Som.efeito("buff")
				await _espera(0.6)
			"quebrou":
				_numero(_centro(ev.de) + Vector2(0, -70), "Carga quebrada!", Color("#ff8a7a"), 30)
				Som.efeito("captura_falha", -4.0)
			"estudam":
				_aviso("Os dois se estudam...", Color("#bfe6ff"), 34)
				await _espera(0.7)
			"choque":
				pass
			"caiu":
				Som.efeito("desmaio")
				_arena.vibrar(1.6)
				_tremor = 8.0
				_numero(_centro(ev.de) + Vector2(0, -60), "Caiu!", Color("#ff8a7a") if ev.de == 0 else Color("#9dff9a"), 38)
				AnimAcao.desmaiar(_arte[ev.de])
				await _espera(0.7)
				_arte[ev.de].create_tween().tween_property(_arte[ev.de], "modulate:a", 0.0, 0.3 / ritmo)
				await _espera(0.3)
			"folego":
				await _folego(ev.de)
			"pedido":
				Som.efeito("suspense", -4.0)
				if ev.de == 0:
					_aviso("Você pede o dobro!", Tema.OURO, 42)
				else:
					_falar("pede")
				await _espera(0.9 if ev.de == 0 else 0.3)
			"resposta":
				if ev.de == 1:
					_falar("aceita" if ev.aceita else "corre")
				if ev.aceita:
					Som.efeito("moeda")
					_arena.vibrar(2.0)
					_aviso("Agora vale %d!" % d.valor, Tema.OURO, 54)
				await _espera(1.1)
			"fim":
				var v: int = ev.vencedor
				if d.correu < 0:
					AnimAcao.vitoria(_arte[v])
				_arena.vibrar(4.0)
				_falar("perdeu" if v == 0 else "venceu")
				Som.jingle("vitoria" if v == 0 else "derrota")


	if is_inside_tree() and d.eventos.is_empty():
		_foto = d.foto()


func _pe(q: int) -> Vector2:
	return MEU if q == 0 else DELA


## Os dois selos chegam virados, param frente a frente e viram juntos; o que perdeu racha.
func _revelar(ev: Dictionary) -> void:
	var ses: Array = []
	for q in 2:
		var s := _figura(_fx, _icones.verso, Rect2(-75, -75, 150, 150))
		s.pivot_offset = Vector2(75, 75)
		s.position = Vector2(110 if q == 0 else 1020, 330 if q == 0 else 250)
		s.scale = Vector2(0.4, 0.4)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position", Vector2(470 if q == 0 else 660, 104), 0.32 / ritmo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector2.ONE, 0.32 / ritmo)
		ses.append(s)
	Som.efeito("arremesso", -4.0)
	await _espera(0.62)  # o instante em que ninguém sabe
	if not is_inside_tree():
		return
	for q in 2:
		var s: TextureRect = ses[q]
		var tw := s.create_tween()
		tw.tween_property(s, "scale:x", 0.0, 0.09 / ritmo)
		tw.tween_callback(func(): s.texture = _icones[ev.acoes[q]])
		tw.tween_property(s, "scale:x", 1.0, 0.12 / ritmo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.efeito("carta")
	await _espera(0.28)
	var ganhou := -1
	for q in 2:
		if DueloChoque.GANHA.get(ev.acoes[q], "") == ev.acoes[1 - q]:
			ganhou = q
	if ganhou >= 0:
		var venceu: TextureRect = ses[ganhou]
		var perdeu: TextureRect = ses[1 - ganhou]
		venceu.create_tween().tween_property(venceu, "scale", Vector2(1.28, 1.28), 0.16 / ritmo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tw := perdeu.create_tween().set_parallel()
		tw.tween_property(perdeu, "modulate", Color(0.45, 0.4, 0.5, 0.75), 0.16 / ritmo)
		tw.tween_property(perdeu, "rotation", 0.35 * (1 if ganhou == 0 else -1), 0.2 / ritmo)
		tw.tween_property(perdeu, "scale", Vector2(0.78, 0.78), 0.2 / ritmo)
		EfeitosBatalha.anel(_fx, venceu.position + Vector2(75, 75), Tema.OURO if ganhou == 0 else Color("#ff8a7a"), 130.0, 0.4)
		Som.efeito("critico" if ganhou == 0 else "debuff", -4.0)
		_aviso("Você leu o rival!" if ganhou == 0 else "O rival leu você!", Tema.OURO if ganhou == 0 else Color("#ffb0a0"), 36, 268)
	await _espera(0.75)
	for s in ses:
		var tw: Tween = s.create_tween()
		tw.tween_property(s, "modulate:a", 0.0, 0.15 / ritmo)
		tw.tween_callback(s.queue_free)


func _mostrar_carta(ev: Dictionary) -> void:
	var c := CartaVisual.new()
	c.carta_id = ev.id
	c.size = Vector2(120, 180)
	c.position = Vector2(250 if ev.de == 0 else 1000, 200)
	c.pivot_offset = Vector2(60, 90)
	c.scale = Vector2(0.3, 0.3)
	_fx.add_child(c)
	c.create_tween().tween_property(c, "scale", Vector2(1.15, 1.15), 0.18 / ritmo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.efeito("carta")
	_numero(c.position + Vector2(60, 250), String(Dados.cartas[ev.id].nome), Color.WHITE, 22)
	await _espera(0.55)
	if not is_inside_tree():
		return
	var ef := String(Dados.cartas[ev.id].efeito)
	var alvo: int = 1 - ev.de if ef in ["debuff_atk", "congelar", "veneno"] else ev.de
	EfeitosBatalha.efeito_carta(_fx, ef, _centro(alvo), _pe(alvo), Color("#ffe27a"), Color("#c9a0ff"))
	c.create_tween().tween_property(c, "modulate:a", 0.0, 0.2 / ritmo)
	await _espera(0.35)
	c.queue_free()


func _mostrar_dano(ev: Dictionary) -> void:
	var em: int = ev.em
	var de := 1 - em
	var el := String(ev.elemento)
	var forca := 2.0 if ev.supremo else 1.2
	match String(ev.motivo):
		"contra":  # o golpe vai, bate na guarda e volta em quem atacou
			_bote(em, 60.0)
			EfeitosBatalha.projetil(_fx, _centro(em), _centro(de), el, 1.0)
			await _espera(0.24)
			EfeitosBatalha.anel(_fx, _centro(de), Color("#9fe0ff"), 170.0, 0.35)
			Som.efeito("golpe_metal")
			_numero(_centro(de) + Vector2(0, -60), "Contra-ataque!", Color("#9fe0ff"), 32)
			await _espera(0.2)
			EfeitosBatalha.projetil(_fx, _centro(de), _centro(em), el, 1.4)
			await _espera(0.22)
		"choque", "carta":
			pass
		_:
			if ev.supremo:
				await _abertura_suprema(de, String(ev.golpe), el)
			_bote(de, 120.0 if ev.supremo else 60.0)
			EfeitosBatalha.projetil(_fx, _centro(de), _centro(em), el, forca)
			await _espera(0.24)
	if not is_inside_tree():
		return
	_foto = ev.foto
	EfeitosBatalha.impacto(_fx, _centro(em), el, forca, _centro(de))
	AnimAcao.levar_dano(_arte[em], bool(ev.supremo), float(ev.mult) > 1.0)
	_tremor = 15.0 if ev.supremo else 7.0
	_arena.vibrar(1.4 if ev.supremo else 0.7)
	if int(ev.barrou) > 0:
		_numero(_centro(em) + Vector2(-90, -30), "Escudo −%d" % ev.barrou, Color("#9fe0ff"), 22)
	_numero(_centro(em), str(ev.dano), Color("#ff7a66") if em == 0 else (Color("#ffe27a") if float(ev.mult) > 1.0 else Color.WHITE), 58 if ev.supremo else 42)
	if String(ev.motivo) == "guarda":
		_numero(_centro(em) + Vector2(0, 40), "Segurou na guarda!", Color("#9fe0ff"), 24)
	elif float(ev.mult) > 1.0:
		_numero(_centro(em) + Vector2(0, 40), "Rendeu em dobro!", Color("#ffe27a"), 22)
	await _espera(0.55)


## A tela escurece, o nome do golpe cruza a arena e quem ataca cresce um instante.
func _abertura_suprema(de: int, nome: String, el: String) -> void:
	var veu := ColorRect.new()
	veu.color = Color(0.04, 0.0, 0.1, 0.72)
	veu.size = size
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(veu)
	var cor := Tema.cor_elemento(el)
	var faixa := ColorRect.new()
	faixa.color = Color(cor.darkened(0.45), 0.92)
	faixa.size = Vector2(1500, 104)
	faixa.position = Vector2(-1500 if de == 0 else 1280, 250)
	faixa.rotation = -0.05
	veu.add_child(faixa)
	var t := PecasGinasio.texto(faixa, nome, 52, Color.WHITE, Rect2(100, 18, 1300, 70), 1, true)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in ([0, 1] if nome == "Choque supremo!" else [de]):  # quem solta o golpe aparece grande por cima da faixa
		var g := PecasGinasio.criatura(veu, _em_campo(q).m, Rect2(-420 if q == 0 else 1300, 96, 400, 400))
		if q == 0:
			g.pivot_offset = Vector2(200, 200)
			g.scale = Vector2(-1, 1)
		g.create_tween().tween_property(g, "position:x", 40.0 if q == 0 else 840.0, 0.3 / ritmo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	faixa.create_tween().tween_property(faixa, "position:x", -110.0, 0.25 / ritmo).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	Som.efeito("supremo")
	Som.voz_de(_em_campo(de).m)
	EfeitosBatalha.linhas_velocidade(_fx, Vector2(640, 300), Vector2(1 if de == 0 else -1, 0), cor.lightened(0.4), 0.7)
	await _espera(0.85)
	var tw := veu.create_tween()
	tw.tween_property(veu, "modulate:a", 0.0, 0.18 / ritmo)
	tw.tween_callback(veu.queue_free)


## Os dois golpes se encontram e você empurra tocando na tela (ou no espaço).
func _fase_choque() -> void:
	await _mostrar_eventos()
	var sup := d._ordem_choque == "supremo"
	if sup:
		await _abertura_suprema(0, "Choque supremo!", String(_lado(0).eu().forte.elemento))
	var alvo := vela.forca()
	var dur := float(d.c.choque_s)
	_toques = 0.0
	_segurando = false
	_disputa = {"p": 0.5 + d.vantagem_choque(), "sup": sup}
	var raio := Control.new()
	raio.size = size
	raio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raio.draw.connect(func(): _desenhar_disputa(raio))
	_fx.add_child(raio)
	_aviso("Choque! Toque rápido!", Tema.OURO, 48, 508, dur)
	Som.efeito("supremo" if sup else "critico")
	var t := 0.0
	var ultimo := Time.get_ticks_msec()
	while t < dur and is_inside_tree():
		await get_tree().process_frame
		var agora := Time.get_ticks_msec()
		if not pausada:
			t += (agora - ultimo) / 1000.0 * ritmo
		ultimo = agora
		_disputa.p = lerpf(_disputa.p, d.parte(_toques / float(d.c.choque_toques), alvo * t / dur), 0.25)
		_tremor = maxf(_tremor, 2.5)
		raio.queue_redraw()
	if not is_inside_tree():
		return
	var f0 := clampf(_toques / float(d.c.choque_toques), 0.0, 1.0)
	_disputa = {}
	raio.queue_free()
	d.resolver_choque(f0, alvo)
	var fim: Dictionary = d.eventos.pop_front()
	EfeitosBatalha.clarao(_fx, _centro(0).lerp(_centro(1), float(fim.parte)), Color.WHITE, 340.0, 0.4)
	_tremor = 14.0
	_arena.vibrar(1.6)
	_aviso("Você empurrou mais!" if fim.ganhou == 0 else "O rival empurrou mais!", Tema.OURO if fim.ganhou == 0 else Color("#ffb0a0"), 36)
	await _espera(0.35)


func _desenhar_disputa(c: Control) -> void:
	if _disputa.is_empty():
		return
	var a := _centro(0) + Vector2(70, -20)
	var b := _centro(1) + Vector2(-60, -10)
	var m := a.lerp(b, float(_disputa.p))
	var grosso := 1.7 if _disputa.sup else 1.0
	for par in [[a, m, 0], [b, m, 1]]:
		var l: DueloChoque.Lutador = _lado(par[2]).eu()
		var cor := Tema.cor_elemento(String((l.forte if _disputa.sup else l.rapido).elemento))
		var de: Vector2 = par[0]
		var ate: Vector2 = par[1]
		var lado := (ate - de).orthogonal().normalized()
		var tom := Color("#4aa8ff") if par[2] == 0 else Color("#ff5a3c")  # a cor do lado envolve a do elemento
		for camada in [[64.0, Color(tom, 0.4)], [42.0, Color(tom, 0.85)], [28.0, cor], [11.0, Color.WHITE]]:
			var pts := PackedVector2Array()
			for i in 15:
				var k := i / 14.0
				pts.append(de.lerp(ate, k) + lado * sin(k * 15.0 - _t * 26.0 + par[2]) * 7.0 * sin(k * PI))
			c.draw_polyline(pts, camada[1], float(camada[0]) * grosso, true)
	var r := (54.0 + sin(_t * 40.0) * 9.0) * grosso
	c.draw_circle(m, r * 1.5, Color(1, 0.95, 0.7, 0.28))
	c.draw_circle(m, r, Color(1, 0.97, 0.82, 0.75))
	c.draw_circle(m, r * 0.6, Color.WHITE)
	for i in 10:
		var ang := i * TAU / 10.0 + _t * 9.0
		c.draw_line(m + Vector2.from_angle(ang) * r, m + Vector2.from_angle(ang) * (r + 26.0 + 20.0 * sin(_t * 30.0 + i * 2.0)), Color(1, 0.95, 0.7), 4.0)
	# a barra da disputa
	var f := get_theme_default_font()
	var q := Rect2(340, 596, 600, 40)
	c.draw_style_box(Tema.caixa(Color("#150e26", 0.94), 14, Color.WHITE, 3, 0), q.grow(7))
	c.draw_rect(q, Color("#d8482f"))
	c.draw_rect(Rect2(q.position, Vector2(q.size.x * float(_disputa.p), q.size.y)), Color("#5fb8ff"))
	c.draw_line(q.position + Vector2(300, -4), q.position + Vector2(300, 44), Color.WHITE, 3.0)
	c.draw_string(f, Vector2(340, 668), "Toque na tela ou no espaço. Segurar também empurra.", HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Color.WHITE)


## A última criatura de um lado: a arena escurece, a música muda e a carga enche.
func _folego(q: int) -> void:
	_aviso("Último Fôlego!", Color("#ff9a8a") if q == 0 else Color("#c9a0ff"), 56)
	Som.efeito("suspense")
	_veu_folego.create_tween().tween_property(_veu_folego, "modulate:a", 1.0, 0.5 / ritmo)
	if _som_folego == null:
		_som_folego = Node.new()
		add_child(_som_folego)
		Som.entrar(_som_folego, "batalha_ozne")
	EfeitosBatalha.circulo_runico(_fx, _pe(q), 150.0, Color("#ff8a7a") if q == 0 else Color("#c9a0ff"), 1.2)
	await _espera(1.15)
	_numero(_centro(q) + Vector2(0, -40), "Golpe supremo pronto!", Color("#ffd35c"), 28)
	await _espera(0.35)


func _bote(q: int, quanto: float) -> void:
	var a: ArteCriatura = _arte[q]
	var tw := a.create_tween()
	tw.tween_property(a, "pose_desloc", Vector2(-quanto, 0), 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "pose_desloc", Vector2.ZERO, 0.18)


func _numero(p: Vector2, txt: String, cor: Color, tam: int) -> void:
	var n := _letreiro(txt, cor, tam, Rect2(p + Vector2(-220, -90), Vector2(440, 60)))
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "position:y", n.position.y - 60, 1.0)
	tw.tween_property(n, "modulate:a", 0.0, 0.35).set_delay(0.7)
	tw.chain().tween_callback(n.queue_free)


func _aviso(txt: String, cor: Color, tam: int, y := 150.0, dura := 1.0) -> void:
	var n := _letreiro(txt, cor, tam, Rect2(140, y, 1000, 76))
	n.pivot_offset = Vector2(500, 38)
	n.scale = Vector2(1.5, 1.5)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dura)
	tw.tween_property(n, "modulate:a", 0.0, 0.25)
	tw.tween_callback(n.queue_free)


func _letreiro(txt: String, cor: Color, tam: int, r: Rect2) -> Label:
	var n := Tema.label(txt, tam, cor, true)
	n.add_theme_constant_override("outline_size", 10)
	n.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.12, 0.95))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.position = r.position
	n.size = r.size
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(n)
	return n


## A fala do rival num balão do lado dele.
func _falar(momento: String) -> void:
	var l: Array = _info.falas.get(momento, [])
	if l.is_empty():
		return
	var p := PecasGinasio.painel(_fx, Rect2(982, 162, 286, 84), Color("#fff8e6"), Color("#3a2352"), 3, 14)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := PecasGinasio.texto(p, String(l[vela.rng.randi_range(0, l.size() - 1)]), 16, Color("#2a1840"), Rect2(10, 6, 266, 72), 1)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tw := p.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


# ================================================================ desenho

func _desenhar_chao(c: Control) -> void:
	for q in 2:
		var raio := 150.0 if q == 0 else 118.0
		var cor := Color("#6fc3ff") if q == 0 else Color("#ff8a6a")
		c.draw_set_transform(_pe(q) - Vector2(0, 20), 0.0, Vector2(1.0, 0.3))
		c.draw_circle(Vector2.ZERO, raio, Color(0.06, 0.03, 0.12, 0.35))
		c.draw_arc(Vector2.ZERO, raio, 0, TAU, 64, Color(0.06, 0.03, 0.12, 0.8), 13.0)
		c.draw_arc(Vector2.ZERO, raio, 0, TAU, 64, cor, 7.0)
		c.draw_set_transform(Vector2.ZERO)


func _desenhar_hud() -> void:
	var f := get_theme_default_font()
	for q in 2:
		_placa(q, f)
		_vida(q, f)
	# quanto vale e a rodada
	_hud.draw_style_box(Tema.caixa(Color("#150e26", 0.92), 16, Tema.OURO, 3, 0), Rect2(540, 10, 200, 76))
	_hud.draw_string(f, Vector2(540, 42), ("Vale %d ponto%s" % [d.valor, "" if d.valor == 1 else "s"]) if valendo else "Treino", HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Tema.OURO)
	_hud.draw_string(f, Vector2(540, 70), "Rodada %d" % int(_foto.rodada), HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color.WHITE)
	if _escolhendo:
		var fr := clampf(_relogio / float(d.c.segundos), 0.0, 1.0) if valendo else 1.0
		var cor := Color("#ff6a4a") if fr < 0.4 else Color("#c9a0ff")
		_hud.draw_rect(Rect2(0, Y_PAINEL - 10, 1280, 10), Color(0.05, 0.02, 0.1, 0.9))
		_hud.draw_rect(Rect2(640 - 640 * fr, Y_PAINEL - 10, 1280 * fr, 10), cor)
		if valendo:
			_hud.draw_string_outline(f, Vector2(590, Y_PAINEL - 18), str(ceili(_relogio)), HORIZONTAL_ALIGNMENT_CENTER, 100, 40, 10, Color(0.06, 0.02, 0.12, 0.95))
			_hud.draw_string(f, Vector2(590, Y_PAINEL - 18), str(ceili(_relogio)), HORIZONTAL_ALIGNMENT_CENTER, 100, 40, cor.lightened(0.3))


## Nome, tipos, time, mana, carga, o que está valendo sobre a criatura e as últimas cinco escolhas.
func _placa(q: int, f: Font) -> void:
	var l: Dictionary = _foto.lados[q]
	var m := _em_campo(q).m
	var p := Vector2(12 if q == 0 else 888, 10)
	_hud.draw_style_box(Tema.caixa(Color("#150e26", 0.9), 14, Color("#6fc3ff") if q == 0 else Color("#ff8a6a"), 2, 0), Rect2(p, Vector2(380, 112)))
	_hud.draw_string(f, p + Vector2(14, 26), m.nome_exibido(), HORIZONTAL_ALIGNMENT_LEFT, 190, 19, Color.WHITE)
	for k in m.elementos.size():
		if _tipos.has(m.elementos[k]):
			_hud.draw_texture_rect(_tipos[m.elementos[k]], Rect2(p + Vector2(210 + k * 30, 8), Vector2(26, 26)), false)
	for i in l.hp.size():  # uma pedra por criatura
		var c := p + Vector2(300 + i * 28, 21)
		_hud.draw_circle(c, 11, Color(0, 0, 0, 0.7))
		_hud.draw_circle(c, 8, Color("#4a3f66") if l.hp[i] <= 0.0 else (Tema.OURO if i == l.atual else Color("#7dff9a")))
	_hud.draw_string(f, p + Vector2(14, 56), "Mana", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#8fd0ff"))
	for i in int(d.c.mana_max):
		_hud.draw_circle(p + Vector2(70 + i * 19, 51), 7.5, Color("#5fb8ff") if i < l.mana else Color("#352a52"))
	_hud.draw_string(f, p + Vector2(206, 56), "Carga", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffd35c"))
	for i in int(d.c.carga_max):
		var r := Rect2(p + Vector2(260 + i * 52, 43), Vector2(46, 16))
		_hud.draw_rect(r, Color("#352a52"))
		if i < l.carga:
			_hud.draw_rect(r, Color("#ffd35c"))
	var h: Array = l.historico
	_hud.draw_string(f, p + Vector2(14, 92), "Últimas", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tema.TEXTO_SUAVE)
	for i in h.size():
		_hud.draw_texture_rect(_icones[h[i]], Rect2(p + Vector2(80 + i * 38, 70), Vector2(34, 34)), false, Color(1, 1, 1, 0.55 + 0.45 * (i + 1) / h.size()))
	# efeitos com o que falta deles
	var x := 0.0
	for par in [["ataque", "Ataque +", "#ff9a6a"], ["chama", "Brasa", "#ff9a6a"], ["defesa", "Defesa +", "#8fd0ff"], ["escudo", "Escudo", "#8fd0ff"], ["vento", "Vento", "#d8ffe8"],
			["fusao", "Fusão", "#ff9ae0"], ["dreno", "Dreno", "#9dffb0"], ["mare", "Maré", "#8fd0ff"], ["fraco", "Fraca", "#d0a0ff"], ["queima", "Queima", "#ff8a5a"], ["veneno_def", "Defesa −", "#b8d060"], ["gelo", "Gelo", "#c8f0ff"]]:
		if l.efeitos.has(par[0]):
			var t := "%s %d" % [par[1], int(l.efeitos[par[0]].t)]
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16
			if x + w > 380.0:
				break
			_hud.draw_style_box(Tema.caixa(Color("#150e26", 0.9), 8, Color(par[2]), 1, 0), Rect2(p + Vector2(x, 118), Vector2(w, 25)))
			_hud.draw_string(f, p + Vector2(x + 8, 136), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(par[2]))
			x += w + 6


func _vida(q: int, f: Font) -> void:
	var l := _em_campo(q)
	if _hp(q) <= 0.0:
		return
	var larg := 240.0 if q == 0 else 210.0
	var y := maxf(_arte[q].position.y + PecasGinasio.topo(l.m, _arte[q].size.y) - 30.0, 170.0)
	var r := Rect2(_pe(q).x - larg / 2.0, y, larg, 20)
	var frac := _frac(q)
	_hud.draw_rect(r.grow(4), Color(0.08, 0.04, 0.14, 0.9))
	_hud.draw_rect(r.grow(2), Color.WHITE)
	_hud.draw_rect(r, Color("#2a2138"))
	_hud.draw_rect(Rect2(r.position, Vector2(larg * float(_vis[q]), 20)), Color("#fff2b0"))
	_hud.draw_rect(Rect2(r.position, Vector2(larg * minf(_vis[q], frac), 20)), Color("#35c65a") if frac > 0.5 else (Color("#f2b53a") if frac > 0.2 else Color("#f0504a")))
	var t := "%d / %d" % [ceili(_hp(q)), ceili(l.hp_max)]
	_hud.draw_string_outline(f, r.position + Vector2(0, 16), t, HORIZONTAL_ALIGNMENT_CENTER, larg, 14, 5, Color(0, 0, 0, 0.85))
	_hud.draw_string(f, r.position + Vector2(0, 16), t, HORIZONTAL_ALIGNMENT_CENTER, larg, 14, Color.WHITE)


# ================================================================ fim

## Quem abriu a tela paga o prêmio e manda as linhas para cá.
func resultado(linhas: Array, mania := "") -> void:
	var v := d.vencedor == 0
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.01, 0.07, 0.72)
	veu.size = size
	add_child(veu)
	var p := PecasGinasio.painel(veu, Rect2(320, 96, 640, 528), Color("#1a1130"), Tema.OURO if v else Color("#8d86a0"), 4, 20)
	PecasGinasio.texto(p, "Vitória!" if v else "Não foi desta vez", 42, Tema.OURO if v else Tema.TEXTO, Rect2(0, 18, 640, 56), 1, true)
	var como := "%s correu do dobro." % _info.nome if d.correu == 1 else ("Você correu." if d.correu == 0 else "%d rodadas" % d.rodada)
	PecasGinasio.texto(p, como, 17, Color.WHITE, Rect2(0, 76, 640, 26), 1)
	var leu := [0, 0]
	for i in _lado(0).historico.size():
		for q in 2:
			leu[q] += int(DueloChoque.GANHA.get(_lado(q).historico[i], "") == _lado(1 - q).historico[i])
	PecasGinasio.texto(p, "Leituras certas: você %d, rival %d" % leu, 18, Color("#9fe0ff"), Rect2(0, 108, 640, 28), 1)
	for i in mini(linhas.size(), 6):
		var l := PecasGinasio.texto(p, String(linhas[i]), 18, Color("#ffe27a") if i == 0 else Tema.TEXTO, Rect2(30, 150 + i * 31, 580, 28), 1)
		l.clip_text = true
	if mania != "":
		var m := PecasGinasio.painel(p, Rect2(40, 346, 560, 76), Color("#2b1c50"), Color("#9fe0ff"), 2, 12)
		PecasGinasio.texto(m, "Você percebeu uma mania do rival", 15, Color("#9fe0ff"), Rect2(0, 8, 560, 24), 1)
		PecasGinasio.texto(m, mania, 18, Color.WHITE, Rect2(0, 34, 560, 30), 1)
	PecasGinasio.botao(p, "Continuar", Rect2(70 if pode_revanche else 205, 446, 230, 58), func(): fechou.emit(""), v or not pode_revanche, 20)
	if pode_revanche:
		PecasGinasio.botao(p, "Revanche" if not v else "Jogar de novo", Rect2(340, 446, 230, 58), func(): fechou.emit("revanche"), not v, 20)
