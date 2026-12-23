class_name MontariasUI
extends RefCounted
## O mago montado no mapa: a montaria, o mago sentado nela, o balanço do passo e o rastro. Regras em core/montarias.gd.

const RASTRO := 34
const DURA := 0.9  # segundos que o rastro do cometa leva para sumir

var m  # o mundo
var _olha := -1.0       # -1 = a arte original (olhando para a esquerda), 1 = espelhada
var _rastro: Array = []  # [posição no mundo em px, idade]
var _ult := Vector2.INF


func _init(mundo) -> void:
	m = mundo


func ativa() -> String:
	return "" if m.vigilia or m.minerando != Vector2i(-1, -1) else Montarias.ativa(m.jogador, m.mapa)


## Quantas casas a mais o companheiro se afasta (a cauda da vassoura é comprida).
func folga(dir: Vector2i) -> float:
	var id := ativa()
	return 0.0 if id == "" else (2.1 if id == "vassoura" and dir.x != 0 else (1.5 if id == "tapete" else 0.8))


func alternar() -> void:
	if m.bloqueado or m.vigilia:
		return
	var r := Montarias.alternar(m.jogador, m.mapa, m.pos)
	if r != "":
		m._toast(r, Tema.TEXTO_SUAVE)
		return
	Som.efeito("arremesso", -4.0, 1.2)
	m.caminho.clear()
	m._autosalvar()


func abrir_loja() -> void:
	if m.bloqueado:
		return
	var t := TelaMontarias.new()
	t.jogador = m.jogador
	t.em_terra = m.mapa.passavel(m.pos)
	t.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	m._abrir_modal(t)


func processar(dt: float) -> void:
	for r in _rastro:
		r[1] += dt
	_rastro = _rastro.filter(func(r): return r[1] < DURA)
	var p: Vector2 = m.pos_vis * m.T
	if ativa() != "" and _ult != Vector2.INF and _ult.distance_to(p) > 1.0 and _ult.distance_to(p) < 200.0:
		# nasce na cauda, não no mago: [lugar, idade, desvio da faísca]
		_rastro.append([p + Vector2(m.T * 0.5, m.T - 60) - Vector2(m.direcao) * (74.0 if m.direcao.x != 0 else 34.0), 0.0, Vector2(randf_range(-9, 9), randf_range(-16, 16))])
		if _rastro.size() > RASTRO:
			_rastro.pop_front()
	_ult = p


## Desenha o mago montado. Devolve false quando ele está a pé (o mundo desenha como sempre).
func desenhar(c: Control, chave: String, linha: int) -> bool:
	var id := ativa()
	if id == "":
		return false
	var inf := Montarias.info(id)
	var andando: bool = m.pos_vis.distance_to(Vector2(m.pos)) > 0.02
	if m.direcao.x != 0:
		_olha = float(m.direcao.x)
	var pe: Vector2 = m.pos_vis * m.T - m.camera + Vector2(m.T * 0.5, m.T - 4)
	var flutua: bool = inf.flutua
	var sobe: float = 14.0 + sin(m._t * 3.0) * 4.0 if flutua else 0.0
	var incl: float = 0.07 * _olha if flutua and andando and m.direcao.x != 0 else 0.0
	# sombra (menor quando está mais alto)
	c.draw_set_transform(pe, 0.0, Vector2(1.0, 0.32))
	c.draw_circle(Vector2.ZERO, 42.0 - sobe * 0.5, Color(0, 0, 0, 0.28))
	c.draw_set_transform(Vector2.ZERO)
	if id == "vassoura":
		_cometa(c)
	elif id == "tapete":
		_bruma(c)
	else:
		_poeira(c, id)
	var base := pe - Vector2(0, sobe)
	c.draw_set_transform(base, incl, Vector2.ONE)
	match id:
		"tapete":
			_tapete(c, chave, linha, float(inf.sela[1]))
		"vassoura":
			_vassoura(c, chave, linha, float(inf.sela[1]))
		_:
			_animal(c, id, chave, linha, inf, andando)
	c.draw_set_transform(Vector2.ZERO)
	return true


## A folha do mago cortada na altura do joelho, sentada em `p`.
func _mago(c: Control, chave: String, linha: int, p: Vector2, parte: float) -> void:
	var tex: Texture2D = m._textura(chave)
	if tex == null:
		return
	var q := Vector2(tex.get_width() / 3.0, tex.get_height() / 4.0)
	var e := roundf(24.0 * m.ESC / q.y)
	var corte := floorf(q.y * parte)
	c.draw_texture_rect_region(tex, Rect2((p - Vector2(q.x * e / 2.0, corte * e - 10)).round(), Vector2(q.x, corte) * e), Rect2(Vector2(0, linha) * q, Vector2(q.x, corte)))


