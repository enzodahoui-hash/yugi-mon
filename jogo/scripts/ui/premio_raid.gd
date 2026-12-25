class_name PremioRaid
extends Control
## Painel do fim da raid: tudo o que ela rendeu, em ícone e quantidade, até o jogador tocar em Continuar.
## Antes o prêmio passava em avisos de canto e as primeiras linhas sumiam antes de o mapa voltar.

signal fechou

const POR_LINHA := 6
const MAX_ITENS := 12
const LARG_ITEM := 112.0

var btn: Button  # testes
var itens: Array = []  # [id, quantidade]


## O que o jogador tem agora, para comparar depois do prêmio.
static func retrato(j: Jogador) -> Dictionary:
	var d: Dictionary = j.inventario.itens.duplicate()
	d["aco"] = j.inventario.aco_negro
	d["essencia"] = j.inventario.essencia_arcana
	d["mistica"] = j.inventario.essencia_mistica
	return d


## Só o que aumentou, com as moedas primeiro.
static func ganhos(antes: Dictionary, depois: Dictionary) -> Array:
	var r: Array = []
	for id in ["aco", "essencia", "mistica"]:
		var q := int(depois.get(id, 0)) - int(antes.get(id, 0))
		if q > 0:
			r.append([id, q])
	for id in depois:
		var q := int(depois[id]) - int(antes.get(id, 0))
		if q > 0 and not id in ["aco", "essencia", "mistica"]:
			r.append([id, q])
	return r


## Linhas que os ícones não contam: captura, espíritos, relíquias, cartas, nível, aprendizes.
static func linhas(textos: Array) -> Array:
	return textos.filter(func(t): return not (String(t).begins_with("Raid vencida!") or String(t).begins_with("Frutas:") or String(t).ends_with("Pó Espiritual") or String(t).ends_with("Seiva Arcana")))


func montar(lista: Array, textos: Array, estrelas: int) -> void:
	itens = lista.slice(0, MAX_ITENS)
	size = Vector2(1280, 720)
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.01, 0.07, 0.78)
	veu.size = size
	add_child(veu)
	var txt := linhas(textos).slice(0, 7)
	var alt_itens := ceili(itens.size() / float(POR_LINHA)) * 104
	var alt := 128 + alt_itens + txt.size() * 28 + 92
	var p := PecasGinasio.painel(self, Rect2(270, (720 - alt) / 2.0, 740, alt), Color("#1d1430"), Tema.OURO, 4, 20)
	PecasGinasio.texto(p, "Raid vencida!", 38, Tema.OURO, Rect2(0, 18, 740, 52), 1, true)
	PecasGinasio.texto(p, "Fenda de %d estrela%s" % [estrelas, "" if estrelas == 1 else "s"], 17, Tema.TEXTO_SUAVE, Rect2(0, 74, 740, 26), 1)
	for i in itens.size():
		var na_linha := mini(POR_LINHA, itens.size() - i / POR_LINHA * POR_LINHA)
		var x := 370 - na_linha * 56 + i % POR_LINHA * 112
		item(p, String(itens[i][0]), int(itens[i][1]), Vector2(x, 112 + i / POR_LINHA * 104))
	for i in txt.size():
		PecasGinasio.texto(p, String(txt[i]), 17, Tema.TEXTO, Rect2(24, 122 + alt_itens + i * 28, 692, 26), 1)
	btn = PecasGinasio.botao(p, "Continuar", Rect2(260, alt - 74, 220, 54), func(): fechou.emit(), true, 20)


## Um prêmio: ícone, quantidade e nome (também usado no fim das lutas do mapa).
static func item(p: Control, id: String, qtd: int, onde: Vector2) -> void:
	var nome := "Seiva Arcana" if id == "mistica" else Rotina.nome_item(id)
	if id.begins_with("frag_"):
		nome = "Fragmentos"
		var esp := id.trim_prefix("frag_")
		if Dados.especies.has(esp):  # fragmento não tem ícone próprio: mostra de quem ele é
			PecasGinasio.criatura(p, Mistico.criar(esp, 1, RandomNumberGenerator.new()), Rect2(onde + Vector2(30, 0), Vector2(52, 52)))
			nome = "Frag. " + String(Dados.especies[esp].nome)
	else:
		var ic := Tema.icone_item("essencia_mistica" if id == "mistica" else Rotina.icone_item(id), 52)
		ic.position = onde + Vector2(30, 0)
		p.add_child(ic)
	PecasGinasio.texto(p, "+" + Rotina.milhar(qtd), 18, Color("#ffe27a"), Rect2(onde + Vector2(0, 52), Vector2(112, 24)), 1)
	PecasGinasio.texto(p, nome, 12, Tema.TEXTO_SUAVE, Rect2(onde + Vector2(0, 75), Vector2(112, 18)), 1)
