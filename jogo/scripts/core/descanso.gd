class_name Descanso
extends RefCounted
## Volta sem culpa: quem ficou fora ganha XP em dobro nas primeiras lutas, em vez de só avisos.
## Save: jogador.mundo.descanso = {dia: último dia jogado, lutas: lutas em dobro guardadas}.

static var _cfg: Dictionary = {}
static var _quadro := -1  # a luta que está valendo em dobro termina no mesmo quadro em que paga


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/descanso.json"))
	return _cfg


static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.get("descanso") is Dictionary:
		j.mundo["descanso"] = {"dia": -1, "lutas": 0}
	return j.mundo.descanso


static func lutas(j: Jogador) -> int:
	return int(estado(j).get("lutas", 0))


## Entrou no jogo. Devolve {fora: dias inteiros sem jogar, ganhou: lutas em dobro novas}.
static func chegar(j: Jogador, t: int) -> Dictionary:
	var e := estado(j)
	var hoje := Rotina.dia(t)
	var ultimo := int(e.get("dia", -1))
	e.dia = hoje
	var fora := maxi(0, hoje - ultimo - 1) if ultimo >= 0 else 0
	var antes := lutas(j)
	var por_dia := int(cfg().lutas_por_dia)
	e.lutas = maxi(antes, mini(int(cfg().max_dias) * por_dia, antes + mini(fora, int(cfg().max_dias)) * por_dia))
	return {"fora": fora, "ganhou": int(e.lutas) - antes}


## Continua jogando (chamado ao salvar): virar a meia-noite com o jogo aberto não conta como dia fora.
static func marcar(j: Jogador, t: int) -> void:
	estado(j).dia = maxi(int(estado(j).get("dia", -1)), Rotina.dia(t))


## Uma luta vencida vai pagar XP: gasta um descanso, se houver. Devolve o texto para o resumo ("" sem descanso).
static func usar(j: Jogador) -> String:
	if lutas(j) <= 0:
		return ""
	estado(j).lutas = lutas(j) - 1
	_quadro = Engine.get_process_frames()
	var n := lutas(j)
	return "Descanso: XP em dobro! " + ("Foi a última luta com ele." if n == 0 else "Ainda vale por %d luta%s." % [n, "" if n == 1 else "s"])


static func mult() -> int:
	return int(cfg().mult) if _quadro == Engine.get_process_frames() else 1
