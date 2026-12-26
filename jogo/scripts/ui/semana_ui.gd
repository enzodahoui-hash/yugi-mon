class_name SemanaUI
extends RefCounted
## A Semana dos Reinos no mundo: o aviso do HUD com o tipo do dia ou o evento, o Pregoeiro e o quadro de avisos em
## cada praça e a tela do calendário [Q]. As regras ficam em core/eventos.gd.

var m  # o mundo (scripts/ui/mundo.gd)
var botao: Button
var _icone: TextureRect
var _titulo: Label
var _sub: Label
var _selo: Label
var _t_confere := 0.0
var _chave := "?"


func _init(mundo) -> void:
	m = mundo


# ================================================================ HUD

func montar() -> void:
	botao = Button.new()
	botao.custom_minimum_size = Vector2(284, 50)
	botao.focus_mode = Control.FOCUS_NONE
	botao.tooltip_text = "Tipo do dia, evento do fim de semana e Torneio  [Q]"
	botao.pressed.connect(func():
		if m.invasao_ui.resumo().is_empty():
			abrir()
		else:
			m.invasao_ui.abrir())
	_icone = TextureRect.new()
	_icone.position = Vector2(7, 5)
	_icone.size = Vector2(40, 40)
	_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(_icone)
	_titulo = Tema.label("", 15, Color.WHITE, true)
	_titulo.position = Vector2(54, 4)
	botao.add_child(_titulo)
	_sub = Tema.label("", 13, Color("#e8dcff"))
	_sub.position = Vector2(54, 25)
	botao.add_child(_sub)
	_selo = Tema.label("!", 14, Color.WHITE, true)
	_selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_selo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_selo.size = Vector2(22, 22)
	_selo.position = Vector2(268, -6)
	_selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selo.tooltip_text = "A carta da semana está com o Pregoeiro"
	_selo.add_theme_stylebox_override("normal", Tema.caixa(Color("#e0414f"), 11, Color.WHITE, 2, 0))
	botao.add_child(_selo)
	m.add_child(botao)
	if m.camada_modal:
		m.move_child(botao, m.camada_modal.get_index())
	atualizar()


## O que o aviso mostra agora: {icone, titulo, sub, cor}.
static func resumo() -> Dictionary:
	var t := Eventos.agora()
	var he := HoraEspecie.agora()
	if not he.is_empty():
		return {"icone": "res://arte/criaturas/%s.png" % he.especie, "titulo": "Hora: %s" % Dados.especies[he.especie].nome,
			"sub": "Fragmentos ×%d · %s" % [int(HoraEspecie.cfg().fragmentos), Eventos.duracao(int(he.fim) - t)], "cor": Color("#ffb34d")}
	var ev := Eventos.ativo()
	if ev != "":
		var i := Eventos.info(ev)
		var tit := String(i.nome)
		if ev == "cacada":
			tit = "Caçada: %s" % Dados.nome_elemento(Eventos.tipo_da_cacada())
		return {"icone": String(i.icone), "titulo": tit, "sub": "%s · %s" % [i.curto, Eventos.duracao(Eventos.fim_evento(t) - t)], "cor": Color(String(i.cor))}
	var tp := Eventos.tipo_do_dia()
	if tp != "":
		return {"icone": "tipo_" + tp, "titulo": "Tipo do dia: %s" % Dados.nome_elemento(tp), "sub": "3× mais comum · +25% Seiva", "cor": Tema.cor_elemento(tp)}
	var p := Eventos.info(Eventos.evento_da_semana(t))
	return {"icone": String(p.icone), "titulo": String(p.nome), "sub": "Começa hoje às %dh" % int(Eventos.cfg().inicio_h), "cor": Color(String(p.cor))}


func atualizar() -> void:
	if botao == null:
		return
	botao.visible = not Eventos.desligado and m.mapa != null and not Casa.eh_casa(m.mapa.id) and not m.novato()
	if not botao.visible:
		return
	var inv: Dictionary = m.invasao_ui.resumo()
	var r := resumo() if inv.is_empty() else inv
	botao.tooltip_text = "Tipo do dia, evento do fim de semana e Torneio  [Q]" if inv.is_empty() else "Invasão Dourada: quem veio e onde estão"
	_icone.texture = load(r.icone if String(r.icone).begins_with("res://") else "res://arte/itens/%s.png" % r.icone)
	_titulo.text = "%s  [Q]" % r.titulo if inv.is_empty() else String(r.titulo)
	_sub.text = r.sub
	var cor: Color = r.cor
	botao.add_theme_stylebox_override("normal", Tema.caixa(Color("#1d1430").lerp(cor, 0.18), 25, cor, 2, 6))
	botao.add_theme_stylebox_override("hover", Tema.caixa(Color("#1d1430").lerp(cor, 0.34), 25, Color.WHITE, 2, 6))
	botao.add_theme_stylebox_override("pressed", Tema.caixa(Color("#120b20"), 25, Tema.OURO, 2, 6))
	_selo.visible = inv.is_empty() and Eventos.carta_disponivel(m.jogador)


## Fica logo abaixo do painel do mago, que muda de altura. Devolve onde o próximo aviso pode começar.
func posicionar(y: float) -> Vector2:
	if botao == null or not botao.visible:
		return Vector2(20, y)
	botao.position = Vector2(16, y)
	return Vector2(botao.position.x + botao.size.x * botao.scale.x + 10, y + 5)


func processar(dt: float) -> void:
	_t_confere -= dt
	if _t_confere > 0.0 or m.bloqueado or Eventos.desligado or m.novato():
		return
	_t_confere = 5.0
	atualizar()
	if Eventos.chave() != _chave:
		_anunciar()


