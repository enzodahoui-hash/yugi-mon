class_name AndarilhosUI
extends RefCounted
## Os magos andarilhos no mapa: caminham até as torres, fortalecem, atacam, se juntam nas raids, conversam e duelam.
## Regras em core/andarilhos.gd. Vestem os trajes do jogo (nenhum desenho novo) e levam uma criatura atrás.

var m  # o mundo (scripts/ui/mundo.gd)
var bots: Array = []
var rng := RandomNumberGenerator.new()
var _turno := -1
var _fila_t := 0.0  # um caminho calculado por vez


func _init(mundo) -> void:
	m = mundo
	rng.randomize()


func ao_entrar() -> void:
	bots = []
	_turno = _turno_agora()
	if not m.mapa.exterior or m.novato():
		return
	var torres: Array = Ginasios.torres_do_mapa(m.mapa.id)
	var info: Array = Andarilhos.no_mapa(m.jogador, m.mapa.id)
	for i in info.size():
		var b: Dictionary = info[i]
		var t: Dictionary = torres[(i + rng.randi() % torres.size()) % torres.size()]
		var c := _perto(Vector2i(int(t.x), int(t.y) + 1), rng.randi_range(2, 6))
		if c.x < 0:
			continue
		b.merge({"cel": c, "vis": Vector2(c), "bicho": Vector2(c) + Vector2(-0.9, 0), "rota": [], "alvo": "", "acao": "", "fase": "descansa", "t": rng.randf_range(0.5, 5.0) + i, "linha": 0, "passos": 0.0, "virado": false})
		bots.append(b)


func _turno_agora() -> int:
	return int(Ginasios.agora() / (int(Andarilhos.cfg().troca_h) * Ginasios.HORA))


## Célula livre a uns `raio` passos de `c`, alcançável a pé dali.
func _perto(c: Vector2i, raio: int) -> Vector2i:
	for k in 30:
		var p := c + Vector2i(rng.randi_range(-raio, raio), rng.randi_range(0, raio))
		if m.mapa.dentro(p) and m.mapa.passavel(p) and m.mapa.porta_em(p).is_empty() and p != m.pos and not bots.any(func(b): return b.cel == p):
			return p
	return Vector2i(-1, -1)


# ================================================================ o tempo

func processar(dt: float) -> void:
	if m.bloqueado or bots.is_empty():
		return
	_fila_t -= dt
	for b in bots:
		_andar(b, dt)
		if b.fase == "anda":
			continue
		b.t = float(b.t) - dt
		if b.t > 0.0:
			continue
		if b.fase == "age":
			_terminar(b)
		elif _fila_t <= 0.0:
			_fila_t = 0.4
			if _turno != _turno_agora():
				ao_entrar()  # outros magos chegaram
				return
			_partir(b)


func _andar(b: Dictionary, dt: float) -> void:
	var v: Vector2 = b.vis
	var bi: Vector2 = b.bicho
	if v.distance_to(bi) > 1.0:
		b.bicho = bi.move_toward(v, dt / float(Andarilhos.cfg().passo_s))
		if absf(v.x - bi.x) > 0.2:
			b.virado = v.x > bi.x
	if b.fase != "anda":
		return
	if (b.rota as Array).is_empty():
		_chegar(b)
		return
	var prox: Vector2i = b.rota[0]
	var d := Vector2(prox) - v
	b.linha = (2 if d.x > 0 else 1) if absf(d.x) > absf(d.y) else (0 if d.y > 0 else 3)
	b.passos = float(b.passos) + dt
	b.vis = v.move_toward(Vector2(prox), dt / float(Andarilhos.cfg().passo_s))
	if b.vis == Vector2(prox):
		b.cel = prox
		b.rota.pop_front()


