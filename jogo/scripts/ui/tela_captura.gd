class_name TelaCaptura
extends Control
## Tela de captura com arremesso (Fase H7). O Místico fica no centro, num círculo de magia, com um anel
## de precisão que encolhe e cresce (verde fácil, amarelo, vermelho difícil). O selo fica embaixo: arraste
## e solte para cima (a força vem da velocidade); girar o selo em círculo antes de soltar faz a curva: ele sai para
## fora e fecha na criatura, para o lado do giro. O voo, o impacto e os balanços são do SeloVoador.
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
const CHAO := 414.0  # y dos pés da criatura
const PINTADO := {"agua": 566, "inicial": 575, "neve": 561, "vento": 564, "pantano": 650}  # até onde vai a pintura nos fundos com faixa lisa embaixo
const ORIGEM := Vector2(640, 640)

var _t := 0.0
var _arte: ArteCriatura
var _selo: SeloVoador
var _alvo_mao := ORIGEM  # onde o dedo está; o selo segue com um pouco de peso
var _arrastando := false
var _pontos: Array = []  # [posição, tempo em ms]
var _giro := 0.0  # ângulo somado pela mudança de direção do dedo (vale em qualquer lugar da tela)
var _dir_ant := Vector2.ZERO
var _passo_ant := Vector2.ZERO
var _fundo: Texture2D
var _voando := false
var _acabou_selo := false  # o último selo do jogador saiu neste arremesso
var fruta := ""
var selo := "cobre"  # na torre: "raid" (o selo que a torre dá), "prata" ou "ouro" (os do jogador)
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
	var el := String(sessao.mistico.elementos[0]) if not sessao.mistico.elementos.is_empty() else "inicial"
	var arq := "res://arte/batalha/%s.png" % el
	_fundo = load(arq if ResourceLoader.exists(arq) else "res://arte/batalha/inicial.png")
	_arte = ArteCriatura.new()
	_arte.de_mistico(sessao.mistico)
	_arte.size = Vector2(280, 280)
	_arte.position = CENTRO - Vector2(140, 170)
	_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arte.pivot_offset = Vector2(140, 170)
	add_child(_arte)
	_selo = SeloVoador.new()
	_selo.pos = ORIGEM
	_frente = Control.new()
	_frente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frente.draw.connect(_desenhar_frente)
	add_child(_frente)
	add_child(_selo)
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
	if sessao.torre:
		selo = "raid"
	if usa_selos_do_jogador:
		var sug := Captura.selo_sugerido(jogador, sessao.mistico)
		if sug != "":
			selo = sug
	_montar_lado()


# ---------------------------------------------------------------- painel do lado

