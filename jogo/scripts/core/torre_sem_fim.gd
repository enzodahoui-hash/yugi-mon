class_name TorreSemFim
extends RefCounted
## Torre sem Fim (F8, aprovada em 26/12): do nível 45, andares cada vez mais fortes, uma regra por semana, recorde
## guardado e prêmio a cada 5 andares. Andares 5, 15, 25…: objetivo com hora para acabar; 10, 20, 30…: chefe, que vira
## o ponto de volta da semana seguinte (M2). Usa a luta, a escolha de time e as regras do Desafio do Mês.
## Aqui também ficam os marcos: prêmios de mostrar nos níveis 45, 55, 65, 70 e 75. Dados em data/torre_sem_fim.json.
## Save: Jogador.diario.torre_sem_fim {semana, andar, usos: {uid: n}, dia, quedas, recorde} e Jogador.mundo.marcos
## {ganhos: [nivel], ligados: {efeito: bool}}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/torre_sem_fim.json"))
	return _cfg


static func liberado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel_min)


static func recorde(j: Jogador) -> int:
	return int((j.diario.get("torre_sem_fim", {}) as Dictionary).get("recorde", 0))


## Onde a semana começa: o último chefe vencido (10, 20, 30…).
static func partida(rec: int) -> int:
	return rec / 10 * 10


## O objetivo do andar (5, 15, 25…): portão e relíquia se alternam. {} nos outros.
static func objetivo(n: int) -> Dictionary:
	if n % 10 != 5:
		return {}
	var o: Dictionary = cfg().objetivos["portao" if n / 10 % 2 == 0 else "reliquia"]
	return o


static func estado(j: Jogador, t := -1) -> Dictionary:
	t = t if t >= 0 else Eventos.agora()
	var e: Dictionary = j.diario.get_or_add("torre_sem_fim", {"semana": -1, "andar": 0, "usos": {}, "dia": -1, "quedas": 0, "recorde": 0})
	if int(e.semana) != Eventos.semana(t):
		e.semana = Eventos.semana(t)
		e.andar = partida(int(e.recorde))
		e.usos = {}
		e["volta"] = e.andar  # a primeira vitória da semana paga de novo o chefe do ponto de volta
	if int(e.dia) != Rotina.dia(t):
		e.dia = Rotina.dia(t)
		e.quedas = 0
	return e


## Tentativas que sobram hoje: só a derrota gasta.
static func folego(j: Jogador) -> int:
	return maxi(0, int(cfg().quedas) - int(estado(j).quedas))


static func usos(j: Jogador, uid: String) -> int:
	return int((estado(j).usos as Dictionary).get(uid, 0))


static func _curva(v: Array, n: int) -> float:
	return minf(float(v[2]), float(v[0]) + float(v[1]) * n)


