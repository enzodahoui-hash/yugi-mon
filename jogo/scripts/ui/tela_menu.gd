class_name TelaMenu
extends Control
## Menu do jogo (27/12, pedido do dono: "muitas opções, confuso"). Era uma lista de 14 linhas; agora são três respostas:
## o que vale a pena fazer agora (de `ProximoPasso`), onde lutar e o que há de aventura. Foto, Salvar e Opções ficam no pé.
## Sistema novo ganha uma linha em `lutar()` ou `aventura()`; cada grupo mostra só o próximo que ainda vai abrir.

const SUAVE := Color("#b8aee0")
const FAZER := Color("#e0414f")
const FEITO := Color("#2f9e63")
const POR_GRUPO := 8
const ICONES := {"semana": "calendario_rotina", "rivais": "escudo_duelo", "enigma": "cristal_reaprender", "desafio": "desafio_mes", "torre": "torre_sem_fim",
	"placar_ordens": "ginasio", "armadura": "arm_chapeu_agua", "album": "arm_cajado_fogo", "oficina": "ramo_picaretas", "mitica": "pergaminho_fenda", "lendaria": "pergaminho_fenda"}

var m  # o mundo


func _ready() -> void:
	size = Vector2(1280, 720)
	theme = Tema.obter()
	PecasGinasio.fundo(self, Color("#6d4bd0"))
	PecasGinasio.texto(self, "Menu", 32, Tema.OURO, Rect2(24, 10, 400, 44), 0, true)
	var y := 62.0
	var dicas := agora()
	if not dicas.is_empty():
		PecasGinasio.texto(self, "Vale a pena agora", 20, Color.WHITE, Rect2(24, 58, 500, 28))
		var larg := (1240.0 - 14.0 * 2) / 3.0
		for i in dicas.size():
			_dica(dicas[i], Rect2(20 + i * (larg + 14.0), 90, larg, 92))
		y = 196.0
	_grupo("Lutar", "escudo_duelo", lutar(), Rect2(20, y, 613, 440))
	_grupo("Aventura", "mapa_tesouro", aventura(), Rect2(647, y, 613, 440))
	var pe: Array = [["Modo Foto [Z]", m.abrir_foto], ["Opções", m.abrir_opcoes]]
	if Criador.ligado():
		pe.append(["Modo criador [F1]", m.abrir_criador])
	elif Criador.disponivel():
		PecasGinasio.botao(self, "Modo criador", Rect2(204 + pe.size() * 184, 652, 170, 52), _entrar_criador)
	var salvar := PecasGinasio.botao(self, "Salvar jogo", Rect2(20, 652, 170, 52), func(): pass)
	salvar.pressed.connect(func():
		m.salvar()
		salvar.text = "Salvo ✓"
		salvar.disabled = true)
	for i in pe.size():
		PecasGinasio.botao(self, String(pe[i][0]), Rect2(204 + i * 184, 652, 170, 52), _ir.bind(pe[i][1]))


## Fecha o menu e abre a tela escolhida.
func _ir(acao: Callable) -> void:
	m._fechar_modal(self)
	acao.call()


func _entrar_criador() -> void:
	JanelaSim.pedir(self, "Entrar no modo criador?", "É um jogo separado para testar tudo. O seu jogo fica salvo como está e você volta quando quiser.", "Entrar", func():
		m._autosalvar()
		Criador.escolher(true)
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))


## Até 3 coisas mais perto de acabar, uma de cada sistema.
func agora() -> Array:
	var r: Array = []
	for p in ProximoPasso.lista(m.jogador, Rotina.agora()):
		if r.size() < 3 and not r.any(func(x): return x.acao == p.acao):
			r.append(p)
	return r


