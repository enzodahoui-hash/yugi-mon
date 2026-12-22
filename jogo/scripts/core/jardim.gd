class_name Jardim
extends RefCounted
## Jardim (Fase O, briefing 5.3): canteiros que crescem em tempo real, inclusive com o jogo fechado.
## O tempo de cada planta é decidido no plantio (a Estufa desconta 25%). Regar dá 20% a mais de colheita.


static func cfg() -> Dictionary:
	return Oficios.dados().jardim


static func planta(id: String) -> Dictionary:
	return Oficios.dados().plantas.get(id, {})


static func agora() -> int:
	return int(Time.get_unix_time_from_system())


static func total_canteiros(j: Jogador) -> int:
	var n := 0
	for par in cfg().canteiros:
		if Oficios.nivel(j, "jardim") >= int(par[0]):
			n = int(par[1])
	return n


## Nível em que abre o próximo canteiro (0 = todos abertos).
static func proximo_canteiro(j: Jogador) -> int:
	for par in cfg().canteiros:
		if Oficios.nivel(j, "jardim") < int(par[0]):
			return int(par[0])
	return 0


static func canteiros(j: Jogador) -> Array:
	var c: Array = Oficios.estado(j).canteiros
	while c.size() < total_canteiros(j):
		c.append({})
	return c


static func tempo_s(j: Jogador, id: String) -> int:
	return roundi(float(planta(id).min) * 60.0 * (1.0 - (float(cfg().estufa) if Oficina.tem(j, "estufa") else 0.0)))


static func pode_plantar(j: Jogador, id: String) -> String:
	var p := planta(id)
	if p.is_empty():
		return "Isso não se planta."
	if Oficios.nivel(j, "jardim") < int(p.nivel):
		return "%s pede Jardim nível %d." % [Oficios.nome(id), int(p.nivel)]
	if int(Oficios.estado(j).sementes.get(id, 0)) <= 0:
		return "Você não tem semente de %s." % Oficios.nome(id)
	return ""


## Planta num canteiro vazio. Com um companheiro de amizade 3 ou mais, ele já rega. Retorna "" ou o motivo.
static func plantar(j: Jogador, i: int, id: String, t := -1) -> String:
	var c := canteiros(j)
	if i < 0 or i >= c.size():
		return "Este canteiro ainda não existe."
	if not (c[i] as Dictionary).is_empty():
		return "Este canteiro está ocupado."
	var m := pode_plantar(j, id)
	if m != "":
		return m
	Oficios._somar(Oficios.estado(j).sementes, id, -1)
	c[i] = {"semente": id, "em": agora() if t < 0 else t, "dur": tempo_s(j, id), "regado": ajudante(j) != null}
	return ""


## Companheiro que rega sozinho (amizade 3+), ou null.
static func ajudante(j: Jogador) -> Mistico:
	var m := Companheiro.atual(j)
	return m if m != null and Companheiro.nivel(j, m.uid) >= int(cfg().amizade_rega) else null


## Crescimento de 0 a 1. Se o relógio do computador voltar, a planta recomeça a contar de agora.
static func progresso(c: Dictionary, t := -1) -> float:
	if c.is_empty():
		return 0.0
	if t < 0:
		t = agora()
	if int(c.em) > t:
		c.em = t
	return clampf(float(t - int(c.em)) / maxf(1.0, float(c.dur)), 0.0, 1.0)


static func falta_s(c: Dictionary, t := -1) -> int:
	return maxi(0, int(c.em) + int(c.dur) - (agora() if t < 0 else t)) if not c.is_empty() else 0


static func pronto(c: Dictionary, t := -1) -> bool:
	return not c.is_empty() and progresso(c, t) >= 1.0


static func prontos(j: Jogador, t := -1) -> int:
	return canteiros(j).filter(func(c): return pronto(c, t)).size()


static func regar(j: Jogador, i: int, t := -1) -> String:
	var c: Dictionary = canteiros(j)[i]
	if c.is_empty():
		return "Não há nada plantado aqui."
	if c.get("regado", false):
		return "A terra já está molhada."
	if pronto(c, t):
		return "Já está pronta: é só colher."
	c["regado"] = true
	return ""


## Colhe um canteiro pronto. Retorna {ok, id, qtd, semente, xp, subiu}.
static func colher(j: Jogador, i: int, rng: RandomNumberGenerator, t := -1) -> Dictionary:
	var l := canteiros(j)
	if i < 0 or i >= l.size() or not pronto(l[i], t):
		return {"ok": false}
	var c: Dictionary = l[i]
	var id := String(c.semente)
	var p := planta(id)
	var q := float(rng.randi_range(int(p.qtd[0]), int(p.qtd[1])))
	q *= 1.0 + (float(cfg().rega) if c.get("regado", false) else 0.0) + float(cfg().por_nivel) * (Oficios.nivel(j, "jardim") - 1)
	var qtd := int(q) + (1 if rng.randf() < q - floorf(q) else 0)  # a fração vira chance de mais uma
	Oficios.guardar(j, id, qtd)
	var voltou := rng.randf() < float(cfg().semente_volta)
	if voltou:
		Oficios.guardar(j, "semente_" + id, 1)
	l[i] = {}
	j.diario["colheitas"] = int(j.diario.get("colheitas", 0)) + 1
	return {"ok": true, "id": id, "qtd": qtd, "semente": voltou, "xp": int(p.xp), "subiu": Oficios.ganhar_xp(j, "jardim", int(p.xp))}


## Semente que cai de totem ou criatura: só das plantas que o nível já planta (e um nível de folga).
static func sortear_semente(j: Jogador, rng: RandomNumberGenerator) -> String:
	var l: Array = []
	var total := 0.0
	for id in Oficios.dados().plantas:
		if Oficios.nivel(j, "jardim") + 1 >= int(planta(id).nivel):
			l.append(id)
			total += float(planta(id).peso)
	var x := rng.randf() * total
	for id in l:
		x -= float(planta(id).peso)
		if x <= 0.0:
			return id
	return l[-1] if not l.is_empty() else ""
