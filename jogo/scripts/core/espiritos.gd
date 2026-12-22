class_name Espiritos
extends RefCounted
## Espíritos (Fase N): companheiros que dão bônus passivos. Dados em data/espiritos.json.
## Save: Jogador.espiritos {id: {estrelas}} e Jogador.espiritos_equipados [ids].
## Bônus somam entre si (não multiplicam) e respeitam os tetos do JSON.
## Chaves de efeito: atk, def, hp (todas as criaturas), atk_tipo/def_tipo (só dos tipos do espírito),
## aco (Aço Negro da mineração), captura, xp (mago e criaturas), totem (itens extras), essencia,
## missao (Aço e Essência das missões), cintilante (chance de cintilante).

const NOMES_EFEITO := {
	"atk": "ataque de todas as criaturas", "def": "defesa de todas as criaturas", "hp": "vida de todas as criaturas",
	"aco": "Aço Negro na mineração", "captura": "chance de captura", "xp": "XP do mago e das criaturas",
	"totem": "chance de item extra nos totens", "essencia": "Essência Arcana ganha", "missao": "recompensa das missões",
	"cintilante": "chance de cintilante",
}
const NOMES_TIPO := {"fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "pedra": "Pedra", "vento": "Vento",
	"neve": "Neve", "pantano": "Pântano", "metal": "Metal", "eletrico": "Elétrico", "dragao": "Dragão",
	"inseto": "Inseto", "lutador": "Lutador"}
const ORDEM := ["incomum", "raro", "epico", "lendario"]


static func cfg() -> Dictionary:
	return Dados.espiritos


static func lista() -> Array:
	return cfg().get("espiritos", [])


static func dados(id: String) -> Dictionary:
	for e in lista():
		if String(e.id) == id:
			return e
	return {}


static func raridade(id: String) -> Dictionary:
	return cfg().raridades.get(String(dados(id).get("raridade", "incomum")), {})


static func cor(id: String) -> Color:
	return Color(String(raridade(id).get("cor", "#ffffff")))


static func estrelas(j: Jogador, id: String) -> int:
	return int(j.espiritos.get(id, {}).get("estrelas", 0))


## Quantos espaços de espírito o mago tem pelo nível.
static func espacos(j: Jogador) -> int:
	var n := 0
	for lv in cfg().espacos_por_nivel:
		if j.nivel >= int(lv):
			n += 1
	return n + int(Talentos.bonus(j, "espaco_espirito"))


static func nivel_do_espaco(i: int) -> int:
	var l: Array = cfg().espacos_por_nivel
	return int(l[i]) if i < l.size() else 999


## Valor de um efeito do espírito na estrela dada (cada estrela acima de 1 soma +25% do valor).
static func valor(id: String, chave: String, est: int) -> float:
	return float(dados(id).get("efeitos", {}).get(chave, 0.0)) * (1.0 + 0.25 * (maxi(1, est) - 1))


## Texto dos efeitos de um espírito numa estrela.
static func textos_efeitos(id: String, est: int) -> Array:
	var d := dados(id)
	var out: Array = []
	var tipos: Array = d.get("tipos", [])
	var nt := " e ".join(tipos.map(func(t): return String(NOMES_TIPO.get(t, t))))
	for k in d.get("efeitos", {}):
		var v := valor(id, k, est)
		if k == "atk_tipo":
			out.append("+%d%% ataque das criaturas %s" % [roundi(v * 100), nt])
		elif k == "def_tipo":
			out.append("+%d%% defesa das criaturas %s" % [roundi(v * 100), nt])
		else:
			out.append("+%d%% %s" % [roundi(v * 100), NOMES_EFEITO.get(k, k)])
	return out


# ================================================================ ganhar

