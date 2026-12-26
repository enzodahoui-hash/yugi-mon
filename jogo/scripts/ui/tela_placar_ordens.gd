class_name TelaPlacarOrdens
extends Control
## Placar das Ordens (F9): a tabela da semana, o que você já fez pela sua cor, os prêmios e quem tomou as suas torres.

signal ir_ate(id: String)

var jogador: Jogador
var mapa_id := ""
var botoes := {}  # testes


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var minha := Ginasios.ordem(jogador)
	var t := Ginasios.agora()
	PecasGinasio.fundo(self, Ginasios.cor(minha))
	PecasGinasio.texto(self, "Placar das Ordens", 34, Tema.OURO, Rect2(30, 14, 600, 44), 0, true)
	var falta := Eventos._segunda(t) + 7 * 86400 - t
	PecasGinasio.texto(self, "Cada torre vale 1 ponto por hora para a Ordem que a segura. A semana fecha no domingo à noite, em %s." % (
		"%d dias" % ceili(falta / 86400.0) if falta > 86400 else Ginasios.tempo_curto(falta)), 15, Tema.TEXTO_SUAVE, Rect2(32, 58, 1080, 24))
	_tabela(minha, t)
	_ajuda(t)
	_recados(t)


func _tabela(minha: String, t: int) -> void:
	var l := PlacarOrdens.tabela(jogador, t)
	var maior := maxf(1.0, float(l[0].pontos))
	for i in l.size():
		var x: Dictionary = l[i]
		var cor := Ginasios.cor(String(x.ordem))
		var eu: bool = String(x.ordem) == minha
		var p := PecasGinasio.painel(self, Rect2(30, 92 + i * 78, 700, 72), Color("#1d1430").lerp(cor, 0.3 if eu else 0.14), Tema.OURO if eu else Color(cor, 0.7), 3 if eu else 1)
		PecasGinasio.texto(p, "%dº" % (i + 1), 24, Tema.OURO if i < 3 else Tema.TEXTO_SUAVE, Rect2(10, 18, 46, 34), 1, true)
		PecasGinasio.figura(p, "res://arte/mapa/torre_%s_hd.png" % x.ordem, Rect2(60, 3, 48, 66))
		PecasGinasio.texto(p, Ginasios.nome_ordem(String(x.ordem)) + ("  (você)" if eu else ""), 18, Color.WHITE, Rect2(122, 8, 320, 28), 0, true)
		PecasGinasio.texto(p, "%d torre%s agora" % [int(x.torres), "" if int(x.torres) == 1 else "s"], 15, Tema.TEXTO_SUAVE, Rect2(430, 11, 130, 24), 2)
		PecasGinasio.texto(p, "%s pontos" % Rotina.milhar(int(x.pontos)), 17, Ginasios.cor_clara(String(x.ordem)), Rect2(564, 9, 124, 26), 2, true)
		PecasGinasio.barra(p, Rect2(122, 45, 566, 13), float(x.pontos) / maior, cor.lightened(0.15))