## Linha de sistema: [ícone, nome, tecla, situação, ação, aviso]. Aviso: "" nada, "!" ou um número = tem o que fazer, "ok" = feito hoje.
func lutar() -> Array:
	var j: Jogador = m.jogador
	var r: Array = []
	if Ginasios.liberado(j):
		var n := Ginasios.minhas(j).size()
		r.append(["ginasio", "Ginásios", "", "Tome a sua primeira torre" if n == 0 else ("1 torre é sua" if n == 1 else "%d torres são suas" % n), m.ginasios_ui.abrir_painel, ""])
	if j.nivel >= int(Raids.dados().treino.nivel):
		var ls := Raids.lendarias_da_semana(j)
		var venceu := ls.filter(func(x): return x.vencida).size()
		r.append(["pergaminho_fenda", "Raids Lendárias", "", "Abrem no nível %d" % int(Raids.dados().lendaria.nivel) if j.nivel < int(Raids.dados().lendaria.nivel) else "%d de %d vencidas na semana" % [venceu, ls.size()], m.abrir_lendarias, "ok" if venceu == ls.size() else ""])
	if TresRivais.liberado(j):
		var f := TresRivais.faltam(j)
		r.append(["escudo_duelo", "Três Rivais", "", "Feitos! Voltam na segunda" if f == 0 else ("Falta 1 duelo da semana" if f == 1 else "Faltam %d duelos da semana" % f), m.rivais_ui.abrir, "ok" if f == 0 else str(f)])
	if Circuito.liberado(j):
		var div := int(Circuito.estado(j).div)
		r.append(["circuito_" + String(Circuito.info(div).id), "Circuito dos Magos", "", "%dº na divisão %s" % [Circuito.posicao_agora(j), Circuito.nome(div)], m.circuito_ui.abrir, "!" if Circuito.em_serie(j, Rotina.agora()) else ""])
	if EnigmaDuelo.liberado(j):
		var feito: bool = EnigmaDuelo.estado(j, Rotina.agora()).feito
		r.append(["cristal_reaprender", "Enigma de Duelo", "", "Resolvido! Amanhã tem outro" if feito else "O de hoje espera por você", m.enigma_ui.abrir, "ok" if feito else "!"])
	if DesafioMes.liberado(j):
		r.append(["desafio_mes", "Desafio do Mês", "", "%d de 36 estrelas" % DesafioMes.total(j), m.desafio_mes_ui.abrir, "!" if DesafioMes.algum_premio(j) else ""])
	if Cerco.liberado(j):
		r.append(["cerco", "Cerco de Domingo", "", ("O castelo é seu" if Cerco.desconto(j) > 0.0 else "É hoje: tome o castelo") if Cerco.domingo() else "Começa em %s" % Eventos.duracao(Cerco.falta()), m.cerco_ui.abrir, "!" if Cerco.pode_lutar(j) else ""])
	if TorreSemFim.liberado(j):
		r.append(["torre_sem_fim", "Torre sem Fim", "", "Andar %d  ·  recorde %d" % [int(TorreSemFim.estado(j).andar) + 1, TorreSemFim.recorde(j)], m.torre_ui.abrir, ""])
	return r + _vai_abrir([["ginasio", "ginasio", Ginasios.liberado(j)], ["enigma", "cristal_reaprender", EnigmaDuelo.liberado(j)], ["circuito", "circuito_vela", Circuito.liberado(j)],
		["rivais", "escudo_duelo", TresRivais.liberado(j)], ["cerco", "cerco", Cerco.liberado(j)], ["desafio_mes", "desafio_mes", DesafioMes.liberado(j)], ["torre", "torre_sem_fim", TorreSemFim.liberado(j)]])


func aventura() -> Array:
	var j: Jogador = m.jogador
	var abertas: int = m._missoes_abertas().size()
	var r: Array = [
		["pergaminho", "Missões", "J", "Crônica, sagas e pedidos" if abertas == 0 else ("1 missão aberta" if abertas == 1 else "%d missões abertas" % abertas), m.abrir_diario, ""],
		["calendario_rotina", "Semana dos Reinos", "Q", "Tipo do dia e Torneio", m.semana_ui.abrir, ""]]
	if Passos.aberto(j, "vigilia"):
		r.append(["vigilia" if ResourceLoader.exists("res://arte/itens/vigilia.png") else "lanterna_mineiro", "Vigília", "N", "Ligada: toque para parar" if m.vigilia else "O mago trabalha sozinho", m.alternar_vigilia, ""])
	if BausMundo.liberado(j):
		var e := BausMundo.estado(j)
		var mapa := BausMundo.tem_mapa(j)
		var np := int(BausMundo.cfg().mapa.pedacos)
		r.append(["mapa_tesouro" if mapa else "bau_reforcado", "Baús e tesouros", "", "Mapa inteiro: ache o X" if mapa else "%d hoje  ·  mapa %d de %d" % [int(e.abertos), mini(int(e.pedacos), np), np], m.baus_ui.abrir, "!" if mapa else ""])
	if Pocoes.liberado(j):
		r.append(["pocao_cintilante", "Poções", "", "Cintilantes, IV alto e raras", m.abrir_pocoes, ""])
	if Guilda.estado(j).aberta:
		r.append(["contrato_guilda", "Guilda", "", "Procurados e serviços", m.guilda_ui.abrir, ""])
	return r + _vai_abrir([["vigilia", "vigilia", Passos.aberto(j, "vigilia")], ["baus", "bau_reforcado", BausMundo.liberado(j)], ["guilda", "contrato_guilda", Guilda.estado(j).aberta], ["pocoes", "pocao_cintilante", Pocoes.liberado(j)]])


