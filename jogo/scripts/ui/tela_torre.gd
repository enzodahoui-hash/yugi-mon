class_name TelaTorre
extends Control
## Uma Torre (ginásio de rua): quem domina, as guardiãs com o PM e o ânimo de agora, a raid que estiver em cima, e os
## botões de lutar, deixar criatura, dar doce e chamar de volta. Regras em core/ginasios.gd.

signal mudou
signal lutar(uids: Array)
signal enfrentar_raid(f: Dictionary)

var jogador: Jogador
var id := ""
var mapa_id := ""
var botoes := {}  # testes
var _msg := ""
var _ruim := false
var _doces_para := -1
var _ate := 1.0
var _relogios: Array = []  # [Label, Callable -> String]
var _raid_aberta := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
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
	PecasGinasio.texto(self, "Torre %s" % Ginasios.info(id).nome, 32, Tema.OURO, Rect2(30, 18, 460, 44), 0, true)
	var faixa := PecasGinasio.painel(self, Rect2(30, 66, 300, 36), Color("#1d1430").lerp(cor, 0.45), cor, 2, 18)
	if o != "":
		PecasGinasio.figura(faixa, "res://arte/itens/tipo_%s.png" % o, Rect2(6, 3, 30, 30), false)
	PecasGinasio.texto(faixa, Ginasios.nome_ordem(o) + ("  (a sua)" if o == minha and o != "" else ""), 17, Color.WHITE, Rect2(44, 5, 250, 26), 0, true)
	var f := Raids.na_torre(jogador, mapa_id, id)
	_raid_aberta = not f.is_empty() and Raids.aberta(f)
	PecasGinasio.torre(self, jogador, tr, Vector2(230, 668), 2.0, _ordem_vista)
	if _ordem_vista != "-" and _ordem_vista != o:
		Som.efeito("conquista" if o == minha else "veio_quebra")
	_ordem_vista = o
	_guardas(tr, minha)
	if not f.is_empty():
		_raid(f)
	_acoes(tr, minha)
	if _msg != "":
		PecasGinasio.texto(self, _msg, 17, Color("#ffb0a8") if _ruim else Color("#b8ffb0"), Rect2(470, 676, 640, 28), 1, true)
	if _doces_para >= 0 and _doces_para < tr.guardas.size():
		_janela_doces(tr, tr.guardas[_doces_para])
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _avisar(t: String, ruim := false) -> void:
	_msg = t
	_ruim = ruim
	Som.efeito("ui_erro" if ruim else "ui_clique")
	_montar.call_deferred()


