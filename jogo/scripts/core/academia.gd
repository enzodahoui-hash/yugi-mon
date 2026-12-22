class_name Academia
extends RefCounted
## Academia Arcana (aulas da Diretora Ilvara) e Biblioteca Arcana (enigma do dia e livros dos reinos).
## Dados em data/academia.json. Save: j.mundo.academia (campo novo, vazio nos saves antigos):
## "aulas" [ids], "formado", "livros" [reinos lidos], "livros_pago", "enigma_dia", "seguidos", "acertos".

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/academia.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.get("academia") is Dictionary:
		j.mundo["academia"] = {}
	var e: Dictionary = j.mundo.academia
	for par in [["aulas", []], ["formado", false], ["livros", []], ["livros_pago", false], ["enigma_dia", -1000], ["seguidos", 0], ["acertos", 0]]:
		if not e.has(par[0]):
			e[par[0]] = par[1].duplicate() if par[1] is Array else par[1]
	return e


static func _dar(j: Jogador, itens: Array) -> String:
	for i in itens:
		Rotina.dar(j, String(i[0]), int(i[1]))
	return Rotina.texto_itens(itens)


# ================================================================ aulas

static func aulas() -> Array:
	return cfg().aulas


static func aula_feita(j: Jogador, id: String) -> bool:
	return id in estado(j).aulas


## Embaralha as opções. Devolve {opcoes: [textos], certa: índice}; em data/ a certa é sempre a primeira.
static func embaralhar(opcoes: Array, rng: RandomNumberGenerator) -> Dictionary:
	var o := opcoes.duplicate()
	for i in range(o.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = o[i]
		o[i] = o[k]
		o[k] = x
	return {"opcoes": o, "certa": o.find(opcoes[0])}


## Marca a aula e dá o prêmio (só na primeira vez). Devolve {premio: texto, formatura: texto}, vazios se nada saiu.
static func concluir_aula(j: Jogador, aula: Dictionary) -> Dictionary:
	var e := estado(j)
	var r := {"premio": "", "formatura": ""}
	if aula_feita(j, String(aula.id)):
		return r
	e.aulas.append(String(aula.id))
	j.diario["aulas_academia"] = (e.aulas as Array).size()
	r.premio = _dar(j, aula.premio)
	if not e.formado and aulas().all(func(a): return String(a.id) in e.aulas):
		e.formado = true
		r.formatura = _dar(j, cfg().formatura)
	return r


# ================================================================ biblioteca

static func enigma_disponivel(j: Jogador, t: int) -> bool:
	return Rotina.dia(t) != int(estado(j).enigma_dia)


## O enigma de hoje: {pergunta, opcoes, certa}. O mesmo dia dá sempre a mesma pergunta.
static func enigma(j: Jogador, t: int) -> Dictionary:
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misticos:enigma:%d" % Rotina.dia(t))
	var q := {}
	match rng.randi_range(0, 3):
		0, 1:
			q = _de_tipos(rng)
		2:
			q = _de_criatura(j, rng)
	if q.is_empty():
		var l: Array = cfg().enigma.perguntas
		q = l[rng.randi_range(0, l.size() - 1)]
	var r := embaralhar(q.o, rng)
	r["pergunta"] = String(q.p)
	return r


## Os elementos que têm vantagem ou fraqueza (o Neutro fica de fora).
static func _roda() -> Array:
	return Dados.elementos.keys().filter(func(e): return not (Dados.elementos[e].forte_contra as Array).is_empty())


static func _de_tipos(rng: RandomNumberGenerator) -> Dictionary:
	var els := _roda()
	els.sort()
	var alvo: String = els[rng.randi_range(0, els.size() - 1)]
	var bons: Array = els.filter(func(e): return Dados.multiplicador(e, [alvo]) > 1.0)
	var ruins: Array = els.filter(func(e): return e != alvo and Dados.multiplicador(e, [alvo]) <= 1.0)
	if bons.is_empty() or ruins.size() < 2:
		return {}
	var o: Array = [bons[rng.randi_range(0, bons.size() - 1)]]
	while o.size() < 3:
		var e: String = ruins[rng.randi_range(0, ruins.size() - 1)]
		if not e in o:
			o.append(e)
	return {"p": "Qual elemento causa o dobro de dano contra %s?" % Dados.elementos[alvo].nome, "o": o.map(func(e): return String(Dados.elementos[e].nome))}


## Só pergunta de criaturas que o jogador já viu (as outras continuam em segredo).
static func _de_criatura(j: Jogador, rng: RandomNumberGenerator) -> Dictionary:
	var vistas: Array = j.diario.especies_vistas.keys().filter(func(id): return Dados.especies.has(id))
	vistas.sort()
	if vistas.is_empty():
		return {}
	var certa: String = vistas[rng.randi_range(0, vistas.size() - 1)]
	var el := String((Dados.especies[certa].elementos as Array)[0])
	var outras: Array = vistas.filter(func(id): return not el in Dados.especies[id].elementos)
	if outras.size() < 2:
		return {}
	var o: Array = [certa]
	while o.size() < 3:
		var id: String = outras[rng.randi_range(0, outras.size() - 1)]
		if not id in o:
			o.append(id)
	return {"p": "Qual destes Místicos é do elemento %s?" % Dados.elementos[el].nome, "o": o.map(func(id): return String(Dados.especies[id].nome))}


## Responde o enigma de hoje. Devolve {certo, premio, bonus, seguidos}; {} se já respondeu.
static func responder(j: Jogador, t: int, certo: bool) -> Dictionary:
	if not enigma_disponivel(j, t):
		return {}
	var e := estado(j)
	var c: Dictionary = cfg().enigma
	var r := {"certo": certo, "premio": "", "bonus": "", "seguidos": 0}
	e.enigma_dia = Rotina.dia(t)
	if certo:
		e.acertos = int(e.acertos) + 1
		j.diario["enigmas"] = int(e.acertos)
		e.seguidos = int(e.seguidos) + 1
		if int(e.seguidos) % int(c.a_cada) == 0:
			r.bonus = _dar(j, c.bonus)
	else:
		e.seguidos = 0
	r.premio = _dar(j, c.acerto if certo else c.erro)
	r.seguidos = int(e.seguidos)
	return r


## Marca o livro do reino como lido. Devolve o texto do prêmio quando o sétimo é lido pela primeira vez.
static func ler_livro(j: Jogador, tema: String) -> String:
	var e := estado(j)
	if not tema in e.livros:
		e.livros.append(tema)
	if not e.livros_pago and Dados.reinos.reinos.keys().all(func(r): return r in e.livros):
		e.livros_pago = true
		return _dar(j, cfg().livros_premio)
	return ""


## "Fogo vence Floresta, Neve…", uma linha por elemento.
static func roda_dos_elementos() -> Array:
	Dados.garantir()
	var r: Array = []
	for e in _roda():
		var vence: Array = Dados.elementos.keys().filter(func(a): return Dados.multiplicador(e, [a]) > 1.0)
		var perde: Array = Dados.elementos.keys().filter(func(a): return Dados.multiplicador(a, [e]) > 1.0)
		var nomes := func(l: Array) -> String: return ", ".join(l.map(func(a): return String(Dados.elementos[a].nome)))
		r.append("%s: vence %s. Perde para %s." % [Dados.elementos[e].nome, nomes.call(vence), nomes.call(perde)])
	return r
