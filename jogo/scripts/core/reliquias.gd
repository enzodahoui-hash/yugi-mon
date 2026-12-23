class_name Reliquias
extends RefCounted
## Relíquias (Fase N, briefing 4.5): peças presas aos encaixes dos espíritos. Dados em data/reliquias.json.
## Save: Jogador.reliquias [{uid, id, raridade, nivel}] e Jogador.espiritos[id].reliquias [uid por encaixe].
## Peças: amuleto (ataque), anel (vida e defesa), cristal (ataque dos tipos do conjunto), selo (recurso do conjunto).
## Só contam as relíquias dos espíritos equipados. 2 peças do mesmo conjunto no mesmo espírito dão o bônus do conjunto.

const RARIDADES := ["comum", "rara", "epica", "lendaria"]


static func cfg() -> Dictionary:
	return Dados.reliquias


static func peca(id: String) -> Dictionary:
	return cfg().pecas.get(id, {})


static func conjunto(id: String) -> Dictionary:
	return cfg().conjuntos.get(String(peca(id).get("conjunto", "")), {})


static func cor(raridade: String) -> Color:
	return Color(String(cfg().raridades.get(raridade, {}).get("cor", "#ffffff")))


static func nome(r: Dictionary) -> String:
	return "%s (%s, nv %d)" % [peca(r.id).nome, cfg().raridades[r.raridade].nome, int(r.nivel)]


static func icone(id: String) -> String:
	return "rel_" + id


## Valor da relíquia no nível dela (cada nível soma +10% do valor base).
static func valor(r: Dictionary) -> float:
	var base: float = cfg().valores[String(peca(r.id).peca)][RARIDADES.find(String(r.raridade))]
	return base * (1.0 + 0.1 * (int(r.nivel) - 1))


static func texto_efeito(r: Dictionary) -> String:
	var p := peca(r.id)
	var v := roundi(valor(r) * 1000) / 10.0
	var c := conjunto(r.id)
	match String(p.peca):
		"amuleto":
			return "+%s%% ataque" % v
		"anel":
			return "+%s%% vida e defesa" % v
		"cristal":
			return "+%s%% ataque das criaturas %s" % [v, _tipos_txt(c.tipos)]
		_:
			return "+%s%% %s" % [v, Espiritos.NOMES_EFEITO.get(String(c.recurso_selo), "")]


static func texto_conjunto(cid: String) -> String:
	var c: Dictionary = cfg().conjuntos[cid]
	var b: Dictionary = c.bonus_2
	if b.has("atk_tipo"):
		return "%s (2 peças): +%d%% ataque das criaturas %s" % [c.nome, roundi(float(b.atk_tipo) * 100), _tipos_txt(c.tipos)]
	var k := String(b.keys()[0])
	return "%s (2 peças): +%d%% %s" % [c.nome, roundi(float(b[k]) * 100), Espiritos.NOMES_EFEITO.get(k, k)]


static func _tipos_txt(tipos: Array) -> String:
	return " e ".join(tipos.map(func(t): return String(Espiritos.NOMES_TIPO.get(t, t))))


# ================================================================ inventário

static func buscar(j: Jogador, uid: String) -> Dictionary:
	for r in j.reliquias:
		if String(r.uid) == uid:
			return r
	return {}


## Espírito e encaixe onde a relíquia está presa, ou {}.
static func onde(j: Jogador, uid: String) -> Dictionary:
	for sid in j.espiritos:
		var l: Array = j.espiritos[sid].get("reliquias", [])
		var i := l.find(uid)
		if i >= 0:
			return {"espirito": sid, "encaixe": i}
	return {}


static func ganhar(j: Jogador, id: String, raridade: String) -> String:
	var n := 0
	for r in j.reliquias:
		n = maxi(n, int(String(r.uid).substr(1)))
	j.reliquias.append({"uid": "r%d" % (n + 1), "id": id, "raridade": raridade, "nivel": 1})
	Forja.conjuntos(j)  # o conjunto achado fica conhecido, mesmo que a peça seja desmontada
	return "Relíquia: %s (%s)!" % [peca(id).nome, cfg().raridades[raridade].nome]


