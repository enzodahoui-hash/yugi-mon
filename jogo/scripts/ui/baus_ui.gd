class_name BausUI
extends RefCounted
## Os baús do dia no mundo: a luz que se vê de longe, o Alfa que guarda, o assombrado que foge, a terra do Mapa do
## Tesouro e o minimapa. Regras em core/baus_mundo.gd. Moram em mapa.extras com a chave "bau|<n>" ("bau|x" = tesouro enterrado).

const ALT := 58
const ARTE := {"simples": "bau_madeira", "guardado": "tesouro_ouro", "assombrado": "tesouro_cristal"}
const ESPECTRO := Color("#6ff2ff")
var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaBau  # testes
var painel: TelaBaus  # testes
var lutando := -1  # o baú guardado cujo Alfa está na luta agora
var _fuga := {}  # {de, para, rota, t}: o assombrado em movimento
var _t := 0.0
static var _arte := {}


func _init(mundo) -> void:
	m = mundo


func aqui() -> bool:
	return BausMundo.liberado(m.jogador) and BausMundo.vale(m.mapa.id) and not m.novato()


func ao_entrar() -> void:
	_fuga = {}
	if not aqui():
		return
	var novo: bool = BausMundo.do_mapa(m.jogador, m.mapa.id).is_empty()
	BausMundo.espalhar(m.jogador, m.mapa)
	_por_no_mapa()
	_juntar()
	var e := BausMundo.estado(m.jogador)
	if not e.dito:
		e.dito = true
		m._recompensa("bau_reforcado", "Baús pelo mundo!", "Todo dia cada reino esconde %d baús. Siga as colunas de luz." % BausMundo.cfg().por_mapa.size())
	elif novo:
		m._toast("Há %d baús escondidos por aqui hoje." % BausMundo.fechados(m.jogador, m.mapa.id), Tema.OURO)


func _por_no_mapa() -> void:
	for c in m.mapa.extras.keys():
		if eh(String(m.mapa.extras[c])):
			m.mapa.extras.erase(c)
	var l := BausMundo.do_mapa(m.jogador, m.mapa.id)
	for i in l.size():
		_por(BausMundo.celula(l[i]), "bau|%d" % i, l[i].aberto)
	var x: Dictionary = BausMundo.estado(m.jogador).mapa
	if not x.is_empty() and String(x.mapa) == m.mapa.id:
		_por(BausMundo.celula(x), "bau|x", false)


func _por(c: Vector2i, chave: String, aberto: bool) -> void:
	if not aberto and c.x >= 0 and c != m.pos and not m.mapa.extras.has(c):
		m.mapa.extras[c] = chave


func eh(k: String) -> bool:
	return k.begins_with("bau|")


func _info(k: String) -> Dictionary:
	var i := int(k.trim_prefix("bau|"))
	var l := BausMundo.do_mapa(m.jogador, m.mapa.id)
	if i >= l.size():  # virou o dia com o mago parado aqui: os baús novos já valem
		l = BausMundo.espalhar(m.jogador, m.mapa)
		_por_no_mapa.call_deferred()
	return l[i]


func _abertos() -> Array:
	return m._destinos_viagem().filter(func(d): return d.aberto).map(func(d): return String(d.id))


## 4 pedaços na bolsa e nenhum mapa aberto: junta e avisa.
func _juntar() -> void:
	if BausMundo.juntar_mapa(m.jogador, _abertos(), m.rng):
		m._recompensa("mapa_tesouro", "Mapa do Tesouro completo!", "Abra Baús e tesouros no Menu e descubra que lugar é este.")
		_por_no_mapa()


# ================================================================ no mapa

