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
	var maximo: int = Dados.progressao.mistico.nivel_max
	var subiu := 0
	m.xp += quantidade
	while m.nivel < maximo and m.xp >= xp_para_nivel_mistico(m.nivel):
		m.xp -= xp_para_nivel_mistico(m.nivel)
		m.nivel += 1
		subiu += 1
	if subiu > 0:
		m.recalcular()
	return subiu


## Custo para fortalecer (subir 1 nível usando Pó Arcano + fragmentos da espécie).
static func custo_fortalecer(m: Mistico) -> Dictionary:
	var c: Dictionary = Dados.progressao.mistico.fortalecer
	return {
		"po_arcano": roundi(c.po_por_nivel * pow(c.po_crescimento, m.nivel - 1)),
		"fragmentos": int(c.fragmentos_por_nivel) + int(m.nivel / 10),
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
	if inv.quantidade("po_arcano") < c.po_arcano or inv.quantidade(fk) < c.fragmentos:
		return false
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
	if ev.has("fragmentos") and inv.quantidade(chave_fragmento(m.especie_id)) < int(ev.fragmentos):
		falta.append("%d fragmentos" % ev.fragmentos)
	if ev.has("pedra"):
		var pedra := "pedra_" + String(ev.pedra)
		if inv.quantidade(pedra) < 1 and inv.quantidade("pedra_universal") < 1:
			var nome_pedra: String = String(Dados.itens[pedra].nome) if Dados.itens.has(pedra) else "Pedra de %s" % Dados.nome_elemento(ev.pedra)
			falta.append("%s ou Pedra Universal" % nome_pedra)
	return {"pode": falta.is_empty(), "faltando": falta, "para": ev.para}


static func evoluir(m: Mistico, inv: Inventario) -> bool:
	var c := checar_evolucao(m, inv)
	if not c.pode:
		return false
	var ev: Dictionary = Dados.especies[m.especie_id].evolucao
	if ev.has("fragmentos"):
		inv.remover(chave_fragmento(m.especie_id), int(ev.fragmentos))
	if ev.has("pedra"):
		if not inv.remover("pedra_" + String(ev.pedra)):
			inv.remover("pedra_universal")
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
