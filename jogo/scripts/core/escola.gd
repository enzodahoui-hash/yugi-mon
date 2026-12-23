class_name Escola
## Regras das escolas dos reinos (Fase I): aulas, prova do reino (Insígnia), duelos com alunos,
## Liga do Reino (ginásio) e alquimia. Os dados vêm de data/interiores.json (gerado).
## Save: Jogador.insignias, aulas_feitas, duelos_escola, liga (todos com valor padrão vazio).


## Times de NPC: espécies da lista, no nível pedido, com golpes sorteados.
static func montar_time(especies: Array, nivel: int, n: int, rng: RandomNumberGenerator) -> Array[Mistico]:
	var t: Array[Mistico] = []
	if especies.is_empty():
		return t
	for i in n:
		var id := String(especies[(i + rng.randi_range(0, especies.size() - 1)) % especies.size()]) if especies.size() > n else String(especies[i % especies.size()])
		if not Dados.especies.has(id):
			continue
		var m := Mistico.criar(id, maxi(2, nivel), rng)
		m.sortear_sexo(rng)
		m.sortear_golpes(rng)
		t.append(m)
	return t


## Nível dos NPC: o nível médio do time do jogador mais o ajuste, nunca abaixo do piso.
static func nivel_npc(j: Jogador, rel: int, piso := 5) -> int:
	var soma := 0
	var n := 0
	for m in j.time():
		soma += m.nivel
		n += 1
	return maxi(piso, (soma / maxi(1, n)) + rel)


# ---------------------------------------------------------------- aulas e prova

static func aulas(tema: String) -> Array:
	return Interiores.escola(tema).get("aulas", [])


static func aula_feita(j: Jogador, tema: String, i: int) -> bool:
	return i in (j.aulas_feitas.get(tema, []) as Array)


static func aulas_feitas(j: Jogador, tema: String) -> int:
	return (j.aulas_feitas.get(tema, []) as Array).size()


static func marcar_aula(j: Jogador, tema: String, i: int) -> void:
	var l: Array = j.aulas_feitas.get(tema, []).duplicate()
	if not i in l:
		l.append(i)
	j.aulas_feitas[tema] = l


## A prova abre depois das 3 aulas do reino.
static func pode_prova(j: Jogador, tema: String) -> bool:
	return aulas_feitas(j, tema) >= aulas(tema).size()


static func tem_insignia(j: Jogador, tema: String) -> bool:
	return tema in j.insignias


## Recompensa da aula: XP de mago e uma carta do elemento. Retorna as linhas para mostrar.
static func recompensar_aula(j: Jogador, tema: String, i: int, rng: RandomNumberGenerator) -> Array:
	var txt: Array = []
	var primeira := not aula_feita(j, tema, i)
	marcar_aula(j, tema, i)
	var rec: Dictionary = Interiores.dados().get("recompensas", {}).get("aula", {})
	var xp := int(rec.get("xp_mago", 30)) if primeira else int(rec.get("xp_mago_repetir", 10))
	Colecao.dar_xp_mago(j, xp)
	txt.append("+%d XP de mago" % xp)
	if primeira:
		var carta := carta_do_elemento(tema, false, rng)
		if carta != "":
			j.ganhar_carta(carta)
			txt.append("Carta nova: %s" % String(Dados.cartas[carta].get("nome", carta)))
	return txt


## Prova vencida: Insígnia do Reino (1 por reino), carta suprema do elemento e Aço Negro.
static func recompensar_prova(j: Jogador, tema: String, rng: RandomNumberGenerator) -> Array:
	var txt: Array = []
	var rec: Dictionary = Interiores.dados().get("recompensas", {}).get("prova", {})
	if not tem_insignia(j, tema):
		j.insignias.append(tema)
		if not tema in j.reinos_conquistados:
			j.reinos_conquistados.append(tema)
		txt.append("Insígnia do Reino: %s!" % Dados.nome_elemento(tema))
		var sup := carta_do_elemento(tema, true, rng)
		if sup != "":
			j.ganhar_carta(sup)
			txt.append("Carta suprema: %s" % String(Dados.cartas[sup].get("nome", sup)))
		j.inventario.aco_negro += int(rec.get("aco_negro", 150))
		Colecao.dar_xp_mago(j, int(rec.get("xp_mago", 120)))
		txt.append("+%d Aço Negro, +%d XP de mago" % [int(rec.get("aco_negro", 150)), int(rec.get("xp_mago", 120))])
	else:
		j.inventario.aco_negro += int(rec.get("aco_negro_revanche", 40))
		txt.append("Revanche vencida: +%d Aço Negro" % int(rec.get("aco_negro_revanche", 40)))
	return txt


## Uma carta do elemento (comum) ou a suprema do elemento. "" se não existir.
static func carta_do_elemento(tema: String, suprema: bool, rng: RandomNumberGenerator) -> String:
	var op: Array = []
	for id in Dados.cartas:
		var c: Dictionary = Dados.cartas[id]
		if String(c.get("elemento", "")) != tema:
			continue
		if (String(c.get("efeito", "")) == "supremo") == suprema:
			op.append(id)
	op.sort()
	return String(op[rng.randi_range(0, op.size() - 1)]) if not op.is_empty() else ""


# ---------------------------------------------------------------- duelos com alunos (pátio)

static func vitorias_alunos(j: Jogador, tema: String) -> int:
	return int(j.duelos_escola.get(tema, 0))


static func registrar_duelo_aluno(j: Jogador, tema: String) -> void:
	j.duelos_escola[tema] = vitorias_alunos(j, tema) + 1


## Posição do jogador no ranking da escola (os alunos têm pontos fixos; cada vitória vale 1).
static func ranking(j: Jogador, tema: String) -> Array:
	var r: Array = []
	for a in Interiores.escola(tema).get("ranking", []):
		r.append({"nome": String(a.nome), "pontos": int(a.pontos)})
	r.append({"nome": j.nome, "pontos": vitorias_alunos(j, tema), "voce": true})
	r.sort_custom(func(a, b): return a.pontos > b.pontos)
	return r


# ---------------------------------------------------------------- alquimia (laboratório e alquimista)

## Receita que depende de um desbloqueio do Mural da Oficina ("no").
static func receita_aberta(j: Jogador, receita: Dictionary) -> bool:
	return not receita.has("no") or Oficina.tem(j, String(receita.no))


static func pode_fazer(j: Jogador, receita: Dictionary) -> bool:
	if not receita_aberta(j, receita):
		return false
	for it in receita.ingredientes:
		if j.inventario.quantidade(String(it)) < int(receita.ingredientes[it]):
			return false
	return true


static func fazer(j: Jogador, receita: Dictionary) -> bool:
	if not pode_fazer(j, receita):
		return false
	for it in receita.ingredientes:
		for k in int(receita.ingredientes[it]):
			j.inventario.remover(String(it))
	for k in int(receita.get("qtd", 1)):
		j.inventario.adicionar(String(receita.resultado))
	return true
