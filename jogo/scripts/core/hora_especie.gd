class_name HoraEspecie
extends RefCounted
## Hora da Espécie (V1): toda quarta das 18h às 21h, no 2º sábado do mês (o dia todo, com uma espécie rara) e na hora
## em que o jogador usar o convite da semana, uma espécie já aprovada domina a grama alta de todos os reinos, com mais
## cintilantes e fragmentos em dobro. Números em data/semana.json > hora_especie.
## Save: jogador.mundo.hora_especie = {semana: a do último convite, ate: fim da hora do convite}.

static var _listas := {}
static var _ate := 0  # fim da hora do convite do save aberto


static func cfg() -> Dictionary:
	return Eventos.cfg().hora_especie


static func carregar(j: Jogador) -> void:
	_ate = int(j.mundo.get("hora_especie", {}).get("ate", 0))


## Formas iniciais que podem dominar a hora, em ordem fixa por conta da data.
static func _lista(raridades: Array) -> Array:
	if _listas.has(raridades):
		return _listas[raridades]
	var l: Array = Dados.especies.keys().filter(func(id):
		var e: Dictionary = Dados.especies[id]
		return e.has("evolucao") and String(e.raridade) in raridades and e.get("na_natureza", true) != false and not e.has("festa") \
			and String(e.get("classe", "")) != "lutador" and Progressao.especie_base(id) == id)
	l.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misticos:hora_especie")
	for i in range(l.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = l[i]
		l[i] = l[k]
		l[k] = x
	_listas[raridades] = l
	return l


## A espécie da semana de `t` (a da quarta-feira e a do convite).
static func da_semana(t: int) -> String:
	var l := _lista(cfg().raridades)
	return String(l[Eventos.semana(t) % l.size()])


static func do_sabado(t: int) -> String:
	var l := _lista(cfg().raridades_sabado)
	var d := Festas.data(t)
	return String(l[(int(d.year) * 12 + int(d.month)) % l.size()])


static func _eh_sabado_especial(t: int) -> bool:
	var dia := int(Festas.data(t).day)
	return Eventos.dia_da_semana(t) == 5 and dia > (int(cfg().sabado) - 1) * 7 and dia <= int(cfg().sabado) * 7


## Meia-noite do dia de `t`.
static func _zero_hora(t: int) -> int:
	return t - (Eventos._local(t) - Eventos.dia(t) * 86400)


## A hora valendo em `t`: {especie, fim, convite} ou {}.
static func agora(t := -1) -> Dictionary:
	if Eventos.desligado:
		return {}
	if t < 0:
		t = Eventos.agora()
	var z := _zero_hora(t)
	if _eh_sabado_especial(t):
		return {"especie": do_sabado(t), "fim": z + 86400, "convite": false}
	var de := z + int(cfg().de) * 3600
	var ate := z + int(cfg().ate) * 3600
	if Eventos.dia_da_semana(t) == int(cfg().dia_semana) and t >= de and t < ate:
		return {"especie": da_semana(t), "fim": ate, "convite": false}
	if t < _ate and t >= _ate - int(cfg().convite_s):
		return {"especie": da_semana(_ate - int(cfg().convite_s)), "fim": _ate, "convite": true}
	return {}


## A próxima hora marcada no calendário: {especie, ini, sabado}.
static func proxima(t := -1) -> Dictionary:
	if t < 0:
		t = Eventos.agora()
	var z := _zero_hora(t)
	for i in 8:
		var d := z + i * 86400 + 43200
		if _eh_sabado_especial(d) and z + i * 86400 > t:
			return {"especie": do_sabado(d), "ini": z + i * 86400, "sabado": true}
		var ini := z + i * 86400 + int(cfg().de) * 3600
		if Eventos.dia_da_semana(d) == int(cfg().dia_semana) and ini > t:
			return {"especie": da_semana(d), "ini": ini, "sabado": false}
	return {}


static func vale_para(especie: String) -> bool:
	var a := agora()
	return not a.is_empty() and Progressao.especie_base(especie) == String(a.especie)


static func mult_cintilante(especie: String) -> float:
	return float(cfg().cintilante) if vale_para(especie) else 1.0


static func mult_fragmentos(especie: String) -> int:
	return int(cfg().fragmentos) if vale_para(especie) else 1


# ================================================================ o convite da semana

static func tem_convite(j: Jogador, t := -1) -> bool:
	return not Eventos.desligado and int(j.mundo.get("hora_especie", {}).get("semana", -1)) < Eventos.semana(t if t >= 0 else Eventos.agora())


## Liga 1 hora agora. Devolve "" ou o motivo de não poder.
static func usar_convite(j: Jogador, t := -1) -> String:
	if t < 0:
		t = Eventos.agora()
	if not tem_convite(j, t):
		return "O convite desta semana já foi usado. Na segunda-feira chega outro."
	if not agora(t).is_empty():
		return "Já há uma espécie dominando agora. Guarde o convite para depois."
	_ate = t + int(cfg().convite_s)
	j.mundo["hora_especie"] = {"semana": Eventos.semana(t), "ate": _ate}
	return ""
