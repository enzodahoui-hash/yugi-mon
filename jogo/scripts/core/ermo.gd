class_name Ermo
extends RefCounted
## Ermo de Umbra: o lugar sombrio do nível 40. Quem aparece na grama, os três lugares que acordam uma vez por dia
## (Covil, Farol e Cripta) e as Chamas de Umbra do altar. Números em data/ermo.json.
## Save: Jogador.mundo.ermo {visitou, chamas, farol_ate, altar_semana, dia_<lugar>}.

const MAPA := "ermo_umbra"

const PISO_NIVEL := 20  # selvagem do Ermo nunca é filhotinho

static var _dados: Dictionary = {}


static func cfg() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/ermo.json"))
	return _dados


static func aberto(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel)


static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.has("ermo"):
		j.mundo["ermo"] = {}
	var e: Dictionary = j.mundo.ermo
	for par in [["visitou", false], ["chamas", 0], ["farol_ate", 0], ["altar_semana", -1]]:
		if not e.has(par[0]):
			e[par[0]] = par[1]
	return e


# ================================================================ quem aparece

## Dragões do Ermo: todos os que vivem soltos. `evoluidos`: só segunda e terceira formas.
static func dragoes(evoluidos := false) -> Array:
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("classe", "")) == "dragao" and not e.raridade in Dados.LENDARIAS and e.get("na_natureza", true) != false \
				and not e.get("arte_pendente", false) and not e.get("so_saga", false) and (not evoluidos or Progressao.especie_base(id) != id):
			r.append(id)
	return r


## Fantasmas que chegam perto deste mago: só das famílias que ele já ganhou numa saga.
static func fantasmas(j: Jogador) -> Array:
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if "fantasma" in e.elementos and not e.raridade in Dados.LENDARIAS and not e.get("arte_pendente", false) \
				and int(j.diario.especies_capturadas.get(Progressao.especie_base(id), 0)) > 0:
			r.append(id)
	return r


static func chance_lendaria(j: Jogador, agora: int) -> float:
	return float(cfg().lendaria_chance) * (float(cfg().farol.mult) if farol_aceso(j, agora) else 1.0)


## Um encontro na grama do Ermo. `com_lendaria` é falso na Vigília: lendária é para quem está jogando.
static func sortear(j: Jogador, area: Array, rng: RandomNumberGenerator, agora: int, com_lendaria := true) -> String:
	if com_lendaria and rng.randf() < chance_lendaria(j, agora):
		return lendaria(j, rng)
	if rng.randf() < float(cfg().dragao):
		return _forma(dragoes(), rng)
	var f := fantasmas(j)
	if not f.is_empty() and rng.randf() < float(cfg().fantasma):
		return _forma(f, rng)
	return Campanha.sortear_especie(area, j.nivel, int(j.atributos.percepcao), rng)


## Sorteio igual entre as lendárias; o altar prefere uma que o mago ainda não tem.
static func lendaria(j: Jogador, rng: RandomNumberGenerator, nova := false) -> String:
	var l := Campanha.lendarias_selvagens()
	if nova:
		var falta := l.filter(func(id): return int(j.diario.especies_capturadas.get(Progressao.especie_base(id), 0)) == 0)
		if not falta.is_empty():
			l = falta
	return String(l[rng.randi_range(0, l.size() - 1)])


## Uma forma final em parte dos casos; no resto, qualquer uma da lista.
static func _forma(lista: Array, rng: RandomNumberGenerator) -> String:
	var finais := lista.filter(func(id): return not Dados.especies[id].has("evolucao"))
	if not finais.is_empty() and rng.randf() < float(cfg().chances_forma_final):
		lista = finais
	return String(lista[rng.randi_range(0, lista.size() - 1)])


# ================================================================ uma vez por dia: covil, farol e cripta

static func pronto(j: Jogador, lugar: String, agora: int) -> bool:
	return int(estado(j).get("dia_" + lugar, -1)) != Rotina.dia(agora)


static func usar(j: Jogador, lugar: String, agora: int) -> void:
	estado(j)["dia_" + lugar] = Rotina.dia(agora)


static func acender_farol(j: Jogador, agora: int) -> void:
	usar(j, "farol", agora)
	estado(j).farol_ate = agora + int(cfg().farol.minutos) * 60


static func farol_aceso(j: Jogador, agora: int) -> bool:
	return farol_resta(j, agora) > 0


static func farol_resta(j: Jogador, agora: int) -> int:
	return clampi(int(estado(j).farol_ate) - agora, 0, int(cfg().farol.minutos) * 60)


# ================================================================ o altar da Catedral

static func semana(agora: int) -> int:
	return int((Rotina.dia(agora) + 3) / 7)  # vira na segunda-feira


static func ganhar_chama(j: Jogador) -> int:
	var e := estado(j)
	e.chamas = mini(int(cfg().altar.guarda_max), int(e.chamas) + 1)
	return int(e.chamas)


static func altar_descansa(j: Jogador, agora: int) -> bool:
	return int(estado(j).altar_semana) == semana(agora)


static func pode_acender(j: Jogador, agora: int) -> bool:
	return int(estado(j).chamas) >= int(cfg().altar.chamas) and not altar_descansa(j, agora)


static func acender_altar(j: Jogador, agora: int) -> void:
	estado(j).chamas = int(estado(j).chamas) - int(cfg().altar.chamas)
	estado(j).altar_semana = semana(agora)


## O time caiu diante da lendária: as chamas voltam e o altar pode ser aceso de novo.
static func desfazer_altar(j: Jogador) -> void:
	estado(j).chamas = int(estado(j).chamas) + int(cfg().altar.chamas)
	estado(j).altar_semana = -1
