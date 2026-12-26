class_name Retratos
extends RefCounted
## Acha o rosto (e o corpo inteiro) de quem fala ou duela.
## 1) arte ilustrada em arte/personagens/<id>_<expressão>.png, com expressões equivalentes quando a
##    pedida não existe (professor não tem "sorrindo", mas tem "orgulhoso");
## 2) sem ilustração, o próprio boneco do mapa, ampliado sem borrar.

const PASTA := "res://arte/personagens/"
const APELIDOS := {"???": "ozne", "soldado_do_eclipse": "eclipse_soldado", "elite_do_eclipse": "eclipse_elite", "capa_escura": "eclipse_soldado",
	# os sete agentes da Crônica (ferramentas/gerar_agentes_eclipse.py)
	"cinza": "eclipse_fogo", "ressaca": "eclipse_agua", "geada": "eclipse_neve", "cascalho": "eclipse_pedra",
	"espinho": "eclipse_floresta", "sussurro": "eclipse_pantano", "vendaval": "eclipse_vento"}
## Bonecos que têm ilustração própria e servem a mais de um nome (Taberneira, Mercador...).
const ILUSTRADOS := ["lojista", "curandeira", "ferreira", "eclipse_soldado", "eclipse_elite"]
const PARECIDAS := {
	"sorrindo": ["feliz", "orgulhoso", "aprovacao"],
	"feliz": ["orgulhoso", "aprovacao", "sorrindo"],
	"orgulhoso": ["aprovacao", "feliz", "arrogante"],
	"explicando": ["feliz", "pensativo"],
	"serio": ["brava", "irritado", "pensativo", "determinado"],
	"bravo": ["brava", "irritado", "furioso", "serio"],
	"determinado": ["corajosa", "arrogante", "bravo", "brava", "atacando", "serio"],
	"surpreso": ["assustada", "medo", "preocupada"],
	"triste": ["preocupada", "ferido", "medo", "assustada", "serio"],
	"rindo": ["arrogante", "feliz", "orgulhoso", "aprovacao"],
	"venceu": ["rindo", "arrogante", "orgulhoso", "feliz", "aprovacao"],
	"perdeu": ["derrotado", "ferido", "surpreso", "assustada", "medo", "preocupada", "bravo", "serio"],
}
const ACENTOS := {"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e", "ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u", "ç": "c"}

static var _cache := {}


## "Profa. Maré" → "profa_mare".
static func id_de(nome: String) -> String:
	var t := nome.to_lower().replace(".", "").replace(" ", "_")
	for a in ACENTOS:
		t = t.replace(a, ACENTOS[a])
	return String(APELIDOS.get(t, t))


## Ilustração do personagem com a expressão pedida (ou a mais parecida). null = não tem ilustração.
static func rosto(id: String, expressao: String) -> Texture2D:
	var e := expressao if expressao != "" else "neutro"
	for t in [e] + (PARECIDAS.get(e, []) as Array) + ["neutro"]:
		var cam := "%s%s_%s.png" % [PASTA, id, t]
		if ResourceLoader.exists(cam):
			return load(cam)
	return null


## Corpo inteiro ilustrado (512 px de altura) ou null.
static func corpo(id: String) -> Texture2D:
	var cam := "%s%s_frente.png" % [PASTA, id]
	return load(cam) if ResourceLoader.exists(cam) else null


## O boneco do NPC com esse nome no mapa ("" = não está aqui).
static func boneco(mapa: Mapa, nome: String) -> String:
	if mapa == null or nome == "":
		return ""
	for c in mapa.npcs:
		if String((mapa.npcs[c] as Dictionary).get("nome", "")) == nome:
			return String((mapa.npcs[c] as Dictionary).get("sprite", ""))
	for ps in mapa.passeios:
		if String((ps as Dictionary).get("nome", "")) == nome:
			return String((ps as Dictionary).get("sprite", ""))
	return Festas.boneco(nome)


## Quadro de frente da folha do mapa. `so_rosto`: só cabeça e ombros (quadrado).
static func do_boneco(sprite: String, so_rosto := true) -> Texture2D:
	var cam := "res://arte/mapa/%s.png" % sprite
	if sprite == "" or not ResourceLoader.exists(cam):
		return null
	var chave := "%s|%s" % [sprite, so_rosto]
	if _cache.has(chave):
		return _cache[chave]
	var folha: Texture2D = load(cam)
	var img := folha.get_image()
	if img.is_compressed():
		img.decompress()
	var q := Vector2i(img.get_width() / 3, img.get_height() / 4)
	var quadro := img.get_region(Rect2i(Vector2i(q.x, 0), q))
	var usado := quadro.get_used_rect()
	if usado.size.x <= 0 or usado.size.y <= 0:
		return null
	if so_rosto:
		var lado := mini(q.x, roundi(usado.size.y * 0.62))
		var x := clampi(usado.position.x + usado.size.x / 2 - lado / 2, 0, q.x - lado)
		quadro = quadro.get_region(Rect2i(x, usado.position.y, lado, mini(lado, q.y - usado.position.y)))
	else:
		quadro = quadro.get_region(usado)
	_cache[chave] = ImageTexture.create_from_image(quadro)
	return _cache[chave]


## Rosto para a caixa de fala: {tex, pixel}. `pixel` = boneco ampliado (filtro nítido).
static func para_fala(mapa: Mapa, nome: String, expressao: String) -> Dictionary:
	var t := rosto(id_de(nome), expressao)
	if t:
		return {"tex": t, "pixel": false}
	var b := boneco(mapa, nome)
	if b in ILUSTRADOS:  # as variações de roupa (_v1...) ficam com o próprio boneco
		t = rosto(b, expressao)
		if t:
			return {"tex": t, "pixel": false}
	return {"tex": do_boneco(b), "pixel": true}
