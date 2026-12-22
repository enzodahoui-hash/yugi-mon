class_name Pele
extends RefCounted
## Troca o tom de pele das artes de personagem usando a máscara gerada pela ferramenta
## (ferramentas/processar_personagem.py grava <arte>_pele.png ao lado de cada imagem).
## A sombra e o brilho originais são mantidos: só a cor base da pele muda.

const TONS: Array[Color] = [
	Color("#F2C9A0"),  # a cor da arte original
	Color("#E3B183"),
	Color("#C98F62"),
	Color("#A46B45"),
	Color("#7C4C2E"),
	Color("#5C3823"),
]
const BRILHO_REF := 0.949  # canal mais forte de #F2C9A0

static var _cache := {}


## Textura de `caminho` com o tom `tom` (índice de TONS). Sem máscara ou tom 0: a própria arte.
static func textura(caminho: String, tom: int) -> Texture2D:
	if not ResourceLoader.exists(caminho):
		return null
	tom = clampi(tom, 0, TONS.size() - 1)
	var masc_caminho := caminho.get_basename() + "_pele.png"
	if tom == 0 or not ResourceLoader.exists(masc_caminho):
		return load(caminho)
	var chave := "%s#%d" % [caminho, tom]
	if _cache.has(chave):
		return _cache[chave]
	var img: Image = (load(caminho) as Texture2D).get_image()
	var masc: Image = (load(masc_caminho) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	if masc.is_compressed():
		masc.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if masc.get_size() != img.get_size():
		masc.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_NEAREST)
	var alvo: Color = TONS[tom]
	var w := img.get_width()
	var h := img.get_height()
	# A máscara da ferramenta tem furos e bordas soltas (davam pontinhos claros na pele escura).
	# 1) máscara dilatada (3 px na arte grande, 1 px no mapa) + cor de pele de verdade;
	# 2) borda: pixel quente vizinho de pele também escurece, um pouco menos.
	var raio := 1 if w <= 100 else 2 if caminho.contains("/mapa/") else 3
	var perto := PackedByteArray()
	perto.resize(w * h)
	for y in h:
		for x in w:
			if masc.get_pixel(x, y).r <= 0.0:
				continue
			for yy in range(maxi(0, y - raio), mini(h, y + raio + 1)):
				for xx in range(maxi(0, x - raio), mini(w, x + raio + 1)):
					perto[yy * w + xx] = 1
	var pele := PackedByteArray()
	pele.resize(w * h)
	var orig := img.duplicate() as Image
	for y in h:
		for x in w:
			if perto[y * w + x] == 0:
				continue
			var c := orig.get_pixel(x, y)
			if c.a > 0.16 and _cor_de_pele(c):
				pele[y * w + x] = 1
				img.set_pixel(x, y, _tingir(c, alvo, 1.0))
	for y in h:
		for x in w:
			if pele[y * w + x] == 1:
				continue
			var c := orig.get_pixel(x, y)
			if c.a <= 0.16 or c.r < 0.35 or not (c.r >= c.g and c.g >= c.b):
				continue
			var viz := 0
			for yy in range(maxi(0, y - 1), mini(h, y + 2)):
				for xx in range(maxi(0, x - 1), mini(w, x + 2)):
					viz += pele[yy * w + xx]
			if viz >= 2:
				img.set_pixel(x, y, _tingir(c, alvo, 0.8))
	var tex := ImageTexture.create_from_image(img)
	_cache[chave] = tex
	return tex


static func _cor_de_pele(c: Color) -> bool:
	if c.r < 0.55:
		return false
	var gr := c.g / c.r
	var br := c.b / c.r
	return gr >= 0.62 and gr <= 0.95 and br >= 0.45 and br <= 0.90 and gr - br > 0.04


static func _tingir(c: Color, alvo: Color, k: float) -> Color:
	var f := maxf(c.r, maxf(c.g, c.b)) / BRILHO_REF
	var nova := Color(minf(alvo.r * f, 1.0), minf(alvo.g * f, 1.0), minf(alvo.b * f, 1.0), c.a)
	return c.lerp(nova, k)
