class_name TelaInvasao
extends Control
## Janela da Invasão Dourada: quem veio, quanto tempo falta, o que cada um solta e o botão que leva até lá.

signal ir
const OURO := InvasaoUI.OURO
var jogador: Jogador
var destino: Dictionary = {}
var aqui := false
var btn_ir: Button
var _tempo: Label
var _fase := ""


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasGinasio.fundo(self, Color(0.05, 0.03, 0.02, 0.82))
	PecasGinasio.painel(self, Rect2(150, 96, 980, 528), Color("#2a1c0c"), OURO, 3, 20)
	var e := Invasao.estado(jogador)
	_fase = Invasao.fase(jogador)
	PecasGinasio.figura(self, "res://arte/itens/invasao.png", Rect2(182, 116, 76, 76))
	PecasGinasio.texto(self, "Invasão Dourada", 34, OURO, Rect2(272, 116, 560, 44))
	_tempo = PecasGinasio.texto(self, "", 18, Color.WHITE, Rect2(274, 162, 830, 28))
	var alfas: Array = e.alfas if _fase != "" else []
	var n := maxi(1, alfas.size())
	for i in alfas.size():
		var a: Dictionary = alfas[i]
		var r := Rect2(640 - (n * 216 - 16) / 2.0 + i * 216, 210, 200, 214)
		PecasGinasio.painel(self, r, Color("#3d2a10") if not a.caiu else Color("#1f2a1a"), OURO if not a.caiu else Tema.BOM, 2, 14)
		var arte := TextureRect.new()
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arte.texture = load("res://arte/criaturas/%s.png" % a.sp)
		arte.position = r.position + Vector2(20, 10)
		arte.size = Vector2(160, 140)
		arte.modulate = Color(1.2, 1.06, 0.76) if not a.caiu else Color(0.45, 0.5, 0.45)
		add_child(arte)
		PecasGinasio.texto(self, String(Dados.especies[a.sp].nome), 18, Color.WHITE, Rect2(r.position + Vector2(6, 152), Vector2(188, 26)), 1)
		PecasGinasio.texto(self, "Vencido" if a.caiu else "Solta 1 " + Rotina.nome_item(String(Invasao.cfg().bau)), 15, Tema.BOM if a.caiu else OURO, Rect2(r.position + Vector2(6, 180), Vector2(188, 24)), 1)
	if alfas.is_empty():
		var c := Invasao.cfg()
		var regras := ["Um aviso chega %d minutos antes. Depois, %d Alfas dourados tomam um dos reinos abertos por %d minutos." % [int(c.aviso_s) / 60, int(c.quantos), int(c.dura_s) / 60],
			"Eles aparecem no mapa e no minimapa. Cada um solta 1 %s, e vencer todos dá mais 1 %s." % [Rotina.nome_item(String(c.bau)), Rotina.nome_item(String(c.bau_todos))],
			"São como os Alfas da grama: mais fortes que o seu time e com um golpe que pede Defender.",
			"Até %d por dia. O tempo só conta com o jogo aberto e fora da Vigília." % int(c.por_dia)]
		for i in regras.size():
			PecasGinasio.figura(self, "res://arte/itens/invasao.png", Rect2(200, 222 + i * 78, 40, 40))
			var l := PecasGinasio.texto(self, regras[i], 18, Tema.TEXTO, Rect2(258, 216 + i * 78, 830, 52))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		PecasGinasio.texto(self, "Vença os %d e leve mais 1 %s." % [alfas.size(), Rotina.nome_item(String(Invasao.cfg().bau_todos))], 19, OURO, Rect2(150, 440, 980, 28), 1)
		btn_ir = PecasGinasio.botao(self, "", Rect2(470, 484, 340, 56), func(): ir.emit(), true, 20)
		btn_ir.text = ("Ir até o mais perto" if _fase == "valendo" else "Eles chegam aqui: prepare-se") if aqui else "Viajar para %s" % String(destino.get("nome", "")).trim_prefix("Reino de ")
		btn_ir.disabled = aqui and _fase == "aviso"
	PecasGinasio.texto(self, "Hoje ainda %s." % ("vem mais %d" % Invasao.restam_hoje(jogador) if Invasao.restam_hoje(jogador) > 1 else ("vem mais 1" if Invasao.restam_hoje(jogador) == 1 else "não vem outra: amanhã tem mais %d" % int(Invasao.cfg().por_dia))), 16, Tema.TEXTO_SUAVE, Rect2(150, 566, 980, 26), 1)
	_process(0.0)


func _process(_dt: float) -> void:
	var e := Invasao.estado(jogador)
	var t := Eventos.agora()
	var onde := String(destino.get("nome", ""))
	match Invasao.fase(jogador):
		"aviso":
			_tempo.text = "Chegam ao %s em %s. Cure o time e guarde poções." % [onde, PecasGinasio.relogio(int(e.ini) - t)]
		"valendo":
			_tempo.text = "Estão no %s. Vão embora em %s." % [onde, PecasGinasio.relogio(int(e.fim) - t)]
		_:
			_tempo.text = "Agora nenhum reino está sob ataque." if Invasao.restam_hoje(jogador) > 0 else "As invasões de hoje já passaram."