## Escolhe a próxima torre e sai andando.
func _partir(b: Dictionary, forcado: Array = []) -> void:
	var indo: Array = bots.filter(func(o): return o != b and o.alvo != "").map(func(o): return o.alvo)
	var a := forcado if not forcado.is_empty() else Andarilhos.escolher_alvo(m.jogador, m.mapa.id, b, rng, indo)
	b.t = 6.0
	b.fase = "descansa"
	if a.is_empty():
		return
	var c := Ginasios.celula(String(a[0]))
	var frente: Array = [-2, -1, 0, 1, 2].map(func(x): return c + Vector2i(x, 1 if absi(x) < 2 else 0)).filter(
		func(p): return m.mapa.dentro(p) and m.mapa.passavel(p) and not bots.any(func(o): return o != b and o.cel == p))
	if frente.is_empty():
		return
	var alvo: Vector2i = frente[rng.randi() % frente.size()]
	var rota: Array = m.mapa.caminho(b.cel, alvo)
	if rota.is_empty() and b.cel != alvo:
		return
	b.rota = rota
	b.alvo = String(a[0])
	b.acao = String(a[1])
	b.fase = "anda"


func _chegar(b: Dictionary) -> void:
	var c := Andarilhos.cfg()
	var id := String(b.alvo)
	b.linha = 3
	b.fase = "age"
	b.t = float(c.age_s)
	match String(b.acao):
		"raid":
			b.t = float(c.raid_s)
		"atacar":
			if not Andarilhos.pode_atacar(m.jogador, id, b):
				b.acao = "ocupar" if Andarilhos.pode_ocupar(m.jogador, id) else "visitar"
			elif not Ginasios.minha_guarda(Ginasios.torre(m.jogador, id)).is_empty():
				b.t = float(c.defesa_s)
				Som.efeito("suspense", -4.0)
				m._recompensa("ginasio", "Atacaram a sua torre!", "%s na Torre %s: fale em %d s para defender." % [b.nome, Ginasios.info(id).nome, int(c.defesa_s)], Color("#ff9a5a"))
		"fortalecer":
			if not Andarilhos.pode_fortalecer(m.jogador, id, b):
				b.acao = "visitar"


func _terminar(b: Dictionary) -> void:
	var id := String(b.alvo)
	if String(b.acao) in ["atacar", "fortalecer", "ocupar"]:
		var r := Andarilhos.agir(m.jogador, id, b, String(b.acao), rng)
		if r.fez:
			var minha_cor: bool = Andarilhos.aliado(m.jogador, b)
			if r.minha or (r.tomou and minha_cor) or Vector2(Ginasios.celula(id)).distance_to(m.pos_vis) < 12.0:
				m._toast(String(r.texto), Tema.BOM if minha_cor or r.has("segurou") else (Color("#ffb0a8") if r.minha else Tema.TEXTO))
			if r.minha or r.tomou:
				m.ginasios_ui.mostrar_noticias()
				m._autosalvar()
	_descansar(b)


func _descansar(b: Dictionary) -> void:
	var d: Array = Andarilhos.cfg().descansa_s
	b.fase = "descansa"
	b.alvo = ""
	b.acao = ""
	b.t = rng.randf_range(float(d[0]), float(d[1]))


# ================================================================ conversar

## O mago que está nesta célula ou encostado nela ({} = ninguém).
func em(c: Vector2i) -> Dictionary:
	for b in bots:
		if (b.vis as Vector2).distance_to(Vector2(c)) < 0.8:
			return b
	return {}


func dica(c: Vector2i) -> String:
	var b := em(c)
	if b.is_empty():
		return ""
	if _atacando_a_minha(b):
		return "[E] Defender a torre contra %s!" % b.nome
	return "[E] Falar com %s (%s)" % [b.nome, Ginasios.nome_ordem(String(b.ordem))]


func _atacando_a_minha(b: Dictionary) -> bool:
	return b.fase == "age" and b.acao == "atacar" and not Ginasios.minha_guarda(Ginasios.torre(m.jogador, String(b.alvo))).is_empty()


