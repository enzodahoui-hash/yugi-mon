class_name Cronica
extends RefCounted
## A Crônica: a história principal em capítulos (um por reino, em qualquer ordem) e as histórias dos moradores.
## Texto e passos em data/cronica.json. Aqui ficam o estado no save, o avanço e os prêmios; o que aparece no
## mundo é de ui/cronica_ui.gd e o Livro de Missões é ui/tela_missoes.gd.
## Save: j.mundo.cronica = {id: {passo, prog, vistos, fim, num}} e j.mundo.cronica_paginas = [ids na ordem de término].

const PREFIXO := "cron:"  # id de uma história na lista de missões (seguir, "Ir até lá")
const ROMANOS := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

static var _dados: Dictionary = {}
static var _por_id: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/cronica.json"))
		_dados = d if d is Dictionary else {"paginas": [], "historias": []}
		_dados.historias.append_array(Sagas.dados().historias)
		_por_id = {}
		for h in _dados.historias:
			_por_id[String(h.id)] = h
	return _dados


static func def(id: String) -> Dictionary:
	dados()
	return _por_id.get(id, {})


## Ids das histórias do tipo ("cronica" ou "lado"), na ordem do arquivo.
static func ids(tipo: String) -> Array:
	return dados().historias.filter(func(h): return h.tipo == tipo).map(func(h): return String(h.id))


static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.get("cronica") is Dictionary:
		j.mundo["cronica"] = {}
	return j.mundo.cronica


static func paginas(j: Jogador) -> Array:
	if not j.mundo.get("cronica_paginas") is Array:
		j.mundo["cronica_paginas"] = []
	return j.mundo.cronica_paginas


static func ativa(j: Jogador, id: String) -> bool:
	var e: Dictionary = estado(j).get(id, {})
	return not e.is_empty() and not bool(e.get("fim", false)) and not def(id).is_empty()


static func concluida(j: Jogador, id: String) -> bool:
	return bool((estado(j).get(id, {}) as Dictionary).get("fim", false))


## Ids em andamento: os capítulos vêm antes das histórias dos moradores.
static func ativas(j: Jogador) -> Array:
	var r: Array = []
	for h in dados().historias:
		if ativa(j, String(h.id)):
			r.append(String(h.id))
	return r


static func quantas(j: Jogador, tipo: String) -> int:
	return ids(tipo).filter(func(id): return concluida(j, id)).size()


## Pode começar agora? Prólogo: depois da 1ª captura. Capítulos: depois do prólogo. Final: com as 7 páginas.
static func liberada(j: Jogador, id: String) -> bool:
	var h := def(id)
	if h.is_empty() or estado(j).has(id):
		return false
	var primeira := String((j.missoes.get("m01_primeira_captura", {}) as Dictionary).get("estado", "")) == "concluida"
	if not primeira:
		return false
	if String(h.tipo) == "lado":
		return true
	if String(h.tipo) == "saga":
		return j.nivel >= int(h.nivel)
	var ab: Dictionary = h.get("abre", {})
	if ab.has("missao"):
		return String((j.missoes.get(ab.missao, {}) as Dictionary).get("estado", "")) == "concluida"
	if ab.has("paginas"):
		return paginas(j).size() >= int(ab.paginas)
	return concluida(j, "cap_ozne")


static func comecar(j: Jogador, id: String) -> bool:
	if not liberada(j, id):
		return false
	var e := {"passo": 0, "prog": 0, "vistos": [], "fim": false, "num": 0}
	if bool(def(id).get("pagina", String(def(id).tipo) == "cronica")):
		var maior := 0
		for k in estado(j):
			maior = maxi(maior, int((estado(j)[k] as Dictionary).get("num", 0)))
		e.num = maior + 1
	estado(j)[id] = e
	return true


