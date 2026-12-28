class_name MagoChoque
extends RefCounted
## Como um mago do jogo joga o Choque: pesos por situação, as manias dele (data/choque.json) e um pouco de leitura do que
## você repete. Ele nunca olha a sua escolha da rodada: só o que está na mesa e o histórico.

var d: DueloChoque
var q := 1
var info: Dictionary
var rng := RandomNumberGenerator.new()


func _init(duelo: DueloChoque, lado: int, ficha: Dictionary, semente := -1) -> void:
	d = duelo
	q = lado
	info = ficha
	_eu().forca = float(info.get("dano", 1.0)) + float(DueloChoque.dados().dano_estilo.get(info.get("estilo", ""), 0.0))
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()


func _eu() -> DueloChoque.Lado:
	return d.lados[q]


func _ele() -> DueloChoque.Lado:
	return d.lados[1 - q]


func pesos() -> Dictionary:
	var eu := _eu()
	var ele := _ele()
	var cheia := int(d.c.carga_max)
	var p := {"atacar": 1.0, "contra": 0.8, "carregar": 0.9, "supremo": 2.2, "trocar": 0.05}
	if ele.carga >= cheia:  # só o contra-ataque segura o supremo
		p.contra *= 2.2
	elif ele.carga == cheia - 1:  # ele quer carregar a segunda
		p.atacar *= 1.5
	if eu.carga >= cheia:
		p.atacar *= 0.6
	if d.rende(q) > 1.0:
		p.atacar *= 1.3
	if d.rende(1 - q) > 1.0 and d.rende(q) <= 1.0 and eu.eu().hp > eu.eu().hp_max * 0.4:
		p.trocar = 0.45
	for m in info.get("manias", []):
		if _vale(String(m.quando)):
			p[m.faz] = float(p[m.faz]) * (1.0 + (float(m.peso) - 1.0) * float(info.get("mania", 1.0)))
	return p


func _vale(quando: String) -> bool:
	var eu := _eu()
	match quando:
		"abertura":
			return d.rodada == 1
		"apanhou":
			return eu.sofreu > 0.0 and eu.causou <= 0.0
		"bateu":
			return eu.causou > 0.0 and eu.sofreu <= 0.0
		"vantagem":
			return d.rende(q) > d.rende(1 - q)
		"desvantagem":
			return d.rende(q) < d.rende(1 - q)
		"voce_carga":
			return _ele().carga == int(d.c.carga_max) - 1
		"meia_carga":
			return eu.carga == int(d.c.carga_max) - 1
		"pouca_vida":
			return eu.eu().hp < eu.eu().hp_max * 0.35
	return false


## A escolha que o outro mais repetiu nas últimas quatro rodadas, se repetiu mesmo (3 em 4).
func _vicio() -> String:
	var h: Array = _ele().historico.slice(-4)
	for a in DueloChoque.GANHA:
		if h.count(a) >= 3:
			return a
	return ""


func jogar() -> void:
	var pode := d.acoes(q)
	var p := pesos()
	var acao := ""
	var vicio := _vicio()
	if vicio != "" and rng.randf() < float(info.get("le_voce", 0.0)):
		for a in DueloChoque.GANHA:
			if DueloChoque.GANHA[a] == vicio and a in pode:
				acao = a
	if acao == "":
		var soma := 0.0
		for a in pode:
			soma += float(p[a])
		var x := rng.randf() * soma
		for a in pode:
			x -= float(p[a])
			acao = a
			if x <= 0.0:
				break
	d.jogar(q, acao, melhor_reserva() if acao == "trocar" else -1, carta())


func melhor_reserva() -> int:
	var melhor := -1
	var nota := -99.0
	var fica := _eu().atual
	for i in d.reservas(q):
		_eu().atual = i
		var n := d.rende(q) - d.rende(1 - q) + _eu().eu().hp / _eu().eu().hp_max
		if n > nota:
			nota = n
			melhor = i
	_eu().atual = fica
	return melhor


## Usa a carta mais cara que faz sentido agora, três vezes em quatro.
func carta() -> int:
	if rng.randf() > 0.75:
		return -1
	var melhor := -1
	var custo := 0
	var frac := _eu().eu().hp / _eu().eu().hp_max
	for i in _eu().mao.size():
		if not d.pode_carta(q, i):
			continue
		var x: Dictionary = Dados.cartas[_eu().mao[i]]
		var ef := String(x.efeito)
		if ef in ["cura", "oleo", "mare"] and frac > 0.6 or ef == "supremo" and _eu().carga > 0 or ef == "reforco" and d.reservas(q).is_empty():
			continue
		if int(x.custo) > custo:
			custo = int(x.custo)
			melhor = i
	return melhor


func forca() -> float:
	var f: Array = info.get("forca", [0.4, 0.7])
	return rng.randf_range(float(f[0]), float(f[1]))


## 0 a 1: quanto ele acha que está ganhando.
func confianca() -> float:
	var x := 0.5 + (d.vida_total(q) - d.vida_total(1 - q)) * 0.9
	x += 0.05 * (_eu().carga - _ele().carga) + 0.06 * signf(d.rende(q) - d.rende(1 - q))
	return clampf(x, 0.0, 1.0)


func quer_dobro() -> bool:
	if not d.pode_pedir(q):
		return false
	return rng.randf() < (0.3 if confianca() > 0.66 else float(info.get("blefe", 0.0)))


func aceita_dobro() -> bool:
	return confianca() + rng.randf_range(-0.1, 0.1) > 0.36
