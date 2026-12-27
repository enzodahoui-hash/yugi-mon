class_name Ovos
## Ovos e Incubadoras Rúnicas (data/ovos.json). O totem às vezes dá um ovo, e ele só choca dentro de uma
## incubadora, conforme a distância que o mago anda (na Vigília não conta). O mago tem 2 incubadoras fixas,
## que se enchem sozinhas com o ovo mais antigo; as outras chocam um ovo cada, compradas com Aço Negro ou
## ganhas em baús, e as coloridas cortam os passos (azul 20%, vermelha 40%, amarela 60%).
## Ao chocar: criatura nova (IV mínimo bom) e bastante fragmento da linha dela.
## Save: jogador.mundo.ovos = [{r, falta, total, inc}]; sem "inc" o ovo está guardado (saves antigos também).
## O ovo da Creche traz a linha certa e o IV herdado: {linha, iv, cint} (Creche.andar).

const ORDEM := ["comum", "incomum", "rara", "epica", "cintilante", "lendaria"]  # o cintilante só vem de prêmio (peso 0)
const INCUBADORAS := ["normal", "azul", "vermelha", "amarela"]  # as que se compram e gastam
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
		if x < 0.0:
			return r
	return "comum"


## Guarda um ovo (e já põe numa incubadora fixa livre). Retorna a raridade, ou "" se não cabe mais
## (prêmios entram mesmo assim).
static func adicionar(j: Jogador, raridade: String, premio := false) -> String:
	if (cheio(j) and not premio) or info(raridade).is_empty():
		return ""
	var d := float(info(raridade).distancia)
	lista(j).append({"r": raridade, "falta": d, "total": d})
	preencher(j)
	return raridade


## Chamado no giro do totem: chance de ganhar um ovo.
static func tentar_do_totem(j: Jogador, rng: RandomNumberGenerator) -> String:
	if cheio(j) or rng.randf() >= float(cfg().get("chance_totem", 0.3)):
		return ""
	return adicionar(j, sortear_raridade(rng))


# ---------------------------------------------------------------- incubadoras

static func incubadora(tipo: String) -> Dictionary:
	return cfg().get("incubadoras", {}).get(tipo, {})


static func item(tipo: String) -> String:
	return "incubadora_" + tipo


static func em(o: Dictionary) -> String:
	return String(o.get("inc", ""))


static func chocando(j: Jogador) -> Array:
	return lista(j).filter(func(o): return em(o) != "")


static func guardados(j: Jogador) -> Array:
	return lista(j).filter(func(o): return em(o) == "")


static func fixas_livres(j: Jogador) -> int:
	return maxi(0, int(cfg().get("fixas", 2)) - lista(j).filter(func(o): return em(o) == "fixa").size())


## Põe os ovos mais antigos nas incubadoras fixas livres (são do mago, não custam nada).
static func preencher(j: Jogador) -> void:
	var livres := fixas_livres(j)
	if livres == 0:
		return
	for o in lista(j):
		if em(o) == "":
			o["inc"] = "fixa"
			livres -= 1
			if livres == 0:
				return


## Quantos passos faltam de verdade, com o corte da incubadora e o bônus do pet de casa.
## `tipo` responde "e se eu puser naquela?".
static func passos(j: Jogador, o: Dictionary, tipo := "") -> int:
	var t := tipo if tipo != "" else em(o)
	return ceili(float(o.falta) * (1.0 - float(incubadora(t).get("reduz", 0.0))) * (1.0 - Armadura.bonus(j, "ovos")) / Lar.mult(j, "ovos") - 0.001)


## O ovo da incubadora fixa que sai se outro precisar do lugar: o que andou menos até agora.
static func fixo_a_trocar(j: Jogador) -> Dictionary:
	var pior := {}
	for o in lista(j):
		if em(o) == "fixa" and (pior.is_empty() or 1.0 - float(o.falta) / float(o.total) < 1.0 - float(pior.falta) / float(pior.total)):
			pior = o
	return pior


## Põe um ovo numa incubadora. Retorna "" ou o motivo de não dar. O que já andou continua valendo.
## Na fixa, sem lugar livre, troca com o ovo que andou menos. Numa comprada, gasta uma da mochila.
static func por(j: Jogador, o: Dictionary, tipo: String) -> String:
	var atual := em(o)
	if incubadora(tipo).is_empty():
		return "Incubadora desconhecida."
	if tipo == "fixa":
		if atual != "":
			return "Este ovo já está chocando."
		if fixas_livres(j) == 0:
			var sai := fixo_a_trocar(j)
			if not sai.is_empty():
				sai.erase("inc")
		o["inc"] = "fixa"
		return ""
	if atual != "" and atual != "fixa":
		return "Este ovo já está numa incubadora comprada."
	if atual == "fixa" and float(incubadora(tipo).reduz) <= 0.0 and guardados(j).is_empty():
		return "Não há outro ovo esperando: guarde esta para depois."
	if not j.inventario.remover(item(tipo)):
		return "Você não tem essa incubadora."
	o["inc"] = tipo
	preencher(j)  # se saiu da fixa, o próximo da fila entra
	return ""


static func comprar(j: Jogador, tipo: String) -> String:
	var preco := int(incubadora(tipo).get("preco", 0))
	if preco <= 0:
		return "Esta não está à venda."
	if j.inventario.aco_negro < preco:
		return "Faltam %s de Aço Negro." % Rotina.milhar(preco - j.inventario.aco_negro)
	j.inventario.aco_negro -= preco
	j.inventario.adicionar(item(tipo), 1)
	return ""


