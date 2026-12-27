class_name Espiritos
extends RefCounted
## Espíritos (Fase N): companheiros que dão bônus passivos. Dados em data/espiritos.json.
## Save: Jogador.espiritos {id: {estrelas, copias}} e Jogador.espiritos_equipados [ids].
## Espírito repetido vira cópia guardada: 4 do mesmo grau vão para a Fusão (`fundir`) e podem virar um mais raro.
## Bônus somam entre si (não multiplicam) e respeitam os tetos do JSON.
## Chaves de efeito: atk, def, hp (todas as criaturas), atk_tipo/def_tipo (só dos tipos do espírito),
## aco (Aço Negro da mineração), captura, xp (mago e criaturas), totem (itens extras), essencia,
## missao (Aço e Gemas das missões), cintilante (chance de cintilante).

const NOMES_EFEITO := {
	"atk": "ataque de todas as criaturas", "def": "defesa de todas as criaturas", "hp": "vida de todas as criaturas",
	"aco": "Aço Negro na mineração", "captura": "chance de captura", "xp": "XP do mago e das criaturas",
	"totem": "chance de item extra nos totens", "essencia": "Gemas Arcanas ganhas", "missao": "recompensa das missões",
	"cintilante": "chance de cintilante",
}
const NOMES_TIPO := {"fogo": "Fogo", "agua": "Água", "floresta": "Floresta", "pedra": "Pedra", "vento": "Vento",
	"neve": "Neve", "pantano": "Pântano", "metal": "Metal", "eletrico": "Elétrico", "fantasma": "Fantasma", "dragao": "Dragão",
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

## Dá um espírito. Se já tem, fica guardado para a Fusão. Retorna o texto do que aconteceu.
static func ganhar(j: Jogador, id: String) -> String:
	var d := dados(id)
	if d.is_empty():
		return ""
	if j.espiritos.has(id):
		j.espiritos[id]["copias"] = copias(j, id) + 1
		return "+1 %s (%s ×%d para a Fusão)" % [d.nome, raridade(id).nome, total_copias(j, String(d.raridade))]
	j.espiritos[id] = {"estrelas": 1, "copias": 0, "reliquias": []}
	if j.espiritos_equipados.size() < espacos(j) and pode_equipar(j, id) == "":
		j.espiritos_equipados.append(id)
	return "Novo espírito: %s (%s)!" % [d.nome, raridade(id).nome]


## Sorteia um espírito de uma raridade (sem RNG: usa o rng passado).
static func sortear(raridade_id: String, rng: RandomNumberGenerator) -> String:
	var l := lista().filter(func(e): return String(e.raridade) == raridade_id)
	if l.is_empty():
		return ""
	return String(l[rng.randi_range(0, l.size() - 1)].id)


## Dá `n` espíritos sorteados de uma raridade. Retorna {id: quantos}.
static func ganhar_varios(j: Jogador, raridade_id: String, n: int, rng: RandomNumberGenerator) -> Dictionary:
	var r := {}
	for i in n:
		var id := sortear(raridade_id, rng)
		if id != "":
			ganhar(j, id)
			r[id] = int(r.get(id, 0)) + 1
	return r


static func liberados(j: Jogador) -> bool:
	return j.nivel >= int(cfg().espacos_por_nivel[0])


## Sorteia os espíritos que uma atividade dá (espiritos.json → ganhos). Retorna o texto ou "".
## `mult` baixa a chance (a Vigília rende 1/4).
static func achar(j: Jogador, fonte: String, rng: RandomNumberGenerator, mult_chance := 1.0) -> String:
	if not liberados(j):
		return ""
	var textos: Array = []
	for g in cfg().ganhos.get(fonte, []):  # [raridade, chance, mínimo, máximo]
		if rng.randf() >= float(g[1]) * mult_chance:
			continue
		var veio := ganhar_varios(j, String(g[0]), rng.randi_range(int(g[2]), int(g[3])), rng)
		for id in veio:
			textos.append("+%d %s (espírito %s)" % [veio[id], dados(id).nome, String(raridade(id).nome).to_lower()])
	return ", ".join(textos)


## Espíritos e relíquias de uma atividade numa linha só, para não empilhar avisos.
static func achados(j: Jogador, fonte: String, rng: RandomNumberGenerator, mult_chance := 1.0, conjunto := "") -> String:
	var t := [achar(j, fonte, rng, mult_chance), Reliquias.achar(j, fonte, rng, mult_chance, conjunto)]
	return ", ".join(t.filter(func(x): return x != ""))


# ================================================================ fusão

static func copias(j: Jogador, id: String) -> int:
	return int(j.espiritos.get(id, {}).get("copias", 0))


static func total_copias(j: Jogador, raridade_id: String) -> int:
	var n := 0
	for id in j.espiritos:
		if String(dados(id).get("raridade", "")) == raridade_id:
			n += copias(j, id)
	return n


## Receita da raridade: {usa, vira, chance, promessa}.
static func receita(raridade_id: String) -> Dictionary:
	return cfg().fusao.get(raridade_id, {})


## Quantas fusões dá para fazer já.
static func fusoes_prontas(j: Jogador, raridade_id := "") -> int:
	var n := 0
	for r in ([raridade_id] if raridade_id != "" else ORDEM):
		n += total_copias(j, r) / maxi(1, int(receita(r).get("usa", 4)))
	return n


## Falhas seguidas que ainda faltam para a próxima fusão ser garantida (0 = a próxima é certa).
static func falta_promessa(j: Jogador, raridade_id: String) -> int:
	return maxi(0, int(receita(raridade_id).promessa) - int(j.mundo.get("promessa_fusao", {}).get(raridade_id, 0)))


## Escolhe as cópias sozinho: começa pelas que mais sobram.
static func escolher_copias(j: Jogador, raridade_id: String, ja: Array = []) -> Array:
	var r := ja.duplicate()
	var sobra := {}
	for id in j.espiritos:
		if String(dados(id).get("raridade", "")) == raridade_id:
			sobra[id] = copias(j, id) - ja.count(id)
	while r.size() < int(receita(raridade_id).usa):
		var melhor := ""
		for id in sobra:
			if int(sobra[id]) > 0 and (melhor == "" or int(sobra[id]) > int(sobra[melhor])):
				melhor = id
		if melhor == "":
			break
		r.append(melhor)
		sobra[melhor] = int(sobra[melhor]) - 1
	return r


## Consome as cópias e tenta um espírito do grau acima. Falhou: volta 1 do mesmo grau.
## Retorna {} se não pode, ou {sucesso, garantido, id, novo, raridade}.
static func fundir(j: Jogador, raridade_id: String, ids: Array, rng: RandomNumberGenerator) -> Dictionary:
	var rc := receita(raridade_id)
	if rc.is_empty() or ids.size() != int(rc.usa):
		return {}
	for id in ids:
		if String(dados(String(id)).get("raridade", "")) != raridade_id or copias(j, String(id)) < ids.count(id):
			return {}
	for id in ids:
		j.espiritos[id]["copias"] = copias(j, id) - 1
	if not j.mundo.has("promessa_fusao"):
		j.mundo["promessa_fusao"] = {}
	var garantido := falta_promessa(j, raridade_id) == 0
	var deu := garantido or rng.randf() < float(rc.chance)
	j.mundo.promessa_fusao[raridade_id] = 0 if deu else int(j.mundo.promessa_fusao.get(raridade_id, 0)) + 1
	var rar := String(rc.vira) if deu else raridade_id
	var id := ""
	if bool(rc.get("novo", false)):  # lendários repetidos chamam um que ainda falta
		var faltam := lista().filter(func(e): return String(e.raridade) == rar and not j.espiritos.has(String(e.id)))
		if not faltam.is_empty():
			id = String(faltam[rng.randi_range(0, faltam.size() - 1)].id)
	if id == "":
		id = sortear(rar, rng)
	var novo := not j.espiritos.has(id)
	ganhar(j, id)
	j.diario["fusoes"] = int(j.diario.get("fusoes", 0)) + 1
	return {"sucesso": deu, "garantido": garantido and float(rc.chance) < 1.0, "id": id, "novo": novo, "raridade": rar}


## Funde enquanto houver cópias da raridade. Retorna a lista de resultados.
static func fundir_tudo(j: Jogador, raridade_id: String, rng: RandomNumberGenerator, limite := 500) -> Array:
	var r: Array = []
	while r.size() < limite and total_copias(j, raridade_id) >= int(receita(raridade_id).usa):
		r.append(fundir(j, raridade_id, escolher_copias(j, raridade_id), rng))
	return r


## Desfaz cópias em Pó Espiritual (para subir estrelas). Retorna quanto Pó deu.
static func desfazer(j: Jogador, ids: Array) -> int:
	var po := 0
	for id in ids:
		if copias(j, id) > 0:
			j.espiritos[id]["copias"] = copias(j, id) - 1
			po += int(raridade(id).get("duplicata_po", 2))
	if po > 0:
		j.inventario.adicionar("po_espiritual", po)
	return po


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


## Quem pode sair para `id` entrar com os espaços cheios (lendário só troca com o lendário em uso).
static func podem_sair(j: Jogador, id: String) -> Array:
	if not j.espiritos.has(id) or id in j.espiritos_equipados:
		return []
	if String(dados(id).raridade) == "lendario":
		for o in j.espiritos_equipados:
			if String(dados(o).get("raridade", "")) == "lendario":
				return [o]
	return j.espiritos_equipados.duplicate() if j.espiritos_equipados.size() >= espacos(j) else []


## Troca direta: `entra` toma o espaço de `sai`. As relíquias ficam com cada espírito.
static func trocar(j: Jogador, entra: String, sai: String) -> bool:
	if not sai in podem_sair(j, entra):
		return false
	j.espiritos_equipados[j.espiritos_equipados.find(sai)] = entra
	return true


static func remover(j: Jogador, id: String) -> void:
	j.espiritos_equipados.erase(id)


# ================================================================ decks
# O deck em uso é sempre `espiritos_equipados`; os outros esperam em Jogador.mundo.decks_espirito = {ativo, lista}.
# As relíquias continuam presas a cada espírito, então vão junto na troca.

## Nome de cada deck e o que o botão "Montar sozinho" procura nele.
const DECKS := [
	["Luta", ["atk", "def", "hp", "atk_tipo", "def_tipo"]],
	["Mina", ["aco", "essencia"]],
	["Captura", ["captura", "cintilante", "totem"]],
	["XP", ["xp", "missao"]],
]


static func decks(j: Jogador) -> Dictionary:
	if not j.mundo.get("decks_espirito") is Dictionary:
		j.mundo["decks_espirito"] = {"ativo": 0, "lista": []}
	var d: Dictionary = j.mundo.decks_espirito
	d.ativo = clampi(int(d.ativo), 0, DECKS.size() - 1)  # o JSON devolve número quebrado
	while d.lista.size() < DECKS.size():
		d.lista.append([])
	d.lista[d.ativo] = j.espiritos_equipados.duplicate()
	return d


## Só o que o mago tem, cabe nos espaços e respeita 1 lendário.
static func _caber(j: Jogador, ids: Array) -> Array:
	var r: Array = []
	var lend := false
	for id in ids:
		var e_lend := String(dados(String(id)).get("raridade", "")) == "lendario"
		if r.size() < espacos(j) and j.espiritos.has(String(id)) and not String(id) in r and not (e_lend and lend):
			r.append(String(id))
			lend = lend or e_lend
	return r


static func usar_deck(j: Jogador, i: int) -> bool:
	var d := decks(j)
	if i == int(d.ativo) or i < 0 or i >= DECKS.size():
		return false
	d.ativo = i
	j.espiritos_equipados = _caber(j, d.lista[i])
	return true


## Os melhores espíritos para o deck: soma dos efeitos que ele procura; sobrando espaço, os mais fortes.
static func sugerir(j: Jogador, i: int) -> Array:
	var do_time: Array = []
	for m in j.time():
		do_time.append_array(_tipos_de(m))
	var nota := func(id: String) -> float:
		var n := 0.0
		for k in DECKS[i][1]:
			var v := valor(id, k, estrelas(j, id))
			if String(k).ends_with("_tipo"):  # vale conforme quantas criaturas do time são do tipo
				var quantas := 0
				for t in dados(id).get("tipos", []):
					quantas = maxi(quantas, do_time.count(t))
				v *= quantas / 3.0
			n += v
		return n + float(raridade(id).get("poder", 100)) * estrelas(j, id) / 10000000.0
	var ids := j.espiritos.keys()
	ids.sort_custom(func(a, b): return nota.call(String(a)) > nota.call(String(b)))
	return _caber(j, ids)


static func montar_deck(j: Jogador) -> void:
	j.espiritos_equipados = sugerir(j, int(decks(j).ativo))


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
		return "Faltam Gemas Arcanas (%d/%d)." % [j.inventario.essencia_arcana, c.essencia]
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


## Tira o bônus de batalha: ele é posto no começo da luta (selvagem e raid) e não pode sobrar para a próxima.
static func limpar_bonus(time: Array) -> void:
	for m in time:
		m.bonus_esp = {}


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
	# a armadura do mago também: até +10%, e só aqui (duelo contra mago não passa por esta função)
	var arm := Armadura.bonus_luta(j, tipos)
	for k in arm:
		r[k] += float(arm[k])
	return r


## Multiplicador de um ganho (Aço, XP, essência, missão): 1 + bônus.
static func mult(j: Jogador, chave: String) -> float:
	return 1.0 + bonus(j, chave)
