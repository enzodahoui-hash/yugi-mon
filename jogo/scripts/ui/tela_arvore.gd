class_name TelaArvore
extends Control
## Árvore Arcana (Fase N, briefing 3): os 5 ramos em abas; em cada ramo as camadas crescem de baixo para cima
## (4 talentos, depois o marco). O Elemental tem 10 tipos por camada. À direita, o detalhe do talento escolhido,
## os bônus somados e o Pergaminho do Recomeço.

signal mudou

const NOMES_EFEITO := {
	"atk": "Ataque das criaturas", "def": "Defesa das criaturas", "hp": "Vida das criaturas",
	"aco": "Aço Negro na mineração", "batida": "Batidas mais rápidas", "recarga": "Pedras voltam mais rápido",
	"veio_duplo": "Chance de Veio Duplo", "captura": "Chance de captura", "essencia_mistica": "Essência Mística",
	"totem": "Itens dos totens", "cintilante": "Chance de cintilante", "espiritos": "Força dos espíritos",
	"xp": "XP das criaturas", "missao": "Recompensa de missões", "espaco_espirito": "Espaço de espírito",
	"afinidade": "Dano com vantagem de tipo", "pele_elemental": "Menos dano de golpes fortes contra você",
	"mestre_elementos": "Dano do golpe do próprio tipo", "ultimo_folego": "Último Fôlego (1 vez por batalha)",
}

var jogador: Jogador
var ramo := "domador"
var sel := ""
var msg := ""
var _confirmar_recomeco := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	_montar()


func _montar() -> void:
	for c in get_children():
		if not c.has_meta("fechar_modal"):  # o "Fechar [Esc]" do mundo fica
			c.queue_free()
	call_deferred("_fechar_na_frente")
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	if ResourceLoader.exists("res://arte/reinos/arvore_fundo.png"):
		var f := TextureRect.new()
		f.texture = load("res://arte/reinos/arvore_fundo.png")
		f.size = Vector2(1280, 720)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		f.modulate = Color(0.5, 0.48, 0.62)  # escuro o bastante para ler os talentos por cima
		add_child(f)
		var topo := ColorRect.new()
		topo.color = Color(Tema.FUNDO, 0.72)
		topo.size = Vector2(1280, 108)
		add_child(topo)
	var cab := Tema.label("Árvore Arcana", 30, Tema.OURO, true)
	cab.position = Vector2(24, 12)
	add_child(cab)
	var es := HBoxContainer.new()
	es.position = Vector2(300, 16)
	es.add_theme_constant_override("separation", 8)
	add_child(es)
	es.add_child(Tema.icone_item("essencia_mistica", 32))
	es.add_child(Tema.label("Essência Mística %d   ·   gasta na árvore %d   ·   talentos %d" % [jogador.inventario.essencia_mistica, Talentos.essencia_gasta(jogador), jogador.talentos.size()], 17, Tema.TEXTO))
	var abas := HBoxContainer.new()
	abas.position = Vector2(24, 60)
	abas.add_theme_constant_override("separation", 6)
	add_child(abas)
	for r in Talentos.ORDEM_RAMOS:
		var n := 0
		for id in Talentos.nos_do_ramo(r):
			if Talentos.tem(jogador, id):
				n += 1
		var b := Tema.botao("%s  %d/%d" % [Talentos.cfg().ramos[r].nome, n, Talentos.nos_do_ramo(r).size()], func():
			ramo = r
			sel = ""
			msg = ""
			_montar(), ramo == r)
		b.custom_minimum_size = Vector2(146, 40)
		b.add_theme_font_size_override("font_size", 14)  # as 5 abas cabem antes do painel da direita
		abas.add_child(b)
	if ramo == "elemental":
		_montar_elemental()
	else:
		_montar_ramo()
	_montar_detalhe()


## Ramo comum: 3 camadas de 4 talentos, cada uma com o seu marco em cima.
func _montar_ramo() -> void:
	var ids := Talentos.nos_do_ramo(ramo)
	for c in [1, 2, 3]:  # os galhos ficam atrás dos botões
		var base: float = 604.0 - 184.0 * (c - 1)
		var marco: String = "%s_m%d" % [ramo, c]
		var da_camada: Array = ids.filter(func(i): return int(Talentos.no(i).camada) == c and not Talentos.no(i).get("marco", false))
		for k in da_camada.size():
			_galho(Vector2(132 + k * 200, base + 4), Vector2(432, base - 24), Talentos.tem(jogador, da_camada[k]))
			if c < 3:
				_galho(Vector2(432, base - 88), Vector2(132 + k * 200, base - 118), Talentos.tem(jogador, marco))
	var y := 604.0
	for c in [1, 2, 3]:
		var nos: Array = ids.filter(func(i): return int(Talentos.no(i).camada) == c and not Talentos.no(i).get("marco", false))
		for k in nos.size():
			_botao_no(nos[k], Vector2(40 + k * 200, y), Vector2(184, 70))
		y -= 92
		_botao_no("%s_m%d" % [ramo, c], Vector2(240, y), Vector2(384, 74))
		y -= 92


