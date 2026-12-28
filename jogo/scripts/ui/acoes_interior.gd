class_name AcoesInterior
extends RefCounted
## Ações dos interiores (Fase I): o que acontece quando o jogador interage com um móvel ou uma pessoa
## de uma sala. Cada ação vem do JSON da sala ({tipo, dica, ...}, gerado por ferramentas/gerar_interiores.py).
## Usa as telas e os diálogos do mundo (`m`).

signal _escolheu(i: int)

var m  # Mundo (ui/mundo.gd)
const BONUS_MAO := 0.25  ## Aço a mais em vitória sem usar o Auto
var ultimo := {}  # {rodadas, caidos} do duelo que acabou agora
var venceu_na_mao := false  ## o último duelo foi vencido sem o Auto
var pediu_time := false  ## no fim do duelo o jogador apertou "Trocar o time"


func _init(mundo) -> void:
	m = mundo


## A ação de uma célula: a do móvel ou a da pessoa ("acao" do NPC).
static func acao_em(mapa: Mapa, c: Vector2i) -> Dictionary:
	var k := "%d,%d" % [c.x, c.y]
	if mapa.acoes.has(k):
		return mapa.acoes[k]
	if mapa.npcs.has(k) and (mapa.npcs[k] as Dictionary).has("acao"):
		return mapa.npcs[k].acao
	return {}


func executar(ac: Dictionary, c: Vector2i) -> void:
	if m.bloqueado:
		return
	var n: Dictionary = m.mapa.npcs.get("%d,%d" % [c.x, c.y], {})
	if not (n.get("falas", []) as Array).is_empty():
		await m._dialogo(n.falas)
	match String(ac.get("tipo", "")):
		"cama":
			m.jogador.curar_time()
			m.jogador.diario["sonecas"] = int(m.jogador.diario.get("sonecas", 0)) + 1
			m.salvar()
			m._dialogo(["Você descansa um pouco. Seus Místicos recuperaram toda a energia.", "(Jogo salvo.)"])
		"falar":
			m._dialogo(ac.get("falas", ["..."]))
		"quadro":
			_quadro(String(ac.tema))
		"aulas":
			await _aulas(String(ac.tema))
		"prova":
			await _prova(String(ac.tema))
		"duelo_aluno":
			await _duelo_aluno(String(ac.tema), String(ac.aluno))
		"ranking":
			_ranking(String(ac.tema))
		"livros":
			m._dialogo(Interiores.escola(String(ac.tema)).get("livros", ["Os livros estão em branco."]))
		"loja":
			abrir_loja(String(ac.loja))
		"loja_moveis":
			m.casa_ui.abrir_loja("Catálogo Arcano" if Casa.eh_casa(m.mapa.id) else "Loja de Móveis")
		"movel":
			await m.casa_ui.acao_movel(ac, c)
		"horta":
			m.casa_ui.horta(c)
		"alquimia":
			_alquimia()
		"liga":
			await _liga(String(ac.tema))
		"liga_trofeus":
			_liga_trofeus(String(ac.tema))
		"mapa_fendas":
			await _mapa_fendas(false)
		"portal":
			await _mapa_fendas(true)
		"mural":
			_mural()
		"aprendizes":
			m.abrir_aprendizes()
		"ferreiro":
			await _ferreiro()
		"ver_cartas":
			m.abrir_deck()
		"guilda":
			await m.guilda_ui.visitar(String(ac.aba))
		"creche":
			await m._dialogo(["{sorrindo}Cuidadora: \"Aqui os Místicos brincam, comem e dormem quentinhos.\"",
				"{sorrindo}Cuidadora: \"Deixe um macho e uma fêmea da mesma família e saia para andar. Quando você voltar a olhar, terá um ovo!\"",
				"{sorrindo}Cuidadora: \"O filhote puxa aos pais: dois dos três IVs vêm deles. Escolha bem o casal, mago.\""] if not Creche.estado(m.jogador).aberta else [
				"{sorrindo}Cuidadora: \"Voltou! Venha ver como eles estão.\""])
			Creche.estado(m.jogador)["aberta"] = true
			m.bloqueado = false
			m.abrir_creche()
		"museu":
			_museu(String(ac.get("parte", "lendarias")))
		"academia":
			await _academia()
		"enigma":
			await _enigma()
		"estante_dia":
			m.abrir_balcao("Estante do dia", [["", Mercado.estante()]], "Três golpes que nenhuma escola vende. A estante troca em %s." % Eventos.duracao(Rotina.falta_para_amanha(Rotina.agora())))
		"livros_reinos":
			await _livros_reinos()
		"globo":
			_leitura("Globo dos elementos", ["Quem causa o dobro de dano em quem:"] + Academia.roda_dos_elementos())
		"rotina":
			m.abrir_rotina()
		"observatorio":
			_observatorio()
		"rumores":
			_rumores()
		"missoes":
			_missoes()
		"duelo_rapido":
			await _duelo_rapido()
		"covil":
			await _covil(ac)
		"covil_chefe":
			await _covil_chefe()
		"torre":
			m._porta_torre()
		_:
			m._dialogo(["(Nada para fazer aqui agora.)"])


# ---------------------------------------------------------------- menu genérico

