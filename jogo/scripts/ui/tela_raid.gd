class_name TelaRaid
extends TelaBatalhaGinasio
## A raid na tela (28/12, pedido do dono): o chefe gigante no meio, uma criatura sua por vez na frente e os aprendizes ao
## lado, atacando sozinhos. Os toques, o golpe carregado e o deslize são os da torre; as regras estão em core/luta_raid.gd.
## O chefe avisa com o corpo antes de cada golpe (recua e salta) e o especial diz o nome; o dano cai junto com o impacto.
## `terminou` sai quando o jogador fecha o quadro do fim.

const COR_CHEFE := Color("#ff6b6b")
const COR_ESCUDO := Color("#7fd0ff")
const ALTO := 400.0  # altura do chefe na tela, qualquer que seja a espécie
const LUGARES := [Vector2(908, 694), Vector2(1034, 640), Vector2(1078, 512)]
const LADO_AJUDA := 178.0
const MULTIDAO := [Vector2(1096, 462), Vector2(1000, 486), Vector2(904, 510), Vector2(1096, 578), Vector2(1000, 602), Vector2(904, 626), Vector2(1096, 700), Vector2(1000, 712), Vector2(908, 716)]  # Raid Lendária: a sala inteira
const LADO_MULTIDAO := 116.0
const BARRA := Rect2(400, 42, 600, 24)

var chefe: Mistico
var info := {}
var ajuda: Array = []       # [Mistico, info, reservas]
var talentos := {}
var energia_inicial := 0.0
var licao := false          # a primeira raid diz a hora de deslizar
var conselho := ""          # o que levar da próxima vez, se perder

var _arte_ajuda := {}       # LutaRaid.Aliado -> ArteCriatura
var _rostos := {}           # LutaRaid.Aliado -> rosto do mago
var _bolha := 0.0           # brilho do escudo ao apanhar
var _faixa: PanelContainer  # nome do especial
var _cor_preparo := Color.WHITE
var _dica := ""
var _dica_ate := 0.0


func _ready() -> void:
	guardas = [{"m": chefe, "fator": 1.0, "guarda": {}}]
	pe_meu = Vector2(252, 704)
	lado_meu = 350.0
	pe_dela = Vector2(640, 548)
	lado_dela = minf(640.0, ALTO / (0.94 - PecasGinasio.topo(chefe, 100.0) / 100.0))
	super()
	_dica = "Toque para atacar. Ele recuou? Deslize para o lado!"
	_dica_ate = 7.0


func _criar_luta() -> BatalhaGinasio:
	return LutaRaid.new(time, chefe, info, semente, ajuda, talentos, energia_inicial)


func luta() -> LutaRaid:
	return b


func _montar_fundo() -> void:
	Som.entrar(self, "batalha_raid")
	Som.voz_de(chefe, 3.0, 0.65)  # gigante: grito grave
	var arq := "res://arte/batalha/%s.png" % reino
	var t := PecasGinasio.figura(self, arq if ResourceLoader.exists(arq) else "res://arte/batalha/inicial.png", Rect2(-20, -12, 1320, 744), false)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED


func _por_ajuda() -> void:
	var muitos := luta().aliados.size() > LUGARES.size()
	var onde: Array = MULTIDAO if muitos else LUGARES
	for i in mini(luta().aliados.size(), onde.size()):
		var al: LutaRaid.Aliado = luta().aliados[i]
		var a := _nova_arte(onde[i], LADO_MULTIDAO if muitos else LADO_AJUDA, false)
		_por(a, al.l.m)
		AnimAcao.entrada(a, 0.1 * i)
		_arte_ajuda[al] = a
		if al.info.has("sprite"):
			_rostos[al] = Retratos.do_boneco(String(al.info.sprite))


