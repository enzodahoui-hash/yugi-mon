class_name TelaLendarias
extends Control
## As sete Raids Lendárias da semana (30/12): quem está em cada reino, o que já foi vencido e como chegar.
## Antes do nível delas a tela abre igual, com as criaturas à vista: é o motivo para subir.

signal ir(torre: String)

var jogador: Jogador
var mapa: Mapa
var botoes := {}  # testes: reino -> botão


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var c: Dictionary = Raids.dados().lendaria
	var aberto := jogador.nivel >= int(c.nivel)
	PecasGinasio.fundo(self, Color("#a8701a"))
	PecasGinasio.texto(self, "Raids Lendárias", 34, Tema.OURO, Rect2(30, 14, 600, 46), 0, true)
	PecasGinasio.texto(self, "Uma lendária em cada reino, toda semana. Outros magos entram na luta com você." if aberto else "Abrem no nível de mago %d. Você está no %d." % [int(c.nivel), jogador.nivel], 17,
		Color.WHITE if aberto else Color("#ffd0a0"), Rect2(32, 60, 800, 28))
	var agora := Raids.agora()
	PecasGinasio.texto(self, "Trocam em %s" % Eventos.duracao(Eventos._segunda(agora) + 7 * 86400 - agora), 18, Tema.OURO, Rect2(850, 24, 400, 28), 2, true)
	var pg := Raids.pergaminhos(jogador)
	PecasGinasio.texto(self, "Pergaminhos de Fenda: %d" % pg, 16, Color.WHITE if pg > 0 else Color("#ffb0a8"), Rect2(850, 54, 400, 26), 2)
	var l := Raids.lendarias_da_semana(jogador)
	for i in l.size():
		var em_cima := i < 4
		var larg := 296.0
		var n := 4 if em_cima else 3
		var x0 := (1280.0 - n * larg - (n - 1) * 12.0) / 2.0
		_carta(l[i], Rect2(x0 + (i if em_cima else i - 4) * (larg + 12.0), 100 if em_cima else 382, larg, 270), aberto)


func _carta(x: Dictionary, r: Rect2, aberto: bool) -> void:
	var e: Dictionary = Dados.especies[String(x.chefe)]
	var cor := Tema.cor_elemento(String(x.reino))
	var p := PecasGinasio.painel(self, r, Color("#1d1430").lerp(cor, 0.2), Tema.BOM if x.vencida else cor.lightened(0.15), 3)
	PecasGinasio.texto(p, String(Dados.reinos.reinos[String(x.reino)].nome).trim_prefix("Reino de "), 16, cor.lightened(0.55), Rect2(14, 8, 200, 24), 0, true)
	for k in (e.elementos as Array).size():
		PecasGinasio.figura(p, "res://arte/itens/tipo_%s.png" % e.elementos[k], Rect2(r.size.x - 42 - k * 32, 8, 28, 28), false)
	var m := Mistico.criar(String(x.chefe), 30, RandomNumberGenerator.new())
	m.ajustar_sexo()
	var a := PecasGinasio.criatura(p, m, Rect2(r.size.x / 2.0 - 78, 26, 156, 156))
	if x.vencida:
		a.modulate = Color(0.6, 0.6, 0.7)
	PecasGinasio.texto(p, String(e.nome), 21, Tema.OURO, Rect2(6, 182, r.size.x - 12, 30), 1, true)
	if x.vencida:
		PecasGinasio.texto(p, "Vencida nesta semana", 16, Color("#b8ffb0"), Rect2(6, 228, r.size.x - 12, 26), 1, true)
		return
	var aqui: Array = Raids.fendas_de(jogador, mapa.id).filter(func(f): return bool(f.get("lendaria", false)) and String(f.chefe) == String(x.chefe) and f.has("torre")) if mapa and mapa.reino == String(x.reino) else []
	if not aqui.is_empty():
		botoes[String(x.reino)] = PecasGinasio.botao(p, "Ir até lá", Rect2(r.size.x / 2.0 - 80, 214, 160, 44), func(): ir.emit(String(aqui[0].torre)), true, 16)
	else:
		PecasGinasio.texto(p, "Numa torre deste reino" if aberto else "Espera o nível %d" % int(Raids.dados().lendaria.nivel), 15, Tema.TEXTO_SUAVE, Rect2(6, 229, r.size.x - 12, 24), 1)