## Elemental: 10 tipos em duas fileiras de 5 por camada, com o marco em cima.
func _montar_elemental() -> void:
	var ids := Talentos.nos_do_ramo("elemental")
	var y := 640.0
	for c in [1, 2, 3]:
		var nos: Array = ids.filter(func(i): return int(Talentos.no(i).camada) == c and not Talentos.no(i).get("marco", false))
		for k in nos.size():
			_botao_no(nos[k], Vector2(30 + (k % 5) * 160, y - 58 * (1 - int(k / 5))), Vector2(150, 52))
		y -= 116
		_botao_no("elemental_m%d" % c, Vector2(240, y), Vector2(384, 52))
		y -= 64


## Galho curvo entre um talento e o marco: aceso quando a seiva já passou por ali.
func _galho(de: Vector2, ate: Vector2, aceso: bool) -> void:
	var meio := (de.y + ate.y) / 2.0
	var pontos := PackedVector2Array()
	for i in 13:
		pontos.append(de.bezier_interpolate(Vector2(de.x, meio), Vector2(ate.x, meio), ate, i / 12.0))
	for camada in ([[12.0, Color(Tema.OURO, 0.22)], [4.0, Tema.OURO]] if aceso else [[4.0, Color(0.62, 0.55, 0.78, 0.55)]]):
		var l := Line2D.new()
		l.points = pontos
		l.width = float(camada[0])
		l.default_color = camada[1]
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.antialiased = true
		add_child(l)


func _estado(id: String) -> String:
	if Talentos.tem(jogador, id):
		return "tem"
	var m := Talentos.motivo(jogador, id)
	if m == "":
		return "pode"
	return "falta" if m.begins_with("Falta") else "trancado"


func _botao_no(id: String, pos: Vector2, tam: Vector2) -> void:
	var d := Talentos.no(id)
	if d.is_empty():
		return
	var est := _estado(id)
	var marco: bool = d.get("marco", false)
	var cor := Tema.PAINEL
	var borda := Tema.BORDA
	if d.has("tipo"):
		borda = Tema.cor_elemento(String(d.tipo))
	match est:
		"tem":
			cor = Color("#2f5a3c")
			borda = Tema.BOM
		"pode":
			cor = Color("#4a2f86")
			borda = Tema.OURO
		"falta":
			cor = Color("#2a2450")
		_:
			cor = Color(Tema.PAINEL, 0.86)
	if marco and est != "tem":
		borda = Tema.OURO if est == "pode" else Color(Tema.OURO, 0.45)
	var b := Button.new()
	b.position = pos
	b.size = tam
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lg := 4 if id == sel else (3 if marco else 2)
	b.add_theme_stylebox_override("normal", Tema.caixa(cor, 14 if marco else 10, borda, lg, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.lightened(0.12), 14 if marco else 10, Tema.OURO, lg, 4))
	b.add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.2), 14 if marco else 10, Tema.OURO, lg, 4))
	var txt := String(d.nome)
	if d.has("tipo"):
		txt = "%s\n+%d%% dano" % [Dados.nome_elemento(String(d.tipo)), roundi(float(d.efeito.values()[0]) * 100)]
	elif marco:
		txt = "★ %s" % txt
	if est != "tem":
		txt += ("\n" if not d.has("tipo") else "  ") + ("%d ✦" % int(d.custo))
	else:
		txt += ("\n" if not d.has("tipo") else "  ") + "✓"
	b.text = txt
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 13 if d.has("tipo") else (17 if marco else 15))
	b.add_theme_color_override("font_color", Tema.TEXTO if est != "trancado" else Tema.TEXTO_SUAVE)
	b.pressed.connect(func():
		sel = id
		msg = ""
		_confirmar_recomeco = false
		_montar())
	add_child(b)


