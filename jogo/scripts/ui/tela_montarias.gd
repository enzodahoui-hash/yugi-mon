class_name TelaMontarias
extends Control
## Loja de Lumes: montarias, montar nas próprias criaturas (segunda aba) e trocas do dia (terceira).

signal mudou

var jogador: Jogador
var aba := 0  # 0 = compradas, 1 = minhas criaturas, 2 = trocas de Lumes
var pagina := 0
var botoes := {}  # testes
var _msg := ""
var _festa: Control = null  # a cena de quando a lendária é comprada
var _ruim := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal") and c != _festa:
			c.queue_free()
	botoes = {}
	var cor := Color("#dca23a")
	PecasGinasio.fundo(self, cor)
	PecasGinasio.texto(self, "Montarias", 36, Tema.OURO, Rect2(40, 20, 600, 48), 0, true)
	var minhas := Montarias.misticos(jogador)
	for k in 3:
		var b := PecasGinasio.botao(self, ["Compradas", "Minhas criaturas (%d)" % minhas.size(), "Trocas"][k], Rect2([250, 400, 660][k], 22, [142, 252, 130][k], 44), _trocar_aba.bind(k), aba == k, 17)
		botoes["aba%d" % k] = b
	PecasGinasio.texto(self, "Valem ao ar livre. Monte e desça com o botão Montar ou a tecla Shift.", 17, Tema.TEXTO_SUAVE, Rect2(42, 70, 760, 28))
	var pl := PecasGinasio.painel(self, Rect2(880, 22, 360, 66), Color("#1d1430"), cor, 2)
	PecasGinasio.figura(pl, "res://arte/itens/lume.png", Rect2(12, 5, 56, 56))
	PecasGinasio.texto(pl, "%d Lumes" % Ginasios.lumes(jogador), 24, Color("#ffe27a"), Rect2(80, 6, 270, 32), 0, true)
	PecasGinasio.texto(pl, "Ganhe defendendo torres", 15, Tema.TEXTO_SUAVE, Rect2(80, 38, 270, 22))
	if aba == 1:
		_criaturas(minhas)
	elif aba == 2:
		_trocas()
	else:
		_compradas(cor)
	PecasGinasio.texto(self, _msg if _msg != "" else ["Montado, cada casa conta um pouco menos para os ovos, mas você anda bem mais: no fim eles chocam antes.",
		"Quanto mais rara, mais rápida. Enquanto ela leva você, o companheiro descansa.",
		"Lumes vêm dos ginásios: derrube torres, deixe guardiãs e faça o rush do dia. As trocas voltam todo dia."][aba], 16, (Color("#ffb0a8") if _ruim else Color("#b8ffb0")) if _msg != "" else Tema.TEXTO_SUAVE, Rect2(40, 630, 1050, 50))
	if _festa:
		move_child(_festa, -1)
	for n in get_children():
		if n.has_meta("fechar_modal"):
			move_child(n, -1)
			break


func _trocar_aba(k: int) -> void:
	aba = k
	pagina = 0
	_msg = ""
	Som.efeito("ui_clique")
	_montar.call_deferred()


