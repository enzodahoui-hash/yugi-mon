class_name AcoesInterior
extends RefCounted
## Ações dos interiores (Fase I): o que acontece quando o jogador interage com um móvel ou uma pessoa
## de uma sala. Cada ação vem do JSON da sala ({tipo, dica, ...}, gerado por ferramentas/gerar_interiores.py).
## Usa as telas e os diálogos do mundo (`m`).

signal _escolheu(i: int)

var m  # Mundo (ui/mundo.gd)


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
		"alquimia":
			_alquimia()
		_:
			if m.has_method("_acao_extra"):  # I3 a I8 (ginásio, fendas, especiais, mina, covil, torre)
				await m._acao_extra(ac, c)
			else:
				m._dialogo(["(Em breve.)"])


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
		tr.texture = m._retrato_de(retrato, "neutro")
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
## Devolve true na vitória. Com "curar": false (Liga), o time do jogador não é curado no fim.
func duelo(cfg: Dictionary) -> bool:
	var time_vivo: Array[Mistico] = []
	for x in (cfg.get("time", m.jogador.time()) as Array):
		if not (x as Mistico).caido():
			time_vivo.append(x)
	if time_vivo.is_empty():
		await m._dialogo(["Seus Místicos estão exaustos. Descanse antes de duelar."])
		return false
	var nivel := Escola.nivel_npc(m.jogador, int(cfg.get("nivel_rel", 0)), int(cfg.get("piso", 5)))
	var inimigos := Escola.montar_time(cfg.get("especies", []), nivel, int(cfg.get("n", time_vivo.size())), m.rng)
	if inimigos.is_empty():
		return false
	var modo: Dictionary = Modos.modo("mago").duplicate(true)
	if String(cfg.get("clima", "")) != "":
		modo["clima"] = String(cfg.clima)
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	var cena := TelaEstrategica.new()
	cena.jogador = m.jogador
	cena.time_jogador = time_vivo
	cena.time_inimigo = inimigos
	cena.modo = modo
	cena.nome_adversario = String(cfg.get("nome", "Adversário"))
	cena.deck_inimigo = cfg.get("deck", Modos.adversario("treinadora_vela").get("deck", []))
	if String(cfg.get("fundo", "")) != "":
		cena.fundo_caminho = String(cfg.fundo)
	m.camada_modal.add_child(cena)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaEstrategica = await cena.terminou
	cena.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in b.time:
		x.buffs.clear()
	var venceu := b.estado == Batalha.Estado.VITORIA
	if venceu:
		var xp := int(cfg.get("xp_misticos", 40))
		for x in time_vivo:
			Progressao.dar_xp(x, xp)
	if cfg.get("curar", true):
		m.jogador.curar_time()
	m.bloqueado = false
	m._atualizar_hud()
	m._autosalvar()
	return venceu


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
	linhas.append("Missões da escola que renovam: em breve.")
	m._dialogo(["\n".join(linhas)])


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
		falas.append("{sorrindo}%s: \"%s\"" % [e.professor, f])
	falas.append("{sorrindo}%s: \"Agora mostre que entendeu: vença o desafio!\"" % e.professor)
	await m._dialogo(falas)
	var venceu := await duelo({"nome": "Desafio: %s" % a.titulo, "especies": a.especies, "n": int(a.n), "nivel_rel": int(a.nivel_rel), "clima": String(a.get("clima", ""))})
	if venceu:
		var txt := Escola.recompensar_aula(j, tema, i, m.rng)
		await m._dialogo(["{feliz}%s: \"Muito bem! Aula concluída.\"" % e.professor, "\n".join(txt)])
	else:
		await m._dialogo(["{serio}%s: \"Quase. Descanse e tente de novo: a aula não sai daqui.\"" % e.professor])


func _prova(tema: String) -> void:
	var e := Interiores.escola(tema)
	var j: Jogador = m.jogador
	if not Escola.pode_prova(j, tema):
		await m._dialogo(["{serio}%s: \"A prova do reino é para quem terminou as 3 aulas. Você fez %d.\"" % [e.professor, Escola.aulas_feitas(j, tema)]])
		return
	var ja := Escola.tem_insignia(j, tema)
	var i := await menu("Prova do reino", ("Revanche com %s (vale menos)." if ja else "Duelo de chefe com %s. Vencendo: Insígnia do Reino e a carta suprema do elemento.") % e.professor,
		[{"texto": "Duelar com %s" % e.professor}], String(e.professor))
	if i < 0:
		return
	await m._dialogo(["{determinado}%s: \"Mostre tudo o que aprendeu.\"" % e.professor])
	var pv: Dictionary = e.prova
	var venceu := await duelo({"nome": String(e.professor), "especies": pv.especies, "n": int(pv.n), "nivel_rel": int(pv.nivel_rel), "clima": String(pv.get("clima", "")), "xp_misticos": 80})
	if venceu:
		var txt := Escola.recompensar_prova(j, tema, m.rng)
		await m._dialogo(["{feliz}%s: \"Você é digno do Reino %s.\"" % [e.professor, Dados.nome_elemento(tema)], "\n".join(txt)])
	else:
		await m._dialogo(["{serio}%s: \"Ainda não. Volte mais forte.\"" % e.professor])


func _duelo_aluno(tema: String, aluno: String) -> void:
	var e := Interiores.escola(tema)
	var al: Dictionary = e.get("alunos", {}).get(aluno, {})
	if al.is_empty():
		return
	var i := await menu(String(al.nome), "Um duelo amistoso no pátio. Cada vitória sobe você no ranking da escola.", [{"texto": "Duelar com %s" % al.nome}], String(al.nome))
	if i < 0:
		return
	var venceu := await duelo({"nome": String(al.nome), "especies": al.especies, "n": int(al.n), "nivel_rel": int(al.nivel_rel)})
	if venceu:
		Escola.registrar_duelo_aluno(m.jogador, tema)
		var rec: Dictionary = Interiores.dados().get("recompensas", {}).get("aluno", {})
		m.jogador.inventario.aco_negro += int(rec.get("aco_negro", 20))
		m._toast("Vitória contra %s! +%d Aço Negro" % [al.nome, int(rec.get("aco_negro", 20))], Tema.BOM)
	else:
		m._toast("%s venceu desta vez." % al.nome, Tema.TEXTO_SUAVE)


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
		m._dialogo(["(Em breve.)"])
		return
	if (lj.get("itens", {}) as Dictionary).is_empty():
		m._dialogo(lj.get("vazia", ["(Em breve.)"]))
		return
	var antes: Dictionary = m.mapa.loja
	m.mapa.loja = lj.itens  # a loja do mundo lê os preços ao montar a lista
	m.abrir_loja(String(lj.get("nome", "Loja")))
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
				"sub": " + ".join(partes), "desabilitado": not Escola.pode_fazer(j, r)})
		var i := await menu("Alquimia", "Junte ingredientes dos arbustos e faça poções, reviver e frutas de captura.", ops)
		if i < 0:
			return
		if Escola.fazer(j, rs[i]):
			m._toast("Você fez: %s" % m._nome_item(String(rs[i].resultado)), Tema.BOM)
			m._autosalvar()