func processar(dt: float) -> void:
	if not _fuga.is_empty():
		_fuga.t = float(_fuga.t) + dt / 1.1
		if float(_fuga.t) >= 1.0:
			_fuga = {}
	_t += dt
	if _t < 0.12 or m.bloqueado or m.vigilia != null or not _fuga.is_empty():
		return
	_t = 0.0
	if not aqui():
		return
	var l := BausMundo.do_mapa(m.jogador, m.mapa.id)
	for i in l.size():
		var b: Dictionary = l[i]
		if b.tipo == "assombrado" and not b.aberto and int(b.x) >= 0 and Vector2(BausMundo.celula(b)).distance_to(Vector2(m.pos)) <= float(BausMundo.cfg().assombrado.perto):
			_fugir(b)


func _fugir(b: Dictionary) -> void:
	var de := BausMundo.celula(b)
	var rota := BausMundo.fugir(b, m.mapa, m.pos, m.rng)
	if rota.is_empty():
		return
	_fuga = {"de": de, "para": BausMundo.celula(b), "rota": rota, "t": 0.0}
	_por_no_mapa()
	Som.efeito("golpe_fantasma", -4.0)
	var falta: int = int(BausMundo.cfg().assombrado.fugas) - int(b.fugas)
	m._toast("O baú fugiu! Siga as chamas azuis." if falta > 0 else "O baú está cansado. Agora ele não foge mais!", ESPECTRO)


func dica(k: String) -> String:
	if k == "bau|x":
		return "[E] Cavar aqui"
	var b := _info(k)
	if BausMundo.barrado(b) == "guarda":
		return "[E] Enfrentar o Alfa que guarda o baú: %s" % Dados.especies[Alfa._forma(String(b.sp), maxi(3, m._nivel_medio_time()))].nome
	return "[E] Abrir o %s" % String(BausMundo.cfg().tipos[b.tipo].nome).to_lower()


func interagir(k: String) -> void:
	if m.bloqueado:
		return
	if k == "bau|x":
		_cavar()
		return
	var b := _info(k)
	var i := int(k.trim_prefix("bau|"))
	if BausMundo.barrado(b) == "guarda":
		lutando = i
		await m._encontro(String(b.sp), {}, "", true)
		lutando = -1
		if not b.caiu:
			return
		m._toast("O Alfa caiu. O baú é seu!", Tema.OURO)
		if m.bloqueado:
			return
	abrir_bau(i)


func abrir_bau(i: int) -> void:
	tela = TelaBau.new()
	tela.jogador = m.jogador
	tela.mapa_id = m.mapa.id
	tela.indice = i
	tela.rng = m.rng
	_mostrar(tela)


func _cavar() -> void:
	tela = TelaBau.new()
	tela.jogador = m.jogador
	tela.mapa_id = m.mapa.id
	tela.enterrado = true
	tela.rng = m.rng
	_mostrar(tela)


func _mostrar(t: TelaBau) -> void:
	t.fechou.connect(func():
		m._fechar_modal(t)
		_por_no_mapa()
		_juntar()
		m._autosalvar())
	m._abrir_modal(t)


# ================================================================ painel do Menu

func abrir() -> void:
	if m.bloqueado:
		return
	painel = TelaBaus.new()
	painel.jogador = m.jogador
	painel.destinos = m._destinos_viagem().filter(func(d): return d.aberto or String(d.id) == m.mapa.id)
	painel.destinos.sort_custom(func(a, b): return String(a.id) == m.mapa.id and String(b.id) != m.mapa.id)
	painel.aqui = m.mapa.id
	var p := painel
	p.ir.connect(func(d: Dictionary):
		m._fechar_modal(p)
		if String(d.id) == m.mapa.id:
			ir.call_deferred()
		else:
			_ir_ao_portao.call_deferred())
	m._abrir_modal(p)


func _ir_ao_portao() -> void:
	var cels: Array = m.mapa.encontrar("X")
	if cels.is_empty() or not m.ir_ate_alvos({"celulas": cels, "interagir": true, "onde": "o Portão dos Reinos"}):
		m._toast("Use o Portão dos Reinos para viajar.", Tema.TEXTO_SUAVE)