## "Prólogo", "Capítulo III", "Capítulo final" ou "História de morador".
static func rotulo(j: Jogador, id: String) -> String:
	if String(def(id).get("tipo", "")) == "lado":
		return "História de morador"
	if String(def(id).get("tipo", "")) == "saga":
		return "Saga"
	if id == "cap_ozne":
		return "Prólogo"
	if id == "cap_final":
		return "Capítulo final"
	var n := int((estado(j).get(id, {}) as Dictionary).get("num", 0))
	return "Capítulo %s" % ROMANOS[clampi(n, 0, 8)] if n > 0 else "Capítulo"


static func mapa_de(id: String) -> String:
	return "reino_" + String(def(id).get("reino", "inicial"))


static func nome_reino(id: String) -> String:
	var r := String(def(id).get("reino", "inicial"))
	return "Cidade de Ozne" if r == "inicial" else String(Dados.reinos.reinos[r].nome)


static func passo(j: Jogador, id: String) -> Dictionary:
	if not ativa(j, id):
		return {}
	var ps: Array = def(id).passos
	var i := int(estado(j)[id].passo)
	return ps[i] if i < ps.size() else {}


## Quanto falta no passo de agora: [feito, total]. Total 0 = passo sem conta.
static func progresso(j: Jogador, id: String) -> Array:
	var p := passo(j, id)
	if p.is_empty():
		return [0, 0]
	var e: Dictionary = estado(j)[id]
	match String(p.tipo):
		"pistas":
			return [(e.vistos as Array).size(), (p.pistas as Array).size()]
		"perseguir":
			return [int(e.prog), (p.pontos as Array).size()]
		"corrida":
			return [int(e.prog), int(p.n)]
		"juntos":
			return Sagas.progresso(j, id, p, int(e.prog))
		"fazer":
			return [int(e.prog), int(p.objetivo.quantidade)] if int(p.objetivo.quantidade) > 1 else [0, 0]
		"entregar":
			var tem := 0
			var tot := 0
			for it in p.itens:
				tot += int(p.itens[it])
				tem += mini(int(p.itens[it]), j.inventario.quantidade(it))
			return [tem, tot]
	return [0, 0]


# ================================================================ quem fala

## Nome de quem o roteiro chama de "p1", "n:Lia", "EU" ou pelo próprio nome.
static func nome_de(j: Jogador, id: String, quem: String) -> String:
	if quem == "EU":
		return j.nome
	if quem.begins_with("n:"):
		return quem.substr(2)
	if quem.length() <= 3 and quem.begins_with("p") and quem.substr(1).is_valid_int():
		return String(Falas.pessoa("%s:%s" % [def(id).reino, quem]).get("nome", quem))
	return quem


## Falas do roteiro no formato da caixa de diálogo do mundo.
static func linhas(j: Jogador, id: String, falas: Array) -> Array:
	var r: Array = []
	for f in falas:
		if f is Array:
			r.append("{%s}%s: \"%s\"" % [f[1], nome_de(j, id, String(f[0])), String(f[2]).replace("{nome}", j.nome)])
		else:
			r.append("{narra}" + String(f).replace("{nome}", j.nome))
	return r


# ================================================================ avanço

## Itens que o passo "entregar" pede estão todos na mochila?
static func tem_itens(j: Jogador, p: Dictionary) -> bool:
	for it in p.get("itens", {}):
		if j.inventario.quantidade(it) < int(p.itens[it]):
			return false
	return true


static func gastar_itens(j: Jogador, p: Dictionary) -> void:
	for it in p.get("itens", {}):
		j.inventario.remover(it, int(p.itens[it]))


## Marca a pista `i`. true = era a última.
static func ver_pista(j: Jogador, id: String, i: int) -> bool:
	var e: Dictionary = estado(j)[id]
	var vistos: Array = (e.vistos as Array).map(func(x): return int(x))
	if not i in vistos:
		vistos.append(i)
	e.vistos = vistos
	return vistos.size() >= (passo(j, id).pistas as Array).size()


