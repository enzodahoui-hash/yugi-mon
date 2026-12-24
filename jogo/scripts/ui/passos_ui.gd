class_name PassosUI
extends RefCounted
## O aviso "Novo: Árvore Arcana" na coluna da esquerda do mapa e a carta que explica o sistema. Não trava o jogo:
## a carta só abre quando o jogador toca no aviso. Regras em core/passos.gd.

var m  # o mundo
var botao: Button
var _icone: TextureRect
var _titulo: Label
var _sub: Label
var _t := 0.0
var _id := ""


func _init(mundo) -> void:
	m = mundo


func montar() -> void:
	botao = Button.new()
	botao.custom_minimum_size = Vector2(284, 50)
	botao.size = Vector2(284, 50)
	botao.focus_mode = Control.FOCUS_NONE
	botao.visible = false
	for e in ["normal", "hover", "pressed"]:
		botao.add_theme_stylebox_override(e, Tema.caixa(Color("#3a2470") if e == "normal" else Color("#4b2f8c"), 14, Tema.OURO, 2, 0))
	botao.pressed.connect(abrir_carta)
	_icone = TextureRect.new()
	_icone.position = Vector2(8, 6)
	_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone.size = Vector2(38, 38)
	_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(_icone)
	_titulo = Tema.label("", 15, Tema.OURO, true)
	_sub = Tema.label("", 13, Color("#e8dcff"))
	for par in [[_titulo, 4.0], [_sub, 25.0]]:
		par[0].position = Vector2(54, par[1])
		par[0].size = Vector2(222, 22)
		par[0].clip_text = true
		par[0].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		par[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
		botao.add_child(par[0])
	m.add_child(botao)
	if m.camada_modal:
		m.move_child(botao, m.camada_modal.get_index())


static func textura(p: Dictionary) -> Texture2D:
	var c := "res://arte/itens/%s.png" % String(p.icone)
	return load(c if ResourceLoader.exists(c) else "res://arte/itens/pergaminho.png")


func processar(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or botao == null:
		return
	_t = 0.5
	var p := {} if m.novato() else Passos.atual(m.jogador)
	botao.visible = not p.is_empty() and m.mapa != null and not Casa.eh_casa(m.mapa.id)
	if p.is_empty() or m.bloqueado:
		return
	if Passos.feita(m.jogador, p):
		var ganho := Passos.concluir(m.jogador, p)
		m._recompensa("res://arte/itens/%s.png" % Rotina.icone_item(String(p.premio[0][0])), String(p.nome), "Tarefa feita!  +" + ganho, Tema.OURO)
		m._atualizar_hud()
		m._autosalvar()
		_t = 4.0  # o próximo espera o prêmio deste
		return
	if _id != String(p.id):
		_id = String(p.id)
		_icone.texture = textura(p)
		_titulo.text = "Novo: " + String(p.nome)
		_sub.text = String(p.tarefa)
		botao.tooltip_text = String(p.frase)
		if Passos.apresentar(m.jogador, p):
			m._toast("%s. %s" % [String(p.nome), String(p.frase)], Tema.OURO)
			botao.pivot_offset = Vector2(0, 25)
			var esc: Vector2 = botao.scale
			var tw: Tween = botao.create_tween()
			for k in 3:
				tw.tween_property(botao, "scale", esc * 1.08, 0.16)
				tw.tween_property(botao, "scale", esc, 0.16)


func abrir_carta() -> void:
	var p := Passos.atual(m.jogador)
	if p.is_empty() or m.bloqueado:
		return
	var raiz := Control.new()
	raiz.size = Vector2(1280, 720)
	var f := ColorRect.new()  # primeiro filho ColorRect: Esc fecha
	f.color = Color(0.03, 0.02, 0.07, 0.72)
	f.size = raiz.size
	raiz.add_child(f)
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 26))
	q.position = Vector2(370, 170)
	raiz.add_child(q)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(488, 0)
	q.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var im := TextureRect.new()
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.custom_minimum_size = Vector2(88, 88)
	im.texture = textura(p)
	h.add_child(im)
	var t := VBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(t)
	t.add_child(Tema.label("Novidade do nível %d" % int(p.nivel), 14, Tema.TEXTO_SUAVE))
	t.add_child(Tema.label(String(p.nome), 28, Tema.OURO, true))
	for l in [[String(p.frase), 17, Tema.TEXTO], ["Sua tarefa: %s." % String(p.tarefa), 18, Tema.BOM]]:
		var x := Tema.label(l[0], l[1], l[2], l[1] == 18)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.custom_minimum_size = Vector2(488, 0)
		v.add_child(x)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 8)
	v.add_child(pr)
	pr.add_child(Tema.label("Prêmio:", 16, Tema.TEXTO_SUAVE))
	for it in p.premio:
		pr.add_child(Tema.icone_item(Rotina.icone_item(String(it[0])), 30))
		pr.add_child(Tema.label(Rotina.texto_itens([it]), 16, Tema.TEXTO, true))
	var alvo := String(p.get("abrir", ""))
	var b := Tema.botao("Abrir agora" if alvo != "" else "Entendi", func():
		m._fechar_modal(raiz)
		if alvo == "":
			return
		var partes := alvo.split(".")
		(m if partes.size() == 1 else m.get(partes[0])).call(partes[-1]), true)
	b.custom_minimum_size = Vector2(220, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	m._abrir_modal(raiz)


## O mundo avisa toda tela que abre; as telas que contam como tarefa ficam marcadas.
func abriu_tela(cena: Control) -> void:
	var s: Script = cena.get_script()
	var nome := String(s.get_global_name()) if s else ""
	if nome != "" and Passos.lista().any(func(p): return String(p.get("tela", "")) == nome):
		Passos.abriu(m.jogador, nome)
