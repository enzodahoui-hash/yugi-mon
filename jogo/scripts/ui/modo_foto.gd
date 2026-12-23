class_name ModoFoto
extends Control
## Modo Foto: esconde o HUD, move e aproxima a câmera, aplica filtro e moldura e salva a imagem.
## No PC a foto vai para Imagens/Misticos; no navegador ela é baixada.

const ZOOMS := [1.0, 4.0 / 3.0, 5.0 / 3.0, 2.0]  # 3, 4, 5 e 6 px por pixel da arte: sempre inteiro, nada borra
const FILTROS := ["Sem filtro", "Pôr do sol", "Luar", "Sépia", "Preto e branco", "Sonho", "Aurora", "Brasa", "Fundo do Mar", "Retrô"]
const FILTROS_LIVRES := 6  # os outros vêm com o desbloqueio Modo Foto do Mural da Oficina
const MOLDURAS := ["Sem moldura", "Moldura de papel", "Moldura dourada", "Moldura de cinema", "Moldura arcana"]
const MOLDURAS_LIVRES := 2
const SHADER := """shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_nearest;
uniform int modo = 0;
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float d = distance(SCREEN_UV, vec2(0.5));
	if (modo == 1) { c = mix(c, c * vec3(1.18, 0.98, 0.72) + vec3(0.07, 0.02, 0.0), 0.85) * (1.0 - d * d * 0.5); }
	else if (modo == 2) { c = mix(vec3(l), c, 0.62) * vec3(0.62, 0.78, 1.16) * (1.05 - d * d * 0.8); }
	else if (modo == 3) { c = vec3(l) * vec3(1.12, 0.93, 0.68) + vec3(0.05, 0.03, 0.0); c *= 1.0 - d * d * 0.7; }
	else if (modo == 4) { c = vec3(smoothstep(0.02, 0.96, l)); }
	else if (modo == 5) { c = mix(c, vec3(l), -0.28) + vec3(0.07, 0.03, 0.09); c = mix(c, vec3(1.0, 0.86, 0.95), smoothstep(0.34, 0.74, d) * 0.62); }
	else if (modo == 6) { c += mix(vec3(0.02, 0.34, 0.22), vec3(0.34, 0.06, 0.42), SCREEN_UV.x) * (1.0 - SCREEN_UV.y * 0.8) * (0.75 + 0.25 * sin(SCREEN_UV.x * 14.0)) - vec3(0.10, 0.12, 0.04); }
	else if (modo == 7) { c = mix(vec3(l), c, 0.55) * vec3(1.25, 0.82, 0.62) + vec3(0.10, 0.02, 0.0) * smoothstep(0.2, 0.9, SCREEN_UV.y); c *= 1.0 - d * d * 0.9; }
	else if (modo == 8) { c = mix(vec3(l), c, 0.6) * vec3(0.42, 0.80, 0.94) + vec3(0.0, 0.04, 0.09); c += vec3(0.05, 0.09, 0.09) * smoothstep(0.86, 1.0, sin(SCREEN_UV.x * 9.0 + SCREEN_UV.y * 5.0)) * (1.0 - SCREEN_UV.y); }
	else if (modo == 9) { vec3 a = vec3(0.13, 0.11, 0.22), b = vec3(0.36, 0.30, 0.48), e = vec3(0.72, 0.62, 0.56), f = vec3(0.98, 0.93, 0.78); c = l < 0.25 ? a : (l < 0.48 ? b : (l < 0.72 ? e : f)); }
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}"""

var mundo  # scripts/ui/mundo.gd
var pasta := ""  # os testes trocam
var _escondidos: Array = []
var _camadas: Array = []
var _z := 0
var _modo := 0
var _moldura := 1
var _filtro: ColorRect
var _quadro: Control
var _barra: Control
var _aviso: Label
var _flash := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_filtro = ColorRect.new()  # primeiro filho: cobre a tela inteira
	_filtro.size = Vector2(1280, 720)
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_filtro.material = mat
	add_child(_filtro)
	_quadro = Control.new()
	_quadro.size = Vector2(1280, 720)
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quadro.draw.connect(_desenhar_quadro)
	add_child(_quadro)
	var corte: int = mundo.efeitos_cv.get_index()
	for n in mundo.get_children():
		if not n is CanvasItem or n == mundo.camada_modal:
			continue
		if n.get_index() > corte:
			if n.visible:
				_escondidos.append(n)
				n.visible = false
		else:
			_camadas.append(n)
	mundo.foto_ativa = true
	mundo.foto_desvio = Vector2.ZERO
	_montar_barra()
	_aplicar()


func _exit_tree() -> void:
	for n in _escondidos:
		if is_instance_valid(n):
			n.visible = true
	for n in _camadas:
		if is_instance_valid(n) and n is Control:
			n.scale = Vector2.ONE
			n.pivot_offset = Vector2.ZERO
	mundo.foto_ativa = false
	mundo.foto_zoom = 1.0
	mundo.foto_desvio = Vector2.ZERO


