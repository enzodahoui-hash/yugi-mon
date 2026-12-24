class_name TelaDescarte
extends Control
## Descarte rápido e tamanho da Bolsa de Criaturas. A tela já abre com as repetidas mais fracas marcadas: de cada espécie
## ficam a de maior PM e a de maior IV. Também amplia a bolsa com Lumes. Regras em core/bolsa.gd.

signal mudou
signal fechar

const FILTROS := [["ate50", "IV até 50%", 50], ["ate70", "IV até 70%", 70], ["ate89", "Todas as mais fracas", 89], ["mao", "Escolher à mão", -1]]
const POR_PAGINA := 18

var jogador: Jogador
var filtro := "ate70"
var marcadas := {}  # Mistico -> true
var pagina := 0
var botoes := {}  # testes
var aviso := ""
var janela: JanelaSim
var _lista: Array = []


func _ready() -> void:
	Dados.garantir()
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color("#150f2b")
	fundo.size = size
	add_child(fundo)
	escolher(filtro)


func escolher(f: String) -> void:
	filtro = f
	pagina = 0
	marcadas.clear()
	if f == "mao":
		_lista = jogador.estabulo.filter(func(m): return Bolsa.motivo_ficar(jogador, m) == "").map(func(m): return {"m": m, "melhor": null})
		_lista.sort_custom(func(a, b): return a.m.pm() < b.m.pm())
	else:
		_lista = Bolsa.fracas(jogador, int(FILTROS.filter(func(x): return x[0] == f)[0][2]))
		for x in _lista:
			marcadas[x.m] = true
	_montar()


func _montar() -> void:
	for i in range(get_child_count() - 1, 0, -1):
		get_child(i).queue_free()
	botoes = {}
	PecasGinasio.texto(self, "Descartar criaturas", 28, Tema.OURO, Rect2(28, 14, 400, 38), 0, true)
	PecasGinasio.texto(self, "Ficam sempre a mais forte e a de melhor IV de cada espécie. Favorita, cintilante, lendária ou em uso não aparece.",
			14, Tema.TEXTO_SUAVE, Rect2(28, 52, 1080, 22))
	botoes["fechar"] = PecasGinasio.botao(self, "Voltar", Rect2(1132, 18, 120, 44), func(): fechar.emit(), false, 16)
	var x := 28.0
	for f in FILTROS:
		var b := PecasGinasio.botao(self, f[1], Rect2(x, 84, 196, 40), escolher.bind(f[0]), filtro == f[0], 15)
		botoes[f[0]] = b
		x += 204
	_grade()
	_lado()


func _grade() -> void:
	var paginas := maxi(1, ceili(_lista.size() / float(POR_PAGINA)))
	pagina = clampi(pagina, 0, paginas - 1)
	if _lista.is_empty():
		var c := PecasGinasio.painel(self, Rect2(28, 140, 852, 500), Color("#1d1636"), Tema.BORDA, 2)
		PecasGinasio.figura(c, "res://arte/itens/mochila_arcana.png", Rect2(366, 110, 120, 120))
		PecasGinasio.texto(c, "Nenhuma repetida fraca aqui.", 22, Color.WHITE, Rect2(40, 254, 772, 32), 1, true)
		PecasGinasio.texto(c, "Sua bolsa está bem cuidada. Para tirar outras, use \"Escolher à mão\"." if filtro != "mao" else "Todas as suas criaturas estão protegidas ou em uso.",
				16, Tema.TEXTO_SUAVE, Rect2(40, 290, 772, 26), 1)
		return
	for i in mini(POR_PAGINA, _lista.size() - pagina * POR_PAGINA):
		_carta(_lista[pagina * POR_PAGINA + i], Vector2(28 + (i % 6) * 143, 136 + (i / 6) * 172))
	if paginas > 1:
		var a := PecasGinasio.botao(self, "◀", Rect2(318, 660, 48, 40), func():
			pagina -= 1
			_montar(), false, 16)
		a.disabled = pagina == 0
		PecasGinasio.texto(self, "Página %d de %d" % [pagina + 1, paginas], 15, Tema.TEXTO_SUAVE, Rect2(370, 669, 170, 24), 1)
		var p := PecasGinasio.botao(self, "▶", Rect2(544, 660, 48, 40), func():
			pagina += 1
			_montar(), false, 16)
		p.disabled = pagina >= paginas - 1
		botoes["proxima"] = p
	botoes["marcar"] = PecasGinasio.botao(self, "Desmarcar todas" if marcadas.size() == _lista.size() else "Marcar todas", Rect2(28, 660, 190, 40), func():
		if marcadas.size() == _lista.size():
			marcadas.clear()
		else:
			for e in _lista:
				marcadas[e.m] = true
		_montar(), false, 15)


