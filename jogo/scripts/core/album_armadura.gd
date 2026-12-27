class_name AlbumArmadura
extends RefCounted
## Álbum de armaduras (E11, aprovado em 27/12): cada peça diferente que o mago acha fica registrada para sempre, mesmo
## se for desmontada. Dá título e moldura do retrato, NUNCA força. Números em data/armaduras.json → album.
## Save: Jogador.mundo.armadura.album {"chapeu_fogo": raridades achadas (bits)}, album_novas [chaves ainda não vistas],
## album_marcos [prêmios já avisados]; Jogador.mundo.moldura_ficha = moldura escolhida ("" = a melhor que tiver).


static func cfg() -> Dictionary:
	return Armadura.cfg().album


static func total() -> int:
	return Armadura.ORDEM.size() * Armadura.cfg().conjuntos.size()


static func chave(peca: String, conj: String) -> String:
	return "%s_%s" % [peca, conj]


## O álbum. Quem já tinha peças antes dele existir começa com elas registradas.
static func estado(j: Jogador) -> Dictionary:
	var e := Armadura.estado(j)
	if not e.get("album") is Dictionary:
		e["album"] = {}
		e["album_novas"] = []
		e["album_marcos"] = []
		for p in e.pecas:
			registrar(j, p)
	return e.album


static func registrar(j: Jogador, p: Dictionary) -> void:
	var a := estado(j)
	var e := Armadura.estado(j)
	var k := chave(String(p.peca), String(p.conj))
	if not a.has(k):
		(e.album_novas as Array).append(k)
	a[k] = int(a.get(k, 0)) | (1 << Armadura.RARIDADES.find(String(p.rar)))
	for m in marcos(j):
		if m.feito and not String(m.id) in e.album_marcos:
			(e.album_marcos as Array).append(String(m.id))
			j.avisos.append({"recompensa": [String(m.icone), "Álbum de armaduras", String(m.aviso), String(m.cor)]})


static func tem(j: Jogador, peca: String, conj: String, rar := "") -> bool:
	var v := int(estado(j).get(chave(peca, conj), 0))
	return v > 0 if rar == "" else (v & (1 << Armadura.RARIDADES.find(rar))) != 0


## A melhor raridade já achada desta peça ("" = nenhuma).
static func melhor(j: Jogador, peca: String, conj: String) -> String:
	var r := ""
	for x in Armadura.RARIDADES:
		if tem(j, peca, conj, x):
			r = x
	return r


static func achadas(j: Jogador, rar := "") -> int:
	var n := 0
	for c in Armadura.cfg().conjuntos:
		n += do_reino(j, c, rar)
	return n


static func do_reino(j: Jogador, conj: String, rar := "") -> int:
	return Armadura.ORDEM.filter(func(s): return tem(j, s, conj, rar)).size()


static func nova(j: Jogador, peca: String, conj: String) -> bool:
	estado(j)
	return chave(peca, conj) in Armadura.estado(j).album_novas


static func ver(j: Jogador) -> void:
	estado(j)
	(Armadura.estado(j).album_novas as Array).clear()


# ================================================================ prêmios (só de mostrar)

static func texto_titulo(j: Jogador, conj: String) -> String:
	return "%s %s" % ["Maga" if j.genero == "menina" else "Mago", Armadura.cfg().conjuntos[conj].de]


static func _feito_moldura(j: Jogador, m: Dictionary) -> bool:
	return achadas(j, String(m.get("rar", ""))) >= int(m.pecas)


## Tudo que o álbum dá: [{id, feito, aviso, icone, cor}].
static func marcos(j: Jogador) -> Array:
	var r: Array = []
	for c in Armadura.cfg().conjuntos:
		r.append({"id": "reino_" + c, "feito": do_reino(j, c) >= Armadura.ORDEM.size(), "icone": Armadura.icone("chapeu", c), "cor": Armadura.cfg().conjuntos[c].cor,
			"aviso": "Conjunto %s completo! Título novo: \"%s\". Use na Ficha do Mago." % [Armadura.cfg().conjuntos[c].nome, texto_titulo(j, c)]})
	for m in cfg().molduras:
		r.append({"id": "moldura_" + String(m.id), "feito": _feito_moldura(j, m), "icone": "arm_manto_vento", "cor": m.cor,
			"aviso": "%s para o seu retrato. Escolha no Álbum." % m.nome})
	return r


## Títulos para `Conquistas.titulos`: um por reino completo e um pelo álbum inteiro.
static func titulos(j: Jogador) -> Array:
	var r: Array = []
	if not j.mundo.has("armadura"):
		return r
	for c in Armadura.cfg().conjuntos:
		if do_reino(j, c) >= Armadura.ORDEM.size():
			r.append({"id": "album:" + c, "texto": texto_titulo(j, c)})
	if achadas(j) >= total():
		r.append({"id": "album:todas", "texto": String(cfg()["titulo_f" if j.genero == "menina" else "titulo"])})
	return r


## Molduras do retrato que o mago já tem: [{id, nome, arte}], as do Circuito e as do álbum.
static func molduras(j: Jogador) -> Array:
	var r: Array = []
	var ci := Circuito.moldura(j)
	if j.mundo.has("armadura"):
		for m in cfg().molduras:
			if _feito_moldura(j, m):
				r.append({"id": "album_" + String(m.id), "nome": String(m.nome), "arte": "res://arte/ui/moldura_album_%s.png" % m.id})
	if ci != "":  # a do Circuito por último: continua sendo a que aparece sozinha
		r.append({"id": "circuito_" + ci, "nome": "Moldura do Circuito", "arte": "res://arte/ui/moldura_circuito_%s.png" % ci})
	return r


## A arte da moldura em uso ("" = nenhuma). Sem escolha, vale a última da lista.
static func arte_moldura(j: Jogador) -> String:
	var l := molduras(j)
	var esc := String(j.mundo.get("moldura_ficha", ""))
	if esc == "nenhuma" or l.is_empty():
		return ""
	for m in l:
		if m.id == esc:
			return m.arte
	return l[-1].arte


static func usando(j: Jogador, id: String) -> bool:
	var a := arte_moldura(j)
	return a == "" if id == "nenhuma" else molduras(j).any(func(m): return m.id == id and m.arte == a)


static func escolher_moldura(j: Jogador, id: String) -> void:
	j.mundo["moldura_ficha"] = id
