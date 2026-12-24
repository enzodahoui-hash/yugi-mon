class_name TelaCaptura
extends Control
## Tela de captura com arremesso (Fase H7). O Místico fica no centro, num círculo de magia, com um anel
## de precisão que encolhe e cresce (verde fácil, amarelo, vermelho difícil). O selo fica embaixo: arraste
## e solte para cima (a força vem da velocidade); girar o selo em círculo antes de soltar faz a curva.
## Frutas (1 por arremesso) e a Carta de Aprisionamento ficam ao lado. Regras em core/captura.gd.
## Usada depois da raid (selos de raid = chances) e na natureza (cada arremesso gasta um selo seu).

signal terminou(resultado: String)

var jogador: Jogador
var sessao: Captura
## Natureza: cada arremesso gasta um selo da mochila (escolhido aqui). Raid: os selos são as chances.
var usa_selos_do_jogador := false
var titulo := ""
var local := "Fenda de raid"

const CENTRO := Vector2(640, 300)
const RAIO_ANEL := 150.0
const ORIGEM := Vector2(640, 640)
const COR_SELO := {"raid": Color("#b07cff"), "cobre": Color("#c87533"), "prata": Color("#d8dde6"), "ouro": Color("#f2c14e")}

var _t := 0.0
var _arte: ArteCriatura
var _selo_pos := ORIGEM
var _arrastando := false
var _pontos: Array = []  # [posição, tempo em ms]
var _giro := 0.0  # ângulo somado em volta do selo durante o arrasto
var _ang_ant := INF
var _voando := false
var fruta := ""
var selo := "cobre"
var _msg: Label
var _info: Label
var _lado: VBoxContainer
var ocupado := false  # animando um arremesso (testes e prints)
var ultimo: Dictionary = {}


func _ready() -> void:
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # só as âncoras deixavam a tela com tamanho zero no mundo: sem fundo e sem arrasto
	mouse_filter = Control.MOUSE_FILTER_STOP
	Som.entrar(self, "batalha_raid" if not usa_selos_do_jogador else "batalha_selvagem")
	Som.voz_de(sessao.mistico)
	sessao.bonus_captura = Captura.bonus_do_mago(jogador)
	_arte = ArteCriatura.new()
	_arte.de_mistico(sessao.mistico)
	_arte.size = Vector2(280, 280)
	_arte.position = CENTRO - Vector2(140, 170)
	_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arte.pivot_offset = Vector2(140, 170)
	add_child(_arte)
	_frente = Control.new()
	_frente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frente.draw.connect(_desenhar_frente)
	add_child(_frente)
	var t := Tema.label(titulo if titulo != "" else "Capture %s!" % sessao.mistico.nome_exibido(), 30, Tema.OURO, true)
	t.position = Vector2(0, 14)
	t.size = Vector2(1280, 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	_info = Tema.label("", 16, Tema.TEXTO)
	_info.position = Vector2(0, 54)
	_info.size = Vector2(1280, 24)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_info)
	_msg = Tema.label("", 44, Tema.OURO, true)
	_msg.add_theme_constant_override("outline_size", 10)
	_msg.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_msg.position = Vector2(0, 470)
	_msg.size = Vector2(1280, 60)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_msg)
	_lado = VBoxContainer.new()
	_lado.position = Vector2(28, 110)
	_lado.custom_minimum_size = Vector2(300, 0)
	_lado.add_theme_constant_override("separation", 8)
	add_child(_lado)
	if usa_selos_do_jogador:
		for sid in ["ouro", "prata", "cobre"]:
			if jogador.inventario.quantidade("selo_" + sid) > 0:
				selo = sid
				break
	_montar_lado()


# ---------------------------------------------------------------- painel do lado

func _montar_lado() -> void:
	if not _lado:
		return
	for c in _lado.get_children():
		c.queue_free()
	_lado.add_child(Tema.label("Fruta (1 por arremesso)", 17, Tema.OURO, true))
	for id in ["jabuticaba_runica", "pitanga_dourada", "caja_gemeo"]:
		var q := jogador.inventario.quantidade(id) if jogador else 0
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		_lado.add_child(h)
		h.add_child(Tema.icone_item(id, 40))
		var b := Tema.botao("%s%s ×%d" % ["✔ " if fruta == id else "", Dados.itens[id].nome, q], func():
			fruta = "" if fruta == id else id
			_montar_lado())
		b.disabled = q <= 0 or _voando
		b.tooltip_text = String(Dados.itens[id].texto)
		b.custom_minimum_size = Vector2(250, 40)
		h.add_child(b)
	if usa_selos_do_jogador:
		_lado.add_child(Tema.label("Selo", 17, Tema.OURO, true))
		for sid in ["cobre", "prata", "ouro"]:
			var q := jogador.inventario.quantidade("selo_" + sid)
			var b := Tema.botao("%s%s ×%d" % ["✔ " if selo == sid else "", Dados.config_cartas.selos[sid].nome, q], func():
				selo = sid
				_montar_lado())
			b.disabled = q <= 0
			_lado.add_child(b)
	var cartas := int(jogador.inventario.cartas.get("aprisionamento", 0)) if jogador else 0
	if cartas > 0:
		var ca := Tema.botao("Carta de Aprisionamento ×%d (captura garantida)" % cartas, _usar_carta, true)
		ca.disabled = _voando or sessao.acabou()
		_lado.add_child(ca)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 16)
	_lado.add_child(esp)
	var d := Tema.botao_sair("✕  Sair da batalha (deixar ir)", func():
		sessao.desistir()
		_fim())
	d.disabled = _voando or sessao.acabou()
	_lado.add_child(d)
	_atualizar_info()


