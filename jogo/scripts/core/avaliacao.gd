class_name Avaliacao
extends RefCounted
## Avaliação de IV: até onde a criatura chega (PM no nível máximo, na forma final) e quanto ela rende
## nas ligas com teto de PM. Usada na aba Evolução e na ficha da criatura.
##
## Duelo: o dano é ATQ ÷ DEF e a resistência é DEF × HP, então a força real é ATQ × DEF × HP.
## Com o PM preso num teto, a melhor é a de ATQ baixo e DEF e HP altos.

const COMBOS := 4096  # 16 × 16 × 16 IVs possíveis
static var _rank := {}  # "espécie|teto" -> força de todas as combinações, em ordem crescente


## Nível máximo da espécie (50, ou 55 nas linhas de super raras e lendárias).
static func nivel_max(id: String) -> int:
	return Progressao.nivel_max_de(id)


static func forma_final(id: String) -> String:
	return String(Dados.linha_de(id).back())


## PM de uma espécie com estes IVs num nível.
static func pm_em(id: String, iv: Dictionary, nivel: int) -> int:
	return maxi(10, roundi(_pm_base(id, iv) * pow(Mistico.fator(id, nivel), 2.0)))


static func _pm_base(id: String, iv: Dictionary) -> float:
	var div := float(Dados.progressao.mistico.get("poder", {}).get("divisor_pm", 60.0))
	return Mistico.atributo(id, "atk", int(iv.atk)) * sqrt(Mistico.atributo(id, "def", int(iv.def)) * Mistico.atributo(id, "hp", int(iv.hp))) / div


## O maior PM que ela pode ter na vida: forma final, nível máximo.
static func pm_maximo(m: Mistico) -> int:
	return pm_em(forma_final(m.especie_id), m.iv, nivel_max(m.especie_id))


## O maior PM possível da espécie (IV perfeito).
static func pm_perfeito(id: String) -> int:
	return pm_em(forma_final(id), {"hp": 15, "atk": 15, "def": 15}, nivel_max(id))


## PM logo depois de evoluir, no nível de agora.
static func pm_se_evoluir(m: Mistico) -> int:
	var ev = Dados.especies[m.especie_id].get("evolucao")
	return pm_em(String(ev.para), m.iv, m.nivel) if ev is Dictionary else m.pm()


## Força em duelo com teto de PM (0 = sem teto).
static func forca(id: String, iv: Dictionary, teto: int) -> float:
	return _forca(Mistico.atributo(id, "atk", int(iv.atk)), Mistico.atributo(id, "def", int(iv.def)), Mistico.atributo(id, "hp", int(iv.hp)), teto)


## O fator no nível máximo é o mesmo para todas (50 comum = 55 super rara).
static func _fator_topo() -> float:
	return 1.0 + (float(Dados.progressao.mistico.nivel_max) - 10.0) * 0.03


static func _forca(a: float, d: float, h: float, teto: int) -> float:
	var div := float(Dados.progressao.mistico.get("poder", {}).get("divisor_pm", 60.0))
	var f := _fator_topo()
	if teto > 0:
		f = minf(f, sqrt(teto * div / (a * sqrt(d * h))))
	return a * d * h * f * f * f


## Como estes IVs entram num duelo com teto (0 = sem limite), no nível máximo: {nivel, atk, def, hp, pm}.
## `nivel` é até onde ela sobe antes de bater no teto. É a conta que a tela do 0/15/15 mostra.
static func no_teto(id: String, iv: Dictionary, teto: int) -> Dictionary:
	var a := Mistico.atributo(id, "atk", int(iv.atk))
	var d := Mistico.atributo(id, "def", int(iv.def))
	var h := Mistico.atributo(id, "hp", int(iv.hp))
	var div := float(Dados.progressao.mistico.get("poder", {}).get("divisor_pm", 60.0))
	var f := _fator_topo()
	if teto > 0:
		f = minf(f, sqrt(teto * div / (a * sqrt(d * h))))
	return {"nivel": Mistico.nivel_do_fator(id, f), "atk": a * f, "def": d * f, "hp": h * f, "pm": roundi(a * sqrt(d * h) * f * f / div)}


