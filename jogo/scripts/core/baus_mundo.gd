class_name BausMundo
extends RefCounted
## Baús pelo mundo (27/12, pedido do dono): todo dia cada reino esconde 5 baús. O simples é só achar, o guardado tem um
## Alfa tomando conta e o assombrado foge 3 vezes. Na hora de abrir, um deck de espíritos puxa um prêmio a mais.
## 4 pedaços achados neles viram um Mapa do Tesouro, com o X num lugar de verdade. Números em data/baus_mundo.json.
## Save: Jogador.mundo.baus_mundo = {dia, mapas: {id: [{tipo, x, y, aberto, sp, caiu, fugas}]}, abertos, marcos,
## puxou: [vezes de cada deck], pedacos, mapa: {mapa, x, y}, dito}. Total da vida em Jogador.diario.baus_mundo.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/baus_mundo.json"))
	return _cfg


static func liberado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel)


## Que mapas têm baú: os reinos e o Ermo.
static func vale(mapa_id: String) -> bool:
	return mapa_id.begins_with("reino_") or mapa_id == "ermo_umbra"


static func estado(j: Jogador, t := -1) -> Dictionary:
	var hoje := Rotina.dia(t if t >= 0 else Eventos.agora())
	var e: Dictionary = j.mundo.get_or_add("baus_mundo", {"dia": -1, "mapas": {}, "abertos": 0, "marcos": 0, "puxou": [0, 0, 0, 0], "pedacos": 0, "mapa": {}, "dito": false})
	if int(e.dia) != hoje:
		e.dia = hoje
		e.mapas = {}
		e.abertos = 0
		e.marcos = 0
		e.puxou = [0, 0, 0, 0]
	return e


static func do_mapa(j: Jogador, mapa_id: String) -> Array:
	return estado(j).mapas.get(mapa_id, [])


## Quantos ainda estão fechados. Reino aonde o mago não foi hoje tem todos.
static func fechados(j: Jogador, mapa_id: String) -> int:
	var l := do_mapa(j, mapa_id)
	return (cfg().por_mapa as Array).size() if l.is_empty() else l.filter(func(b): return not b.aberto).size()


static func total(j: Jogador) -> int:
	return int((j.diario.get("baus_mundo", {}) as Dictionary).get("total", 0))


static func _contar(j: Jogador, chave: String) -> void:
	var d: Dictionary = j.diario.get_or_add("baus_mundo", {"total": 0, "mapas": 0})
	d[chave] = int(d.get(chave, 0)) + 1


# ================================================================ onde ficam

## Esconde os baús do dia neste mapa: aonde se chega a pé, longe da entrada e uns dos outros. O lugar é o mesmo o dia todo.
static func espalhar(j: Jogador, mapa: Mapa) -> Array:
	var e := estado(j)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s|%s" % [int(e.dia), mapa.id, j.nome])
	if not e.mapas.has(mapa.id):
		var guardas: Array = Invasao.especies(mapa.id, rng)
		e.mapas[mapa.id] = (cfg().por_mapa as Array).map(func(qual):
			var tp := "simples" if qual == "guardado" and j.nivel < int(Alfa.cfg().nivel_min) else String(qual)
			return {"tipo": tp, "x": -1, "y": -1, "aberto": false, "sp": String(guardas[0]) if tp == "guardado" and not guardas.is_empty() else "", "caiu": false, "fugas": 0})
	var l: Array = e.mapas[mapa.id]
	if l.all(func(b): return b.aberto or (int(b.x) >= 0 and Invasao._cabe(mapa, celula(b)))):
		return l
	var bons := bons_lugares(mapa)
	var postos: Array = [mapa.chegada]
	for b in l:
		if not b.aberto and not (int(b.x) >= 0 and Invasao._cabe(mapa, celula(b))):
			var c := _afastada(bons, postos, rng)
			b.x = c.x
			b.y = c.y
		postos.append(celula(b))
	return l


