extends SceneTree
## Fase H2: sexo (50%, só macho, versão única), arte fêmea, ♂/♀; Místicos Cintilantes
## (chance 1/100 até 1/50, lendária 1/40, giro de cor, save antigo, evolução mantém a cor, filhotes, contadores);
## lutadores na natureza só em áreas de pedra e terra (1 em 40). Com vídeo, salva prints.

var falhas := 0


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_cintilantes.json"  # nunca toca no save real
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024

	# sexo
	var femeas := 0
	for i in 2000:
		var m := Mistico.criar("tatuzim", 5, rng)
		m.sortear_sexo(rng)
		_checar(m.sexo in ["macho", "femea"], "sexo válido")
		if m.sexo == "femea":
			femeas += 1
	_checar(femeas > 900 and femeas < 1100, "metade fêmeas (%d de 2000)" % femeas)
	for i in 200:
		var mo := Mistico.criar("morceguim", 5, rng)
		mo.sortear_sexo(rng)
		_checar(mo.sexo == "macho", "morcego é só macho")
	for id in ["capilume", "jaguaraz", "grimorix", "heptarion"]:
		var u := Mistico.criar(id, 5, rng)
		u.sortear_sexo(rng)
		_checar(u.sexo == "unico" and u.marcas() == "", "%s tem versão única" % id)
	var f := Mistico.criar("tatuzim", 5, rng)
	f.sexo = "femea"
	_checar(f.marcas() == " ♀", "marca ♀")
	f.sexo = "macho"
	_checar(f.marcas() == " ♂", "marca ♂")

	# chance de Cintilante
	_checar(is_equal_approx(Mistico.chance_cintilante(0), 1.0 / 100.0), "1 em 100 sem Percepção")
	_checar(is_equal_approx(Mistico.chance_cintilante(999), 1.0 / 50.0), "até 1 em 50 com Percepção")
	_checar(Mistico.chance_cintilante(20) > Mistico.chance_cintilante(0), "Percepção melhora a chance")
	var cint := 0
	var n := 200000
	var giro_min := 1.0
	var giro_max := 0.0
	for i in n:
		var c := Mistico.new()
		c.especie_id = "tatuzim"
		c.sortear_individuo(rng, 0)
		if c.cintilante:
			cint += 1
			giro_min = minf(giro_min, fposmod(c.cor_giro, 1.0))  # a Prismática leva +1
			giro_max = maxf(giro_max, fposmod(c.cor_giro, 1.0))
	_checar(cint > 1800 and cint < 2200, "~1/100: %d em %d" % [cint, n])
	_checar(giro_min >= 0.12 and giro_max <= 0.88, "giro entre 0,12 e 0,88 (%.3f a %.3f)" % [giro_min, giro_max])
	var pai := Mistico.criar("tatuzim", 5, rng)
	var mae := Mistico.criar("tatuzim", 5, rng)
	_checar(is_equal_approx(Mistico.chance_cintilante_filhote(pai, mae), 0.01), "filhote comum: regra normal")
	pai.virar_cintilante(rng)
	_checar(is_equal_approx(Mistico.chance_cintilante_filhote(pai, mae), 0.03), "filhote com pai Cintilante: 3 em 100")
	_checar(pai.marcas().ends_with("★"), "estrela dourada no nome")

	# save: ida e volta, save antigo e evolução
	var s := Mistico.criar("tatuzim", 20, rng)
	s.sexo = "femea"
	s.virar_cintilante(rng)
	var d := s.to_dict()
	var s2 := Mistico.from_dict(JSON.parse_string(JSON.stringify(d)))
	_checar(s2.sexo == "femea" and s2.cintilante and is_equal_approx(s2.cor_giro, s.cor_giro), "save guarda sexo e cor")
	var antigo := d.duplicate()
	antigo.erase("sexo")
	antigo.erase("cintilante")
	antigo.erase("cor_giro")
	var s3 := Mistico.from_dict(antigo)
	_checar(s3.sexo == "macho" and not s3.cintilante and s3.cor_giro == 0.0, "save antigo: macho, não Cintilante")
	var antigo_dragao := Mistico.from_dict({"especie": "capilume", "nivel": 5, "iv": {"hp": 1, "atk": 1, "def": 1}})
	_checar(antigo_dragao.sexo == "unico", "save antigo de dragão: versão única")
	var inv := Inventario.new()
	inv.adicionar(Progressao.chave_fragmento("tatuzim"), 100)
	var giro := s.cor_giro
	_checar(Progressao.evoluir(s, inv), "tatuzim evolui")
	_checar(s.especie_id == "tatubrasa" and s.cintilante and s.cor_giro == giro and s.sexo == "femea", "evolução mantém sexo e cor")

	# arte: fêmea usa _femea; Cintilante usa o shader; shader de batalha tem o giro
	var a := ArteCriatura.new()
	a.de_mistico(s)
	root.add_child(a)
	_checar(a.femea and a.cintilante and a.material is ShaderMaterial, "arte Cintilante com material")
	# J1: o giro do Cintilante vem dentro do material de criatura viva
	_checar(String((a.material as ShaderMaterial).shader.resource_path).ends_with("criatura_viva.gdshader") and is_equal_approx(float((a.material as ShaderMaterial).get_shader_parameter("giro")), s.cor_giro), "shader de criatura viva com o giro do Cintilante")
	a.queue_free()
	var mb := EfeitosBatalha.material_dissolver()
	_checar(mb.shader.get_shader_uniform_list().any(func(u): return u.name == "giro"), "dissolver também gira a cor")

	# diário: contadores
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	_checar(j.estabulo[0].sexo in ["macho", "femea"], "inicial com sexo sorteado")
	var cap := Mistico.criar("tatuzim", 5, rng)
	cap.virar_cintilante(rng)
	j.adicionar_mistico(cap, "teste")
	_checar(int(j.diario.cintilantes_capturados.get("tatuzim", 0)) == 1, "contador de Cintilantes capturados")
	var jd := j.to_dict()
	jd.diario.erase("cintilantes_vistos")
	jd.diario.erase("cintilantes_capturados")
	var jv := Jogador.from_dict(jd)
	_checar(jv.diario.has("cintilantes_vistos") and jv.diario.cintilantes_vistos.is_empty(), "save antigo: diário com contadores vazios")

	# área de pedra e terra (regra antiga dos lutadores, mantida para o dono religar)
	_checar(Campanha.area_de_lutadores("reino_pedra", "Pedreira Funda"), "reino de pedra é área de lutador")
	_checar(Campanha.area_de_lutadores("reino_inicial", "Ruínas Antigas") and Campanha.area_de_lutadores("reino_fogo", "Encosta de Cinzas"), "zonas de pedra/terra")
	_checar(not Campanha.area_de_lutadores("reino_floresta", "Bosque Antigo"), "floresta não")
	var lut_sim := 0
	var lut_nao := 0
	for i in 20000:
		var id_s := Campanha.sortear_encontro(["tatuzim"], 20, 0, rng, true)
		var id_n := Campanha.sortear_encontro(["tatuzim"], 20, 0, rng, false)
		if String(Dados.especies[id_s].get("classe", "")) == "lutador":
			lut_sim += 1
		if String(Dados.especies[id_n].get("classe", "")) == "lutador":
			lut_nao += 1
	# Maratona 2: lutadores saíram da natureza (chance_lutador 0), são das escolas e arenas
	_checar(lut_sim == 0 and lut_nao == 0, "sem lutadores na natureza (%d/%d em 20000)" % [lut_sim, lut_nao])

	await _prints(rng)
	if falhas == 0:
		print("CINTILANTES OK")
	quit()


