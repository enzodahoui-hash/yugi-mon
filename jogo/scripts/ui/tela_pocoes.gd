class_name TelaPocoes
extends Control
## Poções: seis cartões, um por poção. Cada um diz o que ela faz, o que falta para preparar e deixa beber ali mesmo.

signal mudou
var jogador: Jogador
var botoes := {}  # id -> {fazer, beber}
var _lista: Control
var _msg: Label
var _tempos := {}  # id -> rótulo do tempo que falta
var _t := 0.0


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasGinasio.fundo(self, Color("#3f7f8f"))
	PecasGinasio.figura(self, "res://arte/itens/pocao_cintilante.png", Rect2(36, 14, 60, 60))
	PecasGinasio.texto(self, "Poções", 32, Tema.OURO, Rect2(106, 20, 260, 44), 0, true)
	_lista = Control.new()
	_lista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lista)
	_msg = PecasGinasio.texto(self, "Alfas, raids, baús do mundo e totens dão Orvalho Estelar. Cada cintilante sua dá 2.", 17, Color("#cfe9f2"), Rect2(40, 668, 1060, 30))
	atualizar()


func _process(dt: float) -> void:
	_t += dt
	if _t < 0.5:
		return
	_t = 0.0
	for id in _tempos:
		var s := Colecao.efeito_restante(jogador, id)
		if s <= 0.0:
			atualizar()
			return
		_tempos[id].text = _tempo(s)


func _tempo(s: float) -> String:
	return "Valendo: %d:%02d" % [int(s) / 60, int(s) % 60]


func atualizar() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	botoes.clear()
	_tempos.clear()
	# o que há de ingrediente, no topo
	var ing := ["orvalho_estelar", "flor_visao", "trevo_dourado", "erva_cura"]
	for i in ing.size():
		var p := PecasGinasio.painel(_lista, Rect2(392 + i * 212, 18, 204, 54), Color("#17102b"), Color("#3e5f74"), 1, 12)
		_icone(p, ing[i], Rect2(8, 7, 40, 40))
		PecasGinasio.texto(p, String(Dados.itens[ing[i]].nome), 14, Tema.TEXTO_SUAVE, Rect2(56, 4, 144, 20))
		PecasGinasio.texto(p, Rotina.milhar(Casa.quanto_tem(jogador, ing[i])), 19, Color.WHITE, Rect2(56, 22, 144, 26), 0, true)
	var l: Array = Pocoes.cfg().ordem
	for i in l.size():
		_cartao(String(l[i]), Vector2(40 + (i % 3) * 404, 88 + (i / 3) * 288))


func _icone(pai: Control, id: String, r: Rect2) -> void:
	var ic := Tema.icone_item(id, int(r.size.x))
	ic.position = r.position
	ic.set_meta("ficha_item", id)
	pai.add_child(ic)


func _cartao(id: String, pos: Vector2) -> void:
	var r := Pocoes.receita(id)
	var cor := Color(String(r.cor))
	var valendo := Colecao.efeito_ativo(jogador, id)
	var p := PecasGinasio.painel(_lista, Rect2(pos, Vector2(392, 276)), cor.darkened(0.78), cor if valendo else Color(cor, 0.55), 3 if valendo else 2, 18)
	_icone(p, id, Rect2(12, 12, 92, 92))
	PecasGinasio.texto(p, String(Dados.itens[id].nome), 23, cor.lightened(0.35), Rect2(114, 12, 268, 32), 0, true)
	var faz := PecasGinasio.texto(p, String(r.faz), 17, Color.WHITE, Rect2(114, 46, 266, 50))
	faz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	faz.set_deferred("size", Vector2(266, 50))
	if valendo:
		_tempos[id] = PecasGinasio.texto(p, _tempo(Colecao.efeito_restante(jogador, id)), 16, Tema.BOM, Rect2(114, 98, 266, 24), 0, true)
	elif id != "pocao_time":
		PecasGinasio.texto(p, "Dura %d min" % int(Colecao.dados().efeitos[id].min), 15, Tema.TEXTO_SUAVE, Rect2(114, 98, 266, 24))
	# ingredientes: tem / precisa
	var k := 0
	for i in r.ingredientes:
		var tem := Casa.quanto_tem(jogador, i)
		var quer := int(r.ingredientes[i])
		var q := PecasGinasio.painel(p, Rect2(12 + k * 124, 130, 118, 62), Color(0, 0, 0, 0.32), Tema.BOM if tem >= quer else Color("#b8565e"), 1, 10)
		_icone(q, i, Rect2(8, 11, 40, 40))
		PecasGinasio.texto(q, "%s/%d" % [str(tem) if tem < 1000 else "999+", quer], 18, Color.WHITE if tem >= quer else Color("#ff9aa0"), Rect2(50, 18, 66, 26), 1, true)
		k += 1
	var pode := Pocoes.quantas(jogador, id)
	var tenho := jogador.inventario.quantidade(id)
	var f := PecasGinasio.botao(p, "Preparar" if pode < 2 else "Preparar (dá %d)" % mini(pode, 99), Rect2(12, 206, 180, 56), func(): _fazer(id), pode > 0 and tenho == 0, 17)
	f.disabled = pode < 1
	var b := PecasGinasio.botao(p, "Beber (%d)" % tenho, Rect2(200, 206, 180, 56), func(): _beber(id), tenho > 0, 17)
	b.disabled = tenho < 1
	botoes[id] = {"fazer": f, "beber": b}


func _fazer(id: String) -> void:
	if not Pocoes.fazer(jogador, id):
		return
	Som.efeito("bonus")
	_dizer("%s pronta. Beba agora ou guarde na mochila." % Dados.itens[id].nome)


func _beber(id: String) -> void:
	var erro := Pocoes.beber(jogador, id)
	if erro == "":
		Som.efeito("cura" if id == "pocao_time" else "bonus")
	_dizer(erro if erro != "" else ("O time inteiro está de pé e curado." if id == "pocao_time" else "%s Boa caçada!" % String(Pocoes.receita(id).faz)), erro == "")


func _dizer(t: String, bom := true) -> void:
	_msg.text = t
	_msg.add_theme_color_override("font_color", Tema.BOM if bom else Tema.OURO)
	mudou.emit()
	atualizar()
