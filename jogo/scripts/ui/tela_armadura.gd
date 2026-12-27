class_name TelaArmadura
extends Control
## Armadura do mago (aprovada em 27/12): o mago no meio com as cinco peças em volta, a peça escolhida ao lado
## (reforço, linhas extras, conjunto, carta do cajado) e a mochila de peças. Regras em core/armadura.gd.

signal mudou
signal abrir_mural(no_id: String)

const FUNDO := Color("#171022")
const LUGAR := {"chapeu": Vector2(174, 66), "manto": Vector2(14, 186), "cajado": Vector2(14, 316), "luvas": Vector2(334, 186), "botas": Vector2(334, 316)}
## A peça que serve de desenho geral de cada lugar (silhueta vazia, filtros e "Onde cada peça cai").
const FORMA := {"chapeu": "fogo", "manto": "neve", "luvas": "pedra", "botas": "neve", "cajado": "agua"}
const LADO := 92.0
## Nomes curtos para o quadro das somas (os inteiros ficam na peça).
const CURTO := {"atk": "ataque", "hp": "vida", "def": "defesa", "captura": "captura", "percepcao": "Percepção", "aco": "Aço da mina", "xp": "XP", "mana": "mana", "velocidade": "andar", "ovos": "chocar"}

var jogador: Jogador
var rng := RandomNumberGenerator.new()
var sel := -1  # uid da peça aberta
var filtro := ""  # peça do corpo, "" = todas
var msg := ""
var ruim := false
var album := false  # mostrando o Álbum no lugar das peças
var album_sel := ""  # "chapeu_fogo"
var album_novas: Array = []  # as que ganham a etiqueta "nova" nesta visita
var botoes := {}  # testes
var _corpo: Control
var _icone_sel: Control
var _rolar := 0
var _lista: ScrollContainer


func _ready() -> void:
	theme = Tema.obter()
	size = Vector2(1280, 720)
	rng.randomize()
	var f := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	f.color = FUNDO
	f.size = size
	add_child(f)
	_corpo = Control.new()
	_corpo.size = size
	add_child(_corpo)
	var c := Armadura.no_corpo(jogador)
	if sel < 0 and not c.is_empty():
		sel = int(c[0].uid)
	elif sel < 0 and not Armadura.pecas(jogador).is_empty():
		sel = int(Armadura.pecas(jogador)[0].uid)
	atualizar()


func _dizer(t: String, erro := false) -> void:
	msg = t
	ruim = erro
	if erro:
		Som.efeito("ui_erro")


func _mexeu(t := "", erro := false) -> void:
	_dizer(t, erro)
	if not erro:
		mudou.emit()
	atualizar()


func atualizar() -> void:
	if _lista and is_instance_valid(_lista):
		_rolar = _lista.scroll_vertical
	for c in _corpo.get_children():
		_corpo.remove_child(c)
		c.queue_free()
	botoes.clear()
	PecasGinasio.texto(_corpo, "Álbum de armaduras" if album else "Armadura do mago", 28, Tema.OURO, Rect2(24, 12, 330, 38), 0, true)
	PecasGinasio.texto(_corpo, msg if msg != "" else ("Complete um reino e ganhe o título dele." if album else "Vale no mapa e nas raids. Duelo contra mago é sem armadura."), 15,
		(Tema.RUIM if ruim else Tema.BOM) if msg != "" else Tema.TEXTO_SUAVE, Rect2(330, 20, 500, 24))
	var x := 850.0
	for it in [["aco_negro", jogador.inventario.aco_negro], ["fragmento_minerio", Casa.quanto_tem(jogador, "fragmento_minerio")], ["po_espiritual", jogador.inventario.quantidade("po_espiritual")]]:
		_icone(String(it[0]), Vector2(x, 14), 32, _corpo)
		PecasGinasio.texto(_corpo, Rotina.milhar(int(it[1])), 17, Tema.TEXTO, Rect2(x + 38, 18, 96, 24), 0, true)
		x += 138
	if album:
		AlbumArmaduraUI.montar(self, _corpo)
	else:
		_mago()
		_detalhe()
		_mochila()
	var novas: int = Armadura.estado(jogador).get("album_novas", []).size()
	botoes["album"] = PecasGinasio.botao(_corpo, "Voltar às peças" if album else "Álbum  %d de %d%s" % [AlbumArmadura.achadas(jogador), AlbumArmadura.total(), "  (%d nova%s)" % [novas, "" if novas == 1 else "s"] if novas > 0 else ""],
		Rect2(20, 666, 280, 46), trocar_album, false, 17)
	msg = ""


