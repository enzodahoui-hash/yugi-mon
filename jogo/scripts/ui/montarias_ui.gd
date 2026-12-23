class_name MontariasUI
extends RefCounted
## O mago montado no mapa: a montaria, o mago sentado nela, o balanço do passo e o rastro. Regras em core/montarias.gd.

const RASTRO := 34
const MALHA := Vector2i(10, 7)
const DURA := 0.9  # segundos que o rastro do cometa leva para sumir

var m  # o mundo
var _olha := -1.0       # -1 = a arte original (olhando para a esquerda), 1 = espelhada
var _rastro: Array = []  # [posição no mundo em px, idade]
var _ult := Vector2.INF


func _init(mundo) -> void:
	m = mundo


func ativa() -> String:
	return "" if m.vigilia or m.minerando != Vector2i(-1, -1) else Montarias.ativa(m.jogador, m.mapa)


## A criatura que está levando o mago agora (null = a pé ou em montaria comprada).
func mistico() -> Mistico:
	return Montarias.escolhida(m.jogador) if ativa().begins_with("m:") else null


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
	t.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	m._abrir_modal(t)


func processar(dt: float) -> void:
	Montarias.em_terra = m.mapa.passavel(m.pos)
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
	var mi := mistico()
	var inf := Montarias.info(id) if mi == null else {"flutua": false}
	var andando: bool = m.pos_vis.distance_to(Vector2(m.pos)) > 0.02
	if m.direcao.x != 0:
		_olha = float(m.direcao.x)
	var pe: Vector2 = m.pos_vis * m.T - m.camera + Vector2(m.T * 0.5, m.T - 4)
	var flutua: bool = inf.flutua
	var sobe: float = 14.0 + sin(m._t * 3.0) * 4.0 if flutua else 0.0
	var incl: float = 0.07 * _olha if flutua and andando and m.direcao.x != 0 else 0.0
	# sombra (menor quando está mais alto)
	c.draw_set_transform(pe, 0.0, Vector2(1.0, 0.32))
	c.draw_circle(Vector2.ZERO, 42.0 - sobe * 0.5 if mi == null else clampf(CasaUI.altura_na_casa(mi) * 0.42, 40.0, 76.0), Color(0, 0, 0, 0.28))
	c.draw_set_transform(Vector2.ZERO)
	if id == "vassoura":
		_cometa(c)
	elif id == "tapete":
		_bruma(c)
	else:
		_poeira(c, _cor_brasa(id, mi))
	var base := pe - Vector2(0, sobe)
	c.draw_set_transform(base, incl, Vector2.ONE)
	match id if mi == null else "mistico":
		"mistico":
			_criatura(c, mi, chave, andando)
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


## Uma criatura do jogador levando o mago: a pintura dela numa malha que galopa (as patas da frente e de trás
## abrem e fecham, o corpo embala) e o mago sentado no lugar da sela.
func _criatura(c: Control, mi: Mistico, chave: String, andando: bool) -> void:
	var t: Texture2D = m.casa_ui._tex_na_casa(mi, maxf(142.0, CasaUI.altura_na_casa(mi)) * float(Montarias.cfg().misticos.escala.get(mi.especie_id, 1.0)))
	if t == null:
		return
	var sela: Array = Montarias.cfg().misticos.sela[mi.especie_id]
	var frente := 1.0 if sela.size() > 2 else -1.0  # para que lado a arte olha
	var vira := -1.0 if _olha != frente else 1.0
	var pesada: bool = Dados.especies[mi.especie_id].get("anim", "") == "pesado"
	var fase: float = m._t * (9.5 if pesada else 13.0)
	var forca: float = (0.65 if pesada else 1.0) if andando else 0.0
	var tam := t.get_size()
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var ind := PackedInt32Array()
	for y in MALHA.y + 1:
		for x in MALHA.x + 1:
			var uv := Vector2(float(x) / MALHA.x, float(y) / MALHA.y)
			uvs.append(uv)
			pts.append(_galope(uv, tam, fase, forca, frente) * Vector2(vira, 1.0))
			if x < MALHA.x and y < MALHA.y:
				var i: int = y * (MALHA.x + 1) + x
				ind.append_array([i, i + 1, i + MALHA.x + 1, i + 1, i + MALHA.x + 2, i + MALHA.x + 1])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), ind, pts, PackedColorArray([Color.WHITE]), uvs, PackedInt32Array(), PackedFloat32Array(), t.get_rid())
	var p := _galope(Vector2(sela[0], sela[1]), tam, fase, forca, frente) * Vector2(vira, 1.0)
	_mago(c, chave, 2 if _olha > 0.0 else 1, p, 0.74)
	_sela(c, p)
	if mi.cintilante:
		m.casa_ui._estrelinhas(c, Rect2(-tam.x / 2.0, -tam.y, tam.x, tam.y))


