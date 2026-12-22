class_name Forja
extends RefCounted
## Forja Rúnica (Fase O, briefing 5.2): forja relíquias de um conjunto que o mago já achou, com Aço Negro e
## Fragmentos de Minério, e funde 3 relíquias soltas da mesma raridade numa melhor.
## O martelo (3 batidas no ritmo) dá até 10% de chance de a peça sair uma raridade acima, dentro da fornalha.


static func cfg() -> Dictionary:
	return Oficios.dados().forja


static func fornalha(i: int) -> Dictionary:
	return cfg().fornalhas[i]


static func aberta(j: Jogador, i: int) -> bool:
	return Oficina.tem(j, String(fornalha(i).no))


## Conjuntos que o mago pode forjar: os das relíquias que já teve.
static func conjuntos(j: Jogador) -> Array:
	var l: Array = Oficios.estado(j).conjuntos
	for r in j.reliquias:
		var cid := String(Reliquias.peca(String(r.id)).get("conjunto", ""))
		if cid != "" and not cid in l:
			l.append(cid)
	return l


## A peça (id) de um conjunto e tipo.
static func peca_de(cid: String, tipo: String) -> String:
	for id in Reliquias.cfg().pecas:
		var p: Dictionary = Reliquias.cfg().pecas[id]
		if String(p.conjunto) == cid and String(p.peca) == tipo:
			return id
	return ""


static func desconto(j: Jogador) -> float:
	return minf(float(cfg().desconto_max), float(cfg().desconto_nivel) * (Oficios.nivel(j, "forja") - 1))


static func custo(j: Jogador, i: int) -> int:
	return roundi(int(fornalha(i).aco) * (1.0 - desconto(j)))


static func motivo(j: Jogador, i: int, cid: String, tipo: String) -> String:
	if not aberta(j, i):
		return "A %s ainda não foi comprada no Mural da Oficina." % String(fornalha(i).nome)
	if not cid in conjuntos(j):
		return "Ache uma relíquia deste conjunto para aprender a forjá-lo."
	if peca_de(cid, tipo) == "":
		return "Escolha a peça."
	if j.inventario.aco_negro < custo(j, i):
		return "Falta Aço Negro (%d de %d)." % [j.inventario.aco_negro, custo(j, i)]
	var fr := int(fornalha(i).minerio)
	if j.inventario.quantidade("fragmento_minerio") < fr:
		return "Falta Fragmento de Minério (%d de %d): cai na mina." % [j.inventario.quantidade("fragmento_minerio"), fr]
	return ""


## Forja. `acertos`: batidas no ritmo (0 a 3). Retorna {ok, id, raridade, uid, subiu_raridade, xp, subiu}.
static func forjar(j: Jogador, i: int, cid: String, tipo: String, acertos: int, rng: RandomNumberGenerator) -> Dictionary:
	var m := motivo(j, i, cid, tipo)
	if m != "":
		return {"ok": false, "motivo": m}
	var f := fornalha(i)
	j.inventario.gastar_aco(custo(j, i))
	j.inventario.remover("fragmento_minerio", int(f.minerio))
	var rar := ""
	var x := rng.randf()
	for k in Reliquias.RARIDADES:
		if f.chances.has(k):
			rar = k
			x -= float(f.chances[k])
			if x <= 0.0:
				break
	var melhorou := false
	var acima := Reliquias.RARIDADES.find(rar) + 1
	if acima < Reliquias.RARIDADES.size() and f.chances.has(Reliquias.RARIDADES[acima]) and rng.randf() < float(cfg().martelo[clampi(acertos, 0, 3)]):
		rar = Reliquias.RARIDADES[acima]
		melhorou = true
	return _entregar(j, peca_de(cid, tipo), rar, int(f.xp), melhorou)


static func _entregar(j: Jogador, id: String, rar: String, xp: int, melhorou: bool) -> Dictionary:
	Reliquias.ganhar(j, id, rar)
	j.diario["reliquias_forjadas"] = int(j.diario.get("reliquias_forjadas", 0)) + 1
	return {"ok": true, "id": id, "raridade": rar, "uid": String(j.reliquias[-1].uid), "melhorou": melhorou, "xp": xp,
		"subiu": Oficios.ganhar_xp(j, "forja", xp)}


# ================================================================ fundir 3 em 1

## Relíquias soltas (fora dos encaixes) de uma raridade.
static func soltas(j: Jogador, raridade: String) -> Array:
	return j.reliquias.filter(func(r): return String(r.raridade) == raridade and Reliquias.onde(j, String(r.uid)).is_empty())


static func custo_fundir(j: Jogador, raridade: String) -> int:
	return roundi(int(cfg().fundir[raridade][0]) * (1.0 - desconto(j))) if cfg().fundir.has(raridade) else 0


static func motivo_fundir(j: Jogador, uids: Array) -> String:
	if uids.size() != 3:
		return "Escolha 3 relíquias soltas da mesma raridade."
	var rar := ""
	var vistos := {}
	for u in uids:
		var r := Reliquias.buscar(j, String(u))
		if r.is_empty() or vistos.has(u):
			return "Escolha 3 relíquias diferentes."
		vistos[u] = true
		if not Reliquias.onde(j, String(u)).is_empty():
			return "Uma delas está presa num espírito."
		if rar != "" and String(r.raridade) != rar:
			return "As 3 precisam ter a mesma raridade."
		rar = String(r.raridade)
	if not cfg().fundir.has(rar):
		return "Relíquia lendária já é o topo."
	var no_id := String(cfg().fundir[rar][1])
	if not Oficina.tem(j, no_id):
		return "Fundir esta raridade pede a %s (Mural da Oficina)." % String(Oficina.no(no_id).nome)
	if j.inventario.aco_negro < custo_fundir(j, rar):
		return "Falta Aço Negro (%d de %d)." % [j.inventario.aco_negro, custo_fundir(j, rar)]
	return ""


## Funde: a peça nova é de um dos conjuntos das três, uma raridade acima. O Aço dos níveis delas volta pela metade.
static func fundir(j: Jogador, uids: Array, rng: RandomNumberGenerator) -> Dictionary:
	var m := motivo_fundir(j, uids)
	if m != "":
		return {"ok": false, "motivo": m}
	conjuntos(j)  # guarda os conjuntos das três antes de elas sumirem
	var tres: Array = uids.map(func(u): return Reliquias.buscar(j, String(u)))
	var rar := String(tres[0].raridade)
	j.inventario.gastar_aco(custo_fundir(j, rar))
	var modelo: Dictionary = tres[rng.randi_range(0, 2)]
	var cid := String(Reliquias.peca(String(modelo.id)).conjunto)
	var volta := 0
	for r in tres:
		volta += Reliquias.aco_investido(r) / 2
		Reliquias._apagar(j, String(r.uid))
	j.inventario.aco_negro += volta
	var tipos: Array = Reliquias.cfg().pecas_nome.keys()
	var nova := peca_de(cid, String(tipos[rng.randi_range(0, tipos.size() - 1)]))
	var res := _entregar(j, nova if nova != "" else String(modelo.id), Reliquias.RARIDADES[Reliquias.RARIDADES.find(rar) + 1], int(cfg().fundir[rar][2]), false)
	res["aco_volta"] = volta
	return res