func _atualizar_info() -> void:
	var dif: String = {"facil": "fácil", "media": "média", "dificil": "difícil"}[Captura.dificuldade(sessao.mistico)]
	if usa_selos_do_jogador:
		sessao.selo_mult = float(Dados.config_cartas.selos[selo].multiplicador)  # a chance mostrada é a do selo escolhido
	var ch := sessao.chance("muito_boa", false, fruta)
	_info.text = "Chances: %d/%d   ·   Dificuldade: %s   ·   com acerto Muito boa: %d%%" % [sessao.chances, sessao.chances_total, dif, roundi(ch * 100)]
	if sessao.fica:
		_info.text = "Lendária: ela fica, sem limite de arremessos   ·   com acerto Muito boa: %d%%   ·   risco de fugir se falhar: %d%%" % [roundi(ch * 100), roundi(Captura.risco_fuga(selo, fruta) * 100)]
	if sessao.erros_ouro > 0:
		_info.text += "   ·   chance +%d%% pelas falhas" % roundi(sessao.bonus_erros() * 100)
	if usa_selos_do_jogador and selos_restantes() <= 0:
		_info.text += "   ·   sem selos!"


func selos_restantes() -> int:
	return jogador.inventario.quantidade("selo_" + selo) if usa_selos_do_jogador else sessao.chances


func _cor_anel() -> Color:
	return {"facil": Color("#7dffa0"), "media": Color("#ffd76a"), "dificil": Color("#ff6b5a")}[Captura.dificuldade(sessao.mistico)]


func anel() -> float:
	return Captura.anel_em(_t)


# ---------------------------------------------------------------- arrasto e arremesso

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()
	if _frente:
		_frente.queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if _voando or sessao.acabou():
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed and ev.position.distance_to(ORIGEM) < 80.0 and selos_restantes() > 0:
			_arrastando = true
			_pontos = [[ev.position, Time.get_ticks_msec()]]
			_giro = 0.0
			_ang_ant = INF
		elif not ev.pressed and _arrastando:
			_arrastando = false
			_soltar()
	elif ev is InputEventMouseMotion and _arrastando:
		_selo_pos = ev.position
		_pontos.append([ev.position, Time.get_ticks_msec()])
		var rel: Vector2 = ev.position - ORIGEM
		if rel.length() > 20.0:
			var a := rel.angle()
			if _ang_ant != INF:
				_giro += wrapf(a - _ang_ant, -PI, PI)
			_ang_ant = a


func curva_armada() -> bool:
	return absf(_giro) >= TAU * float(Captura.dados().curva.voltas)


## Soltou o selo: a velocidade dos últimos 0,1 s define a direção e a força.
func _soltar() -> void:
	var agora := Time.get_ticks_msec()
	var fim: Vector2 = _pontos[-1][0]
	var ini: Vector2 = fim
	var t0: int = _pontos[-1][1]
	for p in _pontos:
		if agora - int(p[1]) <= 100:
			ini = p[0]
			t0 = int(p[1])
			break
	var dt := maxf(0.016, (agora - t0) / 1000.0)
	var v := (fim - ini) / dt
	if v.y > -350.0:  # não foi para cima: o selo volta para a mão, sem gastar a chance
		_selo_pos = ORIGEM
		return
	var dir := v.normalized()
	var alcance := v.length() * 0.34
	var precisa := (ORIGEM.y - CENTRO.y) / maxf(0.2, -dir.y)
	var ponto := ORIGEM + dir * precisa
	if alcance < precisa * 0.75:
		ponto = ORIGEM + dir * alcance  # fraco demais: cai antes
	elif alcance > precisa * 1.45:
		ponto = ORIGEM + dir * precisa * 1.5  # forte demais: passa por cima
	arremessar_para(ponto, curva_armada())


