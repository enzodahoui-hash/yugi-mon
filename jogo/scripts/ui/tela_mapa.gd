class_name TelaMapa
extends Control
## Mapa grande [F2]: o mesmo desenho do minimapa na tela toda, com o nome de cada lugar. Tocar leva o mago andando.

const AREA := Rect2(24, 64, 1232, 592)

var mundo: Node
var jogador: Jogador
var quadro: Control  # testes
var esc := 1.0
var _tex: ImageTexture
var _nomes: Array = []  # [texto, posição]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.95)
	fundo.size = size
	add_child(fundo)
	var ti := Tema.label(String(mundo.mapa.nome), 30, Tema.OURO, true)
	ti.position = Vector2(30, 12)
	add_child(ti)
	var visto := 0
	for v in mundo.revelado:
		visto += int(v > 0)
	var su := Tema.label("Toque num ponto e o mago vai andando até lá  ·  %d%% explorado" % roundi(100.0 * visto / maxi(1, mundo.revelado.size())), 16, Tema.TEXTO_SUAVE)
	su.position = Vector2(400, 24)
	su.size = Vector2(700, 24)
	add_child(su)
	var bl := Tema.botao("Lista de lugares", func():
		mundo._fechar_modal(self)
		mundo.abrir_cidade())
	bl.position = Vector2(30, 666)
	add_child(bl)
	var mp: Mapa = mundo.mapa
	var q := maxi(6, floori(minf(AREA.size.x / mp.largura, AREA.size.y / mp.altura)))
	_tex = ImageTexture.create_from_image(MapaDesenho.new(mundo).imagem(q))
	esc = minf(float(q), minf(AREA.size.x / mp.largura, AREA.size.y / mp.altura))
	quadro = Control.new()
	quadro.size = Vector2(mp.largura, mp.altura) * esc
	quadro.position = (AREA.position + (AREA.size - quadro.size) / 2.0).round()
	quadro.clip_contents = true
	quadro.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	quadro.draw.connect(_desenhar)
	quadro.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			ir(Vector2i((ev.position / esc).floor())))
	add_child(quadro)
	var borda := Panel.new()
	borda.add_theme_stylebox_override("panel", Tema.caixa(Color(0, 0, 0, 0), 6, Tema.OURO, 3, 0))
	borda.position = quadro.position - Vector2(3, 3)
	borda.size = quadro.size + Vector2(6, 6)
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(borda)
	_arrumar_nomes()


func ir(c: Vector2i) -> void:
	mundo._fechar_modal(self)
	mundo.andar_ate(c)


func _process(_dt: float) -> void:
	quadro.queue_redraw()


## Nome de cada lugar visto, onde couber: embaixo, em cima ou dos lados do símbolo, sem cobrir outro.
func _arrumar_nomes() -> void:
	var fonte := get_theme_default_font()
	var ocupado: Array = []
	var vistos := {}
	for l in mundo.lugares:
		var cel: Vector2i = l.portas[0]
		if l.tipo == "morada" or not mundo.revelado[cel.y * mundo.mapa.largura + cel.x]:
			continue
		var o := (Vector2(cel) + Vector2(0.5, 0.0)) * esc
		ocupado.append(Rect2(o - Vector2(14, 14), Vector2(28, 28)))
	for l in mundo.lugares:
		var cel: Vector2i = l.portas[0]
		if l.tipo == "morada" or vistos.has(l.nome) or not mundo.revelado[cel.y * mundo.mapa.largura + cel.x]:
			continue
		var o := (Vector2(cel) + Vector2(0.5, 0.0)) * esc
		var w := fonte.get_string_size(String(l.nome), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 10.0
		for d in [Vector2(-w / 2, 16), Vector2(-w / 2, -36), Vector2(17, -10), Vector2(-w - 17, -10)]:
			var r := Rect2(o + d, Vector2(w, 20))
			r.position.x = clampf(r.position.x, 2.0, quadro.size.x - w - 2.0)
			if r.position.y < 0 or r.end.y > quadro.size.y or ocupado.any(func(x): return x.intersects(r)):
				continue
			ocupado.append(r)
			vistos[l.nome] = true
			_nomes.append([String(l.nome), r])
			break


func _desenhar() -> void:
	quadro.draw_texture_rect(_tex, Rect2(Vector2.ZERO, quadro.size), false)
	MapaDesenho.por_cima(mundo, quadro, Vector2(esc, esc), 24.0)
	var fonte := get_theme_default_font()
	for n in _nomes:
		var r: Rect2 = n[1]
		quadro.draw_style_box(_fundo_nome(), r)
		quadro.draw_string(fonte, r.position + Vector2(5, 15), n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#fff3d0"))
	var a: Vector2i = mundo.alvo_missao_perto()
	if a.x >= 0:
		MapaDesenho.alvo(mundo, quadro, (Vector2(a) + Vector2(0.5, 0.5)) * esc)
	MapaDesenho.mago(mundo, quadro, (mundo.pos_vis + Vector2(0.5, 0.5)) * esc, 10.0)


var _caixa_nome: StyleBox
func _fundo_nome() -> StyleBox:
	if _caixa_nome == null:
		_caixa_nome = Tema.caixa(Color(0.09, 0.06, 0.18, 0.86), 6, Color(Tema.OURO, 0.5), 1, 0)
	return _caixa_nome
