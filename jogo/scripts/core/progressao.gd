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


## Dá XP a um Místico. Retorna quantos níveis subiu.
static func dar_xp(m: Mistico, quantidade: int) -> int:
	var maximo: int = mini(int(Dados.progressao.mistico.nivel_max), nivel_veterano())
	if m.nivel >= maximo:  # do 40 em diante o nível só sobe com Marcas de Batalha
		m.xp = 0
		return 0
	var subiu := 0
	m.xp += quantidade
	while m.nivel < maximo and m.xp >= xp_para_nivel_mistico(m.nivel):
		m.xp -= xp_para_nivel_mistico(m.nivel)
		m.nivel += 1
		subiu += 1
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
	return int(v.get("marcas_base", 3)) + (m.nivel - nivel_veterano()) * int(v.get("marcas_por_nivel", 1))


## Vitória com a criatura no time: ganha 1 Marca se estiver entre o 40 e o 50. Retorna se ganhou.
static func ganhar_marca(m: Mistico) -> bool:
	if m.nivel < nivel_veterano() or m.nivel >= int(Dados.progressao.mistico.nivel_max):
		return false
	m.marcas_batalha += 1
	return true


## Custo para fortalecer (subir 1 nível). Pedido do dono: só Pó Arcano; os fragmentos
## ficam só para evoluir (a chave "fragmentos" continua, sempre 0).
static func custo_fortalecer(m: Mistico) -> Dictionary:
	var c: Dictionary = Dados.progressao.mistico.fortalecer
	return {
		"po_arcano": roundi(c.po_por_nivel * pow(c.po_crescimento, m.nivel - 1)),
		"fragmentos": 0,
		"marcas": marcas_para_subir(m),
	}


## Fragmentos da espécie ficam no inventário com a chave "frag_<especie_base>".
static func chave_fragmento(especie_id: String) -> String:
	return "frag_" + especie_base(especie_id)


## A espécie que inicia a linha evolutiva (fragmentos são compartilhados pela linha).
static func especie_base(especie_id: String) -> String:
	for id in Dados.especies:
		var ev = Dados.especies[id].get("evolucao")
		if ev is Dictionary and ev.para == especie_id:
			return especie_base(id)
	return especie_id


static func fortalecer(m: Mistico, inv: Inventario) -> bool:
	if m.nivel >= int(Dados.progressao.mistico.nivel_max):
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
	var usa_doce := false
	if ev.has("fragmentos") and inv.quantidade(chave_fragmento(m.especie_id)) < int(ev.fragmentos):
		if inv.quantidade("doce_universal") > 0:
			usa_doce = true  # o Doce Universal faz as vezes dos fragmentos de qualquer espécie
		else:
			falta.append("%d fragmentos" % ev.fragmentos)
	# pedido do dono: evoluir pede só nível e fragmentos (a pedra de elemento não é mais exigida)
	return {"pode": falta.is_empty(), "faltando": falta, "para": ev.para, "usa_doce": usa_doce}


static func evoluir(m: Mistico, inv: Inventario) -> bool:
	var c := checar_evolucao(m, inv)
	if not c.pode:
		return false
	var ev: Dictionary = Dados.especies[m.especie_id].evolucao
	if c.get("usa_doce", false):
		inv.remover("doce_universal", 1)
	elif ev.has("fragmentos"):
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