## Lança o selo até `ponto` (também usado pelos testes e prints). Curva: sai em arco, desvia um pouco.
func arremessar_para(ponto: Vector2, curva := false) -> void:
	if _voando or sessao.acabou() or selos_restantes() <= 0:
		return
	_voando = true
	ocupado = true
	if usa_selos_do_jogador:
		jogador.inventario.remover("selo_" + selo)
		sessao.selo_mult = float(Dados.config_cartas.selos[selo].multiplicador)
		sessao.selo_usado = selo
	var f := fruta
	if f != "" and jogador and not jogador.inventario.remover(f):
		f = ""
	if f != "":
		jogador.diario["frutas_usadas"] = int(jogador.diario.get("frutas_usadas", 0)) + 1
	fruta = ""
	_montar_lado()
	Som.efeito("arremesso")
	if curva:
		ponto += Vector2(sessao.rng.randf_range(-35, 35), sessao.rng.randf_range(-20, 20))
	var lado := signf(_giro) if _giro != 0.0 else 1.0
	var ctrl := (ORIGEM + ponto) * 0.5 + (Vector2(-260 * lado, -60) if curva else Vector2(0, -120))
	var de := _selo_pos
	var tw := create_tween()
	tw.tween_method(func(k: float):
		_selo_pos = de.lerp(ctrl, k).lerp(ctrl.lerp(ponto, k), k), 0.0, 1.0, 0.55)
	await tw.finished
	var acertou := ponto.distance_to(CENTRO + Vector2(0, -20)) < 100.0
	var r := sessao.arremessar(acertou, anel(), curva, f)
	ultimo = r
	await _animar(r, curva)
	_selo_pos = ORIGEM
	_giro = 0.0
	_voando = false
	ocupado = false
	_montar_lado()
	if sessao.acabou():
		_fim()


