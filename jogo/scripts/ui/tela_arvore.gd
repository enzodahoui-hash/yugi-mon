class_name TelaArvore
extends Control
## Árvore Arcana (Fase N, briefing 3): os 5 ramos em abas; cada ramo cresce de baixo para cima em 3 etapas
## (Raiz, Tronco e Copa) e só uma fica aberta: os talentos dela e o marco em cima. O Elemental tem 10 tipos por etapa.
## À direita, o detalhe do talento escolhido, os bônus somados e o Pergaminho do Recomeço.

signal mudou

const NOMES_EFEITO := {
	"atk": "Ataque das criaturas", "def": "Defesa das criaturas", "hp": "Vida das criaturas",
	"aco": "Aço Negro na mineração", "batida": "Batidas mais rápidas", "recarga": "Pedras voltam mais rápido",
	"veio_duplo": "Chance de Veio Duplo", "captura": "Chance de captura", "essencia_mistica": "Seiva Arcana",
	"totem": "Itens dos totens", "cintilante": "Chance de cintilante", "espiritos": "Força dos espíritos",
	"xp": "XP das criaturas", "missao": "Recompensa de missões", "espaco_espirito": "Espaço de espírito",
	"afinidade": "Dano com vantagem de tipo", "pele_elemental": "Menos dano de golpes fortes contra você",
	"mestre_elementos": "Dano do golpe do próprio tipo", "ultimo_folego": "Último Fôlego (1 vez por batalha)",
}
const ETAPAS := ["", "Raiz", "Tronco", "Copa"]
const FECHADA := 76.0
const ABERTA := 408.0
const ICONES_MARCO := {"domador_m1": "contrato_guilda", "domador_m3": "coroa_iv", "minerador_m3": "picareta_amarela", "colecionador_m3": "trevo_dourado"}
const ICONES := {
	"atk": "ginasio", "def": "escudo_duelo", "hp": "atr_vinculo", "aco": "aco_negro", "batida": "picareta_azul",
	"recarga": "evolucao_espiral", "captura": "selo_ouro", "essencia_mistica": "essencia_mistica", "totem": "ev_totens",
	"espiritos": "espirito_raro", "xp": "atr_sabedoria", "missao": "contrato_guilda", "cintilante": "ev_cintilantes",
	"ultimo_folego": "reviver", "veio_duplo": "aco_negro", "afinidade": "pedra_universal", "pele_elemental": "escudo_duelo",
	"mestre_elementos": "pedra_elemento", "espaco_espirito": "livro_espiritos",
}

var jogador: Jogador
var ramo := "domador"
var etapa := 0  # 0: abre a do talento escolhido ou a primeira que ainda falta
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
		topo.size = Vector2(1280, 112)
		add_child(topo)
	if sel != "" and not Talentos.no(sel).is_empty():
		etapa = int(Talentos.no(sel).camada)
	if etapa == 0:
		etapa = _etapa_atual()
	PecasGinasio.texto(self, "Árvore Arcana", 30, Tema.OURO, Rect2(24, 8, 300, 42), 0, true)
	PecasGinasio.figura(self, "res://arte/itens/essencia_mistica.png", Rect2(846, 10, 40, 40), false)
	PecasGinasio.texto(self, "%s de Seiva Arcana" % Rotina.milhar(jogador.inventario.essencia_mistica), 20, Tema.TEXTO, Rect2(892, 14, 372, 30))
	for k in Talentos.ORDEM_RAMOS.size():
		var r: String = Talentos.ORDEM_RAMOS[k]
		var ids := Talentos.nos_do_ramo(r)
		var n := ids.filter(func(id): return Talentos.tem(jogador, id)).size()
		var b := PecasGinasio.botao(self, "%s  %d/%d" % [Talentos.cfg().ramos[r].nome, n, ids.size()], Rect2(24 + k * 162, 58, 154, 48), func():
			ramo = r
			etapa = 0
			sel = ""
			msg = ""
			_confirmar_recomeco = false
			_montar(), ramo == r, 15)
		b.set_meta("ramo", r)
	var y := 118.0
	for c in [3, 2, 1]:  # a Raiz fica embaixo e a Copa em cima
		if c == etapa:
			_etapa_aberta(c, y)
			y += ABERTA + 10.0
		else:
			_etapa_fechada(c, y)
			y += FECHADA + 10.0
	_montar_detalhe()


