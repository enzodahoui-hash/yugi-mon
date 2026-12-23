class_name Talentos
extends RefCounted
## Árvore Arcana (Fase N, briefing 3): talentos do mago comprados com Essência Mística. Dados em data/talentos.json.
## Save: Jogador.talentos {id_no: true}, Jogador.recomecos_usados, Inventario.essencia_mistica.
## A camada c dos nós exige o marco c-1 do ramo; o marco c exige 4 nós da camada c do ramo e o nível do mago.

const ORDEM_RAMOS := ["domador", "elemental", "minerador", "colecionador", "arcano"]


static func cfg() -> Dictionary:
	return Dados.talentos


static func no(id: String) -> Dictionary:
	return cfg().nos.get(id, {})


static func tem(j: Jogador, id: String) -> bool:
	return bool(j.talentos.get(id, false))


static func aberta(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel_abre)


## Nós de um ramo, em ordem (camada, depois ordem; marcos depois dos nós da camada).
static func nos_do_ramo(ramo: String) -> Array:
	var l: Array = []
	for id in cfg().nos:
		if String(cfg().nos[id].ramo) == ramo:
			l.append(id)
	l.sort_custom(func(a, b):
		var na := no(a)
		var nb := no(b)
		if int(na.camada) != int(nb.camada):
			return int(na.camada) < int(nb.camada)
		if bool(na.get("marco", false)) != bool(nb.get("marco", false)):
			return not bool(na.get("marco", false))
		return int(na.ordem) < int(nb.ordem) if int(na.ordem) != int(nb.ordem) else String(a) < String(b))
	return l


static func nos_comprados_na_camada(j: Jogador, ramo: String, camada: int) -> int:
	var n := 0
	for id in nos_do_ramo(ramo):
		var d := no(id)
		if int(d.camada) == camada and not d.get("marco", false) and tem(j, id):
			n += 1
	return n


## Por que não dá para comprar ("" = pode).
static func motivo(j: Jogador, id: String) -> String:
	var d := no(id)
	if d.is_empty():
		return "Talento desconhecido."
	if tem(j, id):
		return "Já aprendido."
	if not aberta(j):
		return "A Árvore Arcana abre no nível %d do mago." % int(cfg().nivel_abre)
	if j.nivel < int(d.nivel):
		return "Exige mago nível %d." % int(d.nivel)
	var c := int(d.camada)
	if d.get("marco", false):
		if nos_comprados_na_camada(j, String(d.ramo), c) < 4:
			return "Exige 4 talentos da camada %d deste ramo (%d/4)." % [c, nos_comprados_na_camada(j, String(d.ramo), c)]
		if c > 1 and not tem(j, "%s_m%d" % [d.ramo, c - 1]):
			return "Exige o marco anterior."
	elif c > 1 and not tem(j, "%s_m%d" % [d.ramo, c - 1]):
		return "Exige o marco %s." % no("%s_m%d" % [d.ramo, c - 1]).nome
	if d.has("tipo") and c > 1 and not tem(j, "elemental_%s_%d" % [d.tipo, c - 1]):
		return "Exige o talento anterior deste tipo."
	if j.inventario.essencia_mistica < int(d.custo):
		return "Falta Essência Mística (%d/%d)." % [j.inventario.essencia_mistica, int(d.custo)]
	return ""


static func comprar(j: Jogador, id: String) -> String:
	var m := motivo(j, id)
	if m != "":
		return m
	j.inventario.essencia_mistica -= int(no(id).custo)
	j.talentos[id] = true
	return ""


static func essencia_gasta(j: Jogador) -> int:
	var t := 0
	for id in j.talentos:
		t += int(no(id).get("custo", 0))
	return t


static func custo_recomeco(j: Jogador) -> int:
	return 0 if j.recomecos_usados == 0 else int(cfg().custo_recomeco_aco)


## Pergaminho do Recomeço: devolve toda a essência gasta. O primeiro é grátis.
static func recomecar(j: Jogador) -> String:
	if j.talentos.is_empty():
		return "Nenhum talento para devolver."
	var c := custo_recomeco(j)
	if j.inventario.aco_negro < c:
		return "O Pergaminho do Recomeço custa %s Aço Negro." % Rotina.milhar(c)
	j.inventario.aco_negro -= c
	j.inventario.essencia_mistica += essencia_gasta(j)
	j.talentos.clear()
	j.recomecos_usados += 1
	return ""


## Soma de um efeito em todos os talentos comprados.
static func bonus(j: Jogador, chave: String) -> float:
	var t := 0.0
	for id in j.talentos:
		t += float(no(id).get("efeito", {}).get(chave, 0.0))
	return t


static func texto_efeito(id: String) -> String:
	var d := no(id)
	return String(d.get("descricao", d.get("nome", "")))


# ================================================================ Essência Mística

## Essência por uma captura (já com primeira, cintilante, estágio e talentos). Também dá a primeira do dia.
static func essencia_captura(j: Jogador, m: Mistico, primeira: bool) -> int:
	var e: Dictionary = cfg().essencia
	var rar := String(Dados.especies.get(m.especie_id, {}).get("raridade", "comum"))
	var v := float(e.captura.get(rar, e.captura.get("lendaria", 60) if rar == "suprema" else 3))
	if primeira:
		v *= float(e.primeira_mult)
	if m.cintilante:
		v *= float(e.cintilante_mult)
	var est := _estagio(m.especie_id)
	v *= 1.0 + float(e.estagio_bonus[clampi(est, 0, 2)])
	var hoje := Time.get_date_string_from_system()
	if String(j.diario.get("essencia_dia", "")) != hoje:
		j.diario["essencia_dia"] = hoje
		v += float(e.primeira_do_dia)
	return roundi(v * mult_essencia(j))


static func mult_essencia(j: Jogador) -> float:
	return 1.0 + bonus(j, "essencia_mistica") + Cozinha.bonus(j, "essencia")


static func _estagio(especie_id: String) -> int:
	var n := 0
	var atual := especie_id
	while n < 3:
		var achou := false
		for id in Dados.especies:
			var ev = Dados.especies[id].get("evolucao")
			if ev is Dictionary and String(ev.para) == atual:
				atual = id
				achou = true
				break
		if not achou:
			break
		n += 1
	return n


static func ganhar_essencia(j: Jogador, q: int) -> int:
	j.inventario.essencia_mistica += q
	return q


## Efeitos que a batalha usa (dano por tipo e marcos do Elemental e do Domador).
static func efeitos_batalha(j: Jogador) -> Dictionary:
	var r := {}
	for id in j.talentos:
		var ef: Dictionary = no(id).get("efeito", {})
		for k in ef:
			if String(k).begins_with("dano_") or k in ["afinidade", "pele_elemental", "mestre_elementos", "ultimo_folego"]:
				r[k] = float(r.get(k, 0.0)) + float(ef[k])
	return r