func _montar_detalhe() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.95), 16, Tema.BORDA, 2, 12))
	p.position = Vector2(846, 60)
	p.size = Vector2(414, 600)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	if sel == "":
		v.add_child(Tema.label("Escolha um talento", 20, Tema.OURO))
		var dica := Tema.label("A Essência Mística é gasta aqui e, do nível 40 em diante, para fortalecer criaturas. Cada camada abre com o marco da camada de baixo.", 15, Tema.TEXTO_SUAVE)
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dica.custom_minimum_size = Vector2(370, 0)
		v.add_child(dica)
		v.add_child(HSeparator.new())
		v.add_child(Tema.label("Como ganhar Essência Mística", 17, Tema.OURO))
		for f in Talentos.como_ganhar(jogador):
			var h := HBoxContainer.new()
			v.add_child(h)
			var t := Tema.label(String(f[0]), 15, Tema.TEXTO)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(t)
			h.add_child(Tema.label(String(f[1]), 15, Color("#c9b2ff")))
	else:
		var d := Talentos.no(sel)
		v.add_child(Tema.label(("★ " if d.get("marco", false) else "") + String(d.nome), 22, Tema.OURO, true))
		v.add_child(Tema.label("%s · camada %d · mago nível %d" % [Talentos.cfg().ramos[d.ramo].nome, int(d.camada), int(d.nivel)], 15, Tema.TEXTO_SUAVE))
		var ef := Tema.label(_texto(sel), 16, Tema.TEXTO)
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ef.custom_minimum_size = Vector2(370, 0)
		v.add_child(ef)
		if Talentos.tem(jogador, sel):
			v.add_child(Tema.label("✓ Aprendido", 18, Tema.BOM))
		else:
			var m := Talentos.motivo(jogador, sel)
			var b := Tema.botao("Aprender · %d Essência Mística" % int(d.custo), func():
				var r := Talentos.comprar(jogador, sel)
				msg = "Talento aprendido: %s!" % d.nome if r == "" else r
				if r == "":
					Som.efeito("conquista")
					mudou.emit()
				_montar(), m == "")
			b.disabled = m != ""
			v.add_child(b)
			if m != "":
				var lm := Tema.label(m, 15, Tema.RUIM)
				lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lm.custom_minimum_size = Vector2(370, 0)
				v.add_child(lm)
	v.add_child(HSeparator.new())
	v.add_child(Tema.label("Bônus da árvore", 18, Tema.OURO))
	var soma := {}
	for id in jogador.talentos:
		var e: Dictionary = Talentos.no(id).get("efeito", {})
		for k in e:
			soma[k] = float(soma.get(k, 0.0)) + float(e[k])
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(370, 180)
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rol)
	var lista := VBoxContainer.new()
	rol.add_child(lista)
	if soma.is_empty():
		lista.add_child(Tema.label("Nenhum talento ainda.", 15, Tema.TEXTO_SUAVE))
	var chaves := soma.keys()
	chaves.sort()
	for k in chaves:
		lista.add_child(Tema.label("• %s %s" % [_nome_efeito(k), _valor(k, soma[k])], 15, Tema.BOM))
	var c := Talentos.custo_recomeco(jogador)
	var rt := "Pergaminho do Recomeço · %s" % ("grátis" if c == 0 else "%d Aço" % c)
	if _confirmar_recomeco:
		rt = "Confirmar: devolver %d Essência?" % Talentos.essencia_gasta(jogador)
	var br := Tema.botao(rt, func():
		if not _confirmar_recomeco:
			_confirmar_recomeco = true
			_montar()
			return
		_confirmar_recomeco = false
		var r := Talentos.recomecar(jogador)
		msg = "Árvore zerada: a Essência voltou." if r == "" else r
		if r == "":
			sel = ""
			mudou.emit()
		_montar())
	br.disabled = jogador.talentos.is_empty()
	v.add_child(br)
	if msg != "":
		var lm := Tema.label(msg, 16, Tema.OURO, true)
		lm.position = Vector2(846, 668)
		lm.size = Vector2(414, 24)
		lm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(lm)


func _texto(id: String) -> String:
	var d := Talentos.no(id)
	if d.has("descricao"):
		return String(d.descricao)
	var partes: Array = []
	for k in d.efeito:
		partes.append("%s %s" % [_nome_efeito(k), _valor(k, d.efeito[k])])
	return ", ".join(partes) + "."


func _nome_efeito(k: String) -> String:
	if k.begins_with("dano_"):
		return "Dano de golpes de %s" % Dados.nome_elemento(k.substr(5))
	return String(NOMES_EFEITO.get(k, k))


func _valor(k: String, x: float) -> String:
	if k == "espaco_espirito":
		return "+%d" % roundi(x)
	if k == "ultimo_folego":
		return ""
	return "+%d%%" % roundi(x * 100)


## O botão "Fechar [Esc]" do mundo volta para a frente depois de remontar a tela.
func _fechar_na_frente() -> void:
	for c in get_children():
		if c.has_meta("fechar_modal"):
			move_child(c, -1)
