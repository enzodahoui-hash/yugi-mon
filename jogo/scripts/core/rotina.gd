class_name Rotina
extends RefCounted
## Rotina do Mago (data/rotina.json): presente do dia com sequência de 7 dias, 3 desafios do dia
## e a primeira vitória do dia em dobro. Tudo fica em j.rotina (campo novo do save, vazio nos saves antigos):
## "dia_presente", "sequencia", "recorde", "presentes", "desafios" {dia, lista, completo}, "vitoria_dia".

static var _cfg: Dictionary = {}
static var fuso_s := -1  # segundos a somar ao relógio Unix para ter o dia local (testes põem 0)


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/rotina.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func agora() -> int:
	return int(Time.get_unix_time_from_system())


static func _fuso() -> int:
	if fuso_s < 0:
		fuso_s = int(Time.get_time_zone_from_system().get("bias", 0)) * 60 + 86400 * 2  # positivo: só somado
	return fuso_s


## O dia local (vira à meia-noite do computador).
static func dia(t: int) -> int:
	return int((t + _fuso()) / 86400)


## Segundos até virar o dia.
static func falta_para_amanha(t: int) -> int:
	return (dia(t) + 1) * 86400 - (t + _fuso())


static func estado(j: Jogador) -> Dictionary:
	var r := j.rotina
	for k in ["dia_presente", "vitoria_dia"]:
		if not r.has(k):
			r[k] = -1000
	for k in ["sequencia", "recorde", "presentes"]:
		if not r.has(k):
			r[k] = 0
	if not r.has("desafios"):
		r["desafios"] = {"dia": -1000, "lista": [], "completo": false}
	return r


# ================================================================ itens

## Dá um item da Rotina: "aco" é Aço Negro, "essencia" é Gema Arcana; o resto vai para a mochila.
static func dar(j: Jogador, item: String, qtd: int) -> void:
	if item == "aco":
		j.inventario.aco_negro += qtd
	elif item == "essencia":
		j.inventario.essencia_arcana += qtd
	elif item.begins_with("ovo_"):  # vai direto para a chocadeira, mesmo cheia (prêmio não se perde)
		for i in qtd:
			Ovos.adicionar(j, item.trim_prefix("ovo_"), true)
	elif item.begins_with("espirito_"):  # espíritos sorteados da raridade, direto na coleção
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Espiritos.ganhar_varios(j, item.trim_prefix("espirito_"), qtd, rng)
	elif item.begins_with("reliquia_"):
		var dado := RandomNumberGenerator.new()
		dado.randomize()
		Reliquias.ganhar_varias(j, item.trim_prefix("reliquia_"), qtd, dado)
	elif item.begins_with("armadura_"):
		var sorte := RandomNumberGenerator.new()
		sorte.randomize()
		for i in qtd:
			Armadura.receber(j, item, sorte)
	else:
		j.inventario.adicionar(item, qtd)


static func nome_item(item: String) -> String:
	if item == "aco":
		return "Aço Negro"
	if item == "essencia":
		return "Gema Arcana"
	if item.begins_with("ovo_"):
		return String(Ovos.info(item.trim_prefix("ovo_")).get("nome", "Ovo"))
	if item.begins_with("espirito_"):
		return "Espírito " + String(Espiritos.cfg().raridades.get(item.trim_prefix("espirito_"), {}).get("nome", ""))
	if item.begins_with("reliquia_"):
		return "Relíquia " + String(Reliquias.cfg().raridades.get(item.trim_prefix("reliquia_"), {}).get("nome", ""))
	if item.begins_with("armadura_"):
		return Armadura.nome(Armadura.do_item(item))
	return String(Dados.itens.get(item, {}).get("nome", item))


static func icone_item(item: String) -> String:
	if item == "aco":
		return "aco_negro"
	if item == "essencia":
		return "essencia_arcana"
	if item.begins_with("armadura_"):
		var p := Armadura.do_item(item)
		return Armadura.icone(p.peca, p.conj)
	return item


static func texto_itens(itens: Array) -> String:
	var p: Array = []
	for it in itens:
		p.append("%s %s" % [milhar(int(it[1])), plural(nome_item(String(it[0])), int(it[1]))])
	return ", ".join(p)


## 1234567 → "1.234.567".
static func milhar(n: int) -> String:
	var s := str(absi(n))
	var r := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			r += "."
		r += s[i]
	return ("-" if n < 0 else "") + r


