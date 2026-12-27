class_name Conquistas
extends RefCounted
## Conquistas, medalhas e títulos (Fase O). Dados em data/conquistas.json.
## O progresso é lido do próprio save (diário, estábulo, casa...), então quem já jogou bastante recebe
## tudo o que já fez na primeira conferida. Cada conquista dá o prêmio na hora e uma medalha com bônus
## fixo em ataque, defesa e vida de todas as criaturas (soma com os espíritos, teto de 10%).
## Save: Jogador.conquistas {id: hora unix} e Jogador.titulo_ativo.

const MEDALHAS := ["bronze", "prata", "ouro", "platina"]
static var _cfg: Dictionary = {}
static var _por_id: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/conquistas.json"))
		_cfg = d if d is Dictionary else {}
		for c in _cfg.get("conquistas", []):
			_por_id[String(c.id)] = c
	return _cfg


static func lista(cat := "") -> Array:
	var l: Array = cfg().conquistas
	return l if cat == "" else l.filter(func(c): return String(c.cat) == cat)


static func info(id: String) -> Dictionary:
	cfg()
	return _por_id.get(id, {})


static func medalha(id: String) -> Dictionary:
	return cfg().medalhas[String(info(id).get("medalha", "bronze"))]


static func feita(j: Jogador, id: String) -> bool:
	return j.conquistas.has(id)


# ================================================================ progresso

## Tudo o que precisa percorrer o estábulo, contado uma vez só por conferida.
static func retrato(j: Jogador) -> Dictionary:
	var r := {"nivel": 0, "pm": 0, "iv": 0, "no_topo": 0, "formas": {}, "raridade": {}}
	var topo := int(Dados.progressao.mistico.nivel_max)
	for id in j.diario.especies_capturadas:
		r.formas[String(id)] = true
	var ev = j.diario.get("evolucoes", {})
	if ev is Dictionary:
		for id in ev:
			r.formas[String(id)] = true
	for m in j.estabulo:
		r.nivel = maxi(r.nivel, m.nivel)
		r.pm = maxi(r.pm, m.pm())
		r.iv = maxi(r.iv, m.iv_porcento())
		if m.nivel >= topo:
			r.no_topo += 1
		r.formas[m.especie_id] = true
	for id in r.formas:
		var rar := String(Dados.especies.get(id, {}).get("raridade", ""))
		r.raridade[rar] = int(r.raridade.get(rar, 0)) + 1
		if rar in ["mitica", "suprema"]:  # mítica também conta como lendária
			r.raridade["lendaria"] = int(r.raridade.get("lendaria", 0)) + 1
	return r


## Um contador do diário: número, ou a soma de um dicionário {id: quantos}.
static func contador(j: Jogador, chave: String) -> int:
	var v = j.diario.get(chave, 0)
	if v is Dictionary:
		var t := 0
		for k in v:
			t += int(v[k])
		return t
	return int(v)


static func _do_tipo(tipo: String) -> Array:
	var l: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if e.has("festa"):  # quem só aparece numa época não trava as conquistas de tipo
			continue
		if tipo in e.get("elementos", []) or String(e.get("classe", "")) == tipo:
			l.append(id)
	return l


