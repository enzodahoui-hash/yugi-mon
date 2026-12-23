class_name Montarias
extends RefCounted
## Montarias do mago: compradas com Lumes, valem só ao ar livre. Dados em data/montarias.json.
## No save: Jogador.mundo.montarias = {tem: [ids], usa: id, montado: bool}.

const FLUTUA := "~([{'"  # água, lava, hortas, canteiros, varal baixo e vasos: quem flutua passa por cima

static var _dados: Dictionary = {}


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


## A montaria em uso agora ("" = a pé). Dentro de casa e das lojas é sempre a pé.
static func ativa(j: Jogador, mapa: Mapa) -> String:
	if mapa == null or not mapa.exterior or not (j.mundo.get("montarias", null) is Dictionary):
		return ""
	var e := estado(j)
	return String(e.usa) if e.montado and e.usa in e.tem else ""


static func velocidade(j: Jogador, mapa: Mapa) -> float:
	return float(info(ativa(j, mapa)).get("vel", 1.0))


static func peso_ovo(j: Jogador, mapa: Mapa) -> float:
	return float(info(ativa(j, mapa)).get("ovo", 1.0))


static func flutua(j: Jogador, mapa: Mapa) -> bool:
	return bool(info(ativa(j, mapa)).get("flutua", false))


## Monta ou desce. Devolve o motivo quando não dá ("" = feito).
static func alternar(j: Jogador, mapa: Mapa, pos: Vector2i) -> String:
	var e := estado(j)
	if e.tem.is_empty():
		return "Você ainda não tem montaria. Compre com Lumes em Mago > Montarias."
	if not mapa.exterior:
		return "Montaria só ao ar livre."
	if e.montado and not mapa.passavel(pos):
		return "Vá até terra firme para descer."
	if not e.usa in e.tem:
		e.usa = e.tem[0]
	e.montado = not e.montado
	return ""
