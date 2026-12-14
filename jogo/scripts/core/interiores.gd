class_name Interiores
## Interiores (Fase I, docs/briefings/interiores.md). Os mapas das salas e este arquivo de dados
## (data/interiores.json) são GERADOS por ferramentas/gerar_interiores.py: escolas, ginásios, lojas,
## prédios especiais e as portas que ligam o mundo a cada sala.
##
## Também monta a arte provisória quando a do Flow ainda não chegou: a casca (chão xadrez na cor do
## tema e parede com faixa) e móveis com a silhueta e a cor do tema.

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var p := "res://data/interiores.json"
		if FileAccess.file_exists(p):
			var d = JSON.parse_string(FileAccess.get_file_as_string(p))
			_dados = d if d is Dictionary else {}
	return _dados


## Portas extras de um mapa do mundo: "x,y" -> {mapa, x, y, nome}.
static func entradas(mapa_id: String) -> Dictionary:
	return dados().get("entradas", {}).get(mapa_id, {})


static func escola(tema: String) -> Dictionary:
	return dados().get("escolas", {}).get(tema, {})


static func liga(tema: String) -> Dictionary:
	return dados().get("ligas", {}).get(tema, {})


static func loja(id: String) -> Dictionary:
	return dados().get("lojas", {}).get(id, {})


static func receitas() -> Array:
	return dados().get("receitas", [])


# ---------------------------------------------------------------- arte provisória

## Casca da sala: a arte de arte/interiores/<casca>.png ou, sem ela, uma feita por código.
static func textura_casca(m: Mapa) -> Texture2D:
	var p := "res://arte/interiores/%s.png" % m.casca
	if m.casca != "" and ResourceLoader.exists(p):
		return load(p)
	return ImageTexture.create_from_image(casca_provisoria(m.largura, m.altura, m.parede, _cor(m.cor_tema), m.grade))


static func _cor(hex: String) -> Color:
	return Color(hex) if hex != "" and Color.html_is_valid(hex) else Color("#7a6a9a")


## Chão xadrez na cor do tema, parede do fundo com faixa e rodapé, bordas escuras e a abertura da saída.
static func casca_provisoria(w: int, h: int, parede: int, cor: Color, grade: Array = []) -> Image:
	var img := Image.create(w * 16, h * 16, false, Image.FORMAT_RGBA8)
	var chao_a := cor.darkened(0.55)
	var chao_b := cor.darkened(0.62)
	var muro := cor.darkened(0.35)
	var faixa := cor.lightened(0.1)
	for ty in h:
		for tx in w:
			var r := Rect2i(tx * 16, ty * 16, 16, 16)
			if ty < parede:
				img.fill_rect(r, muro if (tx + ty) % 2 == 0 else muro.darkened(0.06))
				# tijolos
				img.fill_rect(Rect2i(tx * 16, ty * 16 + 7, 16, 1), muro.darkened(0.25))
				img.fill_rect(Rect2i(tx * 16 + (0 if ty % 2 == 0 else 8), ty * 16, 1, 7), muro.darkened(0.25))
			else:
				img.fill_rect(r, chao_a if (tx + ty) % 2 == 0 else chao_b)
				img.fill_rect(Rect2i(tx * 16, ty * 16, 16, 1), chao_b.darkened(0.15))
	# faixa e rodapé da parede
	if parede > 0:
		img.fill_rect(Rect2i(0, (parede - 2) * 16 + 6, w * 16, 4), faixa)
		img.fill_rect(Rect2i(0, parede * 16 - 3, w * 16, 3), muro.darkened(0.45))
	# bordas: o que a grade bloqueia nas laterais e embaixo fica escuro
	var borda := cor.darkened(0.8)
	for ty in h:
		for tx in w:
			var bloq := tx == 0 or tx == w - 1 or ty == h - 1
			if grade.size() == h:
				var t := String(grade[ty])[tx]
				bloq = t == "#" and ty >= parede
			if bloq:
				img.fill_rect(Rect2i(tx * 16, ty * 16, 16, 16), borda)
	return img


## Móvel provisório: um bloco com a silhueta e a cor do tema, do tamanho do móvel (w tiles).
static func movel_provisorio(w: int, cor_hex: String) -> Texture2D:
	var cor := _cor(cor_hex)
	var img := Image.create(w * 16, 22, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var corpo := cor.darkened(0.2)
	img.fill_rect(Rect2i(1, 4, w * 16 - 2, 16), corpo.darkened(0.45))
	img.fill_rect(Rect2i(2, 5, w * 16 - 4, 13), corpo)
	img.fill_rect(Rect2i(2, 5, w * 16 - 4, 3), corpo.lightened(0.3))
	img.fill_rect(Rect2i(3, 20, w * 16 - 6, 2), Color(0, 0, 0, 0.35))
	return ImageTexture.create_from_image(img)
