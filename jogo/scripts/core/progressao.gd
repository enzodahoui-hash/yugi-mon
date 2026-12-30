class_name Progressao
extends RefCounted
## Regras de XP, fortalecer (PM), evolução e classes do mago (GDD 4.1, 4.2, 2).


static func xp_para_nivel_mistico(nivel: int) -> int:
	Dados.garantir()
	var c: Dictionary = Dados.progressao.mistico
	return roundi(c.xp_base * pow(nivel, c.xp_expoente))


static func xp_para_nivel_mago(nivel: int) -> int:
	Dados.garantir()
	var c: Dictionary = Dados.progressao.mago
	return roundi(c.xp_base * pow(nivel, c.xp_expoente))


static var _max := {}  # espécie -> nível máximo (perguntado o tempo todo)


## Até que nível a criatura chega: 55 nas linhas que terminam em super rara (épica), lendária ou suprema; 50 nas outras.
static func nivel_max_de(especie_id: String) -> int:
	if not _max.has(especie_id):
		Dados.garantir()
		var c: Dictionary = Dados.progressao.mistico
		var final_id := String(Dados.linha_de(especie_id).back())
		var super_rara: bool = String(Dados.especies[final_id].raridade) in c.get("raridades_super", [])
		_max[especie_id] = int(c.get("nivel_max_super", c.nivel_max)) if super_rara else int(c.nivel_max)
	return _max[especie_id]


## Até onde uma criatura pode subir com o mago neste nível. Quem já passou não perde nada, só espera.
static func limite_do_mago(nivel_mago: int) -> int:
	Dados.garantir()
	return nivel_mago + int(Dados.progressao.mistico.acima_do_mago)


## Dá XP a um Místico. Retorna quantos níveis subiu. `limite`: limite_do_mago; nele a XP guarda até quase um nível.
static func dar_xp(m: Mistico, quantidade: int, limite := 99) -> int:
	var maximo: int = mini(int(Dados.progressao.mistico.nivel_max), nivel_veterano())
	if m.nivel >= maximo:  # do 40 em diante o nível só sobe com Marcas de Batalha
		m.xp = 0
		return 0
	var subiu := 0
	m.xp += quantidade
	while m.nivel < mini(maximo, limite) and m.xp >= xp_para_nivel_mistico(m.nivel):
		m.xp -= xp_para_nivel_mistico(m.nivel)
		m.nivel += 1
		subiu += 1
	if m.nivel >= limite:
		m.xp = mini(m.xp, xp_para_nivel_mistico(m.nivel) - 1)
	if subiu > 0:
		m.recalcular()
	return subiu


## Nível em que a XP para e começam as Marcas de Batalha (40).
static func nivel_veterano() -> int:
	return int(Dados.progressao.mistico.get("veterano", {}).get("nivel_inicio", 40))


## Marcas de Batalha para subir do nível atual (0 abaixo do 40).
static func marcas_para_subir(m: Mistico) -> int:
	var v: Dictionary = Dados.progressao.mistico.get("veterano", {})
	if m.nivel < nivel_veterano():
		return 0
	return int(v.get("marcas_base", 5)) + (m.nivel - nivel_veterano()) * int(v.get("marcas_por_nivel", 2))


## Vitória com a criatura no time: ganha 1 Marca se estiver entre o 40 e o nível máximo dela. Acumulam sem limite. Retorna se ganhou.
## `pontos`: quanto a vitória vale (quanto_vale).
static func ganhar_marca(m: Mistico, pontos := 1) -> bool:
	if pontos <= 0 or m.nivel < nivel_veterano() or m.nivel >= nivel_max_de(m.especie_id):
		return false
	m.marcas_batalha += pontos
	return true


## Pontos de uma vitória: torre, raid e mítica valem mais que a grama (progressao.json → veterano.vale).
static func quanto_vale(tipo: String) -> int:
	return int((Dados.progressao.mistico.veterano.vale as Dictionary).get(tipo, 1))


## Selvagem fraco demais (menos da metade do nível dela) não ensina nada a uma veterana.
static func selvagem_conta(m: Mistico, nivel_dele: int) -> bool:
	return nivel_dele >= ceili(m.nivel * float(Dados.progressao.mistico.veterano.selvagem_min))


## Nível com que uma criatura entra na bolsa: o dela, até o teto da origem (progressao.json → chegada).
static func nivel_chegada(especie_id: String, origem: String, nivel: int) -> int:
	Dados.garantir()
	var c: Dictionary = Dados.progressao.chegada
	var teto := int(c.get(origem, 30))
	if origem != "final" and String(Dados.especies[especie_id].raridade) in Dados.LENDARIAS:
		teto = mini(teto, int(c.lendaria))
	return mini(nivel, maxi(teto, Campanha.nivel_minimo_da_forma(especie_id)))