## Trocas do dia: itens que ajudam a capturar, evoluir e defender torres.
func _trocas() -> void:
	var l: Array = Ginasios.cfg().loja.itens
	for i in l.size():
		var o: Dictionary = l[i]
		var id := String(o.id)
		var p := PecasGinasio.painel(self, Rect2(40 + (i % 5) * 242, 108 + floori(i / 5.0) * 256, 232, 246), Color("#1d1430"), Color("#8d7ab8"), 2, 16)
		PecasGinasio.figura(p, "res://arte/itens/%s.png" % Rotina.icone_item(id), Rect2(76, 12, 80, 80))
		PecasGinasio.texto(p, "%d× %s" % [int(o.qtd), Rotina.nome_item(id)], 16, Color.WHITE, Rect2(4, 98, 224, 28), 1, true)
		PecasGinasio.texto(p, "Hoje: %d de %d" % [Ginasios.trocas_hoje(jogador, id), int(o.por_dia)], 14, Tema.TEXTO_SUAVE, Rect2(8, 128, 216, 22), 1)
		PecasGinasio.texto(p, "%d Lumes" % int(o.preco), 20, Color("#ffe27a"), Rect2(8, 152, 216, 30), 1, true)
		var fora := Ginasios.motivo_troca(jogador, o)
		var b := PecasGinasio.botao(p, "Trocar" if fora == "" else fora, Rect2(26, 190, 180, 44), func():
			var r := Ginasios.trocar(jogador, o)
			_ruim = r != ""
			_msg = r if _ruim else "Você recebeu %d× %s." % [int(o.qtd), Rotina.nome_item(id)]
			Som.efeito("ui_erro" if _ruim else "doce")
			if not _ruim:
				mudou.emit()
			_montar.call_deferred(), fora == "", 16)
		b.disabled = fora != ""
		botoes["troca_" + id] = b


## As criaturas que levam o mago, dez por página.
func _criaturas(minhas: Array) -> void:
	if minhas.is_empty():
		PecasGinasio.texto(self, "Nenhuma criatura sua consegue levar você ainda.", 26, Color.WHITE, Rect2(140, 270, 1000, 40), 1, true)
		PecasGinasio.texto(self, "Procure lendárias, raras e formas finais grandes de 4 patas. Quando uma serve, a ficha dela mostra o botão Montar.", 18, Tema.TEXTO_SUAVE, Rect2(240, 320, 800, 70), 1)
		return
	var paginas := ceili(minhas.size() / 10.0)
	pagina = clampi(pagina, 0, paginas - 1)
	for i in mini(10, minhas.size() - pagina * 10):
		var mi: Mistico = minhas[pagina * 10 + i]
		var nela: bool = Montarias.estado(jogador).montado and Montarias.escolhida(jogador) == mi
		var el := Tema.cor_elemento(mi.elementos[0])
		var p := PecasGinasio.painel(self, Rect2(40 + (i % 5) * 242, 108 + floori(i / 5.0) * 254, 232, 246), Color("#1d1430").lerp(el, 0.22), Tema.OURO if nela else el.darkened(0.2), 4 if nela else 2, 16)
		PecasGinasio.criatura(p, mi, Rect2(46, 8, 140, 122), nela)
		PecasGinasio.texto(p, mi.nome_exibido(), 18, Tema.OURO if nela else Color.WHITE, Rect2(6, 132, 220, 26), 1, true)
		PecasGinasio.texto(p, "Velocidade ×%s  ·  PM %d" % [str(Montarias.vel_mistico(mi)).replace(".", ","), mi.pm()], 14, Color("#8fe3ff"), Rect2(6, 158, 220, 22), 1)
		var fora := Montarias.motivo_mistico(jogador, mi)
		var b := PecasGinasio.botao(p, "Descer" if nela else ("Montar" if fora == "" else "Ocupada"), Rect2(36, 190, 160, 42), _acao_mistico.bind(mi), not nela and fora == "", 17)
		b.disabled = fora != ""
		b.tooltip_text = fora
		botoes[mi.uid] = b
	if paginas > 1:
		PecasGinasio.botao(self, "◀", Rect2(900, 664, 52, 44), _virar.bind(-1)).disabled = pagina == 0
		PecasGinasio.texto(self, "%d / %d" % [pagina + 1, paginas], 18, Color.WHITE, Rect2(956, 672, 70, 28), 1)
		PecasGinasio.botao(self, "▶", Rect2(1030, 664, 52, 44), _virar.bind(1)).disabled = pagina == paginas - 1


func _virar(passo: int) -> void:
	pagina += passo
	_montar.call_deferred()


