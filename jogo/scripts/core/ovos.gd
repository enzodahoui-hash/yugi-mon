class_name Ovos
## Ovos dos totens: o totem às vezes dá um ovo; todos os ovos guardados chocam juntos, sozinhos,
## conforme a distância que o mago anda (casas do mapa). Ao chocar: criatura nova (IV mínimo bom)
## e bastante fragmento da linha dela. Fica no save em `jogador.mundo.ovos` (lista; padrão vazia).

const ORDEM := ["comum", "incomum", "rara", "epica"]
static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f := FileAccess.open("res://data/ovos.json", FileAccess.READ)
		_cfg = JSON.parse_string(f.get_as_text()) if f else {}
	return _cfg


static func lista(j: Jogador) -> Array:
	if not j.mundo.has("ovos") or not (j.mundo.ovos is Array):
		j.mundo["ovos"] = []
	return j.mundo.ovos


static func info(raridade: String) -> Dictionary:
	return cfg().get("raridades", {}).get(raridade, {})


static func cheio(j: Jogador) -> bool:
	return lista(j).size() >= int(cfg().get("max_ovos", 9))


## Sorteia a raridade pelo peso.
static func sortear_raridade(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for r in ORDEM:
		total += float(info(r).get("peso", 0))
	var x := rng.randf() * total
	for r in ORDEM:
		x -= float(info(r).get("peso", 0))
		if x <= 0.0:
			return r
	return "comum"


## Põe um ovo na chocadeira. Retorna a raridade, ou "" se está cheia.
static func adicionar(j: Jogador, raridade: String) -> String:
	if cheio(j) or info(raridade).is_empty():
		return ""
	var d := float(info(raridade).distancia)
	lista(j).append({"r": raridade, "falta": d, "total": d})
	return raridade


## Chamado no giro do totem: chance de ganhar um ovo.
static func tentar_do_totem(j: Jogador, rng: RandomNumberGenerator) -> String:
	if cheio(j) or rng.randf() >= float(cfg().get("chance_totem", 0.3)):
		return ""
	return adicionar(j, sortear_raridade(rng))


## Espécies que podem sair de um ovo: da raridade do ovo, de preferência início de linha (ninguém
## evolui para ela), sem lendárias e só com arte pronta.
static func especies_possiveis(raridade: String) -> Array:
	Dados.garantir()
	var alvos := {}
	for id in Dados.especies:
		var ev = Dados.especies[id].get("evolucao", null)
		if ev is Dictionary and ev.has("para"):
			alvos[String(ev.para)] = true
	var r: Array = []
	var todas: Array = []  # se a raridade não tem início de linha (as épicas são evoluções), vale qualquer uma dela
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("raridade", "")) != raridade:
			continue
		if not ResourceLoader.exists("res://arte/criaturas/%s.png" % id):
			continue
		todas.append(id)
		if not alvos.has(id):
			r.append(id)
	if r.is_empty():
		r = todas
	r.sort()
	return r


## O mago andou `casas`: desconta de todos os ovos. Devolve os ovos que chocaram:
## [{raridade, mistico, fragmentos}]. Os chocados já vão para o estábulo.
static func andar(j: Jogador, casas: float, rng: RandomNumberGenerator) -> Array:
	var ovos := lista(j)
	if ovos.is_empty():
		return []
	var chocados: Array = []
	for o in ovos:
		o.falta = maxf(0.0, float(o.falta) - casas)
	for i in range(ovos.size() - 1, -1, -1):
		if float(ovos[i].falta) <= 0.0:
			var r := String(ovos[i].r)
			ovos.remove_at(i)
			var res := chocar(j, r, rng)
			if not res.is_empty():
				chocados.append(res)
	return chocados


static func chocar(j: Jogador, raridade: String, rng: RandomNumberGenerator) -> Dictionary:
	var possiveis := especies_possiveis(raridade)
	if possiveis.is_empty():
		possiveis = especies_possiveis("comum")
	if possiveis.is_empty():
		return {}
	var id: String = possiveis[rng.randi_range(0, possiveis.size() - 1)]
	var lo := int(cfg().get("iv_min", 8))
	var iv := {"hp": rng.randi_range(lo, 15), "atk": rng.randi_range(lo, 15), "def": rng.randi_range(lo, 15)}
	var nv := clampi(j.nivel, 3, 50)
	var m := Mistico.criar(id, nv, rng, iv)
	m.sortear_golpes(rng)
	m.sortear_sexo(rng)
	if rng.randf() < Mistico.chance_cintilante(int(j.atributos.get("percepcao", 0))) * 2.0:
		m.virar_cintilante(rng)
	j.adicionar_mistico(m, "Ovo")
	var frag := int(info(raridade).get("fragmentos", 20))
	j.inventario.adicionar(Progressao.chave_fragmento(id), frag)
	j.diario["ovos_chocados"] = int(j.diario.get("ovos_chocados", 0)) + 1
	return {"raridade": raridade, "mistico": m, "fragmentos": frag + 3}
