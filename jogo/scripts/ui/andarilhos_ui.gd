class_name AndarilhosUI
extends RefCounted
## Os magos andarilhos no mapa: caminham até as torres, fortalecem, atacam, se juntam nas raids, conversam e duelam.
## Regras em core/andarilhos.gd. Vestem os trajes do jogo (nenhum desenho novo) e levam uma criatura atrás.

var m  # o mundo (scripts/ui/mundo.gd)
var bots: Array = []
var rng := RandomNumberGenerator.new()
var _turno := -1
var _fila_t := 0.0  # um caminho calculado por vez
var _olha_t := 0.0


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
		b.merge({"cel": c, "vis": Vector2(c), "bicho": Vector2(c) + Vector2(-0.9, 0), "rota": [], "alvo": "", "acao": "", "fase": "descansa", "t": rng.randf_range(0.5, 5.0) + i, "linha": 0, "passos": 0.0, "virado": false, "corre": false, "tt": 1.0, "contra": "", "firme": false})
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
	_olha_t -= dt
	if _olha_t <= 0.0:
		_olha_t = 1.0
		_chamar_para_vagas()
	for b in bots:
		_andar(b, dt)
		if b.fase == "anda":
			continue
		b.t = float(b.t) - dt
		if b.t > 0.0:
			continue
		if b.fase == "disputa":
			_fim_disputa(b)
		elif b.fase == "age":
			_terminar(b)
		elif _fila_t <= 0.0:
			_fila_t = 0.4
			if _turno != _turno_agora():
				ao_entrar()  # outros magos chegaram
				return
			_partir(b)


## Torre vazia não fica esperando: os dois magos livres mais perto, de cores diferentes, saem correndo para ela.
func _chamar_para_vagas() -> void:
	for t in Ginasios.torres_do_mapa(m.mapa.id):
		var id := String(t.id)
		if not Ginasios.torre(m.jogador, id).guardas.is_empty():
			continue
		var indo: Array = bots.filter(func(b): return b.alvo == id and b.acao == "ocupar")
		var livres: Array = bots.filter(func(b): return (b.fase == "descansa" or b.acao in ["raid", "fortalecer"] and b.fase == "anda") and not indo.any(func(o): return o.ordem == b.ordem))
		if indo.size() >= 2 or indo.any(func(b): return b.firme) or livres.is_empty():
			continue
		var c := Vector2(Ginasios.celula(id))
		livres.sort_custom(func(x, y): return (x.vis as Vector2).distance_squared_to(c) < (y.vis as Vector2).distance_squared_to(c))
		_partir(livres[0], [id, "ocupar"])
		return  # um caminho por segundo


func _por_nome(n: String) -> Dictionary:
	for b in bots:
		if b.nome == n:
			return b
	return {}


func _virar(b: Dictionary, para: Vector2) -> void:
	var d: Vector2 = para - b.vis
	b.linha = (2 if d.x > 0 else 1) if absf(d.x) > absf(d.y) else (0 if d.y > 0 else 3)


## Dois magos de cores diferentes querem coisas opostas: as criaturas se enfrentam e só um fica.
func _disputar(a: Dictionary, b: Dictionary) -> void:
	var s := float(Andarilhos.cfg().disputa_s)
	for par in [[a, b], [b, a]]:
		par[0].fase = "disputa"
		par[0].contra = par[1].nome
		par[0].t = s
		par[0].tt = s
		_virar(par[0], par[1].vis)
	if (a.vis as Vector2).distance_to(m.pos_vis) < 12.0:
		Som.efeito("suspense", -10.0)


func _fim_disputa(b: Dictionary) -> void:
	var o := _por_nome(String(b.contra))
	var valeu: bool = not o.is_empty() and o.fase == "disputa" and o.contra == b.nome  # o jogador pode ter tirado o outro da briga
	var ganha := b
	if valeu:
		if rng.randf() * (int(b.nivel) + int(o.nivel)) > float(b.nivel):
			ganha = o
		var perde: Dictionary = o if ganha == b else b
		var perto: bool = (ganha.vis as Vector2).distance_to(m.pos_vis) < 12.0
		if perde.acao == "atacar" and not Ginasios.minha_guarda(Ginasios.torre(m.jogador, String(perde.alvo))).is_empty():
			m._toast("%s espantou %s da sua Torre %s!" % [ganha.nome, perde.nome, Ginasios.info(String(perde.alvo)).nome], Tema.BOM)
		elif perto:
			m._toast("%s venceu %s." % [ganha.nome, perde.nome], Tema.TEXTO)
		perde.contra = ""
		_descansar(perde)
		perde.t = 5.0
	ganha.contra = ""
	if String(ganha.alvo) == "" or ganha.acao == "defender":
		_descansar(ganha)
	else:
		ganha.firme = true  # venceu a vaga: ninguém recomeça a briga antes de ele terminar
		_chegar(ganha)