## Dá um espírito. Se já tem, vira Pó Espiritual. Retorna o texto do que aconteceu.
static func ganhar(j: Jogador, id: String) -> String:
	var d := dados(id)
	if d.is_empty():
		return ""
	if j.espiritos.has(id):
		var po := int(raridade(id).get("duplicata_po", 10))
		j.inventario.adicionar("po_espiritual", po)
		return "Espírito repetido: %s virou %d de Pó Espiritual." % [d.nome, po]
	j.espiritos[id] = {"estrelas": 1, "reliquias": []}
	if j.espiritos_equipados.size() < espacos(j) and pode_equipar(j, id) == "":
		j.espiritos_equipados.append(id)
	return "Novo espírito: %s (%s)!" % [d.nome, raridade(id).nome]


## Sorteia um espírito de uma raridade (sem RNG: usa o rng passado).
static func sortear(raridade_id: String, rng: RandomNumberGenerator) -> String:
	var l := lista().filter(func(e): return String(e.raridade) == raridade_id)
	if l.is_empty():
		return ""
	return String(l[rng.randi_range(0, l.size() - 1)].id)


## Presente do Ozne no nível 15: o básico do elemento inicial. Retorna o texto (vazio se nada mudou).
static func verificar_presente(j: Jogador) -> String:
	if j.nivel < int(cfg().espacos_por_nivel[0]) or not j.espiritos.is_empty():
		return ""
	var id := ""
	for e in lista():
		if String(e.raridade) == "incomum" and j.elemento_inicial in e.tipos:
			id = String(e.id)
	if id == "":
		id = "fagulhim"
	return "Ozne: \"Ouça o sussurro do outro lado.\" " + ganhar(j, id)


## Sorteio de drop: chance de ganhar um espírito da raridade. Retorna o texto ou "".
static func tentar_drop(j: Jogador, chance: float, raridade_id: String, rng: RandomNumberGenerator) -> String:
	if j.nivel < int(cfg().espacos_por_nivel[0]) or rng.randf() >= chance:
		return ""
	return ganhar(j, sortear(raridade_id, rng))


# ================================================================ equipar e fortalecer

static func pode_equipar(j: Jogador, id: String) -> String:
	if not j.espiritos.has(id):
		return "Você ainda não tem este espírito."
	if id in j.espiritos_equipados:
		return "Já está equipado."
	if j.espiritos_equipados.size() >= espacos(j):
		return "Sem espaço livre. O próximo abre no nível %d." % nivel_do_espaco(espacos(j)) if espacos(j) < 6 else "Todos os espaços estão ocupados."
	if String(dados(id).raridade) == "lendario":
		for o in j.espiritos_equipados:
			if String(dados(o).get("raridade", "")) == "lendario":
				return "Só 1 lendário por vez."
	return ""


static func equipar(j: Jogador, id: String) -> String:
	var e := pode_equipar(j, id)
	if e == "":
		j.espiritos_equipados.append(id)
	return e


static func remover(j: Jogador, id: String) -> void:
	j.espiritos_equipados.erase(id)


## Custo da próxima estrela: {essencia, po} ou {} no máximo.
static func custo_estrela(j: Jogador, id: String) -> Dictionary:
	var est := estrelas(j, id)
	if est < 1 or est >= 5:
		return {}
	return {"essencia": int(cfg().custo_estrela.essencia[est - 1]), "po": int(cfg().custo_estrela.po[est - 1])}


static func fortalecer(j: Jogador, id: String) -> String:
	var c := custo_estrela(j, id)
	if c.is_empty():
		return "Já está no máximo (5 estrelas)." if j.espiritos.has(id) else "Você ainda não tem este espírito."
	if j.inventario.essencia_arcana < int(c.essencia):
		return "Falta Essência Arcana (%d/%d)." % [j.inventario.essencia_arcana, c.essencia]
	if j.inventario.quantidade("po_espiritual") < int(c.po):
		return "Falta Pó Espiritual (%d/%d)." % [j.inventario.quantidade("po_espiritual"), c.po]
	j.inventario.essencia_arcana -= int(c.essencia)
	j.inventario.remover("po_espiritual", int(c.po))
	j.espiritos[id].estrelas = estrelas(j, id) + 1
	return ""


