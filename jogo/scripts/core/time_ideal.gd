class_name TimeIdeal
extends RefCounted
## Monta o melhor grupo do jogador contra as guardiãs de uma torre (30/12, pedido do dono): primeiro quem é forte E leva
## vantagem de tipo; se não houver, as mais fortes em luta igual; quem perde no tipo só entra se sobrar vaga ou se for
## muito mais forte que o resto. Só faz conta: a luta de verdade é a de core/batalha_ginasio.gd, com os mesmos números.

const PESO_DESVANTAGEM := 0.4  # quem perde no tipo para a maioria vale menos do que a conta diz: o dono não quer levar

var _b: BatalhaGinasio
var _bate: Array = []    # [criatura][guardiã] vida da guardiã que ela tira por segundo (1 = toda)
var _apanha: Array = []  # [criatura][guardiã] vida que ela perde por segundo
var _peso: Array = []    # [criatura] 1, ou menos para quem perde no tipo contra o conjunto


## `lista`: Mistico; `guardas`: como em Ginasios.guardas_da_luta, na ordem da luta. Devolve até `n`, na ordem de entrar.
static func montar(lista: Array, guardas: Array, n: int) -> Array:
	if lista.is_empty() or guardas.is_empty():
		return lista.slice(0, n)
	return TimeIdeal.new(BatalhaGinasio.new(lista, guardas, 7))._escolher(n)


## O mesmo contra o chefe de uma raid (`f`: a fenda).
static func para_raid(lista: Array, f: Dictionary, n: int) -> Array:
	if lista.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var chefe := Raids.criar_chefe(f, 40, n, rng)
	return TimeIdeal.new(LutaRaid.new(lista, chefe, Raids.info(f), 7))._escolher(n)


func _init(b: BatalhaGinasio) -> void:
	_b = b
	var c := _b._c
	var por_carga := 100.0 / float(c.energia_rapido)
	var golpes := 100.0 / float(c.ini_energia)
	var ciclo := (golpes + 1.0) * (float(c.ini_ritmo[0]) + float(c.ini_ritmo[1])) / 2.0 + float(c.ini_preparo_s[0])
	for l in _b.time:
		var bt: Array = []
		var ap: Array = []
		for g in _b.guardas:
			bt.append((por_carga * _b._media(l, g, l.rapido, float(c.poder_rapido)) + _b._media(l, g, l.carregado, _b._poder_carregado(l.carregado) * 3.0)) \
				/ (por_carga * float(c.rapido_s) + float(c.carregado_s)) / g.hp_max)
			ap.append((golpes * _b._media(g, l, g.rapido, float(c.ini_poder_rapido)) * (1.0 - 0.33 * float(c.esquiva_reduz)) \
				+ _b._media(g, l, g.carregado, _b._poder_carregado(g.carregado) * float(c.ini_mult_carregado)) * (1.0 - 0.5 * float(c.esquiva_reduz_forte))) / ciclo / l.hp_max)
		_bate.append(bt)
		_peso.append(PESO_DESVANTAGEM if situacao(l, _b.guardas) < 0 else 1.0)
		_apanha.append(ap)


## Quanto a criatura `i` rende daqui até o fim: vale mais a guardiã que está na arena, e menos as que ainda vêm.
func _valor(i: int, desde: int) -> float:
	var v := 0.0
	var peso := 1.0
	for g in range(desde, _b.guardas.size()):
		v += peso * float(_bate[i][g]) / float(_apanha[i][g])
		peso *= 0.5
	return v * float(_peso[i])


func _escolher(n: int) -> Array:
	var livres: Array = range(_b.time.size())
	var r: Array = []
	var g := 0
	var resta := 1.0  # vida da guardiã em campo
	while r.size() < n and not livres.is_empty():
		var i: int = livres[0]
		var melhor := -1.0
		for k in livres:
			var v := _valor(k, g)
			if v > melhor:
				melhor = v
				i = k
		livres.erase(i)
		r.append(_b.time[i].m)
		var vida := 1.0  # ela luta até cair; o que sobra da guardiã fica para a próxima
		while vida > 0.0:
			var tempo: float = minf(vida / _apanha[i][g], resta / _bate[i][g])
			vida -= tempo * float(_apanha[i][g])
			resta -= tempo * float(_bate[i][g])
			if resta > 0.0001:
				break
			resta = 1.0
			g += 1
			if g >= _b.guardas.size():  # já derrubou todas: as reservas valem contra o conjunto
				g = 0
				break
	return r


## 1 = leva vantagem de tipo, -1 = em desvantagem, 0 = luta igual. O golpe dela conta, não só o tipo.
static func frente(l: BatalhaGinasio.Lutador, g: BatalhaGinasio.Lutador) -> int:
	var da := 0.0
	for x in [l.rapido, l.carregado]:
		da = maxf(da, Dados.multiplicador(String(x.elemento), g.m.elementos))
	var leva := 0.0
	for e in g.m.elementos:
		leva = maxf(leva, Dados.multiplicador(String(e), l.m.elementos))
	return 1 if da > 1.0 and leva <= 1.0 else (-1 if leva > 1.0 and da <= 1.0 else 0)


## O mesmo contra todas juntas: em quantas ela leva a melhor menos em quantas perde.
static func situacao(l: BatalhaGinasio.Lutador, gs: Array) -> int:
	var s := 0
	for g in gs:
		s += frente(l, g)
	return signi(s)


static func situacoes(lista: Array, guardas: Array) -> Dictionary:
	var b := BatalhaGinasio.new(lista, guardas, 7)
	var r := {}
	for l in b.time:
		r[l.m.uid] = situacao(l, b.guardas)
	return r


## Os tipos que mais ajudam contra elas, do melhor para o pior: bater forte vale mais que aguentar.
static func tipos_bons(guardas: Array, quantos := 3) -> Array:
	var nota := {}
	for e in Dados.elementos:
		var v := 0.0
		var bate := 0
		for g in guardas:
			var da := Dados.multiplicador(String(e), g.m.elementos)
			bate += 1 if da > 1.0 else 0
			v += log(da) * 1.5
			for x in g.m.elementos:
				v -= log(Dados.multiplicador(String(x), [e])) / float(g.m.elementos.size())
		if bate > 0 and v > 0.0:
			nota[e] = v
	var r: Array = nota.keys()
	r.sort_custom(func(a, b): return nota[a] > nota[b])
	return r.slice(0, quantos)
