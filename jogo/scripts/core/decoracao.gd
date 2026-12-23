class_name Decoracao
extends RefCounted
## Piso, papel de parede e tinta dos móveis (Fase O, seção 4). Dados e estampas: ferramentas/gerar_decoracao.py.
## Save, dentro de Jogador.casa: `decor` {comodo: {piso, parede}}, `decor_tem` ["pisos:xadrez", ...] e `tinta` em cada móvel.
## A estampa entra na imagem da casa por máscaras; a camada de sombra devolve a luz original.

const PASTA := "res://arte/decor/"
const GRUPOS := {"pisos": "piso", "paredes": "parede"}  # grupo dos dados -> campo do cômodo e nome do arquivo

static var _cfg := {}
static var _salas := {}   # "int_casa_4|xadrez|creme" -> Texture2D
static var _pintados := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/decoracao.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


## Só as casas do jogador têm máscara (int_casa_1 a 5).
static func aceita(casca: String) -> bool:
	return casca.begins_with("int_casa_") and ResourceLoader.exists(PASTA + casca.trim_prefix("int_") + "_piso.png")


# ================================================================ piso e parede

static func usando(j: Jogador, comodo: String) -> Dictionary:
	var d = Casa.estado(j).get("decor", {})
	var c = d.get(comodo, {}) if d is Dictionary else {}
	var r := {"piso": "", "parede": ""}
	for grupo in GRUPOS:
		var id := String(c.get(GRUPOS[grupo], ""))
		if cfg().get(grupo, {}).has(id):  # estampa que saiu do jogo volta à original
			r[GRUPOS[grupo]] = id
	return r


static func tem(j: Jogador, grupo: String, id: String) -> bool:
	return id == "" or ("%s:%s" % [grupo, id]) in Casa.estado(j).get("decor_tem", [])


## Preço para este mago, em "pisos", "paredes" ou "tintas" (Papéis e Pisos, do Mural da Oficina, dá desconto). Original = 0.
static func preco(j: Jogador, grupo: String, id: String) -> int:
	var cheio := int(cfg().get(grupo, {}).get(id, {}).get("preco", 0))
	return roundi(cheio * (1.0 - Oficina.valor(j, "desconto_decoracao")))


## Compra (uma vez só; depois vale para todos os cômodos) e aplica. Devolve "" ou o motivo.
static func aplicar(j: Jogador, comodo: String, grupo: String, id: String) -> String:
	if not GRUPOS.has(grupo) or (id != "" and not cfg().get(grupo, {}).has(id)):
		return "Essa estampa não existe."
	var c := Casa.estado(j)
	if not tem(j, grupo, id):
		var custo := preco(j, grupo, id)
		if j.inventario.aco_negro < custo:
			return "Faltam %d de Aço Negro." % (custo - j.inventario.aco_negro)
		j.inventario.aco_negro -= custo
		if not c.has("decor_tem"):
			c["decor_tem"] = []
		c.decor_tem.append("%s:%s" % [grupo, id])
	if not c.has("decor"):
		c["decor"] = {}
	if not c.decor.has(comodo):
		c.decor[comodo] = {}
	c.decor[comodo][GRUPOS[grupo]] = id
	return ""


