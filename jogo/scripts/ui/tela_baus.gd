class_name TelaBaus
extends Control
## Baús e tesouros (Menu): quantos faltam em cada reino hoje, os prêmios por quantidade e o Mapa do Tesouro, desenhado
## como um mapa antigo do lugar de verdade.

signal ir(destino: Dictionary)
const PAPEL := Color("#e9d3a1")
const TINTA := Color("#5b3a1e")
const CASA := 27.0  # pixels por casa do mapa desenhado
const VE := Vector2i(17, 11)

var jogador: Jogador
var destinos: Array = []
var aqui := ""
var _mapa: Mapa
var _x := Vector2i.ZERO


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasGinasio.fundo(self, Color("#c98a2e"))
	PecasGinasio.figura(self, "res://arte/itens/bau_reforcado.png", Rect2(40, 20, 56, 56))
	PecasGinasio.texto(self, "Baús e tesouros", 32, Tema.OURO, Rect2(108, 24, 500, 44), 0, true)
	_marcos()
	_reinos()
	_tesouro()


func _marcos() -> void:
	var e := BausMundo.estado(jogador)
	var p := PecasGinasio.painel(self, Rect2(40, 92, 560, 132), Color("#24183f"), Color("#7a5a2a"), 2, 16)
	PecasGinasio.texto(p, "Abertos hoje: %d" % int(e.abertos), 19, Color.WHITE, Rect2(20, 10, 300, 28))
	var l: Array = BausMundo.cfg().marcos
	for i in l.size():
		var x := 20 + i * 132
		var ganho: bool = i < int(e.marcos)
		var c := PecasGinasio.painel(p, Rect2(x, 44, 124, 76), Color("#2f5a38") if ganho else Color("#17102b"), Tema.BOM if ganho else Color("#5a4a7a"), 2, 12)
		var ic := Tema.icone_item(Rotina.icone_item(String(l[i][1])), 44)
		ic.position = Vector2(8, 16)
		c.add_child(ic)
		PecasGinasio.texto(c, "Ganho" if ganho else "%d baús" % int(l[i][0]), 15, Color.WHITE, Rect2(54, 14, 68, 22))
		PecasGinasio.texto(c, "×%d" % int(l[i][2]), 15, Tema.OURO, Rect2(54, 38, 68, 22))


func _reinos() -> void:
	PecasGinasio.texto(self, "Onde ainda há baús", 20, Color.WHITE, Rect2(44, 236, 500, 28))
	var alt := minf(48.0, 420.0 / maxi(1, destinos.size()))
	for i in destinos.size():
		var d: Dictionary = destinos[i]
		var n := BausMundo.fechados(jogador, String(d.id))
		var p := PecasGinasio.painel(self, Rect2(40, 270 + i * alt, 560, alt - 5), Color("#24183f") if String(d.id) != aqui else Color("#3a2a5e"), Color("#4a3a6e"), 1, 10)
		PecasGinasio.texto(p, String(d.nome).trim_prefix("Reino de "), 17, Color.WHITE, Rect2(16, alt / 2.0 - 15, 220, 24))
		var todos: int = BausMundo.cfg().por_mapa.size()
		for k in todos:
			var f := PecasGinasio.figura(p, "res://arte/itens/bau_madeira.png", Rect2(236 + k * 34, alt / 2.0 - 17, 30, 30), false)
			if k >= n:
				f.modulate = Color(0.25, 0.22, 0.35, 0.6)
		var b := PecasGinasio.botao(p, "Ir ao portão" if String(d.id) != aqui else "Procurar", Rect2(424, 2, 126, alt - 9), func(): ir.emit(d), false, 15)
		for s in ["normal", "hover", "pressed", "disabled"]:
			var cx := (b.get_theme_stylebox(s) as StyleBox).duplicate()
			cx.content_margin_top = 2
			cx.content_margin_bottom = 2
			b.add_theme_stylebox_override(s, cx)
		b.disabled = n == 0


func _tesouro() -> void:
	var e := BausMundo.estado(jogador)
	var c: Dictionary = BausMundo.cfg().mapa
	PecasGinasio.texto(self, "Mapa do Tesouro", 24, Tema.OURO, Rect2(640, 34, 600, 32), 1, true)
	var folha := Control.new()
	folha.position = Vector2(660, 76)
	folha.size = Vector2(VE) * CASA + Vector2(101, 100)
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(folha)
	var tem := BausMundo.tem_mapa(jogador)
	if tem:
		_mapa = Mapa.carregar(String(e.mapa.mapa))
		_x = BausMundo.celula(e.mapa)
	folha.draw.connect(func(): _papel(folha, mini(int(e.pedacos), int(c.pedacos)) if not tem else 4, tem))
	var t := ""
	if tem:
		t = "%s. Reconheça o lugar, ande até o X e cave com [E]." % _mapa.nome
	else:
		t = "%d de %d pedaços. Eles saem dos baús do mundo, mais nos guardados e nos assombrados." % [mini(int(e.pedacos), int(c.pedacos)), int(c.pedacos)]
	PecasGinasio.texto(self, t, 17, Color.WHITE, Rect2(660, 480, 560, 48), 1)
	PecasGinasio.texto(self, "O que está enterrado", 16, Tema.TEXTO_SUAVE, Rect2(660, 540, 560, 24), 1)
	var l: Array = [["armadura_chapeu_epica_fogo", 1]] + (c.fixos as Array) + [["espirito_epico", 1]]
	for i in l.size():
		var id := String(l[i][0])
		var p := PecasGinasio.painel(self, Rect2(672 + i * 110, 568, 100, 80), Color("#24183f"), Color("#7a5a2a"), 1, 10)
		var ic := Tema.icone_item(Rotina.icone_item(id), 42)
		ic.position = Vector2(29, 6)
		p.add_child(ic)
		PecasGinasio.texto(p, "Armadura" if i == 0 else ("Sorte" if i == l.size() - 1 else "×" + Rotina.milhar(int(l[i][1]))), 14, Color.WHITE, Rect2(0, 52, 100, 22), 1)


