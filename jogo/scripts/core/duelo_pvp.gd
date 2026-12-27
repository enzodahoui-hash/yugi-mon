class_name DueloPvp
extends BatalhaEstrategica
## Regras do duelo entre dois jogadores (O1), sem internet nem tela: só o motor. Os lados "a" e "b" mandam jogadas
## pela mesma porta, `jogar()`, com as mesmas regras; nenhum lado é do computador. A luta sai inteira de `gravacao()`
## (times, decks, semente e jogadas) e `repetir()` refaz igual, no PC, no navegador ou no servidor.
##
## Como os lados ficam iguais: o motor foi escrito do ponto de vista de um jogador. Quando é a vez de "b", tudo o que
## é de cada lado (time, mão, mana, medidor...) troca de lugar, a jogada roda como se fosse de "a" e depois destroca.
## Enquanto `virado` é true, os sinais do motor falam do ponto de vista de "b" (a tela do futuro precisa olhar isso).
##
## Jogadas (só números e textos, para caber em JSON; índices são das listas originais de cada time):
##   ["golpe", i_do_golpe, i_do_alvo]   ["carta", i_na_mão, i_do_alvo]   ["descartar", i_na_mão]   ["mover", x, y]
##   ["dupla", id_do_golpe, i_do_parceiro]   ["convergir"]   ["auto"]   ["desistir"]

const VERSAO := 1  ## muda quando uma regra muda: gravação de outra versão não vale mais como prova

var virado := false
var jogadas: Array = []  # [lado, jogada]
var _inicio := {}  # o que gravacao() precisa além das jogadas
var _seguir := false
var _so_meu := {}  # o que o motor só guarda de um lado, do lado que está fora de vista


## Cada lado: {nome, time: [Mistico.to_dict()], deck: [ids], casas?: [[x, y], ...]}.
static func criar(a: Dictionary, b: Dictionary, semente: int, liga := "livre", p_modo := {}) -> DueloPvp:
	Dados.garantir()
	var ta := _time(a, liga)
	var tb := _time(b, liga)
	var md: Dictionary = {"cartas": true, "max_rodadas": 15}
	md.merge(p_modo, true)
	var d := DueloPvp.new(ta, tb, md, semente, a.get("deck", []), b.get("deck", []))
	d.nome_jogador = String(a.get("nome", "A"))
	d.nome_adversario = String(b.get("nome", "B"))
	d._casas(ta, a.get("casas", []))
	d._casas(tb, b.get("casas", []))
	d._so_meu = {"descartes": d.descartes, "corrente": 0, "ultima": -10, "i_mao": 0}
	d._inicio = {"versao": VERSAO, "a": a.duplicate(true), "b": b.duplicate(true), "semente": semente, "liga": liga, "modo": p_modo.duplicate(true)}
	d.comecar()
	return d


static func _time(lado: Dictionary, liga: String) -> Array[Mistico]:
	var t: Array[Mistico] = []
	for x in lado.time:
		var m := Mistico.from_dict(x)
		m.hp = m.hp_max  # todo mundo entra inteiro
		t.append(m)
	Runas.aplicar(t, liga)
	return t


## Formação escolhida pelo jogador; se vier errada, fica a padrão.
func _casas(lado: Array[Mistico], casas: Array) -> void:
	var vistas := {}
	for c in casas:
		if not c is Array or c.size() != 2:
			return
		var v := Vector2i(int(c[0]), int(c[1]))
		if v.x < 0 or v.x > 2 or v.y < 0 or v.y > 2 or vistas.has(v):
			return
		vistas[v] = true
	if vistas.size() == lado.size():
		for i in lado.size():
			casa[lado[i]] = vistas.keys()[i]


# ================================================================ virar os lados

func _rival_sozinho(_m: Mistico) -> bool:
	return false


## De quem é a vez: "a", "b" ou "" (acabou).
func vez_de() -> String:
	if estado != Estado.AGUARDANDO_JOGADOR or atual == null:
		return ""
	return "b" if (_eh_ini(atual) != virado) else "a"


## "a", "b" ou "" enquanto a luta não acabou.
func vencedor() -> String:
	return "a" if estado == Estado.VITORIA else ("b" if estado == Estado.DERROTA else "")


func _trocar(d: Dictionary) -> void:
	var x = d[false]
	d[false] = d[true]
	d[true] = x