## `carta_armada`: a Carta de Aprisionamento já levou o 1º toque. Qualquer outra escolha desarma.
func _montar_lado(carta_armada := false) -> void:
	if not _lado:
		return
	for c in _lado.get_children():
		c.queue_free()
	_lado.add_child(Tema.label("Fruta (1 por arremesso)", 17, Tema.OURO, true))
	if _aviso_fruta != "":
		var af := Tema.label(_aviso_fruta, 14, Color("#ffe27a"))
		af.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		af.custom_minimum_size = Vector2(264, 0)
		_lado.add_child(af)
	for id in ["jabuticaba_runica", "pitanga_dourada", "caja_gemeo"]:
		var q := jogador.inventario.quantidade(id) if jogador else 0
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		_lado.add_child(h)
		h.add_child(Tema.icone_item(id, 40))
		var b := Tema.botao("%s%s ×%d" % ["✔ " if fruta == id else "", Dados.itens[id].nome, q], func():
			fruta = "" if fruta == id else id
			_aviso_fruta = ""
			_montar_lado())
		b.disabled = q <= 0 or _voando
		b.tooltip_text = String(Dados.itens[id].texto)
		b.custom_minimum_size = Vector2(218, 40)
		h.add_child(b)
		if sessao.torre:
			var pf := int(Captura.dados().torre.frutas[id])
			var c := _botao_lumes("+1", pf, func():
				if Captura.comprar_fruta(jogador, id):
					fruta = id
					Som.efeito("doce")
				_montar_lado())
			c.tooltip_text = "Comprar 1 %s por %d Lumes" % [Dados.itens[id].nome, pf]
			c.disabled = _voando or sessao.acabou() or Ginasios.lumes(jogador) < pf
			h.add_child(c)
		elif jogador:  # na grama e na raid a fruta sai por Aço, sem perder o encontro
			var of := Mercado.fruta_rapida(jogador, id)
			var c := _botao_lumes("+1", int(of.preco), func():
				if Mercado.comprar_fruta(jogador, id) == "":
					fruta = id
					Som.efeito("doce")
				_montar_lado())
			c.icon = load("res://arte/itens/%s.png" % Mercado.icone_moeda(of))
			c.tooltip_text = "Comprar 1 %s por %s %s (você tem %s)" % [Dados.itens[id].nome, Rotina.milhar(int(of.preco)), "fragmentos que sobram" if of.sobra else "de Aço Negro", Rotina.milhar(Mercado.saldo(jogador, of))]
			c.disabled = _voando or sessao.acabou() or Mercado.saldo(jogador, of) < int(of.preco)
			h.add_child(c)
	if usa_selos_do_jogador:
		_lado.add_child(Tema.label("Selo", 17, Tema.OURO, true))
		for sid in Captura.SELOS:
			var q := jogador.inventario.quantidade("selo_" + sid)
			var b := Tema.botao("%s%s ×%d" % ["✔ " if selo == sid else "", Dados.config_cartas.selos[sid].nome, q], func():
				selo = sid
				_montar_lado())
			b.disabled = q <= 0
			_lado.add_child(b)
	if sessao.torre:
		_lado.add_child(Tema.label("Selo", 17, Tema.OURO, true))
		for sid in ["raid", "prata", "ouro", "diamante"]:
			var meu: bool = sid != "raid"
			var q := jogador.inventario.quantidade("selo_" + sid) if meu else sessao.chances
			var nome := "Selo da Torre" if not meu else "%s ×%d (chance ×%s)" % [Dados.config_cartas.selos[sid].nome, q, str(Dados.config_cartas.selos[sid].multiplicador).replace(".", ",")]
			var b := Tema.botao(("✔ " if selo == sid else "") + nome, func():
				selo = sid
				_montar_lado())
			b.disabled = _voando or meu and q <= 0
			_lado.add_child(b)
		var pe := sessao.preco_extra()
		if pe > 0:
			var be := _botao_lumes("+%d tentativas" % int(Captura.dados().torre.extra), pe, func():
				if sessao.comprar_extra(jogador):
					Som.efeito("doce")
				_montar_lado(), sessao.chances <= 2)
			be.disabled = _voando or sessao.acabou() or Ginasios.lumes(jogador) < pe
			_lado.add_child(be)
		_lado.add_child(Tema.label("Você tem %d Lumes" % Ginasios.lumes(jogador), 15, Color("#ffe27a")))
	var cartas := int(jogador.inventario.cartas.get("aprisionamento", 0)) if jogador else 0
	if cartas > 0:
		var ca := Tema.botao("Toque de novo: gastar 1 Carta" if carta_armada else "Carta de Aprisionamento ×%d (captura garantida)" % cartas, func():
			if carta_armada:
				_usar_carta()
			else:
				Som.efeito("ui_clique")
				_montar_lado(true), true)
		ca.set_meta("carta", true)
		if carta_armada:
			ca.add_theme_color_override("font_color", Color("#ffe27a"))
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


func _botao_lumes(t: String, preco: int, faz: Callable, destaque := false) -> Button:
	var b := Tema.botao("%s  ·  %d" % [t, preco], faz, destaque)
	b.icon = load("res://arte/itens/lume.png")
	b.add_theme_constant_override("icon_max_width", 22)
	b.custom_minimum_size = Vector2(108, 40)
	return b


func _mult_selo() -> float:
	return float(Dados.config_cartas.selos[selo].multiplicador) if selo != "raid" else 1.0