func _montar_barra() -> void:
	_barra = PanelContainer.new()
	_barra.position = Vector2(20, 640)
	_barra.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.92), 14, Tema.OURO, 2, 8))
	add_child(_barra)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_barra.add_child(h)
	for b in [["Tirar foto [Enter]", tirar, true], ["Zoom [Z]", trocar_zoom, false], ["Filtro [C]", trocar_filtro, false], ["Moldura [M]", trocar_moldura, false]]:
		var bt := Tema.botao(b[0], b[1], b[2])
		bt.custom_minimum_size = Vector2(0, 44)
		h.add_child(bt)
	h.add_child(Tema.label("Setas ou arrastar:\nmover a câmera", 13, Tema.TEXTO_SUAVE))
	_aviso = Tema.label("", 17, Color.WHITE, true)
	_aviso.position = Vector2(24, 606)
	add_child(_aviso)


func trocar_zoom() -> void:
	_z = (_z + 1) % ZOOMS.size()
	_aplicar()


func trocar_filtro() -> void:
	_modo = (_modo + 1) % (FILTROS.size() if Oficina.foto_extra(mundo.jogador) else FILTROS_LIVRES)
	_aviso.text = FILTROS[_modo]
	_aplicar()


func trocar_moldura() -> void:
	_moldura = (_moldura + 1) % (MOLDURAS.size() if Oficina.foto_extra(mundo.jogador) else MOLDURAS_LIVRES)
	_aviso.text = MOLDURAS[_moldura]
	_aplicar()


func _aplicar() -> void:
	(_filtro.material as ShaderMaterial).set_shader_parameter("modo", _modo)
	_filtro.self_modulate.a = 1.0
	_filtro.visible = _modo > 0
	mundo.foto_zoom = ZOOMS[_z]
	_quadro.queue_redraw()


func _process(dt: float) -> void:
	var v := Vector2.ZERO
	for t in [[KEY_LEFT, Vector2.LEFT], [KEY_A, Vector2.LEFT], [KEY_RIGHT, Vector2.RIGHT], [KEY_D, Vector2.RIGHT], [KEY_UP, Vector2.UP], [KEY_W, Vector2.UP], [KEY_DOWN, Vector2.DOWN], [KEY_S, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(t[0]):
			v += t[1]
	mundo.foto_desvio += v.limit_length(1.0) * dt * 420.0
	for n in _camadas:  # cada camada cresce em volta do centro da tela
		if n is Control:
			n.pivot_offset = Vector2(640, 360) - n.position
			n.scale = Vector2.ONE * ZOOMS[_z]
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 2.4)
		_quadro.queue_redraw()


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		mundo.foto_desvio -= ev.relative / ZOOMS[_z]
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
				tirar()
			KEY_Z:
				trocar_zoom()
			KEY_C:
				trocar_filtro()
			KEY_M:
				trocar_moldura()
			_:
				return
		get_viewport().set_input_as_handled()


func _desenhar_quadro() -> void:
	if _moldura >= 2:
		_moldura_extra()
	elif _moldura == 1:
		var papel := Color("#f7f0df")
		for r in [Rect2(0, 0, 1280, 22), Rect2(0, 0, 22, 720), Rect2(1258, 0, 22, 720), Rect2(0, 648, 1280, 72)]:
			_quadro.draw_rect(r, papel)
		_quadro.draw_rect(Rect2(22, 22, 1236, 626), Color("#c9b88f"), false, 2.0)
		var f := get_theme_default_font()
		var hoje := Time.get_datetime_dict_from_system()
		_quadro.draw_string(f, Vector2(40, 694), String(mundo.mapa.nome), HORIZONTAL_ALIGNMENT_LEFT, 800, 26, Color("#4a3550"))
		_quadro.draw_string(f, Vector2(740, 694), "%s · %02d/%02d/%d" % [mundo.jogador.nome, hoje.day, hoje.month, hoje.year], HORIZONTAL_ALIGNMENT_RIGHT, 500, 20, Color("#8a7390"))
	if _flash > 0.0:
		_quadro.draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, _flash))