func _virar() -> void:
	virado = not virado
	var t := time
	time = inimigos
	inimigos = t
	var n := nome_jogador
	nome_jogador = nome_adversario
	nome_adversario = n
	var s := sinergias_jogador
	sinergias_jogador = sinergias_inimigo
	sinergias_inimigo = s
	var dk := deck
	deck = deck_ini
	deck_ini = dk
	var mm := mao
	mao = mao_ini
	mao_ini = mm
	var c := carta_atual
	carta_atual = carta_ini
	carta_ini = c
	var ma := mana
	mana = mana_ini
	mana_ini = ma
	var u := carta_usada_no_turno
	carta_usada_no_turno = carta_ini_usada
	carta_ini_usada = u
	var sp := supremo_usado
	supremo_usado = supremo_ini_usado
	supremo_ini_usado = sp
	for d in [_bonus, medidor, cartas_usadas, dano_total, _mana_gratis]:
		_trocar(d)
	var meu := {"descartes": descartes, "corrente": corrente, "ultima": _turno_ultima_carta, "i_mao": _i_mao}
	descartes = _so_meu.descartes
	corrente = _so_meu.corrente
	_turno_ultima_carta = _so_meu.ultima
	_i_mao = clampi(_so_meu.i_mao, 0, maxi(0, mao.size() - 1))
	_so_meu = meu
	carta_atual = String(mao[_i_mao]) if not mao.is_empty() else ""
	ativo = maxi(0, time.find(atual))
	if estado == Estado.VITORIA:
		estado = Estado.DERROTA
	elif estado == Estado.DERROTA:
		estado = Estado.VITORIA


## Virado, a próxima vez espera destrocar: a rodada nova é sempre montada do ponto de vista de "a".
func _proxima_vez() -> void:
	if virado:
		_seguir = true
		return
	super()


# ================================================================ a porta única

## Faz a jogada de um lado. false = jogada inválida ou fora da vez, e nada muda.
func jogar(lado: String, jogada: Array) -> bool:
	if jogada.is_empty() or vez_de() == "":
		return false
	var fora_da_vez := lado != vez_de()
	if not lado in ["a", "b"] or (fora_da_vez and String(jogada[0]) != "desistir"):
		return false
	if String(jogada[0]) == "desistir":  # vale a qualquer hora
		jogadas.append([lado, ["desistir"]])
		_emitir("%s desistiu do duelo." % (nome_jogador if lado == "a" else nome_adversario), "sistema")
		_mudar_estado(Estado.DERROTA if lado == "a" else Estado.VITORIA)
		return true
	var b := lado == "b"
	if b:
		_virar()
	jogadas.append([lado, jogada.duplicate()])
	var ok := _fazer(jogada)
	if not ok:
		jogadas.pop_back()
	if b:
		_virar()
		if _seguir:
			_seguir = false
			_proxima_vez()
	return ok


static func _num(j: Array, i: int) -> int:
	return int(j[i]) if i < j.size() and (j[i] is int or j[i] is float) else -1


func _fazer(j: Array) -> bool:
	match String(j[0]):
		"golpe":
			var g := _num(j, 1)
			var a := _num(j, 2)
			return g >= 0 and g < atual.golpes.size() and a >= 0 and a < inimigos.size() and jogador_golpe_em(g, inimigos[a])
		"carta", "descartar":
			var i := _num(j, 1)
			if i < 0 or i >= mao.size():
				return false
			var antes := _i_mao
			escolher_carta(i)
			var ok := false
			if String(j[0]) == "carta":
				var a := _num(j, 2)
				ok = a >= 0 and a < inimigos.size() and not inimigos[a].caido() and jogador_carta(inimigos[a])
			else:
				var n := descartes
				descartar_carta()
				ok = descartes < n
			if not ok:
				escolher_carta(antes)
			return ok
		"mover":
			return jogador_mover(Vector2i(_num(j, 1), _num(j, 2)))
		"dupla":
			var p := _num(j, 2)
			return j.size() == 3 and p >= 0 and p < time.size() and jogador_dupla(String(j[1]), time[p])
		"convergir":
			return jogador_convergencia()
		"auto":  # tempo esgotado: a criatura age sozinha pelo plano dela
			if not pode_agir():
				return false
			acao_do_plano()
			return true
	return false


# ================================================================ gravar e repetir