static func _tabela(id: String, teto: int) -> PackedFloat32Array:
	var k := "%s|%d" % [id, teto]
	if _rank.has(k):
		return _rank[k]
	var at := {}
	for c in ["atk", "def", "hp"]:
		at[c] = range(16).map(func(i): return Mistico.atributo(id, c, i))
	var r := PackedFloat32Array()
	r.resize(COMBOS)
	var n := 0
	for a in 16:
		for d in 16:
			for h in 16:
				r[n] = _forca(at.atk[a], at.def[d], at.hp[h], teto)
				n += 1
	r.sort()
	_rank[k] = r
	return r


## Posição entre as 4.096 combinações de IV da espécie (1 = a melhor), na forma final.
static func posicao(m: Mistico, teto: int) -> int:
	var id := forma_final(m.especie_id)
	var t := _tabela(id, teto)
	return COMBOS - t.bsearch(forca(id, m.iv, teto) * 1.000001, false) + 1


## Nota de 0 a 100 no duelo: 100 = o melhor IV possível para aquele teto.
static func nota_duelo(m: Mistico, teto: int) -> int:
	var id := forma_final(m.especie_id)
	var t := _tabela(id, teto)
	return clampi(roundi((forca(id, m.iv, teto) - t[0]) / maxf(0.0001, t[-1] - t[0]) * 100.0), 0, 100)


## Valor usado para ordenar: teto < 0 = PM máximo; senão a força no duelo com aquele teto.
static func valor(m: Mistico, teto := -1) -> float:
	if teto < 0:
		return pm_maximo(m) + m.iv_porcento() * 0.001
	return forca(forma_final(m.especie_id), m.iv, teto)


## Da melhor para a pior. Empate: a de nível maior.
static func ordenar(lista: Array, teto := -1) -> Array:
	var pares := lista.map(func(m): return [valor(m, teto), m.nivel, m])
	pares.sort_custom(func(a, b): return a[0] > b[0] if not is_equal_approx(a[0], b[0]) else a[1] > b[1])
	return pares.map(func(p): return p[2])


## O estábulo separado por linha evolutiva: {espécie inicial: [criaturas]}.
static func linhas(j: Jogador) -> Dictionary:
	var r := {}
	for m in j.estabulo:
		var b := String(Dados.linha_de(m.especie_id)[0])
		if not r.has(b):
			r[b] = []
		r[b].append(m)
	return r


## Selo de raridade do IV, para chamar a atenção: {nome, cor, icone} ou {} se for comum.
static func selo(m: Mistico) -> Dictionary:
	var pct := m.iv_porcento()
	if pct == 100:
		return {"nome": "IV perfeito", "cor": "#ffd34d", "icone": "coroa_iv"}
	if m.iv.atk <= 1 and m.iv.def >= 14 and m.iv.hp >= 14:
		return {"nome": "Joia de duelo", "cor": "#78c8ff", "icone": "escudo_duelo"}
	if pct >= 90:
		return {"nome": "IV excelente", "cor": "#ffb347", "icone": "coroa_iv"}
	return {}


## Ao ganhar uma criatura: ela tem IV raro e é a melhor da linha? Texto para o símbolo na tela ("" = não).
static func aviso_nova(j: Jogador, m: Mistico) -> Array:
	var s := selo(m)
	if s.is_empty():
		return []
	return [s.icone, "%s!" % s.nome, "%s %d/%d/%d · chega a %s de PM" % [m.nome_exibido(), int(m.iv.atk), int(m.iv.def), int(m.iv.hp), Rotina.milhar(pm_maximo(m))], s.cor]


# ---------------------------------------------------------------- quem já pode evoluir

## Linhas com alguém pronto (tem o nível e todos os fragmentos): {espécie inicial: quantas criaturas}.
## Feita para estábulos enormes.
static func prontas(j: Jogador) -> Dictionary:
	var r := {}
	var por_especie := {}  # espécie -> [nível pedido, tem fragmentos?, base]
	for m in j.estabulo:
		var id: String = m.especie_id
		if not por_especie.has(id):
			var ev = Dados.especies[id].get("evolucao")
			por_especie[id] = [int(ev.get("nivel", 0)), j.inventario.quantidade(Progressao.chave_fragmento(id)) >= int(ev.get("fragmentos", 0)),
				Progressao.especie_base(id)] if ev is Dictionary else null
		var q = por_especie[id]
		if q == null or m.nivel < q[0] or not q[1]:
			continue
		r[q[2]] = int(r.get(q[2], 0)) + 1
	return r


## Quantas espécies já podem evoluir (o número no botão Criaturas).
static func total_prontas(j: Jogador) -> int:
	return prontas(j).size()