const FALAS := {
	"aliado": ["Mesma cor, mesma causa. Quer uma mão com alguma torre?", "Deixei uma criatura de guarda aqui perto. Conte comigo.", "Quando abrir um casulo, eu apareço na raid."],
	"rival": ["Bonita a sua torre. Seria uma pena se alguém passasse por lá.", "Minha Ordem vai pintar este reino inteiro.", "Você luta bem? Só acredito vendo."],
}


func interagir(b: Dictionary) -> void:
	if m.bloqueado:
		return
	if not await m.ginasios_ui._pedir_cor():
		return
	var j: Jogador = m.jogador
	b.linha = {Vector2i.UP: 0, Vector2i.DOWN: 3, Vector2i.LEFT: 2, Vector2i.RIGHT: 1}.get(m.direcao, 0)  # vira para você
	var ms := Andarilhos.criaturas(b)
	var defesa := _atacando_a_minha(b)
	var amigo := Andarilhos.aliado(j, b)
	var falas: Array = FALAS["aliado" if amigo else "rival"]
	var ops: Array = []
	var faz: Array = []
	var premio := "Prêmio: %d Lumes, 1 Doce de Ânimo e XP" % int(Andarilhos.cfg().duelo_lumes) if Andarilhos.vale_premio(j, String(b.nome)) else "O prêmio deste mago já saiu hoje"
	ops.append({"texto": "Defender a torre!" if defesa else "Duelo rápido", "sub": "%s e %s, Nv %d, contra o seu grupo mais forte. %s" % [ms[0].nome, ms[1].nome, int(b.nivel), premio]})
	faz.append("duelo")
	var perto := _torre_para_ajudar(b) if amigo else []
	if not perto.is_empty():
		ops.append({"texto": "%s a Torre %s" % ["Peça para atacar" if perto[1] == "atacar" else "Peça para fortalecer", Ginasios.info(String(perto[0])).nome], "sub": "Cansa as guardiãs de lá." if perto[1] == "atacar" else "Deixa uma criatura de guarda ou devolve ânimo."})
		faz.append("ajuda")
	var txt: String = "\"A Torre %s vai mudar de cor hoje!\"" % Ginasios.info(String(b.alvo)).nome if defesa else "\"%s\"" % falas[int(b.semente) % falas.size()]
	var k: int = await m._acoes.menu("%s · %s" % [b.nome, Ginasios.nome_ordem(String(b.ordem))], txt, ops)
	if k < 0:
		return
	if faz[k] == "ajuda":
		_partir(b, perto)
		if b.fase == "anda":
			m._toast("%s está a caminho da Torre %s." % [b.nome, Ginasios.info(String(perto[0])).nome], Tema.BOM)
		return
	await duelar(b, defesa)


## A torre em que um aliado mais ajuda agora: a sua, se precisa; senão, a rival mais perto de você.
func _torre_para_ajudar(b: Dictionary) -> Array:
	var ops: Array = []
	for t in Ginasios.torres_do_mapa(m.mapa.id):
		var id := String(t.id)
		var d := Vector2(int(t.x), int(t.y)).distance_to(m.pos_vis)
		if Andarilhos.pode_fortalecer(m.jogador, id, b) and not Ginasios.minha_guarda(Ginasios.torre(m.jogador, id)).is_empty():
			ops.append([d - 1000.0, id, "fortalecer"])
		elif Andarilhos.pode_atacar(m.jogador, id, b):
			ops.append([d, id, "atacar"])
	ops.sort_custom(func(x, y): return x[0] < y[0])
	return [ops[0][1], ops[0][2]] if not ops.is_empty() else []