func _atualizar_info() -> void:
	var dif: String = {"facil": "fácil", "media": "média", "dificil": "difícil"}[Captura.dificuldade(sessao.mistico)]
	if usa_selos_do_jogador or sessao.torre:
		sessao.selo_mult = _mult_selo()  # a chance mostrada é a do selo escolhido
	var ch := sessao.chance("muito_boa", false, fruta)
	_info.text = "Chances: %d/%d   ·   Dificuldade: %s   ·   com acerto Muito boa: %d%%" % [sessao.chances, sessao.chances_total, dif, roundi(ch * 100)]
	if sessao.fica:
		var risco := "este arremesso não a espanta" if sessao.arremesso_livre() else "risco de fugir se falhar: %d%%, com curva %d%%" % [
			roundi(Captura.risco_fuga(selo, fruta) * 100), ceili(Captura.risco_fuga(selo, fruta, true, true) * 100)]
		_info.text = "Muito boa: %d%%, com curva %d%%   ·   %s" % [roundi(ch * 100), roundi(sessao.chance("muito_boa", true, fruta) * 100), risco]
		if sessao.arremessos > 0:
			_info.text += "   ·   selos gastos: %d" % sessao.arremessos
	if sessao.torre:
		_info.text = "Tentativas: %d de %d   ·   com acerto Muito boa: %d%%" % [sessao.chances, sessao.chances_total, roundi(ch * 100)]
		if sessao.chances <= 0:
			_info.text = "Acabaram as tentativas. Compre mais com Lumes ou deixe ir."
	if sessao.bonus_erros() > 0:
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
	if _selo:
		_selo.cor = Captura.COR_SELO.get(selo if usa_selos_do_jogador or sessao.torre else "raid", Tema.OURO)
		var tr := _selo.tremor if Config.efeitos_completos() else 0.0
		position = Vector2(randf_range(-tr, tr), randf_range(-tr, tr)).round() if tr > 0.4 else Vector2.ZERO
		if not _voando:
			_selo_na_mao(dt)
	queue_redraw()
	if _frente:
		_frente.queue_redraw()


## O selo segue o dedo com peso: atrasa um pouco, inclina na direção do movimento e roda junto com o giro.
func _selo_na_mao(dt: float) -> void:
	if _arrastando and not _pontos.is_empty() and Time.get_ticks_msec() - int(_pontos[-1][1]) > 260:
		_giro = move_toward(_giro, 0.0, dt * TAU)  # parou de girar: a curva se desfaz
	var alvo := _alvo_mao if _arrastando else ORIGEM + Vector2(0, sin(_t * 2.2) * 4.0)
	var ant := _selo.pos
	_selo.pos = _selo.pos.lerp(alvo, 1.0 - exp(-dt * (30.0 if _arrastando else 9.0)))
	var v := (_selo.pos - ant) / maxf(dt, 0.001)
	_selo.tombo = lerpf(_selo.tombo, clampf(v.x * 0.0006, -0.5, 0.5), 1.0 - exp(-dt * 12.0))
	_selo.deitado = lerpf(_selo.deitado, 1.0 - 0.35 * forca_giro(), 1.0 - exp(-dt * 10.0))
	_selo.esc = lerpf(_selo.esc, 1.14 if _arrastando else 1.0, 1.0 - exp(-dt * 14.0))
	_selo.giro += dt * (0.5 + signf(_giro) * 22.0 * forca_giro() * (1.0 if _arrastando else 0.0))
	if _arrastando and forca_giro() > 0.35:
		var a := randf() * TAU
		_selo._soltar_faisca(_selo.pos + Vector2(cos(a), sin(a)) * 44.0, Vector2(-sin(a), cos(a)) * signf(_giro) * 190.0, 0.32, 3.5, 0.0)
		if curva_armada():
			_selo.brilho = maxf(_selo.brilho, 0.55)


func _gui_input(ev: InputEvent) -> void:
	if _voando or sessao.acabou():
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed and ev.position.distance_to(ORIGEM) < 80.0 and selos_restantes() > 0:
			_arrastando = true
			_alvo_mao = ev.position
			_pontos = [[ev.position, Time.get_ticks_msec()]]
			_giro = 0.0
			_dir_ant = Vector2.ZERO
			_passo_ant = ev.position
		elif not ev.pressed and _arrastando:
			_arrastando = false
			_soltar()
	elif ev is InputEventMouseMotion and _arrastando:
		_alvo_mao = ev.position
		_pontos.append([ev.position, Time.get_ticks_msec()])
		_somar_giro(ev.position)


## Soma quanto a direção do dedo virou. Antes o ângulo era medido em volta do ponto de saída: quem girava um pouco
## acima dele não somava nada, e o selo rodava sem fazer curva.
func _somar_giro(p: Vector2) -> void:
	var d := p - _passo_ant
	if d.length() < 9.0:  # passos curtos demais são tremida da mão
		return
	_passo_ant = p
	if _dir_ant != Vector2.ZERO:
		var a := _dir_ant.angle_to(d)
		if absf(a) < 2.3:  # meia-volta seca é vai e vem, não círculo
			var antes := curva_armada()
			_giro = clampf(_giro + a, -TAU * 2.0, TAU * 2.0)
			if curva_armada() and not antes:
				Som.efeito("bonus")
	_dir_ant = d


## 0 a 1: o quanto falta para a curva armar.
func forca_giro() -> float:
	return clampf(absf(_giro) / (TAU * float(Captura.dados().curva.voltas)), 0.0, 1.0)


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
		_giro = 0.0
		return
	arremessar_para(alvo_do_gesto(v, curva_armada(), signf(_giro)), curva_armada())


