class_name Recordes
extends RefCounted
## Recordes pessoais (F6, aprovada em 26/12): a raid mais rápida, menos rodadas em Ozne e em cada andar do Desafio do Mês,
## torre mais rápida e a melhor divisão de cada temporada do Circuito. Não dá prêmio: é motivo para refazer melhor.
## Save: Jogador.diario.recordes {id: {v: valor, d: dia}}. O andar do Desafio guarda também o mês (m): mês novo, luta nova.

const TORRE_MIN := 3  # guardiãs para a torre contar: tomar uma torre quase vazia não vale recorde


static func todos(j: Jogador) -> Dictionary:
	return j.diario.get_or_add("recordes", {})


static func valor(j: Jogador, id: String) -> int:
	return int((todos(j).get(id, {}) as Dictionary).get("v", 0))


## Em segundos desde 28/12 (a luta virou em tempo real); os antigos, em rodadas, ficam no save com o id "raid:".
static func id_raid(f: Dictionary) -> String:
	return "raid_s:mitica" if bool(f.get("mitica", false)) else "raid_s:lendaria" if bool(f.get("lendaria", false)) else "raid_s:%d" % int(f.estrelas)


## Guarda se for melhor (menor) e devolve a frase para mostrar no fim da luta. "" = não foi recorde.
static func marcar(j: Jogador, id: String, v: int, t := -1) -> String:
	if v <= 0:
		return ""
	var antes := valor(j, id)
	if antes > 0 and v >= antes:
		return ""
	todos(j)[id] = {"v": v, "d": Rotina.dia(t if t >= 0 else Eventos.agora())}
	return _frase(id, v, antes)


static func desafio(j: Jogador, k: int, rodadas: int, t := -1) -> String:
	var id := "desafio:%d" % k
	var mes := DesafioMes.mes(t)
	if int((todos(j).get(id, {}) as Dictionary).get("m", -1)) != mes:
		todos(j).erase(id)
	var txt := marcar(j, id, rodadas, t)
	if txt != "":
		todos(j)[id]["m"] = mes
	return txt


static func do_desafio(j: Jogador, k: int, t := -1) -> int:
	var r: Dictionary = todos(j).get("desafio:%d" % k, {})
	return int(r.get("v", 0)) if int(r.get("m", -1)) == DesafioMes.mes(t) else 0


static func _frase(id: String, v: int, antes: int) -> String:
	var como := texto(id, v)
	if antes <= 0:
		return "Primeiro recorde: %s. Dá para melhorar!" % como
	return "Novo recorde! %s, %s a menos que antes." % [como.left(1).to_upper() + como.substr(1), texto(id, antes - v)]


static func texto(id: String, v: int) -> String:
	if id == "torre" or id.begins_with("raid_s:"):
		return "%d min %02d s" % [v / 60, v % 60] if v >= 60 else "%d segundo%s" % [v, "" if v == 1 else "s"]
	return "%d rodada%s" % [v, "" if v == 1 else "s"]


## [{temporada, div}] da mais nova para a mais antiga, com a temporada de agora na frente.
static func temporadas(j: Jogador) -> Array:
	var e: Dictionary = j.diario.get("circuito", {})
	var r: Array = (e.get("titulos", []) as Array).duplicate()
	if int(e.get("lutas", 0)) > 0:
		r.append({"temporada": int(e.temporada), "div": int(e.topo), "agora": true})
	r.reverse()
	return r