## Virou o dia ou o evento começou: avisa uma vez só.
func _anunciar() -> void:
	var vinha := _chave
	_chave = Eventos.chave()
	var t := Eventos.agora()
	var e := Eventos.estado(m.jogador)
	var marca := "%s:%d" % [_chave, Eventos.semana(t) if _chave.begins_with("ev:") else Eventos.dia(t)]
	if _chave == "" or String(e.avisado) == marca or vinha.begins_with("he:"):  # acabou a hora: o tipo do dia já foi dito
		return
	e.avisado = marca
	var r := resumo()
	if _chave.begins_with("he:"):
		m._recompensa(r.icone, "Hora da Espécie: %s!" % Dados.especies[_chave.trim_prefix("he:")].nome,
			"Domina a grama alta, com fragmentos em dobro e mais cintilantes.", r.cor)
	elif _chave.begins_with("ev:"):
		m._recompensa(r.icone, String(r.titulo) + "!", "%s até domingo. Veja em [Q]." % Eventos.info(Eventos.ativo()).curto, r.cor)
	else:
		m._toast("Hoje é dia de %s: essas criaturas aparecem 3× mais. [Q]" % Dados.nome_elemento(Eventos.tipo_do_dia()), r.cor)


func abrir(aba := "calendario") -> void:
	if m.bloqueado:
		return
	if Eventos.desligado:
		return
	var tela := TelaSemana.new()
	tela.jogador = m.jogador
	tela.aba = aba
	tela.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	tela.convite_usado.connect(func():
		m._fechar_modal(tela)
		_t_confere = 0.0)
	tela.ir_ate_pregoeiro.connect(func():
		m._fechar_modal(tela)
		ir_ate_pregoeiro())
	m._abrir_modal(tela)


func ir_ate_pregoeiro() -> void:
	var c := Eventos.celula_pregoeiro(m.mapa.id)
	if not m.mapa.exterior or c.x < 0:
		m._toast("Saia para a rua: o Pregoeiro fica na praça de cada reino.", Tema.TEXTO_SUAVE)
	elif not m.ir_ate_alvos({"celulas": [c], "interagir": true, "onde": "o Pregoeiro"}):
		m._toast("Não achei caminho até o Pregoeiro daqui.", Tema.TEXTO_SUAVE)


# ================================================================ na praça

func ao_entrar() -> void:
	Eventos.aplicar(m.mapa)
	atualizar()


func eh(k: String) -> bool:
	return k in ["pregoeiro", "quadro"]


func lista() -> Array:
	var r: Array = []
	for c in m.mapa.extras:
		if eh(String(m.mapa.extras[c])):
			r.append({"y": (c.y + 1) * m.T - 1.0, "tipo": "semana", "k": m.mapa.extras[c], "cel": c})
	return r


func desenhar(c: CanvasItem, o: Dictionary) -> void:
	if String(o.k) == "pregoeiro":
		m._desenhar_pessoa(c, "pregoeiro", Vector2(o.cel), m._olhar_npc(o.cel, 0), 0, false, Vector2.ZERO, m._respiro(o.cel))
		if Eventos.carta_disponivel(m.jogador):
			m._balao(c, Vector2(o.cel) * m.T - m.camera + Vector2(m.T / 2.0, -m.T * 0.55 + sin(m._t * 3) * 3), "!")
		return
	var tex: Texture2D = m._textura("obj_quadro_avisos")
	if tex:
		var tam: Vector2 = Vector2(tex.get_size()) * m.ESC
		var base: Vector2 = Vector2(o.cel) * m.T - m.camera
		c.draw_texture_rect(tex, Rect2((base + Vector2((m.T - tam.x) / 2.0 + 10, m.T - tam.y)).round(), tam), false)


func dica(k: String) -> String:
	return "[E] Conversar com o Pregoeiro" if k == "pregoeiro" else "[E] Ler o quadro de avisos"


func interagir(c: Vector2i) -> void:
	if String(m.mapa.extras.get(c, "")) == "quadro":
		abrir()
		return
	var itens := Eventos.pegar_carta(m.jogador)
	if itens.is_empty():
		await m._dialogo([_noticia()])
	else:
		m._autosalvar()
		await m._dialogo(["{sorrindo}Pregoeiro: \"Ouçam, ouçam! Chegou a carta da semana para %s!\"" % m.jogador.nome, _noticia()])
		m._recompensa("carta_semana", "Carta da semana", Festas.texto_itens(itens) + ". O baú está na Rotina [Y].", Color("#ffd98a"))
		m._atualizar_hud()
	abrir("loja" if Eventos.ativo() == "torneio" else "calendario")


## O que o Pregoeiro grita hoje.
func _noticia() -> String:
	var ev := Eventos.ativo()
	var t := Eventos.agora()
	if ev != "":
		var i := Eventos.info(ev)
		return "Pregoeiro: \"%s até domingo à meia-noite! %s\"" % [i.nome, i.texto]
	var prox := Eventos.info(Eventos.evento_da_semana(t))
	var tp := Eventos.tipo_do_dia()
	if tp != "":
		return "Pregoeiro: \"Hoje é dia de %s em todos os reinos! E na sexta, às %dh, começa: %s.\"" % [Dados.nome_elemento(tp), int(Eventos.cfg().inicio_h), prox.nome]
	return "Pregoeiro: \"É hoje! Às %dh começa: %s. %s\"" % [int(Eventos.cfg().inicio_h), prox.nome, prox.dica]
