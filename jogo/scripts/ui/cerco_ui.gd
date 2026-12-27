class_name CercoUI
extends RefCounted
## O cerco de domingo no mundo: aviso, bandeiras na frente do castelo (a academia da capital), a tela e as lutas.
## Regras em core/cerco.gd. As bandeiras são desenhadas aqui, na cor da Ordem; no domingo elas abrem a tela.

const CELULAS := [Vector2i(33, 14), Vector2i(38, 14)]  # dos dois lados da escada: as 7 academias ficam no mesmo lugar
var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaCerco  # testes
var _t := 0.0


func _init(mundo) -> void:
	m = mundo


func destino() -> Dictionary:
	for d in m._destinos_viagem():
		if String(d.id) == String(Cerco.estado(m.jogador).reino):
			return d
	return {}


func ao_entrar() -> void:
	for c in m.mapa.extras.keys():
		if eh(String(m.mapa.extras[c])):
			m.mapa.extras.erase(c)
	if Cerco.valendo(m.jogador) and String(Cerco.estado(m.jogador).reino) == m.mapa.id:
		for c in CELULAS:
			if m.mapa.passavel(c) and not m.mapa.extras.has(c) and c != m.pos:
				m.mapa.extras[c] = "cerco|"


func processar(dt: float) -> void:
	_t += dt
	if _t < 2.0 or m.novato():
		return
	_t = 0.0
	if not Cerco.armar(m.jogador, m._destinos_viagem().filter(func(d): return d.aberto).map(func(d): return String(d.id))):
		return
	var e := Cerco.estado(m.jogador)
	Som.efeito("conquista")
	m._recompensa("cerco", "Domingo de cerco!", ("A sua Ordem defende o castelo do %s contra a %s." if Cerco.defendendo(m.jogador) else "Tome o castelo do %s, que está com a %s.") % [destino().nome, Ginasios.nome_ordem(String(e.rival))],
		Ginasios.cor_clara(String(e.rival)))
	ao_entrar()
	m._autosalvar()


func eh(k: String) -> bool:
	return k.begins_with("cerco|")


func dica(_k: String) -> String:
	return "[E] Ver o cerco do castelo"


func interagir(_k: String) -> void:
	abrir()


func abrir(resultado := {}) -> void:
	if m.bloqueado:
		return
	tela = TelaCerco.new()
	tela.jogador = m.jogador
	tela.destino = destino()
	tela.resultado = resultado
	var t := tela
	t.lutar.connect(func(a: Dictionary, time: Array):
		m._fechar_modal(t)
		lutar.call_deferred(a, time))
	m._abrir_modal(t)


func lutar(a: Dictionary, time: Array) -> void:
	var rv := Rivais.info(String(a.rival))
	var cfg := {"nome": String(rv.nome), "rival": String(a.rival), "n": int(a.n), "time": time, "nivel": int(a.nivel), "nivel_rel": int(a.nivel_rel),
		"runa": "livre", "conta_runa": false, "circuito": true, "revanche": false, "modo_extra": (a.modo as Dictionary).duplicate(true), "forca": float(a.forca), "esperteza": float(a.esperteza),
		"legenda": "Cerco  ·  fase %d de %d: %s" % [int(a.k) + 1, Cerco.fases().size(), a.nome], "sprite": String(rv.get("sprite", "")),
		"fundo": "res://arte/batalha/%s.png" % String(Cerco.estado(m.jogador).reino).trim_prefix("reino_"), "musica": "batalha_ginasio" if a.chefe else "batalha_mago"}
	var sem := int(Cerco.estado(m.jogador).sem)
	var lutou := [false]
	var ok: bool = await m._acoes.duelo(cfg, lutou)
	if not lutou[0] or int(Cerco.estado(m.jogador).sem) != sem or not Cerco.valendo(m.jogador):  # o domingo acabou no meio da luta
		return
	var r := Cerco.registrar(m.jogador, time, ok)
	if r.venceu:
		Som.efeito("conquista")
	m._atualizar_hud()
	m._autosalvar()
	abrir(r)
	if is_instance_valid(tela):
		ColunaLuz.festejar(tela, r.get("itens", []))


