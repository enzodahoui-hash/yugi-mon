class_name TelaFusaoReliquias
extends TelaFusao
## Fusão de Relíquias: a mesma tela da Fusão de Espíritos, com as peças soltas da bolsa. Regras em Reliquias.fundir.
## Uma vaga guarda o uid da peça. Sai uma peça do conjunto de uma das que entraram.


func _palavras() -> Dictionary:
	return {"titulo": "Fusão de Relíquias", "outra": "Espíritos", "um": "relíquia", "varios": "relíquias", "icone": "reliquia_",
		"guardado": "solta", "sai": "sair uma relíquia",
		"plural": {"comum": "comuns", "rara": "raras", "epica": "épicas", "lendaria": "lendárias"},
		"regra": "As presas num espírito nunca entram, e as fortalecidas só entram se você tocar nelas. A que sair será de um dos conjuntos do círculo.",
		"lendario": "%d lendárias soltas chamam uma que ainda falta",
		"onde": "Elas caem em batalhas, totens, mina, torres, raids e baús.",
		"dica": "Quer certeza? Na Forja da casa, 3 viram 1 sem sorteio, pagando Aço Negro.",
		"po": "+%d Pó Espiritual. Metade do Aço dos níveis também voltou."}


func _ordem() -> Array:
	return Reliquias.RARIDADES


func _receita() -> Dictionary:
	return Reliquias.receita(grau)


func _prontas(r: String) -> int:
	return Reliquias.fusoes_prontas(jogador, r)


func _total(r: String) -> int:
	return Reliquias.para_fundir(jogador, r, true).size()


func _falta() -> int:
	return Reliquias.falta_promessa(jogador, grau)


func _cor(r: String) -> Color:
	return Reliquias.cor(r)


func _nome(r: String) -> String:
	return String(Reliquias.cfg().raridades[r].nome)


func _imagem(id: String) -> Texture2D:
	return load("res://arte/itens/%s.png" % Reliquias.icone(id))


func _nome_de(id: String) -> String:
	return String(Reliquias.peca(id).nome)


func _id_da_vaga(v: String) -> String:
	return String(Reliquias.buscar(jogador, v).get("id", ""))


func _efeito_novo(id: String) -> String:
	return "%s  ·  conjunto %s" % [Reliquias.texto_efeito({"id": id, "raridade": String(res.raridade), "nivel": 1}), Reliquias.conjunto(id).nome]


func _escolher(ja: Array) -> Array:
	return Reliquias.escolher(jogador, grau, ja)


func _fundir_um() -> Dictionary:
	return Reliquias.fundir(jogador, grau, vagas, _rng)


func _fundir_muitos() -> Array:
	return Reliquias.fundir_tudo(jogador, grau, _rng)


func _po_das_vagas() -> int:
	return vagas.size() * int(Reliquias.cfg().raridades[grau].po_desmontar)


func _desfazer() -> int:
	var po := _po_das_vagas()
	for u in vagas:
		Reliquias.desmontar(jogador, String(u))
	return po


## Uma carta por peça e nível; as de nível 1 que mais sobram primeiro, as fortalecidas no fim.
func _guardados() -> Array:
	var pilhas := {}
	for r in Reliquias.para_fundir(jogador, grau, true):
		var k := "%s|%d" % [r.id, int(r.nivel)]
		if not pilhas.has(k):
			var nv := int(r.nivel)
			pilhas[k] = {"id": String(r.id), "nivel": nv, "resta": 0, "n": 0, "tem": true, "pegar": "", "selo": "nv %d" % nv if nv > 1 else "",
				"nota": "%s\n%s" % [Reliquias.texto_efeito(r), Reliquias.conjunto(r.id).nome]}
		pilhas[k].n += 1
		if not String(r.uid) in vagas:
			pilhas[k].resta += 1
			pilhas[k].pegar = String(r.uid)
	var l := pilhas.values()
	l.sort_custom(func(a, b): return (a.nivel < b.nivel) if a.nivel != b.nivel else (a.n > b.n if a.n != b.n else String(a.id) < String(b.id)))
	return l


func _amostra() -> Array:
	return Reliquias.escolher(jogador, grau).map(func(u): return _id_da_vaga(String(u)))


func _carta_premio(id: String, n: int, r: String) -> Dictionary:
	return {"item": Reliquias.icone(id), "nome": _nome_de(id), "qtd": n, "cor": _cor(r).to_html(false)}