## Quanto o jogador já fez desta conquista (na mesma unidade da meta).
static func valor(j: Jogador, c: Dictionary, ret: Dictionary) -> int:
	var arg := String(c.get("arg", ""))
	match String(c.tipo):
		"diario":
			return contador(j, arg)
		"caminho":  # número dentro de um sistema do diário: "torre_sem_fim/recorde"
			var par := arg.split("/")
			return int((j.diario.get(par[0], {}) as Dictionary).get(par[1], 0))
		"eclipse":  # temporadas em que chegou à divisão mais alta, com a de agora
			var ci: Dictionary = j.diario.get("circuito", {})
			var ult: int = (Circuito.cfg().divisoes as Array).size() - 1
			var n := 1 if int(ci.get("topo", 0)) == ult else 0
			for x in ci.get("titulos", []):
				if int(x.div) == ult:
					n += 1
			return n
		"maestria":
			return Maestria.total(j)
		"placar":
			return int(PlacarOrdens.estado(j).vitorias)
		"nivel_mago":
			return j.nivel
		"horas":
			return int(float(j.diario.get("tempo_jogo_s", 0.0)) / 3600.0)
		"bestiario":
			return int(100.0 * ret.formas.size() / maxi(1, Dados.total_bestiario(ret.formas)))
		"raridade":
			return int(ret.raridade.get(arg, 0))
		"tipo_pct":
			var l := _do_tipo(arg)
			var n := 0
			for id in l:
				if ret.formas.has(id):
					n += 1
			return int(100.0 * n / maxi(1, l.size()))
		"mistico":
			return int(ret[arg])
		"misticos_no_topo":
			return int(ret.no_topo)
		"raid":
			return int(j.raid.get(arg, 0))
		"torres":  # ginásios de rua tomados (a mesma torre conta de novo)
			return int(Ginasios.estado(j).conquistas)
		"torres_reinos":
			return Ginasios.estado(j).mapas_tomados.size()
		"amizade":
			var melhor := 0
			for uid in Companheiro.estado(j).pontos:
				melhor = maxi(melhor, Companheiro.nivel(j, String(uid)))
			return melhor
		"insignias":
			return j.insignias.size()
		"cronica":  # "paginas" ou o tipo de história concluída ("cronica", "lado")
			return Cronica.paginas(j).size() if arg == "paginas" else Cronica.quantas(j, arg)
		"conhecidos":
			return Falas.conhecidos(j)
		"oficio":
			return Oficios.nivel(j, arg)
		"semana":
			return int(Eventos.estado(j).get(arg, 0))
		"receitas":
			return Oficios.estado(j).receitas.size()
		"ligas":
			var n := 0
			for t in j.liga:
				if bool((j.liga[t] as Dictionary).get("vencida", false)):
					n += 1
			return n
		"aulas":
			var n := 0
			for t in j.aulas_feitas:
				var a = j.aulas_feitas[t]
				n += a.size() if a is Array or a is Dictionary else int(a)
			return n
		"mundo":
			return 1 if bool(j.mundo.get(arg, false)) else 0
		"cartas":
			var n := 0
			for id in j.inventario.cartas:
				if int(j.inventario.cartas[id]) > 0:
					n += 1
			return n
		"talentos":
			return j.talentos.size()
		"oficina":
			return maxi(0, j.oficina.size() - 2)  # a picareta e os móveis comuns já vêm de graça
		"oficina_tem":
			return 1 if arg in j.oficina else 0
		"espiritos":
			return j.espiritos.size()
		"espiritos_raridade":
			var n := 0
			for id in j.espiritos:
				if String(Espiritos.dados(id).get("raridade", "")) == arg:
					n += 1
			return n
		"espirito_estrelas":
			var melhor := 0
			for id in j.espiritos:
				melhor = maxi(melhor, Espiritos.estrelas(j, id))
			return melhor
		"reliquias":  # peças diferentes: com a Fusão, as repetidas chegam aos montes
			var ids := {}
			for r in j.reliquias:
				ids[String(r.id)] = true
			return ids.size()
		"reliquia_nivel":
			var melhor := 0
			for r in j.reliquias:
				melhor = maxi(melhor, int(r.get("nivel", 0)))
			return melhor
		"casa_nivel":
			return Casa.nivel(j)
		"pet":
			return 1 if Lar.pet(j) != null else 0
		"trajes":
			return j.trajes.size()
		"rotina_recorde":
			return int(Rotina.estado(j).recorde)
	push_warning("Conquista com tipo desconhecido: %s" % c.tipo)
	return 0


## 0.0 a 1.0 (feita = 1.0 mesmo que o número caia depois, ex.: vendeu a criatura).
static func fracao(j: Jogador, c: Dictionary, ret: Dictionary) -> float:
	return 1.0 if feita(j, String(c.id)) else clampf(float(valor(j, c, ret)) / maxf(1.0, float(c.meta)), 0.0, 1.0)


# ================================================================ entregar

