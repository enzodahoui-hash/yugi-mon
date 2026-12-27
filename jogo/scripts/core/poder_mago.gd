class_name PoderMago
extends RefCounted
## Poder do Mago (E9, aprovado em 27/12): um número só que soma tudo o que é do mago, e o que sobe mais fácil agora.
## É só para comparar e se orientar: nenhuma luta lê este número. Pesos em data/armaduras.json → poder.


## [[nome, pontos, ação que abre a tela]], do maior para o menor.
static func partes(j: Jogador) -> Array:
	var c: Dictionary = Armadura.cfg().poder
	var rel := 0.0
	for r in j.reliquias:
		if not Reliquias.onde(j, String(r.uid)).is_empty():
			rel += float(c.reliquia[r.raridade]) * (1.0 + 0.1 * (int(r.nivel) - 1))
	var med := 0
	var m := Conquistas.medalhas(j)
	for k in m:
		med += int(m[k]) * int(c.medalha[k])
	var arm := 0
	for p in Armadura.no_corpo(j):
		arm += Armadura.poder(p)
	var l := [["Nível", j.nivel * int(c.nivel), ""], ["Atributos", Atributos.gastos(j) * int(c.atributo), "ficha"], ["Espíritos", Espiritos.poder(j), "espiritos"],
		["Relíquias", roundi(rel), "espiritos"], ["Armadura", arm, "armadura"], ["Árvore Arcana", j.talentos.size() * int(c.talento), "arvore"], ["Medalhas", med, "conquistas"]]
	l.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	return l


static func total(j: Jogador) -> int:
	var t := 0
	for p in partes(j):
		t += int(p[1])
	return t


## O que dá para subir agora, sem ir buscar nada: [{texto, acao, icone}], no máximo `n`.
static func facil(j: Jogador, n := 3) -> Array:
	var r: Array = []
	if j.pontos_livres > 0:
		r.append({"texto": "Gastar %d ponto%s de atributo" % [j.pontos_livres, "" if j.pontos_livres == 1 else "s"], "acao": "ficha", "icone": "ficha_mago"})
	for s in Armadura.ORDEM:
		var p := Armadura.melhor_solta(j, s) if Armadura.liberada(j) else {}
		if not p.is_empty():
			r.append({"texto": "Vestir %s" % Armadura.nome(p), "acao": "armadura", "icone": Armadura.icone(p.peca, p.conj)})
			break
	if j.espiritos_equipados.size() < mini(Espiritos.espacos(j), j.espiritos.size()):
		r.append({"texto": "Equipar mais um espírito", "acao": "espiritos", "icone": "po_espiritual"})
	if Talentos.aberta(j):
		for id in Talentos.cfg().nos:
			if Talentos.motivo(j, id) == "":
				r.append({"texto": "Aprender um talento na Árvore Arcana", "acao": "arvore", "icone": "essencia_mistica"})
				break
	var barata := {}
	for p in Armadura.no_corpo(j):
		if Armadura.motivo_reforco(j, p) == "" and (barata.is_empty() or int(Armadura.custo_reforco(j, p).aco) < int(Armadura.custo_reforco(j, barata).aco)):
			barata = p
	if not barata.is_empty():
		r.append({"texto": "Reforçar %s" % Armadura.nome(barata), "acao": "armadura", "icone": Armadura.icone(barata.peca, barata.conj)})
	for id in j.espiritos_equipados:
		var c := Espiritos.custo_estrela(j, id)
		if not c.is_empty() and j.inventario.essencia_arcana >= int(c.essencia) and j.inventario.quantidade("po_espiritual") >= int(c.po):
			r.append({"texto": "Fortalecer %s" % String(Espiritos.dados(id).nome), "acao": "espiritos", "icone": "po_espiritual"})
			break
	return r.slice(0, n)