## "Selo de Prata" → "Selos de Prata", "Baú Espiritual" → "Baús Espirituais" (só os nomes da Rotina).
static func plural(nome: String, qtd: int) -> String:
	if qtd <= 1:
		return nome
	for par in [["Espírito Incomum", "Espíritos Incomuns"], ["Espírito Raro", "Espíritos Raros"], ["Espírito Épico", "Espíritos Épicos"], ["Espírito Lendário", "Espíritos Lendários"], ["Relíquia Comum", "Relíquias Comuns"], ["Relíquia Rara", "Relíquias Raras"], ["Relíquia Épica", "Relíquias Épicas"], ["Relíquia Lendária", "Relíquias Lendárias"], ["Selo ", "Selos "], ["Baú Espiritual Dourado", "Baús Espirituais Dourados"], ["Baú Espiritual", "Baús Espirituais"], ["Baú Rúnico", "Baús Rúnicos"], ["Baú Estelar", "Baús Estelares"],
			["Baú ", "Baús "], ["Ovo ", "Ovos "], ["Incubadora ", "Incubadoras "], ["Envelope ", "Envelopes "], ["Gema Arcana", "Gemas Arcanas"], ["Lasca ", "Lascas "], ["Pena de Retorno", "Penas de Retorno"], ["Cajá Gêmeo", "Cajás Gêmeos"],
			["Pergaminho ", "Pergaminhos "], ["Vela ", "Velas "], ["Chá ", "Chás "], ["Cristal ", "Cristais "], ["Super Poção", "Super Poções"],
			["Pitanga Dourada", "Pitangas Douradas"], ["Jabuticaba Rúnica", "Jabuticabas Rúnicas"], ["Doce Universal", "Doces Universais"]]:
		if nome.begins_with(par[0]):
			return par[1] + nome.substr(String(par[0]).length())
	return nome


## conta(3, "Gema Arcana") → "3 Gemas Arcanas".
static func conta(qtd: int, nome: String) -> String:
	return "%s %s" % [milhar(qtd), plural(nome, qtd)]


static func tem_bau(j: Jogador) -> bool:
	return j.nivel >= int(cfg().get("nivel_bau", 20))


# ================================================================ presente do dia

static func presente_disponivel(j: Jogador, t: int) -> bool:
	return int(estado(j).dia_presente) != dia(t)


## A sequência ainda vale (o último presente foi hoje, ontem ou dentro da folga).
static func sequencia_viva(j: Jogador, t: int) -> bool:
	var r := estado(j)
	return dia(t) - int(r.dia_presente) <= 1 + int(cfg().get("folga_dias", 1))


## A sequência que aparece na tela (0 se quebrou).
static func sequencia(j: Jogador, t: int) -> int:
	return int(estado(j).sequencia) if sequencia_viva(j, t) else 0


## Casa do calendário (0 a 6) do presente de hoje: o que se pega agora, ou o que já se pegou hoje.
static func casa_hoje(j: Jogador, t: int) -> int:
	var s := sequencia(j, t)
	if presente_disponivel(j, t):
		s += 1
	return (maxi(s, 1) - 1) % 7


## Semanas completas antes da de agora (aumentam as quantidades).
static func semanas(j: Jogador, t: int) -> int:
	var s := sequencia(j, t)
	if presente_disponivel(j, t):
		s += 1
	return int((maxi(s, 1) - 1) / 7)


static func mult_semana(j: Jogador, t: int) -> float:
	return 1.0 + minf(float(cfg().bonus_semana) * semanas(j, t), float(cfg().bonus_semana_max))


## Os itens de uma casa do calendário, já com o bônus da semana.
static func itens_da_casa(j: Jogador, casa: int, t: int) -> Array:
	var d: Dictionary = cfg().presente[casa]
	var lista: Array = d.itens
	if d.has("com_nivel") and tem_bau(j):
		lista = lista + d.com_nivel
	var mult := mult_semana(j, t)
	var r: Array = []
	for it in lista:
		var q := int(it[1])
		if String(it[0]) in ["aco", "po_arcano"]:  # nos baús a semana aumenta o Aço de dentro
			q = roundi(q * mult)
		r.append([String(it[0]), q])
	return r


## A trilha dos 28 presentes: quantos já foram pegos nesta volta (0 a 27; faltar não apaga).
static func trilha_pos(j: Jogador) -> int:
	return int(estado(j).presentes) % 28


## Pega o presente de hoje. Retorna {casa, sequencia, itens, semana, recorde, trilha} ou {} se já pegou.
## 'trilha' é o prêmio extra dos presentes 7, 14, 21 e 28: {dia, itens} ou {}.
static func resgatar_presente(j: Jogador, t: int) -> Dictionary:
	if not presente_disponivel(j, t):
		return {}
	var r := estado(j)
	var casa := casa_hoje(j, t)
	var itens := itens_da_casa(j, casa, t)
	var nova := (int(r.sequencia) + 1) if sequencia_viva(j, t) else 1
	var semana := semanas(j, t)
	r.sequencia = nova
	r.dia_presente = dia(t)
	r.presentes = int(r.presentes) + 1
	var recorde := nova > int(r.recorde)
	r.recorde = maxi(int(r.recorde), nova)
	for it in itens:
		dar(j, String(it[0]), int(it[1]))
	var trilha := {}
	var n := (int(r.presentes) - 1) % 28 + 1
	for m in cfg().get("trilha", []):
		if int(m.dia) == n:
			trilha = {"dia": n, "itens": m.itens}
			for it in m.itens:
				dar(j, String(it[0]), int(it[1]))
	return {"casa": casa, "sequencia": nova, "itens": itens, "semana": semana, "recorde": recorde, "trilha": trilha}


