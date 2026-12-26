class_name TelaOpcoes
extends Control
## Configurações (menu principal e mundo), em abas: Jogo, Batalha, Vídeo, Áudio e Controles.
## Salva em user://config.cfg pela classe Config (fora do save do jogo).

signal fechou

const CENA_MUNDO := "res://scenes/mundo.tscn"

const ABAS := [["jogo", "Jogo", "pergaminho"], ["batalha", "Batalha", "⚔"], ["video", "Vídeo", "flor_visao"],
	["audio", "Áudio", "♪"], ["controles", "Controles", "⌨"]]

var aba := "jogo"
var jogador: Jogador  # o mago em jogo; aberta pelo menu, vale o do save
var aviso_arquivo: Label
var pergunta: JanelaSim  # testes
var _conteudo: VBoxContainer
var _botoes_aba := {}
# os testes antigos usam estes nomes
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
	veu.color = Color(0, 0, 0, 0.65)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	var p := PanelContainer.new()
	p.position = Vector2(170, 40)
	p.size = Vector2(940, 640)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 20))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Tema.label("Configurações", 30, Tema.OURO, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	var fechar := Tema.botao("Fechar [Esc]", fechar_tela, true)
	fechar.custom_minimum_size = Vector2(160, 44)
	topo.add_child(fechar)
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 18)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(corpo)
	# abas à esquerda
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", 8)
	corpo.add_child(lado)
	for a in ABAS:
		var b := Tema.botao("  %s" % a[1], _trocar_aba.bind(a[0]))
		b.custom_minimum_size = Vector2(190, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		if ResourceLoader.exists("res://arte/itens/%s.png" % a[2]):
			b.icon = load("res://arte/itens/%s.png" % a[2])
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 30)
		else:
			b.text = "%s  %s" % [a[2], a[1]]
		_botoes_aba[a[0]] = b
		lado.add_child(b)
	var sep := VSeparator.new()
	corpo.add_child(sep)
	var rol := ScrollContainer.new()
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(rol)
	_conteudo = VBoxContainer.new()
	_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_conteudo.add_theme_constant_override("separation", 10)
	rol.add_child(_conteudo)
	_trocar_aba(aba)


