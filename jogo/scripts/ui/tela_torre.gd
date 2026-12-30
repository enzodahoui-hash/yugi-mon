class_name TelaTorre
extends Control
## Dentro de uma Torre (ginásio de rua): as guardiãs de pé na arena, cada uma com o PM e o coração do ânimo em cima, a
## torre de quem domina no fundo e a raid, se houver. Tocar numa guardiã abre a ficha dela e, se for da sua
## cor, a bandeja com as frutas da captura.
## Regras em core/ginasios.gd.

## Onde cada guardiã pisa, por quantidade: [x, y do pé, lado da arte], da mais forte para a mais fraca.
const LUGARES := {
	1: [[640, 624, 270]],
	2: [[450, 606, 250], [830, 606, 250]],
	3: [[640, 632, 250], [360, 594, 235], [920, 594, 235]],
	4: [[500, 628, 240], [780, 628, 240], [236, 576, 215], [1044, 576, 215]],
	5: [[640, 636, 240], [416, 612, 230], [864, 612, 230], [196, 560, 205], [1084, 560, 205]],
}


signal mudou
signal lutar(uids: Array)
signal enfrentar_raid(f: Dictionary)

const COR_MITICA := Color("#ff6f8c")  # a cor dos míticos em avisos e fendas

var jogador: Jogador
var id := ""
var mapa_id := ""
var janela: JanelaSim  # testes
var botoes := {}  # testes
var _msg := ""
var _ruim := false
var _doces_para := -1
var _comeu := ""  # fruta que acabou de ser dada: a criatura come quando a tela remonta
var _escolhida := -1  # guardiã com a ficha aberta (-1 = a sua, se estiver aqui)
var _ate := 1.0
var _relogios: Array = []  # [Label, Callable -> String]
var _raid_aberta := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var rec := PlacarOrdens.recado(jogador, id)
	if not rec.is_empty():
		_msg = "%s tomou esta torre de você. Retome em %s: +50%% de Lumes." % [rec.mago, Ginasios.tempo_curto(PlacarOrdens.falta(rec))]
	_montar()


func _process(dt: float) -> void:
	_ate -= dt
	if _ate > 0.0:
		return
	_ate = 1.0
	for r in _relogios:
		if is_instance_valid(r[0]):
			r[0].text = r[1].call()
	var f := Raids.na_torre(jogador, mapa_id, id)
	if not f.is_empty() and Raids.aberta(f) != _raid_aberta:
		_montar()


var _ordem_vista := "-"  # para a torre se transformar quando a cor muda com a tela aberta


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes = {}
	_relogios = []
	var tr := Ginasios.torre(jogador, id)
	var o := String(tr.ordem)
	var minha := Ginasios.ordem(jogador)
	var cor := Ginasios.cor(o)
	PecasGinasio.fundo(self, cor)
	ArenaGinasio.criar(self, Ginasios.arena(mapa_id), cor if o != "" else Color("#8d86a0"))
	var f := Raids.na_torre(jogador, mapa_id, id)
	_raid_aberta = not f.is_empty() and Raids.aberta(f)
	var tv := PecasGinasio.torre_viva(self, o, Vector2(640, 412), 1.15)
	if _ordem_vista != "-" and _ordem_vista != o:
		tv.de = _ordem_vista
		tv.virando = true
		Som.efeito("conquista" if o == minha else "veio_quebra")
	_ordem_vista = o
	_guardas(tr)
	var topo := PecasGinasio.painel(self, Rect2(16, 12, 410, 88), Color("#150e26", 0.86), cor, 2)
	PecasGinasio.texto(topo, "Torre %s" % Ginasios.info(id).nome, 26, Tema.OURO, Rect2(16, 6, 384, 38), 0, true)
	if o != "":
		PecasGinasio.figura(topo, "res://arte/itens/tipo_%s.png" % o, Rect2(16, 48, 30, 30), false)
	PecasGinasio.texto(topo, Ginasios.nome_ordem(o) + ("  (a sua)" if o == minha and o != "" else ""), 17, Color.WHITE, Rect2(54 if o != "" else 16, 50, 230, 26), 0, true)
	PecasGinasio.texto(topo, "%d de %d guardiãs" % [tr.guardas.size(), int(Ginasios.cfg().vagas)], 15, Tema.TEXTO_SUAVE, Rect2(250, 52, 146, 24), 2)
	if Ginasios.so_lendarias(id):
		var sl := PecasGinasio.painel(self, Rect2(434, 12, 236, 40), Color("#150e26", 0.86), Tema.OURO, 2)
		PecasGinasio.texto(sl, "Só entra lendária", 18, Tema.OURO, Rect2(8, 7, 220, 26), 1, true)
	_ficha(tr, minha)
	if not f.is_empty():
		_raid(f)
	if _doces_para >= 0 and _doces_para < tr.guardas.size():
		_bandeja(tr, tr.guardas[_doces_para])
	else:
		_acoes(tr, minha)
	if _msg != "":
		var pm := PecasGinasio.painel(self, Rect2(340, 118, 600, 38), Color("#150e26", 0.9), Color("#ff8a7a") if _ruim else Color("#7de08a"), 2)
		PecasGinasio.texto(pm, _msg, 17, Color("#ffb0a8") if _ruim else Color("#b8ffb0"), Rect2(8, 6, 584, 26), 1, true)
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _avisar(t: String, ruim := false) -> void:
	_msg = t
	_ruim = ruim
	Som.efeito("ui_erro" if ruim else "ui_clique")
	_montar.call_deferred()


