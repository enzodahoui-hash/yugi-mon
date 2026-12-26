extends SceneTree
## Conversa dos moradores: nomes, histórias em ordem, reações, falta de repetição, balões e prints.

var falhas := 0
var mundo: Control
var rng := RandomNumberGenerator.new()


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	await create_timer(0.35).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _initialize() -> void:
	Dados.garantir()
	rng.seed = 11
	Falas.t_hora = 14
	_dados()
	_conversa()
	_reacoes()
	await _no_mundo()
	print("teste_falas OK" if falhas == 0 else "teste_falas: %d FALHAS" % falhas)
	quit(1 if falhas > 0 else 0)


func _textos(o, r: Array) -> Array:
	if o is String:
		r.append(o)
	elif o is Array:
		for x in o:
			_textos(x, r)
	elif o is Dictionary:
		for k in o:
			if not k in ["_comentario", "nome", "se", "quem"] and not (k == "papel" and o[k] is String):
				_textos(o[k], r)
	return r


func _dados() -> void:
	var c := Falas.conversas()
	var nomes := {}
	var ids := {}
	for tema in Dados.ELEMENTOS_REINO:
		var m := Mapa.carregar("reino_" + tema)
		var bonecos := {}
		for n in m.npcs.values() + m.passeios:
			var s := String(n.sprite)
			_ok(not bonecos.has(s), "%s: dois moradores com o boneco %s" % [tema, s])
			bonecos[s] = true
			_ok(ResourceLoader.exists("res://arte/mapa/%s.png" % s), "boneco %s existe" % s)
			if not n.has("pessoa"):
				_ok(c.fixos.has(String(n.nome)), "%s tem falas próprias" % n.nome)
				continue
			var p := Falas.pessoa(String(n.pessoa))
			_ok(String(p.get("nome", "")) == String(n.nome), "%s: nome do mapa igual ao das conversas" % n.pessoa)
			_ok((p.get("falas", []) as Array).size() >= 2, "%s tem história" % n.nome)
			_ok(not nomes.has(n.nome), "nome repetido: %s" % n.nome)
			_ok(String(n.nome).length() <= 24, "nome cabe na caixa: %s" % n.nome)
			nomes[n.nome] = true
			ids[n.pessoa] = true
			if n.has("pedido"):
				_ok(p.has("pede") and Missoes.def(String(n.pedido)).fala == p.pede, "%s pede com as próprias palavras" % n.nome)
		for i in 3:
			var casa := Mapa.carregar("int_morada_%s_%d" % [tema, i + 1])
			_ok(casa.npcs.values()[0].nome != "Morador", "dono da casa com nome (%s)" % casa.id)
	_ok(ids.size() == 147, "147 moradores com história (%d)" % ids.size())
	for n in Mapa.carregar("reino_inicial").npcs.values():
		_ok(c.fixos.has(String(n.nome)), "Cidade de Ozne: %s tem mais falas" % n.nome)
	var vistos := {}
	for t in _textos(c, []):
		var limpo := String(t)
		_ok(not vistos.has(limpo), "fala repetida no arquivo: %s" % limpo)
		vistos[limpo] = true
		_ok(limpo.length() <= 190, "fala curta (%d): %s" % [limpo.length(), limpo.left(50)])
		_ok(not limpo.contains("\""), "fala sem aspas dentro: %s" % limpo.left(50))
	var f := Falas.fatos(Jogador.novo("Teste", "fogo", rng), Mapa.carregar("reino_fogo"))
	var especiais := ["quem", "papeis", "nivel_min", "nivel_max", "sequencia", "posto_min", "casa_min", "capturas_min", "comp_elem", "evento", "festa"]
	for r in c.reacoes:
		for k in r.se:
			_ok(k in especiais or f.has(k), "condição conhecida: %s" % k)
			if k == "festa":
				_ok(Festas.cfg().has(String(r.se[k])), "festa que existe: %s" % r.se[k])
		for t in r.falas:
			var pronto := String(t).format(f.textos)
			var corpo := pronto.substr(pronto.find("}") + 1) if pronto.begins_with("{") else pronto
			_ok(not corpo.contains("{"), "campo desconhecido em: %s" % t)