func _trocar_aba(id: String) -> void:
	aba = id
	for k in _botoes_aba:
		var sel: bool = k == id
		_botoes_aba[k].add_theme_stylebox_override("normal", Tema.caixa(Color("#7b45d6") if sel else Tema.PAINEL_2, 12, Tema.OURO if sel else Tema.BORDA, 2))
	for c in _conteudo.get_children():
		c.queue_free()
	match id:
		"jogo":
			_titulo("Captura")
			_btn_captura = _alternar("", func():
				Config.definir_captura("classica" if Config.captura_arremesso() else "arremesso"))
			_btn_auto = _alternar("", func(): Config.definir_captura_automatica(not Config.captura_automatica()))
			_titulo("Interface")
			_alternar_simples(func(): return "Minimapa no canto da tela: " + _lig(Config.minimapa()),
				func(): Config.definir_minimapa(not Config.minimapa()))
			_alternar_simples(func(): return "Tamanho da interface: %d%%  ·  trocar" % Config.escala_ui(), func():
				var es := Config.ESCALAS
				Config.definir_escala_ui(es[(es.find(Config.escala_ui()) + 1) % es.size()]))
			_nota("Aumenta os painéis do mapa e as falas. As outras telas já ocupam a tela inteira.")
			_alternar_simples(func(): return "Controles na tela: %s  ·  trocar" % {"auto": "automático (aparecem ao tocar)", "sempre": "sempre", "nunca": "nunca"}[Config.toque()], func():
				var ts := ["auto", "sempre", "nunca"]
				Config.definir_toque(ts[(ts.find(Config.toque()) + 1) % ts.size()])
				ControleToque.conferir())
			_nota("O jogo salva sozinho ao trocar de mapa, de tempos em tempos e ao fechar a janela. O botão Salvar da barra salva na hora.")
			_titulo("Levar para outro aparelho")
			var ha := HBoxContainer.new()
			ha.add_theme_constant_override("separation", 10)
			_conteudo.add_child(ha)
			var bs := Tema.botao("Salvar em arquivo", _salvar_arquivo)
			bs.disabled = jogador == null and not Jogador.tem_save()
			var bc := Tema.botao("Carregar arquivo", _carregar_arquivo)
			for ba in [bs, bc]:
				ba.custom_minimum_size = Vector2(305, 46)
				ha.add_child(ba)
			aviso_arquivo = Tema.label("Salve o arquivo aqui, mande para o outro aparelho e carregue lá.", 14, Tema.TEXTO_SUAVE)
			aviso_arquivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			aviso_arquivo.custom_minimum_size = Vector2(600, 0)
			_conteudo.add_child(aviso_arquivo)
		"batalha":
			_titulo("Efeitos de batalha")
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			_conteudo.add_child(h)
			_btn_completo = Tema.botao("Completo", func(): _escolher("completo"))
			_btn_reduzido = Tema.botao("Reduzido", func(): _escolher("reduzido"))
			for b in [_btn_completo, _btn_reduzido]:
				b.toggle_mode = true
				b.custom_minimum_size = Vector2(200, 46)
				h.add_child(b)
			_descricao = Tema.label("", 15, Tema.TEXTO_SUAVE)
			_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD
			_descricao.custom_minimum_size = Vector2(600, 44)
			_conteudo.add_child(_descricao)
			_titulo("Animações das criaturas")
			_btn_animacoes = _alternar("", func():
				Config.definir_animacoes("reduzidas" if Config.animacoes_completas() else "completas"))
			_titulo("Raids")
			_btn_janela = _alternar("", func(): Config.definir_janela_maior(not Config.janela_maior()))
		"video":
			_titulo("Qualidade")
			var hq := HBoxContainer.new()
			hq.add_theme_constant_override("separation", 10)
			_conteudo.add_child(hq)
			for q in [["alta", "Alta"], ["media", "Média"], ["baixa", "Baixa"]]:
				var idq := String(q[0])
				var bq := Tema.botao(String(q[1]), func():
					Config.definir_qualidade(idq)
					_trocar_aba("video"))
				bq.custom_minimum_size = Vector2(200, 46)
				bq.toggle_mode = true
				bq.button_pressed = Config.qualidade() == idq
				hq.add_child(bq)
			_nota({"alta": "Tudo ligado.", "media": "Batalha sem balanço de câmera nem fundo em camadas.",
				"baixa": "Para celular e PC fraco: 30 quadros por segundo, imagem mais simples, sem luzes, fumaça e borboletas no mapa, batalha com efeitos simples."}[Config.qualidade()])
			_titulo("Janela")
			_alternar_simples(func(): return "Tela cheia: " + _lig(Config.tela_cheia()),
				func(): Config.definir_tela_cheia(not Config.tela_cheia()))
			_alternar_simples(func(): return "V-Sync (evita a imagem rasgada): " + _lig(Config.vsync()),
				func(): Config.definir_vsync(not Config.vsync()))
			_nota("Resolução de referência 1280x720, pixel art nítida em qualquer tamanho de janela.")
		"audio":
			_titulo("Músicas e sons")
			_alternar_simples(func(): return "Som do jogo: " + ("desligado (tudo mudo)" if Config.mudo() else "ligado"), func():
				Config.definir_mudo(not Config.mudo())
				Som.aplicar_volumes())
			for c in [["Musica", "Música", ""], ["Efeitos", "Efeitos (golpes, mineração, prêmios)", "critico"],
					["Vozes", "Gritos das criaturas", "voz"], ["Interface", "Botões e menus", "ui_clique"]]:
				_volume(c[0], c[1], c[2])
			_nota("Cada reino, a casa, a escola, a mina, as lojas e cada tipo de batalha têm música própria. À noite, no relógio de verdade, o Reino de Ozne toca a versão noturna.\nTudo foi composto para este jogo. Para trocar uma faixa, ponha outro .ogg com o mesmo nome em jogo/audio/musica.")
		"controles":
			_titulo("Teclado e mouse")
			for par in [["W A S D / setas", "andar"], ["Clique no mapa", "andar até lá"], ["E / Espaço", "interagir e avançar diálogo"],
					["T", "Time"], ["I", "Ficha da criatura"], ["B", "Mochila"], ["X", "Deck"], ["C", "Criaturas"], ["K", "Bestiário"],
					["J", "Diário"], ["R", "Rastreio (nível 30)"], ["Z", "Modo Foto"], ["Esc", "fechar janelas"], ["Clique na missão", "ir até ela"],
					["Celular", "joystick à esquerda, Agir à direita; tocar no mapa também anda"]]:
				var l := HBoxContainer.new()
				var k := Tema.label(par[0], 16, Tema.OURO, true)
				k.custom_minimum_size = Vector2(220, 0)
				l.add_child(k)
				l.add_child(Tema.label(par[1], 16, Tema.TEXTO))
				_conteudo.add_child(l)
	_atualizar()


# ---------------------------------------------------------------- jogo em arquivo

func _avisar_arquivo(t: String, bom: bool) -> void:
	if is_instance_valid(aviso_arquivo) and aviso_arquivo.is_inside_tree():
		aviso_arquivo.text = t
		aviso_arquivo.add_theme_color_override("font_color", Tema.BOM if bom else Color("#ff9d8f"))


func _salvar_arquivo() -> void:
	var j := jogador if jogador != null else Jogador.carregar()
	if j != null:
		LevarSave.exportar(self, j, _avisar_arquivo)


func _carregar_arquivo() -> void:
	LevarSave.importar(self, conferir_arquivo)