## As guardiãs na arena. A mais forte fica no meio; quem está mais longe é desenhado antes.
func _guardas(tr: Dictionary) -> void:
	var n: int = mini(tr.guardas.size(), 5)
	if n == 0:
		var v := PecasGinasio.painel(self, Rect2(440, 520, 400, 44), Color("#150e26", 0.8), Color(1, 1, 1, 0.25), 2)
		PecasGinasio.texto(v, "Ninguém defende esta torre", 18, Tema.TEXTO, Rect2(0, 8, 400, 28), 1, true)
		return
	var ordem: Array = range(n)
	ordem.sort_custom(func(a, b): return Ginasios.pm_agora(jogador, tr, tr.guardas[a]) > Ginasios.pm_agora(jogador, tr, tr.guardas[b]))
	var postos: Array = []
	for k in n:
		postos.append([LUGARES[n][k], ordem[k]])
	postos.sort_custom(func(a, b): return a[0][1] < b[0][1])
	for posto in postos:
		var i: int = posto[1]
		var g: Dictionary = tr.guardas[i]
		var m := Ginasios.mistico_de(jogador, g)
		if m == null:
			continue
		var lado: float = posto[0][2]
		var eh_minha := String(g.uid) != ""
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.position = Vector2(posto[0][0] - lado / 2.0, posto[0][1] - lado * 0.94)
		b.size = Vector2(lado, lado)
		b.pressed.connect(func():
			_escolhida = i
			_doces_para = i if String(tr.ordem) == Ginasios.ordem(jogador) and String(tr.ordem) != "" else -1  # da sua cor: já abre as frutas
			_msg = ""
			Som.efeito("ui_clique")
			_montar.call_deferred())
		add_child(b)
		botoes["guarda_%d" % i] = b
		if _aberta(tr) == i:
			var anel := Control.new()
			anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			anel.draw.connect(func():
				anel.draw_set_transform(Vector2(lado / 2.0, lado * 0.92), 0.0, Vector2(1.0, 0.3))
				anel.draw_arc(Vector2.ZERO, lado * 0.42, 0, TAU, 48, Tema.OURO, 6.0))
			b.add_child(anel)
		var corpo := PecasGinasio.criatura(b, m, Rect2(0, 0, lado, lado), true)
		var topo := PecasGinasio.topo(m, lado)
		var animo := Ginasios.animo_agora(tr, g) / 100.0
		var cr := Control.new()
		cr.position = Vector2(lado / 2.0, topo - 26)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.draw.connect(func(): PecasGinasio.coracao(cr, Vector2.ZERO, 17.0, animo))
		b.add_child(cr)
		PecasGinasio.painel(b, Rect2(lado / 2.0 - 66, topo - 83, 132, 34), Color("#150e26", 0.72), Color(1, 1, 1, 0.0), 0, 17).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := PecasGinasio.texto(b, "PM %d" % Ginasios.pm_agora(jogador, tr, g), 25, Tema.OURO if eh_minha else Color.WHITE, Rect2(lado / 2.0 - 100, topo - 84, 200, 34), 1)
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.14, 0.9))
		if _comeu != "" and _doces_para == i:
			_comer(b, corpo, lado)


