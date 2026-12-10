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
	var alvo: Color = TONS[tom]
	for y in img.get_height():
		for x in img.get_width():
			var k := masc.get_pixel(x, y).r
			if k <= 0.0:
				continue
			var c := img.get_pixel(x, y)
			var f := maxf(c.r, maxf(c.g, c.b)) / BRILHO_REF
			var nova := Color(minf(alvo.r * f, 1.0), minf(alvo.g * f, 1.0), minf(alvo.b * f, 1.0), c.a)
			img.set_pixel(x, y, c.lerp(nova, k))
	var tex := ImageTexture.create_from_image(img)
	_cache[chave] = tex
	return tex