## Onde o selo chega com esta velocidade do dedo. Na curva ele fecha para o lado do giro: vale tanto quem mira direto
## quanto quem joga para fora esperando o selo voltar.
static func alvo_do_gesto(v: Vector2, curva := false, lado := 0.0) -> Vector2:
	var dir := v.normalized()
	var alcance := v.length() * 0.34
	var precisa := (ORIGEM.y - CENTRO.y) / maxf(0.2, -dir.y)
	var ponto := ORIGEM + dir * precisa
	if alcance < precisa * 0.75:
		ponto = ORIGEM + dir * alcance  # fraco demais: cai antes
	elif alcance > precisa * 1.45:
		ponto = ORIGEM + dir * precisa * 1.5  # forte demais: passa por cima
	if curva:
		var volta := clampf(CENTRO.x - ponto.x, 0.0, SeloVoador.GANCHO) if lado > 0.0 else clampf(CENTRO.x - ponto.x, -SeloVoador.GANCHO, 0.0)
		ponto.x += volta
	return ponto


## Lança o selo até `ponto` (também usado pelos testes e prints). Curva: sai para fora e fecha no fim.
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
	if f != "" and jogador and jogador.inventario.quantidade(f) <= 0:
		f = ""
	if sessao.torre:
		if selo != "raid" and not jogador.inventario.remover("selo_" + selo):
			selo = "raid"
		sessao.selo_mult = _mult_selo()
		sessao.selo_usado = selo
		sessao.pode_comprar = sessao.preco_extra() > 0 and Ginasios.lumes(jogador) >= sessao.preco_extra()
		if selo != "raid" and jogador.inventario.quantidade("selo_" + selo) <= 0:
			_acabou_selo = true
	_montar_lado()
	Som.efeito("arremesso")
	if curva:
		var dv: Array = Captura.dados().curva.desvio
		ponto += Vector2(sessao.rng.randf_range(-dv[0], dv[0]), sessao.rng.randf_range(-dv[1], dv[1]))
	var lado := (signf(_giro) if _giro != 0.0 else 1.0) if curva else 0.0
	var x0 := _selo.pos.x
	var acertou := ponto.distance_to(CENTRO + Vector2(0, -20)) < float(Captura.dados().curva["mira_curva" if curva else "mira"])
	await _selo.voar(ponto, CHAO if ponto.y < CHAO else ponto.y + 30.0, lado, 95.0 if curva else 125.0)
	var r := sessao.arremessar(acertou, anel(), curva, f)
	ultimo = r
	fruta = f
	if f != "" and Captura.gasta_fruta(r):  # errou ou foi rebatido: a fruta continua escolhida
		jogador.inventario.remover(f)
		jogador.diario["frutas_usadas"] = int(jogador.diario.get("frutas_usadas", 0)) + 1
		var resta := jogador.inventario.quantidade(f)
		fruta = f if resta > 0 else ""  # continua marcada para o próximo selo
		_aviso_fruta = "Usou 1 %s. %s" % [Dados.itens[f].nome, "Continua marcada: restam %d." % resta if resta > 0 else "Era a última."]
	await _animar(r, curva, ponto.x - x0)
	_giro = 0.0
	if _acabou_selo:
		_acabou_selo = false
		selo = "raid"
	if not sessao.acabou():
		await _selo.voltar_para_mao(ORIGEM)
	_voando = false
	ocupado = false
	_montar_lado()
	if sessao.acabou():
		_fim()


