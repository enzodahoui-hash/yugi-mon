class_name TelaGinasios
extends Control
## Seus ginásios: Lumes, guardiãs que estão longe, as torres deste reino, o rush do dia e o que aconteceu.

signal mudou
signal ir_ate(id: String)
signal montarias
signal placar

var jogador: Jogador
var mapa: Mapa
var pos := Vector2i.ZERO
var janela: JanelaSim  # testes
var botoes := {}  # testes
var _msg := ""
var _ruim := false
var _ate := 1.0
var _relogios: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _process(dt: float) -> void:
	_ate -= dt
	if _ate <= 0.0:
		_ate = 1.0
		for r in _relogios:
			if is_instance_valid(r[0]):
				r[0].text = r[1].call()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes = {}
	_relogios = []
	var o := Ginasios.ordem(jogador)
	var cor := Ginasios.cor(o)
	PecasGinasio.fundo(self, cor)
	PecasGinasio.texto(self, "Seus ginásios", 34, Tema.OURO, Rect2(30, 16, 500, 44), 0, true)
	PecasGinasio.texto(self, Ginasios.nome_ordem(o), 18, Ginasios.cor_clara(o), Rect2(32, 60, 400, 26), 0, true)
	var pl := PecasGinasio.painel(self, Rect2(860, 16, 390, 70), Color("#1d1430"), Color("#dca23a"), 2)
	PecasGinasio.figura(pl, "res://arte/itens/lume.png", Rect2(12, 7, 56, 56))
	PecasGinasio.texto(pl, "%d Lumes" % Ginasios.lumes(jogador), 24, Color("#ffe27a"), Rect2(80, 8, 290, 32), 0, true)
	PecasGinasio.texto(pl, "Hoje: %d de %d" % [Ginasios.lumes_hoje(jogador), Ginasios.limite_dia(jogador)], 15, Tema.TEXTO_SUAVE, Rect2(80, 40, 290, 22))
	botoes["montarias"] = PecasGinasio.botao(self, "Gastar Lumes", Rect2(620, 28, 224, 48), func(): montarias.emit(), true, 16)
	botoes["placar"] = PecasGinasio.botao(self, "Placar das Ordens (%dº)" % PlacarOrdens.lugar(jogador), Rect2(366, 28, 240, 48), func(): placar.emit(), false, 16)
	_minhas()
	_do_reino()
	if _msg != "":
		PecasGinasio.texto(self, _msg, 17, Color("#ffb0a8") if _ruim else Color("#b8ffb0"), Rect2(30, 676, 1060, 28), 0, true)
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _minhas() -> void:
	var l := Ginasios.minhas(jogador)
	var maximo := int(Ginasios.cfg().max_guardias)
	PecasGinasio.texto(self, "Guardiãs em serviço  %d/%d" % [l.size(), maximo], 19, Tema.TEXTO, Rect2(30, 96, 500, 28), 0, true)
	for i in maximo:
		var r := Rect2(30, 126 + i * 63, 720, 58)
		if i >= l.size():
			var v := PecasGinasio.painel(self, r, Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.14), 1)
			PecasGinasio.texto(v, "Vença uma torre e deixe uma criatura nela" if i == l.size() else "", 15, Color(1, 1, 1, 0.45), Rect2(0, 17, 720, 24), 1)
			continue
		var id := String(l[i][0])
		var g: Dictionary = l[i][1]
		var tr := Ginasios.torre(jogador, id)
		var m := jogador.buscar(String(g.uid))
		if m == null:
			continue
		var p := PecasGinasio.painel(self, r, Color("#1d1430").lerp(Ginasios.cor(String(tr.ordem)), 0.18), Ginasios.cor(String(tr.ordem)), 2)
		PecasGinasio.criatura(p, m, Rect2(6, 3, 52, 52))
		PecasGinasio.texto(p, m.nome_exibido(), 16, Color.WHITE, Rect2(66, 6, 190, 24), 0, true)
		PecasGinasio.texto(p, "Torre %s" % Ginasios.info(id).nome, 13, Tema.TEXTO_SUAVE, Rect2(66, 30, 200, 20))
		var a := Ginasios.animo_agora(tr, g)
		PecasGinasio.texto(p, "PM %d" % Ginasios.pm_agora(jogador, tr, g), 15, Color.WHITE, Rect2(272, 6, 90, 22), 0, true)
		PecasGinasio.barra(p, Rect2(272, 34, 104, 12), a / 100.0, PecasGinasio.cor_animo(a))
		var d := int(g.get("defesas", 0))
		PecasGinasio.texto(p, "%s%s" % [Ginasios.tempo_curto(Ginasios.agora() - int(g.desde)), "  ·  segurou %d" % d if d > 0 else ""], 13, Tema.TEXTO_SUAVE, Rect2(390, 7, 140, 20))
		_relogios.append([PecasGinasio.texto(p, _traz(g), 14, Color("#ffe27a"), Rect2(390, 29, 140, 22), 0, true), _traz.bind(g)])
		var tem := jogador.inventario.quantidade("doce_animo")
		var b := PecasGinasio.botao(p, "Doce (%d)" % tem, Rect2(532, 9, 88, 40), func():
			var x := Ginasios.alimentar(jogador, id, g, "doce_animo")
			mudou.emit()
			_avisar(x.texto, not x.ok), false, 14)
		b.disabled = tem <= 0
		botoes["doce_" + id] = b
		botoes["chamar_" + id] = PecasGinasio.botao(p, "Chamar", Rect2(626, 9, 86, 40), func():
			janela = JanelaSim.pedir(self, "Chamar %s de volta?" % m.nome_exibido(), Ginasios.texto_chamar(jogador, id), "Chamar", func():
				var pago := Ginasios.recolher(jogador, id)
				mudou.emit()
				_avisar("%s voltou para casa. %s" % [m.nome_exibido(), pago], false)), false, 14)
	PecasGinasio.texto(self, "Os rivais atacam a cada poucos minutos, até com o jogo fechado. Quem cai volta com os Lumes que juntou.", 14, Tema.TEXTO_SUAVE, Rect2(30, 632, 730, 22))


