class_name RaidChance
extends RefCounted
## A tela da raid diz a chance antes de gastar o pergaminho (F5): compara quanto dano o grupo dá até cair
## com a vida do chefe. Faixas medidas em raids simuladas (raids.json → chance).

## Chance de vencer jogando com cuidado, de 0 a 1.
static func chance(f: Dictionary, grupo: Array, ajuda: Array) -> float:
	if grupo.is_empty():
		return 0.0
	var c: Dictionary = Raids.dados().chance
	return 1.0 / (1.0 + exp(-((float(Raids.dados().lendaria.chance_base) if bool(f.get("lendaria", false)) else float(c.base)) + float(c.nota) * log(maxf(0.01, nota(f, grupo, ajuda))))))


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


## Quanto do chefe este grupo derruba antes de cair, desviando de 1 em cada 3 golpes comuns e da metade dos especiais
## (1 = a conta fecha justa). `grupo`: o time do mago; `ajuda`: uma criatura por reforço.
static func nota(f: Dictionary, grupo: Array, ajuda: Array) -> float:
	if grupo.is_empty():
		return 0.0
	var s := 0
	for m in grupo:
		s += m.nivel
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var chefe := Raids.criar_chefe(f, s / grupo.size(), grupo.size() + ajuda.size(), rng)
	var b := LutaRaid.new(grupo, chefe, Raids.info(f), 7, ajuda.map(func(m): return [m, {}, []]))
	return b.previsto()