## A primeira etapa que ainda tem marco para aprender (com tudo aprendido, a Copa).
func _etapa_atual() -> int:
	for c in [1, 2, 3]:
		if not Talentos.tem(jogador, "%s_m%d" % [ramo, c]):
			return c
	return 3


func _da_etapa(c: int) -> Array:
	return Talentos.nos_do_ramo(ramo).filter(func(i): return int(Talentos.no(i).camada) == c and not Talentos.no(i).get("marco", false))


func _liberada(c: int) -> bool:
	return c == 1 or Talentos.tem(jogador, "%s_m%d" % [ramo, c - 1])


## Etapa fechada: uma faixa só, com o marco e quanto falta. Tocar abre.
func _etapa_fechada(c: int, y: float) -> void:
	var marco := "%s_m%d" % [ramo, c]
	var d := Talentos.no(marco)
	var livre := _liberada(c)
	var b := _caixa_botao(self, Rect2(24, y, 802, FECHADA), Color(Tema.PAINEL, 0.93), Tema.BOM if Talentos.tem(jogador, marco) else (Tema.BORDA if livre else Color(Tema.BORDA, 0.5)), 2)
	b.set_meta("etapa", c)
	b.pressed.connect(func():
		etapa = c
		sel = ""
		msg = ""
		_confirmar_recomeco = false
		_montar())
	var fig := PecasGinasio.figura(b, _icone(marco), Rect2(14, 12, 52, 52), false)
	fig.modulate = Color.WHITE if livre else Color(0.5, 0.5, 0.58)
	PecasGinasio.texto(b, "%s  ·  %s" % [ETAPAS[c], d.nome], 19, Tema.TEXTO if livre else Color("#b9b3cc"), Rect2(82, 10, 500, 28))
	var ids := _da_etapa(c)
	var n := ids.filter(func(i): return Talentos.tem(jogador, i)).size()
	var t := "%d de %d talentos" % [n, ids.size()]
	if not livre:
		t = "Abre com o marco %s" % Talentos.no("%s_m%d" % [ramo, c - 1]).nome
	elif Talentos.tem(jogador, marco):
		t += "  ·  ✓ marco aprendido"
	PecasGinasio.texto(b, t, 16, Tema.BOM if Talentos.tem(jogador, marco) else Tema.TEXTO_SUAVE, Rect2(82, 38, 560, 26))
	PecasGinasio.texto(b, "Abrir", 17, Tema.OURO, Rect2(690, 25, 96, 28), 2)


## Etapa aberta: o marco grande em cima e os talentos embaixo, ligados por galhos.
func _etapa_aberta(c: int, y: float) -> void:
	var p := PecasGinasio.painel(self, Rect2(24, y, 802, ABERTA), Color(Tema.FUNDO, 0.82), Tema.BORDA, 2, 16)
	var ids := _da_etapa(c)
	var n := ids.filter(func(i): return Talentos.tem(jogador, i)).size()
	PecasGinasio.texto(p, ETAPAS[c], 22, Tema.OURO, Rect2(20, 10, 110, 32), 0, true)
	PecasGinasio.texto(p, "%d de %d talentos" % [n, ids.size()], 16, Tema.TEXTO_SUAVE, Rect2(130, 15, 220, 26))
	var l := Talentos.ao_alcance(jogador, ramo, c)
	if l.size() > 1:  # de uma vez: evita um toque por talento
		var custo := 0
		for id in l:
			custo += int(Talentos.no(id).custo)
		var bt := PecasGinasio.botao(p, "Aprender %d de uma vez · %s" % [l.size(), Rotina.milhar(custo)], Rect2(456, 8, 330, 42), func(): _aprender_varios(l), true, 16)
		bt.set_meta("varios", true)
	var marco := "%s_m%d" % [ramo, c]
	var elem := ramo == "elemental"
	var topo := 200.0 if not elem else 188.0
	for k in ids.size():  # os galhos ficam atrás dos cartões
		var x: float = (111.0 + k * 193.0) if not elem else (89.0 + (k % 5) * 156.0)
		if not elem or k < 5:
			_galho(p, Vector2(x, topo + 4), Vector2(401, 150), Talentos.tem(jogador, ids[k]) or (elem and Talentos.tem(jogador, ids[mini(k + 5, ids.size() - 1)])))
	_cartao_marco(p, marco, Rect2(121, 58, 560, 96))
	for k in ids.size():
		if elem:
			_cartao(p, ids[k], Rect2(16 + (k % 5) * 156, topo + int(k / 5.0) * 107, 146, 99))
		else:
			_cartao(p, ids[k], Rect2(20 + k * 193, topo, 183, 192))