## O pergaminho rasgado: cada pedaço achado aparece; com os quatro, o desenho do lugar.
func _papel(f: Control, n: int, inteiro: bool) -> void:
	var tam := f.size - Vector2(0, 10)
	var meio := tam / 2.0
	for i in 4:
		var o := Vector2(i % 2, i / 2) * meio
		var r := Rect2(o, meio)
		if i < n:
			f.draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.3))
			f.draw_rect(r, PAPEL)
		else:
			f.draw_rect(r.grow(-6), Color(1, 1, 1, 0.05))
			f.draw_dashed_line(r.position + Vector2(8, 8), r.position + Vector2(r.size.x - 8, 8), Color(PAPEL, 0.4), 2, 10)
			f.draw_dashed_line(r.position + Vector2(8, r.size.y - 8), r.end - Vector2(8, 8), Color(PAPEL, 0.4), 2, 10)
			f.draw_string(Tema.obter().default_font if Tema.obter().default_font else ThemeDB.fallback_font, r.position + Vector2(0, meio.y / 2.0 + 14), "?", HORIZONTAL_ALIGNMENT_CENTER, meio.x, 44, Color(PAPEL, 0.4))
	if n == 0:
		return
	if inteiro:
		f.draw_rect(Rect2(Vector2(14, 14), tam - Vector2(28, 28)), Color(TINTA, 0.55), false, 3.0)
		_lugar(f, (tam - Vector2(VE) * CASA) / 2.0)
	else:
		for i in n:  # rabiscos: dá para ver que é um mapa, não dá para ler
			var o := Vector2(i % 2, i / 2) * meio + meio * 0.5
			f.draw_dashed_line(o + Vector2(-90, 34 - i * 14), o + Vector2(80, -30 + i * 11), TINTA, 3, 9)
			f.draw_arc(o + Vector2(50 - i * 26, 26), 20, PI, TAU, 14, TINTA, 3)
			f.draw_arc(o + Vector2(-46 + i * 20, -20), 14, 0, TAU, 18, Color(TINTA, 0.6), 2)
	f.draw_line(Vector2(meio.x, 4), Vector2(meio.x, tam.y - 4), Color(TINTA, 0.22), 2)
	f.draw_line(Vector2(4, meio.y), Vector2(tam.x - 4, meio.y), Color(TINTA, 0.22), 2)


## O lugar visto de cima, à tinta: casas com telhado, copas, água em ondas e o caminho pontilhado.
func _lugar(f: Control, o: Vector2) -> void:
	var canto := _x - VE / 2
	for y in VE.y:
		for x in VE.x:
			var c := canto + Vector2i(x, y)
			var p := o + Vector2(x, y) * CASA
			var q := Rect2(p, Vector2(CASA, CASA))
			if not _mapa.dentro(c):
				f.draw_rect(q, Color(TINTA, 0.35))
				continue
			var t := MapaDesenho.tipo_de(_mapa, c)
			match t:
				"predio":
					f.draw_rect(q, Color("#b5673c"))
					for d in [[Vector2i.UP, Vector2.ZERO, Vector2(CASA, 0)], [Vector2i.DOWN, Vector2(0, CASA), Vector2(CASA, CASA)], [Vector2i.LEFT, Vector2.ZERO, Vector2(0, CASA)], [Vector2i.RIGHT, Vector2(CASA, 0), Vector2(CASA, CASA)]]:
						if _mapa.tile(c + d[0]) != _mapa.tile(c):
							f.draw_line(p + d[1], p + d[2], TINTA, 3)
				"agua":
					f.draw_rect(q, Color("#8fb3b0"))
					f.draw_arc(p + Vector2(CASA * 0.3, CASA * 0.6), 5, PI, TAU, 8, Color("#3f6b74"), 2)
					f.draw_arc(p + Vector2(CASA * 0.7, CASA * 0.6), 5, PI, TAU, 8, Color("#3f6b74"), 2)
				"copa":
					f.draw_circle(p + Vector2(CASA / 2.0, CASA * 0.42), CASA * 0.42, TINTA)
					f.draw_circle(p + Vector2(CASA / 2.0, CASA * 0.42), CASA * 0.34, Color("#8d9a56"))
					f.draw_line(p + Vector2(CASA / 2.0, CASA * 0.8), p + Vector2(CASA / 2.0, CASA), TINTA, 3)
				"caminho":
					f.draw_rect(q, Color("#f7e8c2"))
				"grama":
					for k in 3:
						f.draw_line(p + Vector2(6 + k * 7, CASA - 6), p + Vector2(8 + k * 7, CASA - 15), Color("#8d8a4a"), 2)
				_:
					if not _mapa.passavel(c):
						f.draw_circle(p + Vector2(CASA, CASA) / 2.0, 5, Color(TINTA, 0.55))
	var m := o + (Vector2(VE / 2) + Vector2(0.5, 0.5)) * CASA
	for w in [[9.0, PAPEL], [5.0, Color("#c0291f")]]:
		f.draw_line(m - Vector2(13, 13), m + Vector2(13, 13), w[1], w[0])
		f.draw_line(m - Vector2(13, -13), m + Vector2(13, -13), w[1], w[0])