static func celula(b: Dictionary) -> Vector2i:
	return Vector2i(int(b.x), int(b.y))


static func bons_lugares(mapa: Mapa) -> Array:
	return Invasao._alcance(mapa).filter(func(c): return Invasao._cabe(mapa, c) and _a_vista(mapa, c))


## Nada alto na frente (árvore, prédio ou torre logo abaixo), para o baú não ficar escondido atrás do desenho.
static func _a_vista(mapa: Mapa, c: Vector2i) -> bool:
	for dy in range(2, 5):
		for dx in range(-1, 2):
			var v := c + Vector2i(dx, dy)
			if mapa.dentro(v) and MapaDesenho.tipo_de(mapa, v) in ["predio", "copa"]:
				return false
	for t in Ginasios.torres_do_mapa(mapa.id):
		if absi(int(t.x) - c.x) <= 3 and int(t.y) - c.y >= -2 and int(t.y) - c.y <= 6:
			return false
	return true


## A mais longe das já ocupadas, entre 30 sorteadas.
static func _afastada(bons: Array, postos: Array, rng: RandomNumberGenerator) -> Vector2i:
	var melhor := Vector2i(-1, -1)
	var longe := -1.0
	for k in (30 if not bons.is_empty() else 0):
		var c: Vector2i = bons[rng.randi() % bons.size()]
		var d := 9999.0
		for p in postos:
			d = minf(d, Vector2(c).distance_to(Vector2(p)))
		if d > longe:
			longe = d
			melhor = c
	return melhor


## O assombrado escapa para um lugar ali perto. Devolve por onde ele passou ([] = cansou ou não tem para onde ir).
static func fugir(b: Dictionary, mapa: Mapa, mago: Vector2i, rng: RandomNumberGenerator) -> Array:
	var c: Dictionary = cfg().assombrado
	if int(b.fugas) >= int(c.fugas):
		return []
	var de := celula(b)
	var bons := bons_lugares(mapa).filter(func(v):
		var d := Vector2(v).distance_to(Vector2(de))
		return d >= float(c.de) and d <= float(c.ate) and Vector2(v).distance_to(Vector2(mago)) >= float(c.de))
	for k in mini(16, bons.size()):
		var para: Vector2i = bons[rng.randi() % bons.size()]
		var rota := mapa.caminho(mago, para)
		if rota.is_empty() or (k < 12 and rota.size() > float(c.ate) * 2.5):  # as últimas tentativas aceitam a volta longa
			continue
		b.x = para.x
		b.y = para.y
		b.fugas = int(b.fugas) + 1
		return rota
	return []


# ================================================================ o deck que puxa

## Os espíritos de cada deck, contando o que está em uso.
static func deck(j: Jogador, i: int) -> Array:
	return Espiritos.decks(j).lista[i]


static func forca(j: Jogador, i: int) -> float:
	var n := 0.0
	for id in deck(j, i):
		if j.espiritos.has(id):
			n += float(cfg().deck.pontos.get(String(Espiritos.dados(id).raridade), 1)) + 0.5 * (Espiritos.estrelas(j, id) - 1)
	return n


## 0 (deck vazio) a 3 chamas.
static func chamas(j: Jogador, i: int) -> int:
	var f := forca(j, i)
	return (cfg().deck.chamas as Array).filter(func(x): return f >= float(x)).size()


static func puxadas(j: Jogador, i: int) -> int:
	return maxi(0, int(cfg().deck.por_dia) - int(estado(j).puxou[i]))


static func montar(j: Jogador, i: int) -> void:
	var d := Espiritos.decks(j)
	if int(d.ativo) == i:
		Espiritos.montar_deck(j)
	else:
		d.lista[i] = Espiritos.sugerir(j, i)


# ================================================================ abrir