## Manta na cor da Ordem do jogador: cobre as pernas do mago.
func _sela(c: Control, p: Vector2) -> void:
	var cor := _cor_ordem()
	var x := roundf(p.x)
	var y := roundf(p.y)
	c.draw_rect(Rect2(x - 21, y + 1, 42, 27), Color("#1c1230"))
	c.draw_rect(Rect2(x - 18, y + 4, 36, 21), cor)
	c.draw_rect(Rect2(x - 18, y + 4, 36, 6), cor.lightened(0.25))
	c.draw_rect(Rect2(x - 18, y + 19, 36, 3), Color("#f2c14e"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, y + 9), Vector2(x + 5, y + 14), Vector2(x, y + 19), Vector2(x - 5, y + 14)]), Color("#ffe9a0"))
	for k in 5:  # franja
		c.draw_rect(Rect2(x - 18 + k * 8, y + 28, 4, 5), Color("#f2c14e"))


## Cervo e Guará: folha de 10 quadros por vista (0 a 3 parado, 4 a 9 correndo).
func _animal(c: Control, id: String, chave: String, linha: int, inf: Dictionary, andando: bool) -> void:
	var q: int = 4 + int(m._t * 13.0) % 6 if andando else int(m._t * 4.0) % 4
	var pulo: float = 2.7 * absf(sin((q - 4) / 6.0 * TAU + 0.4)) if andando else 0.0
	var alt := float(inf.sela[1]) + pulo
	if m.direcao.x != 0:
		var tam := _quadro(c, "montaria_%s_lado" % id, q, _olha > 0.0)
		var sx: float = (float(inf.sela[0]) - 0.5) * tam.x * -_olha
		_mago(c, chave, linha, Vector2(sx, -alt), 0.74)
		_sela(c, Vector2(sx, -alt))
	elif m.direcao == Vector2i.UP:
		_quadro(c, "montaria_%s_costas" % id, q)
		_mago(c, chave, linha, Vector2(0, -alt - 12), 0.74)
		_sela(c, Vector2(0, -alt - 12))
	else:
		if id == "guara":
			_quadro(c, "montaria_guara_juba", q)
		_mago(c, chave, linha, Vector2(0, -alt - 25), 0.74)
		var cor := _cor_ordem()
		for s in [-1.0, 1.0]:  # as pontas da manta, dos dois lados do corpo
			c.draw_rect(Rect2(s * 20.0 - 6.0, -alt - 6.0, 12, 30), Color("#1c1230"))
			c.draw_rect(Rect2(s * 20.0 - 4.0, -alt - 4.0, 8, 26), cor)
			c.draw_rect(Rect2(s * 20.0 - 4.0, -alt + 17.0, 8, 3), Color("#f2c14e"))
		_quadro(c, "montaria_%s_frente" % id, q)


## Desenha um quadro da folha com os pés na origem. Devolve o tamanho dele.
func _quadro(c: Control, nome: String, q: int, espelha := false) -> Vector2:
	var t: Texture2D = m._textura(nome)
	var tam := Vector2(t.get_width() / 10.0, t.get_height())
	c.draw_texture_rect_region(t, Rect2(Vector2(-tam.x / 2.0, -tam.y + 2.0), Vector2(-tam.x if espelha else tam.x, tam.y)), Rect2(Vector2(q * tam.x, 0), tam))
	return tam


## O que o galope levanta: poeira clara e, no Guará, brasas azuis.
func _poeira(c: Control, id: String) -> void:
	var t: Texture2D = m._textura("montaria_nevoa")
	for i in _rastro.size():
		var r: Array = _rastro[i]
		var f: float = 1.0 - r[1] / DURA
		var chao: Vector2 = r[0] + Vector2(r[2].x, 52.0 + r[2].y * 0.25) - m.camera
		if i % 2 == 0:
			var tam := t.get_size() * (0.85 - 0.45 * f)
			c.draw_texture_rect(t, Rect2(chao - tam / 2.0, tam), false, Color(0.93, 0.86, 0.72, 0.6 * f))
		elif id == "guara":
			_faisca(c, chao - Vector2(0, 26.0 * (1.0 - f)), 2.0 + 5.0 * f, Color(Color("#5aa8ff").lerp(Color("#d8fbff"), f), f))


func _faisca(c: Control, q: Vector2, l: float, cor: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -l), q + Vector2(l * 0.22, -l * 0.22), q + Vector2(l, 0), q + Vector2(l * 0.22, l * 0.22),
		q + Vector2(0, l), q + Vector2(-l * 0.22, l * 0.22), q + Vector2(-l, 0), q + Vector2(-l * 0.22, -l * 0.22)]), cor)