func _aberta(tr: Dictionary) -> int:
	if _escolhida >= 0 and _escolhida < tr.guardas.size():
		return _escolhida
	for i in tr.guardas.size():
		if String(tr.guardas[i].uid) != "":
			return i
	return -1


## Ficha da guardiã tocada: de quem é, tipos, nível, ânimo e, se for da sua Ordem, os botões.
func _ficha(tr: Dictionary, minha: String) -> void:
	var i := _aberta(tr)
	if i < 0:
		if not tr.guardas.is_empty():
			var d := PecasGinasio.painel(self, Rect2(16, 108, 300, 32), Color("#150e26", 0.72), Color(1, 1, 1, 0.16), 1)
			PecasGinasio.texto(d, "Toque numa guardiã para ver a ficha", 15, Tema.TEXTO_SUAVE, Rect2(0, 5, 300, 22), 1)
		return
	var g: Dictionary = tr.guardas[i]
	var m := Ginasios.mistico_de(jogador, g)
	if m == null:
		return
	var eh_minha := String(g.uid) != ""
	var aliada := String(tr.ordem) == minha
	var p := PecasGinasio.painel(self, Rect2(16, 108, 310, 150 if aliada else 104), Color("#150e26", 0.9), Tema.OURO if eh_minha else Ginasios.cor(String(tr.ordem)), 2)
	PecasGinasio.texto(p, m.nome_exibido(), 18, Color.WHITE, Rect2(14, 6, 200, 26), 0, true)
	PecasGinasio.texto(p, "Nv %d" % m.nivel, 15, Tema.TEXTO_SUAVE, Rect2(226, 9, 70, 22), 2)
	PecasGinasio.texto(p, "Sua guardiã" if eh_minha else "de %s" % g.mago, 14, Tema.OURO if eh_minha else Tema.TEXTO_SUAVE, Rect2(14, 32, 180, 22))
	for k in m.elementos.size():
		PecasGinasio.figura(p, "res://arte/itens/tipo_%s.png" % m.elementos[k], Rect2(272 - k * 26, 33, 22, 22), false)
	var a := Ginasios.animo_agora(tr, g)
	PecasGinasio.barra(p, Rect2(14, 60, 282, 14), a / 100.0, PecasGinasio.cor_animo(a))
	PecasGinasio.texto(p, "Ânimo %d%%" % roundi(a), 13, Tema.TEXTO_SUAVE, Rect2(14, 76, 90, 20))
	var pm := Ginasios.pm_agora(jogador, tr, g)
	if eh_minha:
		var l := PecasGinasio.texto(p, _falta(g), 13, Color("#ffe27a"), Rect2(104, 76, 192, 20), 2)
		_relogios.append([l, _falta.bind(g)])
	elif pm < m.pm():
		PecasGinasio.texto(p, "PM %d de %d" % [pm, m.pm()], 13, Tema.TEXTO_SUAVE, Rect2(124, 76, 172, 20), 2)
	if aliada:
		botoes["doce_%d" % i] = PecasGinasio.botao(p, "Dar fruta", Rect2(14, 102, 136, 40), func():
			_doces_para = i
			_escolhida = i
			_montar.call_deferred(), false, 16)
	if eh_minha:
		botoes["voltar"] = PecasGinasio.botao(p, "Chamar", Rect2(160, 102, 136, 40), func():
			janela = JanelaSim.pedir(self, "Chamar %s de volta?" % m.nome_exibido(), Ginasios.texto_chamar(jogador, id), "Chamar", func():
				var pago := Ginasios.recolher(jogador, id)
				mudou.emit()
				_escolhida = -1
				_avisar("%s voltou para casa. %s" % [m.nome_exibido(), pago])), false, 16)


