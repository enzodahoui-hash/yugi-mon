class_name Invasao
extends RefCounted
## Invasão Dourada (M1, aprovada em 26/12): até 3 vezes por dia de jogo, com aviso 3 minutos antes, Alfas dourados tomam
## um reino por 10 minutos. Aparecem no mapa, cada um solta um baú e quem vence todos ganha outro melhor.
## O relógio da próxima só anda com o jogo aberto e fora da Vigília: quem joga a qualquer hora vê as três.
## Números em data/semana.json → invasao. Save: jogador.mundo.invasao = {dia, n, falta, mapa, ini, fim, alfas: [{sp, x, y, caiu}]}.

static func cfg() -> Dictionary:
	return Eventos.cfg().invasao


static func liberado(j: Jogador) -> bool:
	return not Eventos.desligado and j.nivel >= int(cfg().nivel_min)


static func estado(j: Jogador, t := -1) -> Dictionary:
	t = t if t >= 0 else Eventos.agora()
	var e: Dictionary = j.mundo.get_or_add("invasao", {"dia": -1, "n": 0, "falta": float(cfg().primeira_s), "mapa": "", "ini": 0, "fim": 0, "alfas": []})
	if int(e.dia) != Rotina.dia(t):
		e.dia = Rotina.dia(t)
		e.n = 0
		e.falta = minf(float(e.falta), float(cfg().primeira_s))
	return e


## "" (nada), "aviso" (vai começar) ou "valendo".
static func fase(j: Jogador, t := -1) -> String:
	if not liberado(j):
		return ""
	t = t if t >= 0 else Eventos.agora()
	var e := estado(j, t)
	if String(e.mapa) == "" or t >= int(e.fim):
		return ""
	return "aviso" if t < int(e.ini) else "valendo"


static func vivos(j: Jogador) -> Array:
	return (estado(j).alfas as Array).filter(func(a): return not a.caiu)


static func restam_hoje(j: Jogador) -> int:
	return maxi(0, int(cfg().por_dia) - int(estado(j).n))


## Passa o tempo. `reinos`: mapas abertos; `aqui`: o mapa do mago. Devolve "aviso", "comecou", "acabou" ou "".
static func andar(j: Jogador, dt: float, reinos: Array, aqui: String, rng: RandomNumberGenerator, t := -1) -> String:
	if not liberado(j):
		return ""
	t = t if t >= 0 else Eventos.agora()
	var e := estado(j, t)
	if String(e.mapa) != "":
		if t >= int(e.fim) or vivos(j).is_empty():
			e.mapa = ""
			e.falta = float(cfg().entre_s)
			return "acabou"
		if t >= int(e.ini) and not bool(e.get("dito", false)):
			e["dito"] = true
			return "comecou"
		return ""
	if int(e.n) >= int(cfg().por_dia):
		return ""
	e.falta = float(e.falta) - dt
	if float(e.falta) > 0.0:
		return ""
	marcar(j, aqui if aqui in reinos and rng.randf() < float(cfg().fica_aqui) else String(reinos[rng.randi() % reinos.size()]), rng, t)
	return "aviso"


static func marcar(j: Jogador, mapa: String, rng: RandomNumberGenerator, t: int) -> void:
	var e := estado(j, t)
	e.n = int(e.n) + 1
	e.mapa = mapa
	e.ini = t + int(cfg().aviso_s)
	e.fim = int(e.ini) + int(cfg().dura_s)
	e["dito"] = false
	e.alfas = especies(mapa, rng).map(func(sp): return {"sp": sp, "x": -1, "y": -1, "caiu": false})


## Quem vem: espécies que já moram naquele reino, sem repetir a família e com as mais raras na frente do sorteio.
static func especies(mapa: String, rng: RandomNumberGenerator) -> Array:
	var bases := {}
	for id in Mapa.carregar(mapa).especies_selvagens:
		if Alfa.atende(String(id)):
			bases[Progressao.especie_base(String(id))] = true
	var l: Array = bases.keys()
	var peso := {}
	for id in l:
		peso[id] = rng.randf() * (2.0 if String(Dados.especies[id].raridade) in ["rara", "super_rara"] else 1.0)
	l.sort_custom(func(a, b): return float(peso[a]) > float(peso[b]))
	return l.slice(0, int(cfg().quantos))


## Põe cada um num canto do mapa: fora da cidade, com espaço em volta, longe dos outros e aonde dá para chegar a pé.
static func espalhar(j: Jogador, mapa: Mapa, rng: RandomNumberGenerator) -> void:
	var alfas: Array = estado(j).alfas
	if alfas.all(func(a): return int(a.x) >= 0 and (a.caiu or _cabe(mapa, Vector2i(int(a.x), int(a.y))))):
		return
	var bons := _alcance(mapa).filter(func(c): return _cabe(mapa, c) and not (mapa.zona_em(c).get("especies", []) as Array).is_empty())
	var postos: Array = []
	for a in alfas:
		var melhor := Vector2i(-1, -1)
		var longe := -1.0
		for k in 40:  # o mais afastado dos que já têm lugar, entre 40 sorteados
			if bons.is_empty():
				break
			var c: Vector2i = bons[rng.randi() % bons.size()]
			var d := 9999.0
			for p in postos:
				d = minf(d, Vector2(c).distance_to(Vector2(p)))
			if d > longe:
				longe = d
				melhor = c
		a.x = melhor.x
		a.y = melhor.y
		postos.append(melhor)


static func _cabe(mapa: Mapa, c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var v := c + Vector2i(dx, dy)
			if not mapa.passavel(v) or not mapa.porta_em(v).is_empty() or mapa.npcs.has("%d,%d" % [v.x, v.y]):
				return false
	return true


## Todas as células aonde se chega andando a partir da entrada do mapa.
static func _alcance(mapa: Mapa) -> Array:
	var ini := mapa.chegada
	if not mapa.passavel(ini):
		return []
	var veio := {ini: true}
	var fila: Array[Vector2i] = [ini]
	var i := 0
	while i < fila.size():
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = fila[i] + d
			if not veio.has(n) and mapa.passavel(n):
				veio[n] = true
				fila.append(n)
		i += 1
	return fila


## Venceu um: dá o baú (e o de completar, se era o último). Devolve os itens [[id, quantidade]].
static func venceu(j: Jogador, i: int) -> Array:
	var a: Dictionary = estado(j).alfas[i]
	if a.caiu:
		return []
	a.caiu = true
	j.diario["invasao_alfas"] = int(j.diario.get("invasao_alfas", 0)) + 1
	var r: Array = [[String(cfg().bau), 1]]
	if vivos(j).is_empty():
		r.append([String(cfg().bau_todos), 1])
		j.diario["invasao_completas"] = int(j.diario.get("invasao_completas", 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var arm := Armadura.sortear_queda(j, "invasao", Campanha.elemento_do_mapa(String(estado(j).get("mapa", ""))), rng, 0, vivos(j).is_empty())
	if arm != "":
		r.append([arm, 1])
	for it in r:
		Rotina.dar(j, String(it[0]), int(it[1]))
	return r