## Molduras do Mural da Oficina: 2 dourada, 3 cinema, 4 arcana.
func _moldura_extra() -> void:
	var f := get_theme_default_font()
	var hoje := Time.get_datetime_dict_from_system()
	var lugar := String(mundo.mapa.nome)
	var data := "%s · %02d/%02d/%d" % [mundo.jogador.nome, hoje.day, hoje.month, hoje.year]
	if _moldura == 3:
		for r in [Rect2(0, 0, 1280, 84), Rect2(0, 636, 1280, 84)]:
			_quadro.draw_rect(r, Color("#08070c"))
		_quadro.draw_string(f, Vector2(0, 686), lugar, HORIZONTAL_ALIGNMENT_CENTER, 1280, 24, Color("#f2ead6"))
		_quadro.draw_string(f, Vector2(0, 708), data, HORIZONTAL_ALIGNMENT_CENTER, 1280, 14, Color("#a59c88"))
		return
	var larg := 30.0
	var claro := Color("#ffe39a") if _moldura == 2 else Color("#b79bff")
	var medio := Color("#c8922e") if _moldura == 2 else Color("#4a3488")
	var escuro := Color("#6e4513") if _moldura == 2 else Color("#1d1440")
	for i in int(larg / 3.0):  # degraus de 3 px, como o resto da pixel art
		var t := i / (larg / 3.0 - 1.0)
		var cor := escuro.lerp(medio, t * 2.0) if t < 0.5 else medio.lerp(claro, (t - 0.5) * 1.2)
		_quadro.draw_rect(Rect2(i * 3 + 1.5, i * 3 + 1.5, 1280 - i * 6 - 3, 720 - i * 6 - 3), cor, false, 3.0)
	_quadro.draw_rect(Rect2(larg + 1, larg + 1, 1278 - larg * 2, 718 - larg * 2), escuro, false, 2.0)
	for cx in [larg / 2.0, 640.0, 1280.0 - larg / 2.0]:
		for cy in [larg / 2.0, 720.0 - larg / 2.0]:
			var o := Vector2(cx, cy)
			_quadro.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -21), o + Vector2(21, 0), o + Vector2(0, 21), o + Vector2(-21, 0)]), escuro)
			_quadro.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -16), o + Vector2(16, 0), o + Vector2(0, 16), o + Vector2(-16, 0)]), claro)
			_quadro.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -9), o + Vector2(9, 0), o + Vector2(0, 9), o + Vector2(-9, 0)]), Color("#d8433f") if _moldura == 2 else Color("#7fe6ff"))
	if _moldura == 4:  # runas pequenas correndo pela borda
		for i in 16:
			for lado in 2:
				var o := Vector2(100 + i * 72, 15 if lado == 0 else 705)
				if absf(o.x - 640) < 40:
					continue
				_quadro.draw_line(o + Vector2(0, -7), o + Vector2(0, 7), Color("#7fe6ff"), 2.0)
				_quadro.draw_line(o + Vector2(0, -7), o + Vector2(5 if i % 2 else -5, -1), Color("#7fe6ff"), 2.0)
				if i % 3:
					_quadro.draw_line(o + Vector2(0, 1), o + Vector2(-5 if i % 2 else 5, 7), Color("#7fe6ff"), 2.0)
	var w := maxf(f.get_string_size(lugar, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, f.get_string_size(data, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 56.0
	var placa := Rect2((640 - w / 2.0), 632, w, 56)
	_quadro.draw_rect(placa, escuro)
	_quadro.draw_rect(placa.grow(-3), claro, false, 2.0)
	_quadro.draw_string(f, Vector2(placa.position.x, 658), lugar, HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color("#fff4d6"))
	_quadro.draw_string(f, Vector2(placa.position.x, 678), data, HORIZONTAL_ALIGNMENT_CENTER, w, 14, claro)


## Tira os botões da frente por um quadro, guarda a imagem e avisa onde ela ficou.
func tirar() -> void:
	if _barra == null or not _barra.visible:
		return
	var sumir: Array = [_barra, _aviso]
	for n in get_children():
		if n is CanvasItem and n.has_meta("fechar_modal"):
			sumir.append(n)
	for n in sumir:
		n.visible = false
	_flash = 0.0
	_quadro.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for n in sumir:
		n.visible = true
	_aviso.text = guardar(img)
	var d: Dictionary = mundo.jogador.diario
	d["fotos"] = int(d.get("fotos", 0)) + 1
	_flash = 1.0
	Som.efeito("recompensa")


func guardar(img: Image) -> String:
	var t := Time.get_datetime_dict_from_system()
	var nome := "misticos_%04d-%02d-%02d_%02d%02d%02d.png" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), nome, "image/png")
		return "Foto baixada: %s" % nome
	var onde := pasta
	if onde == "":
		var imagens := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		onde = imagens.path_join("Misticos") if imagens != "" else ProjectSettings.globalize_path("user://fotos")
	DirAccess.make_dir_recursive_absolute(onde)
	var erro := img.save_png(onde.path_join(nome))
	if erro != OK:  # pasta protegida: guarda junto do save
		onde = ProjectSettings.globalize_path("user://fotos")
		DirAccess.make_dir_recursive_absolute(onde)
		erro = img.save_png(onde.path_join(nome))
	return "Foto salva em %s" % onde.path_join(nome) if erro == OK else "Não deu para salvar a foto."