func _falta(g: Dictionary) -> String:
	return "Se voltar agora: %d Lumes" % Ginasios.lumes_ao_voltar(jogador, g)


func _raid(f: Dictionary) -> void:
	var est := int(f.estrelas)
	var aberta := Raids.aberta(f)
	var p := PecasGinasio.painel(self, Rect2(834, 12, 430, 88), Color("#3a1030", 0.92) if aberta else Color("#2a1548", 0.92), Color("#ff8a4a") if aberta else Color("#ff6fae"), 3)
	if aberta:
		var m := Mistico.criar(String(f.chefe), 30, RandomNumberGenerator.new())
		PecasGinasio.criatura(p, m, Rect2(8, 7, 74, 74))
	else:
		PecasGinasio.figura(p, "res://arte/mapa/casulo_%d_hd.png" % GinasiosUI.casulo_de(est), Rect2(8, 7, 74, 74))
	PecasGinasio.texto(p, "Raid %s" % Raids.rotulo(f), 20, COR_MITICA if bool(f.get("mitica", false)) else Tema.OURO, Rect2(92, 8, 200, 28), 0, true)
	PecasGinasio.texto(p, "%s gigante" % Dados.especies[f.chefe].nome if aberta else "O chefe ainda está no casulo", 16, Color.WHITE, Rect2(92, 35, 330 if not aberta else 200, 24))
	var t := func() -> String:
		if bool(f.get("treino", false)):
			return "Fica até você vencer"
		if Raids.da_semana(f):
			return "Fica até a semana virar"
		return "Vai embora em %s" % PecasGinasio.relogio(maxi(0, int(f.expira) - Raids.agora())) if aberta else "Abre em %s" % PecasGinasio.relogio(maxi(0, int(f.abre) - Raids.agora()))
	_relogios.append([PecasGinasio.texto(p, t.call(), 15, Color("#ffc08a") if aberta else Color("#ffb0d4"), Rect2(92, 58, 220, 22)), t])
	if aberta:
		botoes["raid"] = PecasGinasio.botao(p, "Enfrentar", Rect2(298, 19, 120, 50), func(): enfrentar_raid.emit(f), true, 18)


func _acoes(tr: Dictionary, minha: String) -> void:
	var r := Rect2(470, 652, 340, 58)
	var dica := ""
	var so_lend := Ginasios.so_lendarias(id)
	if not Ginasios.liberado(jogador):
		dica = "Os ginásios abrem no nível de mago %d. Você está no %d." % [int(Ginasios.cfg().nivel_min), jogador.nivel]
	elif String(tr.ordem) != "" and String(tr.ordem) != minha:
		botoes["lutar"] = PecasGinasio.botao(self, "Lutar contra as guardiãs", r, _preparar_luta, true, 20)
		dica = "Cada derrota tira %d de ânimo; sem ânimo, a torre cai. Vencendo, uma delas pode vir com você." % int(Ginasios.cfg().animo.por_derrota)
		if so_lend:
			dica = "Guardiãs lendárias: leve o seu melhor grupo. " + ("Vencendo, uma delas pode querer vir com você." if Ginasios.lendaria_pode_vir(jogador) else "Uma já quis vir hoje; amanhã tem de novo.")
		if _quantas() < int(Ginasios.cfg().batalha.time_max):
			dica = _grupo_pequeno()
	else:
		dica = Ginasios.motivo_torre(jogador, id)
		if dica == "":
			if so_lend and Ginasios.candidatas(jogador, id).is_empty():
				dica = "Só lendárias e míticas defendem aqui, e nenhuma sua está livre."
			else:
				botoes["deixar"] = PecasGinasio.botao(self, "Deixar uma criatura", r, escolher_guarda, true, 20)
				dica = "Ela junta %d Lumes por hora e volta com eles quando cair. Com %d horas de guarda, mais %d no dia." % [int(Ginasios.cfg().lumes.por_hora), int(Ginasios.cfg().lumes.horas), int(Ginasios.cfg().lumes.diaria)]
	var so_texto := not (botoes.has("lutar") or botoes.has("deixar"))
	var p := PecasGinasio.painel(self, Rect2(340, 660, 600, 42) if so_texto else Rect2(16, 652, 440, 58), Color("#150e26", 0.8), Color(1, 1, 1, 0.16), 1)
	PecasGinasio.texto(p, dica, 17 if so_texto else 15, Tema.TEXTO, Rect2(12, 8 if so_texto else 6, p.size.x - 24, 26 if so_texto else 48), 1 if so_texto else 0)