## Lista de opções num painel; devolve o índice escolhido ou -1 (Fechar).
## opcoes: [{texto, sub?, desabilitado?}]
func menu(titulo: String, texto: String, opcoes: Array, retrato := "") -> int:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(260, 70)
	p.size = Vector2(760, 0)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 22))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	v.add_child(topo)
	if retrato != "":
		var tr := TextureRect.new()
		var rosto := Retratos.para_fala(m.mapa, retrato, "neutro")
		tr.texture = rosto.tex
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if rosto.pixel else CanvasItem.TEXTURE_FILTER_LINEAR
		tr.custom_minimum_size = Vector2(84, 84)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		topo.add_child(tr)
	var vt := VBoxContainer.new()
	topo.add_child(vt)
	vt.add_child(Tema.label(titulo, 28, Tema.OURO, true))
	if texto != "":
		var l := Tema.label(texto, 16, Tema.TEXTO_SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(600 if retrato != "" else 700, 0)
		vt.add_child(l)
	for i in opcoes.size():
		var o: Dictionary = opcoes[i]
		var txt := String(o.texto) + (("\n" + String(o.sub)) if o.has("sub") else "")
		var b := Tema.botao(txt, func(): _escolheu.emit(i))
		b.custom_minimum_size = Vector2(700, 54 if o.has("sub") else 44)
		b.disabled = bool(o.get("desabilitado", false))
		v.add_child(b)
	var fechar := Tema.botao("Fechar [Esc]", func(): _escolheu.emit(-1))
	v.add_child(fechar)
	m.bloqueado = true
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	m.camada_modal.add_child(raiz)
	raiz.set_meta("menu_interior", true)
	var esc := func(ev: InputEvent):
		if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
			_escolheu.emit(-1)
	raiz.gui_input.connect(esc)
	var subir := func():  # menu comprido sobe para o Fechar não sair da tela
		p.position.y = clampf(712.0 - p.size.y, 6.0, 70.0)
	p.resized.connect(subir)
	subir.call_deferred()
	var i: int = await _escolheu
	raiz.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	return i


## Fecha um menu aberto (testes e tecla Esc pelo mundo).
func fechar_menu() -> void:
	_escolheu.emit(-1)


# ---------------------------------------------------------------- duelo com NPC

## Duelo estratégico contra um time de NPC. cfg: {nome, especies, n, nivel_rel, clima?, deck?, curar?, time?}.
## "personagem": quem aparece na apresentação (padrão: nome); "legenda", "titulo" e "grupo" são os textos dela.
## Devolve true na vitória. Quem lutou volta inteiro.
func duelo(cfg: Dictionary, lutou := [false]) -> bool:
	var time_vivo: Array[Mistico] = []
	for x in (cfg.get("time", m.jogador.time()) as Array):
		if not (x as Mistico).caido():
			time_vivo.append(x)
	if time_vivo.is_empty():
		await m._dialogo(["Seus Místicos estão exaustos. Descanse antes de duelar."])
		return false
	venceu_na_mao = false
	var nivel: int = cfg.nivel if cfg.has("nivel") else Escola.nivel_npc(m.jogador, int(cfg.get("nivel_rel", 0)), int(cfg.get("piso", 5)))
	var runa := String(cfg.get("runa", "livre"))  # duelo com runa: teto de PM (Runas)
	var barra := Runas.problemas(time_vivo, runa, bool(cfg.get("circuito", false)))
	if not barra.is_empty():
		await m._dialogo(["Este time não entra na %s. %s" % [Runas.info(runa).nome, " ".join(barra)]])
		return false
	var rival := String(cfg.get("rival", ""))  # mago com time, estilo e deck próprios (Rivais)
	var n := int(cfg.get("n", time_vivo.size()))
	var choque := bool(cfg.get("choque", false)) and not Rivais.info(rival).is_empty()
	if choque:  # três contra três (ou quantas você tiver), escolhidas na tela
		n = mini(int(DueloChoque.dados().regras.criaturas), time_vivo.size())
	var alvo := Runas.pm_alvo(time_vivo, runa, int(cfg.get("nivel_rel", 0))) if Runas.teto(runa) > 0 else 0
	if choque and alvo == 0:  # você leva as 3 mais fortes: o rival acompanha o PM delas, não a média do time
		alvo = ChoqueUI.pm_do_rival(time_vivo, nivel - Escola.nivel_npc(m.jogador, 0))
	var inimigos: Array[Mistico] = []
	if not Rivais.info(rival).is_empty():
		inimigos = Rivais.montar(m.jogador, rival, n, nivel, alvo, cfg.get("linhas", []))
	elif alvo > 0:
		inimigos = Runas.montar_time(cfg.get("especies", []), alvo, n, m.rng)
	else:
		inimigos = Escola.montar_time(cfg.get("especies", []), nivel, n, m.rng)
	if inimigos.is_empty():
		return false
	Runas.aplicar_rival(inimigos, runa)
	if choque:
		return await _choque(cfg, time_vivo, inimigos, runa, lutou)
	var modo: Dictionary = Modos.modo("mago").duplicate(true)
	if String(cfg.get("clima", "")) != "":
		modo["clima"] = String(cfg.clima)
	modo.merge(cfg.get("modo_extra", {}), true)  # a regra do andar no Desafio do Mês
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	Runas.aplicar(time_vivo, runa)
	var cena := TelaEstrategica.new()
	cena.licao = bool(cfg.get("licao", false))
	cena.automatico = Config.batalha_automatica() and not cena.licao
	cena.jogador = m.jogador
	cena.time_jogador = time_vivo
	cena.time_inimigo = inimigos
	cena.modo = modo
	cena.nome_adversario = String(cfg.get("nome", "Adversário"))
	cena.musica = String(cfg.get("musica", "batalha_mago"))
	cena.deck_inimigo = cfg.get("deck", Modos.adversario("treinadora_vela").get("deck", []))
	if not Rivais.info(rival).is_empty():
		cena.deck_inimigo = cfg.get("deck_rival", Rivais.deck(rival))
	cena.regra_liga = Runas.teto(runa) > 0
	cena.nivel_rival = String(cfg.get("nivel_rival", Rivais.nivel(rival) if rival != "" else "mago"))
	cena.ajuste_rival = {"forca": cfg.forca, "esperteza": cfg.esperteza} if cfg.has("forca") else {}  # divisão do Circuito
	cena.rival = rival_do_duelo(m.mapa, cfg, runa)
	var placar := Rivais.texto_placar(m.jogador, rival) if rival != "" else ""
	if placar != "":
		cena.rival["legenda"] = "  ·  ".join([String(cena.rival.get("legenda", "")), placar].filter(func(x): return x != ""))
	cena.pode_revanche = bool(cfg.get("revanche", true))
	cena.premio = {"aco": int(cfg.get("aco", 0)), "xp": int(cfg.get("xp_misticos", 40))}
	if String(cfg.get("fundo", "")) != "":
		cena.fundo_caminho = String(cfg.fundo)
	m.camada_modal.add_child(cena)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaEstrategica = await cena.terminou
	lutou[0] = true  # quem chamou sabe que o duelo aconteceu mesmo
	var pedido: String = cena.pedido
	venceu_na_mao = b.estado == Batalha.Estado.VITORIA and not cena.usou_auto
	cena.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ultimo = {"rodadas": b.rodada, "caidos": b.time.filter(func(x): return x.caido()).size()}
	for x in b.time:
		x.buffs.clear()
	Runas.soltar(time_vivo)
	m._curar_quem_lutou(b.time, true)  # duelo é treino: ninguém sai caído
	var venceu := b.estado == Batalha.Estado.VITORIA
	if rival != "":
		Rivais.registrar(m.jogador, rival, venceu)
	if venceu_na_mao and int(cfg.get("aco", 0)) > 0:
		m.jogador.inventario.aco_negro += roundi(int(cfg.aco) * BONUS_MAO)
		m._toast("Venceu na mão: +%s de Aço Negro" % Rotina.milhar(roundi(int(cfg.aco) * BONUS_MAO)), Tema.OURO)
	var dificil: bool = Runas.teto(runa) > 0 or bool(cfg.get("circuito", false)) or String(cfg.get("grupo", "")) in ["liga", "campeao"]
	for t in Sequencia.fim_de_batalha(m.jogador, b, "duelo", venceu, dificil):
		m._toast(t, Tema.OURO if venceu else Tema.TEXTO_SUAVE)
	if venceu:
		var xp := roundi(int(cfg.get("xp_misticos", 40)) * Sequencia.mult_anterior(m.jogador))
		var t_desc := Descanso.usar(m.jogador)
		if t_desc != "":
			m._toast(t_desc, Tema.BOM)
		for x in time_vivo:
			Colecao.dar_xp_mistico(m.jogador, x, xp)
		if bool(cfg.get("conta_runa", true)):
			Runas.vencer(m.jogador, runa)
	m.bloqueado = false
	m._atualizar_hud()
	m._autosalvar()
	if pedido == "revanche":
		return await duelo(cfg)
	pediu_time = pedido == "time"
	return venceu


## O mesmo duelo no Choque de Magos (tela e prêmio em choque_ui.gd).
func _choque(cfg: Dictionary, time_vivo: Array, inimigos: Array, runa: String, lutou: Array) -> bool:
	Runas.aplicar(time_vivo, runa)
	var r: Dictionary = await m.choque_ui.duelo(cfg, time_vivo, inimigos, runa, lutou)
	venceu_na_mao = bool(r.venceu)  # no Choque ninguém joga por você
	pediu_time = false
	m._atualizar_hud()
	if String(r.pedido) == "revanche":
		return await duelo(cfg, lutou)
	return bool(r.venceu)


## Os dois jeitos de duelar, para os menus: a posição 0 é o Choque.
static func jeitos(quem: String) -> Array:
	return [{"texto": "Choque de Magos com %s" % quem, "sub": "você escolhe em segredo e lê o rival, 3 contra 3"},
		{"texto": "Duelo clássico com %s" % quem, "sub": "times lutando juntos, com cartas e Auto"}]


## Abre a tela do time se foi isso que o jogador pediu no fim do duelo (depois das falas do rival).
func _abrir_time_pedido() -> void:
	if pediu_time:
		pediu_time = false
		m.abrir_time.call_deferred()


## Dados da apresentação do duelo (TelaEstrategica.rival).
static func rival_do_duelo(mapa: Mapa, cfg: Dictionary, runa := "livre") -> Dictionary:
	var quem := String(cfg.get("personagem", cfg.get("nome", "Adversário")))
	var id := Retratos.id_de(quem)
	var partes: Array = []
	if String(cfg.get("legenda", "")) != "":
		partes.append(String(cfg.legenda))
	if Runas.teto(runa) > 0:
		partes.append(String(Runas.info(runa).nome))
	var r := {"id": id, "nome": quem, "legenda": "  ·  ".join(partes), "grupo": String(cfg.get("grupo", "geral")),
		"sprite": String(cfg.get("sprite", ""))}
	if r.sprite == "":
		r.sprite = Retratos.boneco(mapa, quem)
	if r.sprite == "":
		r.sprite = String(ApresentacaoDuelo.ficha(id).get("sprite", ""))
	if cfg.has("titulo"):
		r["titulo"] = String(cfg.titulo)
	return r


# ---------------------------------------------------------------- escola

func _quadro(tema: String) -> void:
	var e := Interiores.escola(tema)
	var j: Jogador = m.jogador
	var linhas: Array = ["%s — %s" % [e.get("nome", ""), e.get("reino", "")], ""]
	linhas.append("Aulas: %d de %d feitas (sala de aula, com %s)." % [Escola.aulas_feitas(j, tema), Escola.aulas(tema).size(), e.get("professor", "")])
	if Escola.tem_insignia(j, tema):
		linhas.append("Prova do reino: VENCIDA. Você tem a Insígnia do Reino.")
	elif Escola.pode_prova(j, tema):
		linhas.append("Prova do reino: liberada! Vá ao gabinete.")
	else:
		linhas.append("Prova do reino: abre depois das 3 aulas.")
	linhas.append("Duelos no pátio: %d vitórias." % Escola.vitorias_alunos(j, tema))
	linhas.append("")
	linhas.append_array(_desafios_de_hoje())
	_leitura(String(linhas.pop_front()), linhas)


func _aulas(tema: String) -> void:
	var e := Interiores.escola(tema)
	var j: Jogador = m.jogador
	var ops: Array = []
	var lista := Escola.aulas(tema)
	for i in lista.size():
		var a: Dictionary = lista[i]
		var feita := Escola.aula_feita(j, tema, i)
		var trancada := i > 0 and not Escola.aula_feita(j, tema, i - 1)
		ops.append({"texto": "Aula %d: %s%s" % [i + 1, a.titulo, "  ✓" if feita else ""],
			"sub": "termine a aula anterior" if trancada else ("repetir (vale menos XP)" if feita else "explicação curta e um desafio"),
			"desabilitado": trancada})
	var i := await menu("Aulas de %s" % e.get("professor", ""), "Cada aula ensina uma mecânica com um desafio. Ao passar: XP de mago e uma carta do elemento.", ops, String(e.get("professor", "")))
	if i < 0:
		return
	var a: Dictionary = lista[i]
	var falas: Array = []
	for f in a.falas:
		falas.append("{explicando}%s: \"%s\"" % [e.professor, f])
	falas.append("{determinado}%s: \"Agora mostre que entendeu: vença o desafio!\"" % e.professor)
	await m._dialogo(falas)
	var venceu := await duelo({"nivel_rival": "aluno", "nome": "Desafio: %s" % a.titulo, "personagem": String(e.professor), "legenda": "Aula %d: %s" % [i + 1, a.titulo], "especies": a.especies, "n": int(a.n), "nivel_rel": int(a.nivel_rel), "clima": String(a.get("clima", ""))})
	if venceu:
		var txt := Escola.recompensar_aula(j, tema, i, m.rng)
		await m._dialogo(["{feliz}%s: \"Muito bem! Aula concluída.\"" % e.professor, "\n".join(txt)])
	else:
		await m._dialogo(["{serio}%s: \"Quase. Descanse e tente de novo: a aula não sai daqui.\"" % e.professor])
		_abrir_time_pedido()


func _prova(tema: String) -> void:
	var e := Interiores.escola(tema)
	var j: Jogador = m.jogador
	if not Escola.pode_prova(j, tema):
		await m._dialogo(["{serio}%s: \"A prova do reino é para quem terminou as 3 aulas. Você fez %d.\"" % [e.professor, Escola.aulas_feitas(j, tema)]])
		return
	var ja := Escola.tem_insignia(j, tema)
	var rival := "prof_" + tema
	var premio := PremioDuelo.prova(j, tema)
	var nv := Escola.nivel_npc(j, int(e.prova.nivel_rel))
	var i := await menu("Prova do reino", ("Revanche com %s: +%s de Aço Negro%s." % [e.professor, Rotina.milhar(premio), "" if premio > 100 else " (o prêmio grande volta amanhã)"] if ja else "Duelo de chefe com %s. Vencendo: Insígnia do Reino, a carta suprema do elemento e %s de Aço Negro." % [e.professor, Rotina.milhar(premio)]) + "\n" + Rivais.apresentar(j, rival, int(e.prova.n), nv),
		jeitos(String(e.professor)), String(e.professor))
	if i < 0:
		return
	await m._dialogo(["{determinado}%s: \"Mostre tudo o que aprendeu.\"" % e.professor])
	var pv: Dictionary = e.prova
	var venceu := await duelo({"nome": String(e.professor), "especies": pv.especies, "n": int(pv.n), "nivel_rel": int(pv.nivel_rel), "rival": rival, "choque": i == 0, "aco": premio, "clima": String(pv.get("clima", "")), "xp_misticos": 80, "musica": "batalha_ginasio", "legenda": "Prova do reino"})
	if venceu:
		var txt := Escola.recompensar_prova(j, tema, m.rng)
		await m._dialogo(["{feliz}%s: \"Você é digno do Reino %s.\"" % [e.professor, Dados.nome_elemento(tema)], "\n".join(txt)])
	else:
		await m._dialogo(["{serio}%s: \"Ainda não. Volte mais forte.\"" % e.professor])
		_abrir_time_pedido()


func _duelo_aluno(tema: String, aluno: String, legenda := "Pátio da escola", lutou := [false]) -> void:
	var e := Interiores.escola(tema)
	var al: Dictionary = e.get("alunos", {}).get(aluno, {})
	if al.is_empty():
		return
	var rival := "aluno_%s_%s" % [tema, aluno]
	var premio := PremioDuelo.aluno(m.jogador, rival)
	var hoje := "1ª vitória de hoje contra %s: +%s de Aço Negro (faltam %d prêmios cheios hoje)." % [al.nome, Rotina.milhar(premio), PremioDuelo.alunos_restantes(m.jogador)]
	if not PremioDuelo.aluno_cheio(m.jogador, rival):
		hoje = "Vitória: +%d de Aço Negro. O prêmio cheio volta amanhã." % premio
	var nv := Escola.nivel_npc(m.jogador, int(al.nivel_rel))
	var i := await menu(String(al.nome), hoje + "\n" + Rivais.apresentar(m.jogador, rival, int(al.n), nv), jeitos(String(al.nome)), String(al.nome))
	if i < 0:
		return
	var runa: String = await m.escolher_runa(String(al.nome), m.jogador.time(), premio)
	if runa == "":
		return
	var venceu := await duelo({"nome": String(al.nome), "especies": al.especies, "n": int(al.n), "nivel_rel": int(al.nivel_rel), "runa": runa, "legenda": legenda, "rival": rival, "aco": premio, "choque": i == 0}, lutou)
	if venceu:
		Escola.registrar_duelo_aluno(m.jogador, tema)
		var aco := PremioDuelo.pagar_aluno(m.jogador, rival)
		m._toast("Vitória contra %s! +%s de Aço Negro" % [al.nome, Rotina.milhar(aco)], Tema.BOM)
		var med := Eventos.vitoria_aluno(m.jogador, tema, aluno, float(Runas.info(runa).mult_aco))
		if med > 0:
			m._recompensa("medalha_torneio", "+%d Medalhas do Torneio" % med, "Você tem %d. Troque com o Pregoeiro ou na tecla [Q]." % Eventos.medalhas(m.jogador), Color("#ffcf4a"))
	else:
		m._toast("%s venceu desta vez. %s" % [al.nome, Rivais.texto_placar(m.jogador, rival)], Tema.TEXTO_SUAVE)
		_abrir_time_pedido()


func _ranking(tema: String) -> void:
	var linhas: Array = []
	var k := 1
	for r in Escola.ranking(m.jogador, tema):
		linhas.append("%d. %s — %d vitórias%s" % [k, r.nome, r.pontos, "   ← você" if r.get("voce", false) else ""])
		k += 1
	m._dialogo(["Ranking do pátio\n" + "\n".join(linhas)])


# ---------------------------------------------------------------- lojas e alquimia

## Loja de data/interiores.json -> lojas[id]: {nome, itens: {id: preço em Aço | {essencia: n}}}.
func abrir_loja(id: String) -> void:
	var lj := Interiores.loja(id)
	if lj.is_empty():
		m._dialogo(["(A loja está fechada.)"])
		return
	if (lj.get("itens", {}) as Dictionary).is_empty():
		m._dialogo(lj.get("vazia", ["(A loja está sem mercadoria hoje.)"]))
		return
	var antes: Dictionary = m.mapa.loja
	m.mapa.loja = lj.itens  # a loja do mundo lê os preços ao montar a lista
	m.abrir_loja(String(lj.get("nome", "Loja")), [["Relíquia do dia", [Mercado.reliquia_do_dia()]]] if id == "loja_joalheria" else [])
	m.mapa.loja = antes


func _alquimia() -> void:
	var j: Jogador = m.jogador
	while true:
		var ops: Array = []
		var rs := Interiores.receitas()
		for r in rs:
			var partes: Array = []
			for it in r.ingredientes:
				partes.append("%d %s (tem %d)" % [int(r.ingredientes[it]), m._nome_item(String(it)), j.inventario.quantidade(String(it))])
			ops.append({"texto": "%s%s" % [m._nome_item(String(r.resultado)), (" ×%d" % int(r.qtd)) if int(r.get("qtd", 1)) > 1 else ""],
				"sub": " + ".join(partes) if Escola.receita_aberta(j, r) else "Desbloqueie no Mural da Oficina [O]", "desabilitado": not Escola.pode_fazer(j, r)})
		if Pocoes.liberado(j):
			ops.append({"texto": "Poções especiais  ▸", "sub": "Cintilante, Talento, Faro, Fartura, Desafio e Time"})
		var i := await menu("Alquimia", "Junte ingredientes dos arbustos e faça poções, reviver e frutas de captura.", ops)
		if i < 0:
			return
		if i == rs.size():
			m.abrir_pocoes.call_deferred()
			return
		if Escola.fazer(j, rs[i]):
			m._toast("Você fez: %s" % m._nome_item(String(rs[i].resultado)), Tema.BOM)
			m._autosalvar()


# ---------------------------------------------------------------- portas com condição

static func porta_liberada(j: Jogador, porta: Dictionary) -> bool:
	if j.nivel < int(porta.get("nivel_min", 0)):
		return false
	var req := String(porta.get("requer", ""))
	if req.begins_with("covil_"):
		return covil_sala_limpa(j, req.trim_prefix("covil_"))
	return true


static func falas_porta_trancada(j: Jogador, porta: Dictionary) -> Array:
	if j.nivel < int(porta.get("nivel_min", 0)):
		return ["%s: a entrada só se abre para magos de nível %d." % [String(porta.get("nome", "A porta")), int(porta.nivel_min)],
			"(Você está no nível %d.)" % j.nivel]
	return ["Soldados do Eclipse guardam a passagem. Vença todos desta sala para avançar."]


# ---------------------------------------------------------------- I3 Liga do Reino

## Semana do ano (para a revanche semanal).
static func semana() -> int:
	return int(Time.get_unix_time_from_system() / 604800.0)


func _liga(tema: String) -> void:
	var j: Jogador = m.jogador
	var lg := Interiores.liga(tema)
	var st: Dictionary = j.liga.get(tema, {})
	if not Escola.tem_insignia(j, tema):
		m._dialogo(["{serio}Mestre da Liga: \"A %s é para quem tem a Insígnia do Reino. Passe na prova da escola primeiro.\"" % lg.nome])
		return
	var revanche := bool(st.get("vencida", false))
	if revanche and int(st.get("semana", -1)) == semana():
		m._dialogo(["{sorrindo}Mestre da Liga: \"Você já venceu a Liga nesta semana. Na próxima, os magos voltam mais fortes.\""])
		return
	var premio := int(Interiores.dados().liga_recompensa["revanche_aco" if revanche else "aco_negro"])
	var bau := String(Interiores.dados().liga_recompensa["revanche_bau" if revanche else "bau"])
	var txt := "5 duelos seguidos: quem perde um recomeça do primeiro. Regra da casa: o clima do reino em todos os duelos. O último é contra %s.\nPrêmio: %s de Aço Negro e 1 %s. Melhor campanha: %d de 5." % [lg.magos[4], Rotina.milhar(premio), Dados.itens[bau].nome, int(st.get("melhor", 0))]
	if revanche:
		txt = "Revanche semanal: os magos voltam %d níveis mais fortes. " % int(Interiores.dados().liga_recompensa.revanche_niveis) + txt
	var i := await menu(String(lg.nome), txt, [{"texto": "Liga em Choque de Magos", "sub": "você escolhe em segredo e lê o rival, 3 contra 3, sem clima"},
		{"texto": "Liga em duelo clássico", "sub": "times lutando juntos, com cartas e Auto"}], "")
	if i < 0:
		return
	var runa: String = await m.escolher_runa("os 5 magos da %s" % lg.nome, j.time(), premio)
	if runa == "":
		return
	var extra := int(Interiores.dados().liga_recompensa.revanche_niveis) if revanche else 0
	var vencidos := 0
	for k in 5:
		var nome := String(lg.magos[k])
		await m._dialogo(["{determinado}%s: \"Duelo %d de 5. Prepare-se!\"" % [nome, k + 1]])
		var ok := await duelo({"nome": nome, "especies": lg.finais if k == 4 else lg.especies, "n": int(lg.n),
			"nivel_rel": int(lg.niveis[k]) + extra, "clima": String(lg.clima), "rival": "liga_%s_%d" % [tema, k], "choque": i == 0, "revanche": false, "deck": lg.deck, "xp_misticos": 30, "runa": runa, "conta_runa": k == 4,
			"musica": "batalha_ginasio", "legenda": "%s  ·  duelo %d de 5" % [lg.nome, k + 1], "grupo": "campeao" if k == 4 else "liga",
			"sprite": String((lg.get("bonecos", []) as Array)[k]) if (lg.get("bonecos", []) as Array).size() > k else "",
			"titulo": "%s da Liga" % ("Campeã" if nome.begins_with("Campeã ") else "Campeão") if k == 4 else "%dº duelo da Liga" % (k + 1)})
		if not ok:
			break
		vencidos += 1
	st["melhor"] = maxi(int(st.get("melhor", 0)), vencidos)
	var rec: Dictionary = Interiores.dados().liga_recompensa
	if vencidos == 5:
		var aco := premio
		var ess := int(rec.revanche_essencia if revanche else rec.essencia)
		j.inventario.aco_negro += aco
		j.diario.aco_total += aco
		j.inventario.essencia_arcana += ess
		Rotina.dar(j, bau, 1)
		var linhas: Array = ["+%s de Aço Negro, +1 %s, +%s" % [Rotina.milhar(aco), Dados.itens[bau].nome, Rotina.conta(ess, "Gema Arcana")]]
		if not revanche:
			Colecao.dar_xp_mago(j, int(rec.xp_mago))
			linhas.append("+%d XP de mago · título: Campeão(ã) da %s" % [int(rec.xp_mago), lg.nome])
		st["vencida"] = true
		st["vezes"] = int(st.get("vezes", 0)) + 1
		st["semana"] = semana()
		j.liga[tema] = st
		await m._dialogo(["{feliz}Mestre da Liga: \"Temos um novo nome no trono da %s!\"" % lg.nome, "\n".join(linhas)])
	else:
		j.liga[tema] = st
		await m._dialogo(["{serio}Mestre da Liga: \"Você venceu %d de 5. Seu time foi curado: tente de novo quando quiser.\"" % vencidos])
		_abrir_time_pedido()
	m._autosalvar()


func _liga_trofeus(tema: String) -> void:
	var lg := Interiores.liga(tema)
	var st: Dictionary = m.jogador.liga.get(tema, {})
	var linhas: Array = ["Campeões da %s" % lg.nome, "%s — campeão(ã) atual da casa" % lg.magos[4]]
	if st.get("vencida", false):
		linhas.append("%s — %d vitória(s) na Liga ★" % [m.jogador.nome, int(st.get("vezes", 1))])
	else:
		linhas.append("Seu nome ainda não está aqui. Melhor campanha: %d de 5." % int(st.get("melhor", 0)))
	m._dialogo(["\n".join(linhas)])


# ---------------------------------------------------------------- I4 Santuário das Fendas

## Fendas abertas nos 7 reinos: [{f, mapa, reino}]
func fendas_abertas() -> Array:
	var r: Array = []
	for tema in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		for f in Raids.fendas_de(m.jogador, "reino_" + tema).filter(func(x): return Raids.aberta(x)):
			r.append({"f": f, "mapa": "reino_" + tema, "reino": String(Dados.reinos.reinos[tema].nome)})
	return r


func _mapa_fendas(portal: bool) -> void:
	var j: Jogador = m.jogador
	var abertas := fendas_abertas()
	var t := Raids.agora()
	var ops: Array = []
	for a in abertas:
		var f: Dictionary = a.f
		var resta := maxi(0, int(f.expira) - t)
		ops.append({"texto": "%s  %s — %s" % ["★".repeat(int(f.estrelas)), Dados.especies.get(String(f.chefe), {}).get("nome", "?"), a.reino],
			"sub": "fecha em %d min · %s" % [resta / 60, "entrar pelo portal" if portal else "ir até a fenda"]})
	var txt := ("O portal leva direto a uma raid aberta e gasta um Pergaminho de Fenda (você tem %d)." % Raids.pergaminhos(j)) if portal else "O mapa rúnico mostra as fendas abertas nos 7 reinos."
	if abertas.is_empty():
		txt += "\nNenhuma fenda aberta agora. Elas surgem nas torres dos reinos a partir do nível %d." % int(Raids.dados().get("nivel_min", 30))
	var i := await menu("Portal das Fendas" if portal else "Mapa rúnico", txt, ops)
	if i < 0:
		return
	var esc: Dictionary = abertas[i]
	if portal:
		if Raids.pergaminhos(j) <= 0:
			m._dialogo(["O portal não reage: você não tem Pergaminho de Fenda. (Todo dia você ganha 1 grátis.)"])
			return
		m.abrir_fenda(esc.f, String(esc.mapa))
	else:
		# vai até a fenda: viagem rápida para o lado dela
		m.bloqueado = false
		m._entrar_mapa(String(esc.mapa), Vector2i(int(esc.f.x), int(esc.f.y) + 1))
		m._toast("Você chegou perto da fenda.", Tema.BOM)


func _mural() -> void:
	var j: Jogador = m.jogador
	var linhas: Array = ["Uma silhueta acende para cada lendária ou mítica que você venceu ou capturou."]
	var acesas := 0
	var total := 0
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if not String(e.get("raridade", "")) in Dados.LENDARIAS:
			continue
		total += 1
		var acesa: bool = j.diario.especies_capturadas.has(id) or id in (j.raid.get("lendarias_vencidas", []) as Array)
		if acesa:
			acesas += 1
			linhas.append("✦ %s" % e.nome)
	linhas.insert(1, "Acesas: %d de %d" % [acesas, total])
	if acesas == 0:
		linhas.append("(Todas as silhuetas ainda estão apagadas.)")
	_leitura("Mural das lendárias", linhas)


# ---------------------------------------------------------------- I5 ferreiro

func _ferreiro() -> void:
	var j: Jogador = m.jogador
	var cfg: Dictionary = Interiores.dados().ferreiro
	var frag := int(cfg.fragmentos_por_troca)
	var aco := int(cfg.aco_por_troca)
	var i := await menu("Ferraria", "Troca de minério por Aço Negro. As picaretas melhores são encomendadas no Mural da Oficina.",
		[{"texto": "Trocar %d lascas de minério por %d Aço Negro" % [frag, aco], "sub": "você tem %d fragmentos" % j.inventario.quantidade("fragmento_minerio"),
		"desabilitado": j.inventario.quantidade("fragmento_minerio") < frag},
		{"texto": "Ver as picaretas no Mural da Oficina"}], "")
	if i == 1:
		m.abrir_oficina(Oficina.picareta(j))
	if i == 0 and j.inventario.remover("fragmento_minerio", frag):
		j.inventario.aco_negro += aco
		m._toast("+%d Aço Negro" % aco, Tema.BOM)
		m._autosalvar()


# ---------------------------------------------------------------- I6 especiais

func _museu(parte: String) -> void:
	var j: Jogador = m.jogador
	var linhas: Array = []
	match parte:
		"lendarias":
			linhas.append("Pedestais das lendárias")
			var vazios := 0
			for id in Dados.especies:
				if String(Dados.especies[id].get("raridade", "")) in Dados.LENDARIAS:
					if j.diario.especies_capturadas.has(id):
						linhas.append("✦ %s" % Dados.especies[id].nome)
					else:
						vazios += 1
			linhas.append("%d %s à espera de uma lendária sua." % [vazios, "pedestal vazio" if vazios == 1 else "pedestais vazios"] if vazios > 0 else "Todos os pedestais ocupados. O curador chora de alegria.")
		"cintilantes":
			linhas.append("Vitrine dos Cintilantes")
			var cc: Dictionary = j.diario.get("cintilantes_capturados", {})
			for id in cc:
				linhas.append("✨ %s ×%d" % [Dados.especies.get(id, {}).get("nome", id), int(cc[id])])
			if cc.is_empty():
				linhas.append("(Vazia. Capture um Cintilante para ele brilhar aqui.)")
		"trofeus":
			linhas.append("Troféus da Liga do Reino")
			for tema in j.liga:
				if j.liga[tema].get("vencida", false):
					linhas.append("🏆 %s (%d×)" % [Interiores.liga(tema).get("nome", tema), int(j.liga[tema].get("vezes", 1))])
			if linhas.size() == 1:
				linhas.append("(Nenhum troféu ainda. Vença a Liga de um reino.)")
		_:
			linhas.append("Marcos do Bestiário")
			var vistas: int = j.diario.especies_vistas.size()
			var capt: int = j.diario.especies_capturadas.size()
			linhas.append("Espécies vistas: %d · capturadas: %d de %d" % [vistas, capt, Dados.total_bestiario(j.diario.especies_capturadas)])
			for marco in [10, 25, 50, 100]:
				linhas.append(("✔ %d espécies capturadas" if capt >= marco else "· %d espécies capturadas") % marco)
	_leitura(String(linhas.pop_front()), linhas)


func _observatorio() -> void:
	var j: Jogador = m.jogador
	var linhas: Array = ["Previsão do Observatório"]
	var abertas := fendas_abertas()
	linhas.append("Fendas abertas agora: %d" % abertas.size())
	var proximas: Array = []
	for tema in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var hora := int(j.raid.get("proxima", {}).get("reino_" + tema, 0))
		if hora > 0:
			proximas.append([hora, String(Dados.reinos.reinos[tema].nome)])
	proximas.sort_custom(func(a, b): return a[0] < b[0])
	if j.nivel < int(Raids.dados().get("nivel_min", 30)):
		linhas.append("As estrelas dizem que as fendas só vão se abrir para você a partir do nível %d." % int(Raids.dados().get("nivel_min", 30)))
	elif not proximas.is_empty():
		linhas.append("A próxima fenda deve surgir em %s." % proximas[0][1])
	linhas.append("Clima: cada reino tem o seu (calor, chuva, floresta viva, nevasca, névoa tóxica, ventania e tempestade de areia) nas provas e na Liga.")
	linhas.append(_noite_cintilante())
	_leitura(String(linhas.pop_front()), linhas)


## Quando caem as próximas Noites Cintilantes (evento do fim de semana da Semana dos Reinos).
func _noite_cintilante() -> String:
	if Eventos.ativo() == "cintilantes":
		return "Noites Cintilantes: é agora! Cintilantes aparecem 3 vezes mais, até o fim do domingo."
	var t := Eventos.agora()
	for daqui in (Eventos.cfg().rodizio as Array).size() + 1:
		if Eventos.evento_da_semana(t, daqui) == "cintilantes":
			var falta := Eventos.inicio_evento(t) + daqui * 7 * 86400 - t
			if falta > 0:
				return "Próximas Noites Cintilantes: começam em %s, numa sexta às %dh." % [Eventos.duracao(falta), int(Eventos.cfg().inicio_h)]
	return "O céu está quieto esta semana."


func _rumores() -> void:
	var raras: Array = []
	for tema in ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]:
		var mp := Mapa.carregar("reino_" + tema)
		if mp == null:
			continue
		for id in mp.especies_selvagens:
			if Dados.especies.has(id) and String(Dados.especies[id].get("raridade", "")) in ["rara", "epica"]:
				raras.append([id, String(Dados.reinos.reinos[tema].nome)])
	if raras.is_empty():
		m._dialogo(["{sorrindo}Taberneira: \"Hoje ninguém contou nada de interessante.\""])
		return
	var r: Array = raras[m.rng.randi_range(0, raras.size() - 1)]
	m._dialogo(["{sorrindo}Taberneira: \"Um viajante jurou ter visto um %s na grama alta de %s.\"" % [Dados.especies[r[0]].nome, r[1]],
		"{sorrindo}Taberneira: \"Se for verdade, leve selos bons.\""])


