class_name Lar
extends RefCounted
## O lar do mago (data/lar.json): Aconchego da casa, clima da casa e o Pet da Casa.
## Tudo fica em j.casa (campos novos com valor padrão): "clima", "pet" (uid), "pet_afeto" {uid: n},
## "pet_carinho" (dia), "pet_presente" (dia).

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/lar.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func dia(agora: int) -> int:
	return int(agora / 86400)


# ================================================================ aconchego

## Pontos de Aconchego: cada móvel colocado vale pelo preço (com um mínimo), mais variedade de categorias
## e conjuntos completos.
static func aconchego(j: Jogador) -> int:
	var a: Dictionary = cfg().get("aconchego", {})
	var cs := Casa.estado(j)
	var pts := 0.0
	var cats := {}
	for mv in cs.moveis:
		var d := Casa.movel(String(mv.id))
		pts += maxf(float(a.get("minimo_por_movel", 2)), float(d.get("preco", 0)) * float(a.get("por_preco", 0.012)))
		cats[String(d.get("categoria", ""))] = true
	pts += cats.size() * float(a.get("por_categoria", 6))
	var conj := {}  # conjunto -> peças colocadas (completo com conjunto_minimo, como no título Colecionador)
	for mv in cs.moveis:
		var cj := String(Casa.movel(String(mv.id)).get("conjunto", ""))
		if cj != "":
			conj[cj] = int(conj.get(cj, 0)) + 1
	for cj in conj:
		if int(conj[cj]) >= int(Casa.catalogo().get("conjunto_minimo", 5)):
			pts += float(a.get("por_conjunto", 25))
	return roundi(pts) + Casa.aconchego_do_bau(j)


## Nível do Aconchego (0 a 4) e o nome.
static func nivel_aconchego(j: Jogador) -> int:
	var p := aconchego(j)
	var n := 0
	var niveis: Array = cfg().aconchego.niveis
	for i in niveis.size():
		if p >= int(niveis[i][0]):
			n = i
	return n


static func nome_aconchego(n: int) -> String:
	return String(cfg().aconchego.niveis[clampi(n, 0, cfg().aconchego.niveis.size() - 1)][1])


## Pontos para o próximo nível de Aconchego (-1 no máximo).
static func proximo_aconchego(j: Jogador) -> int:
	var n := nivel_aconchego(j)
	var niveis: Array = cfg().aconchego.niveis
	return int(niveis[n + 1][0]) if n + 1 < niveis.size() else -1


# ================================================================ clima da casa

static func clima(j: Jogador) -> String:
	var c := String(Casa.estado(j).get("clima", "natural"))
	return c if cfg().climas.has(c) else "natural"


static func definir_clima(j: Jogador, c: String) -> void:
	if cfg().climas.has(c):
		Casa.estado(j)["clima"] = c


static func cor_clima(j: Jogador) -> Color:
	return Color(String(cfg().climas[clima(j)].cor))


# ================================================================ pet

static func pet(j: Jogador) -> Mistico:
	var uid := String(Casa.estado(j).get("pet", ""))
	if uid == "":
		return null
	for m in j.estabulo:
		if m.uid == uid:
			if m.uid in j.time_ids:  # foi para o time: deixa de ser o pet
				Casa.estado(j)["pet"] = ""
				return null
			return m
	Casa.estado(j)["pet"] = ""
	return null


## Escolhe o pet. Retorna "" ou o motivo de não poder.
static func escolher_pet(j: Jogador, m: Mistico) -> String:
	if m == null:
		return "Escolha uma criatura."
	if m.uid in j.time_ids:
		return "%s está no time. O pet mora em casa: tire do time primeiro." % m.nome_exibido()
	if Guilda.em_servico(j, m.uid):
		return "%s está num serviço da Guilda." % m.nome_exibido()
	if Ginasios.defendendo(j, m.uid):
		return "%s está defendendo um ginásio." % m.nome_exibido()
	Casa.estado(j)["pet"] = m.uid
	return ""


static func remover_pet(j: Jogador) -> void:
	Casa.estado(j)["pet"] = ""