## Já tem outro mago nesta torre fazendo o contrário do que `b` veio fazer?
func _rival_na_torre(b: Dictionary) -> Dictionary:
	if b.firme:
		return {}
	for o in bots:
		if o != b and o.alvo == b.alvo and o.fase == "age" and o.ordem != b.ordem and not o.firme and o.acao in ["atacar", "ocupar", "fortalecer"] and b.acao != "raid":
			return o
	return {}


## Nada para fazer nas torres: chama um rival livre por perto para uma disputa na rua.
func _provocar(b: Dictionary) -> void:
	var ops: Array = bots.filter(func(o): return o != b and o.ordem != b.ordem and o.fase == "descansa" and o.contra == "" and (o.vis as Vector2).distance_to(b.vis) < 22.0)
	if ops.is_empty():
		return
	ops.sort_custom(func(x, y): return (x.vis as Vector2).distance_squared_to(b.vis) < (y.vis as Vector2).distance_squared_to(b.vis))
	var o: Dictionary = ops[0]
	for d in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var p: Vector2i = o.cel + d
		if not m.mapa.dentro(p) or not m.mapa.passavel(p) or bots.any(func(x): return x != b and x.cel == p):
			continue
		var rota: Array = m.mapa.caminho(b.cel, p)
		if rota.is_empty() and b.cel != p:
			continue
		b.rota = rota
		b.alvo = ""
		b.acao = "provocar"
		b.contra = o.nome
		b.corre = false
		b.fase = "anda"
		o.t = maxf(float(o.t), rota.size() * float(Andarilhos.cfg().passo_s) + 1.0)  # ele espera
		return


func _andar(b: Dictionary, dt: float) -> void:
	var v: Vector2 = b.vis
	var bi: Vector2 = b.bicho
	if b.fase == "disputa":  # as criaturas investem e recuam no meio dos dois
		var o := _por_nome(String(b.contra))
		if not o.is_empty():
			var meio: Vector2 = (v + (o.vis as Vector2)) / 2.0
			var lado: Vector2 = (v - (o.vis as Vector2)).normalized()
			b.bicho = bi.lerp(meio + lado * (0.45 + 0.55 * absf(sin(float(b.t) * 4.0))), minf(1.0, dt * 9.0))
			b.virado = lado.x < 0.0
		return
	if v.distance_to(bi) > 1.0:
		b.bicho = bi.move_toward(v, dt / _passo(b))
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
	b.vis = v.move_toward(Vector2(prox), dt / _passo(b))
	if b.vis == Vector2(prox):
		b.cel = prox
		b.rota.pop_front()


func _passo(b: Dictionary) -> float:
	return float(Andarilhos.cfg().corre_s if b.corre else Andarilhos.cfg().passo_s)


## Onde ficar para agir na torre: na frente ou dos lados, sem pisar em outro mago.
func _lugares_na_torre(b: Dictionary, c: Vector2i) -> Array:
	return [[-1, 1], [0, 1], [1, 1], [-2, 1], [2, 1], [-2, 0], [2, 0], [-1, 2], [0, 2], [1, 2], [-3, 1], [3, 1], [-2, 2], [2, 2]].map(func(d): return c + Vector2i(d[0], d[1])).filter(
		func(p): return m.mapa.dentro(p) and m.mapa.passavel(p) and p != m.pos and not bots.any(func(o): return o != b and (o.cel == p or (not o.rota.is_empty() and o.rota[-1] == p))))