## Mostra quem está no arquivo e quem está aqui antes de trocar.
func conferir_arquivo(t: String) -> void:
	if not is_inside_tree():
		return
	var lido := LevarSave.ler(t)
	if lido.erro != "":
		_avisar_arquivo(lido.erro, false)
		return
	var txt := "No arquivo: %s, nível %d, %s." % [lido.nome, lido.nivel, _criaturas(lido.criaturas)]
	var j := jogador if jogador != null else (Jogador.carregar() if Jogador.tem_save() else null)
	if j != null:
		txt += "\nAqui: %s, nível %d, %s.\n\nO jogo daqui sai e entra o do arquivo." % [j.nome, j.nivel, _criaturas(j.estabulo.size())]
	pergunta = JanelaSim.pedir(self, "Trocar de jogo?" if j != null else "Carregar este jogo?", txt, "Trocar" if j != null else "Carregar", _trocar_jogo.bind(lido), "Cancelar")


func _criaturas(n: int) -> String:
	return "1 criatura" if n == 1 else "%d criaturas" % n


func _trocar_jogo(lido: Dictionary) -> void:
	if LevarSave.aplicar(lido):
		get_tree().change_scene_to_file(CENA_MUNDO)
	else:
		_avisar_arquivo("Não deu para trocar. O seu jogo daqui continua igual.", false)


func _titulo(t: String) -> void:
	_conteudo.add_child(Tema.label(t, 19, Tema.OURO, true))


func _nota(t: String) -> void:
	var l := Tema.label(t, 14, Tema.TEXTO_SUAVE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	_conteudo.add_child(l)


func _alternar(texto: String, acao: Callable) -> Button:
	var b := Tema.botao(texto, func():
		acao.call()
		_atualizar())
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(620, 46)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_conteudo.add_child(b)
	return b


## Botão cujo texto vem de uma função (atualiza sozinho depois do clique).
func _alternar_simples(texto: Callable, acao: Callable) -> void:
	var b := _alternar(texto.call(), acao)
	b.toggle_mode = false
	b.pressed.connect(func(): b.text = texto.call())


## Linha de volume: nome, barra de 0 a 100 e o número. Ao soltar, toca uma amostra.
func _volume(canal: String, nome: String, amostra: String) -> void:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 14)
	_conteudo.add_child(l)
	var n := Tema.label(nome, 16, Tema.TEXTO)
	n.custom_minimum_size = Vector2(300, 40)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_child(n)
	var b := HSlider.new()
	b.name = "Volume" + canal
	b.max_value = 100
	b.step = 5
	b.custom_minimum_size = Vector2(250, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.value = Config.volume(canal)
	l.add_child(b)
	var num := Tema.label("%d%%" % Config.volume(canal), 16, Tema.OURO, true)
	num.custom_minimum_size = Vector2(56, 40)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_child(num)
	b.value_changed.connect(func(v: float):
		Config.definir_volume(canal, int(v))
		Som.aplicar_volumes()
		num.text = "%d%%" % int(v))
	b.drag_ended.connect(func(_mudou: bool):
		if amostra == "voz":
			Som.voz("brasalim")
		elif amostra != "":
			Som.efeito(amostra))


func _lig(v: bool) -> String:
	return "ligado" if v else "desligado"


func _escolher(v: String) -> void:
	Config.definir_efeitos(v)
	_atualizar()


func _atualizar() -> void:
	if is_instance_valid(_btn_completo) and _btn_completo.is_inside_tree():
		var completo := Config.efeitos_completos()
		_btn_completo.set_pressed_no_signal(completo)
		_btn_reduzido.set_pressed_no_signal(not completo)
		_descricao.text = "Partículas de cada elemento, tremor de tela, cartas voando e fundo animado." if completo \
			else "Sem partículas nem tremor de tela: só brilhos e números. Mais leve e mais calmo para os olhos."
	if is_instance_valid(_btn_janela) and _btn_janela.is_inside_tree():
		_btn_janela.set_pressed_no_signal(Config.janela_maior())
		_btn_janela.text = "Janela maior para o desvio perfeito (0,5 s): " + _lig(Config.janela_maior())
	if is_instance_valid(_btn_animacoes) and _btn_animacoes.is_inside_tree():
		_btn_animacoes.text = ("Completas (balanço, câmera e fundo em camadas)" if Config.animacoes_completas() else "Reduzidas (só respiração e ações)") + "  ·  trocar"
	if is_instance_valid(_btn_auto) and _btn_auto.is_inside_tree():
		_btn_auto.set_pressed_no_signal(Config.captura_automatica())
		_btn_auto.text = "Captura automática depois da vitória (selo padrão): " + ("ligada" if Config.captura_automatica() else "desligada")
	if is_instance_valid(_btn_captura) and _btn_captura.is_inside_tree():
		_btn_captura.text = "Místicos comuns: " + ("com arremesso (arraste o selo)" if Config.captura_arremesso() else "clássica (escolher o selo)") + "  ·  trocar"


func fechar_tela() -> void:
	fechou.emit()
	queue_free()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fechar_tela()
