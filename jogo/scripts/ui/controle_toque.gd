class_name ControleToque
extends Control
## Joystick e botão de ação do mapa, para celular e tablet. Em "auto" aparecem no primeiro toque na tela (ou já de
## início no celular) e somem quando alguém anda pelo teclado. Vários dedos ao mesmo tempo: cada um tem o seu índice.
## O botão de ação manda a tecla E: conversa, minera, entra, avança o diálogo e faz carinho, tudo pelo mesmo caminho.

const RAIO := 82.0
const RAIO_ACAO := 58.0
const DEDO_MOUSE := 99  # opção "Sempre" num PC sem tela de toque: o mouse vale por um dedo

static var ativo := false  # outras telas usam para aumentar os botões

var mundo  # scripts/ui/mundo.gd
var direcao := Vector2i.ZERO
var _dedo := -1
var _manche := Vector2.ZERO
var _dedo_acao := -1
var _pega_joy: Control
var _pega_acao: Control


static func de_celular() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func conferir() -> void:
	match Config.toque():
		"sempre":
			ativo = true
		"nunca":
			ativo = false
		_:
			ativo = ativo or de_celular()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# o toque também vira clique do mouse: estes dois quadros seguram o clique para o mago não sair andando
	_pega_joy = _quadro(RAIO * 1.15)
	_pega_acao = _quadro(RAIO_ACAO)
	conferir()


func _quadro(r: float) -> Control:
	var q := Control.new()
	q.size = Vector2(r, r) * 2.0
	q.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(q)
	return q


func centro_joystick() -> Vector2:
	if mundo.casa_ui and mundo.casa_ui.painel and mundo.casa_ui.painel.visible:
		var pc: Control = mundo.casa_ui.painel  # ao lado do painel da casa
		return Vector2(pc.position.x + pc.size.x + RAIO + 16.0, 528)
	return Vector2(128, mundo.topo_da_barra() - 104)


func centro_acao() -> Vector2:
	if mundo.painel_minimapa and mundo.painel_minimapa.visible:
		return Vector2(1186, mundo.painel_minimapa.position.y - 76)
	return Vector2(1186, 626)


func _pode() -> bool:
	return ativo and not mundo.bloqueado and mundo.entrada_real and not (mundo.casa_ui and mundo.casa_ui.decorando)


func _process(_dt: float) -> void:
	visible = _pode()
	if not visible:
		_soltar()
		return
	_pega_joy.position = centro_joystick() - _pega_joy.size / 2.0
	_pega_acao.position = centro_acao() - _pega_acao.size / 2.0
	queue_redraw()


func _soltar() -> void:
	_dedo = -1
	_dedo_acao = -1
	_manche = Vector2.ZERO
	direcao = Vector2i.ZERO


func _input(ev: InputEvent) -> void:
	if Config.toque() == "auto":
		if ev is InputEventScreenTouch and ev.pressed:
			ativo = true
		elif ev is InputEventKey and ev.pressed and ev.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			ativo = false
	if not _pode():
		return
	var l := make_input_local(ev)
	var usou := false
	if l is InputEventScreenTouch:
		usou = _apertou(l.index, l.position) if l.pressed else _largou(l.index)
	elif l is InputEventScreenDrag:
		usou = _arrastou(l.index, l.position)
	elif ev.device != InputEvent.DEVICE_ID_EMULATION:  # mouse de verdade, não o clique que nasce do toque
		if l is InputEventMouseButton and l.button_index == MOUSE_BUTTON_LEFT:
			usou = _apertou(DEDO_MOUSE, l.position) if l.pressed else _largou(DEDO_MOUSE)
		elif l is InputEventMouseMotion:
			usou = _arrastou(DEDO_MOUSE, l.position)
	if usou:
		get_viewport().set_input_as_handled()


func _apertou(i: int, p: Vector2) -> bool:
	if _dedo < 0 and p.distance_to(centro_joystick()) < RAIO * 1.15:
		_dedo = i
		_mover(p)
		return true
	if _dedo_acao < 0 and p.distance_to(centro_acao()) < RAIO_ACAO * 1.1:
		_dedo_acao = i
		agir()
		return true
	return false


func _arrastou(i: int, p: Vector2) -> bool:
	if i != _dedo:
		return i == _dedo_acao
	_mover(p)
	return true


func _largou(i: int) -> bool:
	if i == _dedo:
		_dedo = -1
		_manche = Vector2.ZERO
		direcao = Vector2i.ZERO
		return true
	if i == _dedo_acao:
		_dedo_acao = -1
		return true
	return false


func _mover(p: Vector2) -> void:
	_manche = (p - centro_joystick()).limit_length(RAIO)
	direcao = direcao_de(_manche, direcao)


## O mago anda em 4 direções. Perto da diagonal vale a direção em que ele já ia, para não ficar trocando.
static func direcao_de(v: Vector2, antes: Vector2i) -> Vector2i:
	if v.length() < RAIO * 0.26:
		return Vector2i.ZERO
	var x := absf(v.x) * (1.3 if antes.x != 0 else 1.0)
	var y := absf(v.y) * (1.3 if antes.y != 0 else 1.0)
	return Vector2i(int(signf(v.x)), 0) if x > y else Vector2i(0, int(signf(v.y)))


func agir() -> void:
	for apertada in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = KEY_E
		k.keycode = KEY_E
		k.pressed = apertada
		Input.parse_input_event(k)


func _draw() -> void:
	var c := centro_joystick()
	draw_circle(c, RAIO, Color(0.07, 0.05, 0.16, 0.42))
	draw_arc(c, RAIO, 0.0, TAU, 64, Color(Tema.OURO, 0.55), 3.0, true)
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var forte: bool = Vector2(direcao) == d
		var o: Vector2 = c + d * (RAIO - 17.0)
		var l := Vector2(-d.y, d.x) * 9.0
		draw_colored_polygon(PackedVector2Array([o + d * 10.0, o + l, o - l]), Color(Tema.OURO if forte else Color.WHITE, 0.95 if forte else 0.45))
	draw_circle(c + _manche * 0.62, 33.0, Color("#7b45d6", 0.85))
	draw_arc(c + _manche * 0.62, 33.0, 0.0, TAU, 40, Color("#d7c2ff", 0.9), 3.0, true)
	var a := centro_acao()
	var tem: bool = mundo.dica.text != ""
	var raio := RAIO_ACAO * (0.93 if _dedo_acao >= 0 else 1.0)
	if tem:
		draw_circle(a, raio + 6.0 + sin(mundo._t * 4.0) * 3.0, Color(Tema.OURO, 0.28))
	draw_circle(a, raio, Color("#7b45d6", 0.9) if tem else Color(0.07, 0.05, 0.16, 0.5))
	draw_arc(a, raio, 0.0, TAU, 56, Color(Tema.OURO, 0.95 if tem else 0.5), 3.0, true)
	draw_string(get_theme_default_font(), a + Vector2(-raio, 8), "Agir", HORIZONTAL_ALIGNMENT_CENTER, raio * 2.0, 24, Color(1, 1, 1, 1.0 if tem else 0.6))
