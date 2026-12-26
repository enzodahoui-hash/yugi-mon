class_name RaidChance
extends RefCounted
## A tela da raid diz a chance antes de gastar o pergaminho (F5): compara quantas rodadas o grupo leva para derrubar
## o chefe com quantas ele leva para derrubar o grupo. Faixas medidas em raids simuladas (raids.json → chance).

static func _bate(m: Mistico, contra: Array, defesa: int) -> float:
	var melhor := 0.0
	for gid in m.golpes:
		var g: Dictionary = Dados.golpes[gid]
		if int(g.poder) > 0:
			melhor = maxf(melhor, float(g.poder) * Dados.multiplicador(String(g.elemento), contra) * (1.2 if g.elemento in m.elementos else 1.0) \
				/ (1.0 + 0.5 * float(g.get("recarga", 0))) * (0.6 if g.get("carga", false) else 1.0))
	return melhor * m.atk / maxf(1.0, defesa) * 0.55


## Chance de vencer jogando com cuidado, de 0 a 1.
static func chance(f: Dictionary, grupo: Array, ajuda: Array) -> float:
	if grupo.is_empty():
		return 0.0
	var c: Dictionary = Raids.dados().chance
	var s := 0
	for m in grupo:
		s += m.nivel
	var x: float = float(c.base) + float(c.nota) * log(maxf(0.01, nota(f, grupo, ajuda))) + float(c.tamanho) * log(grupo.size()) \
		+ float(c.ajuda) * mini(3, ajuda.size()) + float(c.nivel) * (float(s) / grupo.size() - 40.0) / 10.0
	if bool(f.get("mitica", false)):
		x += float(c.mitica)
	elif int(f.estrelas) == 5:
		x += float(c.duas_fases)
	return 1.0 / (1.0 + exp(-x))


## [texto, cor] para a tela.
static func faixa(p: float) -> Array:
	var l: Array = Raids.dados().chance.faixas
	if p < float(l[0]):
		return ["Quase impossível", Tema.RUIM]
	return ["Difícil", Tema.OURO] if p < float(l[1]) else ["Boa chance", Tema.BOM]


## O que mais ajudaria este grupo, em uma frase.
static func conselho(j: Jogador, f: Dictionary, grupo: Array, ajuda: Array) -> String:
	if grupo.size() < int(Raids.dados().time_jogador):
		return "Leve %d criaturas: faltam %d." % [int(Raids.dados().time_jogador), int(Raids.dados().time_jogador) - grupo.size()]
	var els: Array = Dados.especies[String(f.chefe)].elementos
	var fortes := grupo.filter(func(m): return m.elementos.any(func(e): return Dados.multiplicador(String(e), els) > 1.0)).size()
	if fortes < 3:
		var bons: Array = Dados.elementos.keys().filter(func(e): return Dados.multiplicador(String(e), els) > 1.0)
		if not bons.is_empty():
			return "Leve mais criaturas de %s: só %d do seu time bate%s forte nele." % [" ou ".join(bons.slice(0, 2).map(func(e): return Dados.nome_elemento(String(e)))), fortes, "" if fortes == 1 else "m"]
	if ajuda.size() < 3:
		return "Empreste criaturas a mais aprendizes: cada um que entra ajuda muito." if not j.aprendizes.is_empty() else "Com aprendizes a chance sobe bastante."
	return "Suba o nível do time ou espere uma fenda com menos estrelas."


## Quanto maior, mais fácil. `grupo`: o time do mago; `ajuda`: uma criatura por reforço.
static func nota(f: Dictionary, grupo: Array, ajuda: Array) -> float:
	var todos: Array = grupo + ajuda
	if todos.is_empty():
		return 0.0
	var s := 0
	for m in grupo:
		s += m.nivel
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var chefe := Raids.criar_chefe(f, s / maxi(1, grupo.size()), todos.size(), rng)
	var e := Raids.regra(f)
	var bate := 0.0
	var vida := 0.0
	var apanha := 0.0
	for m in todos:
		bate += _bate(m, chefe.elementos, chefe.def)
		vida += m.hp_max
		var pior := 1.0
		for el in chefe.elementos:
			pior = maxf(pior, Dados.multiplicador(String(el), m.elementos))
		apanha += 80.0 * pior * 1.2 * chefe.atk / maxf(1.0, m.def) * 0.55
	apanha = apanha / todos.size() * int(e.acoes)
	return (bate / maxf(1.0, chefe.hp_max)) * (vida / maxf(1.0, apanha)) * 10.0