## Leva até o baú simples ou guardado mais perto. O assombrado e o tesouro enterrado são para procurar.
func ir() -> void:
	var cels: Array = m.mapa.extras.keys().filter(func(c):
		var k := String(m.mapa.extras[c])
		return eh(k) and k != "bau|x" and _info(k).tipo != "assombrado")
	if cels.is_empty() or not m.ir_ate_alvos({"celulas": cels, "interagir": true, "onde": "o baú mais perto"}):
		m._toast("Aqui só falta o assombrado: procure a luz azul." if BausMundo.fechados(m.jogador, m.mapa.id) > 0 else "Você já abriu todos os baús daqui hoje.", Tema.TEXTO_SUAVE)


# ================================================================ desenho

## Imagem de item recortada e reduzida para o mapa, sem serrilhado.
static func arte(nome: String, alt: int) -> Texture2D:
	var chave := "%s_%d" % [nome, alt]
	if not _arte.has(chave):
		var img: Image = (load("res://arte/itens/%s.png" % nome) as Texture2D).get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img = img.get_region(img.get_used_rect())
		img.resize(maxi(1, roundi(img.get_width() * alt / float(img.get_height()))), alt, Image.INTERPOLATE_LANCZOS)
		_arte[chave] = ImageTexture.create_from_image(img)
	return _arte[chave]


func lista() -> Array:
	var r: Array = []
	for c in m.mapa.extras:
		var k := String(m.mapa.extras[c])
		if eh(k):
			r.append({"y": (c.y + 1) * m.T - 1.0, "tipo": "bau", "k": k, "cel": c})
	return r


func _pe(cel: Vector2) -> Vector2:
	return cel * m.T - m.camera + Vector2(m.T / 2.0, m.T - 4)


func desenhar(c: CanvasItem, o: Dictionary) -> void:
	var base := _pe(Vector2(o.cel))
	if String(o.k) == "bau|x":
		_desenhar_x(c, base)
		return
	var b := _info(o.k)
	var cor := Color(String(BausMundo.cfg().tipos[b.tipo].cor))
	var fant: bool = b.tipo == "assombrado"
	if fant and not _fuga.is_empty() and _fuga.para == o.cel:
		_rastro(c, _fuga.rota, float(_fuga.t))
		var de := _pe(Vector2(_fuga.de))
		var k: float = smoothstep(0.0, 1.0, float(_fuga.t))
		base = de.lerp(base, k) + Vector2(0, -sin(k * PI) * 90.0)
	if base.x < -140 or base.x > m.size.x + 140 or base.y < -60 or base.y > m.size.y + 340:
		return
	var s: float = o.cel.x * 1.7
	for i in 3:  # a luz que se vê de longe
		var w := (58.0 - i * 17.0) * (1.0 + 0.06 * sin(m._t * 2.4 + s + i))
		c.draw_polygon(PackedVector2Array([base + Vector2(-w / 2.0, 0), base + Vector2(w / 2.0, 0), base + Vector2(w * 0.3, -330), base + Vector2(-w * 0.3, -330)]),
			PackedColorArray([Color(cor, 0.3), Color(cor, 0.3), Color(cor, 0.0), Color(cor, 0.0)]))
	c.draw_set_transform(base, 0.0, Vector2(1.0, 0.36))
	c.draw_circle(Vector2.ZERO, 32.0, Color(0, 0, 0, 0.3))
	c.draw_arc(Vector2.ZERO, 38.0 + sin(m._t * 3.0 + s) * 2.0, 0, TAU, 40, Color(cor, 0.85), 4.0)
	c.draw_set_transform(Vector2.ZERO)
	if BausMundo.barrado(b) == "guarda":
		var g := PecasGinasio.recorte(Alfa._forma(String(b.sp), maxi(3, m._nivel_medio_time())), 104)
		if g:
			var tg := g.get_size()
			var rg := Rect2(base + Vector2(-tg.x / 2.0, -tg.y - 20 - absf(sin(m._t * 2.0 + s)) * 4.0), tg)
			for d in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3)]:
				c.draw_texture_rect(g, Rect2(rg.position + d, tg), false, Color(3.0, 0.5, 0.35, 0.45))
			c.draw_texture_rect(g, rg, false)
	var tx := arte(String(ARTE[b.tipo]), ALT)
	var tam := tx.get_size()
	var flutua := (12.0 + sin(m._t * 2.6 + s) * 6.0) if fant else 0.0
	var treme := sin(m._t * 34.0) * 2.0 * maxf(0.0, sin(m._t * 1.3 + s) - 0.82) * 5.0
	var r := Rect2(base + Vector2(-tam.x / 2.0 + treme, -tam.y + 2 - flutua), tam)
	if fant:
		for d in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
			c.draw_texture_rect(tx, Rect2(r.position + d, tam), false, Color(0.3, 1.8, 2.2, 0.35))
	c.draw_texture_rect(tx, r, false, Color(0.75, 1.1, 1.2, 0.86) if fant else Color.WHITE)
	for i in 5:
		var f := fposmod(m._t * (0.7 if fant else 0.45) + i / 5.0 + s, 1.0)
		_faisca(c, base + Vector2(sin(i * 2.4 + s + f) * 30.0, -8.0 - f * 96.0), 4.0 * sin(f * PI), cor.lightened(0.4))


