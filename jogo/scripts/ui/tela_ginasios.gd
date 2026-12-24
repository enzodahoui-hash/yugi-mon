class_name TelaGinasios
extends Control
## Seus ginásios: Lumes, guardiãs que estão longe (com ânimo, PM, recompensa e doce) e as torres deste reino.

signal mudou
signal ir_ate(id: String)
signal montarias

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
	botoes["montarias"] = PecasGinasio.botao(self, "Gastar em montarias", Rect2(620, 28, 224, 48), func(): montarias.emit(), true, 16)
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
	PecasGinasio.texto(self, "Guardiãs em serviço  %d/%d" % [l.size(), int(Ginasios.cfg().max_guardias)], 19, Tema.TEXTO, Rect2(30, 100, 500, 28), 0, true)
	for i in int(Ginasios.cfg().max_guardias):
		var r := Rect2(30, 132 + i * 92, 700, 84)
		if i >= l.size():
			var v := PecasGinasio.painel(self, r, Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.14), 1)
			PecasGinasio.texto(v, "Vença uma torre e deixe uma criatura nela" if i == l.size() else "", 16, Color(1, 1, 1, 0.4), Rect2(0, 29, 700, 26), 1)
			continue
		var id := String(l[i][0])
		var g: Dictionary = l[i][1]
		var tr := Ginasios.torre(jogador, id)
		var m := jogador.buscar(String(g.uid))
		if m == null:
			continue
		var inf := Ginasios.info(id)
		var p := PecasGinasio.painel(self, r, Color("#1d1430").lerp(Ginasios.cor(String(tr.ordem)), 0.18), Ginasios.cor(String(tr.ordem)), 2)
		PecasGinasio.criatura(p, m, Rect2(8, 5, 74, 74))
		PecasGinasio.texto(p, m.nome_exibido(), 18, Color.WHITE, Rect2(92, 8, 210, 26), 0, true)
		PecasGinasio.texto(p, "Torre %s" % inf.nome, 14, Tema.TEXTO_SUAVE, Rect2(92, 33, 220, 22))
		PecasGinasio.texto(p, "há %s" % PecasGinasio.horas(maxi(0, Ginasios.agora() - int(g.desde))), 14, Tema.TEXTO_SUAVE, Rect2(92, 54, 220, 22))
		var a := Ginasios.animo_agora(tr, g)
		PecasGinasio.texto(p, "PM %d de %d" % [Ginasios.pm_agora(jogador, tr, g), m.pm()], 17, Color.WHITE, Rect2(318, 8, 200, 26), 0, true)
		PecasGinasio.barra(p, Rect2(318, 38, 176, 14), a / 100.0, PecasGinasio.cor_animo(a))
		var lb := PecasGinasio.texto(p, _falta(g), 13, Color("#ffe27a"), Rect2(318, 57, 190, 22))
		_relogios.append([lb, _falta.bind(g)])
		var tem := jogador.inventario.quantidade("doce_animo")
		var b := PecasGinasio.botao(p, "Doce (%d)" % tem, Rect2(506, 20, 90, 44), func():
			var x := Ginasios.alimentar(jogador, id, g, "doce_animo")
			mudou.emit()
			_avisar(x.texto, not x.ok), false, 14)
		b.disabled = tem <= 0
		botoes["doce_" + id] = b
		botoes["chamar_" + id] = PecasGinasio.botao(p, "Chamar", Rect2(602, 20, 88, 44), func():
			janela = JanelaSim.pedir(self, "Chamar %s de volta?" % m.nome_exibido(), Ginasios.texto_chamar(jogador, id), "Chamar", func():
				var pago := Ginasios.recolher(jogador, id)
				mudou.emit()
				_avisar("%s voltou para casa. %s" % [m.nome_exibido(), pago], false)), false, 14)
	PecasGinasio.texto(self, "5 horas de guarda: recompensa do dia, %d Lumes e doces. As horas contam com o jogo fechado." % int(Ginasios.cfg().lumes.diaria), 15, Tema.TEXTO_SUAVE, Rect2(30, 598, 700, 24))
	PecasGinasio.texto(self, "O ânimo cai %d por hora e o PM cai junto. Doces e frutas devolvem." % int(Ginasios.cfg().animo.por_hora), 15, Tema.TEXTO_SUAVE, Rect2(30, 622, 700, 24))


func _falta(g: Dictionary) -> String:
	var s := Ginasios.falta_recompensa(g)
	return "Recompensa de hoje já saiu" if s <= 0 else "Recompensa em %s" % PecasGinasio.relogio(s)


func _do_reino() -> void:
	var ts := Ginasios.torres_do_mapa(mapa.id) if mapa and mapa.exterior else []
	PecasGinasio.texto(self, "Torres deste reino", 19, Tema.TEXTO, Rect2(760, 100, 480, 28), 0, true)
	if ts.is_empty():
		PecasGinasio.texto(self, "Saia para a rua: cada reino tem 4 ou 5 torres.", 16, Tema.TEXTO_SUAVE, Rect2(760, 140, 480, 60))
	for i in ts.size():
		var id := String(ts[i].id)
		var tr := Ginasios.torre(jogador, id)
		var cor := Ginasios.cor(String(tr.ordem))
		var p := PecasGinasio.painel(self, Rect2(760, 132 + i * 92, 490, 84), Color("#1d1430").lerp(cor, 0.18), cor, 2)
		PecasGinasio.figura(p, "res://arte/mapa/torre_%s_hd.png" % (String(tr.ordem) if String(tr.ordem) != "" else "livre"), Rect2(8, 3, 54, 78))
		PecasGinasio.texto(p, "Torre %s" % ts[i].nome, 16, Color.WHITE, Rect2(72, 8, 270, 24), 0, true)
		PecasGinasio.texto(p, "%s  ·  %d guardiã%s" % [Ginasios.nome_ordem(String(tr.ordem)), tr.guardas.size(), "s" if tr.guardas.size() != 1 else ""], 14, Tema.TEXTO_SUAVE, Rect2(72, 32, 280, 22))
		var f := Raids.na_torre(jogador, mapa.id, id)
		if not f.is_empty():
			var ab := Raids.aberta(f)
			PecasGinasio.texto(p, "Raid %s %s" % ["★".repeat(int(f.estrelas)), "aberta" if ab else "no casulo"], 14, Color("#ffb08a"), Rect2(72, 54, 280, 22))
		botoes["ir_" + id] = PecasGinasio.botao(p, "Ir até lá", Rect2(370, 20, 110, 44), func(): ir_ate.emit(id), false, 15)


func _avisar(t: String, ruim: bool) -> void:
	_msg = t
	_ruim = ruim
	Som.efeito("ui_erro" if ruim else "doce")
	_montar.call_deferred()