func _acao_mistico(mi: Mistico) -> void:
	var e := Montarias.estado(jogador)
	_ruim = false
	if e.montado and Montarias.escolhida(jogador) == mi:
		e.montado = false
		_msg = "Você desceu de %s." % mi.nome_exibido()
	else:
		var r := Montarias.montar_mistico(jogador, mi)
		_ruim = r != ""
		_msg = r if _ruim else "%s vai levar você!" % mi.nome_exibido()
	if _ruim:
		Som.efeito("ui_erro")
	else:
		Som.voz_de(mi)
		mudou.emit()
	_montar.call_deferred()


func _compradas(cor: Color) -> void:
	var e := Montarias.estado(jogador)
	var i := 0
	for id in Montarias.cfg().ordem:
		var inf := Montarias.info(id)
		var tem := Montarias.tem(jogador, id)
		var usa: bool = tem and String(e.usa) == id
		var p := PecasGinasio.painel(self, Rect2(40 + i * 303, 112, 291, 500), Color("#1d1430").lerp(cor, 0.16 if usa else 0.04), Tema.OURO if usa else (Color("#8d7ab8") if tem else Color("#4a3a6e")), 4 if usa else 2, 18)
		var f := PecasGinasio.painel(p, Rect2(16, 16, 259, 190), Color("#2c2046"), Color(1, 1, 1, 0.12), 1)
		var lenda: bool = inf.get("lendaria", false)
		var v := Vitrine.new()  # todas aparecem em movimento
		v.size = f.size
		v.arte = {"vassoura": "vassoura_%d", "tapete": "tapete_lado_%d"}.get(id, id + "_lado")
		v.raios = lenda
		v.voa = inf.flutua
		v.clip_contents = true
		f.add_child(v)
		PecasGinasio.texto(p, String(inf.nome), 22, Tema.OURO if usa else Color.WHITE, Rect2(8, 214, 275, 32), 1, true)
		PecasGinasio.texto(p, "Velocidade ×%s%s" % [str(inf.vel).replace(".", ","), "  ·  flutua" if inf.flutua else ""], 16, Color("#8fe3ff"), Rect2(8, 246, 275, 26), 1)
		PecasGinasio.texto(p, String(inf.texto), 15, Tema.TEXTO, Rect2(18, 268 if lenda else 280, 255, 110), 1)
		if lenda and not tem:
			var y := 337
			for x in Montarias.provas(jogador, id):
				PecasGinasio.texto(p, x.texto, 13, Color("#b8ffb0") if x.ok else Tema.TEXTO_SUAVE, Rect2(16, y, 206, 20), 0)
				PecasGinasio.texto(p, "✓" if x.ok else "%d/%d" % [x.tem, x.meta], 13, Color("#b8ffb0") if x.ok else Color("#ffcf7a"), Rect2(216, y, 60, 20), 2, true)
				y += 17
		if not tem:
			var l := PecasGinasio.painel(p, Rect2(76, 407 if lenda else 394, 140, 32 if lenda else 36), Color(0, 0, 0, 0.35), cor, 1, 18)
			PecasGinasio.figura(l, "res://arte/itens/lume.png", Rect2(12, 4, 28, 28))
			PecasGinasio.texto(l, str(int(inf.preco)), 19, Color("#ffe27a"), Rect2(46, 5, 84, 26), 0, true)
		var t := "Descer" if usa and e.montado else ("Montar" if tem else "Comprar")
		var b := PecasGinasio.botao(p, t, Rect2(45, 441 if lenda and not tem else 438, 201, 40 if lenda and not tem else 48), _acao.bind(id), not tem or not usa, 18)
		if not tem and Ginasios.lumes(jogador) < int(inf.preco):
			b.disabled = true
			b.text = "Faltam %d" % (int(inf.preco) - Ginasios.lumes(jogador))
		elif not tem and not Montarias.provada(jogador, id):
			b.disabled = true
			b.text = "Faltam provas"
		botoes[id] = b
		i += 1