# ================================================================ desafios do dia

## Os desafios de hoje (sorteia na primeira vez do dia, sempre os mesmos para o mesmo dia).
static func desafios(j: Jogador, t: int) -> Array:
	var r := estado(j)
	var dz: Dictionary = r.desafios
	if int(dz.dia) == dia(t) and not (dz.lista as Array).is_empty():
		return dz.lista
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [j.nome, dia(t)])
	var pool: Array = []
	for d in cfg().desafios.lista:
		if String(d.get("precisa", "")) == "ovos" and Ovos.lista(j).is_empty():
			continue  # sem ovo na chocadeira não dá para chocar hoje
		if String(d.get("precisa", "")) == "guilda" and not Guilda.estado(j).aberta:
			continue  # só para quem já visitou o Salão da Guilda
		if String(d.get("precisa", "")) in Oficios.TODOS and not Oficios.aberto(j, String(d.precisa)):
			continue  # desafio de um ofício que ainda não abriu
		pool.append(d)
	var lista: Array = []
	for i in mini(int(cfg().desafios.por_dia), pool.size()):
		var d: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var alvo := rng.randi_range(int(d.alvo[0]), int(d.alvo[1]))
		if alvo >= 100:
			alvo = int(alvo / 50) * 50
		elif alvo >= 20:
			alvo = int(alvo / 5) * 5
		lista.append({"id": String(d.id), "alvo": alvo, "base": int(j.diario.get(String(d.chave), 0)), "feito": false})
	r.desafios = {"dia": dia(t), "lista": lista, "completo": false}
	return lista


static func info_desafio(id: String) -> Dictionary:
	for d in cfg().desafios.lista:
		if String(d.id) == id:
			return d
	return {}


static func texto_desafio(d: Dictionary) -> String:
	return String(info_desafio(String(d.id)).texto) % int(d.alvo)


static func progresso(j: Jogador, d: Dictionary) -> int:
	var inf := info_desafio(String(d.id))
	if bool(d.get("feito", false)):
		return int(d.alvo)
	return clampi(int(j.diario.get(String(inf.get("chave", "")), 0)) - int(d.base), 0, int(d.alvo))


static func premio_desafio(d: Dictionary) -> Array:
	return info_desafio(String(d.id)).get("premio", [])


## O Baú do Dia. Com semanas completas na sequência, o Baú do Tesouro melhora.
static func premio_completo(j: Jogador, t := -1) -> Array:
	var r: Array = (cfg().desafios.completo if tem_bau(j) else cfg().desafios.completo_sem_bau).duplicate(true)
	var sem := semanas(j, agora() if t < 0 else t)
	for m in cfg().desafios.get("completo_semana", []):
		if sem >= int(m[0]):
			r[0][0] = String(m[1])
	return r


static func feitos(j: Jogador, t: int) -> int:
	var n := 0
	for d in desafios(j, t):
		if bool(d.feito):
			n += 1
	return n


## Confere os desafios: os que bateram o alvo dão o prêmio na hora. Retorna os novos
## [{texto, itens, completo}] (o último pode ser o bônus dos 3).
static func verificar(j: Jogador, t: int) -> Array:
	var novos: Array = []
	var lista := desafios(j, t)
	for d in lista:
		if not bool(d.feito) and progresso(j, d) >= int(d.alvo):
			d.feito = true
			j.diario["desafios_feitos"] = int(j.diario.get("desafios_feitos", 0)) + 1
			var p := premio_desafio(d)
			for it in p:
				dar(j, String(it[0]), int(it[1]))
			novos.append({"texto": texto_desafio(d), "itens": p, "completo": false})
	var dz: Dictionary = estado(j).desafios
	if not bool(dz.completo) and not lista.is_empty() and feitos(j, t) == lista.size():
		dz.completo = true
		var p := premio_completo(j, t)
		for it in p:
			dar(j, String(it[0]), int(it[1]))
		novos.append({"texto": "Os %d desafios do dia!" % lista.size(), "itens": p, "completo": true})
	return novos


# ================================================================ primeira vitória do dia

static func vitoria_disponivel(j: Jogador, t: int) -> bool:
	return int(estado(j).vitoria_dia) != dia(t)


## Usa a primeira vitória do dia: true só na primeira de cada dia.
static func usar_vitoria(j: Jogador, t: int) -> bool:
	if not vitoria_disponivel(j, t):
		return false
	estado(j).vitoria_dia = dia(t)
	return true


## Prêmio extra da primeira vitória do dia (entrega e devolve os itens).
static func premio_vitoria(j: Jogador) -> Array:
	var itens: Array = cfg().primeira_vitoria.get("itens", [])
	for it in itens:
		dar(j, String(it[0]), int(it[1]))
	return itens


## Há algo para pegar ou fazer hoje (bolinha no botão).
static func pendencias(j: Jogador, t: int) -> int:
	return (1 if presente_disponivel(j, t) else 0) + (desafios(j, t).size() - feitos(j, t))