func _missoes() -> void:
	var linhas: Array = ["Quadro de missões"]
	for id in Missoes.ativas(m.jogador):
		linhas.append("• %s" % String(Missoes.def(String(id)).get("titulo", Missoes.def(String(id)).get("nome", id))))
	if linhas.size() == 1:
		linhas.append("(Nenhuma missão ativa. Converse com o povo das cidades.)")
	linhas.append("")
	linhas.append_array(_desafios_de_hoje())
	_leitura(String(linhas.pop_front()), linhas)


## Os 3 desafios da Rotina, para os quadros da taverna e das escolas.
func _desafios_de_hoje() -> Array:
	var t := Rotina.agora()
	var j: Jogador = m.jogador
	var linhas: Array = ["Desafios de hoje (o prêmio sai na hora, veja em Rotina):"]
	for d in Rotina.desafios(j, t):
		var alvo := int(d.alvo)
		linhas.append("%s %s  (%d de %d)" % ["✔" if bool(d.get("feito", false)) else "·", Rotina.texto_desafio(d), mini(Rotina.progresso(j, d), alvo), alvo])
	return linhas


func _duelo_rapido() -> void:
	var i := await menu("Duelo rápido", "Um duelo amistoso na mesa de cartas, com Místicos do seu nível. Vale um pouco de Aço Negro.", [{"texto": "Duelar"}], "")
	if i < 0:
		return
	var todas: Array = Dados.especies.keys().filter(func(id): return String(Dados.especies[id].get("raridade", "")) in ["comum", "incomum"] and not Dados.especies[id].has("festa"))
	todas.sort()
	var runa: String = await m.escolher_runa("um jogador de cartas", m.jogador.time())
	if runa == "":
		return
	var ok := await duelo({"nivel_rival": "aluno", "legenda": "Duelo rápido", "aco": Runas.aco(runa, 25), "nome": "Jogador de cartas", "especies": todas, "n": 3, "nivel_rel": -1, "runa": runa})
	if ok:
		m.jogador.inventario.aco_negro += Runas.aco(runa, 25)
		m._toast("Vitória na mesa! +%d Aço Negro" % Runas.aco(runa, 25), Tema.BOM)