static func cor_iv(pct: int) -> Color:
	return Color("#ffd34d") if pct >= 90 else (Color("#7dffa0") if pct >= 75 else (Color("#e8e2ff") if pct >= 50 else Color("#ff9d8a")))


func _carta(e: Dictionary, onde: Vector2) -> void:
	var m: Mistico = e.m
	var vai: bool = marcadas.has(m)
	var b := Button.new()
	b.position = onde
	b.size = Vector2(137, 166)
	var borda := Color("#ff7a6a") if vai else Tema.BORDA
	b.add_theme_stylebox_override("normal", Tema.caixa(Color("#3a1c33") if vai else Tema.PAINEL_2, 12, borda, 3 if vai else 2, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#4a2440") if vai else Tema.PAINEL_2.lightened(0.08), 12, borda.lightened(0.2), 3, 4))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.PAINEL, 12, borda, 3, 4))
	b.pressed.connect(func():
		if marcadas.has(m):
			marcadas.erase(m)
		else:
			marcadas[m] = true
		Som.efeito("ui_clique")
		_montar())
	add_child(b)
	PecasGinasio.criatura(b, m, Rect2(30, 22, 78, 74))
	PecasGinasio.texto(b, str(m.pm()), 18, Tema.OURO, Rect2(8, 3, 70, 24), 0, true)
	PecasGinasio.texto(b, "IV %d%%" % m.iv_porcento(), 13, cor_iv(m.iv_porcento()), Rect2(70, 6, 60, 20), 2)
	PecasGinasio.texto(b, m.nome_exibido(), 14, Color.WHITE, Rect2(6, 96, 125, 20), 1, true)
	var melhor: Mistico = e.melhor
	PecasGinasio.texto(b, "Fica a de %d" % melhor.pm() if melhor else "Nível %d" % m.nivel, 12, Tema.TEXTO_SUAVE, Rect2(6, 116, 125, 18), 1)
	PecasGinasio.texto(b, "Sai" if vai else "Fica", 14, Color("#ffb3a8") if vai else Color("#9fe8b4"), Rect2(6, 138, 125, 20), 1, true)


func _lado() -> void:
	# o que ganha
	var p := PecasGinasio.painel(self, Rect2(900, 84, 352, 336), Color("#1f1740"), Tema.BORDA, 2)
	var vao: Array = marcadas.keys()
	var pr := Bolsa.premio(jogador, vao)
	PecasGinasio.texto(p, "Você recebe", 19, Tema.OURO, Rect2(18, 12, 300, 26), 0, true)
	var y := 46.0
	var maior := String(Dados.especies[pr.frag.keys()[0]].elementos[0]) if not pr.frag.is_empty() else "floresta"
	for l in [["po_arcano", "%s de Pó Arcano" % Rotina.milhar(int(pr.po))], ["frag_" + maior, "%s fragmentos das espécies" % Rotina.milhar(int(pr.total))],
			["doce_universal", "%d Doce%s Universa%s" % [pr.doces, "" if int(pr.doces) == 1 else "s", "l" if int(pr.doces) == 1 else "is"]]]:
		var ic := Tema.icone_item(l[0], 38)
		ic.position = Vector2(18, y)
		p.add_child(ic)
		PecasGinasio.texto(p, l[1], 17, Color.WHITE if not vao.is_empty() else Tema.TEXTO_SUAVE, Rect2(66, y + 7, 276, 26))
		y += 46
	var ids: Array = pr.frag.keys()
	ids.sort_custom(func(a, b): return int(pr.frag[a]) > int(pr.frag[b]))
	var partes: Array = ids.slice(0, 3).map(func(id): return "%s +%d" % [Dados.especies[id].nome, pr.frag[id]])
	if ids.size() > 3:
		partes.append("e mais %d" % (ids.size() - 3))
	var det := PecasGinasio.texto(p, ", ".join(partes), 13, Tema.TEXTO_SUAVE, Rect2(18, 186, 318, 42))
	det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PecasGinasio.texto(p, "A cada %d descartadas, 1 Doce Universal." % int(Bolsa.cfg().descarte.por_doce), 13, Tema.TEXTO_SUAVE, Rect2(18, 232, 318, 20))
	var d := PecasGinasio.botao(p, "Descartar %d" % vao.size() if not vao.is_empty() else "Marque quem vai sair", Rect2(18, 264, 316, 54), pedir, true, 19)
	d.disabled = vao.is_empty()
	botoes["descartar"] = d
	# tamanho da bolsa
	var q := PecasGinasio.painel(self, Rect2(900, 434, 352, 206), Color("#1f1740"), Tema.BORDA, 2)
	var tem := jogador.estabulo.size()
	var cabe := Bolsa.limite(jogador)
	PecasGinasio.figura(q, "res://arte/itens/mochila_reforcada.png", Rect2(14, 12, 48, 48))
	PecasGinasio.texto(q, "Bolsa de Criaturas", 18, Tema.OURO, Rect2(72, 10, 270, 26), 0, true)
	PecasGinasio.texto(q, "%d de %d lugares" % [tem, cabe], 15, Color.WHITE, Rect2(72, 35, 270, 22))
	PecasGinasio.barra(q, Rect2(18, 68, 316, 14), clampf(float(tem) / cabe, 0, 1), Color("#ff7a6a") if tem >= cabe else (Tema.OURO if tem > cabe * 0.85 else Tema.BOM))
	var pc := Bolsa.preco(jogador)
	var am := PecasGinasio.botao(q, "+%d lugares por %d Lumes" % [int(Bolsa.cfg().lumes.lugares), pc] if pc > 0 else "Todas as ampliações com Lumes feitas", Rect2(18, 94, 316, 44), func():
		var e := Bolsa.ampliar(jogador)
		aviso = e if e != "" else "Bolsa ampliada para %d lugares!" % Bolsa.limite(jogador)
		Som.efeito("ui_erro" if e != "" else "conquista")
		mudou.emit()
		_montar(), false, 16)
	am.disabled = pc == 0 or Ginasios.lumes(jogador) < pc
	botoes["ampliar"] = am
	PecasGinasio.texto(q, "Você tem %d Lumes. Eles vêm dos ginásios." % Ginasios.lumes(jogador), 13, Tema.TEXTO_SUAVE, Rect2(18, 144, 320, 20))
	PecasGinasio.texto(q, "O Mural da Oficina também amplia, com Aço Negro.", 13, Tema.TEXTO_SUAVE, Rect2(18, 166, 330, 20))
	if aviso != "":
		PecasGinasio.texto(self, aviso, 16, Tema.BOM, Rect2(610, 666, 642, 26), 2, true)


func pedir() -> void:
	var n := marcadas.size()
	var boas: int = marcadas.keys().filter(func(m): return m.iv_porcento() >= 90).size()
	janela = JanelaSim.pedir(self, "Descartar %d criatura%s?" % [n, "" if n == 1 else "s"],
			"Elas viram fragmentos, Pó Arcano e Doces. Não dá para desfazer." + ("\nAtenção: %d com IV de 90%% ou mais." % boas if boas > 0 else ""), "Descartar", descartar)


func descartar() -> void:
	var p := Bolsa.descartar(jogador, marcadas.keys())
	aviso = "%d descartada%s: +%s Pó, +%d fragmentos%s." % [p.quantas, "" if int(p.quantas) == 1 else "s", Rotina.milhar(int(p.po)), p.total,
			", +%d Doces" % p.doces if int(p.doces) > 0 else ""]
	Som.efeito("conquista")
	mudou.emit()
	escolher(filtro)