func _faisca(c: CanvasItem, q: Vector2, g: float, cor: Color) -> void:
	if g > 0.6:
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -g * 1.7), q + Vector2(g, 0), q + Vector2(0, g * 1.7), q + Vector2(-g, 0)]), cor)


## Chamas pelo caminho que ele fez: acendem na ordem e mostram para onde ir.
func _rastro(c: CanvasItem, rota: Array, k: float) -> void:
	for i in rota.size():
		var f := float(i) / maxf(1.0, rota.size())
		if f < k:
			_faisca(c, _pe(Vector2(rota[i])) + Vector2(0, -8), 9.0 * (1.0 - (k - f)), Color(ESPECTRO, 0.9))


## Terra remexida: discreta de longe, com um X que brilha quando o mago chega perto.
func _desenhar_x(c: CanvasItem, base: Vector2) -> void:
	var o := base + Vector2(0, -10)
	c.draw_set_transform(o, 0.0, Vector2(1.0, 0.55))
	c.draw_circle(Vector2.ZERO, 21.0, Color("#4d3320"))
	c.draw_circle(Vector2(-3, -5), 16.0, Color("#7a5636"))
	c.draw_circle(Vector2(5, -8), 8.0, Color("#93693f"))
	c.draw_set_transform(Vector2.ZERO)
	var perto := clampf(1.0 - (Vector2(m.pos).distance_to(((base + m.camera) / m.T).floor()) - 2.0) / 5.0, 0.0, 1.0)
	if perto > 0.0:
		var cor := Color(1.0, 0.35, 0.25, perto * (0.75 + 0.25 * sin(m._t * 5.0)))
		for d in [Vector2(13, 8), Vector2(13, -8)]:
			c.draw_line(o - d + Vector2(0, -4), o + d + Vector2(0, -4), cor, 6.0)


## No minimapa só aparece o que está perto: longe, a graça é procurar a luz.
func desenhar_mini(cv: Control, esc: Vector2) -> void:
	for c in m.mapa.extras:
		var k := String(m.mapa.extras[c])
		if not eh(k) or k == "bau|x" or Vector2(c).distance_to(Vector2(m.pos)) > float(BausMundo.cfg().ve_de):
			continue
		var p: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * esc
		var cor := Color(String(BausMundo.cfg().tipos[_info(k).tipo].cor))
		cv.draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color("#2a1705"))
		cv.draw_rect(Rect2(p - Vector2(4, 3), Vector2(8, 6)), cor)
		cv.draw_rect(Rect2(p - Vector2(4, 0.5), Vector2(8, 1)), Color("#2a1705"))