func _acao(id: String) -> void:
	var e := Montarias.estado(jogador)
	var inf := Montarias.info(id)
	_ruim = false
	if not Montarias.em_terra and (e.usa == id and e.montado or not inf.flutua):
		_msg = "Vá até terra firme primeiro."
		_ruim = true
	elif not Montarias.tem(jogador, id):
		var r := Montarias.comprar(jogador, id)
		_ruim = r != ""
		_msg = r if _ruim else "%s é sua! Já está pronta para você montar." % inf.nome
		if not _ruim:
			Som.jingle("conquista_jingle")
			if inf.get("lendaria", false):
				_celebrar(inf)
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


## A cena do troféu: a vassoura cruza a tela, para no centro e brilha. Toque ou Enter fecha.
func _celebrar(inf: Dictionary) -> void:
	_festa = Control.new()
	_festa.size = Vector2(1280, 720)
	_festa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_festa)
	var preto := ColorRect.new()
	preto.color = Color(0.03, 0.02, 0.09)
	preto.size = _festa.size
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_festa.add_child(preto)
	var v := Vitrine.new()
	v.size = _festa.size
	v.esc = 3.0
	v.entrada = 0.0
	_festa.add_child(v)
	PecasGinasio.texto(_festa, String(inf.nome).to_upper(), 58, Tema.OURO, Rect2(0, 70, 1280, 80), 1, true)
	PecasGinasio.texto(_festa, "O troféu mais raro dos reinos agora é seu.", 22, Color("#cfe9ff"), Rect2(0, 146, 1280, 36), 1)
	PecasGinasio.botao(_festa, "Voar!", Rect2(530, 610, 220, 60), func():
		if _festa:
			_festa.queue_free()
			_festa = null, true, 24)


## A montaria voando na vitrine: o céu passa e a arte ondula. A lendária ainda ganha raios girando.
class Vitrine extends Control:
	var esc := 1.0
	var arte := "vassoura_%d"
	var raios := true
	var voa := true
	var entrada := 1.0  # 0 = ainda fora da tela
	var _t := 0.0
	var _q: Array[Texture2D] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if "%d" in arte:
			for i in 4:
				_q.append(load("res://arte/mapa/montaria_%s.png" % (arte % i)))
			return
		var folha: Texture2D = load("res://arte/mapa/montaria_%s.png" % arte)
		for i in range(4, 10):  # os quadros da corrida
			var a := AtlasTexture.new()
			a.atlas = folha
			a.region = Rect2(i * folha.get_width() / 10.0, 0, folha.get_width() / 10.0, folha.get_height())
			_q.append(a)

	func _process(dt: float) -> void:
		_t += dt
		entrada = minf(1.0, entrada + dt / 1.1)
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var raio := size.length() * 0.6
		for i in 12 if raios else 0:
			var a := _t * 0.18 + i * TAU / 12.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * raio, c + Vector2.from_angle(a + 0.24) * raio]), Color(0.42, 0.62, 1.0, 0.10 * entrada))
		for i in 26:  # o céu corre para trás
			var v := 40.0 + (i * 37) % 90
			var x := fposmod(i * 97.0 + _t * v * esc, size.x + 40.0) - 20.0
			var y := fposmod(i * 61.0, size.y)
			draw_line(Vector2(x, y), Vector2(x + v * 0.16 * esc, y), Color(0.75, 0.9, 1.0, 0.25 + 0.35 * absf(sin(_t * 2.0 + i))), 1.0 * esc)
		var tam := _q[0].get_size() * esc
		var e := 1.0 - pow(1.0 - entrada, 3.0)
		var p := c + Vector2(lerpf(size.x, 0.0, e), sin(_t * 2.2) * 5.0 * esc if voa else 14.0)
		draw_set_transform(p, -0.10 + sin(_t * 1.4) * 0.03 if voa else 0.0)
		draw_texture_rect(_q[int(_t * (9.0 if voa else 12.0)) % _q.size()], Rect2(-tam / 2.0, tam), false)
		draw_set_transform(Vector2.ZERO)
		if entrada < 1.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.95, 1.0, 0.5 * sin(entrada * PI)))
