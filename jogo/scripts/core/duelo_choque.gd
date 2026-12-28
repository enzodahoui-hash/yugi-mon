class_name DueloChoque
extends RefCounted
## Choque de Magos (27/12, aprovado pelo dono): os dois lados escolhem em segredo e a rodada se resolve de uma vez.
## Atacar quebra Carregar, Carregar passa por Contra-atacar, Contra-atacar devolve Atacar. Dois ataques viram Choque
## (disputa de força) e o duelo pode valer o dobro. Números e falas em data/choque.json.
## Os lados 0 e 1 têm as mesmas regras, todo sorteio passa por `rng` e cada jogada fica em `registro`: repetir o registro
## com a mesma semente dá o mesmo duelo (serve ao online, que só existe quando o dono disser "vamos com o online").
## As criaturas lutam com cópia da vida: ninguém sai caído. Save: Jogador.diario.choque.

enum Estado { ESCOLHA, PEDIDO, CHOQUE, TROCA, FIM }

const GANHA := {"atacar": "carregar", "carregar": "contra", "contra": "atacar"}


class Lutador:
	var m: Mistico
	var hp_max := 1.0
	var hp := 1.0
	var rapido: Dictionary
	var forte: Dictionary

	func caiu() -> bool:
		return hp <= 0.0


class Lado:
	var time: Array = []      # Lutador
	var atual := 0
	var mana := 0
	var mao: Array = []       # ids de cartas
	var saco: Array = []
	var carga := 0
	var efeitos := {}         # nome -> {v, t}
	var historico: Array = [] # ações reveladas
	var sofreu := 0.0         # na última rodada
	var causou := 0.0
	var usou_supremo_carta := false
	var folego := false       # já entrou no Último Fôlego
	var forca := 1.0          # peso do dano: só os magos do jogo mudam (nível e divisão)

	func eu() -> Lutador:
		return time[atual]

	func vivos() -> int:
		return time.filter(func(l): return not l.caiu()).size()

	func tem(nome: String) -> bool:
		return efeitos.has(nome)

	func v(nome: String) -> float:
		return float((efeitos.get(nome, {}) as Dictionary).get("v", 0.0))


var c: Dictionary
var rng := RandomNumberGenerator.new()
var lados: Array = [Lado.new(), Lado.new()]
var estado := Estado.ESCOLHA
var rodada := 1
var valor := 1            # quantos pontos o duelo vale
var ultimo_pedido := -1   # quem pediu o último dobro: o próximo pedido é do outro
var pendente := -1        # quem pediu e espera resposta
var vencedor := -1
var correu := -1
var eventos: Array = []
var registro: Array = []
var _jogadas: Array = [{}, {}]
var _ordem_choque := ""


static var _dados := {}

static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/choque.json"))
	return _dados


static var _fichas := {}


## Ficha do mago no Choque: a escrita à mão (`magos`) ou a montada de data/rivais.json, com 4 manias do estilo dele.
## A mesma pessoa tem as mesmas manias em todos os reinos.
static func mago(id: String) -> Dictionary:
	var magos: Dictionary = dados().magos
	var quem := chave(id)
	if magos.has(quem):
		return magos[quem]
	var rv := Rivais.info(id)
	if rv.is_empty():
		return {}
	if not _fichas.has(id):
		var nv := Rivais.nivel(id)
		var f := {"nome": String(rv.nome), "sprite": String(rv.get("sprite", "")), "deck": rv.deck, "estilo": String(rv.estilo), "mania": 1.0,
			"manias": _manias(quem, String(rv.estilo)), "falas": (dados().falas.get(quem, dados().falas[nv]) as Dictionary).duplicate()}
		var grupo := ("campeao" if id.ends_with("_4") else "liga") if id.begins_with("liga_") else "geral"
		var fd := ApresentacaoDuelo.ficha(quem, grupo)
		f.falas["venceu"] = fd.get("venceu", [])
		f.falas["perdeu"] = fd.get("perdeu", [])
		_fichas[id] = com_ajuste(f, dados().niveis[nv])
	return _fichas[id]


## A pessoa, que é quem guarda as manias já percebidas.
static func chave(id: String) -> String:
	return id if dados().magos.has(id) or Rivais.info(id).is_empty() else Rivais.pessoa(id)