## Tudo o que precisa para refazer a luta. É JSON puro.
func gravacao() -> Dictionary:
	var g := _inicio.duplicate(true)
	g["jogadas"] = jogadas.duplicate(true)
	g["marca"] = marca()
	return g


## Refaz a luta jogada por jogada. null se a gravação é de outra versão ou tem jogada impossível.
static func repetir(g: Dictionary) -> DueloPvp:
	if int(g.get("versao", 0)) != VERSAO:
		return null
	var d := criar(g.a, g.b, int(g.semente), String(g.get("liga", "livre")), g.get("modo", {}))
	for x in g.jogadas:
		if not d.jogar(String(x[0]), x[1]):
			return null
	return d


## A gravação é verdadeira? Refaz tudo e compara a marca do fim (é o que o servidor vai fazer).
static func conferir(g: Dictionary) -> bool:
	var d := repetir(g)
	return d != null and d.marca() == String(g.get("marca", ""))


## Impressão digital do estado da luta: vencedor, rodada, e vida, casa e efeitos de cada criatura.
func marca() -> String:
	var p: Array = [vencedor(), rodada, clima, mana, mana_ini, medidor[false], medidor[true], dano_total[false], dano_total[true], str(rng.state)]
	for m in time + inimigos:
		p.append_array([m.especie_id, m.hp, m.hp_max, m.atk, m.def, casa[m].x, casa[m].y])
		var ef: Array = m.buffs.keys()
		ef.sort()
		p.append(",".join(ef))
	return "|".join(p.map(func(x): return str(x))).md5_text()


# ================================================================ quem joga nos testes

## Uma jogada qualquer, mas válida quase sempre: usada para provar as regras com lutas sorteadas.
static func jogada_sorteada(d: DueloPvp, r: RandomNumberGenerator) -> Array:
	var b := d.vez_de() == "b"
	var alvos: Array = d.time if b else d.inimigos
	var de_pe: Array = range(alvos.size()).filter(func(i): return not alvos[i].caido())
	var alvo: int = de_pe[r.randi_range(0, de_pe.size() - 1)]
	var x := r.randf()
	if x < 0.45:
		return ["golpe", r.randi_range(0, d.atual.golpes.size() - 1), alvo]
	if x < 0.65:
		return ["carta", r.randi_range(0, 2), alvo]
	if x < 0.70:
		return ["descartar", r.randi_range(0, 2)]
	if x < 0.75:
		return ["mover", r.randi_range(0, 2), r.randi_range(0, 2)]
	if x < 0.80:
		return ["convergir"]
	if x < 0.88:
		var l: Array = d.duplas_de(d.atual)
		if not l.is_empty():
			var par: Dictionary = l[r.randi_range(0, l.size() - 1)]
			return ["dupla", String(par.golpe), (d.inimigos if b else d.time).find(par.parceiro)]
	return ["auto"]


## Um lado sorteado: 3 criaturas, deck de 12 cartas e formação.
static func lado_sorteado(nome: String, nivel: int, r: RandomNumberGenerator) -> Dictionary:
	var ids: Array = Dados.especies.keys().filter(func(i): return String(Dados.especies[i].raridade) in ["comum", "incomum", "rara"])
	var cartas: Array = Dados.cartas_do_deck().filter(func(c): return String(Dados.cartas[c].get("efeito", "")) != "prisao")
	var t: Array = []
	for i in 3:
		var m := Mistico.criar(ids[r.randi_range(0, ids.size() - 1)], nivel, r)
		m.sortear_golpes(r)
		t.append(m.to_dict())
	var dk: Array = []
	for i in 12:
		dk.append(cartas[r.randi_range(0, cartas.size() - 1)])
	return {"nome": nome, "time": t, "deck": dk, "casas": [[r.randi_range(0, 2), 0], [r.randi_range(0, 2), 1], [r.randi_range(0, 2), 2]]}


## Luta inteira sorteada, a partir de um número. É a mesma no PC e no navegador.
static func luta_sorteada(n: int) -> DueloPvp:
	var r := RandomNumberGenerator.new()
	r.seed = 9000 + n
	var nv: int = [12, 25, 38, 50][n % 4]
	var d := criar(lado_sorteado("A", nv, r), lado_sorteado("B", nv, r), 100 + n, ["livre", "crescente", "plena"][n % 3])
	var limite := 0
	while d.vez_de() != "" and limite < 1500:
		d.jogar(d.vez_de(), jogada_sorteada(d, r))
		limite += 1
	return d