## Só o próximo sistema que vai abrir, apagado: [[passo, ícone, já aberto]].
func _vai_abrir(l: Array) -> Array:
	var melhor: Array = []
	for x in l:
		var p := Passos.passo(String(x[0]))
		if not x[2] and int(p.nivel) > m.jogador.nivel and (melhor.is_empty() or int(p.nivel) < melhor[0]):
			melhor = [int(p.nivel), x[1], p.nome]
	return [] if melhor.is_empty() else [[melhor[1], melhor[2], "", "Abre no nível %d do mago" % melhor[0], Callable(), ""]]


func _dica(p: Dictionary, r: Rect2) -> void:
	var b := _quadro(self, r, Color("#4a3413"), Tema.OURO)
	b.pressed.connect(_ir.bind(m.seguir_proximo_passo.bind(p)))
	var ic := Tema.icone_item(String(p.get("icone", ICONES.get(String(p.acao), "circuito_vela" if p.acao == "circuito" else "pergaminho"))), 60)
	ic.position = Vector2(14, 16)
	b.add_child(ic)
	PecasGinasio.texto(b, String(p.titulo), 19, Tema.OURO, Rect2(86, 8, r.size.x - 98, 26))
	var t := PecasGinasio.texto(b, String(p.texto), 16, Color.WHITE, Rect2(86, 34, r.size.x - 98, 50))
	t.max_lines_visible = 2
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _grupo(nome: String, icone: String, itens: Array, r: Rect2) -> void:
	r.size.y = 58 + ceili(itens.size() / 2.0) * 95  # poucos sistemas abertos: quadro pequeno, sem vazio
	var p := PecasGinasio.painel(self, r, Color("#1b1433", 0.92), Color("#57479c"), 2, 18)
	var ic := Tema.icone_item(icone, 34)
	ic.position = Vector2(16, 8)
	p.add_child(ic)
	PecasGinasio.texto(p, nome, 24, Color.WHITE, Rect2(60, 9, 400, 34), 0, true)
	for i in mini(itens.size(), POR_GRUPO):
		_linha(p, itens[i], Rect2(12 + (i % 2) * 297, 52 + int(i / 2.0) * 95, 291, 87))


func _linha(pai: Control, it: Array, r: Rect2) -> void:
	var aberto: bool = (it[4] as Callable).is_valid()
	var b := _quadro(pai, r, Color("#2c2354"), Color("#57479c"))
	b.set_meta("nome", it[1])
	var ic := Tema.icone_item(String(it[0]), 56)
	ic.position = Vector2(12, 15)
	b.add_child(ic)
	var nome := PecasGinasio.texto(b, String(it[1]) + ("  [%s]" % it[2] if it[2] != "" else ""), 18, Color.WHITE, Rect2(78, 15, 205, 28))
	var sit := PecasGinasio.texto(b, String(it[3]), 15, SUAVE, Rect2(78, 43, 207, 26))
	for l in [nome, sit]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if not aberto:
		b.disabled = true
		ic.modulate = Color(0.35, 0.33, 0.45)
		nome.modulate = Color(1, 1, 1, 0.55)
		return
	b.pressed.connect(_ir.bind(it[4]))
	if it[5] != "":
		var feito: bool = it[5] == "ok"
		var s := Tema.label("✓" if feito else String(it[5]), 16, Color.WHITE, true)
		s.add_theme_stylebox_override("normal", Tema.caixa(FEITO if feito else FAZER, 13, Color.WHITE, 2, 0))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		s.position = Vector2(r.size.x - 22, -6)
		s.size = Vector2(26, 26)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(s)


func _quadro(pai: Control, r: Rect2, cor: Color, borda: Color) -> Button:
	var b := Button.new()
	b.position = r.position
	b.custom_minimum_size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", Tema.caixa(cor, 14, borda, 2, 0))
	b.add_theme_stylebox_override("hover", Tema.caixa(cor.lightened(0.14), 14, Tema.OURO, 3, 0))
	b.add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.25), 14, Tema.OURO, 3, 0))
	b.add_theme_stylebox_override("disabled", Tema.caixa(Color("#1f193a"), 14, Color("#3a3163"), 2, 0))
	pai.add_child(b)
	b.set_deferred("size", r.size)
	return b