func _traz(g: Dictionary) -> String:
	return "Traz %d Lumes" % Ginasios.lumes_ao_voltar(jogador, g)


func _do_reino() -> void:
	var ts := Ginasios.torres_do_mapa(mapa.id) if mapa and mapa.exterior else []
	PecasGinasio.texto(self, "Torres deste reino", 19, Tema.TEXTO, Rect2(770, 96, 480, 28), 0, true)
	if ts.is_empty():
		PecasGinasio.texto(self, "Saia para a rua: cada reino tem 4 ou 5 torres.", 16, Tema.TEXTO_SUAVE, Rect2(770, 136, 480, 60))
	for i in ts.size():
		var id := String(ts[i].id)
		var tr := Ginasios.torre(jogador, id)
		var cor := Ginasios.cor(String(tr.ordem))
		var p := PecasGinasio.painel(self, Rect2(770, 126 + i * 56, 480, 51), Color("#1d1430").lerp(cor, 0.18), cor, 2)
		PecasGinasio.figura(p, "res://arte/mapa/torre_%s_hd.png" % (String(tr.ordem) if String(tr.ordem) != "" else "livre"), Rect2(8, 2, 34, 47))
		PecasGinasio.texto(p, "Torre %s" % ts[i].nome, 15, Color.WHITE, Rect2(52, 4, 300, 22), 0, true)
		var txt := "%s  ·  %d guardiã%s" % [Ginasios.nome_ordem(String(tr.ordem)), tr.guardas.size(), "s" if tr.guardas.size() != 1 else ""]
		var f := Raids.na_torre(jogador, mapa.id, id)
		if not f.is_empty():
			txt += "  ·  Raid %s" % Raids.rotulo(f)
		PecasGinasio.texto(p, txt, 13, Color("#ffb08a") if not f.is_empty() else Tema.TEXTO_SUAVE, Rect2(52, 26, 310, 20))
		botoes["ir_" + id] = PecasGinasio.botao(p, "Ir até lá", Rect2(370, 4, 102, 40), func(): ir_ate.emit(id), false, 14)
	_rush()
	_historico()


## Torres derrubadas hoje e o próximo prêmio.
func _rush() -> void:
	var n := Ginasios.rush_hoje(jogador)
	var prox := Ginasios.proximo_rush(jogador)
	var p := PecasGinasio.painel(self, Rect2(770, 412, 480, 78), Color("#3a1c10"), Color("#ffb34d"), 2)
	PecasGinasio.texto(p, "Rush de hoje: %d torre%s" % [n, "" if n == 1 else "s"], 17, Color("#ffd27a"), Rect2(14, 6, 260, 26), 0, true)
	if prox.is_empty():
		PecasGinasio.texto(p, "Todos os prêmios de hoje são seus!", 15, Color("#b8ffb0"), Rect2(14, 40, 450, 24))
		return
	PecasGinasio.texto(p, "Próximo prêmio: %d" % int(prox.torres), 14, Tema.TEXTO_SUAVE, Rect2(290, 9, 176, 22), 2)
	PecasGinasio.barra(p, Rect2(14, 34, 452, 12), float(n) / float(prox.torres), Color("#ffb34d"))
	PecasGinasio.texto(p, "%d Lumes, %s" % [int(prox.lumes), Rotina.texto_itens(prox.itens)], 14, Color.WHITE, Rect2(14, 50, 452, 22))


## O que aconteceu nas suas torres.
func _historico() -> void:
	PecasGinasio.texto(self, "O que aconteceu", 17, Tema.TEXTO, Rect2(770, 496, 300, 26), 0, true)
	var h: Array = Ginasios.estado(jogador).historico
	if h.is_empty():
		PecasGinasio.texto(self, "Deixe uma criatura numa torre. Os avisos dela aparecem aqui.", 14, Tema.TEXTO_SUAVE, Rect2(770, 526, 480, 24))
	for i in mini(5, h.size()):
		PecasGinasio.texto(self, "há " + Ginasios.tempo_curto(Ginasios.agora() - int(h[i][0])), 13, Tema.TEXTO_SUAVE, Rect2(770, 524 + i * 23, 80, 22))
		var l := PecasGinasio.texto(self, String(h[i][1]), 14, Color("#b8ffb0") if h[i][2] else Color("#ffb0a8"), Rect2(852, 523 + i * 23, 398, 22))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true


func _avisar(t: String, ruim: bool) -> void:
	_msg = t
	_ruim = ruim
	Som.efeito("ui_erro" if ruim else "doce")
	_montar.call_deferred()