## Onde fica cada ponto da pintura (0 a 1) neste instante do galope, com os pés na origem.
func _galope(uv: Vector2, tam: Vector2, fase: float, forca: float, frente: float) -> Vector2:
	var p := Vector2((uv.x - 0.5) * tam.x, (uv.y - 1.0) * tam.y)
	if forca == 0.0:  # parada, só respira
		return p + Vector2(0, (uv.y - 1.0) * 1.6 * (1.0 + sin(m._t * 2.4)))
	var lado := clampf((uv.x - 0.5) * 2.6 * frente, -1.0, 1.0)  # 1 = patas da frente, -1 = de trás
	var pata := smoothstep(0.55, 1.0, uv.y)
	p.x += frente * lado * pata * sin(fase) * tam.x * 0.085 * forca
	p.y -= pata * absf(lado) * maxf(0.0, cos(fase + (0.0 if lado > 0.0 else PI))) * tam.y * 0.07 * forca
	p.y -= lado * sin(fase + 0.9) * tam.x * 0.028 * forca  # embala
	p.y -= maxf(0.0, sin(fase)) * 6.0 * forca  # salta
	return p


## Cor das brasas que saem do chão no galope (transparente = só poeira).
func _cor_brasa(id: String, mi: Mistico) -> Color:
	if mi == null:
		return Color("#5aa8ff") if id == "guara" else Color(0, 0, 0, 0)
	return Tema.cor_elemento(mi.elementos[0]) if Montarias.vel_mistico(mi) >= 1.5 else Color(0, 0, 0, 0)


## Desenha um quadro da folha com os pés na origem. Devolve o tamanho dele.
func _quadro(c: Control, nome: String, q: int, espelha := false) -> Vector2:
	var t: Texture2D = m._textura(nome)
	var tam := Vector2(t.get_width() / 10.0, t.get_height())
	c.draw_texture_rect_region(t, Rect2(Vector2(-tam.x / 2.0, -tam.y + 2.0), Vector2(-tam.x if espelha else tam.x, tam.y)), Rect2(Vector2(q * tam.x, 0), tam))
	return tam


## O que o galope levanta: poeira clara e, no Guará e nas criaturas épicas ou lendárias, brasas da cor do elemento.
func _poeira(c: Control, brasa: Color) -> void:
	var t: Texture2D = m._textura("montaria_nevoa")
	for i in _rastro.size():
		var r: Array = _rastro[i]
		var f: float = 1.0 - r[1] / DURA
		var chao: Vector2 = r[0] + Vector2(r[2].x, 52.0 + r[2].y * 0.25) - m.camera
		if i % 2 == 0:
			var tam := t.get_size() * (0.85 - 0.45 * f)
			c.draw_texture_rect(t, Rect2(chao - tam / 2.0, tam), false, Color(0.93, 0.86, 0.72, 0.6 * f))
		elif brasa.a > 0.0:
			_faisca(c, chao - Vector2(0, 26.0 * (1.0 - f)), 2.0 + 5.0 * f, Color(brasa.lerp(Color.WHITE, 0.75 * f), f))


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