# ---------------------------------------------------------------- I8 covil do Eclipse

static func covil_vencidos(j: Jogador) -> Array:
	return j.mundo.get("covil_vencidos", [])


static func covil_sala_limpa(j: Jogador, sala: String) -> bool:
	for id in Interiores.dados().get("covil", {}).get("salas", {}).get(sala, []):
		if not id in covil_vencidos(j):
			return false
	return true


func _covil(ac: Dictionary) -> void:
	var j: Jogador = m.jogador
	var id := String(ac.id)
	if id in covil_vencidos(j):
		m._dialogo(["O soldado está caído, sem forças para lutar de novo."])
		return
	var cv: Dictionary = Interiores.dados().covil
	var k := (["e0", "e1", "s0", "s1", "s2"] as Array).find(id)
	var quem := "Elite do Eclipse" if id == "s2" else "Soldado do Eclipse"
	await m._dialogo(["{rindo}%s: \"Um aprendiz no covil? A Comandante vai adorar isso.\"" % quem])
	var ok := await duelo({"nivel_rival": "aluno", "legenda": "Covil do Eclipse", "aco": 30, "nome": quem, "especies": cv.soldados, "n": 3, "nivel_rel": int(cv.nivel_rel[maxi(0, k)]), "xp_misticos": 50})
	if ok:
		var l: Array = covil_vencidos(j).duplicate()
		l.append(id)
		j.mundo["covil_vencidos"] = l
		j.inventario.aco_negro += 30
		m._toast("Soldado vencido! +30 Aço Negro" + (" · a passagem se abriu" if covil_sala_limpa(j, str(int(ac.sala))) else ""), Tema.BOM)
		m._autosalvar()


