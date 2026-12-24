class_name PremioDuelo
extends RefCounted
## Quanto vale cada duelo contra magos do jogo (números em data/interiores.json e data/final.json).
## O valor é final: a liga escolhida e a sequência não multiplicam por cima.
## Save: Jogador.diario.duelo_dia {dia, alunos: [ids], provas: [temas]} e Jogador.diario.ozne_semana.


static func _rec() -> Dictionary:
	return Interiores.dados().recompensas


static func _hoje(j: Jogador, t: int) -> Dictionary:
	var d := Rotina.dia(t if t >= 0 else Rotina.agora())
	var e: Dictionary = j.diario.get("duelo_dia", {})
	if int(e.get("dia", -1000)) != d:
		e = {"dia": d, "alunos": [], "provas": []}
		j.diario["duelo_dia"] = e
	return e


## Alunos que ainda pagam o prêmio cheio hoje.
static func alunos_restantes(j: Jogador, t := -1) -> int:
	return maxi(0, int(_rec().aluno.por_dia) - (_hoje(j, t).alunos as Array).size())


static func aluno_cheio(j: Jogador, id: String, t := -1) -> bool:
	return alunos_restantes(j, t) > 0 and not id in (_hoje(j, t).alunos as Array)


static func aluno(j: Jogador, id: String, t := -1) -> int:
	return int(_rec().aluno.aco_negro if aluno_cheio(j, id, t) else _rec().aluno.aco_demais)


static func pagar_aluno(j: Jogador, id: String, t := -1) -> int:
	var v := aluno(j, id, t)
	if aluno_cheio(j, id, t):
		(_hoje(j, t).alunos as Array).append(id)
	_dar(j, v)
	return v


static func prova(j: Jogador, tema: String, t := -1) -> int:
	if not Escola.tem_insignia(j, tema):
		return int(_rec().prova.aco_negro)
	return int(_rec().prova.aco_negro_revanche if not tema in (_hoje(j, t).provas as Array) else _rec().prova.aco_demais)


## Chame antes de dar a Insígnia (a 1ª vitória vale mais).
static func pagar_prova(j: Jogador, tema: String, t := -1) -> int:
	var v := prova(j, tema, t)
	if not tema in (_hoje(j, t).provas as Array):
		(_hoje(j, t).provas as Array).append(tema)
	_dar(j, v)
	return v


## Revanche com Ozne: o prêmio grande sai uma vez por semana.
static func ozne_cheio(j: Jogador, t := -1) -> bool:
	return int(j.diario.get("ozne_semana", -1)) != Eventos.semana(t if t >= 0 else Eventos.agora())


static func _dar(j: Jogador, v: int) -> void:
	j.inventario.aco_negro += v
	j.diario["aco_total"] = int(j.diario.get("aco_total", 0)) + v