## Sorteia e dá uma relíquia. conjunto "" = qualquer um; tabela "normal" ou "raid5".
static func sortear(j: Jogador, rng: RandomNumberGenerator, cid := "", tabela := "normal") -> String:
	var ids: Array = []
	for id in cfg().pecas:
		if cid == "" or String(cfg().pecas[id].conjunto) == cid:
			ids.append(id)
	var id: String = ids[rng.randi_range(0, ids.size() - 1)]
	var t: Dictionary = cfg().sorteio[tabela]
	var x := rng.randf()
	var rar := "comum"
	for k in RARIDADES:
		if t.has(k):
			x -= float(t[k])
			rar = k
			if x <= 0.0:
				break
	return ganhar(j, id, rar)


## Sorteio de queda: chance de ganhar uma relíquia. Só depois que o jogador tem espíritos.
static func tentar_drop(j: Jogador, chance: float, rng: RandomNumberGenerator, cid := "", tabela := "normal") -> String:
	if j.espiritos.is_empty() or rng.randf() >= chance:
		return ""
	return sortear(j, rng, cid, tabela)


# ================================================================ encaixes

## Encaixes de um espírito: [{estrela, aberto}] (quantos a raridade tem; abrem com as estrelas).
static func encaixes(j: Jogador, sid: String) -> Array:
	var rar := String(Espiritos.dados(sid).get("raridade", "incomum"))
	var est := Espiritos.estrelas(j, sid)
	var out: Array = []
	for e in cfg().encaixes.get(rar, [1]):
		out.append({"estrela": int(e), "aberto": est >= int(e)})
	return out


static func no_encaixe(j: Jogador, sid: String, i: int) -> String:
	var l: Array = j.espiritos.get(sid, {}).get("reliquias", [])
	return String(l[i]) if i < l.size() else ""


static func pode_por(j: Jogador, sid: String, i: int, uid: String) -> String:
	var enc := encaixes(j, sid)
	if i >= enc.size() or not enc[i].aberto:
		return "Este encaixe ainda está fechado."
	var r := buscar(j, uid)
	if r.is_empty():
		return "Relíquia não encontrada."
	if not onde(j, uid).is_empty():
		return "Esta relíquia já está presa a um espírito."
	var tipo := String(peca(r.id).peca)
	for k in enc.size():
		var o := no_encaixe(j, sid, k)
		if k != i and o != "" and String(peca(buscar(j, o).id).peca) == tipo:
			return "Este espírito já tem um %s." % cfg().pecas_nome[tipo]
	return ""


## Prende a relíquia no encaixe. A que estava lá é destruída (a tela avisa antes).
static func por(j: Jogador, sid: String, i: int, uid: String) -> String:
	var e := pode_por(j, sid, i, uid)
	if e != "":
		return e
	var l: Array = j.espiritos[sid].get("reliquias", ["", "", "", ""]).duplicate()
	while l.size() < 4:
		l.append("")
	var velha := String(l[i])
	if velha != "":
		_apagar(j, velha)
	l[i] = uid
	j.espiritos[sid]["reliquias"] = l
	return ""


## Tira a relíquia inteira do encaixe pagando a Pinça Arcana (Aço Negro).
static func tirar(j: Jogador, sid: String, i: int) -> String:
	var uid := no_encaixe(j, sid, i)
	if uid == "":
		return "Encaixe vazio."
	var c := int(cfg().custo_tirar_aco)
	if j.inventario.aco_negro < c:
		return "A Pinça Arcana custa %s Aço Negro." % Rotina.milhar(c)
	j.inventario.aco_negro -= c
	j.espiritos[sid].reliquias[i] = ""
	return ""


static func _apagar(j: Jogador, uid: String) -> void:
	for k in j.reliquias.size():
		if String(j.reliquias[k].uid) == uid:
			j.reliquias.remove_at(k)
			return