## Os lados da tela escurecem e a fenda brilha embaixo do chefe.
func _desenhar_chao(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.02, 0.12, 0.28))
	var cor := Tema.cor_elemento(String(chefe.elementos[0]))
	for k in 5:
		c.draw_set_transform(pe_dela - Vector2(0, 22), 0.0, Vector2(1.0, 0.26))
		c.draw_circle(Vector2.ZERO, 330.0 - k * 44.0, Color(cor.darkened(0.35), 0.13))
	c.draw_arc(Vector2.ZERO, 318, 0, TAU, 72, Color(cor.lightened(0.25), 0.75), 7.0)
	c.draw_arc(Vector2.ZERO, 286, 0, TAU, 72, Color(cor.lightened(0.5), 0.4), 3.0)
	var pr := b.ini_preparo
	if pr > 0.0:  # o aro fecha até o golpe cair, sem tapar o corpo dele
		var k := clampf(pr / maxf(0.1, b.ini_preparo_total), 0.0, 1.0)
		c.draw_circle(Vector2.ZERO, 318, Color(_cor_preparo, 0.32 * (1.0 - k)))
		c.draw_arc(Vector2.ZERO, lerpf(60.0, 318.0, k), 0, TAU, 72, Color(_cor_preparo.lightened(0.4), 0.95), 13.0)
	c.draw_set_transform(pe_meu - Vector2(0, 26), 0.0, Vector2(1.0, 0.3))
	c.draw_circle(Vector2.ZERO, 122, Color(0.06, 0.03, 0.12, 0.45))
	c.draw_arc(Vector2.ZERO, 122, 0, TAU, 56, Ginasios.cor(minha_ordem).lightened(0.2), 5.0)
	c.draw_set_transform(Vector2.ZERO)


# ================================================================ o que acontece

func _process(dt: float) -> void:
	super(dt)
	_bolha = maxf(0.0, _bolha - dt * 3.0)


func _mostrar(ev: Dictionary) -> void:
	match String(ev.tipo):
		"dano":
			if ev.em == "ini" and ev.escudo:
				_bolha = 1.0
			if ev.get("aliado") != null:
				_golpe_de_ajuda(ev)
				return
			if ev.em == "eu" and ev.forte:
				_tirar_faixa()
			super(ev)
		"bote":
			if licao and luta().golpes_do_chefe < 5:
				_avisar("Ele vai bater: deslize!", float(ev.s) + 0.3)
			super(ev)
		"preparo":
			_por_faixa("%s prepara %s!" % [chefe.nome, ev.golpe.nome], float(ev.s))
			_cor_preparo = Tema.cor_elemento(String(ev.golpe.elemento))
			Som.voz_de(chefe, 1.0, 0.7)
			if licao and luta().desvios_perfeitos == 0:
				_avisar("Espere ele saltar e deslize!", float(ev.s) + 0.3)
			super(ev)
		"perfeito":
			_numero(_centro(_arte_ini) + Vector2(0, -40), "Contragolpe!", Tema.OURO, 40)
			EfeitosBatalha.clarao(_fx, _centro(_arte_ini), Tema.OURO, 150.0, 0.3)
			_piscar(_arte_ini)
			Som.efeito("bonus")
		"escudo":
			_bolha = 1.0
			_numero(_centro(_arte_ini) + Vector2(0, -70), "Escudo quebrado!" if ev.quebrou else "Ergueu o escudo!", COR_ESCUDO, 30)
			if ev.quebrou:
				EfeitosBatalha.clarao(_fx, _centro(_arte_ini), COR_ESCUDO, 260.0, 0.4)
				Som.efeito("bonus", -4.0, 1.3)
				_tremor = 6.0
		"fase":
			_vis_ini = 0.0  # a barra enche de novo
			_por_faixa("%s se ergue ainda mais forte!" % chefe.nome, 1.6)
			EfeitosBatalha.aura(_fx, pe_dela, _centro(_arte_ini), String(chefe.elementos[0]), 1.4)
			Som.voz_de(chefe, 4.0, 0.55)
			_tremor = 14.0
		"folego":
			_numero(_centro(_arte), "Último Fôlego!", Tema.OURO, 30)
		"supremo":
			if _arte_ajuda.has(ev.a):
				_numero(_centro(_arte_ajuda[ev.a]), "Golpe Supremo!", Tema.OURO, 26)
		"aliado_ferido":
			if _arte_ajuda.has(ev.a):
				_piscar(_arte_ajuda[ev.a])
		"aliado_caiu":
			if _arte_ajuda.has(ev.a):
				AnimAcao.desmaiar(_arte_ajuda[ev.a])
		"aliado_entrou":
			var a: ArteCriatura = _arte_ajuda.get(ev.a)
			if a:
				await get_tree().create_timer(0.6).timeout
				if is_inside_tree():
					_por(a, ev.a.l.m)
					AnimAcao.entrada(a)
		"fim":
			_segurando = false
			_tirar_faixa()
			if ev.venceu:
				AnimAcao.vitoria(_arte)
			Som.jingle("vitoria" if ev.venceu else "derrota")
			await get_tree().create_timer(1.3).timeout
			if is_inside_tree():
				_quadro_do_fim(ev.venceu)
		_:
			super(ev)


