class_name Rastreio
extends RefCounted
## Fase L4: Mapa de Rastreio (docs/briefings/variedade-metal-rastreio.md §L4).
## Desbloqueia no nível 30 do mago; mostra onde cada espécie já vista aparece (com a chance, pela mesma conta
## de Campanha.sortear_encontro) e leva o mago até a entrada da zona. Valores em progressao.json → "rastreio".

const MAPAS := ["reino_inicial", "reino_fogo", "reino_agua", "reino_floresta", "reino_pedra", "reino_vento", "reino_neve", "reino_pantano"]

static var _cache_mapas: Dictionary = {}  # id -> Mapa


static func cfg() -> Dictionary:
	return Dados.progressao.get("rastreio", {"nivel": 30, "gratis_horas": 24, "isca_min": 10, "isca_peso": 5})


static func desbloqueado(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel)


static func mapa(id: String) -> Mapa:
	if not _cache_mapas.has(id):
		_cache_mapas[id] = Mapa.carregar(id)
	return _cache_mapas[id]


static func nome_reino(mapa_id: String) -> String:
	var el := Campanha.elemento_do_mapa(mapa_id)
	return String(Dados.reinos.reinos[el].nome) if el != "" else "Reino de Ozne"


## Pesos do sorteio para um jogador (os mesmos de Campanha.sortear_especie).
static func _pesos(nivel: int, percepcao: int) -> Dictionary:
	var p := {"comum": 60.0, "incomum": 28.0, "rara": 9.0 + percepcao * 0.1, "epica": 2.5 + percepcao * 0.05, "lendaria": 0.0, "mitica": 0.0, "suprema": 0.0}
	return p


## Chance total dos sorteios especiais (dragão, inseto, autômato, lutador) antes do sorteio da zona.
static func _chance_especiais() -> float:
	var enc: Dictionary = Dados.progressao.encontros
	return float(enc.get("chance_dragao", 0.0)) + float(enc.get("chance_inseto", 0.0)) + float(enc.get("chance_automato", 0.0))


## Classe especial (L1) da espécie: "dragao", "inseto", "automato" ou "".
static func classe_especial(id: String) -> String:
	if id in Campanha.dragoes_selvagens():
		return "dragao"
	if id in Campanha.insetos_selvagens():
		return "inseto"
	if id in Campanha.automatos_selvagens():
		return "automato"
	return ""


## "Qualquer zona": chance por encontro de uma espécie de classe especial (sem o peso ×3 do reino).
static func chance_especial(id: String, nivel: int, percepcao := 0) -> float:
	if String(Dados.especies[id].raridade) == "lendaria":  # sai da grama de qualquer reino, na mesma chance
		var l := Campanha.lendarias_selvagens()
		return Campanha.chance_lendaria(nivel) / l.size() if id in l else 0.0
	var cl := classe_especial(id)
	if cl == "":
		return 0.0
	var lista: Array = {"dragao": Campanha.dragoes_selvagens(), "inseto": Campanha.insetos_selvagens(), "automato": Campanha.automatos_selvagens()}[cl]
	var chave: String = {"dragao": "chance_dragao", "inseto": "chance_inseto", "automato": "chance_automato"}[cl]
	var pesos := _pesos(nivel, percepcao)
	var total := 0.0
	for e in lista:
		total += Campanha._peso(e, pesos, nivel)
	if total <= 0.0:
		return 0.0
	return float(Dados.progressao.encontros.get(chave, 0.0)) * Campanha._peso(id, pesos, nivel) / total


## Aparece solta na grama de algum lugar?
static func na_grama(id: String) -> bool:
	if classe_especial(id) != "" or id in Campanha.lendarias_selvagens():
		return true
	for mid in MAPAS:
		var m := mapa(mid)
		if id in m.especies_selvagens or m.zonas.any(func(z): return id in z.get("especies", [])):
			return true
	return false


## O que o Bestiário diz de quem você nunca viu: de onde ela vem de verdade, sem contar o nome.
static func dica_de_origem(id: String) -> String:
	const NAO_VIU := "Você ainda não viu esta criatura. "
	var base := Progressao.especie_base(id)
	if Dados.especies[id].get("so_saga", false) or Dados.especies[base].get("so_saga", false):
		return NAO_VIU + "Ela não anda solta: é o prêmio de uma Saga, no Livro de Missões."
	if na_grama(id):
		return NAO_VIU + "Explore os reinos para descobrir quem se esconde nesta sombra."
	if base != id:
		return NAO_VIU + "Ela só surge quando outra criatura evolui."
	var rar := String(Dados.especies[id].raridade)
	if id in Ovos.especies_possiveis(rar):
		var melhor := ""
		for o in Ovos.cfg().raridades:
			if float(Ovos.chances(o).get(rar, 0.0)) > (float(Ovos.chances(melhor).get(rar, 0.0)) if melhor != "" else 0.0):
				melhor = o
		if melhor != "":
			return NAO_VIU + "Ela não aparece na grama: nasce de ovos, quase sempre do %s." % Ovos.info(melhor).nome
	return NAO_VIU + "Explore os reinos para descobrir quem se esconde nesta sombra."


## Zonas onde a espécie aparece: [{mapa, reino, zona, chance}], a melhor primeiro. chance = por encontro na zona.
static func zonas_da_especie(id: String, nivel: int, percepcao := 0) -> Array:
	var r: Array = []
	var pesos := _pesos(nivel, percepcao)
	var resto := 1.0 - _chance_especiais()
	for mid in MAPAS:
		var m := mapa(mid)
		for z in m.zonas:
			var lista: Array = z.get("especies", [])
			if not id in lista:
				continue
			var total := 0.0
			for e in lista:
				total += Campanha._peso(e, pesos, nivel) * Eventos.peso(e)
			var p := Campanha._peso(id, pesos, nivel) * Eventos.peso(id)
			r.append({"mapa": mid, "reino": nome_reino(mid), "zona": String(z.nome),
				"chance": resto * p / total if total > 0.0 else 0.0})
	r.sort_custom(func(a, b): return float(a.chance) > float(b.chance))
	return r


