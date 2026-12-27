class_name Cerco
extends RefCounted
## Cerco de domingo (M3, aprovado em 26/12): aos domingos, a Ordem com mais torres defende a academia-castelo de uma
## capital. São 3 fases seguidas e cada criatura vence só uma: dá para usar 9. Vencer põe a sua bandeira no castelo e dá
## desconto nas lojas até o domingo seguinte. Se a Ordem com mais torres é a sua, você defende contra a segunda.
## Números em data/ginasios.json → cerco. Save: ginasios.cerco = {sem, reino, ordem (quem está no castelo), rival (a Ordem
## contra quem você luta), nivel, fase, usadas, quedas, dono: {reino, ordem, ate}} e diario.cercos (quantos venceu).

const DIA := 86400


static func cfg() -> Dictionary:
	return Ginasios.cfg().cerco


static func fases() -> Array:
	return cfg().fases


static func liberado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel_min) and Ginasios.ordem(j) != ""


static func _agora(t: int) -> int:
	return t if t >= 0 else Eventos.agora()


static func domingo(t := -1) -> bool:
	return _agora(t) >= Eventos._segunda(_agora(t)) + 6 * DIA


## Segundos até o domingo começar ou, no domingo, até ele acabar.
static func falta(t := -1) -> int:
	t = _agora(t)
	return Eventos._segunda(t) + (7 if domingo(t) else 6) * DIA - t


static func estado(j: Jogador) -> Dictionary:
	return Ginasios.estado(j).get_or_add("cerco", {"sem": -1, "reino": "", "ordem": "", "rival": "", "nivel": 0, "fase": 0, "usadas": [], "quedas": 0, "dono": {}})


## O cerco deste domingo já foi armado?
static func valendo(j: Jogador, t := -1) -> bool:
	return liberado(j) and domingo(t) and int(estado(j).sem) == Eventos.semana(_agora(t))


## Primeira vez no domingo: escolhe o castelo e trava quem defende e o nível. `reinos`: ids dos mapas abertos.
static func armar(j: Jogador, reinos: Array, t := -1) -> bool:
	t = _agora(t)
	if not liberado(j) or not domingo(t) or valendo(j, t):
		return false
	var l: Array = reinos.filter(func(r): return Ginasios.ordens().has(String(r).trim_prefix("reino_")))
	if l.is_empty():
		return false
	l.sort()
	var tab := PlacarOrdens.tabela(j, t)
	tab.sort_custom(func(a, b): return int(a.torres) > int(b.torres) if int(a.torres) != int(b.torres) else int(a.pontos) > int(b.pontos))
	var minha := Ginasios.ordem(j)
	var niveis: Array = j.estabulo.map(func(m): return m.nivel)
	niveis.sort()
	niveis = niveis.slice(-9)
	var soma := 0
	for n in niveis:
		soma += int(n)
	estado(j).merge({"sem": Eventos.semana(t), "reino": String(l[Eventos.semana(t) % l.size()]), "ordem": String(tab[0].ordem),
		"rival": String(tab[1].ordem if String(tab[0].ordem) == minha else tab[0].ordem), "nivel": maxi(8, soma / maxi(1, niveis.size())), "fase": 0, "usadas": [], "quedas": 0}, true)
	return true


static func defendendo(j: Jogador) -> bool:
	return String(estado(j).ordem) == Ginasios.ordem(j)


static func venceu_hoje(j: Jogador, t := -1) -> bool:
	return valendo(j, t) and int(estado(j).fase) >= fases().size()


static func folego(j: Jogador) -> int:
	return maxi(0, int(cfg().quedas) - int(estado(j).quedas))


static func pode_lutar(j: Jogador, t := -1) -> bool:
	return valendo(j, t) and not venceu_hoje(j, t) and folego(j) > 0


static func ja_lutou(j: Jogador, uid: String) -> bool:
	return uid in (estado(j).usadas as Array)


## A fase k no formato do Desafio do Mês (mesma tela de escolher time e mesma luta).
static func fase(j: Jogador, k: int) -> Dictionary:
	var f: Dictionary = fases()[k]
	var d: Dictionary = f.get("defesa", {}) if defendendo(j) else {}
	return {"k": k, "cerco": true, "nome": String(f.nome), "texto": String(d.get("texto", f.texto)), "modo": (d.get("modo", f.get("modo", {})) as Dictionary).duplicate(true),
		"n": 3, "liga": "livre", "entra": "", "el": "", "clima": "", "chefe": k == fases().size() - 1, "rodadas": 99, "rival": "liga_%s_%d" % [estado(j).rival, int(f.rival)],
		"nivel": int(estado(j).nivel) + int(f.nivel_rel), "nivel_rel": int(f.nivel_rel), "forca": float(f.forca), "esperteza": float(f.esperteza)}


## Anota a luta: {venceu, fase, itens, conquistou, lumes}. Só a vitória gasta as criaturas; a derrota gasta uma tentativa.
static func registrar(j: Jogador, time: Array, venceu: bool, t := -1) -> Dictionary:
	t = _agora(t)
	var e := estado(j)
	var r := {"venceu": venceu, "fase": int(e.fase), "itens": [], "conquistou": false, "lumes": {}}
	if not pode_lutar(j, t):
		return r
	if not venceu:
		e.quedas = int(e.quedas) + 1
		return r
	for m in time:
		e.usadas.append(m.uid)
	r.itens = fases()[int(e.fase)].itens.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var arm := Armadura.sortear_queda(j, "cerco", Campanha.elemento_do_mapa(String(e.reino)), rng, 0, int(e.fase) + 1 == fases().size())
	if arm != "":
		r.itens.append([arm, 1])
	for it in r.itens:
		Rotina.dar(j, String(it[0]), int(it[1]))
	e.fase = int(e.fase) + 1
	if int(e.fase) < fases().size():
		return r
	r.conquistou = true
	e.dono = {"reino": String(e.reino), "ordem": Ginasios.ordem(j), "ate": Eventos._segunda(t) + 13 * DIA}
	j.diario["cercos"] = int(j.diario.get("cercos", 0)) + 1
	r.lumes = Ginasios.ganhar_lumes(j, int(cfg().lumes), t)
	return r


# ================================================================ o que fica na semana

static func _meu(j: Jogador, t: int) -> bool:
	var d: Dictionary = estado(j).dono
	return not d.is_empty() and int(d.ate) > t


## Quanto as lojas abatem do preço em Aço (0.1 = 10%).
static func desconto(j: Jogador, t := -1) -> float:
	return float(cfg().desconto) if j != null and _meu(j, _agora(t)) else 0.0


static func preco(j: Jogador, p: int) -> int:
	return maxi(1, roundi(p * (1.0 - desconto(j)))) if p > 0 else p


## A Ordem que tem a bandeira no castelo deste mapa ("" = nenhuma).
static func bandeira(j: Jogador, mapa_id: String, t := -1) -> String:
	t = _agora(t)
	if _meu(j, t) and String(estado(j).dono.reino) == mapa_id:
		return String(estado(j).dono.ordem)
	return String(estado(j).ordem) if valendo(j, t) and String(estado(j).reino) == mapa_id else ""