# ---------------------------------------------------------------- o que sai

## Espécies de uma raridade: de preferência início de linha (ninguém evolui para ela) e só com arte pronta.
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
		if String(e.get("raridade", "")) != raridade or e.has("festa") or e.get("so_saga", false):  # as da festa só saem do ovo dela; as de saga, da história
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


## Quem pode sair de um ovo: a lista própria dele (ovo de festa) ou as espécies da raridade sorteada.
static func especies_do_ovo(ovo: String, raridade: String) -> Array:
	var proprias: Array = (info(ovo).get("especies", {}) as Dictionary).get(raridade, [])
	return proprias.duplicate() if not proprias.is_empty() else especies_possiveis(raridade)


## Chance de cada raridade de criatura num ovo: {"epica": 0.65, "lendaria": 0.35}.
static func chances(raridade: String) -> Dictionary:
	return info(raridade).get("de", {raridade: 1.0})


## O mago andou `casas`: desconta dos ovos que estão em incubadoras. Devolve os que chocaram:
## [{raridade, mistico, fragmentos, nova}]. Os chocados já vão para o estábulo.
static func andar(j: Jogador, casas: float, rng: RandomNumberGenerator) -> Array:
	var ovos := lista(j)
	if ovos.is_empty():
		return []
	preencher(j)
	var chocados: Array = []
	for o in ovos:
		if em(o) != "":
			o.falta = maxf(0.0, float(o.falta) - casas / (1.0 - float(incubadora(em(o)).get("reduz", 0.0))))
	for i in range(ovos.size() - 1, -1, -1):
		if float(ovos[i].falta) <= 0.001:
			var o: Dictionary = ovos[i]
			ovos.remove_at(i)
			var res := chocar(j, String(o.r), rng, o)
			if not res.is_empty():
				chocados.append(res)
	if not chocados.is_empty():
		preencher(j)
	return chocados


# ---------------------------------------------------------------- um ovo só (o da Creche já sabe o que sai)

static func nome_de(o: Dictionary) -> String:
	return "Ovo de %s" % Dados.especies[String(o.linha)].nome if da_creche(o) else String(info(String(o.r)).get("nome", "Ovo"))


static func da_creche(o: Dictionary) -> bool:
	return o.has("linha") and Dados.especies.has(String(o.linha))


static func chances_de(o: Dictionary) -> Dictionary:
	return {String(o.r): 1.0} if da_creche(o) else chances(String(o.r))


static func especies_de(o: Dictionary, raridade: String) -> Array:
	return [String(o.linha)] if da_creche(o) else especies_do_ovo(String(o.r), raridade)


static func fragmentos_de(o: Dictionary) -> int:
	var n := int(info(String(o.r)).get("fragmentos", 20))
	return roundi(n * float(Creche.cfg().fragmentos)) if da_creche(o) else n


## `ovo`: o ovo guardado, quando existe. O da Creche nasce da linha dos pais, com o IV herdado.
static func chocar(j: Jogador, raridade: String, rng: RandomNumberGenerator, ovo := {}) -> Dictionary:
	var inf := info(raridade)
	var filhote := da_creche(ovo)
	var sai := raridade
	var x := rng.randf()
	for r in chances(raridade):
		x -= float(chances(raridade)[r])
		if x < 0.0:
			sai = String(r)
			break
	var possiveis := especies_do_ovo(raridade, sai)
	if possiveis.is_empty():
		possiveis = especies_possiveis("comum")
	if possiveis.is_empty():
		return {}
	var id: String = possiveis[rng.randi_range(0, possiveis.size() - 1)]
	var lo := int(inf.get("iv_min", cfg().get("iv_min", 8)))
	var iv := {"hp": rng.randi_range(lo, 15), "atk": rng.randi_range(lo, 15), "def": rng.randi_range(lo, 15)}
	var cint := Mistico.chance_cintilante(int(j.atributos.get("percepcao", 0))) * 2.0
	if filhote:
		id = String(ovo.linha)
		cint = maxf(cint, float(ovo.get("cint", 0.0)))
		for k in iv:
			iv[k] = clampi(int((ovo.get("iv", {}) as Dictionary).get(k, iv[k])), 0, 15)
	var nv := Progressao.nivel_chegada(id, "ovo", clampi(j.nivel, 3, 50))
	var m := Mistico.criar(id, nv, rng, iv)
	m.sortear_golpes(rng)
	m.sortear_sexo(rng)
	if bool(inf.get("cintilante", false)) or rng.randf() < cint:
		m.virar_cintilante(rng)
	var nova := ArteCriatura.estado_especie(j, id) != "capturada"
	j.adicionar_mistico(m, "Creche" if filhote else "Ovo")
	var frag := fragmentos_de(ovo if filhote else {"r": raridade})
	j.inventario.adicionar(Progressao.chave_fragmento(id), frag)
	j.diario["ovos_chocados"] = int(j.diario.get("ovos_chocados", 0)) + 1
	if filhote:
		j.diario["filhotes"] = int(j.diario.get("filhotes", 0)) + 1
	if raridade == "lendaria":
		j.diario["ovos_lendarios"] = int(j.diario.get("ovos_lendarios", 0)) + 1
	return {"raridade": raridade, "mistico": m, "fragmentos": frag + 3, "nova": nova, "filhote": filhote,
		"nome": nome_de(ovo if filhote else {"r": raridade})}
