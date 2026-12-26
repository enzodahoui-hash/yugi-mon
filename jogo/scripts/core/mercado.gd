class_name Mercado
## O que as lojas vendem e a compra em si (T1, T4 e T9 da checagem de 24/12). A tela é ui/tela_mercado.gd.
## Oferta: {"id", "nome", "serve", "preco", "gemas" (preço em Gema Arcana), "tipo" ("item", "feira" ou "reliquia"), "limite"}.
## Mercadoria do dia (muda à meia-noite, igual para todos): 1 relíquia comum na Joalheria e 3 pergaminhos que
## nenhuma escola vende na Estante do dia da Biblioteca Arcana. Save: j.mundo.mercado_dia {"dia", "reliquia"}.

const PRECO_PEDRA := 600        # cada pedra de elemento guardada virou isto de Aço
const GEMAS_UNIVERSAL := 6      # a Pedra Universal custava 6 Gemas: volta tudo
const PRECO_RELIQUIA := 3000
const PERGAMINHO_ACO := 800     # o mesmo das bibliotecas das escolas
const PERGAMINHO_GEMAS := 4
const POR_DIA := 3
## Banca de Frutas (pedido do dono em 24/12): em todo mercado, na captura e na bandeja da torre.
## Paga com Aço ou com os fragmentos que sobram (core/sobras.gd).
const BANCA := {"jabuticaba_runica": 200, "caja_gemeo": 300, "pitanga_dourada": 1200, "doce_animo": 150}


static func ofertas(j: Jogador, itens: Dictionary) -> Array:
	var r: Array = []
	for id in itens:
		var g: bool = itens[id] is Dictionary
		r.append(_oferta(String(id), int(itens[id].essencia) if g else Oficina.preco_loja(j, String(id), int(itens[id])), g))
	return r


static func _oferta(id: String, preco: int, gemas := false, tipo := "item") -> Dictionary:
	return {"id": id, "nome": TelaMochila.nome(id), "serve": TelaMochila.serve(id), "preco": preco, "gemas": gemas, "tipo": tipo, "limite": 0}


static func banca(sobra := false, j: Jogador = null) -> Array:
	return BANCA.keys().map(func(id): return oferta_fruta(String(id), sobra, j))


static func oferta_fruta(id: String, sobra := false, j: Jogador = null) -> Dictionary:
	var o := _oferta(id, int(Sobras.PRECOS[id]) if sobra else Cerco.preco(j, int(BANCA[id])))
	o["sobra"] = sobra
	return o


## Para os botões de um toque (captura e torre): gasta as sobras primeiro; se não der, Aço.
static func fruta_rapida(j: Jogador, id: String) -> Dictionary:
	return oferta_fruta(id, Sobras.total(j) >= int(Sobras.PRECOS[id]), j)


static func icone_moeda(o: Dictionary) -> String:
	return "fragmento_sobra" if o.get("sobra", false) else ("essencia_arcana" if o.gemas else "aco_negro")


## Compra 1 fruta sem sair de onde está. "" ou o motivo de não dar.
static func comprar_fruta(j: Jogador, id: String) -> String:
	return comprar(j, fruta_rapida(j, id))


static func feira(j: Jogador, mapa_id: String) -> Array:
	var f := Oficios.mercado(j, mapa_id)
	return f.keys().map(func(id): return _oferta(String(id), Cerco.preco(j, int(f[id])), false, "feira"))


static func tem(j: Jogador, o: Dictionary) -> int:
	if String(o.tipo) == "reliquia":
		return 1 if ja_comprou_reliquia(j) else 0
	return TelaMochila.quantidade(j, String(o.id))


static func saldo(j: Jogador, o: Dictionary) -> int:
	if o.get("sobra", false):
		return Sobras.total(j)
	return j.inventario.essencia_arcana if o.gemas else j.inventario.aco_negro


## Quantos dá para comprar agora (no máximo 99 de uma vez).
static func maximo(j: Jogador, o: Dictionary) -> int:
	var n := mini(99, saldo(j, o) / maxi(1, int(o.preco)))
	return mini(n, 0 if ja_comprou_reliquia(j) else 1) if String(o.tipo) == "reliquia" else n