func trocar_album() -> void:
	album = not album
	if album:
		AlbumArmadura.estado(jogador)
		album_novas = Armadura.estado(jogador).album_novas.duplicate()
		AlbumArmadura.ver(jogador)
		mudou.emit()
	atualizar()


func _icone(id: String, p: Vector2, tam: float, pai: Control) -> Control:
	var i := Tema.icone_item(id, int(tam))
	i.position = p
	i.size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(i)
	return i


## Quadro de uma peça: ícone, borda da raridade e o +N.
func _quadro(p: Dictionary, r: Rect2, acao: Callable, pai: Control, aberto := false) -> Button:
	var cor := Reliquias.cor(p.rar)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	var f := Color("#1b1530").lerp(cor, 0.24 if aberto else 0.1)
	b.add_theme_stylebox_override("normal", Tema.caixa(f, 12, cor, 4 if aberto else 2, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(f.lightened(0.1), 12, Tema.OURO, 3, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(f, 12, Tema.OURO, 4, 0))
	b.tooltip_text = "%s (%s)" % [Armadura.nome(p), Armadura.nome_raridade(p.rar)]
	b.pressed.connect(func():
		Som.efeito("ui_clique")
		acao.call())
	pai.add_child(b)
	var t := minf(r.size.x, r.size.y) - 18.0
	_icone(Armadura.icone(p.peca, p.conj), Vector2((r.size.x - t) / 2.0, 6), t, b)
	if int(p.nv) > 0:
		PecasGinasio.texto(b, "+%d" % int(p.nv), 18, Tema.OURO if int(p.nv) >= 7 else Color.WHITE, Rect2(r.size.x - 48, r.size.y - 28, 42, 24), 2, true)
	return b


# ================================================================ o mago com as peças

func _mago() -> void:
	var p := PecasGinasio.painel(_corpo, Rect2(20, 60, 440, 598), Color("#221a36"), Tema.BORDA)
	for i in Armadura.cfg().salvos.size():
		var s: Dictionary = Armadura.cfg().salvos[i]
		botoes["salvo_%d" % i] = PecasGinasio.botao(p, String(s.nome), Rect2(12 + i * 140, 10, 134, 42), func():
			if Armadura.usar_salvo(jogador, i):
				var c := Armadura.no_corpo(jogador)
				if not c.is_empty():
					sel = int(c[0].uid)
				_mexeu("Conjunto %s: armadura e espíritos trocados." % s.nome), i == Armadura.ativo(jogador), 18)
	# o mago como ele anda no mapa, com o traje que estiver usando
	var luz := Control.new()
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	luz.size = Vector2(440, 440)
	luz.draw.connect(func():
		luz.draw_circle(Vector2(220, 300), 120, Color(0.7, 0.6, 1.0, 0.06))
		luz.draw_circle(Vector2(220, 300), 90, Color(0.7, 0.6, 1.0, 0.06))
		if AuraMago.ligada(jogador):
			AuraMago.desenhar(luz, Vector2(220, 420), AuraMago.grau(jogador), AuraMago.cor(jogador), Time.get_ticks_msec() / 1000.0, 2.4))
	p.add_child(luz)
	if AuraMago.grau(jogador) > 0:
		luz.create_tween().set_loops().tween_callback(luz.queue_redraw).set_delay(0.05)
	var tex := Pele.textura("res://arte/mapa/%s.png" % jogador.sprite_mapa(), jogador.tom_pele)
	if tex:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, 0, tex.get_width() / 3.0, tex.get_height() / 4.0)
		var im := PecasGinasio.figura(p, "", Rect2(124, 176, 192, 256))
		im.texture = at
	var v := Armadura.vestidas(jogador)
	for s in Armadura.ORDEM:
		var o: Vector2 = LUGAR[s]
		var q := Armadura.buscar(jogador, int(v.get(s, -1)))
		var nome: String = Armadura.cfg().pecas[s].nome
		if q.is_empty():
			var b := PecasGinasio.botao(p, "", Rect2(o, Vector2(LADO, LADO)), func():
				filtro = s
				atualizar())
			var fant := _icone(Armadura.icone(s, FORMA[s]), Vector2(14, 10), 64, b)
			fant.modulate = Color(1, 1, 1, 0.36)  # apagada, mas dá para ver o que vai ali
			botoes["lugar_" + s] = b
		else:
			botoes["lugar_" + s] = _quadro(q, Rect2(o, Vector2(LADO, LADO)), func():
				sel = int(q.uid)
				filtro = s
				atualizar(), p, sel == int(q.uid))
		PecasGinasio.texto(p, nome, 14, Tema.TEXTO if not q.is_empty() else Tema.TEXTO_SUAVE, Rect2(o + Vector2(-6, LADO + 1), Vector2(LADO + 12, 20)), 1, true)
		if not Armadura.melhor_solta(jogador, s).is_empty():
			var a := PecasGinasio.painel(p, Rect2(o + Vector2(LADO - 16, -8), Vector2(24, 24)), Color("#2f9e63"), Color.WHITE, 2, 12)
			PecasGinasio.texto(a, "!", 15, Color.WHITE, Rect2(0, 1, 24, 22), 1, true)
	_somas(p)
	var m := PecasGinasio.botao(p, "Vestir as melhores para %s" % String(Armadura.cfg().salvos[Armadura.ativo(jogador)].nome), Rect2(60, 548, 320, 40), func():
		Armadura.montar(jogador)
		_mexeu("As melhores peças que você tem para este conjunto."), false, 16)
	m.disabled = not Armadura.ORDEM.any(func(s): return not Armadura.melhor_solta(jogador, s).is_empty())
	botoes["montar"] = m


## Tudo o que a armadura dá agora, e o conjunto de reino mais perto.
func _somas(p: Control) -> void:
	var cx := PecasGinasio.painel(p, Rect2(12, 442, 416, 98), Color("#1b1530"), Color(Tema.BORDA, 0.6), 1, 10)
	var l: Array = []
	for e in ["atk", "hp", "def", "captura", "percepcao", "aco", "xp", "mana", "velocidade", "ovos"]:
		var v := Armadura.bonus(jogador, e)
		if v > 0.0:
			l.append("%s%s %s" % ["−" if e == "ovos" else "+", "%d" % roundi(v) if e in ["percepcao", "mana"] else Armadura.pct(v) + "%", CURTO[e]])
	if l.is_empty():
		PecasGinasio.texto(cx, "Nenhuma peça vestida neste conjunto.", 15, Tema.TEXTO_SUAVE, Rect2(8, 12, 400, 22), 1)
	else:
		for i in l.size():
			PecasGinasio.texto(cx, l[i], 13, Tema.TEXTO, Rect2(14 + (i % 3) * 134, 5 + (i / 3) * 17, 132, 18), 0, true)
	var c := Armadura.contagem(jogador)
	var melhor := ""
	for id in c:
		if melhor == "" or int(c[id]) > int(c[melhor]):
			melhor = id
	if melhor != "":
		var n := int(c[melhor])
		PecasGinasio.texto(cx, "Conjunto %s: %d de 5. %s" % [Armadura.cfg().conjuntos[melhor].nome, n, "Completo!" if n >= 5 else ("Falta%s %d para o próximo bônus." % ["" if (3 if n < 3 else 5) - n == 1 else "m", (3 if n < 3 else 5) - n])],
			13, Tema.BOM if n >= 3 else Tema.TEXTO_SUAVE, Rect2(6, 75, 404, 20), 1, true)


# ================================================================ a peça escolhida

func _detalhe() -> void:
	var p := PecasGinasio.painel(_corpo, Rect2(472, 60, 420, 598), Color("#221a36"), Tema.BORDA)
	var q := Armadura.buscar(jogador, sel)
	if q.is_empty():
		_onde_cai(p)
		return
	var cor := Reliquias.cor(q.rar)
	var vestida := int(Armadura.vestidas(jogador).get(q.peca, -1)) == sel
	_icone_sel = _icone(Armadura.icone(q.peca, q.conj), Vector2(10, 6), 106, p)
	_icone_sel.pivot_offset = Vector2(53, 53)
	PecasGinasio.texto(p, Armadura.nome(q), 21, cor.lightened(0.2), Rect2(124, 12, 288, 54), 0, true)
	PecasGinasio.texto(p, "%s%s" % [Armadura.nome_raridade(q.rar).capitalize(), " · vestida" if vestida else ""], 15, cor, Rect2(124, 66, 200, 22))
	PecasGinasio.texto(p, "Cuida de %s" % String(Armadura.tipo(q).para), 13, Tema.TEXTO_SUAVE, Rect2(124, 87, 288, 20))
	# o que dá, e quanto dará no próximo reforço
	var y := 114.0
	var prox := Armadura.efeitos(q, int(q.nv) + 1)
	for e in Armadura.efeitos(q):
		var v := float(Armadura.efeitos(q)[e])
		PecasGinasio.texto(p, Armadura.texto_efeito(e, v), 17, Tema.TEXTO, Rect2(18, y, 300, 24), 0, true)
		if int(q.nv) < Armadura.NIVEL_MAX and not is_equal_approx(v, float(prox[e])):
			PecasGinasio.texto(p, "→ %s" % ("%d" % roundi(prox[e]) if e == "percepcao" else Armadura.pct(prox[e]) + "%"), 15, Tema.BOM, Rect2(312, y + 1, 96, 22), 2)
		y += 25
	# linhas extras
	y += 4
	if q.linhas.is_empty():
		PecasGinasio.texto(p, "Peça comum não tem linha extra.", 13, Tema.TEXTO_SUAVE, Rect2(18, y, 390, 20))
		y += 24
	for i in q.linhas.size():
		var l: Array = q.linhas[i]
		var cx := PecasGinasio.painel(p, Rect2(12, y, 396, 32), Color("#1b1530"), Color(cor, 0.5), 1, 8)
		PecasGinasio.texto(cx, Armadura.texto_efeito(String(l[0]), float(l[1])), 15, Color("#ffe27a"), Rect2(10, 5, 220, 22))
		var b := PecasGinasio.botao(cx, "Sortear · %d Pó" % Armadura.custo_linha(q), Rect2(262, 2, 130, 28), _sortear.bind(i), false, 13)
		for e in ["normal", "hover", "pressed", "disabled"]:  # baixo: cabe na linha
			var cxe: StyleBox = b.get_theme_stylebox(e).duplicate()
			cxe.content_margin_top = 2
			cxe.content_margin_bottom = 2
			b.add_theme_stylebox_override(e, cxe)
		b.disabled = jogador.inventario.quantidade("po_espiritual") < Armadura.custo_linha(q)
		botoes["linha_%d" % i] = b
		y += 36
	# conjunto e carta do cajado
	y += 2
	var cj := Armadura.conjunto(q)
	var tipos := " e ".join(cj.tipos.map(func(t): return Dados.nome_elemento(t)))
	PecasGinasio.texto(p, "Conjunto %s: %d de 5" % [cj.nome, int(Armadura.contagem(jogador).get(q.conj, 0))], 14, Color(String(cj.cor)), Rect2(18, y, 390, 20), 0, true)
	PecasGinasio.texto(p, "3 peças: criaturas de %s com +3%% de ataque. 5 peças: também +3%% de defesa." % tipos, 13, Tema.TEXTO_SUAVE, Rect2(18, y + 20, 390, 38))
	y += 62
	if q.peca == "cajado":
		var cid := Armadura.carta_de(q)
		var txt := "Cajado épico ou lendário dá uma carta própria no começo da luta."
		if cid != "":
			var c: Dictionary = Dados.cartas[cid]
			txt = "Carta do cajado: %s (%d de mana). %s" % [c.nome, int(c.custo), c.texto]
		PecasGinasio.texto(p, txt, 13, Color("#c7b8ff") if cid != "" else Tema.TEXTO_SUAVE, Rect2(18, y, 390, 56))
	_reforco(p, q)
	# o que fazer com ela
	if vestida:
		botoes["tirar"] = PecasGinasio.botao(p, "Tirar", Rect2(12, 550, 126, 38), func():
			Armadura.tirar(jogador, q.peca)
			_mexeu("%s guardad%s na mochila." % [Armadura.tipo(q).nome, _fim(q)]), false, 16)
	else:
		botoes["vestir"] = PecasGinasio.botao(p, "Vestir", Rect2(12, 550, 126, 38), func():
			Armadura.vestir(jogador, sel)
			_mexeu("Vestiu %s." % Armadura.nome(q)), true, 16)
	var d := Armadura.doadora(jogador, q)
	var bp := PecasGinasio.botao(p, "Receber +%d" % int(d.nv) if not d.is_empty() else "Receber reforço", Rect2(146, 550, 138, 38), _passar, false, 14)
	bp.disabled = d.is_empty()
	bp.tooltip_text = "Traz o reforço de outra peça igual, pagando Aço."
	botoes["passar"] = bp
	var bd := PecasGinasio.botao(p, "Desmontar", Rect2(292, 550, 116, 38), _desmontar, false, 14)
	bd.disabled = Armadura.em_uso(jogador, sel)
	bd.tooltip_text = "Tire dos conjuntos salvos antes." if bd.disabled else ""
	botoes["desmontar"] = bd


func _fim(q: Dictionary) -> String:
	return {"chapeu": "o", "manto": "o", "luvas": "as", "botas": "as", "cajado": "o"}[q.peca]


func _reforco(p: Control, q: Dictionary) -> void:
	var cx := PecasGinasio.painel(p, Rect2(12, 414, 396, 128), Color("#2a1d1a"), Color("#ff9a4d"), 2, 12)
	if int(q.nv) >= Armadura.NIVEL_MAX:
		PecasGinasio.texto(cx, "+10", 40, Tema.OURO, Rect2(0, 18, 396, 54), 1, true)
		PecasGinasio.texto(cx, "Reforço no máximo. A aura do mago está no grau mais forte.", 14, Tema.TEXTO_SUAVE, Rect2(10, 84, 376, 24), 1)
		return
	var c := Armadura.custo_reforco(jogador, q)
	PecasGinasio.texto(cx, "%s → +%d" % ["+%d" % int(q.nv) if int(q.nv) > 0 else "Sem reforço", int(q.nv) + 1], 24 if int(q.nv) > 0 else 19, Tema.OURO, Rect2(12, 8, 210, 34), 0, true)
	var ch := float(c.chance)
	PecasGinasio.texto(cx, "Garantido" if ch >= 1.0 else "%d%% de chance" % roundi(ch * 100.0), 17, Tema.BOM if ch >= 0.6 else Color("#ffb34d"), Rect2(224, 13, 160, 26), 2, true)
	var nota := "Se falhar, só gasta o material e a chance sobe 10%." if ch < 1.0 else "Do +1 ao +5 nunca falha."
	if int(q.nv) + 1 in AuraMago.NIVEIS:
		nota = "No +%d a aura do mago fica mais forte." % (int(q.nv) + 1)
	elif ch >= 1.0 and int(q.nv) >= 5:
		nota = "Depois de tantas tentativas, esta não falha."
	PecasGinasio.texto(cx, nota, 13, Tema.TEXTO_SUAVE, Rect2(12, 44, 376, 22))
	_icone("aco_negro", Vector2(12, 78), 30, cx)
	PecasGinasio.texto(cx, Rotina.milhar(int(c.aco)), 16, Tema.TEXTO if jogador.inventario.aco_negro >= int(c.aco) else Tema.RUIM, Rect2(46, 82, 74, 24), 0, true)
	_icone("fragmento_minerio", Vector2(120, 78), 30, cx)
	PecasGinasio.texto(cx, "%d" % int(c.minerio), 16, Tema.TEXTO if Casa.quanto_tem(jogador, "fragmento_minerio") >= int(c.minerio) else Tema.RUIM, Rect2(154, 82, 30, 24), 0, true)
	if not Forja.aberta(jogador, 0):
		botoes["forja"] = PecasGinasio.botao(cx, "Precisa da Forja da casa", Rect2(186, 74, 200, 42), func(): abrir_mural.emit(String(Forja.fornalha(0).no)), false, 14)
		return
	var b := PecasGinasio.botao(cx, "Reforçar", Rect2(200, 74, 186, 42), _reforcar, true, 18)
	b.disabled = Armadura.motivo_reforco(jogador, q) != ""
	b.tooltip_text = Armadura.motivo_reforco(jogador, q)
	botoes["reforcar"] = b


func _onde_cai(p: Control) -> void:
	PecasGinasio.texto(p, "Onde cada peça cai", 22, Tema.OURO, Rect2(0, 20, 420, 32), 1, true)
	var y := 70.0
	for s in Armadura.ORDEM:
		var t: Dictionary = Armadura.cfg().pecas[s]
		_icone(Armadura.icone(s, FORMA[s]), Vector2(20, y), 72, p)
		PecasGinasio.texto(p, "%s: %s" % [t.nome, t.para], 17, Tema.TEXTO, Rect2(108, y + 10, 300, 26), 0, true)
		PecasGinasio.texto(p, String(t.de), 15, Tema.TEXTO_SUAVE, Rect2(108, y + 36, 300, 24))
		y += 94


# ================================================================ ações

func _reforcar() -> void:
	var r := Armadura.reforcar(jogador, sel, rng)
	if not r.ok:
		_mexeu(String(r.motivo), true)
		return
	var q := Armadura.buscar(jogador, sel)
	_mexeu("%s agora é +%d!" % [Armadura.tipo(q).nome, int(q.nv)] if r.subiu else "Não foi desta vez. A próxima chance ficou maior.")
	if r.subiu:
		Som.efeito("bonus")
		_icone_sel.scale = Vector2(1.5, 1.5)
		_icone_sel.modulate = Color(2.2, 2.0, 1.4)
		var tw := _icone_sel.create_tween().set_parallel()
		tw.tween_property(_icone_sel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_icone_sel, "modulate", Color.WHITE, 0.6)
		if int(q.nv) in AuraMago.NIVEIS:
			ColunaLuz.acender(_corpo, Armadura.item(q.peca, "lendaria", q.conj), Vector2(532, 164), 200.0, 0.0)
	else:
		Som.efeito("ui_erro")
		var x := _icone_sel.position.x
		_icone_sel.modulate = Color(0.55, 0.5, 0.55)
		var tw := _icone_sel.create_tween()
		for d in [8.0, -7.0, 5.0, -3.0, 0.0]:
			tw.tween_property(_icone_sel, "position:x", x + d, 0.05)
		tw.tween_property(_icone_sel, "modulate", Color.WHITE, 0.3)


func _sortear(i: int) -> void:
	var q := Armadura.buscar(jogador, sel)
	var antes: Array = q.linhas[i].duplicate()
	JanelaSim.pedir(self, "Sortear esta linha?", "%s sai e entra outra no lugar, que pode ser melhor ou pior. Custa %d Pó Espiritual." % [Armadura.texto_efeito(String(antes[0]), float(antes[1])), Armadura.custo_linha(q)], "Sortear", func():
		var m := Armadura.sortear_de_novo(jogador, sel, i, rng)
		if m == "":
			Som.efeito("bonus")
		_mexeu(m if m != "" else "Saiu %s." % Armadura.texto_efeito(String(q.linhas[i][0]), float(q.linhas[i][1])), m != ""))


func _passar() -> void:
	var q := Armadura.buscar(jogador, sel)
	var d := Armadura.doadora(jogador, q)
	JanelaSim.pedir(self, "Passar o reforço?", "%s fica +%d e %s volta ao +0. Custa %s Aço Negro e nunca falha." % [Armadura.nome(q), int(d.nv), Armadura.nome(d), Rotina.milhar(Armadura.custo_passar(d, q))], "Passar", func():
		var m := Armadura.passar(jogador, int(d.uid), sel)
		if m == "":
			Som.efeito("bonus")
		_mexeu(m if m != "" else "Reforço passado: %s." % Armadura.nome(q), m != ""))


func _desmontar() -> void:
	var q := Armadura.buscar(jogador, sel)
	var v := Armadura.devolve(q)
	JanelaSim.pedir(self, "Desmontar %s?" % Armadura.nome(q), "A peça some e você recebe %d de Pó Espiritual%s." % [int(v.po), " e %s de Aço Negro" % Rotina.milhar(int(v.aco)) if int(v.aco) > 0 else ""], "Desmontar", func():
		Armadura.desmontar(jogador, sel)
		var c := Armadura.no_corpo(jogador)
		sel = int(c[0].uid) if not c.is_empty() else -1
		_mexeu("Desmontada: +%d Pó Espiritual." % int(v.po)))


# ================================================================ a mochila de peças

func _mochila() -> void:
	var p := PecasGinasio.painel(_corpo, Rect2(904, 60, 356, 598), Color("#221a36"), Tema.BORDA)
	var tudo := Armadura.pecas(jogador)
	PecasGinasio.texto(p, "Suas peças", 18, Tema.OURO, Rect2(14, 8, 180, 26), 0, true)
	PecasGinasio.texto(p, "%d de %d" % [tudo.size(), int(Armadura.cfg().mochila)], 15, Tema.TEXTO_SUAVE, Rect2(220, 10, 122, 24), 2)
	var k := 0
	for s in [""] + Armadura.ORDEM:
		var b := PecasGinasio.botao(p, "Todas" if s == "" else "", Rect2(12 + (0 if k == 0 else 70 + (k - 1) * 53), 38, 64 if k == 0 else 48, 44), func():
			filtro = s
			_rolar = 0
			atualizar(), filtro == s, 13)
		if s != "":
			_icone(Armadura.icone(s, FORMA[s]), Vector2(7, 5), 34, b)
			b.tooltip_text = String(Armadura.cfg().pecas[s].nome)
		botoes["filtro_" + s] = b
		k += 1
	var l := tudo.filter(func(q): return filtro == "" or q.peca == filtro)
	l.sort_custom(func(a, b): return Armadura.poder(a) > Armadura.poder(b) if Armadura.poder(a) != Armadura.poder(b) else int(a.uid) > int(b.uid))
	if l.is_empty():
		var de := String(Armadura.cfg().pecas[filtro].de) if filtro != "" else "raids, ginásios, mina, Invasão Dourada, Cerco e Torre"
		PecasGinasio.texto(p, "Nenhuma ainda. Cai em: %s." % de, 15, Tema.TEXTO_SUAVE, Rect2(20, 110, 316, 60), 1)
	_lista = ScrollContainer.new()
	_lista.position = Vector2(10, 90)
	_lista.size = Vector2(340, 452)
	_lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(_lista)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	_lista.add_child(g)
	var no_corpo := Armadura.no_corpo(jogador).map(func(q): return int(q.uid))
	for q in l:
		var c := Control.new()
		c.custom_minimum_size = Vector2(106, 118)
		g.add_child(c)
		botoes["peca_%d" % int(q.uid)] = _quadro(q, Rect2(3, 0, 100, 92), func():
			sel = int(q.uid)
			atualizar(), c, sel == int(q.uid))
		var usa: bool = int(q.uid) in no_corpo
		PecasGinasio.texto(c, "vestida" if usa else ("em conjunto" if Armadura.em_uso(jogador, int(q.uid)) else "força %d" % Armadura.poder(q)), 12, Tema.BOM if usa else Tema.TEXTO_SUAVE, Rect2(0, 94, 106, 18), 1)
	_lista.set_deferred("scroll_vertical", _rolar)
	var fr := Armadura.fracas(jogador)
	var bf := PecasGinasio.botao(p, "Desmontar fracas (%d)" % fr.size() if not fr.is_empty() else "Nenhuma peça fraca", Rect2(12, 550, 332, 38), func():
		JanelaSim.pedir(self, "Desmontar %d peça%s?" % [fr.size(), "" if fr.size() == 1 else "s"], "São comuns e raras sem reforço, soltas, e você tem uma melhor de cada tipo.", "Desmontar", func():
			var po := 0
			for q in fr:
				po += int(Armadura.devolve(q).po)
				Armadura.desmontar(jogador, int(q.uid))
			if Armadura.buscar(jogador, sel).is_empty():
				var c := Armadura.no_corpo(jogador)
				sel = int(c[0].uid) if not c.is_empty() else -1
			_mexeu("+%d Pó Espiritual." % po)), false, 15)
	bf.disabled = fr.is_empty()
	botoes["fracas"] = bf