static func _manias(quem: String, estilo: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("choque|" + quem)
	var todas: Array = (dados().estilos[estilo] as Array).duplicate()
	while todas.size() > 4:
		todas.remove_at(r.randi_range(1, todas.size() - 1))  # a da abertura fica sempre: é a primeira que se aprende
	return todas


## A ficha com outra força: {dano, forca, le_voce, blefe, mania}. `mania` multiplica o peso das manias.
static func com_ajuste(f: Dictionary, aj: Dictionary) -> Dictionary:
	var r := f.duplicate()
	for k in aj:
		r[k] = aj[k]
	return r


## O rival na divisão do Circuito: quem manda é a divisão, não o nível do mago.
static func no_circuito(id: String, div: int, ultimo: bool) -> Dictionary:
	var l: Array = dados().circuito
	var r := com_ajuste(mago(id), l[clampi(div, 0, l.size() - 1)])
	r["deck"] = Circuito.deck(id, div)
	if ultimo:
		r.dano = float(r.dano) + float(dados().ultimo)
	return r


func _init(time_a: Array, time_b: Array, deck_a: Array, deck_b: Array, semente := -1) -> void:
	c = dados().regras
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	for par in [[0, time_a, deck_a], [1, time_b, deck_b]]:
		var l: Lado = lados[par[0]]
		for m in (par[1] as Array).slice(0, int(c.criaturas)):
			l.time.append(_lutador(m))
		l.saco = _baralho(par[2])
		l.mana = int(c.mana_inicial)
		for i in int(c.mao):
			_comprar(l)


func _lutador(m: Mistico) -> Lutador:
	var l := Lutador.new()
	l.m = m
	l.hp_max = maxf(1.0, m.hp_max)
	l.hp = l.hp_max
	var gs := BatalhaGinasio.golpes_de(m)
	l.rapido = gs[0]
	l.forte = gs[1]
	return l


## Só entram cartas que fazem algo neste duelo (o Selo de Aprisionamento é da captura). Embaralhado por `rng`.
func _baralho(deck: Array) -> Array:
	var r := deck.filter(func(id): return texto_carta(String(id)) != "")
	for i in range(r.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t = r[i]
		r[i] = r[k]
		r[k] = t
	return r


static func texto_carta(id: String) -> String:
	Dados.garantir()
	return String(dados().cartas.get(String((Dados.cartas.get(id, {}) as Dictionary).get("efeito", "")), ""))


## A carta usada volta para o fim do baralho: a mão nunca seca.
func _comprar(l: Lado) -> void:
	if l.mao.size() < int(c.mao) and not l.saco.is_empty():
		l.mao.append(l.saco.pop_front())


## Cada evento leva o retrato da mesa naquele instante: a rodada se resolve de uma vez, mas a tela mostra passo a passo.
func _ev(e: Dictionary) -> void:
	e["foto"] = foto()
	eventos.append(e)


func foto() -> Dictionary:
	var r := {"rodada": rodada, "lados": []}
	for l in lados:
		r.lados.append({"atual": l.atual, "hp": l.time.map(func(x): return x.hp), "mana": l.mana, "carga": l.carga,
			"efeitos": l.efeitos.duplicate(true), "historico": l.historico.slice(-5)})
	return r


# ================================================================ o que cada um pode fazer

func acoes(q: int) -> Array:
	var l: Lado = lados[q]
	var r := ["atacar", "contra"]
	if l.carga >= int(c.carga_max):
		r.append("supremo")
	elif not l.tem("gelo"):
		r.append("carregar")
	if not reservas(q).is_empty():
		r.append("trocar")
	return r


func reservas(q: int) -> Array:
	var l: Lado = lados[q]
	return range(l.time.size()).filter(func(i): return i != l.atual and not l.time[i].caiu())


func pode_carta(q: int, i: int) -> bool:
	var l: Lado = lados[q]
	if i < 0 or i >= l.mao.size():
		return false
	var x: Dictionary = Dados.cartas[l.mao[i]]
	if String(x.efeito) == "supremo" and l.usou_supremo_carta:
		return false
	return int(x.custo) <= l.mana


## Quanto o golpe do lado `q` rende contra quem está na frente agora.
func rende(q: int, supremo := false) -> float:
	var l: Lado = lados[q]
	return _mult(l, (lados[1 - q] as Lado).eu(), l.eu().forte if supremo else l.eu().rapido)


func _mult(l: Lado, alvo: Lutador, g: Dictionary) -> float:
	var m := Dados.multiplicador(String(g.elemento), alvo.m.elementos)
	return maxf(m, Dados.mult_forte) if l.tem("fusao") else m


## O quanto a criatura cresceu. Na liga com limite de PM ela encolhe, e o golpe encolhe junto.
static func _fator(m: Mistico) -> float:
	if m.teto_pm <= 0:
		return Mistico.fator(m.especie_id, m.nivel)
	return float(m.atk) / maxf(1.0, Mistico.atributo(m.especie_id, "atk", int(m.iv.atk)))


## Dano de um golpe, antes do que a rodada faz com ele.
func dano(q: int, supremo := false) -> float:
	var l: Lado = lados[q]
	var r: Lado = lados[1 - q]
	var a := l.eu()
	var d := r.eu()
	var g: Dictionary = a.forte if supremo else a.rapido
	var x := float(c.poder) * l.forca * _fator(a.m) * (float(a.m.atk) / maxf(1.0, d.m.def))
	x *= _mult(l, d, g) * (1.2 if g.elemento in a.m.elementos else 1.0)
	x *= (1.0 + l.v("ataque") + l.v("chama")) * (1.0 - l.v("fraco"))
	x /= (1.0 + r.v("defesa")) * (1.0 - r.v("veneno_def"))
	x *= 1.0 - r.v("vento")
	x *= 1.0 + float(c.cresce) * maxf(0.0, rodada - int(c.cresce_desde))
	return maxf(1.0, x * (float(c.supremo) if supremo else 1.0))


# ================================================================ dobro

func pode_pedir(q: int) -> bool:
	return estado == Estado.ESCOLHA and rodada >= 2 and ultimo_pedido != q and valor < int(c.valor_max) and (_jogadas[q] as Dictionary).is_empty()


func pedir(q: int) -> bool:
	if not pode_pedir(q):
		return false
	pendente = q
	estado = Estado.PEDIDO
	registro.append(["pedir", q])
	_ev({"tipo": "pedido", "de": q, "vale": valor * 2})
	return true


## Quem corre perde o que o duelo valia antes do pedido.
func responder(q: int, aceita: bool) -> bool:
	if estado != Estado.PEDIDO or q == pendente:
		return false
	registro.append(["responder", q, aceita])
	_ev({"tipo": "resposta", "de": q, "aceita": aceita})
	if aceita:
		valor *= 2
		ultimo_pedido = pendente
		pendente = -1
		estado = Estado.ESCOLHA
	else:
		correu = q
		_acabar(1 - q)
	return true


func desistir(q: int) -> void:
	if estado != Estado.FIM:
		registro.append(["desistir", q])
		correu = q
		_acabar(1 - q)


# ================================================================ a rodada

## Guarda a escolha em segredo. `alvo`: quem entra, na troca. `carta`: posição na mão (-1 = nenhuma).
func jogar(q: int, acao: String, alvo := -1, carta := -1) -> bool:
	if estado != Estado.ESCOLHA or not (_jogadas[q] as Dictionary).is_empty() or not acao in acoes(q):
		return false
	if acao == "trocar" and not alvo in reservas(q):
		return false
	_jogadas[q] = {"acao": acao, "alvo": alvo, "carta": carta if pode_carta(q, carta) else -1}
	if not (_jogadas[0] as Dictionary).is_empty() and not (_jogadas[1] as Dictionary).is_empty():
		_revelar()
	return true


func escolheu(q: int) -> bool:
	return not (_jogadas[q] as Dictionary).is_empty()


func _revelar() -> void:
	var a: Dictionary = _jogadas[0]
	var b: Dictionary = _jogadas[1]
	registro.append(["rodada", a.acao, a.alvo, a.carta, b.acao, b.alvo, b.carta])
	var ids := ["", ""]
	for q in 2:
		(lados[q] as Lado).historico.append(String(_jogadas[q].acao))
		if int(_jogadas[q].carta) >= 0:
			ids[q] = String((lados[q] as Lado).mao[int(_jogadas[q].carta)])
	_ev({"tipo": "revela", "acoes": [a.acao, b.acao], "cartas": ids})
	for q in 2:
		(lados[q] as Lado).sofreu = 0.0
		(lados[q] as Lado).causou = 0.0
		if String(_jogadas[q].acao) == "trocar":
			_por_em_campo(q, int(_jogadas[q].alvo))
	for q in 2:
		if ids[q] != "":
			_usar_carta(q, int(_jogadas[q].carta))
	var par := [String(a.acao), String(b.acao)]
	if par[0] == par[1] and par[0] in ["atacar", "supremo"] and not (lados[0] as Lado).eu().caiu() and not (lados[1] as Lado).eu().caiu():
		_ordem_choque = par[0]
		estado = Estado.CHOQUE
		_ev({"tipo": "choque", "supremo": par[0] == "supremo", "vantagem": vantagem_choque()})
		return
	_resolver(par)


## Onde a disputa começa: > 0 puxa para o lado 0.
func vantagem_choque() -> float:
	var s := _ordem_choque == "supremo"
	var v := signf(rende(0, s) - rende(1, s)) * float(c.vantagem_tipo)
	v += 0.12 * (float((lados[0] as Lado).tem("vento")) - float((lados[1] as Lado).tem("vento")))
	return v


## Fatia do lado 0 na disputa (0,05 a 0,95), com a força que cada um fez (0 a 1).
func parte(f0: float, f1: float) -> float:
	return clampf(0.5 + vantagem_choque() + 0.5 * (clampf(f0, 0.0, 1.0) - clampf(f1, 0.0, 1.0)), 0.05, 0.95)


func resolver_choque(f0: float, f1: float) -> void:
	if estado != Estado.CHOQUE:
		return
	registro.append(["choque", f0, f1])
	var s := _ordem_choque == "supremo"
	var p := parte(f0, f1)
	var d := [dano(0, s) * (0.35 + 1.3 * p), dano(1, s) * (0.35 + 1.3 * (1.0 - p))]
	_ev({"tipo": "choque_fim", "parte": p, "ganhou": 0 if p >= 0.5 else 1})
	for q in 2:
		if s:
			(lados[q] as Lado).carga = 0
		_ferir(1 - q, d[q], s, rende(q, s), "choque")
	_fechar_rodada()


func _resolver(par: Array) -> void:
	# os danos saem todos do começo da rodada: ninguém bate primeiro
	var golpes: Array = []  # [em quem, dano, supremo, mult, motivo]
	for q in 2:
		var eu: String = par[q]
		var ele: String = par[1 - q]
		match eu:
			"atacar":
				if ele == "contra":
					golpes.append([q, dano(q) * float(c.devolve), false, rende(q), "contra"])
				else:
					golpes.append([1 - q, dano(q) * (float(c.quebra) if ele == "carregar" else 1.0), false, rende(q), "quebra" if ele == "carregar" else "ataque"])
			"supremo":
				golpes.append([1 - q, dano(q, true) * (float(c.supremo_na_guarda) if ele == "contra" else 1.0), true, rende(q, true), "guarda" if ele == "contra" else "supremo"])
	for q in 2:
		var l: Lado = lados[q]
		if par[q] == "supremo":
			l.carga = 0
		elif par[q] == "carregar":
			if par[1 - q] == "atacar":
				l.carga = 0
				_ev({"tipo": "quebrou", "de": q})
			else:
				l.carga = mini(l.carga + 1, int(c.carga_max))
				if par[1 - q] == "contra":  # passou de graça: sobra mana também
					l.mana = mini(l.mana + 1, int(c.mana_max))
				_ev({"tipo": "carga", "de": q, "carga": l.carga, "graca": par[1 - q] == "contra"})
	if golpes.is_empty() and par[0] == "contra" and par[1] == "contra":
		_ev({"tipo": "estudam"})
	for g in golpes:
		_ferir(g[0], g[1], g[2], g[3], g[4])
	_fechar_rodada()


func _ferir(em: int, valor_dano: float, supremo: bool, mult: float, motivo: String) -> void:
	var l: Lado = lados[em]
	var o: Lado = lados[1 - em]
	if l.eu().caiu():
		return
	var x := roundf(maxf(1.0, valor_dano * rng.randf_range(0.95, 1.05)))
	var barrou := 0.0
	if l.tem("escudo"):
		barrou = minf(l.v("escudo"), x)
		l.efeitos.escudo.v = l.v("escudo") - barrou
		if l.v("escudo") <= 0.0:
			l.efeitos.erase("escudo")
		x -= barrou
	x = minf(x, l.eu().hp)
	l.eu().hp -= x
	l.sofreu += x
	o.causou += x
	if o.tem("dreno") and not o.eu().caiu() and motivo != "carta":
		_curar(1 - em, x * o.v("dreno"))
	var g: Dictionary = (l if motivo == "contra" else o).eu().forte if supremo else (l if motivo == "contra" else o).eu().rapido
	_ev({"tipo": "dano", "em": em, "dano": int(x), "barrou": int(barrou), "supremo": supremo, "mult": mult, "motivo": motivo, "elemento": String(g.elemento), "golpe": String(g.nome)})


func _curar(q: int, x: float) -> void:
	var l := (lados[q] as Lado).eu()
	if l.caiu() or x <= 0.0:
		return
	var antes := l.hp
	l.hp = minf(l.hp_max, l.hp + roundf(x))
	if l.hp > antes:
		_ev({"tipo": "cura", "em": q, "cura": int(l.hp - antes)})


func _usar_carta(q: int, i: int) -> void:
	var l: Lado = lados[q]
	var r: Lado = lados[1 - q]
	var id := String(l.mao.pop_at(i))
	var x: Dictionary = Dados.cartas[id]
	l.mana -= int(x.custo)
	l.saco.append(id)
	_ev({"tipo": "carta", "de": q, "id": id})
	var v := float(x.get("valor", 0.0))
	if String(x.get("elemento", "-")) in l.eu().m.elementos:  # combo: a carta é do elemento de quem está em campo
		v *= 1.5
	match String(x.efeito):
		"buff_atk":
			l.efeitos["ataque"] = {"v": v, "t": 3}
		"buff_def":
			l.efeitos["defesa"] = {"v": v, "t": 3}
		"debuff_atk":
			r.efeitos["fraco"] = {"v": v, "t": 3}
		"cura":
			_curar(q, l.eu().hp_max * v)
		"oleo":
			_curar(q, l.eu().hp_max * v)
			if "metal" in l.eu().m.elementos:
				l.efeitos["defesa"] = {"v": float(x.valor_def), "t": 3}
		"reforco":
			var rs := reservas(q)
			if not rs.is_empty():
				var fica := l.atual
				l.atual = rs[0]
				var d := dano(q) * 0.6
				l.atual = fica
				_ferir(1 - q, d, false, 1.0, "carta")
		"fusao":
			l.efeitos["fusao"] = {"v": 1.0, "t": 3}
		"chama":
			l.efeitos["chama"] = {"v": v, "t": 3}
			r.efeitos["queima"] = {"v": 0.06, "t": 3}
		"mare":
			_curar(q, l.eu().hp_max * v)
			l.efeitos["mare"] = {"v": v, "t": 3}
		"escudo":
			l.efeitos["escudo"] = {"v": roundf(l.eu().hp_max * v * 0.75), "t": 3}
		"vento":
			l.efeitos["vento"] = {"v": minf(v, 0.4), "t": 3}
		"congelar":
			r.carga = maxi(0, r.carga - 1)
			r.efeitos["gelo"] = {"v": 1.0, "t": 2}  # conta esta rodada
		"dreno":
			l.efeitos["dreno"] = {"v": v, "t": 3}
		"veneno":
			r.efeitos["queima"] = {"v": 0.06, "t": 3}
			r.efeitos["veneno_def"] = {"v": 0.3, "t": 3}
		"supremo":
			l.usou_supremo_carta = true
			l.carga = int(c.carga_max)


func _fechar_rodada() -> void:
	for q in 2:
		var l: Lado = lados[q]
		if l.tem("queima") and not l.eu().caiu():
			var x := minf(roundf(l.eu().hp_max * l.v("queima")), l.eu().hp)
			l.eu().hp -= x
			_ev({"tipo": "queima", "em": q, "dano": int(x)})
		if l.tem("mare") and int(l.efeitos.mare.t) < 3:
			_curar(q, l.eu().hp_max * l.v("mare"))
		for nome in l.efeitos.keys():
			l.efeitos[nome].t = int(l.efeitos[nome].t) - 1
			if int(l.efeitos[nome].t) <= 0:
				l.efeitos.erase(nome)
	_jogadas = [{}, {}]
	for q in 2:
		if (lados[q] as Lado).eu().caiu():
			_ev({"tipo": "caiu", "de": q})
			(lados[q] as Lado).efeitos.clear()  # os efeitos eram dela
			(lados[q] as Lado).carga = 0
	var v0 := (lados[0] as Lado).vivos()
	var v1 := (lados[1] as Lado).vivos()
	if v0 == 0 or v1 == 0:
		if v0 == v1:  # caíram juntas: vence quem bateu mais nesta rodada
			_acabar(0 if (lados[0] as Lado).causou >= (lados[1] as Lado).causou else 1)
		else:
			_acabar(0 if v1 == 0 else 1)
		return
	rodada += 1
	if rodada > int(c.rodadas_max):
		_acabar(0 if vida_total(0) >= vida_total(1) else 1)
		return
	for l in lados:
		l.mana = mini(l.mana + int(c.mana_rodada), int(c.mana_max))
		_comprar(l)
	estado = Estado.TROCA if falta_entrar(0) or falta_entrar(1) else Estado.ESCOLHA
	for q in 2:  # só sobrou uma: ela entra sozinha
		if falta_entrar(q) and (lados[q] as Lado).vivos() == 1:
			entrar(q, int(reservas(q)[0]), false)


func falta_entrar(q: int) -> bool:
	return estado != Estado.FIM and (lados[q] as Lado).eu().caiu()


func entrar(q: int, i: int, grava := true) -> bool:
	if not falta_entrar(q) or not i in reservas(q):
		return false
	if grava:
		registro.append(["entrar", q, i])
	_por_em_campo(q, i)
	if not falta_entrar(1 - q) and estado == Estado.TROCA:
		estado = Estado.ESCOLHA
	return true


func _por_em_campo(q: int, i: int) -> void:
	var l: Lado = lados[q]
	l.atual = i
	_ev({"tipo": "entra", "de": q, "i": i})
	if l.vivos() == 1 and not l.folego and l.time.size() > 1:
		l.folego = true
		l.carga = int(c.carga_max)
		_ev({"tipo": "folego", "de": q})


## Vida que resta no time, de 0 a 1.
func vida_total(q: int) -> float:
	var l: Lado = lados[q]
	var s := 0.0
	for x in l.time:
		s += x.hp / x.hp_max
	return s / maxf(1.0, l.time.size())


func _acabar(quem: int) -> void:
	estado = Estado.FIM
	vencedor = quem
	_ev({"tipo": "fim", "vencedor": quem})


## Refaz um duelo gravado, com os mesmos times, decks e semente.
func repetir(reg: Array) -> void:
	for r in reg:
		match String(r[0]):
			"rodada":
				jogar(0, r[1], r[2], r[3])
				jogar(1, r[4], r[5], r[6])
			"choque":
				resolver_choque(r[1], r[2])
			"entrar":
				entrar(r[1], r[2])
			"pedir":
				pedir(r[1])
			"responder":
				responder(r[1], r[2])
			"desistir":
				desistir(r[1])


## Um resumo do estado, para comparar duas execuções.
func marca() -> String:
	var t := "%d|%d|%d|%d" % [estado, rodada, valor, vencedor]
	for l in lados:
		t += "|%d,%d,%d,%s" % [l.atual, l.mana, l.carga, ",".join(l.mao)]
		for x in l.time:
			t += ";%d" % int(x.hp)
	return t


# ================================================================ save

static func ficha(j: Jogador) -> Dictionary:
	var f: Dictionary = j.diario.get_or_add("choque", {})
	for k in ["pontos", "recorde", "vitorias", "derrotas"]:
		if not f.has(k):
			f[k] = 0
	if not f.has("manias"):
		f["manias"] = {}
	return f


## Pontos e placar do duelo valendo. Devolve quantos pontos mudaram (nunca fica abaixo de zero).
static func registrar(j: Jogador, venceu: bool, vale: int) -> int:
	var f := ficha(j)
	var antes := int(f.pontos)
	f.pontos = maxi(0, antes + (vale if venceu else -vale))
	f.recorde = maxi(int(f.recorde), int(f.pontos))
	f["vitorias" if venceu else "derrotas"] = int(f["vitorias" if venceu else "derrotas"]) + 1
	return int(f.pontos) - antes


static func manias_vistas(j: Jogador, id: String) -> int:
	return mini(int(ficha(j).manias.get(chave(id), 0)), (mago(id).get("manias", []) as Array).size())


## Cada duelo até o fim revela mais uma mania do rival. Devolve o texto da nova ("" = já conhece todas).
static func aprender_mania(j: Jogador, id: String) -> String:
	var ms: Array = mago(id).get("manias", [])
	var n := manias_vistas(j, id)
	if n >= ms.size():
		return ""
	ficha(j).manias[chave(id)] = n + 1
	return String(ms[n].texto)