func _animar(r: Dictionary, curva: bool, vel_x := 0.0) -> void:
	match String(r.resultado):
		"errou":
			_mostrar("Errou!", Tema.TEXTO_SUAVE)
			await _selo.perder(vel_x)
		"rebateu":
			_mostrar("%s  %s rebateu o selo!" % [Captura.dados().acertos[r.acerto].nome, sessao.mistico.nome], Tema.RUIM)
			await _selo.rebater(_arte)
		_:
			_mostrar(String(Captura.dados().acertos[r.acerto].nome) + ("  Curva!" if curva else "") + ("  +%d XP" % int(r.xp)), Tema.OURO)
			await _selo.impacto(_arte, String(r.acerto) == "excelente")
			await _selo.puxar(_arte, CENTRO + Vector2(0, -150))
			await _selo.cair(CHAO + 8.0)
			for i in int(r.balancos):  # o selo balança 1 a 3 vezes
				await _selo.balancar(i, 1.0 if i % 2 == 0 else -1.0)
			if r.resultado == "capturado":
				Som.entrar(self, "")
				Som.jingle("captura")
				_selo.fechar()
				if Config.efeitos_completos():
					EfeitosBatalha.estouro_estrelas(self, _selo.pos)
				_mostrar("%s foi capturado!%s" % [sessao.mistico.nome, "  %d selo%s" % [sessao.arremessos, "" if sessao.arremessos == 1 else "s"] if sessao.fica else ""], Tema.OURO)
				await get_tree().create_timer(1.2).timeout
				return
			_mostrar("%s escapou do selo!" % sessao.mistico.nome, Tema.RUIM)
			Som.voz_de(sessao.mistico)
			await _selo.quebrar(_arte)
	if r.get("fugiu", false):
		_mostrar(("%s fugiu!" if sessao.fica else "Acabaram as chances… %s fugiu!") % sessao.mistico.nome, Tema.RUIM)
		var tf := create_tween().set_parallel()
		tf.tween_property(_arte, "position", _arte.position + Vector2(0, -260), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tf.tween_property(_arte, "modulate:a", 0.0, 0.7)
		await tf.finished
	await get_tree().create_timer(0.3).timeout


var _aviso_fruta := ""  # depois de gastar uma: quantas restam
var _frente: Control  # anel e dicas, desenhados na frente do Místico


func _mostrar(t: String, cor: Color) -> void:
	_msg.text = t
	_msg.add_theme_color_override("font_color", cor)
	_msg.modulate.a = 1.0
	create_tween().tween_property(_msg, "modulate:a", 0.0, 0.8).set_delay(1.2)


func _usar_carta() -> void:
	if _voando or sessao.acabou():
		return
	if not sessao.usar_aprisionamento(jogador):
		return
	_voando = true
	_selo.visivel = false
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
	var alt := float(PINTADO.get(_fundo.resource_path.get_file().get_basename(), 720))
	var larg := alt * 1320.0 / 744.0  # corta a faixa lisa de baixo e enche a tela sem esticar
	draw_texture_rect_region(_fundo, Rect2(-20, -12, 1320, 744), Rect2((1280.0 - larg) * 0.5, 0, larg, alt))
	draw_rect(Rect2(-20, -12, 1320, 744), Color(0.05, 0.03, 0.13, 0.34))
	var esc := Color(0.05, 0.03, 0.13, 0.8)  # escurece em cima, para ler o título sobre a pintura
	draw_polygon(PackedVector2Array([Vector2(-20, -12), Vector2(1300, -12), Vector2(1300, 130), Vector2(-20, 130)]), PackedColorArray([esc, esc, Color(esc, 0), Color(esc, 0)]))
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
	var cor: Color = Captura.COR_SELO.get(selo if usa_selos_do_jogador or sessao.torre else "raid", Tema.OURO)
	if _arrastando and forca_giro() > 0.12:  # o aro enche conforme gira; cheio, a curva está armada
		var cheio := curva_armada()
		c.draw_arc(_selo.pos, 60, 0, TAU, 40, Color(0, 0, 0, 0.35), 7.0)
		c.draw_arc(_selo.pos, 60, -PI / 2, -PI / 2 + signf(_giro) * TAU * forca_giro(), 40, Color(1, 0.88, 0.4) if cheio else Color(1, 1, 1, 0.85), 5.0)
		if cheio:
			var fc := get_theme_default_font()
			var lc := fc.get_string_size("Curva!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			c.draw_string_outline(fc, _selo.pos + Vector2(-lc * 0.5, -74), "Curva!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.85))
			c.draw_string(fc, _selo.pos + Vector2(-lc * 0.5, -74), "Curva!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.88, 0.4))
	if not _voando and not sessao.acabou():
		var f := get_theme_default_font()
		var dica := "Arraste o selo para cima e solte · gire em círculo antes: a curva acerta mais fácil e captura mais" if selos_restantes() > 0 else "Sem selos para arremessar"
		var w := f.get_string_size(dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		c.draw_string_outline(f, Vector2(640 - w * 0.5, 712), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.8))
		c.draw_string(f, Vector2(640 - w * 0.5, 712), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tema.TEXTO)
	# chances que sobram (selinhos no canto)
	for i in (0 if sessao.fica else sessao.chances_total):
		var p := Vector2(1240 - i * 34, 100)
		c.draw_circle(p, 13, Color(cor, 0.9 if i < sessao.chances else 0.18))
		c.draw_arc(p, 13, 0, TAU, 20, Color(1, 1, 1, 0.5 if i < sessao.chances else 0.1), 2.0)