## Prints: comparação de cores, batalha com um Cintilante e a ficha de uma fêmea Cintilante.
func _prints(rng: RandomNumberGenerator) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var linhas := [["tatuzim", "macho"], ["tatuzim", "femea"], ["capilume", "unico"], ["jaguaraz", "unico"]]
	for li in linhas.size():
		for col in 4:
			var m := Mistico.criar(linhas[li][0], 10, rng)
			m.sexo = linhas[li][1]
			if col > 0:
				m.cintilante = true
				m.cor_giro = [0.0, 0.2, 0.5, 0.75][col]
			var a := ArteCriatura.new()
			a.de_mistico(m)
			a.position = Vector2(40 + col * 300, 4 + li * 178)
			a.size = Vector2(220, 150)
			fundo.add_child(a)
			var l := Tema.label("%s%s  %s" % [m.nome, m.marcas(), "normal" if col == 0 else "giro %.2f" % m.cor_giro], 15)
			l.position = a.position + Vector2(10, 150)
			fundo.add_child(l)
	await _print("cintilantes_cores")
	fundo.queue_free()

	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	var t: Array[Mistico] = []
	for id in ["brasalim", "marevoa", "ramagal"]:
		var tm := Mistico.criar(id, 12, rng)
		tm.sortear_sexo(rng)
		t.append(tm)
	var ini := Campanha.criar_selvagem("guarachama", 12, 3, rng)
	ini.sexo = "femea"
	ini.virar_cintilante(rng)
	cena.tela_escolha.hide()
	cena._iniciar(t, ini)
	for i in 20:
		await process_frame
	await _print("cintilante_batalha_entrada")
	for i in 60:
		await process_frame
	await _print("cintilante_batalha")
	cena.queue_free()

	var tc: Control = load("res://scenes/criatura.tscn").instantiate()
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	var pf := Mistico.criar("plumagelo", 20, rng)
	pf.sexo = "femea"
	pf.virar_cintilante(rng)
	j.adicionar_mistico(pf, "Pinheiral Branco")
	tc.jogador = j
	root.add_child(tc)
	await process_frame
	tc.indice = j.estabulo.size() - 1
	tc._atualizar()
	await _print("cintilante_ficha")
	tc.queue_free()


func _print(nome: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