func duelar(b: Dictionary, defesa: bool) -> void:
	var j: Jogador = m.jogador
	var time: Array = Ginasios.candidatas(j).slice(0, int(Ginasios.cfg().batalha.time_max))
	if time.is_empty():
		m._toast("Nenhuma criatura livre para lutar agora.", Tema.TEXTO_SUAVE)
		return
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	var cena := TelaBatalhaGinasio.new()
	cena.time = time
	cena.guardas = Andarilhos.criaturas(b).map(func(x): return {"m": x, "fator": 1.0, "guarda": {}})
	cena.reino = m.mapa.reino if m.mapa.reino != "" else "inicial"
	cena.nome_torre = String(Ginasios.info(String(b.alvo)).nome) if defesa else ""
	cena.titulo = "" if defesa else "Duelo com %s" % b.nome
	cena.ordem_rival = String(b.ordem)
	cena.minha_ordem = Ginasios.ordem(j)
	m.camada_modal.add_child(cena)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var luta: BatalhaGinasio = await cena.terminou
	var venceu := luta.estado == BatalhaGinasio.Estado.VITORIA
	var textos := Andarilhos.fim_do_duelo(j, b, luta, time)
	if defesa:
		if venceu:
			Andarilhos.espantar(j, String(b.alvo))
			textos.push_front("Torre defendida! %d minutos de paz e mais ânimo para a sua guardiã." % int(Andarilhos.cfg().paz_defesa_m))
		else:
			b.t = 0.0  # o ataque dele acontece
			textos.push_front("%s passou por você. Sua torre perde ânimo." % b.nome)
	m._autosalvar()
	cena.resultado(venceu, false, textos, "%s foi embora." % b.nome if venceu else "Desvie dos golpes carregados e troque de criatura.")
	await cena.fechou
	cena.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	m._atualizar_hud()
	if venceu or not defesa:
		_descansar(b)
		b.t = 2.0


## Quem entra com você na raid desta torre: quem já está lá e, se faltar gente, alguém da sua Ordem que veio correndo.
func na_raid(torre: String) -> Array:
	var r: Array = bots.filter(func(b): return b.acao == "raid" and b.alvo == torre and b.fase == "age")
	for b in bots:
		if r.size() < 1 and Andarilhos.aliado(m.jogador, b):
			r.append(b)
	return r


# ================================================================ desenho

func lista() -> Array:
	var r: Array = []
	for b in bots:
		r.append({"y": (b.vis.y + 1) * m.T - 0.8, "tipo": "bot", "b": b})
		r.append({"y": (b.bicho.y + 1) * m.T - 1.2, "tipo": "bot", "b": b, "bicho": true})
	return r


func _na_tela(p: Vector2) -> bool:
	return p.x > -100 and p.x < m.size.x + 100 and p.y > -60 and p.y < m.size.y + 120


func desenhar(c: Control, o: Dictionary) -> void:
	var b: Dictionary = o.b
	var p: Vector2 = (b.bicho if o.has("bicho") else b.vis) * m.T - m.camera
	if not _na_tela(p):
		return
	if o.has("bicho"):
		var ct := PecasGinasio.recorte(String(b.sp), 58)
		if ct:
			var tam := ct.get_size()
			var pulo: float = absf(sin(m._t * 9.0 + int(b.semente))) * 5.0 if (b.vis as Vector2).distance_to(b.bicho) > 1.02 else 0.0
			var base: Vector2 = p + Vector2(m.T / 2.0, m.T - 2)
			c.draw_set_transform(base, 0.0, Vector2(1.0, 0.35))
			c.draw_circle(Vector2.ZERO, tam.x * 0.32, Color(0, 0, 0, 0.28))
			c.draw_set_transform(base - Vector2(0, pulo), 0.0, Vector2(-1.0 if b.virado else 1.0, 1.0))
			c.draw_texture_rect(ct, Rect2(Vector2(-tam.x / 2.0, -tam.y + 3), tam), false)
			c.draw_set_transform(Vector2.ZERO)
		return
	var cor := Ginasios.cor(String(b.ordem))
	c.draw_set_transform(p + Vector2(m.T / 2.0, m.T - 4), 0.0, Vector2(1.0, 0.4))  # aro na cor da Ordem
	c.draw_arc(Vector2.ZERO, 25.0, 0, TAU, 32, Color(cor.lightened(0.25), 0.9), 4.0)
	c.draw_set_transform(Vector2.ZERO)
	var chave := "%s#%d" % [b.sprite, b.tom]
	if not m._tex.has(chave):
		m._tex[chave] = Pele.textura(m.ARTE + String(b.sprite) + ".png", int(b.tom))
	var andando: bool = b.fase == "anda"
	m._desenhar_pessoa(c, chave, b.vis, int(b.linha), 1 + int(float(b.passos) * 6.0) % 2 if andando else 0, true, Vector2.ZERO, Vector2.ONE if andando else m._respiro(b.cel))


