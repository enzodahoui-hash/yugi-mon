class_name BausEspirito
extends RefCounted
## Baús Espirituais (data/baus_espirito.json): ganhos ao passar de nível do 20 em diante,
## dão vários espíritos incomuns, Essência Arcana, Pó Espiritual, Aço Negro e, com sorte, um espírito mais raro.

const ORDEM := ["bau_espiritual_dourado", "bau_espiritual"]
static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/baus_espirito.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func info(tipo: String) -> Dictionary:
	return cfg().get("tipos", {}).get(tipo, {})


static func total(j: Jogador) -> int:
	var n := 0
	for t in ORDEM:
		n += j.inventario.quantidade(t)
	return n


## Entrega os baús dos níveis novos. Retorna os tipos ganhos (para avisar na tela).
static func verificar(j: Jogador) -> Array:
	var ganhos := []
	var minimo := int(cfg().get("nivel_min", 20))
	var a_cada := int(cfg().get("dourado_a_cada", 5))
	if not j.mundo.has("bau_nivel"):  # save antigo ou novo: começa a contar daqui
		j.mundo["bau_nivel"] = j.nivel
		if j.nivel >= minimo:
			j.inventario.adicionar("bau_espiritual_dourado", 1)  # boas-vindas para quem já passou do 20
			ganhos.append("bau_espiritual_dourado")
		return ganhos
	var ultimo := int(j.mundo.bau_nivel)
	for nv in range(ultimo + 1, j.nivel + 1):
		if nv < minimo:
			continue
		var t := "bau_espiritual_dourado" if nv % a_cada == 0 else "bau_espiritual"
		j.inventario.adicionar(t, 1)
		ganhos.append(t)
	j.mundo["bau_nivel"] = maxi(ultimo, j.nivel)
	return ganhos


## Sorteia a raridade do espírito do baú ("" = sem espírito).
static func sortear_raridade(tipo: String, rng: RandomNumberGenerator) -> String:
	var ch: Dictionary = info(tipo).get("espirito", {})
	var x := rng.randf()
	var soma := 0.0
	for r in ["lendario", "epico", "raro", "incomum"]:
		soma += float(ch.get(r, 0.0))
		if x < soma:
			return r
	return ""


## Abre um baú. Retorna {tipo, verdes: {id: n}, essencia, po, aco, espirito, raridade, novo, texto} ou {} se não tem.
static func abrir(j: Jogador, tipo: String, rng: RandomNumberGenerator) -> Dictionary:
	var inf := info(tipo)
	if inf.is_empty() or not j.inventario.remover(tipo):
		return {}
	var r := {"tipo": tipo, "espirito": "", "raridade": "", "novo": false, "texto": ""}
	r.essencia = rng.randi_range(int(inf.essencia[0]), int(inf.essencia[1]))
	r.po = rng.randi_range(int(inf.po[0]), int(inf.po[1]))
	r.aco = rng.randi_range(int(inf.aco[0]), int(inf.aco[1]))
	j.inventario.essencia_arcana += r.essencia
	j.inventario.adicionar("po_espiritual", r.po)
	j.inventario.aco_negro += r.aco
	j.diario.aco_total = int(j.diario.get("aco_total", 0)) + r.aco
	r.verdes = Espiritos.ganhar_varios(j, "incomum", rng.randi_range(int(inf.verdes[0]), int(inf.verdes[1])), rng)
	var rar := sortear_raridade(tipo, rng)
	if rar != "":
		var id := Espiritos.sortear(rar, rng)
		if id != "":
			r.espirito = id
			r.raridade = rar
			r.novo = not j.espiritos.has(id)
			r.texto = Espiritos.ganhar(j, id)
	j.diario["baus_abertos"] = int(j.diario.get("baus_abertos", 0)) + 1
	return r
