extends SceneTree
## Fase H1: as espécies das fichas (docs/arte) estão cadastradas com evolução, classe, sexo,
## golpes coerentes e status dentro das regras do dono; encontros (dragões em todo reino,
## lendárias só no nível 50+, supremo nunca) e o Bestiário com todas. Com vídeo, salva prints.

## As fichas antigas dizem lendária ou suprema; o dono subiu estas cinco em 24/12 (ferramentas/marcar_miticas.py).
const MITICAS := ["forjarca", "invictor", "infinarco", "heptarion", "grimorix", "zenitar", "cumulux", "neveter", "luamar"]
var falhas := 0


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _total(e: Dictionary) -> int:
	return int(e.hp) + int(e.atk) + int(e.def) + int(e.vel)


## Selvagem da grama varia muito de nível; lendária vem no nível do time; forma evoluída respeita a evolução.
func _niveis() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var base := ""
	var fim := ""
	var lend := ""
	for id in Dados.especies:
		if base == "" and Dados.linha_de(id).size() == 3 and Dados.estagio(id) == 0:
			base = id
			fim = String(Dados.linha_de(id)[2])
		if lend == "" and String(Dados.especies[id].raridade) == "lendaria":
			lend = id
	var baixos := 0
	var acima := 0
	for i in 4000:
		var n := Campanha.nivel_selvagem(base, 48, 0, r)
		assert(n >= 1 and n <= 50, "nível fora da faixa: %d" % n)
		baixos += 1 if n < 20 else 0
		acima += 1 if n > 48 else 0
		assert(Campanha.nivel_selvagem(fim, 48, 0, r) >= Campanha.nivel_minimo_da_forma(fim), "forma final nova demais")
		assert(absi(Campanha.nivel_selvagem(lend, 40, 0, r) - 40) <= 3, "lendária no nível do time")
		assert(absi(Campanha.nivel_selvagem(base, 5, 0, r) - 5) <= 4, "começo do jogo continua perto do time")
		assert(Campanha.nivel_selvagem(base, 48, 0, r, Ermo.PISO_NIVEL) >= 20, "no Ermo não tem filhotinho")
	assert(baixos > 1300 and baixos < 2000, "um terço ou mais abaixo do 20: %d" % baixos)
	assert(acima > 250 and acima < 550, "um em dez mais forte que o time: %d" % acima)
	print("  níveis com time 48: %d%% abaixo do 20, %d%% acima do time" % [baixos / 40, acima / 40])


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_especies.json"  # nunca toca no save real
	Dados.garantir()
	# o Bestiário diz de onde vem quem você nunca viu
	for par in [["fumarel", "Explore os reinos"], ["socalim", "Ovo Incomum"], ["marrowpup", "Saga"]]:
		_checar(Rastreio.dica_de_origem(par[0]).contains(par[1]), "Bestiário diz de onde vem %s" % par[0])
	_niveis()
	var fichas := {}
	for arq in ["novas-especies.json", "dragoes-novos.json"]:
		var caminho := ProjectSettings.globalize_path("res://").path_join("../docs/arte/" + arq)
		var d = JSON.parse_string(FileAccess.get_file_as_string(caminho))
		_checar(d is Dictionary, "ficha %s legível" % arq)
		if d is Dictionary:
			fichas.merge(d.especies)
	_checar(fichas.size() >= 116, "fichas com %d espécies" % fichas.size())

	# cadastro completo e coerente
	for id in fichas:
		var f: Dictionary = fichas[id]
		_checar(Dados.especies.has(id), "%s cadastrada" % id)
		if not Dados.especies.has(id):
			continue
		var e: Dictionary = Dados.especies[id]
		var els: Array = f.elementos  # quem é ou parece dragão ganhou o tipo (ferramentas/marcar_dragoes.py)
		if "dragao" in e.elementos:
			els = ["dragao"] if id == "heptarion" else [f.elementos[0], "dragao"]
		_checar(e.elementos == els and e.raridade == ("mitica" if id in MITICAS else f.raridade), "%s: elementos e raridade da ficha" % id)
		_checar(String(e.get("classe", "")) == String(f.get("classe", "")), "%s: classe" % id)
		var sexo_esperado := "unico" if f.raridade in ["lendaria", "suprema"] else String(f.get("sexo", ""))
		_checar(String(e.get("sexo", "")) == sexo_esperado, "%s: sexo" % id)
		if f.has("evolui_para"):
			_checar(e.has("evolucao") and e.evolucao.para == f.evolui_para and Dados.especies.has(f.evolui_para), "%s: evolui para %s" % [id, f.evolui_para])
		else:
			_checar(not e.has("evolucao"), "%s: não evolui" % id)
		for g in e.golpes:
			_checar(Dados.golpes.has(g), "%s: golpe inicial %s existe" % [id, g])
		var aprende: Array = Dados.aprende.get(id, [])
		_checar(aprende.size() >= 10, "%s aprende golpes por nível (%d)" % [id, aprende.size()])
		var aceita: Array = Dados.aceita.get(id, [])
		for par in aprende:
			var g: Dictionary = Dados.golpes[par[1]]
			# golpes de classe (Sopros, Voo Zumbido…) e exclusivos seguem a classe/espécie, não o elemento
			_checar(g.elemento in aceita or g.elemento in e.elementos or g.has("classe") or g.get("exclusivo", false), "%s: %s combina com o elemento" % [id, par[1]])
		if String(e.get("classe", "")) == "dragao":
			_checar(aceita.size() >= 8 and Dados.ELEMENTOS_REINO.all(func(x): return x in aceita), "%s: dragão aceita todos os elementos" % id)

	# regras de poder do dono
	var fim3 := _total(Dados.especies.fornatatu)
	_checar(_total(Dados.especies.lebrevasta) == fim3, "forma final de 2 formas = de 3 formas")
	_checar(_total(Dados.especies.vulcassoco) == _total(Dados.especies.maregolpe), "lutadores finais no mesmo nível")
	_checar(_total(Dados.especies.trovaque) == _total(Dados.especies.geodraco), "dragões finais no mesmo nível")
	for inseto in ["lumefogo", "mantifolha", "libelodo", "escarabrilho"]:
		var t := _total(Dados.especies[inseto])
		_checar(t > _total(Dados.especies.tatuzim) and t < fim3, "%s: acima de uma 1ª forma comum e longe dos fortes" % inseto)
	var maior_atk := ""
	var mais_forte := ""
	for id in Dados.especies:
		if maior_atk == "" or int(Dados.especies[id].atk) > int(Dados.especies[maior_atk].atk):
			maior_atk = id
		if id != "grimorix" and (mais_forte == "" or _total(Dados.especies[id]) > _total(Dados.especies[mais_forte])):
			mais_forte = id
	_checar(maior_atk == "invictor", "Invictor tem o maior ATK (%s)" % maior_atk)
	_checar(mais_forte == "heptarion", "Heptarion é o mais forte abaixo do Grimorix (%s)" % mais_forte)
	var r := float(_total(Dados.especies.grimorix)) / _total(Dados.especies.jaguaraz)
	_checar(r > 1.07 and r < 1.13, "Grimorix ~10%% acima das lendárias (%.2f)" % r)
	_checar(Dados.especies.grimorix.get("unico_por_save", false) and not Dados.especies.grimorix.get("filhote", true), "supremo único e sem filhote")

	# encontros: dragões raros em qualquer área; lendárias só no nível 50+; supremo nunca
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var area: Array = ["brasalim", "tatuzim", "jaguaraz", "grimorix"]
	var cont := {}
	for i in 4000:
		var id := Campanha.sortear_encontro(area, 20, 0, rng)
		var chave := "dragao" if String(Dados.especies[id].get("classe", "")) == "dragao" else id
		cont[chave] = cont.get(chave, 0) + 1
	_checar(cont.get("dragao", 0) > 40 and cont.get("dragao", 0) < 250, "dragões raros: %d em 4000" % cont.get("dragao", 0))
	_checar(not cont.has("jaguaraz") and not cont.has("grimorix"), "nível 20: nem lendária nem supremo")
	var lend := 0
	var vistas := {}
	var mago := Jogador.novo("Lia", "fogo", rng)
	mago.nivel = 19
	for i in 2000:
		_checar(Campanha.sortear_lendaria(mago, rng) == "", "nível 19: nenhuma lendária")
	_checar(int(mago.diario.get("sem_lendaria", 0)) == 0, "antes do 20 a garantia não conta")
	mago.nivel = 20
	var seca := 0
	var maior := 0
	var primeira := 0
	for i in 20000:
		var id := Campanha.sortear_lendaria(mago, rng)
		_checar(not id in ["grimorix", "heptarion"], "o par de Ozne nunca sai da grama")
		seca += 1
		if id != "":
			if lend == 0:
				primeira = seca
			maior = maxi(maior, seca)
			seca = 0
			lend += 1
			vistas[id] = 1
	print("lendárias na grama: 1 em %.0f, a primeira no encontro %d, maior espera %d" % [20000.0 / lend, primeira, maior])
	_checar(lend > 370 and lend < 490, "nível 20: 1 lendária em ~47 encontros (%d em 20000)" % lend)
	_checar(primeira <= 25 and maior == 80, "garantia: a primeira em até 25, as outras em até 80")
	_checar(vistas.size() == Campanha.lendarias_selvagens().size(), "sorteio total: todas aparecem (%d)" % vistas.size())
	_checar(Campanha.chance_lendaria(20) == Campanha.chance_lendaria(60), "mesma chance do 20 ao fim")
	for i in 60:
		_checar(Dados.especies[Campanha.especie_arbusto_secreto(rng, 19)].raridade == "epica", "arbusto secreto antes do 20: só Épica")
	var iv := 0.0
	for i in 500:
		var m := Mistico.criar("jaguaraz", 30, rng)
		m.sortear_individuo(rng, 0)
		_checar(mini(int(m.iv.hp), mini(int(m.iv.atk), int(m.iv.def))) >= 8, "lendária não vem com IV ruim")
		iv += m.iv_porcento() / 500.0
	_checar(iv > 76.0 and iv < 87.0, "IV médio das lendárias perto de 81%% (%.0f)" % iv)
	_checar(not "heptarion" in Campanha.dragoes_selvagens() or Dados.especies.heptarion.has("nivel_minimo_jogador"), "Heptarion só no nível 50+")
	for id in Campanha.lutadores_arena():
		_checar(String(Dados.especies[id].classe) == "lutador" and Dados.especies[id].raridade != "lendaria", "%s treina na arena" % id)
	# as espécies das zonas dos reinos existem
	for tema in Dados.reinos.reinos:
		var m = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas/reino_%s.json" % tema))
		for z in m.zonas:
			for id in z.especies:
				_checar(Dados.especies.has(id), "%s: %s existe" % [tema, id])

	# placeholder: espécies sem arte continuam desenháveis
	var sem_arte := 0
	for id in Dados.especies:
		if not ArteCriatura.falta_arte(id):
			continue
		sem_arte += 1
		var a := ArteCriatura.new()
		a.especie_id = id
		_checar(a.sem_arte, "%s usa placeholder" % id)
		a.free()
	print("Espécies ainda sem arte (placeholder): %d" % sem_arte)
	var a2 := ArteCriatura.new()
	a2.especie_id = "tatuzim"
	_checar(not a2.sem_arte, "tatuzim tem arte")
	a2.free()

	# Bestiário com todas as espécies
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	j.diario.especies_vistas["tatuzim"] = 1
	j.diario.especies_capturadas["brasalim"] = 1
	var tela := TelaBestiario.new()
	tela.jogador = j
	tela.revelar_tudo = true  # galeria: tudo revelado (a sombra tem print próprio em teste_casa)
	root.add_child(tela)
	await process_frame
	_checar(TelaBestiario.ordem_bestiario().size() == Dados.especies.size(), "bestiário lista todas (%d)" % Dados.especies.size())
	_checar(tela.ids_filtrados().size() == Dados.especies.size(), "filtro Todos mostra todas")
	await _print("bestiario_todos")
	tela.mudar_filtro("dragao")
	tela.mostrar("trovaque")
	_checar(tela.ids_filtrados().size() == 55, "55 dragões (%d)" % tela.ids_filtrados().size())
	await _print("bestiario_dragoes")
	tela.mudar_filtro("lendaria")
	tela.mostrar("grimorix")
	_checar(tela.ids_filtrados().size() == 27, "27 lendárias, 9 míticas e nenhuma suprema (%d)" % tela.ids_filtrados().size())
	await _print("bestiario_lendarias")
	tela.mostrar("araucarion")
	await _print("bestiario_araucarion")
	tela.mudar_filtro("mitica")
	tela.mostrar("forjarca")
	_checar(tela.ids_filtrados().size() == MITICAS.size(), "filtro Míticas (%d)" % tela.ids_filtrados().size())
	await _print("bestiario_miticas")
	tela.mudar_filtro("fogo")
	tela.mostrar("lumefogo")
	await _print("bestiario_sem_arte")
	tela.mudar_filtro("lutador")
	tela.mostrar("invictor")
	await _print("bestiario_lutadores")
	tela.queue_free()
	await _bestiario_novo()

	if falhas == 0:
		print("ESPECIES OK")
	quit()


