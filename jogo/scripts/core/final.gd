class_name Final
extends RefCounted
## Batalha final com Ozne (Fase H8): quando a Torre de Ozne abre, o time de Ozne, o Grimorix e o que
## a vitória entrega. Números em data/final.json; a batalha em core/batalha_final.gd.
## Save: jogador.mundo["ozne_vencido"] e jogador.mundo["grimorix_recebido"] (padrão: ausentes = falso).

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/final.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func liberada(j: Jogador) -> bool:
	return j.nivel >= int(dados().nivel_min)


static func vencida(j: Jogador) -> bool:
	return bool(j.mundo.get("ozne_vencido", false))


static func tem_grimorix(j: Jogador) -> bool:
	if bool(j.mundo.get("grimorix_recebido", false)):
		return true
	for m in j.estabulo:
		if m.especie_id == String(dados().supremo):
			return true
	return false


static func nivel_ozne(nivel_medio_time: int) -> int:
	return maxi(int(dados().nivel_piso), nivel_medio_time + int(dados().nivel_rel))


## Heptarion + 2 lendárias sorteadas.
static func time_ozne(nivel: int, rng: RandomNumberGenerator) -> Array[Mistico]:
	var ids: Array = (dados().time as Array).duplicate()
	var pool: Array = (dados().lendarias as Array).duplicate()
	for i in int(dados().n_lendarias):
		ids.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	var t: Array[Mistico] = []
	for id in ids:
		var k := float(dados().get("mult_mitica", 1.0)) if String(Dados.especies[id].raridade) == "mitica" else 1.0
		var m := Mistico.criar(String(id), nivel, rng, null, float(dados().get("mult_hp_time", 1.0)) * k, float(dados().get("mult_atk_time", 1.0)) * k)
		m.sortear_golpes(rng)
		t.append(m)
	return t


static func supremo_ozne(nivel: int, rng: RandomNumberGenerator) -> Mistico:
	var k := float(dados().get("mult_mitica", 1.0))
	var m := Mistico.criar(String(dados().supremo), nivel, rng, null, float(dados().mult_hp_supremo) * k, k)
	m.sortear_golpes(rng)
	return m


static func modo() -> Dictionary:
	var m: Dictionary = Modos.modo("mago").duplicate(true)
	m.nome = "Batalha final"
	m.max_rodadas = int(dados().max_rodadas)
	return m


static func criar_batalha(time: Array[Mistico], nivel: int, rng: RandomNumberGenerator, deck: Array, semente := -1) -> BatalhaFinal:
	return BatalhaFinal.new(time, time_ozne(nivel, rng), supremo_ozne(nivel, rng), modo(), semente, deck, dados().deck)


## Resultado: na 1ª vitória, o Grimorix (1 por save) e as recompensas grandes; revanche dá menos.
## Retorna {texto: Array, grimorix: Mistico ou null, primeira: bool}.
static func aplicar_resultado(j: Jogador, b: BatalhaFinal, time_usado: Array, rng: RandomNumberGenerator) -> Dictionary:
	var r := {"texto": [], "grimorix": null, "primeira": false}
	for m in b.time:
		m.buffs.clear()
	r.texto.append_array(Sequencia.fim_de_batalha(j, b, "final", b.estado == Batalha.Estado.VITORIA))
	if b.estado != Batalha.Estado.VITORIA:
		j.diario.derrotas += 1
		return r
	var primeira := not vencida(j)
	r.primeira = primeira
	var rec: Dictionary = dados().recompensas if primeira else dados().revanche
	var aco := int(rec.get("aco_negro", 0))
	if not primeira and PremioDuelo.ozne_cheio(j):  # uma revanche por semana vale o prêmio grande
		aco = int(rec.aco_semana)
		j.diario["ozne_semana"] = Eventos.semana(Eventos.agora())
	j.inventario.aco_negro += aco
	j.diario.aco_total += aco
	if rec.has("po_arcano"):
		j.inventario.adicionar("po_arcano", int(rec.po_arcano))
	var t_desc := Descanso.usar(j)
	if t_desc != "":
		r.texto.append(t_desc)
	for m in time_usado:
		Colecao.dar_xp_mistico(j, m, int(rec.get("xp_misticos", 0)))
	r.texto.append("+%s de Aço Negro%s, +%d XP para o time" % [Rotina.milhar(aco), (", +%d Pó Arcano" % int(rec.po_arcano)) if rec.has("po_arcano") else "", int(rec.get("xp_misticos", 0)) * Descanso.mult()])
	if Colecao.dar_xp_mago(j, int(rec.get("xp_mago", 0))) > 0:
		r.texto.append("Você subiu para o nível de mago %d!" % j.nivel)
	j.mundo["ozne_vencido"] = true
	if not tem_grimorix(j):
		var soma := 0
		for m in time_usado:
			soma += m.nivel
		var g := Mistico.criar(String(dados().supremo), Progressao.nivel_chegada(String(dados().supremo), "final", maxi(1, roundi(float(soma) / maxi(1, time_usado.size())))), rng)
		g.sortear_golpes(rng)
		j.adicionar_mistico(g, "Torre de Ozne")
		j.mundo["grimorix_recebido"] = true
		r.grimorix = g
		r.texto.append("O Grimorix escolheu você! Ele está no seu estábulo.")
	return r