# ================================================================ desenho

func lista() -> Array:
	if not m.mapa.exterior or Cerco.bandeira(m.jogador, m.mapa.id) == "":
		return []
	return CELULAS.map(func(c): return {"y": (c.y + 1) * m.T - 1.5, "tipo": "cerco", "cel": c})


func desenhar(c: CanvasItem, o: Dictionary) -> void:
	var base: Vector2 = Vector2(o.cel) * m.T - m.camera + Vector2(m.T / 2.0, m.T - 4)
	if base.x < -120 or base.x > m.size.x + 120 or base.y < -20 or base.y > m.size.y + 240:
		return
	desenhar_bandeira(c, base, 1.0, Cerco.bandeira(m.jogador, m.mapa.id), m._t + o.cel.x)


## Mastro com o pano da Ordem ondulando. `base`: o pé do mastro.
static func desenhar_bandeira(c: CanvasItem, base: Vector2, esc: float, ordem: String, t: float) -> void:
	var cor := Ginasios.cor(ordem)
	var clara := Ginasios.cor_clara(ordem)
	var tinta := Color("#1c1228")
	c.draw_set_transform(base, 0.0, Vector2(esc, esc * 0.35))
	c.draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.3))
	c.draw_set_transform(base, 0.0, Vector2(esc, esc))
	c.draw_rect(Rect2(-11, -10, 22, 10), tinta)
	c.draw_rect(Rect2(-9, -8, 18, 6), Color("#8d8497"))
	c.draw_rect(Rect2(-4, -184, 8, 176), tinta)
	c.draw_rect(Rect2(-2, -182, 4, 172), Color("#a8763c"))
	c.draw_rect(Rect2(-2, -182, 1.5, 172), Color("#d9a860"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, -204), Vector2(8, -190), Vector2(0, -180), Vector2(-8, -190)]), tinta)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, -200), Vector2(5, -190), Vector2(0, -184), Vector2(-5, -190)]), Tema.OURO)
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	for i in 13:  # o pano solta mais longe do mastro
		var f := i / 12.0
		var y := sin(t * 3.2 - f * 5.0) * 7.0 * f
		cima.append(Vector2(4 + f * 84.0, -176 + y))
		baixo.append(Vector2(4 + f * 84.0, -112 + y))
	var meio := cima[10].lerp(baixo[10], 0.5)  # corte em rabo de andorinha
	var pano := cima.duplicate()
	pano.append(meio)
	for i in range(12, -1, -1):
		pano.append(baixo[i])
	for i in 12:
		var q := PackedVector2Array([cima[i], cima[i + 1], baixo[i + 1], baixo[i]])
		if i == 11:
			break
		if i == 10:  # as duas pontas do corte
			for tri in [[cima[10], cima[12], meio], [baixo[10], meio, baixo[12]]]:
				c.draw_colored_polygon(PackedVector2Array(tri), cor)
			continue
		c.draw_colored_polygon(q, cor.lerp(Color.WHITE, 0.10 * sin(t * 3.2 - i / 12.0 * 5.0 + 1.0) + 0.06))
	for i in 12:
		c.draw_line(cima[i] + Vector2(0, 7), cima[i + 1] + Vector2(0, 7), clara, 3.0)
	c.draw_polyline(pano + PackedVector2Array([cima[0]]), tinta, 3.0)
	var ct := cima[5].lerp(baixo[5], 0.52)
	c.draw_colored_polygon(PackedVector2Array([ct + Vector2(0, -18), ct + Vector2(14, 0), ct + Vector2(0, 18), ct + Vector2(-14, 0)]), tinta)
	c.draw_colored_polygon(PackedVector2Array([ct + Vector2(0, -14), ct + Vector2(10, 0), ct + Vector2(0, 14), ct + Vector2(-10, 0)]), clara)
	c.draw_set_transform(Vector2.ZERO)