func _covil_chefe() -> void:
	var j: Jogador = m.jogador
	var cv: Dictionary = Interiores.dados().covil
	var ja := bool(j.mundo.get("vesper_vencida", false))
	await m._dialogo(["{furioso}Comandante Vesper: \"%s\"" % ("De novo você? Desta vez não saio daqui de mãos vazias." if ja else "Então você é a cria favorita de Ozne. Vamos ver se merece."),])
	var ch: Dictionary = cv.chefe
	var ok := await duelo({"nivel_rival": "mestre", "nome": String(ch.nome), "especies": ch.especies, "n": int(ch.n), "nivel_rel": int(ch.nivel_rel), "xp_misticos": 120, "musica": "batalha_ginasio", "legenda": "Covil do Eclipse"})
	if not ok:
		m._dialogo(["{rindo}Comandante Vesper: \"Volte quando for um mago de verdade.\""])
		return
	if ja:
		j.inventario.aco_negro += 100
		m._dialogo(["{ferido}Comandante Vesper: \"Hunf… pegue isso e suma.\"", "+100 Aço Negro"])
	else:
		var rec: Dictionary = cv.recompensa
		j.mundo["vesper_vencida"] = true
		j.inventario.aco_negro += int(rec.aco_negro)
		j.inventario.essencia_arcana += int(rec.essencia)
		Colecao.dar_xp_mago(j, int(rec.xp_mago))
		m._dialogo(["{ferido}Comandante Vesper: \"Impossível… A Ordem não termina aqui. Ozne sabe de tudo, sabia?\"",
			"+%d Aço Negro, +%s, +%d XP de mago" % [int(rec.aco_negro), Rotina.conta(int(rec.essencia), "Gema Arcana"), int(rec.xp_mago)]])
	m._autosalvar()


