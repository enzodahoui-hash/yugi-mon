class_name TelaEnigmaDuelo
extends Control
## O Enigma de Duelo de hoje (F13): os dois times com os golpes, o limite de rodadas, as cartas, a dica e o prêmio.

signal tentar

var jogador: Jogador
var resultado := {}  ## EnigmaDuelo.registrar, quando volta da luta
var botao: Button  # testes


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = size
	add_child(fundo)
	var t := Rotina.agora()
	var p := EnigmaDuelo.de_hoje(t)
	var e := EnigmaDuelo.estado(jogador, t)
	PecasGinasio.texto(self, "Enigma de Duelo", 34, Tema.OURO, Rect2(30, 12, 500, 44), 0, true)
	PecasGinasio.texto(self, "Derrube os três rivais em até %d rodadas. Sem sorte: nada erra, nada é crítico, e a mesma jogada dá sempre o mesmo resultado." % int(p.rodadas), 16, Tema.TEXTO, Rect2(32, 58, 1180, 26))
	_time("Você joga com", p.time, 92, Color("#5aa0ff"))
	_time("O rival", p.rival, 304, Color("#ff7a6a"))
	# cartas
	var c := PecasGinasio.painel(self, Rect2(30, 516, 560, 134), Color("#171230"), Color(1, 1, 1, 0.15), 1)
	PecasGinasio.texto(c, "Suas cartas", 17, Tema.OURO, Rect2(16, 8, 300, 26), 0, true)
	for i in (p.deck as Array).size():
		var cid := String(p.deck[i])
		PecasGinasio.texto(c, String(Dados.cartas[cid].nome), 15, Tema.TEXTO, Rect2(16 + (i % 2) * 270, 42 + int(i / 2) * 28, 260, 24))
	PecasGinasio.texto(c, "O rival tem %d cartas e ataca sempre quem está de frente para ele." % (p.deck_rival as Array).size(), 14, Tema.TEXTO_SUAVE, Rect2(16, 102, 530, 24))
	# prêmio, dica e botão
	var d := PecasGinasio.painel(self, Rect2(606, 516, 644, 134), Color("#171230"), Tema.OURO if e.feito else Color(1, 1, 1, 0.15), 2 if e.feito else 1)
	var cf := EnigmaDuelo.cfg()
	var linha := "Prêmio de hoje"
	if not resultado.is_empty() and resultado.venceu and not (resultado.itens as Array).is_empty():
		linha = "Resolvido em %d tentativa%s! Você ganhou" % [int(resultado.tentativas), "" if int(resultado.tentativas) == 1 else "s"]
	elif e.feito:
		linha = "Resolvido hoje. Pode jogar de novo, sem prêmio"
	PecasGinasio.texto(d, linha, 17, Tema.BOM if e.feito else Tema.OURO, Rect2(16, 8, 420, 26), 0, true)
	var itens: Array = resultado.get("itens", []) if not (resultado.get("itens", []) as Array).is_empty() else cf.premio
	for i in itens.size():
		PecasGinasio.figura(d, _arq(String(itens[i][0])), Rect2(16 + i * 176, 38, 34, 34))
		PecasGinasio.texto(d, Rotina.conta(int(itens[i][1]), Rotina.nome_item(String(itens[i][0]))), 14, Tema.TEXTO, Rect2(54 + i * 176, 44, 136, 24))
	var baixo := "De primeira: mais %s." % Rotina.texto_itens(cf.premio_de_primeira)
	if int(e.tentativas) > 0 and not e.feito:
		baixo = "%d tentativa%s hoje. Uma dica aparece depois da %dª." % [int(e.tentativas), "" if int(e.tentativas) == 1 else "s", int(cf.dica_depois)]
	if int(e.tentativas) >= int(cf.dica_depois) and not e.feito:
		baixo = EnigmaDuelo.dica(p)
	if e.feito:
		baixo = "Já resolvidos: %d. O próximo aparece em %s." % [int(e.total), Eventos.duracao(Rotina.falta_para_amanha(t))]
	var l := PecasGinasio.texto(d, baixo, 14, Color("#9fd8ff") if baixo.begins_with("Comece") else Tema.TEXTO_SUAVE, Rect2(16, 82, 452, 46))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	botao = PecasGinasio.botao(d, "Tentar" if int(e.tentativas) == 0 else "Tentar de novo", Rect2(480, 72, 150, 50), func(): tentar.emit(), true, 18)


static func _arq(id: String) -> String:
	return "res://arte/itens/%s.png" % Rotina.icone_item(id)


func _time(titulo: String, l: Array, y: float, cor: Color) -> void:
	PecasGinasio.texto(self, titulo, 18, cor.lightened(0.3), Rect2(32, y, 400, 26), 0, true)
	var ms := EnigmaDuelo.lado(l)
	for i in ms.size():
		var m: Mistico = ms[i]
		var p := PecasGinasio.painel(self, Rect2(30 + i * 412, y + 28, 396, 172), Color("#171230").lerp(cor, 0.07), Color(cor, 0.6), 1)
		PecasGinasio.criatura(p, m, Rect2(8, 10, 118, 118))
		PecasGinasio.texto(p, "Nível %d" % m.nivel, 13, Tema.TEXTO_SUAVE, Rect2(8, 132, 118, 20), 1)
		PecasGinasio.texto(p, m.nome, 18, Color.WHITE, Rect2(136, 8, 250, 26), 0, true)
		PecasGinasio.texto(p, "%s  ·  Vida %d" % [" / ".join(m.elementos.map(func(x): return Dados.nome_elemento(String(x)))), m.hp_max], 13, Tema.TEXTO_SUAVE, Rect2(136, 36, 250, 20))
		for k in m.golpes.size():
			var g: Dictionary = Dados.golpes[m.golpes[k]]
			var q := PecasGinasio.painel(p, Rect2(136, 62 + k * 52, 250, 46), Color("#100c22"), Color(Tema.cor_elemento(String(g.elemento)), 0.8), 1)
			PecasGinasio.texto(q, String(g.nome), 15, Tema.TEXTO, Rect2(10, 2, 232, 22), 0, true)
			var sub := "%s  ·  %s" % [Dados.nome_elemento(String(g.elemento)), "força %d" % int(g.poder) if int(g.poder) > 0 else "apoio"]
			if int(g.get("recarga", 0)) > 0:
				sub += "  ·  recarga %d" % int(g.recarga)
			PecasGinasio.texto(q, sub, 12, Tema.cor_elemento(String(g.elemento)).lightened(0.3), Rect2(10, 23, 232, 20))