func _cor_ordem() -> Color:
	var o := Ginasios.ordem(m.jogador)
	return Ginasios.cor(o) if o != "" else Color("#6a4bb8")


## Tapete de Névoa: o pano ondula, o mago vai sentado no medalhão.
func _tapete(c: Control, chave: String, linha: int, alt: float) -> void:
	var vista := "lado" if m.direcao.x != 0 else ("costas" if m.direcao == Vector2i.UP else "frente")
	var t: Texture2D = m._textura("montaria_tapete_%s_%d" % [vista, int(m._t * 7.0) % 4])
	var tam := t.get_size()
	var espelha := vista == "lado" and _olha > 0.0
	c.draw_texture_rect(t, Rect2(Vector2(-tam.x / 2.0, -alt - 58.0), Vector2(-tam.x if espelha else tam.x, tam.y)), false)
	c.draw_colored_polygon(_elipse(Vector2(0, -alt + 2), Vector2(24, 8)), Color(0.1, 0.02, 0.1, 0.35))  # sombra de quem está sentado
	_mago(c, chave, linha, Vector2(0, -alt - 5), 0.84)


func _elipse(centro: Vector2, raio: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 20:
		p.append(centro + Vector2(cos(i * TAU / 20.0) * raio.x, sin(i * TAU / 20.0) * raio.y))
	return p


## Rastro do tapete: tufos de névoa que crescem e somem.
func _bruma(c: Control) -> void:
	var t: Texture2D = m._textura("montaria_nevoa")
	for r in _rastro:
		var f: float = 1.0 - r[1] / DURA
		var tam := t.get_size() * (1.5 - 0.7 * f)
		c.draw_texture_rect(t, Rect2(r[0] + r[2] * 0.6 + Vector2(0, 18) - tam / 2.0 - m.camera, tam), false, Color(1, 1, 1, 0.55 * f))


## Rastro de luz: três fitas que afinam (roxo, azul e branco) e faíscas de quatro pontas.
func _cometa(c: Control) -> void:
	if _rastro.size() > 1:
		for fita in [[30.0, Color("#6a3be0"), 0.30], [18.0, Color("#3fa4ff"), 0.45], [7.0, Color("#eafcff"), 0.75]]:
			for i in range(1, _rastro.size()):
				var f: float = 1.0 - _rastro[i][1] / DURA
				if _rastro[i][0].distance_to(_rastro[i - 1][0]) < 90.0:
					c.draw_line(_rastro[i - 1][0] - m.camera, _rastro[i][0] - m.camera, Color(fita[1], fita[2] * f), maxf(1.0, fita[0] * f))
	for i in range(0, _rastro.size(), 2):
		var r: Array = _rastro[i]
		var f: float = 1.0 - r[1] / DURA
		var q: Vector2 = r[0] + r[2] * (1.6 - f) - m.camera
		var l := 4.0 + 8.0 * f
		var cor := Color("#8fe3ff").lerp(Color("#fff2b8"), f)
		_faisca(c, q, l, Color(cor, f))


## Montado de verdade: as pernas ficam uma de cada lado do cabo e a cauda ondula.
func _vassoura(c: Control, chave: String, linha: int, alt: float) -> void:
	var q := int(m._t * 9.0) % 4
	if m.direcao.x != 0:
		var t: Texture2D = m._textura("montaria_vassoura_%d" % q)
		var tam := t.get_size()
		_mago(c, chave, linha, Vector2(0, -alt + 12), 0.97)
		# o assento fica em x = 90 de 214 e o cabo, a 58 px do alto
		c.draw_texture_rect(t, Rect2(Vector2(-90.0 if _olha < 0.0 else -(tam.x - 90.0), -alt - 58.0 + 2.0), Vector2(tam.x if _olha < 0.0 else -tam.x, tam.y)), false)
	elif m.direcao == Vector2i.UP:
		var a: Texture2D = m._textura("montaria_vassoura_costas_%d" % q)
		_mago(c, chave, linha, Vector2(0, -alt + 12), 0.97)
		c.draw_texture_rect(a, Rect2(Vector2(-a.get_width() / 2.0, -alt - 22), a.get_size()), false)
	else:
		var tr: Texture2D = m._textura("montaria_vassoura_atras_%d" % q)
		c.draw_texture_rect(tr, Rect2(Vector2(-tr.get_width() / 2.0, -alt - tr.get_height() + 14), tr.get_size()), false)
		var f: Texture2D = m._textura("montaria_vassoura_frente")
		_mago(c, chave, linha, Vector2(0, -alt + 12), 0.97)
		c.draw_texture_rect(f, Rect2(Vector2(-f.get_width() / 2.0, -alt - 18), f.get_size()), false)