func _guardas(tr: Dictionary, minha: String) -> void:
	PecasGinasio.texto(self, "Guardiãs  %d/%d" % [tr.guardas.size(), int(Ginasios.cfg().vagas)], 20, Tema.TEXTO, Rect2(470, 22, 400, 28), 0, true)
	for i in int(Ginasios.cfg().vagas):
		var r := Rect2(470, 56 + i * 90, 780, 82)
		if i >= tr.guardas.size():
			var v := PecasGinasio.painel(self, r, Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.14), 1)
			PecasGinasio.texto(v, "Vaga livre", 16, Color(1, 1, 1, 0.35), Rect2(0, 28, 780, 26), 1)
			continue
		var g: Dictionary = tr.guardas[i]
		var m := Ginasios.mistico_de(jogador, g)
		if m == null:
			continue
		var eh_minha := String(g.uid) != ""
		var c := Ginasios.cor(String(tr.ordem))
		var p := PecasGinasio.painel(self, r, Color("#1d1430").lerp(c, 0.22 if eh_minha else 0.10), Tema.OURO if eh_minha else c, 3 if eh_minha else 1)
		PecasGinasio.criatura(p, m, Rect2(8, 4, 74, 74))
		PecasGinasio.texto(p, m.nome_exibido(), 18, Color.WHITE, Rect2(92, 8, 230, 26), 0, true)
		PecasGinasio.texto(p, "Sua guardiã" if eh_minha else "de %s" % g.mago, 14, Tema.OURO if eh_minha else Tema.TEXTO_SUAVE, Rect2(92, 32, 200, 22))
		for k in m.elementos.size():
			PecasGinasio.figura(p, "res://arte/itens/tipo_%s.png" % m.elementos[k], Rect2(92 + k * 26, 54, 22, 22), false)
		PecasGinasio.texto(p, "Nv %d" % m.nivel, 14, Tema.TEXTO_SUAVE, Rect2(150, 55, 70, 20))
		var a := Ginasios.animo_agora(tr, g)
		var pm := Ginasios.pm_agora(jogador, tr, g)
		var rival := String(tr.ordem) != minha  # o PM de quem você vai enfrentar não aparece antes (pedido do dono)
		if not rival:
			PecasGinasio.texto(p, "PM %d" % pm, 22, Color.WHITE, Rect2(330, 8, 130, 30), 0, true)
		if not rival and pm < m.pm():
			PecasGinasio.texto(p, "cheia: %d" % m.pm(), 13, Tema.TEXTO_SUAVE, Rect2(462, 16, 110, 20))
		PecasGinasio.barra(p, Rect2(330, 44 - (14 if rival else 0), 210, 14), a / 100.0, PecasGinasio.cor_animo(a))
		PecasGinasio.texto(p, "Ânimo %d%%" % roundi(a), 13, Tema.TEXTO_SUAVE, Rect2(330, 59 - (14 if rival else 0), 210, 20))
		if String(tr.ordem) == minha:
			var b := PecasGinasio.botao(p, "Doce", Rect2(556, 8, 100, 40), func():
				_doces_para = i
				_montar.call_deferred(), false, 16)
			botoes["doce_%d" % i] = b
		if eh_minha:
			botoes["voltar"] = PecasGinasio.botao(p, "Chamar", Rect2(664, 8, 106, 40), func():
				Ginasios.recolher(jogador, id)
				mudou.emit()
				_avisar("%s voltou para casa." % m.nome_exibido()), false, 16)
			var l := PecasGinasio.texto(p, _falta(g), 13, Color("#ffe27a"), Rect2(556, 54, 218, 22))
			_relogios.append([l, _falta.bind(g)])


func _falta(g: Dictionary) -> String:
	var s := Ginasios.falta_recompensa(g)
	return "Recompensa de hoje já saiu" if s <= 0 else "Recompensa em %s" % PecasGinasio.relogio(s)


func _raid(f: Dictionary) -> void:
	var est := int(f.estrelas)
	var aberta := Raids.aberta(f)
	var p := PecasGinasio.painel(self, Rect2(470, 512, 780, 82), Color("#3a1030") if aberta else Color("#2a1548"), Color("#ff8a4a") if aberta else Color("#ff6fae"), 3)
	if aberta:
		var m := Mistico.criar(String(f.chefe), 30, RandomNumberGenerator.new())
		PecasGinasio.criatura(p, m, Rect2(8, 4, 74, 74))
	else:
		PecasGinasio.figura(p, "res://arte/mapa/casulo_%d_hd.png" % GinasiosUI.casulo_de(est), Rect2(8, 4, 74, 74))
	PecasGinasio.texto(p, "Raid %s" % "★".repeat(est), 20, Tema.OURO, Rect2(92, 8, 300, 28), 0, true)
	PecasGinasio.texto(p, "%s gigante" % Dados.especies[f.chefe].nome if aberta else "O chefe ainda está no casulo", 16, Color.WHITE, Rect2(92, 34, 330, 24))
	var t := func() -> String:
		return "Vai embora em %s" % PecasGinasio.relogio(maxi(0, int(f.expira) - Raids.agora())) if aberta else "Abre em %s" % PecasGinasio.relogio(maxi(0, int(f.abre) - Raids.agora()))
	_relogios.append([PecasGinasio.texto(p, t.call(), 15, Color("#ffc08a") if aberta else Color("#ffb0d4"), Rect2(92, 56, 330, 22)), t])
	if aberta:
		botoes["raid"] = PecasGinasio.botao(p, "Enfrentar o chefe", Rect2(540, 16, 226, 50), func(): enfrentar_raid.emit(f), true, 18)


