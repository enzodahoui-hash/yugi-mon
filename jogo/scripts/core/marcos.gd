class_name Marcos
extends RefCounted
## O que cada nível de mago abre. Uma lista só, montada a partir dos dados de cada sistema, usada na
## festa de subir de nível e no "próximo marco" da Rotina. Não guarda regra nenhuma: só conta.


## Tudo o que abre exatamente no nível `n`: [{icone, texto}], do mais importante para o menos.
static func do_nivel(j: Jogador, n: int) -> Array:
	var r: Array = []
	var niveis: Array = Dados.reinos.get("viagem", {}).get("niveis", [])
	var ordem: Array = Campanha.ordem_reinos(j.elemento_inicial) if Dados.reinos.nemesis.has(j.elemento_inicial) else Dados.reinos.reinos.keys()
	for i in mini(niveis.size(), ordem.size()):
		if i > 0 and int(niveis[i]) == n:
			r.append({"icone": "", "texto": "%s abriu no Portão dos Reinos" % String(Dados.reinos.reinos[ordem[i]].nome)})
	for c in Dados.progressao.mago.classes:
		if int(c.nivel_min) == n and n > 1:
			r.append({"icone": "pergaminho", "texto": "Você agora é %s: deck de até %d cartas" % [c.nome, int(c.deck_max)]})
	if n == int(Talentos.cfg().nivel_abre):
		r.append({"icone": "essencia_arcana", "texto": "Árvore Arcana: talentos do mago"})
	for p in Passos.lista():  # os sistemas que abrem um por vez
		if int(p.nivel) == n and not String(p.id) in ["arvore", "espiritos"]:
			r.append({"icone": String(p.icone), "texto": "%s: %s" % [p.nome, String(p.tarefa).to_lower() if String(p.id) != "guilda" else "Procurados e serviços em Ozne"]})
	var esp: Array = Espiritos.cfg().espacos_por_nivel
	if n in esp.map(func(x): return int(x)):
		var k := esp.map(func(x): return int(x)).find(n)
		r.append({"icone": "po_espiritual", "texto": "Seu primeiro Espírito" if k == 0 else "%dº espaço de Espírito" % (k + 1)})
	if n == int(BausEspirito.cfg().get("nivel_min", 20)):
		r.append({"icone": "bau_espiritual", "texto": "Baús Espirituais e o Baú do Dia"})
	if n == int(Rastreio.cfg().nivel):
		r.append({"icone": "flor_visao", "texto": "Mapa de Rastreio: onde cada criatura aparece"})
	if n == int(Raids.dados().get("nivel_min", 30)):
		r.append({"icone": "", "texto": "Raids: fendas com criaturas gigantes"})
	if n in (Aprendizes.dados().niveis_vaga as Array).map(func(x): return int(x)):
		r.append({"icone": "", "texto": "Mais uma vaga de aprendiz"})
	if n == int(Dados.progressao.encontros.lendaria_nivel_min_jogador):
		r.append({"icone": "", "texto": "Lendárias começam a aparecer na natureza"})
	if n == int(Raids.dados().lendaria.nivel):
		r.append({"icone": "", "texto": "Raids Lendárias: uma lendária por reino, toda semana"})
	if n == int(Raids.dados().mitica.nivel):
		r.append({"icone": "", "texto": "Fenda Mítica: um mítico por semana nas torres"})
	if n == int(Final.dados().nivel_min):
		r.append({"icone": "", "texto": "A Torre de Ozne se abriu"})
	for c in Casa.dados().niveis:
		if int(c.nivel_mago) == n and int(c.nivel) > 1:
			r.append({"icone": "", "texto": "Casa: já dá para comprar a %s" % String(c.nome)})
	for i in (Dados.progressao.encontros.nivel_min_estagio as Array).size():
		if i > 0 and int(Dados.progressao.encontros.nivel_min_estagio[i]) == n:
			r.append({"icone": "", "texto": "Criaturas na %dª forma aparecem na grama alta" % (i + 1)})
	return r


## Junta os marcos de vários níveis subidos de uma vez (de < n <= ate).
static func entre(j: Jogador, de: int, ate: int) -> Array:
	var r: Array = []
	for n in range(de + 1, ate + 1):
		r.append_array(do_nivel(j, n))
	return r


## O próximo nível que abre alguma coisa: {nivel, itens} (vazio se não há mais nada).
static func proximo(j: Jogador) -> Dictionary:
	for n in range(j.nivel + 1, int(Dados.progressao.mago.nivel_max) + 1):
		var l := do_nivel(j, n)
		if not l.is_empty():
			return {"nivel": n, "itens": l}
	return {}
