class_name ColunaLuz
extends Control
## Prêmio raro (M6, aprovado em 26/12): uma coluna de luz na cor da raridade sobe atrás do ícone, com um som só dela.
## Só para o que é épico ou lendário, para continuar especial. Entra sozinha nos painéis de prêmio (`PremioRaid.item`);
## onde o prêmio é só texto (torres, cerco, desafio), `festejar` mostra os ícones por cima e some sozinho.

const FREQUENTES := ["doce_universal"]  # é épico, mas cai em 15% das lutas
const DURA := 3.4

var cor := Color.WHITE
var alt := 150.0
var larg := 46.0
var forte := false  # lendário: mais larga, com raios no pé
var atraso := 0.0
var t := 0.0
var _tocou := false


## "epica", "lendaria" ou "" (não é raro). Vale para item, peça de armadura, "rel|<id>|<raridade>" e "esp|<id>".
static func raridade(id: String) -> String:
	var r := ""
	if id.begins_with("rel|"):
		r = id.get_slice("|", 2)
	elif id.begins_with("esp|"):
		r = String(Espiritos.dados(id.get_slice("|", 1)).get("raridade", ""))
	elif id.begins_with("armadura_"):
		r = id.get_slice("_", 2)
	elif id.begins_with("espirito_") or id.begins_with("reliquia_"):
		r = id.get_slice("_", 1)
	elif not id in FREQUENTES:
		r = String((Dados.itens.get(id, {}) as Dictionary).get("raridade", ""))
	r = r.replace("é", "e").trim_suffix("o").trim_suffix("a")
	return {"epic": "epica", "lendari": "lendaria"}.get(r, "")


static func raros(itens: Array) -> Array:
	return itens.filter(func(it): return raridade(String(it[0])) != "")


## Acende a coluna com o pé em `pe` (no espaço do pai). Volta null se o item não é raro.
static func acender(pai: Control, id: String, pe: Vector2, altura := 150.0, espera := 0.0) -> ColunaLuz:
	var r := raridade(id)
	if r == "":
		return null
	var c := ColunaLuz.new()
	c.name = "ColunaLuz"
	c.cor = SeloRaridade.cor(r)
	c.forte = r == "lendaria"
	c.alt = altura * (1.25 if c.forte else 1.0)
	c.larg = 60.0 if c.forte else 46.0
	c.atraso = espera
	c.position = pe
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	c.material = add
	pai.add_child(c)
	return c


## Os prêmios raros por cima da tela, com o nome e a raridade. Não trava o toque e some sozinho.
static func festejar(pai: Control, itens: Array, centro := Vector2(640, 330)) -> Control:
	var l := raros(itens).slice(0, 4)
	if l.is_empty():
		return null
	var f := Control.new()
	f.name = "FestaRaros"
	f.size = Vector2(1280, 720)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(f)
	var w := maxf(320.0, l.size() * 170.0 + 40.0)
	var p := PecasGinasio.painel(f, Rect2(centro.x - w / 2.0, centro.y - 30, w, 178), Color("#1d1430f0"), SeloRaridade.cor(raridade(String(l[0][0]))), 3, 18)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PecasGinasio.texto(p, "Prêmio raro!", 20, Tema.OURO, Rect2(0, 138, w, 26), 1, true)
	for i in l.size():
		PremioRaid.item(p, String(l[i][0]), int(l[i][1]), Vector2(w / 2.0 - l.size() * 85.0 + i * 170.0 + 29.0, 34), 0.15 + i * 0.35, 260.0)
	var tw := f.create_tween()
	f.modulate.a = 0.0
	tw.tween_property(f, "modulate:a", 1.0, 0.2)
	tw.tween_interval(DURA)
	tw.tween_property(f, "modulate:a", 0.0, 0.5)
	tw.tween_callback(f.queue_free)
	return f


func _process(dt: float) -> void:
	t += dt if Config.animacoes_completas() or t < atraso + 0.8 else 0.0  # animações reduzidas: acende e fica parada
	if not _tocou and t >= atraso:
		_tocou = true
		Som.efeito("premio_lendario" if forte else "premio_epico", 0.0, 1.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var k := clampf((t - atraso) / 0.4, 0.0, 1.0)
	if k <= 0.0:
		return
	k = 1.0 - pow(1.0 - k, 3.0)
	var pulso := 0.88 + 0.12 * sin(t * 3.0)
	var clarao := maxf(0.0, 1.0 - (t - atraso) / 0.7)
	# pé: o chão aceso, deitado
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
	for i in 5:
		draw_circle(Vector2.ZERO, larg * (1.05 - i * 0.18) * k, Color(cor, 0.10 + 0.05 * i))
	if forte:
		for i in 10:
			var a := t * 0.5 + i * TAU / 10.0
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - 0.07) * larg * 1.7 * k, Vector2.from_angle(a + 0.07) * larg * 1.7 * k]), Color(cor, 0.22))
	draw_set_transform(Vector2.ZERO)
	# a coluna: três camadas, da larga e fraca até o miolo claro
	for c in [[1.0, 0.20, cor], [0.62, 0.30, cor], [0.26, 0.42, cor.lerp(Color.WHITE, 0.65)]]:
		var w: float = larg * float(c[0]) * (1.0 + clarao * 0.5) / 2.0
		var a: float = float(c[1]) * pulso * (1.0 + clarao * 0.8)
		var h := alt * k
		var cb := Color(c[2], a)
		var cc := Color(c[2], a * 0.55)
		var nada := Color(c[2], 0.0)
		draw_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.86, -h * 0.55), Vector2(-w * 0.86, -h * 0.55)]), PackedColorArray([cb, cb, cc, cc]))
		draw_polygon(PackedVector2Array([Vector2(-w * 0.86, -h * 0.55), Vector2(w * 0.86, -h * 0.55), Vector2(w * 0.7, -h), Vector2(-w * 0.7, -h)]), PackedColorArray([cc, cc, nada, nada]))
	# faíscas que sobem
	for i in (14 if forte else 8):
		var f := fposmod(t * (0.35 + 0.05 * (i % 4)) + i * 0.137, 1.0)
		var p := Vector2(sin(i * 2.4 + t * 1.3) * larg * 0.42, -f * alt * 0.95) * k
		var r := 3.0 if i % 3 == 0 else 2.0
		draw_rect(Rect2((p - Vector2(r, r) / 2.0).round(), Vector2(r, r)), Color(cor.lerp(Color.WHITE, 0.6), (1.0 - f) * 0.9))