## Escolhe a próxima torre e sai andando.
func _partir(b: Dictionary, forcado: Array = []) -> void:
	var indo: Array = []  # torre com um da mesma cor a caminho, ou já com dois, não precisa de mais um
	for o in bots:
		if o != b and o.alvo != "" and (o.ordem == b.ordem or indo.count(o.alvo) > 0 or bots.any(func(x): return x != b and x != o and x.alvo == o.alvo)):
			indo.append(o.alvo)
	var na_raid_ja := bots.filter(func(o): return o != b and o.acao == "raid").size() >= int(Andarilhos.cfg().ajuda_raid)
	var a := forcado if not forcado.is_empty() else Andarilhos.escolher_alvo(m.jogador, m.mapa.id, b, rng, indo, -1, not na_raid_ja)
	b.t = rng.randf_range(2.0, 4.0)
	b.fase = "descansa"
	b.contra = ""
	if a.is_empty():
		_provocar(b)
		return
	var frente := _lugares_na_torre(b, Ginasios.celula(String(a[0])))
	for alvo in frente.slice(0, 4):
		var rota: Array = m.mapa.caminho(b.cel, alvo)
		if rota.is_empty() and b.cel != alvo:
			continue
		b.rota = rota
		b.alvo = String(a[0])
		b.acao = String(a[1])
		b.corre = b.acao in ["ocupar", "defender"]
		b.fase = "anda"
		return


func _chegar(b: Dictionary) -> void:
	var c := Andarilhos.cfg()
	var id := String(b.alvo)
	if b.acao == "provocar":
		var o := _por_nome(String(b.contra))
		if not o.is_empty() and o.fase == "descansa" and (o.vis as Vector2).distance_to(b.vis) < 3.0:
			_disputar(b, o)
		else:
			_descansar(b)
		return
	var rival := _rival_na_torre(b)
	if not rival.is_empty():
		_disputar(b, rival)
		return
	_virar(b, Vector2(Ginasios.celula(id)))
	b.fase = "age"
	b.t = float(c.age_s)
	match String(b.acao):
		"raid":
			b.t = float(c.raid_s)
		"ocupar":  # chegou antes da hora: espera os segundos que faltam
			var tr := Ginasios.torre(m.jogador, id)
			if tr.guardas.is_empty() and bots.any(func(o): return o != b and o.alvo == id and o.acao == "ocupar" and o.fase == "age"):
				b.acao = "visitar"  # já tem dono certo
			elif not tr.guardas.is_empty():
				b.acao = "atacar" if Andarilhos.pode_atacar(m.jogador, id, b) else ("fortalecer" if Andarilhos.pode_fortalecer(m.jogador, id, b) else "visitar")
			else:
				b.t = maxf(float(c.ocupar_s), int(tr.visto) + int(c.vaga_s) - Ginasios.agora() + 1.0)
		"defender":
			b.acao = "fortalecer" if Andarilhos.pode_fortalecer(m.jogador, id, b) else "visitar"
		"atacar":
			if not Andarilhos.pode_atacar(m.jogador, id, b):
				b.acao = "ocupar" if Andarilhos.pode_ocupar(m.jogador, id) else "visitar"
			elif not Ginasios.minha_guarda(Ginasios.torre(m.jogador, id)).is_empty():
				b.t = float(c.defesa_s)
				Som.efeito("suspense", -4.0)
				m._recompensa("ginasio", "Atacaram a sua torre!", "%s na Torre %s: %d s para defender." % [b.nome, Ginasios.info(id).nome, int(c.defesa_s)], Color("#ff9a5a"))
				_chamar_aliado(id)
		"fortalecer":
			if not Andarilhos.pode_fortalecer(m.jogador, id, b):
				b.acao = "visitar"
	if b.acao == "visitar":
		b.t = 1.0
	b.tt = b.t


## Atacaram a sua torre: um mago da sua Ordem que esteja livre larga tudo e corre para ajudar.
func _chamar_aliado(id: String) -> void:
	for b in bots:
		if Andarilhos.aliado(m.jogador, b) and b.fase in ["descansa", "anda"]:
			_partir(b, [id, "defender"])
			if b.fase == "anda":
				m._toast("%s está correndo para ajudar!" % b.nome, Tema.BOM)
			return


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
	b.contra = ""
	b.corre = false
	b.firme = false
	b.t = rng.randf_range(float(d[0]), float(d[1]))


# ================================================================ conversar

## O mago que está nesta célula ou encostado nela ({} = ninguém).
func em(c: Vector2i) -> Dictionary:
	var perto: Array = bots.filter(func(b): return (b.vis as Vector2).distance_to(Vector2(c)) < 0.8)
	for b in perto:  # quem passa ao lado não rouba o "Defender"
		if _atacando_a_minha(b) or _tomando(b):
			return b
	return perto[0] if not perto.is_empty() else {}


func dica(c: Vector2i) -> String:
	var b := em(c)
	if b.is_empty():
		return ""
	if _atacando_a_minha(b):
		return "[E] Defender a torre contra %s!" % b.nome
	if _tomando(b):
		return "[E] Impedir %s de tomar a torre!" % b.nome
	return "[E] Falar com %s (%s)" % [b.nome, Ginasios.nome_ordem(String(b.ordem))]


