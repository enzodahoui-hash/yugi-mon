class_name InvasaoUI
extends RefCounted
## A Invasão Dourada no mundo: aviso, contagem no HUD, os Alfas dourados no mapa e no minimapa, a luta e o baú.
## Regras em core/invasao.gd. Moram em mapa.extras com a chave "ouro|<n>". Usa a arte das próprias espécies, sem desenho novo.

const OURO := Color("#ffd24a")
var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaInvasao  # testes
var lutando := -1  # qual Alfa dourado está na luta agora
var _t := 0.0


func _init(mundo) -> void:
	m = mundo


func aqui() -> bool:
	return Invasao.fase(m.jogador) == "valendo" and String(Invasao.estado(m.jogador).mapa) == m.mapa.id


func ao_entrar() -> void:
	if not aqui():
		return
	Invasao.espalhar(m.jogador, m.mapa, m.rng)
	_por_no_mapa()


func _por_no_mapa() -> void:
	var l: Array = Invasao.estado(m.jogador).alfas
	for i in l.size():
		var c := Vector2i(int(l[i].x), int(l[i].y))
		if not l[i].caiu and c.x >= 0 and not m.mapa.extras.has(c) and c != m.pos:
			m.mapa.extras[c] = "ouro|%d" % i


func _tirar_do_mapa() -> void:
	for c in m.mapa.extras.keys():
		if eh(String(m.mapa.extras[c])):
			m.mapa.extras.erase(c)


func eh(k: String) -> bool:
	return k.begins_with("ouro|")


func _info(k: String) -> Dictionary:
	return Invasao.estado(m.jogador).alfas[int(k.trim_prefix("ouro|"))]


func _abertos() -> Array:
	return m._destinos_viagem().filter(func(d): return d.aberto)


func destino() -> Dictionary:
	var id := String(Invasao.estado(m.jogador).mapa)
	for d in m._destinos_viagem():
		if String(d.id) == id:
			return d
	return {}


func processar(dt: float) -> void:
	_t += dt
	if _t < 1.0 or m.vigilia != null or m.novato():
		if m.vigilia != null:
			_t = 0.0  # a noite de Vigília não gasta as invasões do dia
		return
	var passou := minf(_t, 5.0)
	_t = 0.0
	if lutando >= 0:
		return  # quem está na luta termina a luta
	var antes: Array = Invasao.estado(m.jogador).alfas
	match Invasao.andar(m.jogador, passou, _abertos().map(func(d): return String(d.id)), m.mapa.id, m.rng):
		"aviso":
			Som.efeito("suspense", -3.0)
			m._recompensa("invasao", "Invasão Dourada!", "%d Alfas dourados chegam ao %s daqui a %s." % [antes_n(), destino().nome, _tempo(int(Invasao.cfg().aviso_s))], OURO)
			m._autosalvar()
		"comecou":
			Som.efeito("conquista")
			m._recompensa("invasao", "A invasão começou!", "%s. Cada um solta um baú." % ("Estão neste reino: siga os pontos dourados do mapa" if aqui() else "Eles estão no %s" % destino().nome), OURO)
			ao_entrar()
			m._autosalvar()
		"acabou":
			_tirar_do_mapa()
			var n: int = antes.filter(func(a): return a.caiu).size()
			if n < antes.size():
				m._toast("Os Alfas dourados foram embora. Você venceu %d de %d." % [n, antes.size()], OURO)
			m._autosalvar()
	m.semana_ui.atualizar()


func antes_n() -> int:
	return (Invasao.estado(m.jogador).alfas as Array).size()


static func _tempo(s: int) -> String:
	return "%d min" % ceili(s / 60.0) if s >= 60 else "%d s" % maxi(0, s)


## O que o aviso do HUD mostra enquanto ela existe ({} = nada): toma o lugar do tipo do dia.
func resumo() -> Dictionary:
	var f := Invasao.fase(m.jogador)
	if f == "":
		return {}
	var e := Invasao.estado(m.jogador)
	var t := Eventos.agora()
	if f == "aviso":
		return {"icone": "invasao", "titulo": "Invasão em %s" % PecasGinasio.relogio(int(e.ini) - t), "sub": String(destino().nome), "cor": OURO}
	return {"icone": "invasao", "titulo": "Invasão: faltam %d" % Invasao.vivos(m.jogador).size(), "sub": "%s · %s" % ["Aqui!" if aqui() else String(destino().nome).trim_prefix("Reino de "), PecasGinasio.relogio(int(e.fim) - t)], "cor": OURO}


func abrir() -> void:
	if m.bloqueado:
		return
	tela = TelaInvasao.new()
	tela.jogador = m.jogador
	tela.destino = destino()
	tela.aqui = String(destino().get("id", "")) == m.mapa.id
	var t := tela
	t.ir.connect(func():
		m._fechar_modal(t)
		ir.call_deferred())
	m._abrir_modal(t)