func _aprender_varios(l: Array) -> void:
	var n := 0
	for id in l:
		if Talentos.comprar(jogador, id) == "":
			n += 1
	if n > 0:
		Som.efeito("conquista")
		mudou.emit()
	sel = ""
	msg = "%d talentos aprendidos!" % n
	_montar()


## Galho curvo entre um talento e o marco: aceso quando a seiva já passou por ali.
func _galho(pai: Control, de: Vector2, ate: Vector2, aceso: bool) -> void:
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
		pai.add_child(l)


func _estado(id: String) -> String:
	if Talentos.tem(jogador, id):
		return "tem"
	var m := Talentos.motivo(jogador, id)
	if m == "":
		return "pode"
	return "falta" if m.begins_with("Falta") else "trancado"


func _icone(id: String) -> String:
	var d := Talentos.no(id)
	if d.has("tipo"):
		var arq := "res://arte/itens/tipo_%s.png" % d.tipo
		return arq if ResourceLoader.exists(arq) else "res://arte/itens/runa_livre.png"
	if ICONES_MARCO.has(id):
		return "res://arte/itens/%s.png" % ICONES_MARCO[id]
	return "res://arte/itens/%s.png" % ICONES.get(String(d.efeito.keys()[0]), "essencia_mistica")


func _caixa_botao(pai: Control, ret: Rect2, cor: Color, borda: Color, larg: int) -> Button:
	var b := Button.new()
	b.position = ret.position
	b.size = ret.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", Tema.caixa(cor, 14, borda, larg, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.lightened(0.12), 14, Tema.OURO, larg, 4))
	b.add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.2), 14, Tema.OURO, larg, 4))
	pai.add_child(b)
	return b


func _botao_no(pai: Control, id: String, ret: Rect2) -> Button:
	var est := _estado(id)
	var d := Talentos.no(id)
	var cor: Color = {"tem": Color("#2f5a3c"), "pode": Color("#4a2f86"), "falta": Color("#2a2450")}.get(est, Tema.PAINEL)
	var borda: Color = {"tem": Tema.BOM, "pode": Tema.OURO}.get(est, Tema.cor_elemento(String(d.tipo)) if d.has("tipo") else Tema.BORDA)
	var b := _caixa_botao(pai, ret, cor, borda, 4 if id == sel else 2)
	b.set_meta("no", id)
	b.pressed.connect(func():
		sel = id
		msg = ""
		_confirmar_recomeco = false
		_montar())
	return b


## [texto, cor] do preço de um talento.
func _preco(id: String) -> Array:
	match _estado(id):
		"tem":
			return ["✓ Aprendido", Tema.BOM]
		"pode":
			return ["%s de Seiva" % Rotina.milhar(int(Talentos.no(id).custo)), Tema.OURO]
	return ["%s de Seiva" % Rotina.milhar(int(Talentos.no(id).custo)), Tema.TEXTO_SUAVE]


func _cartao(pai: Control, id: String, ret: Rect2) -> void:
	var d := Talentos.no(id)
	var b := _botao_no(pai, id, ret)
	var apagado := _estado(id) == "trancado"
	var cor := Tema.TEXTO if not apagado else Color("#b9b3cc")
	var pr := _preco(id)
	var fig: TextureRect
	if d.has("tipo"):
		fig = PecasGinasio.figura(b, _icone(id), Rect2(8, 9, 40, 40), false)
		PecasGinasio.texto(b, Dados.nome_elemento(String(d.tipo)), 16, cor, Rect2(53, 5, 92, 24))
		PecasGinasio.texto(b, "+%d%% dano" % roundi(float(d.efeito.values()[0]) * 100), 15, cor, Rect2(53, 28, 92, 22))
		PecasGinasio.texto(b, pr[0], 15, pr[1], Rect2(4, 66, ret.size.x - 8, 24), 1)
	else:
		fig = PecasGinasio.figura(b, _icone(id), Rect2(ret.size.x / 2 - 36, 14, 72, 72), false)
		PecasGinasio.texto(b, String(d.nome), 18, cor, Rect2(8, 96, ret.size.x - 16, 52), 1)
		PecasGinasio.texto(b, pr[0], 16, pr[1], Rect2(4, 156, ret.size.x - 8, 26), 1)
	if apagado:
		fig.modulate = Color(0.55, 0.55, 0.62)


