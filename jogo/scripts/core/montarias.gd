class_name Montarias
extends RefCounted
## Montarias do mago: compradas com Lumes ou as próprias criaturas grandes de 4 patas. Valem só ao ar livre.
## Dados em data/montarias.json. No save: Jogador.mundo.montarias = {tem: [ids], usa: id, montado: bool}.
## O id de uma criatura é "m:" + uid dela.

const FLUTUA := "~([{'"  # água, lava, hortas, canteiros, varal baixo e vasos: quem flutua passa por cima

static var _dados: Dictionary = {}
static var _lugar := 0  # onde estava, no estábulo, a última criatura procurada
static var em_terra := true  # o mundo atualiza: sobre a água não dá para trocar nem descer


static func cfg() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/montarias.json"))
	return _dados


static func info(id: String) -> Dictionary:
	return cfg().tipos.get(id, {})


static func estado(j: Jogador) -> Dictionary:
	if not (j.mundo.get("montarias", null) is Dictionary):
		j.mundo["montarias"] = {"tem": [], "usa": "", "montado": false}
	return j.mundo.montarias


static func tem(j: Jogador, id: String) -> bool:
	return id in estado(j).tem


## Provas que a montaria pede além do preço: [{texto, tem, meta, ok}]
static func provas(j: Jogador, id: String) -> Array:
	var r: Array = []
	for x in info(id).get("exige", []):
		var meta := int(x[1])
		var v := 0
		var t := ""
		match String(x[0]):
			"nivel":
				v = j.nivel
				t = "Nível de mago %d" % meta
			"montarias":
				v = cfg().ordem.filter(func(o): return o != id and tem(j, o)).size()
				t = "Ter as outras %d montarias" % meta
			"torres_reinos":
				v = Ginasios.estado(j).mapas_tomados.size()
				t = "Tomar uma torre em cada reino"
			"raids":
				v = int(j.raid.get("vencidas", 0))
				t = "Vencer %d raids" % meta
		r.append({"texto": t, "tem": mini(v, meta), "meta": meta, "ok": v >= meta})
	return r


static func provada(j: Jogador, id: String) -> bool:
	return provas(j, id).all(func(p): return p.ok)


## "" = comprou (e já fica escolhida).
static func comprar(j: Jogador, id: String) -> String:
	var i := info(id)
	if i.is_empty():
		return "Essa montaria não existe."
	if tem(j, id):
		return "Você já tem %s." % i.nome
	if not provada(j, id):
		return "Ainda faltam provas para merecer %s." % i.nome
	var falta := int(i.preco) - Ginasios.lumes(j)
	if falta > 0:
		return "Faltam %d Lumes. Eles vêm dos ginásios." % falta
	Ginasios.estado(j).lumes = Ginasios.lumes(j) - int(i.preco)
	estado(j).tem.append(id)
	escolher(j, id)
	return ""


static func escolher(j: Jogador, id: String) -> void:
	if tem(j, id):
		estado(j).usa = id
		estado(j).montado = true


# ================================================================ montar nas próprias criaturas

static func leva(especie: String) -> bool:
	return cfg().misticos.sela.has(especie)


## Por que esta criatura não pode levar o mago agora ("" = pode).
static func motivo_mistico(j: Jogador, mi: Mistico) -> String:
	if mi == null:
		return "Escolha uma criatura."
	if not leva(mi.especie_id):
		return "%s não consegue levar ninguém nas costas." % mi.nome_exibido()
	var fora := j.onde_esta(mi.uid)
	if fora != "":
		return "%s: %s." % [mi.nome_exibido(), fora.to_lower()]
	if j.mundo.get("creche", null) is Dictionary and mi.uid in j.mundo.creche.get("pais", []):
		return "%s está na Creche." % mi.nome_exibido()
	return ""


## Monta na criatura. "" = feito.
static func montar_mistico(j: Jogador, mi: Mistico) -> String:
	var r := motivo_mistico(j, mi)
	if r != "":
		return r
	if not em_terra:
		return "Vá até terra firme primeiro."
	estado(j).usa = "m:" + mi.uid
	estado(j).montado = true
	return ""


