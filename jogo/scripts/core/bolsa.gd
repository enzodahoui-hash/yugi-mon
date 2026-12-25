class_name Bolsa
extends RefCounted
## Bolsa de Criaturas: quantas cabem, como ampliar (Aço no Mural da Oficina, Lumes aqui) e o descarte das repetidas fracas.
## Nunca se perde criatura por falta de lugar: ovos, raids, ginásios e lendárias entram mesmo com a bolsa cheia. O que a
## bolsa cheia trava é a captura comum na grama, que oferece descartar na hora. Na Vigília e na Expedição, sai a repetida
## mais fraca e os fragmentos dela ficam. Números em data/bolsa.json. Save: Jogador.mundo.bolsa = {lumes, cortesia, resto}.

static var _dados: Dictionary = {}


static func cfg() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/bolsa.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.get("bolsa", null) is Dictionary:
		# save que já tinha mais criaturas do que cabem começa com folga de 30
		var sobra := maxi(0, j.estabulo.size() + 30 - int(cfg().base))
		j.mundo["bolsa"] = {"lumes": 0, "cortesia": ceili(sobra / 10.0) * 10, "resto": 0}
	return j.mundo.bolsa


static func limite(j: Jogador) -> int:
	var e := estado(j)
	return int(cfg().base) + int(e.cortesia) + int(e.lumes) * int(cfg().lumes.lugares) + int(Oficina.valor(j, "bolsa"))


static func livres(j: Jogador) -> int:
	return maxi(0, limite(j) - j.estabulo.size())


static func cheia(j: Jogador) -> bool:
	return j.estabulo.size() >= limite(j)


# ---------------------------------------------------------------- ampliar com Lumes

## Preço da próxima ampliação em Lumes (0 = já fez todas).
static func preco(j: Jogador) -> int:
	var n := int(estado(j).lumes)
	return 0 if n >= int(cfg().lumes.max) else int(cfg().lumes.preco) + n * int(cfg().lumes.sobe)


## "" = ampliou.
static func ampliar(j: Jogador) -> String:
	var p := preco(j)
	if p == 0:
		return "Você já fez todas as ampliações com Lumes."
	if Ginasios.lumes(j) < p:
		return "Faltam %d Lumes. Eles vêm dos ginásios." % (p - Ginasios.lumes(j))
	Ginasios.estado(j).lumes = Ginasios.lumes(j) - p
	estado(j).lumes = int(estado(j).lumes) + 1
	return ""


# ---------------------------------------------------------------- descarte

## Todos os lugares do save que citam criaturas (creche, casa, montaria, ginásio...), para nunca descartar quem está em uso.
static func _em_uso(j: Jogador) -> String:
	return str(j.mundo) + str(Casa.estado(j)) + str(j.expedicao) + str(j.time_ids) + j.companheiro_uid


## Por que esta criatura não pode ser descartada ("" = pode).
static func motivo_ficar(j: Jogador, m: Mistico, em_uso := "") -> String:
	if m.uid in j.time_ids:
		return "Está no time"
	if m.uid == j.companheiro_uid:
		return "É sua companheira"
	var onde := j.onde_esta(m.uid)
	if onde != "":
		return onde
	if m.favorito:
		return "É favorita"
	if m.cintilante:
		return "É cintilante"
	if m.raridade in Dados.LENDARIAS:
		return "É lendária"
	if (em_uso if em_uso != "" else _em_uso(j)).contains(m.uid):
		return "Está em uso"
	if j.estabulo.size() <= 1:
		return "É a única que você tem"
	return ""


## A criatura responde pela busca? Vale apelido, nome da espécie e o nome antigo em português (que é o id), sem acento.
static func bate_nome(m: Mistico, busca: String) -> bool:
	var alvo := TelaMochila._simples(busca.strip_edges())
	return alvo == "" or alvo in TelaMochila._simples(m.nome_exibido()) or alvo in TelaMochila._simples(m.nome) or m.especie_id.begins_with(alvo)