## Peça do reino. Em metade das vezes o baú escolhe uma que ainda falta no Álbum.
static func _armadura(j: Jogador, sorteio: String, mapa_id: String, rng: RandomNumberGenerator) -> String:
	if not Armadura.liberada(j):
		return "super_pocao"
	var conj := Armadura.conj_do_tipo(Campanha.elemento_do_mapa(mapa_id), rng)
	var faltam: Array = Armadura.ORDEM.filter(func(s): return not AlbumArmadura.tem(j, s, conj))
	var l: Array = faltam if not faltam.is_empty() and rng.randf() < 0.5 else Armadura.ORDEM
	return Armadura.item(String(l[rng.randi() % l.size()]), Armadura.sortear_raridade(sorteio, rng), conj)


static func _somar(r: Array, id: String, q: int) -> void:
	for x in r:
		if x[0] == id:
			x[1] += q
			return
	r.append([id, q])


static func _lista(j: Jogador, l: Array, mapa_id: String, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	for x in l:
		if rng.randf() >= float(x[2]):
			continue
		var id := String(x[0])
		if id.begins_with("espirito_") and not Espiritos.liberados(j):
			id = "jabuticaba_runica"
		if id == "frutas":
			for k in int(x[1]):
				_somar(r, _fruta(rng), 1)
		elif id.begins_with("armadura:"):
			_somar(r, _armadura(j, id.get_slice(":", 1), mapa_id, rng), int(x[1]))
		else:
			_somar(r, id, int(x[1]))
	return r


static func _fruta(rng: RandomNumberGenerator) -> String:
	var pesos: Dictionary = Captura.dados().queda.pesos
	var l: Array = pesos.keys().map(func(k): return [k, 1, 1, pesos[k]])
	return String(_sortear(l, rng)[0])


static func _sortear(l: Array, rng: RandomNumberGenerator) -> Array:
	var soma := 0.0
	for p in l:
		soma += float(p[3])
	var x := rng.randf() * soma
	for p in l:
		x -= float(p[3])
		if x <= 0.0:
			return p
	return l[-1]


## Por que este baú ainda não abre ("" = abre).
static func barrado(b: Dictionary) -> String:
	if b.aberto:
		return "vazio"
	return "guarda" if b.tipo == "guardado" and String(b.sp) != "" and not b.caiu else ""


## Abre e já entrega. `i_deck` -1 = sem deck. {itens, puxados, pedaco, marco, mapa} ({} = não abre).
static func abrir(j: Jogador, mapa_id: String, i: int, i_deck: int, rng: RandomNumberGenerator) -> Dictionary:
	var e := estado(j)
	var l := do_mapa(j, mapa_id)
	if i >= l.size() or barrado(l[i]) != "":
		return {}
	var inf: Dictionary = cfg().tipos[l[i].tipo]
	var itens: Array = _lista(j, inf.get("fixos", []), mapa_id, rng)
	if inf.has("armadura"):
		_somar(itens, _armadura(j, String(inf.armadura), mapa_id, rng), 1)
	var opcoes: Array = (cfg().premios as Array).filter(func(p): return p.size() < 5 or j.nivel >= int(p[4]))
	for k in int(inf.premios):
		var p := _sortear(opcoes, rng)
		opcoes = opcoes.filter(func(x): return x != p)
		var q := rng.randi_range(int(p[1]), int(p[2]))
		if p[0] == "aco":
			q = roundi(q * (float(cfg().aco_nivel.base) + float(cfg().aco_nivel.por_nivel) * j.nivel) / 10.0) * 10
		_somar(itens, String(p[0]), q)
	var puxados: Array = []
	if i_deck >= 0 and Espiritos.liberados(j) and puxadas(j, i_deck) > 0 and chamas(j, i_deck) > 0:
		puxados = _lista(j, cfg().deck.puxa[i_deck].chama[chamas(j, i_deck) - 1], mapa_id, rng)
		e.puxou[i_deck] = int(e.puxou[i_deck]) + 1
	for x in itens + puxados:
		Rotina.dar(j, String(x[0]), int(x[1]))
	l[i].aberto = true
	e.abertos = int(e.abertos) + 1
	_contar(j, "total")
	var r := {"itens": itens, "puxados": puxados, "pedaco": rng.randf() < float(inf.pedaco), "marco": []}
	if r.pedaco:
		e.pedacos = int(e.pedacos) + 1
	for k in range(int(e.marcos), cfg().marcos.size()):
		var m: Array = cfg().marcos[k]
		if int(e.abertos) >= int(m[0]):
			e.marcos = k + 1
			r.marco.append([String(m[1]), int(m[2])])
			Rotina.dar(j, String(m[1]), int(m[2]))
	return r


## [quantos, item, quantidade] do próximo prêmio por baús abertos no dia ([] = pegou todos).
static func proximo_marco(j: Jogador) -> Array:
	var k := int(estado(j).marcos)
	return cfg().marcos[k] if k < cfg().marcos.size() else []


# ================================================================ Mapa do Tesouro

static func tem_mapa(j: Jogador) -> bool:
	return not (estado(j).mapa as Dictionary).is_empty()


## Com 4 pedaços e nenhum mapa aberto, junta um novo. `reinos`: ids abertos. Devolve true se fez.
static func juntar_mapa(j: Jogador, reinos: Array, rng: RandomNumberGenerator) -> bool:
	var e := estado(j)
	var l := reinos.filter(func(r): return vale(String(r)))
	if tem_mapa(j) or int(e.pedacos) < int(cfg().mapa.pedacos) or l.is_empty():
		return false
	var id := String(l[rng.randi() % l.size()])
	var c := _lugar_com_marca(Mapa.carregar(id), rng)
	if c.x < 0:
		return false
	e.pedacos = int(e.pedacos) - int(cfg().mapa.pedacos)
	e.mapa = {"mapa": id, "x": c.x, "y": c.y}
	return true


## Um lugar fácil de reconhecer no desenho: entre 40 sorteados, o que tem mais coisas diferentes em volta.
static func _lugar_com_marca(mapa: Mapa, rng: RandomNumberGenerator) -> Vector2i:
	var bons := bons_lugares(mapa).filter(func(c): return Vector2(c).distance_to(Vector2(mapa.chegada)) > 12.0)
	var melhor := Vector2i(-1, -1)
	var nota := -1.0
	for k in (40 if not bons.is_empty() else 0):
		var c: Vector2i = bons[rng.randi() % bons.size()]
		var quais := {}
		for dy in range(-5, 6):
			for dx in range(-8, 9):
				if mapa.dentro(c + Vector2i(dx, dy)):
					var tp := MapaDesenho.tipo_de(mapa, c + Vector2i(dx, dy))
					quais[tp] = mini(12, int(quais.get(tp, 0)) + 1)
		var n := rng.randf()
		for tp in quais:
			n += float(quais[tp]) * (2.0 if tp in ["predio", "agua"] else 1.0)
		if n > nota:
			nota = n
			melhor = c
	return melhor


## Desenterra. Devolve os prêmios já entregues ([] = não tem mapa).
static func cavar(j: Jogador, rng: RandomNumberGenerator) -> Array:
	if not tem_mapa(j):
		return []
	var e := estado(j)
	var c: Dictionary = cfg().mapa
	var r: Array = [[_armadura(j, String(c.armadura), String(e.mapa.mapa), rng), 1]]
	var sorte := _sortear((c.sorte as Array).map(func(x): return [x[0], x[1], x[1], x[2]]), rng)
	var id := String(sorte[0])
	if (id.begins_with("espirito_") or id.begins_with("reliquia_")) and not Espiritos.liberados(j):
		id = "ovo_epica"
	r.append([id, int(sorte[1])])
	for x in c.fixos:
		r.append([String(x[0]), int(x[1])])
	e.mapa = {}
	_contar(j, "mapas")
	for x in r:
		Rotina.dar(j, String(x[0]), int(x[1]))
	return r