## Confere tudo e entrega o que foi feito agora. Retorna as conquistas novas.
static func verificar(j: Jogador) -> Array:
	var novas: Array = []
	var ret := retrato(j)
	for c in lista():
		if feita(j, String(c.id)) or valor(j, c, ret) < int(c.meta):
			continue
		j.conquistas[String(c.id)] = int(Time.get_unix_time_from_system())
		for it in premio(j, String(c.id)):
			Rotina.dar(j, String(it[0]), int(it[1]))
		novas.append(c)
	if j.titulo_ativo == "":  # o primeiro título já entra sozinho
		for c in novas:
			if c.has("titulo"):
				j.titulo_ativo = String(c.id)
				break
	return novas


static func premio(j: Jogador, id: String) -> Array:
	var p: Array = medalha(id).premio
	if Rotina.tem_bau(j):
		return p
	return p.map(func(it): return ["selo_ouro", 3] if String(it[0]).begins_with("bau_espiritual") else it)


## Medalhas ganhas por tipo: {bronze: n, ...}.
static func medalhas(j: Jogador) -> Dictionary:
	var r := {"bronze": 0, "prata": 0, "ouro": 0, "platina": 0}
	for id in j.conquistas:
		if not info(id).is_empty():
			r[String(info(id).medalha)] += 1
	return r


## Bônus fixo das medalhas em ataque, defesa e vida (fração, com teto).
static func bonus(j: Jogador) -> float:
	var t := 0.0
	var m := medalhas(j)
	for k in m:
		t += int(m[k]) * float(cfg().medalhas[k].bonus)
	return minf(float(cfg().teto_bonus), t)


## As que estão mais perto de sair (para "Quase lá" na ficha). Secretas ficam de fora.
static func quase(j: Jogador, n := 3) -> Array:
	var ret := retrato(j)
	var l: Array = []
	for c in lista():
		if not feita(j, String(c.id)) and not bool(c.get("secreta", false)):
			l.append([fracao(j, c, ret), c])
	l.sort_custom(func(a, b): return a[0] > b[0])
	return l.slice(0, n).map(func(x): return x[1])


# ================================================================ títulos

static func _texto_titulo(j: Jogador, c: Dictionary) -> String:
	return String(c.titulo[1 if j.genero == "menina" else 0]) if c.has("titulo") else ""


## Todos os títulos que o mago pode usar: [{id, texto}]. Junta os que já existiam (Liga, conjuntos da
## casa e companheiro) com os das conquistas.
static func titulos(j: Jogador) -> Array:
	var r: Array = []
	for c in lista():
		if c.has("titulo") and feita(j, String(c.id)):
			r.append({"id": String(c.id), "texto": _texto_titulo(j, c)})
	for t in j.liga:
		if bool((j.liga[t] as Dictionary).get("vencida", false)):
			r.append({"id": "liga:" + String(t), "texto": "%s da %s" % ["Campeã" if j.genero == "menina" else "Campeão", String(Interiores.liga(String(t)).get("nome", "Liga"))]})
	for d in Circuito.titulos(j):
		r.append({"id": "circuito:%d" % d, "texto": Circuito.texto_titulo(j, d)})
	if int((j.diario.get("desafio_mes", {}) as Dictionary).get("completos", 0)) > 0:
		r.append({"id": "desafio_mes", "texto": String(DesafioMes.cfg()["titulo_f" if j.genero == "menina" else "titulo"])})
	r.append_array(AlbumArmadura.titulos(j))
	for t in Casa.titulos(j):
		r.append({"id": "casa:" + String(t), "texto": String(t)})
	if Companheiro.titulo(j) != "":
		r.append({"id": "companheiro", "texto": Companheiro.titulo(j)})
	return r


## O título em uso ("" se nenhum, ou se ele deixou de valer).
static func titulo(j: Jogador) -> String:
	if j.titulo_ativo == "" or j.titulo_ativo == "nenhum":
		return ""
	for t in titulos(j):
		if String(t.id) == j.titulo_ativo:
			return String(t.texto)
	return ""
