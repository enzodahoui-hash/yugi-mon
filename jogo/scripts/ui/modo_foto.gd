class_name ModoFoto
extends Control
## Modo Foto: esconde o HUD, move e aproxima a câmera, aplica filtro e moldura e salva a imagem.
## No PC a foto vai para Imagens/Misticos; no navegador ela é baixada.

const ZOOMS := [1.0, 4.0 / 3.0, 5.0 / 3.0, 2.0]  # 3, 4, 5 e 6 px por pixel da arte: sempre inteiro, nada borra
const FILTROS := ["Sem filtro", "Pôr do sol", "Luar", "Sépia", "Preto e branco", "Sonho"]
const FILTROS_LENTES := ["Aurora", "Brasa", "Fundo do mar", "Gravura"]  # extra das Lentes de Foto (Mural da Oficina)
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
	else if (modo == 6) { vec3 ceu = mix(vec3(0.42, 0.86, 0.80), vec3(0.70, 0.52, 1.0), smoothstep(0.1, 0.9, SCREEN_UV.x + sin(SCREEN_UV.y * 5.0) * 0.12)); c = mix(mix(vec3(l), c, 0.7) * 0.9, c * ceu * 1.25, 0.55) + ceu * 0.20 * (1.0 - smoothstep(0.0, 0.6, SCREEN_UV.y)); }
	else if (modo == 7) { vec3 b = mix(vec3(0.13, 0.03, 0.08), vec3(0.88, 0.27, 0.12), smoothstep(0.08, 0.6, l)); c = mix(mix(b, vec3(1.0, 0.9, 0.6), smoothstep(0.55, 0.95, l)), c, 0.22); }
	else if (modo == 8) { float onda = sin(SCREEN_UV.x * 26.0 + sin(SCREEN_UV.y * 14.0) * 2.0) * sin(SCREEN_UV.y * 20.0 + SCREEN_UV.x * 9.0); c = mix(vec3(l), c, 0.55) * vec3(0.42, 0.95, 1.08) + vec3(0.0, 0.05, 0.09) + vec3(0.10, 0.16, 0.15) * smoothstep(0.55, 1.0, onda); c *= 1.0 - d * d * 0.7; }
	else if (modo == 9) { vec2 px = 3.0 * SCREEN_PIXEL_SIZE; float dx = dot(texture(tela, SCREEN_UV + vec2(px.x, 0.0)).rgb, vec3(0.299, 0.587, 0.114)) - l; float dy = dot(texture(tela, SCREEN_UV + vec2(0.0, px.y)).rgb, vec3(0.299, 0.587, 0.114)) - l; float tinta = max(smoothstep(0.12, 0.32, abs(dx) + abs(dy)), 1.0 - smoothstep(0.1, 0.34, l)); c = mix(vec3(0.96, 0.91, 0.79) * mix(0.8, 1.0, floor(l * 4.0) / 3.0), vec3(0.2, 0.13, 0.17), tinta * 0.9); }
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}"""

var mundo  # scripts/ui/mundo.gd
var pasta := ""  # os testes trocam
var _escondidos: Array = []
var _camadas: Array = []
var _z := 0
var _modo := 0
var _moldura := true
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


## Os filtros deste mago: os de sempre são de todos; as Lentes de Foto somam os outros no fim.
static func filtros(j: Jogador) -> Array:
	return FILTROS + FILTROS_LENTES.slice(0, int(Oficina.valor(j, "filtros_foto")))


func trocar_filtro() -> void:
	var lista := filtros(mundo.jogador)
	_modo = (_modo + 1) % lista.size()
	_aviso.text = lista[_modo]
	if _modo == 0 and lista.size() == FILTROS.size():
		_aviso.text += "  ·  Lentes de Foto, no Mural da Oficina [O], dão mais %d filtros" % FILTROS_LENTES.size()
	_aplicar()


func trocar_moldura() -> void:
	_moldura = not _moldura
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
	if _moldura:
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