# ================================================================ bônus

## Poder Espiritual: soma de todos os espíritos que o jogador tem (equipado vale o dobro).
static func poder(j: Jogador) -> int:
	var t := 0.0
	for id in j.espiritos:
		var p := float(raridade(id).get("poder", 100)) * (1.0 + 0.25 * (estrelas(j, id) - 1))
		t += p * (2.0 if id in j.espiritos_equipados else 1.0)
	return roundi(t)


## Bônus do Poder Espiritual em ataque, defesa e vida (+1% a cada 1.000, até o teto).
static func bonus_poder(j: Jogador) -> float:
	return minf(float(cfg().poder_teto), floorf(poder(j) / 1000.0) * float(cfg().poder_por_milhar))


## Soma de uma chave de efeito dos espíritos equipados (sem o Poder Espiritual), com teto.
static func bonus(j: Jogador, chave: String) -> float:
	var t := 0.0
	var me := mult_efeito(j)
	for id in j.espiritos_equipados:
		t += valor(id, chave, estrelas(j, id)) * me
		t += float(Reliquias.bonus_espirito(j, id).get(chave, 0.0))
	t += Talentos.bonus(j, chave)  # Árvore Arcana soma junto
	return minf(t, float(cfg().tetos.get(chave, 1.0)))


## Talentos do ramo Arcano aumentam o efeito dos espíritos (não das relíquias).
static func mult_efeito(j: Jogador) -> float:
	return 1.0 + Talentos.bonus(j, "espiritos")


static func _tipos_de(m: Mistico) -> Array:
	var t: Array = m.elementos.duplicate()
	var c := String(Dados.especies.get(m.especie_id, {}).get("classe", ""))
	if c != "":
		t.append(c)
	return t


## Bônus de batalha de uma criatura do jogador: {atk, def, hp} em fração.
static func bonus_criatura(j: Jogador, m: Mistico) -> Dictionary:
	var tipos := _tipos_de(m)
	var r := {"atk": Talentos.bonus(j, "atk"), "def": Talentos.bonus(j, "def"), "hp": Talentos.bonus(j, "hp")}
	var me := mult_efeito(j)
	for id in j.espiritos_equipados:
		var est := estrelas(j, id)
		var d := dados(id)
		r.atk += valor(id, "atk", est) * me
		r.def += valor(id, "def", est) * me
		r.hp += valor(id, "hp", est) * me
		for t in d.get("tipos", []):
			if t in tipos:
				r.atk += valor(id, "atk_tipo", est) * me
				r.def += valor(id, "def_tipo", est) * me
				break
		var rb := Reliquias.bonus_espirito(j, id)  # relíquias presas a este espírito
		r.atk += float(rb.get("atk", 0.0))
		r.def += float(rb.get("def", 0.0))
		r.hp += float(rb.get("hp", 0.0))
		var melhor := 0.0
		for t in rb.tipos:
			if t in tipos:
				melhor = maxf(melhor, float(rb.tipos[t]))
		r.atk += melhor
	var bp := bonus_poder(j) + Conquistas.bonus(j) + Atributos.bonus_criaturas(j)  # medalhas e Liderança
	for k in r:
		r[k] = minf(float(r[k]) + bp, float(cfg().tetos[k]))
	# o prato da Cozinha Arcana soma por fora do teto: é curto e vale para todo mundo
	r.atk += Cozinha.bonus_ataque(j, tipos)
	r.def += Cozinha.bonus(j, "def")
	r.hp += Cozinha.bonus(j, "hp")
	return r


## Multiplicador de um ganho (Aço, XP, essência, missão): 1 + bônus.
static func mult(j: Jogador, chave: String) -> float:
	return 1.0 + bonus(j, chave)