func _print(nome: String) -> void:
	for i in 4:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


## Bestiário refeito (29/12): busca, situação, filtros que somam e quanto falta em cada tipo.
func _bestiario_novo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	for id in ["tatuzim", "colibrisa", "botinho", "rubrinho", "granitor", "ventrilho"]:
		j.diario.especies_vistas[id] = 1
	for id in ["brasalim", "tatuzim", "corujito", "granitor", "marevoa"]:
		j.diario.especies_vistas[id] = 1
		j.diario.especies_capturadas[id] = 3
	j.diario["evolucoes"] = {"brasarion": 1, "brasoberano": 1}
	var t := TelaBestiario.new()
	t.jogador = j
	root.add_child(t)
	await process_frame
	_checar(ArteCriatura.estado_especie(j, "brasarion") == "capturada", "a forma do meio continua sua depois de evoluir de novo")
	_checar(t.contar(t._ordem) == [7, t._ordem.size()], "conta as 7 formas (%s)" % str(t.contar(t._ordem)))
	_checar(t._grade.get_child_count() == 24 and t._paginas() == ceili(t._ordem.size() / 24.0), "24 por página (%d páginas)" % t._paginas())
	await _print("bestiario_novo")
	var alto := 0.0
	var maior := ""
	for id in t._ordem:  # a ficha de qualquer uma cabe acima do botão Fechar
		t._estado[id] = "capturada"
		j.diario.especies_capturadas[id] = 1
		t.mostrar(id)
		await process_frame
		await process_frame
		if t._detalhe.get_combined_minimum_size().y > alto:
			alto = t._detalhe.get_combined_minimum_size().y
			maior = id
	_checar(alto <= 606.0, "a ficha mais comprida cabe (%d, %s)" % [alto, maior])
	j.diario.especies_capturadas = {"brasalim": 3, "tatuzim": 3, "corujito": 3, "granitor": 3, "marevoa": 3}
	for id in t._ordem:
		t._estado[id] = ArteCriatura.estado_especie(j, id)
	t.mostrar("brasalim")
	t._mudar_pagina(-1)
	_checar(t.pagina == 0, "não passa da primeira página")
	t._mudar_pagina(99)
	_checar(t.pagina == t._paginas() - 1 and t._grade.get_child_count() > 0, "a última página tem espécies")
	t._botoes_situacao["tenho"].pressed.emit()
	_checar(t.ids_filtrados().size() == 7 and t.pagina == 0, "Tenho mostra as 7")
	t._botoes_situacao["faltam"].pressed.emit()
	_checar(t.ids_filtrados().size() == t._ordem.size() - 7, "Faltam mostra o resto")
	t._botoes_situacao["evoluir"].pressed.emit()
	var so: Array = t.ids_filtrados()
	_checar("ondaris" in so and "basaltor" in so and not "glaciomar" in so and not "brasarion" in so, "Só evoluir: a forma seguinte de quem você tem")
	t.mostrar("ondaris")
	await _print("bestiario_so_evoluir")
	t.limpar_filtros()
	t._abrir_filtros()
	await process_frame
	var pecas: Array = t._filtros.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("filtro"))
	_checar(pecas.size() >= 20, "o quadro tem tipos, raridades e grupos (%d)" % pecas.size())
	pecas.filter(func(b): return b.get_meta("filtro") == "fogo")[0].pressed.emit()
	await process_frame
	await process_frame
	pecas = t._filtros.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("filtro") and b.get_meta("filtro") == "rara")
	pecas[0].pressed.emit()
	await process_frame
	await process_frame
	_checar(t.filtros_ligados() == 2 and t.ids_filtrados().all(func(id): return "fogo" in Dados.especies[id].elementos and Dados.especies[id].raridade == "rara"), "tipo e raridade somam")
	await _print("bestiario_filtros")
	t._fechar_filtros()
	await _print("bestiario_filtrado")
	t.limpar_filtros()
	t._campo.text = "tatu"
	t._campo.text_changed.emit("tatu")
	_checar("tatuzim" in t.ids_filtrados() and t.ids_filtrados().size() <= 3, "a busca acha pelo nome antigo")
	var escondida: String = t._ordem.filter(func(id): return t._estado[id] == "nunca")[0]
	t._campo.text_changed.emit(String(Dados.especies[escondida].nome))
	_checar(not escondida in t.ids_filtrados(), "a busca não entrega quem você nunca viu")
	await _print("bestiario_vazio")
	t.queue_free()
	await process_frame