static func afeto(j: Jogador, uid := "") -> int:
	var p := pet(j)
	if uid == "" and p:
		uid = p.uid
	return int(Casa.estado(j).get("pet_afeto", {}).get(uid, 0))


static func tipo_bonus(m: Mistico) -> Array:
	var b: Dictionary = cfg().pet.bonus
	var el := String(m.elementos[0]) if not m.elementos.is_empty() else "neutro"
	return b.get(el, b.neutro)


static func tem_cama_pet(j: Jogador) -> bool:
	return Oficina.tem(j, "cama_pet")


## Tamanho do bônus do pet (ex.: 0,08 = +8%).
static func valor_bonus(j: Jogador) -> float:
	var p := pet(j)
	if p == null:
		return 0.0
	var c: Dictionary = cfg().pet
	var v := float(c.base) * float(c.raridade.get(String(p.raridade), 1.0))
	v *= 1.0 + float(c.por_nivel_aconchego) * nivel_aconchego(j)
	v *= 1.0 + float(c.por_afeto) * afeto(j)
	if tem_cama_pet(j):
		v *= float(c.cama_pet)
	return v


## Multiplicador do bônus do pet para uma chave ("aco", "xp", "po", "ovos", "xp_mago"). 1,0 sem pet.
static func mult(j: Jogador, chave: String) -> float:
	var p := pet(j)
	if p == null or String(tipo_bonus(p)[0]) != chave:
		return 1.0
	return 1.0 + valor_bonus(j)


static func texto_bonus(j: Jogador) -> String:
	var p := pet(j)
	if p == null:
		return "Sem pet. Escolha uma criatura do estábulo para morar em casa."
	return "+%d%% %s" % [roundi(valor_bonus(j) * 100), String(tipo_bonus(p)[1])]


## Carinho: 1 por dia, sobe o afeto (até o máximo). Retorna o texto.
static func carinho(j: Jogador, agora: int) -> String:
	var p := pet(j)
	if p == null:
		return ""
	var cs := Casa.estado(j)
	if int(cs.get("pet_carinho", -1)) == dia(agora):
		return "%s já ganhou carinho hoje. ♥" % p.nome_exibido()
	cs["pet_carinho"] = dia(agora)
	if not cs.has("pet_afeto"):
		cs["pet_afeto"] = {}
	var a := mini(int(cs.pet_afeto.get(p.uid, 0)) + 1, int(cfg().pet.afeto_max))
	cs.pet_afeto[p.uid] = a
	return "%s adorou o carinho! Afeto %d/%d ♥" % [p.nome_exibido(), a, int(cfg().pet.afeto_max)]


static func pode_carinho(j: Jogador, agora: int) -> bool:
	return pet(j) != null and int(Casa.estado(j).get("pet_carinho", -1)) != dia(agora)


## Presente do dia ao chegar em casa. Retorna {item, qtd, texto} ou {}.
static func presente(j: Jogador, agora: int, rng: RandomNumberGenerator) -> Dictionary:
	var p := pet(j)
	var cs := Casa.estado(j)
	if p == null or int(cs.get("pet_presente", -1)) == dia(agora):
		return {}
	cs["pet_presente"] = dia(agora)
	var lista: Array = cfg().pet.presentes
	var soma := 0
	for e in lista:
		soma += int(e[3])
	var x := rng.randi_range(1, soma)
	var esc: Array = lista[0]
	for e in lista:
		x -= int(e[3])
		if x <= 0:
			esc = e
			break
	var qtd := rng.randi_range(int(esc[1]), int(esc[2]))
	var item := String(esc[0])
	var nome := "Aço Negro" if item == "aco" else String(Dados.itens.get(item, {}).get("nome", item))
	if item == "aco":
		j.inventario.aco_negro += qtd
	else:
		j.inventario.adicionar(item, qtd)
	return {"item": "aco_negro" if item == "aco" else item, "qtd": qtd, "texto": "%s trouxe um presente: %d %s!" % [p.nome_exibido(), qtd, nome]}
