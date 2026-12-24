class_name Lugares
extends RefCounted
## Lugares de uma cidade: quais são, onde fica a porta, que símbolo usam e para que servem.
## Alimenta os letreiros, a faixa com o nome, o minimapa e o Painel da Cidade. Textos em data/lugares.json;
## as portas vêm de data/interiores.json e das letras do próprio mapa.

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/lugares.json"))
		_dados = d if d is Dictionary else {"tipos": {}, "letras": {}, "ordem": []}
	return _dados


static func info(tipo: String) -> Dictionary:
	return dados().tipos.get(tipo, {})


## int_mercado_fogo -> mercado; int_escola_fogo_saguao -> escola; int_morada_fogo_1 -> morada; casa_jogador_2 -> casa
static func tipo_do_interior(mapa_id: String) -> String:
	if Casa.eh_casa(mapa_id):
		return "casa"
	var p := mapa_id.split("_")
	if p.size() < 2 or p[0] != "int":
		return ""
	return "escola" if p[1] == "academia" else p[1]  # a escola da Cidade de Ozne


## [{tipo, nome, faz, portas: Array[Vector2i], interagir, em_breve}], uma entrada por prédio.
static func da_cidade(m: Mapa) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	if m == null or not m.exterior:
		return r
	var por_nome := {}
	var com_porta := {}  # tipos que já têm interior (a letra do prédio não entra de novo)
	var chaves: Array = m.portas.keys()
	chaves.sort()
	for k in chaves:
		var pt: Dictionary = m.portas[k]
		var tipo := tipo_do_interior(String(pt.get("mapa", "")))
		if tipo == "":
			continue
		var p: PackedStringArray = String(k).split(",")
		var cel := Vector2i(int(p[0]), int(p[1]))
		var chave: String = "%s_%s" % [tipo, k] if tipo == "morada" else tipo
		if por_nome.has(chave):
			por_nome[chave].portas.append(cel)
			continue
		var i := info(tipo)
		var celulas: Array[Vector2i] = [cel]
		var l := {"tipo": tipo, "nome": String(pt.get("nome", i.get("nome", ""))), "faz": String(pt.get("faz", i.get("faz", ""))),
			"portas": celulas, "interagir": false, "em_breve": false}
		if tipo == "covil":
			l.nome = String(i.get("nome", l.nome))
		por_nome[chave] = l
		com_porta[tipo] = true
		r.append(l)
	var letras: Dictionary = dados().get("letras_por_mapa", {}).get(m.id, dados().letras)
	for t in letras:
		var tipo2 := String(letras[t])
		if com_porta.has(tipo2):
			continue
		var cels := m.encontrar(t)
		if cels.is_empty():
			continue
		var porta := String(Mapa.PREDIOS.get(t, ""))
		var alvos := m.encontrar(porta) if porta != "" else cels
		if alvos.is_empty():
			alvos = cels
		if alvos.any(func(c): return m.portas.has("%d,%d" % [c.x, c.y])):
			continue  # a porta deste prédio já leva a outro lugar (a Taverna fica no prédio da Guilda)
		var i2 := info(tipo2)
		r.append({"tipo": tipo2, "nome": String(i2.get("nome", "")), "faz": String(i2.get("faz", "")), "portas": alvos,
			"interagir": true, "em_breve": bool(i2.get("em_breve", false))})
	var ordem: Array = dados().ordem
	r.sort_custom(func(a, b):
		var ia := ordem.find(a.tipo)
		var ib := ordem.find(b.tipo)
		return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99))
	return r