## Rival tomando uma torre vazia: dá para vencer ele e ficar com a vaga.
func _tomando(b: Dictionary) -> bool:
	return b.fase == "age" and b.acao == "ocupar" and not Andarilhos.aliado(m.jogador, b)


func _atacando_a_minha(b: Dictionary) -> bool:
	return b.fase in ["age", "disputa"] and b.acao == "atacar" and not Ginasios.minha_guarda(Ginasios.torre(m.jogador, String(b.alvo))).is_empty()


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
	ops.append({"texto": "Defender a torre!" if defesa else ("Impedir!" if _tomando(b) else "Duelo rápido"), "sub": "%s e %s, Nv %d, contra o seu grupo mais forte. %s" % [ms[0].nome, ms[1].nome, int(b.nivel), premio]})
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
	var tomando := _tomando(b)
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
	if tomando and venceu:
		Ginasios.torre(j, String(b.alvo)).visto = Ginasios.agora()  # a vaga recomeça: dá tempo de pôr a sua
		textos.push_front("A Torre %s segue sem dono: deixe uma criatura lá!" % Ginasios.info(String(b.alvo)).nome)
	if defesa:
		if venceu:
			Andarilhos.espantar(j, String(b.alvo))
			textos.push_front("Torre defendida! %d minutos de paz e mais ânimo para a sua guardiã." % int(Andarilhos.cfg().paz_defesa_m))
		else:
			b.fase = "age"  # se um aliado brigava com ele, a briga acabou
			b.contra = ""
			b.firme = true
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
		elif b.fase == "disputa":
			_choque(c, b, p + Vector2(0, 8), cor)
		var txt := "%s · Nv %d" % [b.nome, int(b.nivel)]
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16
		var r := Rect2((p + Vector2(-w / 2.0, -50)).round(), Vector2(roundf(w), 21))
		while feitas.any(func(x): return (x as Rect2).intersects(r)):
			r.position.y -= 23
		feitas.append(r)
		c.draw_style_box(Tema.caixa(Color("#150e26", 0.8), 9, cor.lightened(0.15), 2, 0), r)
		c.draw_string(f, r.position + Vector2(0, 15), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("#d9ffd0") if Andarilhos.aliado(m.jogador, b) else Color.WHITE)
		if _atacando_a_minha(b) or _tomando(b):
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
	var falta := clampf(float(b.t) / maxf(0.1, float(b.tt)), 0.0, 1.0)  # anel: quanto falta para ele conseguir
	c.draw_arc(ate, 46.0, 0, TAU, 40, Color(0.05, 0.03, 0.1, 0.65), 9.0)
	c.draw_arc(ate, 46.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - falta), 40, cor.lightened(0.35), 5.0)



func desenhar_mini(mini: Control, esc: Vector2) -> void:
	for b in bots:
		var c: Vector2i = b.cel
		if not m.revelado[c.y * m.mapa.largura + c.x]:
			continue
		var p: Vector2 = (b.vis + Vector2(0.5, 0.5)) * esc
		mini.draw_circle(p, 3.6, Color(0, 0, 0, 0.8))
		mini.draw_circle(p, 2.6, Ginasios.cor(String(b.ordem)).lightened(0.2))

## Disputa entre dois magos: magia nos dois sentidos e faíscas onde as criaturas se batem.
func _choque(c: Control, b: Dictionary, de: Vector2, cor: Color) -> void:
	var o := _por_nome(String(b.contra))
	if o.is_empty():
		return
	var ate: Vector2 = (o.vis as Vector2) * m.T - m.camera + Vector2(m.T / 2.0, 8)
	var meio := (de + ate) / 2.0 + Vector2(0, 18)
	for i in 3:
		var fr := fposmod(m._t * 1.4 + i / 3.0, 1.0)
		var q: Vector2 = de.lerp(meio, fr) - Vector2(0, sin(fr * PI) * 26.0)
		c.draw_circle(q, 9.0, Color(cor, 0.35))
		c.draw_circle(q, 5.0, cor.lightened(0.55))
	var bate := absf(sin(float(b.t) * 4.0))
	if bate < 0.35:
		for i in 6:
			var d := Vector2.RIGHT.rotated(i * TAU / 6.0 + float(b.t))
			c.draw_line(meio + d * 8.0, meio + d * (30.0 - bate * 40.0), Color(1, 0.95, 0.7, 0.9), 3.0)
