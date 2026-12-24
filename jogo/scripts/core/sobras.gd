class_name Sobras
## Fragmentos que sobram (pedido do dono em 24/12: "algo que geralmente acumula na bolsa"): os que nenhuma evolução do
## jogador vai pedir. São a segunda moeda da Banca de Frutas. Nada novo no save: é só uma conta sobre os "frag_*".

## Fragmentos por fruta. Uma vitória dá 1 fragmento e uma captura dá 3 a mais.
const PRECOS := {"jabuticaba_runica": 6, "caja_gemeo": 9, "pitanga_dourada": 24, "doce_animo": 5}


## Quanto fica guardado de cada família: a linha inteira até ter a forma final; depois, só o que pedem as criaturas
## do time, favoritas, cintilantes ou de IV 90% para cima que ainda evoluem. Lendária nunca entra na troca.
static func reservas(j: Jogador) -> Dictionary:
	var tem_final := {}
	var querem := {}
	for m in j.estabulo:
		var base := Progressao.especie_base(m.especie_id)
		if not Dados.especies[m.especie_id].get("evolucao") is Dictionary:
			tem_final[base] = true
		elif m.favorito or m.cintilante or m.iv_porcento() >= 90 or m.uid in j.time_ids or m.uid == j.companheiro_uid:
			querem[base] = int(querem.get(base, 0)) + custo_ate_o_fim(m.especie_id)
	var r := {}
	for k in j.inventario.itens:
		var id := String(k)
		if not id.begins_with("frag_"):
			continue
		var base := id.trim_prefix("frag_")
		if not Dados.especies.has(base) or String(Dados.especies[base].raridade) in Dados.LENDARIAS or Dados.especies[base].get("so_saga", false):
			r[id] = -1  # nunca troca
		else:
			r[id] = maxi(int(querem.get(base, 0)), 0 if tem_final.has(base) else custo_ate_o_fim(base))
	return r


static func custo_ate_o_fim(especie_id: String) -> int:
	var n := 0
	var ev = Dados.especies[especie_id].get("evolucao")
	while ev is Dictionary:
		n += int(ev.get("fragmentos", 0))
		ev = Dados.especies[String(ev.para)].get("evolucao")
	return n


## {"frag_x": quantos sobram}, só as famílias com sobra.
static func por_familia(j: Jogador) -> Dictionary:
	var g := reservas(j)
	var r := {}
	for id in g:
		var n: int = j.inventario.quantidade(id) - int(g[id])
		if int(g[id]) >= 0 and n > 0:
			r[id] = n
	return r


static func total(j: Jogador) -> int:
	var n := 0
	for v in por_familia(j).values():
		n += int(v)
	return n


## Tira n sobras, sempre da família que mais tem. false = não tinha tudo (e não tira nada).
static func gastar(j: Jogador, n: int) -> bool:
	var s := por_familia(j)
	var ids: Array = s.keys()
	ids.sort_custom(func(a, b): return int(s[a]) > int(s[b]) if s[a] != s[b] else String(a) < String(b))
	var falta := n
	for id in ids:
		falta -= int(s[id])
	if falta > 0:
		return false
	falta = n
	for id in ids:
		var q := mini(falta, int(s[id]))
		j.inventario.remover(id, q)
		falta -= q
		if falta <= 0:
			break
	return true