func _animar(r: Dictionary, curva: bool) -> void:
	var cor_ac := Tema.OURO
	match String(r.resultado):
		"errou":
			_mostrar("Errou!", Tema.TEXTO_SUAVE)
			Som.efeito("passo", 8.0)
			var tw := create_tween()
			tw.tween_property(self, "_selo_pos", _selo_pos + Vector2(0, 160), 0.35)
			await tw.finished
		"rebateu":
			_mostrar("%s  %s rebateu o selo!" % [Captura.dados().acertos[r.acerto].nome, sessao.mistico.nome], Tema.RUIM)
			Som.efeito("captura_falha")
			var tw := create_tween()
			tw.tween_property(_arte, "rotation", -0.25, 0.08)
			tw.tween_property(_arte, "rotation", 0.0, 0.1)
			tw.parallel().tween_property(self, "_selo_pos", _selo_pos + Vector2(420, -140), 0.4)
			EfeitosBatalha.clarao(self, CENTRO, Color.WHITE, 70, 0.2)
			await tw.finished
		_:
			_mostrar(String(Captura.dados().acertos[r.acerto].nome) + ("  Curva!" if curva else "") + ("  +%d XP" % int(r.xp)), cor_ac)
			EfeitosBatalha.clarao(self, CENTRO, COR_SELO.get(selo if usa_selos_do_jogador else "raid", Tema.OURO).lightened(0.4), 90, 0.3)
			var tw := create_tween().set_parallel()
			tw.tween_property(_arte, "scale", Vector2(0.05, 0.05), 0.25)
			tw.tween_property(_arte, "modulate", Color(3, 3, 3, 0), 0.25)
			tw.tween_property(self, "_selo_pos", CENTRO + Vector2(0, 60), 0.25)
			await tw.finished
			Som.efeito("bonus")
			for i in int(r.balancos):  # o selo balança 1 a 3 vezes
				Som.efeito("batimento", float(i) * 1.5)
				var tb := create_tween()
				tb.tween_property(self, "_balanco", 0.4, 0.14)
				tb.tween_property(self, "_balanco", -0.4, 0.18)
				tb.tween_property(self, "_balanco", 0.0, 0.12)
				tb.tween_interval(0.3)
				await tb.finished
			if r.resultado == "capturado":
				Som.entrar(self, "")
				Som.jingle("captura")
				if Config.efeitos_completos():
					EfeitosBatalha.estouro_estrelas(self, CENTRO + Vector2(0, 60))
				else:
					EfeitosBatalha.clarao(self, CENTRO, Tema.OURO, 90, 0.3)
				_mostrar("%s foi capturado!" % sessao.mistico.nome, Tema.OURO)
				await get_tree().create_timer(1.0).timeout
				return
			_mostrar("%s escapou do selo!" % sessao.mistico.nome, Tema.RUIM)
			Som.efeito("captura_falha")
			Som.voz_de(sessao.mistico)
			EfeitosBatalha.clarao(self, CENTRO, Color.WHITE, 80, 0.25)
			_arte.scale = Vector2.ONE
			_arte.modulate = Color(3, 3, 3)
			create_tween().tween_property(_arte, "modulate", Color.WHITE, 0.35)
	if r.get("fugiu", false):
		_mostrar(("%s fugiu!" if sessao.fica else "Acabaram as chances… %s fugiu!") % sessao.mistico.nome, Tema.RUIM)
		var tf := create_tween().set_parallel()
		tf.tween_property(_arte, "position", _arte.position + Vector2(0, -260), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tf.tween_property(_arte, "modulate:a", 0.0, 0.7)
		await tf.finished
	await get_tree().create_timer(0.5).timeout


var _balanco := 0.0
var _frente: Control  # anel e selo, desenhados na frente do Místico


func _mostrar(t: String, cor: Color) -> void:
	_msg.text = t
	_msg.add_theme_color_override("font_color", cor)
	_msg.modulate.a = 1.0
	create_tween().tween_property(_msg, "modulate:a", 0.0, 0.8).set_delay(1.2)


func _usar_carta() -> void:
	if not sessao.usar_aprisionamento(jogador):
		return
	_voando = true
	_mostrar("Carta de Aprisionamento: captura garantida!", Tema.OURO)
	Som.entrar(self, "")
	Som.jingle("captura")
	EfeitosBatalha.clarao(self, CENTRO, Tema.OURO, 120, 0.4)
	var tw := create_tween().set_parallel()
	tw.tween_property(_arte, "scale", Vector2(0.05, 0.05), 0.4)
	tw.tween_property(_arte, "modulate", Color(3, 3, 3, 0), 0.4)
	await tw.finished
	if Config.efeitos_completos():
		EfeitosBatalha.estouro_estrelas(self, CENTRO)
	await get_tree().create_timer(0.9).timeout
	_voando = false
	_fim()


func _fim() -> void:
	set_process_input(false)
	terminou.emit(sessao.resultado)


# ---------------------------------------------------------------- desenho

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d0820"))
	draw_circle(CENTRO + Vector2(0, 110), 260, Color(0.35, 0.2, 0.6, 0.18))
	# círculo de magia no chão, girando
	var chao := CENTRO + Vector2(0, 110)
	draw_set_transform(chao, 0.0, Vector2(1.0, 0.35))
	for i in 3:
		draw_arc(Vector2.ZERO, 200 - i * 34, 0, TAU, 64, Color(0.7, 0.5, 1.0, 0.7 - i * 0.18), 3.0)
	for k in 12:
		var a := _t * 0.4 + TAU * k / 12.0
		draw_rect(Rect2(Vector2(cos(a), sin(a)) * 184 - Vector2(5, 5), Vector2(10, 10)), Color(0.85, 0.7, 1.0, 0.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_frente() -> void:
	var c := _frente
	# anel de precisão
	if not sessao.acabou() and _arte.modulate.a > 0.5:
		c.draw_arc(CENTRO + Vector2(0, -20), RAIO_ANEL * anel(), 0, TAU, 64, _cor_anel(), 5.0)
		c.draw_arc(CENTRO + Vector2(0, -20), RAIO_ANEL, 0, TAU, 64, Color(1, 1, 1, 0.18), 2.0)
	# o selo
	var cor: Color = COR_SELO.get(selo if usa_selos_do_jogador else "raid", Tema.OURO)
	var esc := lerpf(1.0, 0.6, clampf((ORIGEM.y - _selo_pos.y) / (ORIGEM.y - CENTRO.y), 0.0, 1.0))
	c.draw_set_transform(_selo_pos, _balanco + (_t * 6.0 if _voando else 0.0), Vector2(esc, esc))
	EfeitosBatalha.desenhar_selo(c, Vector2.ZERO, 40, cor, _t)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _arrastando and curva_armada():
		c.draw_arc(_selo_pos, 56, 0, TAU, 32, Color(1, 0.9, 0.4, 0.9), 4.0)
	if not _voando and not sessao.acabou():
		var f := get_theme_default_font()
		var dica := "Arraste o selo para cima e solte · gire em círculo antes de soltar para fazer curva" if selos_restantes() > 0 else "Sem selos para arremessar"
		var w := f.get_string_size(dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		c.draw_string(f, Vector2(640 - w * 0.5, 712), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tema.TEXTO_SUAVE)
	# chances que sobram (selinhos no canto)
	for i in (0 if sessao.fica else sessao.chances_total):
		var p := Vector2(1240 - i * 34, 100)
		c.draw_circle(p, 13, Color(cor, 0.9 if i < sessao.chances else 0.18))
		c.draw_arc(p, 13, 0, TAU, 20, Color(1, 1, 1, 0.5 if i < sessao.chances else 0.1), 2.0)
