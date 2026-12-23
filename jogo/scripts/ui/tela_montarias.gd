class_name TelaMontarias
extends Control
## Estábulo de montarias: comprar com Lumes e escolher qual usar.

signal mudou

var jogador: Jogador
var em_terra := true  # sobre a água não dá para trocar por uma que não flutua
var botoes := {}  # testes
var _msg := ""
var _ruim := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	botoes = {}
	var cor := Color("#dca23a")
	PecasGinasio.fundo(self, cor)
	PecasGinasio.texto(self, "Montarias", 36, Tema.OURO, Rect2(40, 20, 600, 48), 0, true)
	PecasGinasio.texto(self, "Valem ao ar livre. Monte e desça com o botão Montar ou a tecla Shift.", 17, Tema.TEXTO_SUAVE, Rect2(42, 70, 760, 28))
	var pl := PecasGinasio.painel(self, Rect2(880, 22, 360, 66), Color("#1d1430"), cor, 2)
	PecasGinasio.figura(pl, "res://arte/itens/lume.png", Rect2(12, 5, 56, 56))
	PecasGinasio.texto(pl, "%d Lumes" % Ginasios.lumes(jogador), 24, Color("#ffe27a"), Rect2(80, 6, 270, 32), 0, true)
	PecasGinasio.texto(pl, "Ganhe defendendo torres", 15, Tema.TEXTO_SUAVE, Rect2(80, 38, 270, 22))
	var e := Montarias.estado(jogador)
	var i := 0
	for id in Montarias.cfg().ordem:
		var inf := Montarias.info(id)
		var tem := Montarias.tem(jogador, id)
		var usa: bool = tem and String(e.usa) == id
		var p := PecasGinasio.painel(self, Rect2(40 + i * 303, 112, 291, 500), Color("#1d1430").lerp(cor, 0.16 if usa else 0.04), Tema.OURO if usa else (Color("#8d7ab8") if tem else Color("#4a3a6e")), 4 if usa else 2, 18)
		var f := PecasGinasio.painel(p, Rect2(16, 16, 259, 190), Color("#2c2046"), Color(1, 1, 1, 0.12), 1)
		PecasGinasio.figura(f, "res://arte/itens/montaria_%s.png" % id, Rect2(45, 10, 170, 170), false)
		PecasGinasio.texto(p, String(inf.nome), 22, Tema.OURO if usa else Color.WHITE, Rect2(8, 214, 275, 32), 1, true)
		PecasGinasio.texto(p, "Velocidade ×%s%s" % [str(inf.vel).replace(".", ","), "  ·  flutua" if inf.flutua else ""], 16, Color("#8fe3ff"), Rect2(8, 246, 275, 26), 1)
		PecasGinasio.texto(p, String(inf.texto), 15, Tema.TEXTO, Rect2(18, 280, 255, 110), 1)
		if not tem:
			var l := PecasGinasio.painel(p, Rect2(76, 394, 140, 36), Color(0, 0, 0, 0.35), cor, 1, 18)
			PecasGinasio.figura(l, "res://arte/itens/lume.png", Rect2(12, 4, 28, 28))
			PecasGinasio.texto(l, str(int(inf.preco)), 19, Color("#ffe27a"), Rect2(46, 5, 84, 26), 0, true)
		var t := "Descer" if usa and e.montado else ("Montar" if tem else "Comprar")
		var b := PecasGinasio.botao(p, t, Rect2(45, 438, 201, 48), _acao.bind(id), not tem or not usa, 18)
		if not tem and Ginasios.lumes(jogador) < int(inf.preco):
			b.disabled = true
			b.text = "Faltam %d" % (int(inf.preco) - Ginasios.lumes(jogador))
		botoes[id] = b
		i += 1
	PecasGinasio.texto(self, _msg if _msg != "" else "Montado, cada casa conta um pouco menos para os ovos, mas você anda bem mais: no fim eles chocam antes.", 16, (Color("#ffb0a8") if _ruim else Color("#b8ffb0")) if _msg != "" else Tema.TEXTO_SUAVE, Rect2(40, 630, 1050, 50))
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _acao(id: String) -> void:
	var e := Montarias.estado(jogador)
	var inf := Montarias.info(id)
	_ruim = false
	if not em_terra and (e.usa == id and e.montado or not inf.flutua):
		_msg = "Vá até terra firme primeiro."
		_ruim = true
	elif not Montarias.tem(jogador, id):
		var r := Montarias.comprar(jogador, id)
		_ruim = r != ""
		_msg = r if _ruim else "%s é sua! Já está pronta para você montar." % inf.nome
		if not _ruim:
			Som.jingle("conquista_jingle")
	elif e.usa == id and e.montado:
		e.montado = false
		_msg = "Você desceu."
	else:
		Montarias.escolher(jogador, id)
		_msg = "Você está usando: %s." % inf.nome
		Som.efeito("ui_clique")
	if _ruim:
		Som.efeito("ui_erro")
	else:
		mudou.emit()
	_montar.call_deferred()