# ================================================================ nível e desmontar

static func custo_nivel(r: Dictionary) -> int:
	if int(r.nivel) >= int(cfg().nivel_max):
		return 0
	return int(cfg().custo_nivel_aco) * (int(r.nivel) + 1) * int(cfg().raridades[r.raridade].mult_custo)


static func fortalecer(j: Jogador, uid: String) -> String:
	var r := buscar(j, uid)
	var c := custo_nivel(r)
	if c <= 0:
		return "Já está no nível máximo."
	if j.inventario.aco_negro < c:
		return "Falta Aço Negro (%d/%d)." % [j.inventario.aco_negro, c]
	j.inventario.aco_negro -= c
	r.nivel = int(r.nivel) + 1
	return ""


## Aço já gasto nos níveis desta relíquia.
static func aco_investido(r: Dictionary) -> int:
	var t := 0
	for n in range(2, int(r.nivel) + 1):
		t += int(cfg().custo_nivel_aco) * n * int(cfg().raridades[r.raridade].mult_custo)
	return t


## Desmonta uma relíquia solta: devolve Pó Espiritual e metade do Aço investido.
static func desmontar(j: Jogador, uid: String) -> String:
	var r := buscar(j, uid)
	if r.is_empty():
		return "Relíquia não encontrada."
	if not onde(j, uid).is_empty():
		return "Tire a relíquia do espírito antes de desmontar."
	var po := int(cfg().raridades[r.raridade].po_desmontar)
	var aco := aco_investido(r) / 2
	j.inventario.adicionar("po_espiritual", po)
	j.inventario.aco_negro += aco
	_apagar(j, uid)
	return "Desmontada: +%d Pó Espiritual%s." % [po, (", +%d Aço Negro" % aco) if aco > 0 else ""]


# ================================================================ bônus

## Bônus das relíquias de um espírito: {atk, def, hp, aco, captura, ..., "tipos": {tipo: ataque}}.
static func bonus_espirito(j: Jogador, sid: String) -> Dictionary:
	var b := {"tipos": {}}
	var por_conj := {}
	for uid in j.espiritos.get(sid, {}).get("reliquias", []):
		if String(uid) == "":
			continue
		var r := buscar(j, String(uid))
		if r.is_empty():
			continue
		var p := peca(r.id)
		var c := conjunto(r.id)
		var v := valor(r)
		por_conj[p.conjunto] = int(por_conj.get(p.conjunto, 0)) + 1
		match String(p.peca):
			"amuleto":
				b["atk"] = float(b.get("atk", 0.0)) + v
			"anel":
				b["hp"] = float(b.get("hp", 0.0)) + v
				b["def"] = float(b.get("def", 0.0)) + v
			"cristal":
				for t in c.tipos:
					b.tipos[t] = float(b.tipos.get(t, 0.0)) + v
			_:
				var k := String(c.recurso_selo)
				b[k] = float(b.get(k, 0.0)) + v
	for cid in por_conj:
		if int(por_conj[cid]) >= 2:
			var c2: Dictionary = cfg().conjuntos[cid]
			for k in c2.bonus_2:
				if k == "atk_tipo":
					for t in c2.tipos:
						b.tipos[t] = float(b.tipos.get(t, 0.0)) + float(c2.bonus_2[k])
				else:
					b[k] = float(b.get(k, 0.0)) + float(c2.bonus_2[k])
	return b


## Conjuntos com 2 peças ou mais num espírito.
static func conjuntos_ativos(j: Jogador, sid: String) -> Array:
	var cont := {}
	for uid in j.espiritos.get(sid, {}).get("reliquias", []):
		var r := buscar(j, String(uid))
		if not r.is_empty():
			cont[peca(r.id).conjunto] = int(cont.get(peca(r.id).conjunto, 0)) + 1
	return cont.keys().filter(func(k): return int(cont[k]) >= 2)