## Baixa a criatura para o nível de chegada, com golpes que ela já sabe nele. Devolve se baixou.
static func chegar(m: Mistico, origem: String, rng: RandomNumberGenerator) -> bool:
	var nv := nivel_chegada(m.especie_id, origem, m.nivel)
	if nv >= m.nivel:
		return false
	m.nivel = nv
	m.xp = 0
	m.golpes_vistos_nivel = nv  # o que ela reaprender na subida é novo: equipar é grátis
	m.golpes = (Dados.especies[m.especie_id].golpes as Array).duplicate()
	m.sortear_golpes(rng)
	m.recalcular(false)
	m.hp = m.hp_max
	return true


## O PM que a selvagem vai ter na bolsa: sem a vida e o ataque a mais que ela só tem na luta, e já no nível de chegada
## (pedido do dono em 30/12). `fica` = não dá para capturar: PM normal no nível dela.
static func pm_na_bolsa(m: Mistico, origem := "selvagem", fica := false) -> int:
	var nv := m.nivel if fica else nivel_chegada(m.especie_id, origem, m.nivel)
	return Mistico.criar(m.especie_id, nv, RandomNumberGenerator.new(), m.iv).pm()


## Deixou algum rastro de luta? Grama e torre contam batalha; duelo e raid só deixam golpe, XP ou ponto de batalha.
static func ja_lutou(m: Mistico) -> bool:
	var e: Dictionary = m.estatisticas
	return int(e.get("batalhas", 0)) > 0 or not (e.get("golpes", {}) as Dictionary).is_empty() or int(e.get("maior_dano", 0)) > 0 \
		or m.xp > 0 or m.marcas_batalha > 0 or (m.nivel > nivel_veterano() and m.nivel > m.golpes_vistos_nivel)


## De onde ela veio, pelo lugar anotado na captura ("" = a escolhida no começo, que não baixa).
static func origem_de(m: Mistico) -> String:
	var local := String(m.capturado_em.get("local", ""))
	if m.especie_id == String(Final.dados().supremo):
		return "final"
	match local:
		"Escolha inicial":
			return ""
		"Ovo", "Creche":
			return "ovo"
		"Expedição":
			return "expedicao"
		"Fenda de raid":
			return "raid"
	if Dados.especies[m.especie_id].get("so_saga", false):
		return "saga"
	return "torre" if local.begins_with("Torre ") else "selvagem"


## Uma vez por save (o dono pediu em 25/12): quem chegou alto antes da regra e nunca lutou desce para o nível de chegada.
## O Pó gasto nela volta, pelo preço que valia. Fica como está: quem lutou, a inicial e, no nível máximo, quem está no time
## ou é companheira (ali duelo e raid não deixam rastro). Devolve {"baixou": n, "po": n, "nomes": [...]}.
static func baixar_sem_luta(j: Jogador) -> Dictionary:
	var r := {"baixou": 0, "po": 0, "nomes": []}
	if bool(j.diario.get("sem_luta_baixadas", false)):
		return r
	j.diario["sem_luta_baixadas"] = true
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var c: Dictionary = Dados.progressao.mistico.fortalecer
	for m: Mistico in j.estabulo:
		var origem := origem_de(m)
		if origem == "" or ja_lutou(m):
			continue
		if m.nivel >= nivel_max_de(m.especie_id) and (m.uid in j.time_ids or m.uid == j.companheiro_uid):
			continue
		var era := m.nivel
		var veio_no := mini(m.golpes_vistos_nivel, era)
		var ensinados: Array = m.golpes.filter(func(g): return g in m.golpes_ensinados)
		if not chegar(m, origem, rng):
			continue
		for i in mini(ensinados.size(), m.golpes.size()):  # golpe de Pergaminho equipado continua equipado
			if not ensinados[i] in m.golpes:
				m.golpes[m.golpes.size() - 1 - i] = ensinados[i]
		for nv in range(maxi(veio_no, m.nivel), mini(era, nivel_veterano())):
			r.po += roundi(float(c.po_por_nivel) * pow(float(c.po_crescimento), nv - 1))
		r.baixou += 1
		r.nomes.append("%s %d → %d" % [m.nome_exibido(), era, m.nivel])
	for par in Ginasios.minhas(j):
		var dela := j.buscar(String(par[1].uid))
		if dela != null:
			par[1].nivel = dela.nivel
	j.inventario.adicionar("po_arcano", int(r.po))
	return r


## Pó Arcano para sair deste nível: sobe devagar até o 20 e aperta do 20 ao 40.
static func po_do_nivel(nivel: int) -> int:
	var c: Dictionary = Dados.progressao.mistico.fortalecer
	var ini := int(c.caro_desde)
	return roundi(float(c.po_por_nivel) * pow(float(c.po_crescimento), mini(nivel, ini) - 1) * pow(float(c.crescimento_caro), maxi(0, nivel - ini)))


## Custo para fortalecer (subir 1 nível). Pedido do dono: até o 40, só Pó Arcano; do 40 em diante, só Marcas de
## Batalha (vitórias com ela no time) e mais nada. Os fragmentos ficam só para evoluir (a chave "fragmentos" continua, sempre 0).
static func custo_fortalecer(m: Mistico) -> Dictionary:
	return {
		"po_arcano": 0 if m.nivel >= nivel_veterano() else po_do_nivel(m.nivel),
		"fragmentos": 0,
		"marcas": marcas_para_subir(m),
	}