func _conversa() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 10
	var m := Mapa.carregar("reino_agua")
	var vovo: Dictionary = m.npcs.values().filter(func(n): return n.nome == "Vovó Marola")[0]
	var hist: Array = Falas.pessoa(String(vovo.pessoa)).falas
	_ok(Falas.conhecidos(j) == 0, "ninguém conhecido no começo")
	var ordem: Array = []
	var ant := ""
	for i in 40:
		var l := Falas.conversar(j, m, vovo, "x", rng)
		_ok(l.size() == 1 and String(l[0]).contains("Vovó Marola: \""), "linha com o nome")
		_ok(String(l[0]) != ant, "não repete a fala anterior")
		ant = String(l[0])
		for k in hist.size():
			if ant.contains(String(hist[k])) and not k in ordem:
				ordem.append(k)
	_ok(ordem == [0, 1, 2], "a história sai em ordem (%s)" % [ordem])
	_ok(Falas.conhecidos(j) == 1, "uma pessoa conhecida")
	# vinte pessoas seguidas: ninguém repete a frase do outro
	var ditas := {}
	for n in m.npcs.values() + m.passeios:
		for i in 1:
			for t in Falas.conversar(j, m, n, "y", rng):
				var corpo := String(t).substr(String(t).find(": ") + 2)
				_ok(not ditas.has(corpo), "cidade sem eco: %s" % corpo)
				ditas[corpo] = true
	_ok(Falas.conhecidos(j) >= 22, "cidade inteira conhecida (%d)" % Falas.conhecidos(j))
	# vai e volta no save
	var volta := Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Falas.conhecidos(volta) == Falas.conhecidos(j), "conversas no save")
	var antigo := j.to_dict()
	(antigo.mundo as Dictionary).erase("conversas")
	_ok(Falas.conhecidos(Jogador.from_dict(antigo)) == 0, "save antigo abre sem conversas")
	# quem já tinha fala no mapa: primeiro a de sempre, depois as novas
	var oz := Mapa.carregar("reino_inicial")
	var tobi: Dictionary = oz.npcs.values().filter(func(n): return n.nome == "Tobi")[0]
	_ok(Falas.conversar(j, oz, tobi, "t", rng) == tobi.falas, "Tobi começa pela apresentação")
	var j_cron := Jogador.novo("Teste", "fogo", rng)
	Falas.apresentar(j_cron, "reino_inicial", "inicial", "Tobi")
	_ok(Falas.conversar(j_cron, oz, tobi, "t", rng) != tobi.falas, "quem já falou pela Crônica não se apresenta de novo")
	Falas.apresentar(j_cron, "reino_fogo", "fogo", "p3")
	_ok(Falas.ja_conhece(j_cron, "fogo:p3"), "vale para os moradores dos reinos")
	var novas := 0
	for i in 12:
		if Falas.conversar(j, oz, tobi, "t", rng) != tobi.falas:
			novas += 1
	_ok(novas >= 8, "Tobi tem assunto (%d)" % novas)


func _reacoes() -> void:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 25
	var m := Mapa.carregar("reino_agua")
	var tem := func(papel: String, nome: String, trecho: String) -> bool:
		var f := Falas.fatos(j, m)
		return Falas.reacoes(f, papel, nome).any(func(x): return String(x.fala).format(f.textos).contains(trecho))
	_ok(not tem.call("guarda", "Guarda", "machucado"), "time inteiro: ninguém fala de machucado")
	j.time()[0].hp = 0
	_ok(tem.call("guarda", "Guarda", "machucado"), "time caído: avisa do Santuário")
	_ok(tem.call("crianca", "Bia", "dodói"), "criança avisa do jeito dela")
	_ok(not tem.call("crianca", "Bia", "Seu time está machucado"), "criança não fala como adulto")
	_ok(not tem.call("guarda", "Guarda", "Insígnia de"), "sem insígnia, sem parabéns")
	j.insignias.append("agua")
	_ok(tem.call("guarda", "Guarda", "Insígnia de Maréolis"), "reconhece a insígnia do reino")
	_ok(tem.call("aluno", "Darian", "Nível 25?"), "Darian reage ao nível")
	_ok(not tem.call("aluno", "Tobi", "Nível 25?"), "só o Darian diz isso")
	j.mundo["guilda"] = {}
	Guilda.contratos(j)
	var g := Guilda.estado(j)
	g.contratos[0].mapa = "reino_agua"
	_ok(Guilda.aceitar(j, 0) == "", "contrato aceito")
	_ok(tem.call("morador", "Vovó Marola", String(g.contratos[0].alcunha)), "moradora viu o Procurado")
	_ok(tem.call("morador", "Vovó Marola", String(g.contratos[0].zona)), "e diz em que zona")
	Falas.t_hora = 23
	_ok(tem.call("guarda", "Guarda", "Tarde para andar"), "fala da noite")
	Falas.t_hora = 14
	for id in ["selo_cobre", "selo_prata", "selo_ouro"]:
		j.inventario.remover(id, j.inventario.quantidade(id))
	_ok(tem.call("morador", "Vovó Marola", "sem nenhum selo"), "avisa que faltam selos")