## Nome, magia na torre e aviso de ataque: por cima das árvores.
func desenhar_etiquetas(c: Control) -> void:
	var f: Font = m.get_theme_default_font()
	var feitas: Array = []  # etiquetas já postas: a próxima sobe se bater nelas
	for b in bots:
		var p: Vector2 = b.vis * m.T - m.camera + Vector2(m.T / 2.0, 0)
		if not _na_tela(p):
			continue
		var cor := Ginasios.cor(String(b.ordem))
		if b.fase == "age" and b.acao in ["fortalecer", "atacar", "ocupar"]:
			_magia(c, b, p + Vector2(0, 8), cor)
		var txt := "%s · Nv %d" % [b.nome, int(b.nivel)]
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16
		var r := Rect2((p + Vector2(-w / 2.0, -50)).round(), Vector2(roundf(w), 21))
		while feitas.any(func(x): return (x as Rect2).intersects(r)):
			r.position.y -= 23
		feitas.append(r)
		c.draw_style_box(Tema.caixa(Color("#150e26", 0.8), 9, cor.lightened(0.15), 2, 0), r)
		c.draw_string(f, r.position + Vector2(0, 15), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("#d9ffd0") if Andarilhos.aliado(m.jogador, b) else Color.WHITE)
		if _atacando_a_minha(b):
			m._balao(c, Vector2(p.x, r.position.y - 6 + sin(m._t * 6.0) * 3.0), "!")


## Fortalecer: fios de luz sobem devagar até o altar. Atacar: bolas de energia batem na torre.
func _magia(c: Control, b: Dictionary, de: Vector2, cor: Color) -> void:
	var cel := Ginasios.celula(String(b.alvo))
	var base: Vector2 = Vector2(cel.x * m.T + m.T / 2.0, (cel.y + 1) * m.T) - m.camera
	var ataca: bool = b.acao == "atacar"
	var ate: Vector2 = base + Vector2(0, -GinasiosUI.TAM.y * (0.45 if ataca else 0.8))
	for i in 5:
		var fr := fposmod(m._t * (1.1 if ataca else 0.6) + i * 0.2, 1.0)
		var meio: Vector2 = (de + ate) * 0.5 + Vector2(sin(i * 2.1 + int(b.semente)) * 60.0, -40)
		var q: Vector2 = de.lerp(meio, fr).lerp(meio.lerp(ate, fr), fr)
		c.draw_circle(q, 11.0 if ataca else 7.0, Color(cor, 0.35))
		c.draw_circle(q, 6.0 if ataca else 3.5, cor.lightened(0.55))
		if ataca and fr > 0.88:
			c.draw_circle(ate, 26.0 * (fr - 0.88) / 0.12 + 8.0, Color(cor.lightened(0.5), 0.5))
	if not ataca:
		c.draw_arc(ate, 34.0 + sin(m._t * 4.0) * 5.0, 0, TAU, 32, Color(cor.lightened(0.4), 0.6), 3.0)


func desenhar_mini(mini: Control, esc: Vector2) -> void:
	for b in bots:
		var c: Vector2i = b.cel
		if not m.revelado[c.y * m.mapa.largura + c.x]:
			continue
		var p: Vector2 = (b.vis + Vector2(0.5, 0.5)) * esc
		mini.draw_circle(p, 3.6, Color(0, 0, 0, 0.8))
		mini.draw_circle(p, 2.6, Ginasios.cor(String(b.ordem)).lightened(0.2))