## Só a de maior PM de cada espécie, na mesma ordem da lista (empate: fica a de maior IV).
static func mais_forte_de_cada(lista: Array) -> Array:
	var melhor := {}
	for m in lista:
		var o: Mistico = melhor.get(m.especie_id)
		if o == null or m.pm() > o.pm() or (m.pm() == o.pm() and m.iv_porcento() > o.iv_porcento()):
			melhor[m.especie_id] = m
	return lista.filter(func(m): return melhor[m.especie_id] == m)


## Repetidas que valem o descarte: [{m, melhor}], da mais fraca para a mais forte. De cada espécie ficam sempre a de maior PM
## e a de maior IV; sai quem não ganha delas em nada e tem IV até `iv_max`.
static func fracas(j: Jogador, iv_max := 89) -> Array:
	var por := {}
	for m in j.estabulo:
		if not por.has(m.especie_id):
			por[m.especie_id] = []
		por[m.especie_id].append(m)
	var uso := _em_uso(j)
	var r: Array = []
	for id in por:
		var l: Array = por[id]
		if l.size() < 2:
			continue
		var forte: Mistico = l[0]
		var fina: Mistico = l[0]
		for m in l:
			if m.pm() > forte.pm():
				forte = m
		fina = forte  # empate no IV: a mais forte já serve
		for m in l:
			if m.iv_porcento() > fina.iv_porcento():
				fina = m
		for m in l:
			if m == forte or m == fina or m.iv_porcento() > iv_max or motivo_ficar(j, m, uso) != "":
				continue
			r.append({"m": m, "melhor": forte})
	r.sort_custom(func(a, b): return a.m.pm() < b.m.pm())
	return r


## O que o descarte dá: {frag: {espécie inicial: n}, total, po, doces}.
static func premio(j: Jogador, lista: Array) -> Dictionary:
	var c: Dictionary = cfg().descarte
	var r := {"frag": {}, "total": 0, "po": 0, "doces": (lista.size() + int(estado(j).resto)) / int(c.por_doce)}
	for m in lista:
		var n := int(c.fragmentos.get(m.raridade, 2)) + Dados.estagio(m.especie_id)
		var b := Progressao.especie_base(m.especie_id)
		r.frag[b] = int(r.frag.get(b, 0)) + n
		r.total += n
		r.po += int(c.po_por_nivel) * m.nivel
	return r


## Descarta as criaturas da lista (pula as protegidas) e paga. Devolve o prêmio com {quantas}.
static func descartar(j: Jogador, lista: Array) -> Dictionary:
	var uso := _em_uso(j)
	var vao: Array = lista.filter(func(m): return m in j.estabulo and motivo_ficar(j, m, uso) == "")
	var p := premio(j, vao)
	p["quantas"] = vao.size()
	if vao.is_empty():
		return p
	var e := estado(j)
	e.resto = (int(e.resto) + vao.size()) % int(cfg().descarte.por_doce)
	for m in vao:
		j.estabulo.erase(m)
	for b in p.frag:
		j.inventario.adicionar(Progressao.chave_fragmento(b), int(p.frag[b]))
	j.inventario.adicionar("po_arcano", int(p.po))
	if int(p.doces) > 0:
		j.inventario.adicionar("doce_universal", int(p.doces))
	j.diario["descartadas"] = int(j.diario.get("descartadas", 0)) + vao.size()
	return p


## Captura automática com a bolsa acima do limite: sai a repetida mais fraca. Devolve quem saiu (null = ninguém).
static func abrir_vaga(j: Jogador) -> Mistico:
	if j.estabulo.size() <= limite(j):
		return null
	var l := fracas(j)
	if l.is_empty():
		return null  # só sobraram as boas: ficam todas, mesmo acima do limite
	var m: Mistico = l[0].m
	return m if int(descartar(j, [m]).quantas) == 1 else null


## A captura comum na grama está travada por falta de lugar?
static func trava_captura(j: Jogador, m: Mistico) -> bool:
	return cheia(j) and not m.cintilante and not m.raridade in Dados.LENDARIAS