func _cartao_marco(pai: Control, id: String, ret: Rect2) -> void:
	var d := Talentos.no(id)
	var b := _botao_no(pai, id, ret)
	if _estado(id) != "tem":
		b.add_theme_stylebox_override("normal", Tema.caixa(Color("#3a2a5e"), 14, Tema.OURO if _estado(id) == "pode" else Color(Tema.OURO, 0.55), 4 if id == sel else 3, 4))
	PecasGinasio.figura(b, _icone(id), Rect2(14, 16, 64, 64), false)
	PecasGinasio.texto(b, "★ " + String(d.nome), 20, Tema.OURO, Rect2(92, 6, 320, 28))
	PecasGinasio.texto(b, String(d.descricao), 15, Tema.TEXTO, Rect2(92, 34, 456, 56))
	var pr := _preco(id)
	PecasGinasio.texto(b, pr[0], 16, pr[1], Rect2(396, 9, 152, 24), 2)


func _montar_detalhe() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.95), 16, Tema.BORDA, 2, 12))
	p.position = Vector2(846, 60)
	p.size = Vector2(414, 594)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	if sel == "":
		v.add_child(Tema.label("Escolha um talento", 20, Tema.OURO))
		var dica := Tema.label("A Seiva Arcana é gasta só aqui. O ramo cresce de baixo para cima: 4 talentos da etapa liberam o marco, e o marco abre a etapa de cima.", 16, Tema.TEXTO_SUAVE)
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dica.custom_minimum_size = Vector2(370, 0)
		v.add_child(dica)
		v.add_child(HSeparator.new())
		v.add_child(Tema.label("Como ganhar Seiva Arcana", 17, Tema.OURO))
		var fontes := VBoxContainer.new()  # juntinhas: o painel não pode encostar no "Fechar"
		fontes.add_theme_constant_override("separation", 1)
		v.add_child(fontes)
		for f in Talentos.como_ganhar(jogador):
			var h := HBoxContainer.new()
			fontes.add_child(h)
			var t := Tema.label(String(f[0]), 15, Tema.TEXTO)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(t)
			h.add_child(Tema.label(String(f[1]), 15, Color("#c9b2ff")))
	else:
		var d := Talentos.no(sel)
		v.add_child(Tema.label(("★ " if d.get("marco", false) else "") + String(d.nome), 22, Tema.OURO, true))
		v.add_child(Tema.label("%s · %s · mago nível %d" % [Talentos.cfg().ramos[d.ramo].nome, ETAPAS[int(d.camada)], int(d.nivel)], 15, Tema.TEXTO_SUAVE))
		var ef := Tema.label(_texto(sel), 16, Tema.TEXTO)
		ef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ef.custom_minimum_size = Vector2(370, 0)
		v.add_child(ef)
		if Talentos.tem(jogador, sel):
			v.add_child(Tema.label("✓ Aprendido", 18, Tema.BOM))
		else:
			var m := Talentos.motivo(jogador, sel)
			var b := Tema.botao("Aprender · %s de Seiva" % Rotina.milhar(int(d.custo)), func():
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
	rol.custom_minimum_size = Vector2(370, 90)
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rol)
	var lista := VBoxContainer.new()
	rol.add_child(lista)
	if soma.is_empty():
		lista.add_child(Tema.label("Nenhum talento ainda.", 15, Tema.TEXTO_SUAVE))
	var chaves := soma.keys()
	chaves.sort()
	for k in chaves:
		lista.add_child(Tema.label("• %s %s" % [_nome_efeito(k), _valor(k, soma[k])], 16, Tema.BOM))
	var c := Talentos.custo_recomeco(jogador)
	var rt := "Pergaminho do Recomeço · %s" % ("grátis" if c == 0 else "%s Aço" % Rotina.milhar(c))
	if _confirmar_recomeco:
		rt = "Confirmar: devolver %s de Seiva?" % Rotina.milhar(Talentos.essencia_gasta(jogador))
	var br := Tema.botao(rt, func():
		if not _confirmar_recomeco:
			_confirmar_recomeco = true
			_montar()
			return
		_confirmar_recomeco = false
		var r := Talentos.recomecar(jogador)
		msg = "Árvore zerada: a Seiva voltou." if r == "" else r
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