func _acoes(tr: Dictionary, minha: String) -> void:
	var y := 606.0
	if not Ginasios.liberado(jogador):
		PecasGinasio.texto(self, "Os ginásios abrem no nível de mago %d. Você está no %d." % [int(Ginasios.cfg().nivel_min), jogador.nivel], 18, Tema.TEXTO, Rect2(470, y + 14, 780, 30), 1)
		return
	if String(tr.ordem) != "" and String(tr.ordem) != minha:
		botoes["lutar"] = PecasGinasio.botao(self, "Lutar contra as guardiãs", Rect2(470, y, 340, 60), escolher_time, true, 20)
		PecasGinasio.texto(self, "Cada derrota tira %d de ânimo; sem ânimo, a torre cai. Vencendo, uma delas pode vir com você." % int(Ginasios.cfg().animo.por_derrota), 15, Tema.TEXTO_SUAVE, Rect2(826, y + 2, 424, 60))
		return
	var porque := Ginasios.motivo_torre(jogador, id)
	if porque == "":
		botoes["deixar"] = PecasGinasio.botao(self, "Deixar uma criatura", Rect2(470, y, 340, 60), escolher_guarda, true, 20)
		PecasGinasio.texto(self, "Ela fica aqui defendendo. Com %d horas de guarda sai a recompensa do dia: %d Lumes e doces." % [int(Ginasios.cfg().lumes.horas), int(Ginasios.cfg().lumes.diaria)], 15, Tema.TEXTO_SUAVE, Rect2(826, y + 2, 424, 60))
	else:
		PecasGinasio.texto(self, porque, 18, Tema.TEXTO, Rect2(470, y + 14, 780, 30), 1)


func _janela_doces(tr: Dictionary, g: Dictionary) -> void:
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.01, 0.05, 0.72)
	veu.size = Vector2(1280, 720)
	add_child(veu)
	var m := Ginasios.mistico_de(jogador, g)
	var p := PecasGinasio.painel(veu, Rect2(300, 180, 680, 330), Color("#1d1430"), Ginasios.cor(String(tr.ordem)), 3)
	PecasGinasio.texto(p, "Dar um doce para %s" % m.nome_exibido(), 24, Tema.OURO, Rect2(24, 16, 632, 34), 1, true)
	PecasGinasio.texto(p, "Ânimo %d%%  ·  PM %d de %d" % [roundi(Ginasios.animo_agora(tr, g)), Ginasios.pm_agora(jogador, tr, g), m.pm()], 17, Color.WHITE, Rect2(24, 52, 632, 26), 1)
	var i := 0
	for it in Ginasios.cfg().animo.doces:
		var tem := jogador.inventario.quantidade(it)
		var b := PecasGinasio.botao(p, "", Rect2(24 + i * 160, 92, 150, 160), func():
			var r := Ginasios.alimentar(jogador, id, g, it)
			mudou.emit()
			if r.ok:
				Som.efeito("doce")
			_avisar(r.texto, not r.ok))
		b.disabled = tem <= 0
		PecasGinasio.figura(b, "res://arte/itens/%s.png" % it, Rect2(43, 10, 64, 64), it == "doce_animo")
		PecasGinasio.texto(b, String(Dados.itens[it].nome), 14, Color.WHITE, Rect2(4, 78, 142, 40), 1)
		PecasGinasio.texto(b, "+%d  ·  tem %d" % [int(Ginasios.cfg().animo.doces[it]), tem], 14, Tema.OURO if tem > 0 else Tema.TEXTO_SUAVE, Rect2(4, 128, 142, 22), 1)
		botoes["dar_" + it] = b
		i += 1
	PecasGinasio.botao(p, "Pronto", Rect2(250, 266, 180, 48), func():
		_doces_para = -1
		_montar.call_deferred())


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
	var e := _escolha(Ginasios.candidatas(jogador), 1, "Quem fica na torre?", "Ela sai do estábulo enquanto defende. Você pode chamar de volta quando quiser.", "Deixar aqui")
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


## Quem pode lutar: tudo que não está ocupado. As mais fortes já vêm marcadas.
func escolher_time() -> EscolhaMisticos:
	var livres: Array = jogador.estabulo.filter(func(m): return jogador.onde_esta(m.uid) == "")
	livres.sort_custom(func(a, b): return a.pm() > b.pm())
	var n := int(Ginasios.cfg().batalha.time_max)
	var e := _escolha(livres, n, "Seu grupo para o ginásio", "Até %d criaturas, uma por vez, todas com a vida cheia. As mais fortes já vêm marcadas. Dá para trocar no meio da luta." % n, "Lutar")
	e.escolhidos = livres.slice(0, n).map(func(m): return m.uid)
	e.escolheu.connect(func(uids):
		e.queue_free()
		lutar.emit(uids))
	add_child(e)
	return e