func _no_mundo() -> void:
	Jogador.caminho_save = "user://teste_falas.json"
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = 24
	j.mundo.batalha_guiada_feita = true
	j.mundo.tutorial_visto = true
	j.mundo.mapa = "reino_agua"
	j.mundo.x = 37
	j.mundo.y = 26
	j.salvar()
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false  # sem o Presente do Dia por cima das fotos
	root.add_child(mundo)
	await create_timer(0.6).timeout
	mundo._ate_conquistas = 99999
	for x in mundo.camada_modal.get_children():
		mundo._fechar_modal(x)
	while mundo._fila_recompensa + 1.2 > Time.get_ticks_msec() / 1000.0:
		await create_timer(0.2).timeout
	mundo.bloqueado = false
	mundo.rng.seed = 4
	var alvo := Vector2i(-1, -1)
	for k in mundo.mapa.npcs:
		if mundo.mapa.npcs[k].nome == "Vovó Marola":
			var p: PackedStringArray = String(k).split(",")
			alvo = Vector2i(int(p[0]), int(p[1]))
	_ok(alvo.x >= 0, "Vovó Marola está na cidade")
	var livre := alvo
	for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(2, 1), Vector2i(0, 2)]:
		if mundo.mapa.passavel(alvo + d):
			livre = alvo + d
			break
	mundo.pos = livre
	mundo.pos_vis = Vector2(livre)
	await create_timer(0.6).timeout
	_ok(mundo.falas_ui.falar_alguem(), "alguém por perto puxa assunto")
	_ok(mundo.falas_ui.texto != "" and mundo.falas_ui.texto.length() <= 34, "balão curto: %s" % mundo.falas_ui.texto)
	_ok(mundo.falas_ui._onde().y * mundo.T - mundo.camera.y > 200.0, "balão longe dos painéis de cima")
	await _foto("falas_balao")
	mundo._falar_npc(alvo)
	await create_timer(1.6).timeout
	_ok(mundo.falas_ui.texto == "", "conversar cala o balão")
	_ok(Falas.conhecidos(j) == 1, "conversou com uma pessoa")
	await _foto("falas_conversa")
	for i in 4:
		mundo._avancou.emit()
		await create_timer(0.3).timeout
	_ok(not mundo.bloqueado, "a conversa fecha")
	var r: Dictionary = Retratos.para_fala(mundo.mapa, "Vovó Concha", "")
	_ok(r.tex != null, "quem passeia tem retrato")
	# um passeio pela Cidade de Ozne: quem já existia também ganhou assunto
	mundo._entrar_mapa("reino_inicial", Vector2i(-1, -1), true)
	await create_timer(1.5).timeout
	for k in mundo.mapa.npcs:
		if mundo.mapa.npcs[k].nome == "Darian":
			var p: PackedStringArray = String(k).split(",")
			var c := Vector2i(int(p[0]), int(p[1]))
			mundo.pos = c + Vector2i(0, 1)
			mundo.pos_vis = Vector2(mundo.pos)
			j.mundo.conversas["reino_inicial/Darian"] = 4
			await create_timer(0.8).timeout
			mundo._falar_npc(c)
			await create_timer(1.6).timeout
			await _foto("falas_darian")
			mundo._avancou.emit()
	await create_timer(0.3).timeout
	mundo.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://teste_falas.json"))
