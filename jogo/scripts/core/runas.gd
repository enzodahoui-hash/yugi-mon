class_name Runas
extends RefCounted
## Ligas dos duelos contra magos: 1.000, 2.000 e sem limite de PM (data/runas.json). No código, "runa" é a liga.
## Só esses duelos têm teto; mato, raids e chefes não.
## Por que existe: PM = ATQ × √(DEF × HP), então o ATQ é o que mais encarece o número. Com teto, quem
## tem ATQ baixo e DEF e HP altos cabe com nível maior e aguenta mais; sem teto, IV 15/15/15 ganha sempre.
## Save: Jogador.diario.runas_dia {runa: dia do último baú} e runas_vencidas {runa: vitórias}.

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/runas.json"))
	return _dados


static func ordem() -> Array:
	return dados().ordem


static func info(id: String) -> Dictionary:
	return dados().runas.get(id, dados().runas.livre)


static func teto(id: String) -> int:
	return int(info(id).teto)


## Põe o teto em todo o time (só no duelo; não vai para o save). Desfaça com soltar().
static func aplicar(time: Array, id: String) -> void:
	for m in time:
		(m as Mistico).por_teto(teto(id))


static func soltar(time: Array) -> void:
	for m in time:
		(m as Mistico).por_teto(0)


## Força que os adversários devem ter: a média do time (já no teto) com o ajuste do duelo, sem passar do teto.
static func pm_alvo(time: Array, id: String, nivel_rel: int) -> int:
	if time.is_empty():
		return teto(id)
	var soma := 0.0
	for m in time:
		soma += minf((m as Mistico).pm(), teto(id))
	return clampi(roundi(soma / time.size() * (1.0 + 0.04 * nivel_rel)), 60, teto(id))


## Time adversário com PM perto do alvo. Prefere espécies que chegam lá sem passar do nível máximo.
static func montar_time(especies: Array, alvo: int, n: int, rng: RandomNumberGenerator) -> Array[Mistico]:
	var t: Array[Mistico] = []
	var validas := especies.filter(func(id): return Dados.especies.has(id))
	var cabem := validas.filter(func(id): return Avaliacao.pm_em(id, {"hp": 0, "atk": 0, "def": 0}, Avaliacao.nivel_max(id)) >= alvo)
	var usar: Array = cabem if cabem.size() >= mini(n, 2) else validas
	if usar.is_empty():
		return t
	var saco: Array = []
	for i in n:
		if saco.is_empty():
			saco = usar.duplicate()
		var id := String(saco.pop_at(rng.randi_range(0, saco.size() - 1)))
		var m := Mistico.criar(id, 2, rng)
		while m.nivel < Avaliacao.nivel_max(id) and m.pm() < alvo:
			m.nivel += 1
			m.recalcular(false)
		m.por_teto(alvo)
		m.sortear_sexo(rng)
		m.sortear_golpes(rng)
		t.append(m)
	return t


static func _dia(t: int) -> int:
	return Rotina.dia(t if t >= 0 else int(Time.get_unix_time_from_system()))


static func vitorias(j: Jogador, id: String) -> int:
	return int((j.diario.get("runas_vencidas", {}) as Dictionary).get(id, 0))


## O baú do dia desta runa ainda está esperando?
static func bau_disponivel(j: Jogador, id: String, t := -1) -> bool:
	return String(info(id).bau) != "" and int((j.diario.get("runas_dia", {}) as Dictionary).get(id, -1)) != _dia(t)


## Vitória num duelo com runa: conta e dá o baú da 1ª vitória do dia. Retorna textos.
static func vencer(j: Jogador, id: String, t := -1) -> Array:
	if teto(id) <= 0:
		return []
	var v: Dictionary = j.diario.get_or_add("runas_vencidas", {})
	v[id] = int(v.get(id, 0)) + 1
	if not bau_disponivel(j, id, t):
		return []
	(j.diario.get_or_add("runas_dia", {}) as Dictionary)[id] = _dia(t)
	var bau := String(info(id).bau)
	Rotina.dar(j, bau, 1)
	j.avisos.append({"recompensa": [bau, "%s!" % Dados.itens[bau].nome, "1ª vitória do dia na %s. Abra na Rotina." % info(id).nome, String(info(id).cor)]})
	return ["1ª vitória do dia na %s: %s!" % [info(id).nome, Dados.itens[bau].nome]]


static func aco(id: String, base: int) -> int:
	return roundi(base * float(info(id).mult_aco))