## Criaturas do jogador, contando as caídas e as ocupadas.
func _quantas() -> int:
	return jogador.estabulo.size()


func _grupo_pequeno() -> String:
	var n := int(Ginasios.cfg().batalha.time_max)
	return "Você tem %d de %d criaturas para o grupo. Capture mais para ter reservas quando uma cair." % [_quantas(), n]


## A bandeja de frutas embaixo da arena: as mesmas da captura e o Doce de Ânimo. Tocar numa delas dá na hora; a
## bandeja fica aberta para dar outra.
func _bandeja(tr: Dictionary, g: Dictionary) -> void:
	var m := Ginasios.mistico_de(jogador, g)
	if m == null:
		return
	var p := PecasGinasio.painel(self, Rect2(170, 632, 940, 84), Color("#150e26", 0.94), Ginasios.cor(String(tr.ordem)), 3)
	var frutas: Dictionary = Ginasios.cfg().animo.doces
	var i := 0
	for it in frutas:
		var tem := jogador.inventario.quantidade(it)
		var b := PecasGinasio.botao(p, "", Rect2(12 + i * 210, 8, 202, 68), func():
			if jogador.inventario.quantidade(it) <= 0:  # acabou: o mesmo botão compra 1
				var erro := Mercado.comprar_fruta(jogador, it)
				mudou.emit()
				_avisar("+1 %s. Toque de novo para dar." % Dados.itens[it].nome if erro == "" else erro, erro != "")
				return
			var r := Ginasios.alimentar(jogador, id, g, it)
			mudou.emit()
			if r.ok:
				_comeu = it
				Som.efeito("doce")
				Som.voz_de(m)
			_avisar(r.texto, not r.ok))
		var of := Mercado.fruta_rapida(jogador, it)
		b.disabled = tem <= 0 and Mercado.saldo(jogador, of) < int(of.preco)
		var fig := PecasGinasio.figura(b, "res://arte/itens/%s.png" % it, Rect2(6, 8, 52, 52), it == "doce_animo")
		if tem <= 0:
			fig.modulate = Color(0.45, 0.42, 0.55)
		PecasGinasio.texto(b, String(Dados.itens[it].nome), 14, Color.WHITE if tem > 0 else Tema.TEXTO_SUAVE, Rect2(62, 8, 136, 24), 0, true)
		PecasGinasio.texto(b, "+%d ânimo" % int(frutas[it]), 13, Color("#ffb0d4"), Rect2(62, 36, 84, 22))
		if tem > 0:
			PecasGinasio.texto(b, "x%d" % tem, 17, Tema.OURO, Rect2(140, 33, 54, 26), 2, true)
		else:
			PecasGinasio.figura(b, "res://arte/itens/%s.png" % Mercado.icone_moeda(of), Rect2(134, 38, 18, 18))
			PecasGinasio.texto(b, Rotina.milhar(int(of.preco)), 14, Color("#9fe3ff") if not b.disabled else Color("#ff7b86"), Rect2(150, 36, 46, 22), 2, true)
		botoes["dar_" + it] = b
		i += 1
	botoes["fechar_frutas"] = PecasGinasio.botao(p, "Voltar", Rect2(854, 16, 76, 52), func():
		_doces_para = -1
		_montar.call_deferred(), false, 14)


