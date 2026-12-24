class_name HoraAtiva
extends RefCounted
## Hora Ativa: minerar com a própria mão (sem Vigília) e vencer na grama rende mais Aço, até 1 hora por dia.
## Save: jogador.mundo.hora_ativa = {dia, s: segundos já usados hoje}. Números em data/vigilia.json > ativo.


static func cfg() -> Dictionary:
	return Vigilia.cfg().get("ativo", {"bonus": 0.5, "max_s": 3600, "vitoria_s": 60})


static func resta(j: Jogador, t := -1) -> float:
	var e: Dictionary = j.mundo.get("hora_ativa", {})
	var hoje := Rotina.dia(t if t >= 0 else Rotina.agora())
	return maxf(0.0, float(cfg().max_s) - (float(e.get("s", 0.0)) if int(e.get("dia", -1)) == hoje else 0.0))


## Usa `segundos` da hora de hoje e devolve o multiplicador do Aço (1.0 quando a hora acabou).
static func usar(j: Jogador, segundos: float, t := -1) -> float:
	var r := resta(j, t)
	if r <= 0.0:
		return 1.0
	j.mundo["hora_ativa"] = {"dia": Rotina.dia(t if t >= 0 else Rotina.agora()), "s": float(cfg().max_s) - maxf(0.0, r - segundos)}
	return 1.0 + float(cfg().bonus)