## Leva até o Alfa dourado mais perto ou até o reino da invasão (o portão abre de graça enquanto ela dura).
func ir() -> void:
	if not aqui():
		var d := destino()
		if not d.is_empty() and d.id != m.mapa.id and not m.bloqueado:
			m._viajar(d)
		return
	var cels: Array = m.mapa.extras.keys().filter(func(c): return eh(String(m.mapa.extras[c])))
	if not cels.is_empty():
		m.ir_ate_alvos({"celulas": cels, "interagir": true, "onde": "o Alfa dourado"})


# ================================================================ a luta

func dica(k: String) -> String:
	return "[E] Enfrentar o Alfa dourado: %s" % Dados.especies[Alfa._forma(String(_info(k).sp), maxi(3, m._nivel_medio_time()))].nome


func interagir(k: String) -> void:
	if m.bloqueado:
		return
	if not aqui():
		_tirar_do_mapa()
		return
	lutando = int(k.trim_prefix("ouro|"))
	await m._encontro(String(_info(k).sp), {}, "", true)
	lutando = -1
	if bool(_info(k).caiu):
		_tirar_do_mapa()
		_por_no_mapa()
		if Invasao.vivos(m.jogador).is_empty():
			m._recompensa("invasao", "Reino salvo!", "Você venceu todos os Alfas dourados e ganhou mais um %s." % Rotina.nome_item(String(Invasao.cfg().bau_todos)), OURO)
	m.semana_ui.atualizar()


# ================================================================ desenho

func lista() -> Array:
	var r: Array = []
	for c in m.mapa.extras:
		if eh(String(m.mapa.extras[c])):
			r.append({"y": (c.y + 1) * m.T - 1.0, "tipo": "ouro", "k": m.mapa.extras[c], "cel": c})
	return r


func desenhar(c: CanvasItem, o: Dictionary) -> void:
	var base: Vector2 = Vector2(o.cel) * m.T - m.camera + Vector2(m.T / 2.0, m.T - 2)
	if base.x < -120 or base.x > m.size.x + 120 or base.y < -60 or base.y > m.size.y + 260:
		return
	var ct := PecasGinasio.recorte(Alfa._forma(String(_info(o.k).sp), maxi(3, m._nivel_medio_time())), 92)
	if ct == null:
		return
	var tam := ct.get_size()
	var s: float = o.cel.x * 1.7
	# coluna de luz: larga e fraca por fora, estreita e forte por dentro
	for i in 4:
		var w := tam.x * (0.95 - i * 0.2) * (1.0 + 0.04 * sin(m._t * 3.0 + s + i))
		c.draw_polygon(PackedVector2Array([base + Vector2(-w / 2.0, 0), base + Vector2(w / 2.0, 0), base + Vector2(w * 0.36, -300), base + Vector2(-w * 0.36, -300)]),
			PackedColorArray([Color(OURO, 0.32), Color(OURO, 0.32), Color(OURO, 0.0), Color(OURO, 0.0)]))
	c.draw_set_transform(base, 0.0, Vector2(1.0, 0.38))
	c.draw_circle(Vector2.ZERO, tam.x * 0.42, Color(0, 0, 0, 0.3))
	c.draw_arc(Vector2.ZERO, tam.x * 0.55 + sin(m._t * 3.0 + s) * 3.0, 0, TAU, 40, Color(OURO, 0.95), 5.0)
	c.draw_arc(Vector2.ZERO, tam.x * 0.68, m._t, m._t + PI * 1.3, 40, Color(1, 0.95, 0.7, 0.7), 3.0)
	c.draw_set_transform(Vector2.ZERO)
	var pulo := absf(sin(m._t * 2.4 + s)) * 6.0
	var r := Rect2(base + Vector2(-tam.x / 2.0, -tam.y + 3 - pulo), tam)
	for d in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:  # contorno de ouro
		c.draw_texture_rect(ct, Rect2(r.position + d, tam), false, Color(3.0, 2.1, 0.4, 0.5))
	c.draw_texture_rect(ct, r, false, Color(1.25, 1.08, 0.72))
	for i in 6:  # fagulhas subindo
		var f := fposmod(m._t * 0.55 + i / 6.0 + s, 1.0)
		var q := base + Vector2(sin(i * 2.4 + s) * tam.x * 0.55, -f * 130.0)
		var g := 4.5 * sin(f * PI)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -g * 1.6), q + Vector2(g, 0), q + Vector2(0, g * 1.6), q + Vector2(-g, 0)]) if g > 0.6 else PackedVector2Array([q, q + Vector2(1, 0), q + Vector2(0, 1)]), Color(1, 0.96, 0.75, 0.9))


## No minimapa aparecem mesmo debaixo da névoa: é para correr atrás.
func desenhar_mini(cv: Control, esc: Vector2) -> void:
	for c in m.mapa.extras:
		if not eh(String(m.mapa.extras[c])):
			continue
		var p: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * esc
		cv.draw_circle(p, 7.0 + 2.0 * sin(m._t * 5.0), Color(OURO, 0.35))
		cv.draw_circle(p, 5.0, Color("#3a1f05"))
		cv.draw_circle(p, 3.6, OURO)