## Espécies da missão ativa: as que têm o elemento pedido por uma missão de captura.
static func pedidas_por_missao(j: Jogador, id: String) -> bool:
	for mid in Missoes.ativas(j):
		var obj: Dictionary = Missoes.def(mid).objetivo
		if String(obj.get("tipo", "")) != "capturar":
			continue
		if not obj.has("elemento") or String(obj.elemento) in Dados.especies[id].elementos:
			return true
	return false


# ---------------------------------------------------------------- viagem

static func registrar_visita(j: Jogador, mapa_id: String, agora: int) -> void:
	if not mapa_id in MAPAS:
		return
	var v: Dictionary = j.mundo.get("visitas", {})
	v[mapa_id] = agora
	j.mundo["visitas"] = v


## A viagem até o reino é grátis se ele foi visitado nas últimas gratis_horas (senão gasta 1 Bússola de Rastreio).
static func gratis(j: Jogador, mapa_id: String, agora: int) -> bool:
	var quando := int(j.mundo.get("visitas", {}).get(mapa_id, -1))
	return quando >= 0 and agora - quando <= int(cfg().gratis_horas) * 3600 and agora >= quando


## Pode ir? Retorna "" ou o motivo.
static func pode_ir(j: Jogador, mapa_id: String, agora: int) -> String:
	if not desbloqueado(j):
		return "O Mapa de Rastreio abre no nível %d de mago." % int(cfg().nivel)
	if gratis(j, mapa_id, agora) or j.inventario.quantidade("bussola_rastreio") > 0:
		return ""
	return "Você precisa de 1 Bússola de Rastreio (ou ter visitado o reino nas últimas %d h)." % int(cfg().gratis_horas)


## Primeira célula da zona alcançada a pé desde a chegada do mapa (a entrada da zona do lado de quem chega).
static func entrada_da_zona(m: Mapa, nome_zona: String) -> Vector2i:
	var ini := m.chegada
	if not m.passavel(ini):
		var s: Array[Vector2i] = m.encontrar("S")
		ini = s[0] if not s.is_empty() else Vector2i(m.largura / 2, m.altura / 2)
	var visto := {ini: true}
	var fila: Array[Vector2i] = [ini]
	var i := 0
	while i < fila.size():
		var c: Vector2i = fila[i]
		i += 1
		if String(m.zona_em(c).get("nome", "")) == nome_zona and m.porta_em(c).is_empty():
			return c
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not visto.has(n) and m.passavel(n) and m.porta_em(n).is_empty():
				visto[n] = true
				fila.append(n)
	return Vector2i(-1, -1)


## Centro da zona (para a seta do HUD).
static func centro_da_zona(m: Mapa, nome_zona: String) -> Vector2i:
	for z in m.zonas:
		if String(z.nome) == nome_zona:
			var r: Array = z.ret
			return Vector2i((int(r[0]) + int(r[2])) / 2, (int(r[1]) + int(r[3])) / 2)
	return Vector2i(-1, -1)


## Começa o rastreio: gasta a bússola se precisar e guarda o alvo (seta no HUD e isca por isca_min minutos).
## Retorna {ok, motivo, gastou, entrada}.
static func iniciar(j: Jogador, especie: String, mapa_id: String, zona: String, agora: int) -> Dictionary:
	var motivo := pode_ir(j, mapa_id, agora)
	if motivo != "":
		return {"ok": false, "motivo": motivo}
	var entrada := entrada_da_zona(mapa(mapa_id), zona)
	if entrada == Vector2i(-1, -1):
		return {"ok": false, "motivo": "Não achei um caminho até essa zona."}
	var gastou := false
	if not gratis(j, mapa_id, agora):
		j.inventario.remover("bussola_rastreio", 1)
		gastou = true
	j.mundo["rastreio"] = {"especie": especie, "mapa": mapa_id, "zona": zona, "isca_s": float(cfg().isca_min) * 60.0}
	j.diario["rastreios"] = int(j.diario.get("rastreios", 0)) + 1
	return {"ok": true, "motivo": "", "gastou": gastou, "entrada": entrada}


static func alvo(j: Jogador) -> Dictionary:
	return j.mundo.get("rastreio", {})


static func encerrar(j: Jogador) -> void:
	j.mundo.erase("rastreio")


## A isca conta o tempo de jogo dentro do mapa rastreado.
static func avancar(j: Jogador, mapa_id: String, dt: float) -> void:
	var a := alvo(j)
	if a.is_empty() or String(a.mapa) != mapa_id:
		return
	a.isca_s = maxf(0.0, float(a.get("isca_s", 0.0)) - dt)


## Lista de espécies do encontro com a isca: a rastreada pesa isca_peso (repete na lista). Lendárias e as
## fora da lista da zona não mudam; Cintilante é sorteado depois e também não muda.
static func com_isca(j: Jogador, mapa_id: String, nome_zona: String, especies: Array) -> Array:
	var a := alvo(j)
	if a.is_empty() or String(a.mapa) != mapa_id or String(a.zona) != nome_zona or float(a.get("isca_s", 0.0)) <= 0.0:
		return especies
	var id := String(a.especie)
	if not id in especies or String(Dados.especies[id].raridade) in Dados.LENDARIAS:
		return especies
	var r := especies.duplicate()
	for i in int(cfg().isca_peso) - 1:
		r.append(id)
	return r