## A fruta voa da bandeja até a criatura, ela pula e solta corações.
func _comer(b: Control, corpo: Control, lado: float) -> void:
	var it := _comeu
	_comeu = ""
	var fr := PecasGinasio.figura(self, "res://arte/itens/%s.png" % it, Rect2(612, 600, 56, 56), it == "doce_animo")
	fr.z_index = 5
	var boca := b.position + Vector2(lado * 0.5 - 28.0, lado * 0.42)
	var tw := create_tween()
	tw.tween_property(fr, "position", boca, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(fr, "scale", Vector2(0.4, 0.4), 0.28)
	tw.tween_callback(fr.queue_free)
	var y := corpo.position.y
	for i in 2:
		tw.tween_property(corpo, "position:y", y - 22.0, 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(corpo, "position:y", y, 0.12).set_ease(Tween.EASE_IN)
	for i in 5:
		var h := Control.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.position = Vector2(lado * (0.25 + 0.12 * i), lado * 0.45)
		h.modulate.a = 0.0
		h.draw.connect(func(): PecasGinasio.coracao(h, Vector2.ZERO, 9.0 + (i % 3) * 2.0, 1.0))
		b.add_child(h)
		var th := create_tween()
		th.tween_interval(0.28 + i * 0.07)
		th.tween_property(h, "modulate:a", 1.0, 0.08)
		th.tween_property(h, "position", h.position + Vector2((i - 2) * 12.0, -90.0), 0.8).set_ease(Tween.EASE_OUT)
		th.parallel().tween_property(h, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
		th.tween_callback(h.queue_free)


# ================================================================ escolher criaturas

func _escolha(lista: Array, maximo: int, titulo: String, ajuda: String, ok: String) -> EscolhaMisticos:
	var e := EscolhaMisticos.new()
	e.lista = lista
	e.maximo = maximo
	e.titulo = titulo
	e.ajuda = ajuda
	e.texto_ok = ok
	e.cor = Ginasios.cor(Ginasios.ordem(jogador))
	e.cancelou.connect(e.queue_free)
	return e


func escolher_guarda() -> EscolhaMisticos:
	var e := _escolha(Ginasios.candidatas(jogador, id), 1, "Quem fica na torre?", "Ela sai do estábulo enquanto defende. Você pode chamar de volta quando quiser.", "Deixar aqui")
	e.escolheu.connect(func(uids):
		var m := jogador.buscar(String(uids[0]))
		var r := Ginasios.colocar(jogador, id, m)
		e.queue_free()
		mudou.emit()
		if r == "":
			Som.efeito("selo_gravar")
			Som.voz_de(m)
		_avisar(r if r != "" else "%s agora defende a Torre %s!" % [m.nome_exibido(), Ginasios.info(id).nome], r != ""))
	add_child(e)
	return e


## Com criaturas caídas, pergunta antes se quer levantar. Só depois monta o grupo.
func _preparar_luta() -> void:
	janela = JanelaReanimar.pedir(self, jogador, jogador.caidas().filter(func(m): return jogador.onde_esta(m.uid) == ""), func():
		mudou.emit()
		escolher_time(), escolher_time)
	if janela == null:
		escolher_time()


## Quem pode lutar: tudo que não está ocupado nem caído. O melhor time contra estas guardiãs já vem marcado (TimeIdeal).
func escolher_time() -> EscolhaMisticos:
	var livres: Array = jogador.estabulo.filter(func(m): return jogador.onde_esta(m.uid) == "" and not m.caido())
	livres.sort_custom(func(a, b): return a.pm() > b.pm())
	var n := int(Ginasios.cfg().batalha.time_max)
	var e := _escolha(livres, n, "Seu grupo para o ginásio", "", "Lutar")
	e.guardas = Ginasios.guardas_da_luta(jogador, id)
	if _quantas() < n:
		e.ajuda = _grupo_pequeno()
	e.escolheu.connect(func(uids):
		e.queue_free()
		lutar.emit(uids))
	add_child(e)
	return e
