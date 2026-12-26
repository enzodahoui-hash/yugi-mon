class_name Falas
extends RefCounted
## Conversa dos moradores. Cada pessoa tem nome e uma pequena história em data/conversas.json, contada aos poucos
## (uma fala por conversa). Entre um pedaço e outro ela reage ao que o mago fez: companheiro, time machucado, festa,
## contrato da Guilda, insígnia... Quando a história acaba, sobram as falas do papel e as dicas do reino
## (data/falas_npc.json, gerado por ferramentas/gerar_mapas_reinos.py). Nada se repete nas últimas RECENTES falas.

const RECENTES := 40
const SO_CRIANCA := ["crianca"]

static var t_hora := -1  # testes: hora fixa (0 a 23)
static var _dados: Dictionary = {}
static var _conv: Dictionary = {}
static var _ultima: Dictionary = {}  # chave do morador -> última fala (só nesta sessão)
static var _recentes: Array = []  # hashes das últimas falas ouvidas, de qualquer pessoa


static func _ler(caminho: String) -> Dictionary:
	var txt := FileAccess.get_file_as_string(caminho)
	var d = JSON.parse_string(txt) if txt != "" else {}
	return d if d is Dictionary else {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = _ler("res://data/falas_npc.json")
	return _dados


static func conversas() -> Dictionary:
	if _conv.is_empty():
		_conv = _ler("res://data/conversas.json")
	return _conv


## Quem é a pessoa "fogo:p3" (nome, falas, pede, agradece), ou {}.
static func pessoa(id: String) -> Dictionary:
	var p := id.split(":")
	return (conversas().get("gente", {}).get(p[0], {}) as Dictionary).get(p[1], {}) if p.size() == 2 else {}


## Todas as falas possíveis de um papel num reino (as do reino, as gerais do papel e as dicas).
static func opcoes(reino: String, papel: String) -> Array:
	var d := dados()
	var c := conversas()
	var r: Array = []
	r.append_array(d.get(reino, {}).get(papel, []))
	r.append_array(d.get("geral", {}).get(papel, []))
	r.append_array(c.get("papel", {}).get(papel, []))
	if papel in ["morador", "viajante", "guarda", "comerciante", "artesao", "anfitriao"]:
		r.append_array(d.get(reino, {}).get("dicas", []))
		r.append_array(c.get("dicas", []))
	if r.is_empty():
		r = ["Que dia bonito, não acha?"]
	return r


## Escolhe uma fala que ninguém disse há pouco e que não seja a última desta pessoa.
static func _escolher(ops: Array, chave: String, rng: RandomNumberGenerator):
	var novas := ops.filter(func(o): return not hash(o) in _recentes and _ultima.get(chave, 0) != hash(o))
	if novas.is_empty():
		novas = ops.filter(func(o): return _ultima.get(chave, 0) != hash(o))
	if novas.is_empty():
		novas = ops
	return novas[rng.randi_range(0, novas.size() - 1)]


static func _marcar(fala, chave: String) -> void:
	_ultima[chave] = hash(fala)
	_recentes.append(hash(fala))
	if _recentes.size() > RECENTES:
		_recentes.pop_front()


## '{feliz}texto' -> '{feliz}Nome: "texto"'
static func montar(nome: String, texto: String) -> String:
	var exp := ""
	if texto.begins_with("{") and texto.find("}") > 0:
		exp = texto.substr(0, texto.find("}") + 1)
		texto = texto.substr(exp.length())
	return "%s%s: \"%s\"" % [exp, nome, texto]


## Uma fala do papel, nunca igual à anterior do mesmo morador. Formato do diálogo: 'Nome: "texto"'.
static func sortear(reino: String, papel: String, chave: String, nome: String, rng: RandomNumberGenerator) -> String:
	var f = _escolher(opcoes(reino, papel), chave, rng)
	_marcar(f, chave)
	return montar(nome, String(f))


# ================================================================ o que está acontecendo com o mago

static func hora() -> int:
	return t_hora if t_hora >= 0 else int(Time.get_time_dict_from_system().hour)


## Tudo que as reações podem perguntar (chaves do "se" em conversas.json) e os textos que elas usam.
static func fatos(j: Jogador, mapa: Mapa) -> Dictionary:
	var tema := mapa.tema
	var time := j.time()
	var comp := j.buscar(j.companheiro_uid)
	var tipo := Eventos.tipo_do_dia()
	var contrato := Guilda.ativo(j)
	var posto := Guilda.posto(j) if j.mundo.get("guilda", null) is Dictionary else 0
	var falta := 999999
	for o in Ovos.chocando(j):
		falta = mini(falta, Ovos.passos(j, o))
	var lendarias := 0
	for id in j.diario.get("especies_capturadas", {}):
		if String(Dados.especies.get(id, {}).get("raridade", "")) in Dados.LENDARIAS:
			lendarias += 1
	var f := {
		"noite": hora() >= 19 or hora() < 5, "manha": hora() >= 5 and hora() < 10,
		"evento": Eventos.ativo(), "tipo_dia": tipo != "",
		"comp": comp != null, "comp_cintilante": comp != null and comp.cintilante, "comp_elem": comp.elementos if comp else [],
		"ferido": time.any(func(x): return x.hp <= 0),
		"sem_selo": Captura.total_de_selos(j) <= 0,
		"ovo": falta < 999999, "ovo_quase": falta <= 60,
		"nivel": j.nivel, "insignia_aqui": tema != "" and tema in j.insignias, "sem_insignia_aqui": tema != "" and not tema in j.insignias,
		"liga_aqui": bool((j.liga.get(tema, {}) as Dictionary).get("vencida", false)),
		"seq": Sequencia.atual(j), "lendaria": lendarias > 0, "cintilante": not (j.diario.get("cintilantes_capturados", {}) as Dictionary).is_empty(),
		"posto": posto, "contrato_aqui": not contrato.is_empty() and String(contrato.mapa) == mapa.id,
		"procurado_feito": int(j.diario.get("contratos_guilda", 0)) >= 3,
		"fenda_aqui": not Raids.fendas_de(j, mapa.id).is_empty(), "final": Final.vencida(j), "aprendiz": not j.aprendizes.is_empty(),
		"casa": Casa.nivel(j), "capturas": int(j.diario.get("capturas", 0)), "titulo": Conquistas.titulo(j) != "",
	}
	f["textos"] = {
		"nome": j.nome, "comp": comp.nome_exibido() if comp else "", "especie": comp.nome if comp else "",
		"COMP": comp.nome_exibido().to_upper() if comp else "", "nivel": str(j.nivel),
		"tipo": String(Dados.elementos.get(tipo, {}).get("nome", tipo.capitalize())) if tipo != "" else "",
		"cidade": String(Dados.reinos.reinos.get(tema, {}).get("capital", "Ozne")),
		"alcunha": String(contrato.get("alcunha", "")), "zona": String(contrato.get("zona", "")), "seq": str(f.seq),
		"posto": String(Guilda.info_posto(posto).get("nome", "")), "titulo": Conquistas.titulo(j),
		"contratos": str(int(j.diario.get("contratos_guilda", 0))),
	}
	return f


static func vale(se: Dictionary, f: Dictionary, papel: String, nome: String) -> bool:
	if se.has("quem"):
		if not nome in se.quem:
			return false
	elif se.has("papeis"):
		if not papel in se.papeis:
			return false
	elif papel in SO_CRIANCA:  # criança só diz o que foi escrito para criança
		return false
	for k in se:
		var v = se[k]
		match String(k):
			"quem", "papeis":
				pass
			"festa":  # a fala é de uma festa só: "inverno", "pipas"...
				if Festas.ativa() != String(v):
					return false
			"nivel_min":
				if int(f.nivel) < int(v):
					return false
			"nivel_max":
				if int(f.nivel) > int(v):
					return false
			"sequencia":
				if int(f.seq) < int(v):
					return false
			"posto_min":
				if int(f.posto) < int(v):
					return false
			"casa_min":
				if int(f.casa) < int(v):
					return false
			"capturas_min":
				if int(f.capturas) < int(v):
					return false
			"comp_elem":
				if not v in f.comp_elem:
					return false
			"evento":
				if f.evento != v:
					return false
			_:
				if not f.has(k):
					push_warning("Fala com condição desconhecida: %s" % k)
					return false
				if bool(f[k]) != bool(v):
					return false
	return true


## Reações que cabem agora: [{fala, peso}]. `propria`: só as escritas para esta pessoa.
static func reacoes(f: Dictionary, papel: String, nome: String, propria := false) -> Array:
	var r: Array = []
	for x in conversas().get("reacoes", []):
		if propria and not (x.se as Dictionary).has("quem"):
			continue
		if vale(x.se, f, papel, nome):
			for t in x.falas:
				r.append({"fala": t, "peso": int(x.get("peso", 1))})
	return r


static func _reagir(r: Array, rng: RandomNumberGenerator) -> String:
	var novas := r.filter(func(x): return not hash(x.fala) in _recentes)
	var total := 0
	for x in novas:
		total += int(x.peso)
	if total <= 0:
		return ""
	var n := rng.randi_range(1, total)
	for x in novas:
		n -= int(x.peso)
		if n <= 0:
			return String(x.fala)
	return ""


# ================================================================ a conversa

## Até onde a pessoa já contou a história dela: {id: quantas falas}. Vai no save, dentro de mundo.
static func _contadas(j: Jogador) -> Dictionary:
	if not (j.mundo.get("conversas", null) is Dictionary):
		j.mundo["conversas"] = {}
	return j.mundo.conversas


static func conhecidos(j: Jogador) -> int:
	return (j.mundo.conversas as Dictionary).size() if j.mundo.get("conversas", null) is Dictionary else 0


static func ja_conhece(j: Jogador, id: String) -> bool:
	return j.mundo.get("conversas", null) is Dictionary and j.mundo.conversas.has(id)


## A pessoa já conversou com o mago pela Crônica: não se apresenta de novo na conversa comum.
## `quem` é o do passo: "p7" (morador do reino) ou o nome de alguém com história fixa.
static func apresentar(j: Jogador, mapa_id: String, reino: String, quem: String) -> void:
	var id := ""
	if not pessoa("%s:%s" % [reino, quem]).is_empty():
		id = "%s:%s" % [reino, quem]
	elif (conversas().get("fixos", {}) as Dictionary).has(quem.trim_prefix("n:")):
		id = mapa_id + "/" + quem.trim_prefix("n:")
	if id != "" and not ja_conhece(j, id):
		_contadas(j)[id] = 1


## O que o morador `n` (npc ou passeio do mapa) diz agora: linhas prontas para o diálogo.
static func conversar(j: Jogador, mapa: Mapa, n: Dictionary, chave: String, rng: RandomNumberGenerator) -> Array:
	var nome := String(n.get("nome", "Morador"))
	var fixas: Array = n.get("falas", [])
	var papel := String(n.get("papel", ""))
	var id := String(n.get("pessoa", ""))
	var historia: Array = []
	var com_voz := false  # personagem da trama: só diz o que foi escrito para ele
	if id != "":
		historia = pessoa(id).get("falas", [])
	elif not fixas.is_empty():
		var fx: Dictionary = conversas().get("fixos", {}).get(nome, {}) if mapa.exterior else {}
		if fx.is_empty():
			if papel == "" and nome in ["Aluno", "Aluna"] and ja_conhece(j, mapa.id + "/" + chave):
				papel = "aluno"
			if papel == "":
				if nome in ["Aluno", "Aluna"]:
					_contadas(j)[mapa.id + "/" + chave] = 1
				return fixas
			return [sortear(mapa.tema, papel, mapa.id + "/" + chave, nome, rng)] if rng.randf() < 0.75 else fixas
		id = mapa.id + "/" + nome
		papel = String(fx.papel)
		historia = [fixas] + (fx.falas as Array)
		com_voz = papel == "aluno" or nome == "Guardiã do Portão"
	else:
		return [sortear(mapa.tema, papel if papel != "" else "morador", mapa.id + "/" + chave, nome, rng)]
	var contadas := _contadas(j)
	var h := int(contadas.get(id, 0))
	var fala = null
	if h == 0:  # a primeira conversa apresenta a pessoa
		fala = historia[0] if not historia.is_empty() else null
		contadas[id] = 1
	else:
		var f := fatos(j, mapa)
		var r := reacoes(f, papel, nome, com_voz)
		var urgentes := r.filter(func(x): return int(x.peso) >= 3)
		var t := ""
		if not urgentes.is_empty() and rng.randf() < 0.6:
			t = _reagir(urgentes, rng)
		if t == "" and h < historia.size() and rng.randf() < 0.6:
			fala = historia[h]
			contadas[id] = h + 1
		elif t == "" and rng.randf() < 0.55:
			t = _reagir(r, rng)
		if t != "":
			_marcar(t, id)
			return [montar(nome, t.format(f.textos))]  # troca antes de montar: a fala pode começar com {comp}
	if fala == null:
		var ops: Array = [] if com_voz else opcoes(mapa.tema, papel)
		if com_voz or h >= historia.size():  # já contou tudo: as histórias voltam de vez em quando
			ops = ops + historia
		fala = _escolher(ops, id, rng)
	_marcar(fala, id)
	return fala if fala is Array else [montar(nome, String(fala))]


## Uma frase de Ozne depois da missão, em ordem ("" quando já disse todas ou não é a hora).
static func de_ozne(j: Jogador, rng: RandomNumberGenerator) -> String:
	var l: Array = conversas().get("ozne", [])
	var h := int(_contadas(j).get("ozne", 0))
	if h >= l.size() or Final.vencida(j) or rng.randf() < 0.4:
		return ""
	_contadas(j)["ozne"] = h + 1
	return montar("Ozne", String(l[h]))


## Frase curta do balão de quem está por perto.
static func balao(j: Jogador, mapa: Mapa, papel: String, rng: RandomNumberGenerator) -> String:
	var b: Dictionary = conversas().get("baloes", {})
	var ops: Array = (b.get(papel, b.get("morador", [])) as Array).duplicate()
	ops.append_array(b.get(mapa.tema, []))
	if mapa.exterior and (hora() >= 19 or hora() < 5):
		ops.append_array(b.get("noite", []))
	if Festas.ativa() != "":
		ops.append_array(b.get("festa_" + Festas.ativa(), []))
	var comp := j.buscar(j.companheiro_uid)
	if comp:
		ops.append_array(b.get("comp", []))
	if j.nivel >= 30:
		ops.append_array(b.get("famoso", []))
	if ops.is_empty():
		return ""
	var t := String(_escolher(ops, "balao", rng))
	_ultima["balao"] = hash(t)
	return t.format({"comp": comp.nome_exibido() if comp else "", "nome": j.nome})
