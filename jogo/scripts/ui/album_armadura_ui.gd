class_name AlbumArmaduraUI
extends RefCounted
## O Álbum dentro da tela da Armadura: 7 reinos por 5 peças, títulos e molduras. Regras em core/album_armadura.gd.

const LADO := 72.0


static func montar(t: TelaArmadura, pai: Control) -> void:
	var j := t.jogador
	var p := PecasGinasio.painel(pai, Rect2(20, 60, 800, 598), Color("#221a36"), Tema.BORDA)
	var x0 := 196.0
	for i in Armadura.ORDEM.size():
		PecasGinasio.texto(p, String(Armadura.cfg().pecas[Armadura.ORDEM[i]].nome), 14, Tema.TEXTO_SUAVE, Rect2(x0 + i * 88 - 8, 6, 88, 20), 1, true)
	var y := 28.0
	for c in Armadura.cfg().conjuntos:
		var cj: Dictionary = Armadura.cfg().conjuntos[c]
		var n := AlbumArmadura.do_reino(j, c)
		var cheio := n >= Armadura.ORDEM.size()
		var cor := Color(String(cj.cor))
		PecasGinasio.painel(p, Rect2(8, y, 784, 78), Color("#1b1530").lerp(cor, 0.12 if cheio else 0.03), Color(cor, 0.9 if cheio else 0.25), 2 if cheio else 1, 10)
		PecasGinasio.texto(p, String(cj.nome), 17, cor, Rect2(20, y + 14, 160, 24), 0, true)
		PecasGinasio.texto(p, "Completo!" if cheio else "%d de 5" % n, 14, Tema.BOM if cheio else Tema.TEXTO_SUAVE, Rect2(20, y + 40, 160, 20))
		for i in Armadura.ORDEM.size():
			t.botoes["album_%s_%s" % [Armadura.ORDEM[i], c]] = _lugar(t, p, Armadura.ORDEM[i], c, Vector2(x0 + i * 88, y + 3))
		PecasGinasio.texto(p, "Título", 13, Tema.TEXTO_SUAVE, Rect2(622, y + 18, 168, 18), 1)
		PecasGinasio.texto(p, AlbumArmadura.texto_titulo(j, c), 13, Tema.OURO if cheio else Color(Tema.TEXTO_SUAVE, 0.6), Rect2(622, y + 37, 168, 22), 1, true)
		y += 81
	_lado(t, pai)