## Fecha o passo de agora. Devolve {fim, aco, xp, itens: [[item, qtd]], pagina: 0..7}.
static func avancar(j: Jogador, id: String) -> Dictionary:
	var h := def(id)
	var e: Dictionary = estado(j)[id]
	var feito: Dictionary = h.passos[int(e.passo)]
	e.passo = int(e.passo) + 1
	e.prog = 0
	e.vistos = []
	e.erase("quedas")
	e.erase("tent")
	var r := {"fim": int(e.passo) >= (h.passos as Array).size(), "aco": 0, "xp": 0, "itens": [], "pagina": 0, "frag": 0}
	if feito.has("frag"):  # sagas: fragmentos da própria criatura
		r.frag = int(feito.frag)
		j.inventario.adicionar(Progressao.chave_fragmento(String(h.criatura)), r.frag)
	for it in feito.get("ganha", []):
		Rotina.dar(j, String(it[0]), int(it[1]))
	if r.fim:
		e.fim = true
		var pr: Dictionary = h.premio
		r.aco = int(pr.aco) + int(pr.aco_nivel) * j.nivel
		r.xp = int(pr.xp_mago)
		r.itens = pr.itens
		r["mistica"] = Talentos.premiar(j, "capitulo" if String(h.tipo) == "cronica" else "missao")
		j.diario.missoes_concluidas += 1
		if bool(h.get("pagina", String(h.tipo) == "cronica")):
			paginas(j).append(id)
			r.pagina = paginas(j).size()
	else:
		var grande := String(h.tipo) == "cronica"
		r.aco = (40 if grande else 25) + (3 if grande else 2) * j.nivel
		r.xp = 40 if grande else 25
	j.inventario.aco_negro += int(r.aco)
	for it in r.itens:
		Rotina.dar(j, String(it[0]), int(it[1]))
	Colecao.dar_xp_mago(j, int(r.xp))
	return r


## Chamado por Missoes.registrar: capturar, vencer, coletar e minerar também contam para a história.
## Devolve os ids em que o passo terminou.
static func registrar(j: Jogador, tipo: String, qtd: int, elementos: Array) -> Array:
	var r: Array = []
	for id in ativas(j):
		var p := passo(j, id)
		if String(p.get("tipo", "")) != "fazer" or String(p.objetivo.tipo) != tipo:
			continue
		if p.objetivo.has("elemento") and not p.objetivo.elemento in elementos:
			continue
		var e: Dictionary = estado(j)[id]
		var vale := qtd
		if p.objetivo.has("limpa") and Sagas.luta_limpa:
			vale = qtd * int(p.objetivo.limpa)
			Missoes.avisos.append("Luta limpa! Valeu por %d na saga." % vale)
		e.prog = int(e.prog) + vale
		if int(e.prog) >= int(p.objetivo.quantidade):
			fechar_sozinho(j, id)
			r.append(id)
	return r


## Fecha um passo que não termina numa conversa (vitórias, casas andadas) e avisa na tela.
static func fechar_sozinho(j: Jogador, id: String) -> void:
	var p := passo(j, id)
	avancar(j, id)
	var ganho := Sagas.texto_ganho(id, p)
	if ganho != "":
		Missoes.avisos.append("Passo da saga feito!  +" + ganho)
	Missoes.avisos.append("%s: %s" % [def(id).nome, passo(j, id).get("texto", "capítulo concluído!")])


## O passo que espera a vitória na torre: vale também para quem já venceu Ozne antes.
static func conferir_final(j: Jogador) -> void:
	if Final.vencida(j):
		registrar(j, "final", 1, [])


## Texto de uma página (1..7), na ordem em que o jogador achou.
static func texto_pagina(n: int) -> String:
	var l: Array = dados().paginas
	return String(l[n - 1]) if n >= 1 and n <= l.size() else ""


# ================================================================ duelos

## Time do agente do Eclipse: bichos do reino, evoluídos conforme o nível.
static func especies_do_duelo(reino: String, nivel: int) -> Array:
	var tipo := "pantano" if reino == "inicial" else reino
	var rar: Array = ["comum"] if nivel < 12 else (["comum", "incomum"] if nivel < 25 else ["incomum", "rara"])
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.elementos[0]) == tipo and String(e.raridade) in rar and not e.has("festa") and not e.has("filhote"):
			r.append(id)
	r.sort()
	return r