# ---------------------------------------------------------------- Academia e Biblioteca Arcana

## Painel de leitura com rolagem: listas longas não cabem na caixa de fala.
func _leitura(titulo: String, linhas: Array) -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.set_meta("leitura", true)
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(240, 60)
	p.custom_minimum_size = Vector2(800, 0)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 24))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Tema.label(titulo, 26, Tema.OURO, true))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var corpo := VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 7)
	sc.add_child(corpo)
	for linha in linhas:
		var l := Tema.label(String(linha), 17, Tema.TEXTO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(730, 0)
		corpo.add_child(l)
	m._abrir_modal(raiz)
	await m.get_tree().process_frame
	if is_instance_valid(sc):
		sc.custom_minimum_size = Vector2(750, minf(500.0, corpo.get_combined_minimum_size().y + 4.0))


func _academia() -> void:
	var j: Jogador = m.jogador
	var ops: Array = []
	var feitas := 0
	for a in Academia.aulas():
		var feita := Academia.aula_feita(j, String(a.id))
		feitas += int(feita)
		ops.append({"texto": String(a.titulo) + ("  ✓" if feita else ""), "sub": String(a.sobre) + ("" if feita else "  ·  prêmio: " + Rotina.texto_itens(a.premio))})
	var i := await menu("Aulas da Academia Arcana", "%d de %d aulas. %s" % [feitas, ops.size(), "Você já é formado: pode rever quando quiser." if Academia.estado(j).formado else "Quem termina todas recebe %s." % Rotina.texto_itens(Academia.cfg().formatura)], ops, "Diretora Ilvara")
	if i < 0:
		return
	var a: Dictionary = Academia.aulas()[i]
	await m._dialogo((a.falas as Array).map(func(f): return "{neutro}Diretora Ilvara: \"%s\"" % f))
	var q := Academia.embaralhar(a.opcoes, m.rng)
	var r := await menu(String(a.pergunta), "", (q.opcoes as Array).map(func(o): return {"texto": o}), "Diretora Ilvara")
	if r < 0:
		return
	if r != int(q.certa):
		await m._dialogo(["{preocupada}Diretora Ilvara: \"Ainda não. O certo era: %s. Reveja a aula e tente de novo.\"" % a.opcoes[0]])
		return
	var ganho := Academia.concluir_aula(j, a)
	m._atualizar_hud()
	m._autosalvar()
	if ganho.premio == "":
		await m._dialogo(["{aprovacao}Diretora Ilvara: \"Isso mesmo. Você não esqueceu.\""])
		return
	Som.efeito("conquista")
	m._toast("Aula concluída: " + ganho.premio, Tema.OURO)
	await m._dialogo(["{aprovacao}Diretora Ilvara: \"Isso mesmo! Leve isto: vai precisar.\""])
	if ganho.formatura != "":
		m._toast("Formatura: " + ganho.formatura, Tema.OURO)
		await m._dialogo(["{aprovacao}Diretora Ilvara: \"Seis aulas, seis acertos. A Academia Arcana declara você formado, %s.\"" % j.nome])


func _enigma() -> void:
	var j: Jogador = m.jogador
	var t := Rotina.agora()
	if not Academia.enigma_disponivel(j, t):
		await m._dialogo(["{sorrindo}Bibliotecária: \"O enigma de hoje já foi. O próximo aparece em %s.\"" % Eventos.duracao(Rotina.falta_para_amanha(t))])
		return
	var q := Academia.enigma(j, t)
	var c: Dictionary = Academia.cfg().enigma
	var i := await menu("Enigma do dia", "%s\n\nAcertando: %s. Você só pode responder uma vez por dia." % [q.pergunta, Rotina.texto_itens(c.acerto)], (q.opcoes as Array).map(func(o): return {"texto": o}))
	if i < 0:
		return
	var r := Academia.responder(j, t, i == int(q.certa))
	if r.is_empty():
		return
	m._atualizar_hud()
	m._autosalvar()
	Som.efeito("conquista" if r.certo else "ui_erro")
	m._toast(("Enigma resolvido: " if r.certo else "Consolo: ") + r.premio, Tema.OURO if r.certo else Tema.TEXTO_SUAVE)
	if r.bonus != "":
		m._toast("%d acertos seguidos: %s" % [r.seguidos, r.bonus], Tema.OURO)
	if r.certo:
		var falta := int(c.a_cada) - int(r.seguidos) % int(c.a_cada)
		await m._dialogo(["{sorrindo}Bibliotecária: \"Certíssimo! Mais %d %s e os livros soltam um baú melhor.\"" % [falta, "acerto seguido" if falta == 1 else "acertos seguidos"]])
	else:
		await m._dialogo(["{sorrindo}Bibliotecária: \"Quase! A resposta era: %s. Amanhã tem outro.\"" % q.opcoes[int(q.certa)]])


func _livros_reinos() -> void:
	var j: Jogador = m.jogador
	var temas: Array = Dados.reinos.reinos.keys()
	var ops: Array = temas.map(func(t): return {"texto": String(Dados.reinos.reinos[t].nome) + ("  ✓" if t in Academia.estado(j).livros else "")})
	var i := await menu("Livros dos sete reinos", "" if Academia.estado(j).livros_pago else "Quem lê os sete ganha %s." % Rotina.texto_itens(Academia.cfg().livros_premio), ops)
	if i < 0:
		return
	await m._dialogo(Interiores.escola(String(temas[i])).get("livros", ["Os livros estão em branco."]))
	var ganho := Academia.ler_livro(j, String(temas[i]))
	if ganho != "":
		Som.efeito("conquista")
		m._toast("Os sete reinos lidos: " + ganho, Tema.OURO)
		m._atualizar_hud()
	m._autosalvar()