## O nome do especial dele já está na faixa: só o meu golpe aparece no canto.
func _usou(m: Mistico, golpe: Dictionary) -> void:
	if m != chefe:
		super(m, golpe)


func _golpe_de_ajuda(ev: Dictionary) -> void:
	var a: ArteCriatura = _arte_ajuda.get(ev.aliado)
	if a == null:
		return
	var alvo := _centro(_arte_ini) + Vector2(70, 10)
	var el := String(ev.golpe.elemento)
	_bote(a, 26.0)
	if ev.forte:
		EfeitosBatalha.projetil(_fx, _centro(a), alvo, el, 0.8)
	else:
		_risco(_centro(a), alvo, Tema.cor_elemento(el), 0.6)
	await get_tree().create_timer(VOO_FORTE if ev.forte else VOO).timeout
	if is_inside_tree():
		_numero(alvo + Vector2(60, 20), str(int(ev.dano)), Color("#cfe6ff"), 26 if ev.forte else 18)


func _avisar(t: String, s: float) -> void:
	_dica = t
	_dica_ate = _t + s


## Faixa vermelha com o nome do golpe especial.
func _por_faixa(t: String, s: float) -> void:
	_tirar_faixa()
	_faixa = PanelContainer.new()
	_faixa.add_theme_stylebox_override("panel", Tema.caixa(Color("#4a0e1a", 0.94), 12, COR_CHEFE, 3, 8))
	_faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Tema.label(t, 26, Color("#ffe3d6"), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_faixa.add_child(l)
	_fx.add_child(_faixa)
	_faixa.reset_size()
	_faixa.position = Vector2(700 - _faixa.size.x / 2.0, 92)
	var f := _faixa
	var tw := f.create_tween()
	tw.tween_interval(s + 0.3)
	tw.tween_property(f, "modulate:a", 0.0, 0.25)
	tw.tween_callback(f.queue_free)


func _tirar_faixa() -> void:
	if is_instance_valid(_faixa):
		_faixa.queue_free()
	_faixa = null


# ================================================================ desenho

func _escrever(t: String, r: Rect2, tam: int, cor: Color, al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var f := get_theme_default_font()
	_hud.draw_string_outline(f, r.position + Vector2(0, tam), t, al, r.size.x, tam, 7, Color(0.05, 0.02, 0.1, 0.95))
	_hud.draw_string(f, r.position + Vector2(0, tam), t, al, r.size.x, tam, cor)


func _desenhar_hud() -> void:
	var l := luta()
	_hud.draw_rect(Rect2(0, 0, 1280, 82), Color(0.03, 0.02, 0.08, 0.72))
	_placa(Vector2(16, 8), b.eu(), Ginasios.cor(minha_ordem), false)
	# o chefe manda no topo
	var nome := "%s  %s" % ["★".repeat(l.estrelas), chefe.nome]
	if l.fases > 1:
		nome += "  ·  fase %d de %d" % [l.fase, l.fases]
	_escrever(nome, Rect2(400, 8, 600, 28), 23, Tema.OURO)
	var fr := l.ini().hp / l.ini().hp_max
	_hud.draw_rect(BARRA.grow(3), Color(0, 0, 0, 0.9))
	_hud.draw_rect(BARRA, Color("#2a1420"))
	_hud.draw_rect(Rect2(BARRA.position, Vector2(BARRA.size.x * _vis_ini, BARRA.size.y)), Color("#ffd9a0"))
	_hud.draw_rect(Rect2(BARRA.position, Vector2(BARRA.size.x * minf(fr, _vis_ini), BARRA.size.y)), Color("#e8434f"))
	_hud.draw_rect(Rect2(BARRA.position, Vector2(BARRA.size.x * minf(fr, _vis_ini), 7)), Color(1, 1, 1, 0.2))
	for lim in Raids.dados().escudo.limiares:  # onde ele ergue o próximo escudo
		if float(lim) < 1.0:
			_hud.draw_rect(Rect2(BARRA.position + Vector2(BARRA.size.x * float(lim) - 1, 0), Vector2(3, BARRA.size.y)), Color(0, 0, 0, 0.6))
	var txt := "%s / %s" % [Rotina.milhar(ceili(l.ini().hp)), Rotina.milhar(ceili(l.ini().hp_max))]
	if l.escudo > 0.0:
		var r := Rect2(BARRA.position + Vector2(0, 27), Vector2(BARRA.size.x, 9))
		_hud.draw_rect(r.grow(1), Color(0, 0, 0, 0.8))
		_hud.draw_rect(Rect2(r.position, Vector2(r.size.x * l.escudo / maxf(1.0, l.escudo_max), 9)), COR_ESCUDO)
	_escrever(txt, Rect2(BARRA.position + Vector2(0, 1), BARRA.size), 17, Color.WHITE)
	_relogio(Vector2(1048, 42), 32.0)
	if l.escudo > 0.0 and not l.ini().caiu():  # a bolha em volta dele
		var c := _centro(_arte_ini) - Vector2(0, 12)
		_hud.draw_set_transform(c, 0.0, Vector2(1.0, 0.86))
		_hud.draw_circle(Vector2.ZERO, 236, Color(COR_ESCUDO, 0.07 + 0.16 * _bolha))
		_hud.draw_arc(Vector2.ZERO, 236, 0, TAU, 80, Color(COR_ESCUDO, 0.4 + 0.5 * _bolha), 4.0 + 5.0 * _bolha)
		_hud.draw_arc(Vector2.ZERO, 224, -2.6, -1.7, 20, Color(1, 1, 1, 0.5), 5.0)
		_hud.draw_set_transform(Vector2.ZERO)
	_vida(_arte, b.eu(), _vis_hp, 230.0)
	for al in _arte_ajuda:
		var a: ArteCriatura = _arte_ajuda[al]
		if al.l.caiu():
			continue
		var y := a.position.y + PecasGinasio.topo(al.l.m, a.size.y) - 14.0
		var larg := 96.0
		var r := Rect2(a.position.x + a.size.x / 2.0 - 48, y, 96, 9)
		if a.size.x < LADO_AJUDA:  # multidão: rosto do mago ao lado e barra mais curta, sem descer da linha da fila
			larg = 58.0
			r = Rect2(a.position.x + a.size.x / 2.0 - 16, maxf(y, a.position.y + 14.0), larg, 7)
			if _rostos.get(al) != null:
				_hud.draw_texture_rect(_rostos[al], Rect2(r.position - Vector2(29, 20), Vector2(27, 27)), false)
		_hud.draw_rect(r.grow(2), Color(0, 0, 0, 0.75))
		_hud.draw_rect(Rect2(r.position, Vector2(larg * al.l.hp / al.l.hp_max, r.size.y)), Color("#4fd06a") if al.l.hp > al.l.hp_max * 0.4 else Color("#f0604a"))
		if larg < 96.0:
			_escrever(String(al.info.get("nome", "")), Rect2(r.position - Vector2(1, 20), Vector2(90, 18)), 14, Tema.OURO, HORIZONTAL_ALIGNMENT_LEFT)
		else:
			_escrever(String(al.info.get("nome", "")), Rect2(r.position - Vector2(40, 22), Vector2(176, 20)), 15, Tema.OURO)
	_vida_das_tiras()
	if _t < _dica_ate and b.estado == BatalhaGinasio.Estado.LUTANDO and b.escolha <= 0.0:
		var larg := get_theme_default_font().get_string_size(_dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 48.0
		var q := Rect2((640.0 if luta().aliados.size() <= LUGARES.size() else 566.0) - larg / 2.0, 488, larg, 38)
		_hud.draw_style_box(Tema.caixa(Color("#150e26", 0.9), 12, Tema.OURO, 2, 0), q)
		_escrever(_dica, Rect2(q.position + Vector2(0, 7), q.size), 20, Color.WHITE)


# ================================================================ fim

func _quadro_do_fim(venceu: bool) -> void:
	var l := luta()
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.01, 0.07, 0.72)
	veu.size = Vector2(1280, 720)
	add_child(veu)
	var p := PecasGinasio.painel(veu, Rect2(350, 150, 580, 400), Color("#1d1430"), Tema.OURO if venceu else Color("#8d86a0"), 4, 20)
	PecasGinasio.texto(p, "%s caiu!" % chefe.nome if venceu else "Não foi desta vez", 38, Tema.OURO if venceu else Tema.TEXTO, Rect2(0, 24, 580, 52), 1, true)
	var sub := "Agora é a hora de capturar." if venceu else ("O tempo acabou com %d%% da vida dele." if l.restante <= 0.0 else "Ele ficou com %d%% da vida.") % ceili(100.0 * l.ini().hp / l.ini().hp_max)
	PecasGinasio.texto(p, sub, 18, Color.WHITE, Rect2(40, 82, 500, 28), 1)
	var total := maxi(1, l.dano_jogador + l.dano_aprendizes)
	var linhas := [["Tempo de luta", Recordes.texto("torre", maxi(1, l.segundos()))],
		["Seu dano", "%s  (%d%%)" % [Rotina.milhar(l.dano_jogador), roundi(100.0 * l.dano_jogador / total)]],
		["Golpes desviados", "%d de %d" % [l.esquivas, l.golpes_do_chefe]],
		["Desvios perfeitos no especial", str(l.desvios_perfeitos)]]
	if l.aliados.size() > LUGARES.size():
		linhas.append(["Seu lugar no dano", "%dº de %d magos" % [l.lugar_no_dano(), l.aliados.size() + 1]])
	var passo := 34 if linhas.size() < 5 else 28
	for i in linhas.size():
		PecasGinasio.texto(p, linhas[i][0], 18, Tema.TEXTO_SUAVE, Rect2(60, 128 + i * passo, 300, 28))
		PecasGinasio.texto(p, linhas[i][1], 19, Tema.TEXTO, Rect2(330, 127 + i * passo, 190, 28), 2, true)
	if not venceu and conselho != "":
		PecasGinasio.texto(p, conselho, 17, Color("#ffe27a"), Rect2(40, 272, 500, 48), 1)
	PecasGinasio.botao(p, "Capturar" if venceu else "Continuar", Rect2(180, 326, 220, 54), func(): terminou.emit(b), true, 20)
