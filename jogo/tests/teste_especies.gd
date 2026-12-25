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
	for i in 20000:
		_checar(Campanha.sortear_lendaria(29, rng) == "", "nível 29: nenhuma lendária")
		var id := Campanha.sortear_lendaria(30, rng)
		_checar(not id in ["grimorix", "heptarion"], "o par de Ozne nunca sai da grama")
		if id != "":
			lend += 1
			vistas[id] = 1
	_checar(lend > 130 and lend < 230, "nível 30: 1 lendária em ~110 encontros (%d em 20000)" % lend)
	_checar(vistas.size() == Campanha.lendarias_selvagens().size(), "sorteio total: todas aparecem (%d)" % vistas.size())
	_checar(Campanha.chance_lendaria(30) == Campanha.chance_lendaria(60), "mesma chance do 30 ao fim")
	for i in 60:
		_checar(Dados.especies[Campanha.especie_arbusto_secreto(rng, 29)].raridade == "epica", "arbusto secreto antes do 30: só Épica")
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