func _ajuda(t: int) -> void:
	var c := PlacarOrdens.cfg()
	var m := PlacarOrdens.meu(jogador, t)
	var dei := PlacarOrdens.ajuda_de(m)
	var p := PecasGinasio.painel(self, Rect2(750, 92, 500, 228), Color("#1d1430"), Color("#dca23a"), 2)
	PecasGinasio.texto(p, "O que você fez nesta semana", 18, Tema.OURO, Rect2(16, 8, 300, 28), 0, true)
	PecasGinasio.texto(p, "%d pontos" % dei, 20, Color("#ffe27a"), Rect2(320, 7, 164, 30), 2, true)
	var ls := [["Torres derrubadas", "%d × %d" % [int(m.torres), int(c.por_torre)]], ["Ataques segurados", "%d × %d" % [int(m.defesas), int(c.por_defesa)]],
		["Horas com a sua criatura", "%d × %d" % [int(m.horas), int(c.por_hora)]]]
	for i in ls.size():
		PecasGinasio.texto(p, ls[i][0], 15, Tema.TEXTO, Rect2(16, 42 + i * 25, 300, 24))
		PecasGinasio.texto(p, ls[i][1], 15, Tema.TEXTO, Rect2(320, 42 + i * 25, 164, 24), 2, true)
	var minimo := int(c.ajuda_min)
	PecasGinasio.texto(p, "Prêmio garantido se a sua Ordem ficar entre as três" if dei >= minimo else "Faltam %d pontos seus para valer o prêmio" % (minimo - dei), 15,
		Color("#b8ffb0") if dei >= minimo else Color("#ffd27a"), Rect2(16, 122, 468, 24), 0, true)
	for i in (c.premios as Array).size():
		var q := PecasGinasio.painel(p, Rect2(16 + i * 158, 152, 150, 62), Color("#100c22"), Tema.OURO if PlacarOrdens.lugar(jogador, t) == i + 1 else Color(1, 1, 1, 0.15), 2)
		PecasGinasio.figura(q, "res://arte/itens/lume.png", Rect2(8, 10, 42, 42))
		PecasGinasio.texto(q, "%dº lugar" % (i + 1), 13, Tema.TEXTO_SUAVE, Rect2(56, 7, 90, 20))
		PecasGinasio.texto(q, "%d Lumes" % int(c.premios[i]), 16, Color("#ffe27a"), Rect2(56, 28, 92, 26), 0, true)
	var u: Dictionary = PlacarOrdens.estado(jogador).ult
	if not u.is_empty():
		PecasGinasio.texto(self, "Semana passada: %s, com %s pontos. A sua ficou em %dº%s." % [Ginasios.nome_ordem(String(u.ordem)), Rotina.milhar(int(u.pontos)), int(u.lugar),
			" e você recebeu %d Lumes" % int(u.lumes) if int(u.lumes) > 0 else ""], 14, Tema.TEXTO_SUAVE, Rect2(30, 644, 900, 24))


func _recados(t: int) -> void:
	PecasGinasio.texto(self, "Quem tomou as suas torres", 19, Tema.TEXTO, Rect2(752, 332, 490, 28), 0, true)
	PecasGinasio.texto(self, "Retome em até %d horas: 50%% mais Lumes na torre e na guarda." % int(PlacarOrdens.cfg().retomar_h), 14, Tema.TEXTO_SUAVE, Rect2(752, 360, 490, 22))
	var l := PlacarOrdens.recados(jogador, t)
	if l.is_empty():
		PecasGinasio.texto(self, "Ninguém, por enquanto.", 15, Tema.TEXTO_SUAVE, Rect2(752, 396, 490, 24))
	for i in mini(3, l.size()):
		var id := String(l[i][0])
		var r: Dictionary = l[i][1]
		var cor := Ginasios.cor(String(r.ordem))
		var p := PecasGinasio.painel(self, Rect2(750, 390 + i * 84, 500, 78), Color("#1d1430").lerp(cor, 0.16), cor, 2)
		PecasGinasio.texto(p, "%s, da %s" % [r.mago, Ginasios.nome_ordem(String(r.ordem))], 16, Color.WHITE, Rect2(14, 5, 340, 24), 0, true)
		var f := PecasGinasio.texto(p, "“%s”" % r.fala, 14, Ginasios.cor_clara(String(r.ordem)), Rect2(14, 28, 366, 44))
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var aqui: bool = String(Ginasios.info(id).mapa) == mapa_id
		PecasGinasio.texto(p, "ainda " + Ginasios.tempo_curto(PlacarOrdens.falta(r, t)), 13, Color("#ffd27a"), Rect2(384, 4, 104, 20), 1)
		if aqui:
			botoes["ir_" + id] = PecasGinasio.botao(p, "Ir até lá", Rect2(386, 28, 102, 40), func(): ir_ate.emit(id), true, 14)
		else:
			var lb := PecasGinasio.texto(p, "Torre %s, %s" % [Ginasios.info(id).nome, Rastreio.nome_reino(String(Ginasios.info(id).mapa))], 12, Tema.TEXTO_SUAVE, Rect2(384, 26, 104, 48), 1)
			lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