## Compra n. Devolve "" ou o motivo de não dar.
static func comprar(j: Jogador, o: Dictionary, n := 1) -> String:
	if String(o.tipo) == "reliquia" and ja_comprou_reliquia(j):
		return "A de hoje já é sua. Amanhã chega outra."
	if n < 1 or saldo(j, o) < int(o.preco) * n:
		var falta := int(o.preco) * maxi(1, n) - saldo(j, o)
		if o.get("sobra", false):
			return "Faltam %d fragmentos sobrando: vencer dá 1, capturar dá mais 3." % falta
		return "Faltam %d %s: missões e desafios do dia dão." % [falta, "Gema Arcana" if falta == 1 else "Gemas Arcanas"] if o.gemas else "Faltam %s de Aço Negro. Visite a Pedreira!" % Rotina.milhar(falta)
	if o.get("sobra", false):
		Sobras.gastar(j, int(o.preco) * n)
	elif o.gemas:
		j.inventario.essencia_arcana -= int(o.preco) * n
	else:
		j.inventario.gastar_aco(int(o.preco) * n)
	match String(o.tipo):
		"feira":
			Oficios.guardar(j, String(o.id), n)
		"reliquia":
			_dia(j)["reliquia"] = true
			Reliquias.ganhar(j, String(o.id), "comum")
		_:
			j.inventario.adicionar(String(o.id), n)
	return ""


# ================================================================ mercadoria do dia

static func _dia(j: Jogador, t := -1) -> Dictionary:
	var hoje := Rotina.dia(Rotina.agora() if t < 0 else t)
	var d = j.mundo.get("mercado_dia")
	if not d is Dictionary or int(d.get("dia", -1)) != hoje:
		j.mundo["mercado_dia"] = {"dia": hoje, "reliquia": false}
	return j.mundo.mercado_dia


static func ja_comprou_reliquia(j: Jogador, t := -1) -> bool:
	return bool(_dia(j, t).reliquia)


static func reliquia_do_dia(t := -1) -> Dictionary:
	var ids: Array = Reliquias.cfg().pecas.keys()
	ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("joalheria%d" % Rotina.dia(Rotina.agora() if t < 0 else t))
	var id := String(ids[rng.randi_range(0, ids.size() - 1)])
	return {"id": id, "nome": "%s (relíquia comum)" % Reliquias.peca(id).nome, "tipo": "reliquia", "preco": PRECO_RELIQUIA, "gemas": false, "limite": 1,
		"serve": Reliquias.texto_efeito({"id": id, "raridade": "comum", "nivel": 1}) + ". Só 1 por dia; amanhã chega outra."}


## Pergaminhos médios e fortes que nenhuma escola vende. Os básicos ficam fora: toda criatura já nasce com um.
static func pergaminhos_raros() -> Array:
	var vende := {}
	var lojas: Dictionary = Interiores.dados().lojas
	for l in lojas:
		for id in lojas[l].itens:
			vende[String(id)] = true
	var r: Array = []
	for gid in Dados.golpes:
		var id := "pergaminho_" + String(gid)
		if Dados.itens.has(id) and not vende.has(id) and String(Dados.golpes[gid].get("faixa", "")) in ["medio", "forte"]:
			r.append(id)
	r.sort()
	return r


## Os 3 de hoje. A fila é embaralhada a cada volta: todos passam pela estante antes de algum repetir.
static func estante(t := -1) -> Array:
	var ids := pergaminhos_raros()
	var voltas := ids.size() / POR_DIA
	var d := Rotina.dia(Rotina.agora() if t < 0 else t)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("estante%d" % (d / voltas))
	for i in range(ids.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = ids[i]
		ids[i] = ids[k]
		ids[k] = x
	return ids.slice(d % voltas * POR_DIA, d % voltas * POR_DIA + POR_DIA).map(func(id):
		var forte := String(Dados.itens[id].raridade) == "epica"
		return _oferta(String(id), PERGAMINHO_GEMAS if forte else PERGAMINHO_ACO, forte))


# ================================================================ saves antigos

## As pedras de elemento saíram do jogo (não serviam mais para nada): viram Aço, e a Universal devolve as Gemas.
static func trocar_pedras(j: Jogador) -> String:
	var pedras := 0
	var uni := 0
	for onde in [j.inventario.itens, Casa.estado(j).bau]:
		for id in (onde as Dictionary).keys():
			if not String(id).begins_with("pedra_"):
				continue
			if String(id) == "pedra_universal":
				uni += int(onde[id])
			else:
				pedras += int(onde[id])
			onde.erase(id)
	j.inventario.aco_negro += pedras * PRECO_PEDRA
	j.inventario.essencia_arcana += uni * GEMAS_UNIVERSAL
	var ganho: Array = []
	if pedras > 0:
		ganho.append("%s de Aço Negro" % Rotina.milhar(pedras * PRECO_PEDRA))
	if uni > 0:
		ganho.append("%d Gemas Arcanas" % (uni * GEMAS_UNIVERSAL))
	return "" if ganho.is_empty() else "As pedras de evolução saíram do jogo. As suas viraram %s." % " e ".join(ganho)