static func _imagem(nome: String) -> Image:
	var p := PASTA + nome + ".png"
	if not ResourceLoader.exists(p):
		return null
	var img: Image = (load(p) as Texture2D).get_image().duplicate()  # sem janela, get_image devolve o próprio original
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## A sala com o piso e a parede escolhidos. Sem escolha, a imagem original.
static func sala(casca: String, piso: String, parede: String) -> Texture2D:
	var original: Texture2D = load("res://arte/interiores/%s.png" % casca)
	if (piso == "" and parede == "") or not aceita(casca):
		return original
	var chave := "%s|%s|%s" % [casca, piso, parede]
	if _salas.has(chave):
		return _salas[chave]
	var img: Image = original.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var tudo := Rect2i(Vector2i.ZERO, img.get_size())
	var base := casca.trim_prefix("int_")
	var sombra := _imagem(base + "_sombra")
	for par in [["piso", piso], ["parede", parede]]:
		if par[1] == "":
			continue
		var cheia := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		var est := _imagem("%s_%s" % par)
		for y in range(0, img.get_height(), 32):
			for x in range(0, img.get_width(), 32):
				cheia.blit_rect(est, Rect2i(0, 0, 32, 32), Vector2i(x, y))
		cheia.blend_rect(sombra, tudo, Vector2i.ZERO)
		img.blend_rect_mask(cheia, _imagem("%s_%s" % [base, par[0]]), tudo, Vector2i.ZERO)
		var lado := _imagem(base + "_lado") if par[0] == "parede" else null
		if lado:  # paredes laterais: só a cor, com os tijolos de verdade por baixo
			cheia.fill(Color(String(cfg().paredes[parede].cor)))
			cheia.blend_rect(sombra, tudo, Vector2i.ZERO)
			img.blend_rect_mask(cheia, lado, tudo, Vector2i.ZERO)
	_salas[chave] = ImageTexture.create_from_image(img)
	return _salas[chave]


static func sala_do(j: Jogador, comodo: String, casca: String) -> Texture2D:
	var u := usando(j, comodo)
	return sala(casca, u.piso, u.parede)


# ================================================================ tinta dos móveis

static func tinta_de(j: Jogador, idx: int) -> String:
	var ms: Array = Casa.estado(j).moveis
	var t := String(ms[idx].get("tinta", "")) if idx >= 0 and idx < ms.size() else ""
	return t if cfg().get("tintas", {}).has(t) else ""


static func pintar(j: Jogador, idx: int, tinta: String) -> String:
	var ms: Array = Casa.estado(j).moveis
	if idx < 0 or idx >= ms.size():
		return "Móvel não encontrado."
	if tinta == tinta_de(j, idx):
		return ""
	if tinta != "":
		if not cfg().tintas.has(tinta):
			return "Essa tinta não existe."
		var custo := preco(j, "tintas", tinta)
		if j.inventario.aco_negro < custo:
			return "Faltam %d de Aço Negro." % (custo - j.inventario.aco_negro)
		j.inventario.aco_negro -= custo
	ms[idx]["tinta"] = tinta
	return ""


## Sprite do móvel na cor pedida (guardado: cada par móvel e tinta é pintado uma vez só).
static func pintado(tex: Texture2D, nome: String, tinta: String) -> Texture2D:
	if tex == null or tinta == "":
		return tex
	var chave := nome + "|" + tinta
	if not _pintados.has(chave):
		var img: Image = tex.get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0.02:
					img.set_pixel(x, y, cor_pintada(p, tinta))
		_pintados[chave] = ImageTexture.create_from_image(img)
	return _pintados[chave]


## Pinta madeira e tecido pela luz do desenho. O contorno escuro e os brilhos quase brancos ficam como estão.
static func cor_pintada(p: Color, tinta: String) -> Color:
	var l := p.get_luminance()
	var r := p
	match tinta:
		"clara":
			r = Color.from_hsv(0.095, clampf(p.s * 0.62, 0.0, 0.5), clampf(p.v * 1.28 + 0.10, 0.0, 1.0)) if p.s > 0.12 else p.lightened(0.18)
		"escura":
			r = Color.from_hsv(0.045, clampf(p.s * 0.95, 0.0, 0.62), p.v * 0.62)
		"branca":
			r = Color.from_hsv(0.09, 0.07, clampf(l * 1.35 + 0.26, 0.0, 0.98))
		"ouro":
			r = Color.from_hsv(0.125 - 0.03 * (1.0 - l), clampf(0.78 - l * 0.35, 0.3, 0.8), clampf(l * 1.45 + 0.16, 0.0, 1.0))
		_:
			var tom: float = {"rubi": 0.975, "esmeralda": 0.40, "safira": 0.60, "ametista": 0.76}.get(tinta, -1.0)
			if tom < 0.0:
				return p
			r = Color.from_hsv(tom, clampf(0.72 - l * 0.38, 0.22, 0.72), clampf(l * 1.25 + 0.14, 0.0, 1.0))
	r.a = p.a
	return p.lerp(r, smoothstep(0.05, 0.19, l))
