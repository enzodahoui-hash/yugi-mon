extends SceneTree
## Símbolos (♂ ♀ ⚔ ⚙ ▴ ★) sem as fontes do sistema, como no navegador: não podem virar quadradinhos.

func _initialize() -> void:
	Dados.garantir()
	ThemeDB.fallback_font.allow_system_fallback = false  # o navegador não tem fontes do sistema
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	Tema.aplicar(raiz)
	root.add_child(raiz)
	var l := Label.new()
	l.text = "Brasalim ♂ Gelino ♀ ⚔ ⚙ ▴ ★ ✦ ❄ ▼"
	l.add_theme_font_size_override("font_size", 40)
	l.position = Vector2(20, 20)
	raiz.add_child(l)
	var falta := ""
	var f: Font = l.get_theme_font("font")
	for ch in "♂♀⚔⚙▴★✦❄▼":
		if not _tem(f, ch):
			falta += ch
	for i in 5: await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/simbolos.png")
	if falta == "":
		print("SIMBOLOS OK")
	else:
		print("FALHOU: sem glifo para ", falta)
	quit(0 if falta == "" else 1)


func _tem(f: Font, ch: String) -> bool:
	if f.has_char(ch.unicode_at(0)):
		return true
	for fb in f.fallbacks:
		if _tem(fb, ch):
			return true
	return false