## Todas as criaturas que levam o mago: as livres primeiro, depois as mais rápidas e as mais fortes.
static func misticos(j: Jogador) -> Array:
	var r: Array = []
	for mi in j.estabulo:
		if leva(mi.especie_id):
			r.append([motivo_mistico(j, mi) == "", vel_mistico(mi), mi.pm(), mi])
	r.sort_custom(func(a, b): return a[0] and not b[0] if a[0] != b[0] else (a[1] > b[1] if a[1] != b[1] else a[2] > b[2]))
	return r.map(func(x): return x[3])


static func vel_mistico(mi: Mistico) -> float:
	return float(cfg().misticos.vel[Dados.especies[mi.especie_id].raridade])


## A criatura escolhida como montaria, ou null.
static func escolhida(j: Jogador) -> Mistico:
	var id := String(estado(j).usa)
	return _achar(j, id.substr(2)) if id.begins_with("m:") else null


## Igual a Jogador.buscar, mas lembra a posição: isto roda várias vezes por quadro e o estábulo pode ter centenas.
static func _achar(j: Jogador, uid: String) -> Mistico:
	if _lugar < j.estabulo.size() and j.estabulo[_lugar].uid == uid:
		return j.estabulo[_lugar]
	for i in j.estabulo.size():
		if j.estabulo[i].uid == uid:
			_lugar = i
			return j.estabulo[i]
	return null


static func _vale(j: Jogador, id: String) -> bool:
	return motivo_mistico(j, _achar(j, id.substr(2))) == "" if id.begins_with("m:") else id in estado(j).tem


## A montaria que o botão Montar usa: a última escolhida, uma comprada ou a companheira ("" = nenhuma).
static func pronta(j: Jogador) -> String:
	var e := estado(j)
	if e.usa != "" and _vale(j, e.usa):
		return e.usa
	if not e.tem.is_empty():
		return e.tem[0]
	var comp := _achar(j, j.companheiro_uid)
	return "m:" + comp.uid if comp and motivo_mistico(j, comp) == "" else ""


# ================================================================ em uso

## A montaria em uso agora ("" = a pé). Dentro de casa e das lojas é sempre a pé.
static func ativa(j: Jogador, mapa: Mapa) -> String:
	if mapa == null or not mapa.exterior or not (j.mundo.get("montarias", null) is Dictionary):
		return ""
	var e := estado(j)
	return String(e.usa) if e.montado and e.usa != "" and _vale(j, e.usa) else ""


## Velocidade, ovos e se flutua, da montaria em uso (comprada ou criatura).
static func _em_uso(j: Jogador, mapa: Mapa) -> Dictionary:
	var id := ativa(j, mapa)
	if not id.begins_with("m:"):
		return info(id)
	var c: Dictionary = cfg().misticos
	var rar: String = Dados.especies[escolhida(j).especie_id].raridade
	return {"vel": c.vel[rar], "ovo": c.ovo[rar], "flutua": false}


static func velocidade(j: Jogador, mapa: Mapa) -> float:
	return float(_em_uso(j, mapa).get("vel", 1.0))


static func peso_ovo(j: Jogador, mapa: Mapa) -> float:
	return float(_em_uso(j, mapa).get("ovo", 1.0))


static func flutua(j: Jogador, mapa: Mapa) -> bool:
	return bool(_em_uso(j, mapa).get("flutua", false))


## Monta ou desce. Devolve o motivo quando não dá ("" = feito).
static func alternar(j: Jogador, mapa: Mapa, pos: Vector2i) -> String:
	var e := estado(j)
	var qual := pronta(j)
	if qual == "":
		return "Você ainda não tem montaria. Compre com Lumes ou monte numa criatura grande de 4 patas."
	if not mapa.exterior:
		return "Montaria só ao ar livre."
	var montado := ativa(j, mapa) != ""
	if montado and not mapa.passavel(pos):
		return "Vá até terra firme para descer."
	e.usa = qual
	e.montado = not montado
	return ""
