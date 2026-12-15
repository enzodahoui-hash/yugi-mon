class_name TelaOpcoes
extends Control
## Tela de opções (menu principal e mundo). Salva em user://config.cfg pela classe Config.

signal fechou

var _btn_completo: Button
var _btn_reduzido: Button
var _descricao: Label
var _btn_janela: Button
var _btn_captura: Button
var _btn_animacoes: Button
var _btn_auto: Button


func _ready() -> void:
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.6)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	var p := PanelContainer.new()
	p.position = Vector2(340, 16)
	p.size = Vector2(600, 660)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 22))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Tema.label("Opções", 30, Tema.OURO, true))
	v.add_child(Tema.label("Efeitos de batalha", 18, Tema.TEXTO))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	_btn_completo = Tema.botao("Completo", func(): _escolher("completo"))
	_btn_reduzido = Tema.botao("Reduzido", func(): _escolher("reduzido"))
	for b in [_btn_completo, _btn_reduzido]:
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(200, 46)
		h.add_child(b)
	_descricao = Tema.label("", 15, Tema.TEXTO_SUAVE)
	_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD
	_descricao.custom_minimum_size = Vector2(540, 60)
	v.add_child(_descricao)
	v.add_child(Tema.label("Animações das criaturas", 18, Tema.TEXTO))
	_btn_animacoes = Tema.botao("", func():
		Config.definir_animacoes("reduzidas" if Config.animacoes_completas() else "completas")
		_atualizar())
	_btn_animacoes.custom_minimum_size = Vector2(540, 46)
	v.add_child(_btn_animacoes)
	v.add_child(Tema.label("Desvio nas raids", 18, Tema.TEXTO))
	_btn_janela = Tema.botao("", func():
		Config.definir_janela_maior(not Config.janela_maior())
		_atualizar())
	_btn_janela.toggle_mode = true
	_btn_janela.custom_minimum_size = Vector2(540, 46)
	v.add_child(_btn_janela)
	v.add_child(Tema.label("Captura", 18, Tema.TEXTO))
	_btn_captura = Tema.botao("", func():
		Config.definir_captura("classica" if Config.captura_arremesso() else "arremesso")
		_atualizar())
	_btn_captura.custom_minimum_size = Vector2(540, 46)
	v.add_child(_btn_captura)
	_btn_auto = Tema.botao("", func():
		Config.definir_captura_automatica(not Config.captura_automatica())
		_atualizar())
	_btn_auto.toggle_mode = true
	_btn_auto.custom_minimum_size = Vector2(540, 46)
	v.add_child(_btn_auto)
	var fechar := Tema.botao("Fechar", fechar_tela, true)
	fechar.custom_minimum_size = Vector2(160, 46)
	v.add_child(fechar)
	_atualizar()


func _escolher(v: String) -> void:
	Config.definir_efeitos(v)
	_atualizar()


func _atualizar() -> void:
	var completo := Config.efeitos_completos()
	_btn_completo.set_pressed_no_signal(completo)
	_btn_reduzido.set_pressed_no_signal(not completo)
	_btn_janela.set_pressed_no_signal(Config.janela_maior())
	_btn_auto.set_pressed_no_signal(Config.captura_automatica())
	_btn_auto.text = "Captura automática depois da vitória (selo padrão): " + ("ligada" if Config.captura_automatica() else "desligada")
	_btn_captura.text = "Místicos comuns: " + ("com arremesso (arraste o selo)" if Config.captura_arremesso() else "clássica (escolher o selo)") + "  ·  trocar"
	_btn_animacoes.text = ("Completas (balanço, câmera e fundo em camadas)" if Config.animacoes_completas() else "Reduzidas (só respiração e ações)") + "  ·  trocar"
	_btn_janela.text = "Janela maior para o desvio perfeito (0,5 s): " + ("ligada" if Config.janela_maior() else "desligada")
	_descricao.text = "Partículas de cada elemento, tremor de tela, cartas voando e fundo animado." if completo \
		else "Sem partículas nem tremor de tela: só brilhos e números. Mais leve e mais calmo para os olhos."


func fechar_tela() -> void:
	fechou.emit()
	queue_free()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fechar_tela()
