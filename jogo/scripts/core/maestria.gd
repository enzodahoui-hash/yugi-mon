class_name Maestria
extends RefCounted
## Maestria por espécie (V3): cinco graus por linha evolutiva, contados pelas capturas da linha; o último pede também
## vitórias em batalha. Dá moldura no Bestiário e as páginas do diário de campo. Nada de ataque nem defesa.
## Textos e números em data/maestria.json. Save: jogador.diario.maestria = {espécie inicial: maior grau alcançado}.

static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/maestria.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func metas(base: String) -> Array:
	return cfg().capturas_lendaria if String(Dados.especies[base].raridade) in ["lendaria", "suprema"] else cfg().capturas


static func capturas(j: Jogador, base: String) -> int:
	return int(j.diario.especies_capturadas.get(base, 0))


## Vitórias em batalha de todas as criaturas da linha que estão com o mago.
static func vitorias(j: Jogador, base: String) -> int:
	var n := 0
	for m in j.estabulo:
		if Progressao.especie_base(m.especie_id) == base:
			n += int(m.estatisticas.get("vitorias", 0))
	return n


## 0 (nenhum) a 5. Soltar criaturas não faz perder o grau.
static func grau(j: Jogador, base: String) -> int:
	if j == null or not Dados.especies.has(base):
		return 0
	var q := capturas(j, base)
	var g := 0
	for n in metas(base):
		if q >= int(n):
			g += 1
	if g == 5 and guardado(j, base) < 5 and vitorias(j, base) < int(cfg().feito_vitorias):
		g = 4
	return maxi(g, guardado(j, base))


static func guardado(j: Jogador, base: String) -> int:
	return int(j.diario.get("maestria", {}).get(base, 0))


static func info(g: int) -> Dictionary:
	return cfg().graus[clampi(g, 1, 5) - 1]


## Anota o grau alcançado. Devolve o grau novo, ou 0 se nada mudou.
static func conferir(j: Jogador, base: String) -> int:
	var g := grau(j, base)
	if g <= guardado(j, base):
		return 0
	(j.diario.get_or_add("maestria", {}) as Dictionary)[base] = g
	return g


## Aviso para a tela quando uma captura sobe o grau (o 1º grau não avisa: a captura nova já tem a festa dela).
static func ao_capturar(j: Jogador, base: String) -> void:
	var antes := maxi(guardado(j, base), 0)
	var q := capturas(j, base) - 1  # quem já tinha o grau antes de a Maestria existir não recebe aviso atrasado
	for n in metas(base):
		if q >= int(n):
			antes = maxi(antes, mini(4, (metas(base) as Array).find(n) + 1))
	var g := conferir(j, base)
	if g >= 2 and g > antes:
		var tem_pagina := g <= 4
		j.avisos.append({"recompensa": ["res://arte/criaturas/%s.png" % base, "Maestria: %s" % info(g).nome,
			"%s, grau %d de 5. %s" % [Dados.especies[base].nome, g, "Página nova no diário do Bestiário." if tem_pagina else "Moldura completa no Bestiário."], String(info(g).cor)]})


## As 3 páginas do diário: [{texto, grau, aberta}].
static func paginas(j: Jogador, base: String) -> Array:
	var r: Array = []
	var g := grau(j, base)
	for i in 3:
		r.append({"texto": String(cfg().diario[base][i]), "grau": i + 2, "aberta": g >= i + 2})
	return r


## O que falta para o próximo grau, em texto curto.
static func falta(j: Jogador, base: String) -> String:
	var g := grau(j, base)
	if g >= 5:
		return "Maestria completa."
	var n := int(metas(base)[g])
	var q := capturas(j, base)
	var t := "Próximo grau: %d de %d capturas" % [mini(q, n), n]
	if g == 4:
		t += " e %d de %d vitórias com ela" % [mini(vitorias(j, base), int(cfg().feito_vitorias)), int(cfg().feito_vitorias)]
	return t + "."


## Graus somados de todas as linhas (para o topo do Bestiário).
static func total(j: Jogador) -> int:
	var t := 0
	for base in j.diario.especies_capturadas:
		t += grau(j, String(base))
	return t
