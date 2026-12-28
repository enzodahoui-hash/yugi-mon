class_name TelaRivais
extends Control
## Os três rivais (F7): cada um com nível, placar, time de agora, o que ele diz e o duelo marcado da semana.

signal duelar(id: String, choque: bool)  # choque: no Choque de Magos; senão, o duelo clássico

var jogador: Jogador
var resultado := {}  ## TresRivais.registrar, quando volta de um duelo
var botoes := {}  # testes (o duelo clássico)
var botoes_choque := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = size
	add_child(fundo)
	_txt("Três Rivais", 32, Tema.OURO, Vector2(28, 10), self, 420, true)
	var falta := TresRivais.faltam(jogador)
	_txt("Um duelo marcado por semana com cada um. " + ("Falta%s %d nesta semana." % ["m" if falta > 1 else "", falta] if falta > 0 else "Os três desta semana já foram. Eles voltam na segunda, mais fortes."),
		15, Tema.TEXTO_SUAVE, Vector2(28, 50), self, 900)
	var k := 0
	for x in TresRivais.cfg().rivais:
		_cartao(String(x.id), Vector2(28 + k * 412, 84))
		k += 1
	_premios()


func _txt(s: String, tam: int, c: Color, p: Vector2, pai: Control, larg: float, forte := false, meio := false) -> Label:
	var l := Tema.label(s, tam, c, forte)
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	if meio:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_deferred("size", Vector2(larg, tam + 9))
	pai.add_child(l)
	return l


func _caixa(p: Vector2, t: Vector2, cor: Color, borda: Color, larg: int, pai: Control) -> Panel:
	var c := Panel.new()
	c.position = p
	c.size = t
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_stylebox_override("panel", Tema.caixa(cor, 14, borda, larg, 0))
	pai.add_child(c)
	return c