## Fragmentos da espécie ficam no inventário com a chave "frag_<especie_base>".
static func chave_fragmento(especie_id: String) -> String:
	return "frag_" + especie_base(especie_id)


## A espécie que inicia a linha evolutiva (fragmentos são compartilhados pela linha).
static func especie_base(especie_id: String) -> String:
	return String(Dados.linha_de(especie_id)[0])  # tabela pronta: rápido mesmo com milhares de criaturas


static func fortalecer(m: Mistico, inv: Inventario, limite := 99) -> bool:
	if m.nivel >= mini(nivel_max_de(m.especie_id), limite):
		return false
	var c := custo_fortalecer(m)
	var fk := chave_fragmento(m.especie_id)
	if inv.quantidade("po_arcano") < c.po_arcano or inv.quantidade(fk) < c.fragmentos or m.marcas_batalha < c.marcas:
		return false
	m.marcas_batalha -= c.marcas
	inv.remover("po_arcano", c.po_arcano)
	inv.remover(fk, c.fragmentos)
	m.nivel += 1
	m.recalcular()
	return true


## Verifica a evolução. Retorna {"pode": bool, "faltando": [..], "para": id}.
static func checar_evolucao(m: Mistico, inv: Inventario) -> Dictionary:
	var ev = Dados.especies[m.especie_id].get("evolucao")
	if not ev is Dictionary:
		return {"pode": false, "faltando": ["esta espécie não evolui"], "para": ""}
	var falta: Array = []
	if m.nivel < int(ev.get("nivel", 0)):
		falta.append("nível %d" % ev.nivel)
	var frag := fragmentos_faltando(m, inv)
	if frag > 0:
		falta.append("%d fragmento%s" % [frag, "" if frag == 1 else "s"])
	# pedido do dono: evoluir pede o nível E todos os fragmentos, sempre (a pedra de elemento não é exigida).
	# O Doce Universal não vale pela evolução: ele é trocado por fragmentos antes, em trocar_doces().
	return {"pode": falta.is_empty(), "faltando": falta, "para": ev.para}


## Quantos fragmentos faltam para a próxima evolução (0 = já tem ou não evolui mais).
static func fragmentos_faltando(m: Mistico, inv: Inventario) -> int:
	var ev = Dados.especies[m.especie_id].get("evolucao")
	if not ev is Dictionary:
		return 0
	return maxi(0, int(ev.get("fragmentos", 0)) - inv.quantidade(chave_fragmento(m.especie_id)))


static func fragmentos_por_doce() -> int:
	return maxi(1, int(Dados.progressao.get("doce_universal_fragmentos", 5)))


## Troca Doces Universais por fragmentos da espécie. Devolve quantos fragmentos ganhou.
static func trocar_doces(inv: Inventario, especie_id: String, doces: int) -> int:
	var n := mini(doces, inv.quantidade("doce_universal"))
	if n <= 0:
		return 0
	inv.remover("doce_universal", n)
	inv.adicionar(chave_fragmento(especie_id), n * fragmentos_por_doce())
	return n * fragmentos_por_doce()


static func evoluir(m: Mistico, inv: Inventario) -> bool:
	var c := checar_evolucao(m, inv)
	if not c.pode:
		return false
	var ev: Dictionary = Dados.especies[m.especie_id].evolucao
	if ev.has("fragmentos"):
		inv.remover(chave_fragmento(m.especie_id), int(ev.fragmentos))
	var e: Dictionary = Dados.especies[ev.para]
	var antiga: Dictionary = Dados.especies[m.especie_id]
	# mantém a "personalidade" do tamanho (maior ou menor que a média) na nova forma
	m.peso_kg = snappedf(m.peso_kg * float(e.get("peso_kg", 20)) / maxf(float(antiga.get("peso_kg", 20)), 0.01), 0.01)
	m.altura_m = snappedf(m.altura_m * float(e.get("altura_m", 1.0)) / maxf(float(antiga.get("altura_m", 1.0)), 0.01), 0.01)
	m.especie_id = ev.para
	m.nome = e.nome
	m.elementos = e.elementos.duplicate()
	m.raridade = e.raridade
	m.ajustar_sexo()  # sexo, cintilante e cor_giro passam para a nova forma
	# mantém os golpes que o jogador escolheu se a nova forma também os aceita
	var novos: Array = []
	for gid in m.golpes:
		if String(Dados.golpes.get(gid, {}).get("elemento", "")) in Dados.aceita.get(ev.para, e.elementos + ["neutro"]):
			novos.append(gid)
	for gid in e.golpes:
		if novos.size() < 2 and not gid in novos:
			novos.append(gid)
	m.golpes = novos
	m.recalcular()
	return true


static func classe_do_mago(nivel: int) -> Dictionary:
	Dados.garantir()
	var atual: Dictionary = {}
	for c in Dados.progressao.mago.classes:
		if nivel >= int(c.nivel_min):
			atual = c
	return atual