static func _lugar(t: TelaArmadura, pai: Control, s: String, c: String, pos: Vector2) -> Button:
	var j := t.jogador
	var m := AlbumArmadura.melhor(j, s, c)
	var k := AlbumArmadura.chave(s, c)
	var aberto := t.album_sel == k
	var cor := Reliquias.cor(m) if m != "" else Color(Tema.BORDA, 0.5)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.position = pos
	b.size = Vector2(LADO, LADO)
	b.custom_minimum_size = b.size
	var f := Color("#1b1530").lerp(cor, 0.14 if m != "" else 0.0)
	b.add_theme_stylebox_override("normal", Tema.caixa(f, 10, Tema.OURO if aberto else cor, 3 if aberto else 2, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(f.lightened(0.1), 10, Tema.OURO, 3, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(f, 10, Tema.OURO, 3, 0))
	b.pressed.connect(func():
		Som.efeito("ui_clique")
		t.album_sel = k
		t.atualizar())
	pai.add_child(b)
	var ic := t._icone(Armadura.icone(s, c), Vector2(11, 3), 50, b)
	if m == "":
		ic.modulate = Color(0.08, 0.06, 0.13, 0.9)
	# uma conta para cada raridade já achada
	for i in Armadura.RARIDADES.size():
		var r: String = Armadura.RARIDADES[i]
		PecasGinasio.painel(b, Rect2(13 + i * 12, 57, 9, 9), Reliquias.cor(r) if AlbumArmadura.tem(j, s, c, r) else Color("#0f0b1c"), Color(Reliquias.cor(r), 0.55), 1, 5)
	if k in t.album_novas:
		var a := PecasGinasio.painel(b, Rect2(LADO - 30, -7, 38, 18), Color("#2f9e63"), Color.WHITE, 1, 8)
		PecasGinasio.texto(a, "nova", 11, Color.WHITE, Rect2(0, 0, 38, 17), 1, true)
	return b


static func _lado(t: TelaArmadura, pai: Control) -> void:
	var j := t.jogador
	var p := PecasGinasio.painel(pai, Rect2(832, 60, 428, 598), Color("#221a36"), Tema.BORDA)
	var n := AlbumArmadura.achadas(j)
	PecasGinasio.texto(p, "%d de %d peças" % [n, AlbumArmadura.total()], 26, Tema.OURO, Rect2(0, 10, 428, 36), 1, true)
	PecasGinasio.painel(p, Rect2(24, 52, 380, 10), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, 5)
	if n > 0:
		PecasGinasio.painel(p, Rect2(24, 52, maxf(10.0, 380.0 * n / AlbumArmadura.total()), 10), Tema.OURO, Color(0, 0, 0, 0), 0, 5)
	# a peça tocada
	var cx := PecasGinasio.painel(p, Rect2(12, 74, 404, 104), Color("#1b1530"), Color(Tema.BORDA, 0.6), 1, 10)
	if t.album_sel == "":
		PecasGinasio.texto(cx, "Peça desmontada continua no álbum. Ele dá título e moldura, nunca força.", 15, Tema.TEXTO_SUAVE, Rect2(14, 20, 376, 50), 1)
		PecasGinasio.texto(cx, "Toque numa peça para saber onde ela cai.", 15, Tema.TEXTO_SUAVE, Rect2(14, 70, 376, 24), 1)
	else:
		var s := t.album_sel.get_slice("_", 0)
		var c := t.album_sel.get_slice("_", 1)
		var m := AlbumArmadura.melhor(j, s, c)
		var ic := t._icone(Armadura.icone(s, c), Vector2(10, 16), 70, cx)
		if m == "":
			ic.modulate = Color(0.08, 0.06, 0.13, 0.9)
		PecasGinasio.texto(cx, Armadura.nome({"peca": s, "conj": c}), 18, Reliquias.cor(m).lightened(0.2) if m != "" else Tema.TEXTO, Rect2(92, 8, 304, 26), 0, true)
		PecasGinasio.texto(cx, "Melhor achada: %s" % Armadura.nome_raridade(m) if m != "" else "Ainda não achada", 14, Tema.TEXTO_SUAVE, Rect2(92, 34, 304, 20))
		PecasGinasio.texto(cx, "Cai em: %s. %s" % [Armadura.cfg().pecas[s].de, Armadura.cfg().album.dica[s]], 13, Color("#9fe3ff"), Rect2(92, 55, 304, 42))
	# molduras do retrato
	PecasGinasio.texto(p, "Molduras do retrato na Ficha", 17, Tema.OURO, Rect2(16, 188, 396, 26), 0, true)
	var y := 218.0
	for m in AlbumArmadura.cfg().molduras:
		var rar := String(m.get("rar", ""))
		var feitas := AlbumArmadura.achadas(j, rar)
		var tem := feitas >= int(m.pecas)
		var li := PecasGinasio.painel(p, Rect2(12, y, 404, 74), Color("#1b1530"), Color(String(m.cor), 0.9) if tem else Color(Tema.BORDA, 0.4), 2 if tem else 1, 10)
		var im := PecasGinasio.figura(li, "res://arte/ui/moldura_album_%s.png" % m.id, Rect2(10, 6, 62, 60), true)
		if not tem:
			im.modulate = Color(0.45, 0.45, 0.55, 0.8)
		PecasGinasio.texto(li, String(m.nome), 16, Tema.TEXTO if tem else Tema.TEXTO_SUAVE, Rect2(86, 12, 190, 24), 0, true)
		PecasGinasio.texto(li, "%d de %d peças%s" % [mini(feitas, int(m.pecas)), int(m.pecas), " lendárias" if rar != "" else ""], 14, Tema.BOM if tem else Tema.TEXTO_SUAVE, Rect2(86, 38, 190, 22))
		if tem:
			_usar(t, li, "album_" + String(m.id), Rect2(282, 16, 112, 42))
		y += 80
	# o Circuito divide o mesmo lugar do retrato; sem moldura também vale
	if Circuito.moldura(j) != "":
		PecasGinasio.texto(p, "Do Circuito", 14, Tema.TEXTO_SUAVE, Rect2(18, y + 12, 90, 22))
		_usar(t, p, "circuito_" + Circuito.moldura(j), Rect2(108, y + 2, 112, 42))
	if not AlbumArmadura.molduras(j).is_empty():
		_usar(t, p, "nenhuma", Rect2(294, y + 2, 112, 42), "Sem moldura")


static func _usar(t: TelaArmadura, pai: Control, id: String, r: Rect2, nome := "Usar") -> void:
	var em := AlbumArmadura.usando(t.jogador, id)
	var b := PecasGinasio.botao(pai, "Em uso" if em else nome, r, func():
		AlbumArmadura.escolher_moldura(t.jogador, id)
		t._mexeu("Retrato da Ficha atualizado."), em, 14)
	b.disabled = em
	t.botoes["moldura_" + id] = b