func _cartao(id: String, p: Vector2) -> void:
	var r: Dictionary = TresRivais.estado(jogador).r[id]
	var rv := Rivais.info(String(r.mago))
	var foi := TresRivais.duelou(jogador, id)
	var agora: bool = String(resultado.get("id", "")) == id
	var cor := Tema.cor_elemento(String(rv.tema))
	var c := _caixa(p, Vector2(400, 440), Color("#171230").lerp(cor, 0.08), Tema.OURO if agora else cor, 2, self)
	var humor := "neutro" if not agora else ("perdeu" if resultado.venceu else "venceu")
	var tex := Retratos.rosto(Retratos.id_de(String(rv.nome)), humor)
	var pixel := tex == null
	if pixel:
		tex = Retratos.do_boneco(String(rv.get("sprite", "")))
	var q := _caixa(Vector2(14, 14), Vector2(116, 116), Color("#100c22"), Color(cor, 0.6), 1, c)
	if tex:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture = tex
		tr.position = Vector2(6, 6)
		tr.set_deferred("size", Vector2(104, 104))
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
		q.add_child(tr)
	_txt(String(rv.nome), 23, cor.lightened(0.35), Vector2(144, 12), c, 246, true)
	var sub := "Da %s" % Ginasios.cfg().ordens[rv.tema].nome if id == "ordem" else ("Da Arena de Ozne" if id == "vela" else "Da sua turma da Academia")
	_txt(sub, 14, Tema.TEXTO_SUAVE, Vector2(144, 44), c, 246)
	var media := TresRivais.media(jogador)
	var dif := int(r.nivel) - media
	_txt("Nível %d" % int(r.nivel), 18, Tema.TEXTO, Vector2(144, 66), c, 90, true)
	_txt("igual ao seu time" if dif == 0 else "%d %s do seu time" % [absi(dif), "acima" if dif > 0 else "abaixo"], 13, Tema.TEXTO_SUAVE, Vector2(232, 70), c, 160)
	var pl := Rivais.placar(jogador, String(r.mago))
	_txt("Você %d  ×  %d" % [pl.x, pl.y], 18, Tema.OURO, Vector2(144, 97), c, 246, true)
	# a fala dele
	var f := _caixa(Vector2(14, 142), Vector2(372, 82), Color("#100c22"), Color(1, 1, 1, 0.12), 1, c)
	var l := Tema.label("“%s”" % TresRivais.fala(jogador, id), 15, Tema.TEXTO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(12, 6)
	l.custom_minimum_size.x = 348  # sem largura antes, a altura é medida com uma letra por linha
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_deferred("size", Vector2(348, 70))
	f.add_child(l)
	# o time de agora
	var novo := TresRivais.resposta(jogador, id)
	var ls := TresRivais.linhas(jogador, id)
	for i in ls.size():
		var esp := Rivais.forma(String(ls[i]), int(r.nivel))
		var trocou: bool = not novo.is_empty() and String(ls[i]) == String(novo.linha)
		var cel := _caixa(Vector2(14 + i * 126, 234), Vector2(120, 126), Color("#100c22"), Tema.OURO if trocou else Color(1, 1, 1, 0.12), 2 if trocou else 1, c)
		var a := ArteCriatura.new()
		a.de_mistico(Mistico.criar(esp, int(r.nivel), RandomNumberGenerator.new()))
		a.position = Vector2(20, 4)
		a.size = Vector2(80, 80)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cel.add_child(a)
		_txt(String(Dados.especies[esp].nome), 13, Tema.TEXTO, Vector2(0, 84), cel, 120, true, true)
		_txt("novo no time" if trocou else " / ".join((Dados.especies[esp].elementos as Array).map(func(e): return String(Dados.elementos[e].nome))), 12,
			Tema.OURO if trocou else Tema.TEXTO_SUAVE, Vector2(0, 103), cel, 120, false, true)
	if foi:
		var f2 := Tema.botao(("Você venceu. " if id in TresRivais.estado(jogador).venceu else "Você perdeu. ") + "Volta na segunda", func(): pass)
		f2.position = Vector2(14, 376)
		f2.custom_minimum_size = Vector2(372, 48)
		f2.disabled = true
		c.add_child(f2)
		botoes[id] = f2
		return
	var sem_time := jogador.time().filter(func(m): return not m.caido()).is_empty()
	for k in 2:
		var b := Tema.botao(["Choque de Magos", "Clássico"][k], func(): duelar.emit(id, k == 0), k == 0)
		b.position = Vector2([14, 232][k], 376)
		b.custom_minimum_size = Vector2([210, 154][k], 48)
		b.disabled = sem_time
		c.add_child(b)
		(botoes_choque if k == 0 else botoes)[id] = b


func _premios() -> void:
	var c := _caixa(Vector2(28, 536), Vector2(1076, 116), Color("#171230"), Color(1, 1, 1, 0.13), 1, self)
	var cf := TresRivais.cfg()
	var tres: bool = not (resultado.get("tres", []) as Array).is_empty()
	if resultado.is_empty():
		_txt("Prêmio de cada vitória", 17, Tema.OURO, Vector2(18, 10), c, 400, true)
	else:
		_txt("Vitória! Você ganhou" if resultado.venceu else "Derrota. Você ganhou", 17, Tema.BOM if resultado.venceu else Color("#ff9d8f"), Vector2(18, 10), c, 400, true)
	_itens(c, resultado.get("itens", cf.premio), 18)
	_txt("Você venceu os três nesta semana!" if tres else "Vencer os três na mesma semana", 17, Tema.OURO, Vector2(520, 10), c, 540, true)
	_itens(c, cf.premio_tres, 520)
	if bool(TresRivais.estado(jogador).tres):
		_txt("✓ recebido", 15, Tema.BOM, Vector2(930, 56), c, 130, true)


func _itens(c: Control, lista: Array, x: float) -> void:
	for it in lista:
		var ic := Tema.icone_item(Rotina.icone_item(String(it[0])), 46)
		ic.position = Vector2(x, 48)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(ic)
		_txt(Rotina.conta(int(it[1]), Rotina.nome_item(String(it[0]))), 15, Tema.TEXTO, Vector2(x + 54, 60), c, 190)
		x += 214