static func _rng(t: int, extra := 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misticos:torre:%d:%d" % [Eventos.semana(t), extra])
	return rng


## A regra da semana: a mesma em todos os andares.
static func regra(t := -1) -> Dictionary:
	t = t if t >= 0 else Eventos.agora()
	var ids: Array = cfg().regras
	var id := String(ids[posmod(Eventos.semana(t) * 7 + 3, ids.size())])  # 7 e o tamanho da lista não têm divisor comum: passa por todas
	var g: Dictionary = (DesafioMes.cfg().regras as Array).filter(func(x): return x.id == id)[0]
	var clima := ""
	if g.has("clima"):
		var cl: Array = (BatalhaEstrategica.dados_conv().climas as Dictionary).keys()
		clima = String(cl[_rng(t).randi() % cl.size()])
	var ci: Dictionary = BatalhaEstrategica.clima_info(clima) if clima != "" else {}
	var troca := {"clima": ci.get("nome", ""), "clima_texto": ci.get("texto", "")}
	return {"id": id, "nome": String(g.nome).format(troca), "texto": String(g.texto).format(troca), "clima": clima, "n": int(g.get("n", 3)),
		"liga": String(g.get("liga", "livre")), "modo": g.get("modo", {}), "entra": ""}


## O andar n (1, 2, 3...) no mesmo formato do Desafio do Mês, para usar a mesma tela e a mesma escolha de time.
static func andar(n: int, t := -1) -> Dictionary:
	t = t if t >= 0 else Eventos.agora()
	var a := regra(t)
	var chefe := n % 10 == 0
	var ob := objetivo(n)
	if not ob.is_empty():
		a.modo = (a.modo as Dictionary).duplicate()
		a.modo["objetivo"] = ob
		a["objetivo"] = ob
	var l: Array = Rivais.dados().magos.keys().filter(func(id): return (String(id).begins_with("prof_") or String(id).ends_with("_4")) == chefe)
	DesafioMes._embaralhar(l, _rng(t, 1 if chefe else 0))
	var gente := {}  # Darian e os colegas estão em sete escolas: uma vez cada na fila
	l = l.filter(func(id):
		var novo: bool = not gente.has(Rivais.pessoa(id))
		gente[Rivais.pessoa(id)] = true
		return novo)
	a.merge({"k": n - 1, "el": "", "torre": true, "chefe": chefe, "rodadas": 99, "regra": a.id, "rival": String(l[(n / 10 if chefe else n) % l.size()]),
		"nivel_rel": mini(int(cfg().nivel[2]), int(cfg().nivel[0]) + n / int(cfg().nivel[1])),
		"forca": _curva(cfg().forca, n) + (float(cfg().chefe) if chefe else 0.0), "esperteza": _curva(cfg().esperteza, n)}, true)
	return a


static func premio(n: int) -> Array:
	if n % 5 != 0:
		return []
	var it: Array = cfg().itens
	return [["aco", int(cfg().aco[0]) + int(cfg().aco[1]) * n], (it[(n / 5 - 1) % it.size()] as Array).duplicate()]


## Anota a luta. Devolve {venceu, andar, itens, recorde (bateu o recorde?), folego}.
static func registrar(j: Jogador, a: Dictionary, time: Array, venceu: bool) -> Dictionary:
	var e := estado(j)
	var n := int(a.k) + 1
	var r := {"venceu": venceu, "andar": n, "itens": [], "recorde": false}
	if not venceu:
		e.quedas = int(e.quedas) + 1
	elif n == int(e.andar) + 1:
		e.andar = n
		for m in time:
			e.usos[m.uid] = int(e.usos.get(m.uid, 0)) + 1
		r.itens = premio(n)
		if int(e.get("volta", 0)) > 0:
			r["volta"] = int(e.volta)
			for it in premio(int(e.volta)):
				var ja: Array = r.itens.filter(func(x): return x[0] == it[0])
				if ja.is_empty():
					r.itens.append(it)
				else:
					ja[0][1] = int(ja[0][1]) + int(it[1])
			e.volta = 0
		if n % 5 == 0:  # andar com prêmio; o chefe (a cada 10) sempre solta um chapéu
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var arm := Armadura.sortear_queda(j, "torre", "", rng, 0, n % 10 == 0)
			if arm != "":
				r.itens.append([arm, 1])
		for it in r.itens:
			Rotina.dar(j, String(it[0]), int(it[1]))
		if n > int(e.recorde):
			r.recorde = int(e.recorde) > 0
			e.recorde = n
	r["folego"] = folego(j)
	return r


# ================================================================ marcos do nível 45 ao 75

static func _marcos(j: Jogador) -> Dictionary:
	return j.mundo.get_or_add("marcos", {"ganhos": [], "ligados": {}})


## Entrega os marcos dos níveis já alcançados (uma vez cada; quem já passou recebe ao carregar).
static func dar_marcos(j: Jogador) -> void:
	for mc in cfg().marcos:
		if j.nivel < int(mc.nivel):
			return
		var g: Array = _marcos(j).ganhos
		if g.any(func(x): return int(x) == int(mc.nivel)):
			continue
		g.append(int(mc.nivel))
		match String(mc.tipo):
			"movel":
				Casa._inv_mais(Casa.estado(j), String(mc.id), 1)
			"traje":
				if not String(mc.id) in j.trajes:
					j.trajes.append(String(mc.id))
			"efeito":
				_marcos(j).ligados[mc.id] = true
		j.avisos.append({"recompensa": ["torre_sem_fim", "Marco do nível %d: %s" % [int(mc.nivel), mc.nome], String(mc.texto), "#f2c14e"]})


## Os efeitos que o mago já ganhou: [{id, nome, ligado}].
static func efeitos(j: Jogador) -> Array:
	return (cfg().marcos as Array).filter(func(mc): return mc.tipo == "efeito" and _marcos(j).ligados.has(mc.id)).map(func(mc):
		return {"id": String(mc.id), "nome": String(mc.nome), "ligado": bool(_marcos(j).ligados[mc.id])})


static func ligado(j: Jogador, id: String) -> bool:
	return j.nivel >= 55 and bool((_marcos(j).ligados as Dictionary).get(id, false))


static func alternar(j: Jogador, id: String) -> void:
	if (_marcos(j).ligados as Dictionary).has(id):
		_marcos(j).ligados[id] = not bool(_marcos(j).ligados[id])
