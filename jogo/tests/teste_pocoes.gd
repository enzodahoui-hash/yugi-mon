extends SceneTree
## Poções do mago (cintilante 1 em 20 e as outras), Orvalho Estelar, o cintilante Prismático e as criaturas
## Extraordinárias. Sem janela, mede as chances; com janela, tira as fotos.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", t)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_pocoes.json"
	Dados.garantir()
	rng.seed = 11
	_regras()
	_chances()
	_marcas()
	if DisplayServer.get_name() != "headless":
		await _fotos()
	print("POCOES OK" if falhas == 0 else "POCOES %d FALHAS" % falhas)
	quit(1 if falhas else 0)


func _mago(n := 30) -> Jogador:
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = n
	return j


func _regras() -> void:
	var j := _mago(12)
	_ok(not Pocoes.liberado(j), "abre no nível 13")
	j.nivel = 13
	_ok(Pocoes.liberado(j), "aberta no 13")
	for id in Pocoes.cfg().ordem:
		_ok(Dados.itens.has(id) and ResourceLoader.exists("res://arte/itens/%s.png" % id), id + " tem item e desenho")
		_ok(id == "pocao_time" or (id in Colecao.INCENSOS and Colecao.dados().efeitos.has(id)), id + " tem relógio")
		for i in j.inventario.itens.keys():
			if Pocoes.receita(id).ingredientes.has(i):
				j.inventario.itens.erase(i)
		_ok(Pocoes.quantas(j, id) == 0 and not Pocoes.fazer(j, id), id + ": sem ingrediente não faz")
		for i in Pocoes.receita(id).ingredientes:
			j.inventario.adicionar(i, int(Pocoes.receita(id).ingredientes[i]) * 2)
		_ok(Pocoes.quantas(j, id) == 2 and Pocoes.fazer(j, id) and Pocoes.quantas(j, id) == 1 and j.inventario.quantidade(id) == 1, id + ": gasta a receita")
	# beber: liga, soma até o teto e desliga sozinha
	_ok(Pocoes.beber(j, "pocao_cintilante") == "" and is_equal_approx(Mistico.piso_cintilante, 0.05), "liga 1 em 20")
	_ok(Pocoes.beber(j, "pocao_cintilante") != "", "sem frasco não bebe")
	j.inventario.adicionar("pocao_cintilante", 5)
	for k in 5:
		Pocoes.beber(j, "pocao_cintilante")
	_ok(is_equal_approx(Colecao.efeito_restante(j, "pocao_cintilante"), 3600.0) and j.inventario.quantidade("pocao_cintilante") == 3, "junta até 60 min e não gasta à toa")
	Colecao.avancar_efeitos(j, 3601.0)
	Pocoes.aplicar(j)
	_ok(Mistico.piso_cintilante == 0.0, "acabou")
	# poção do time
	var m: Mistico = j.time()[0]
	m.hp = 0
	j.inventario.adicionar("pocao_time", 2)
	var n := j.inventario.quantidade("pocao_time")
	_ok(Pocoes.beber(j, "pocao_time") == "" and m.hp == m.hp_max and j.inventario.quantidade("pocao_time") == n - 1, "levanta e cura o time")
	_ok(Pocoes.beber(j, "pocao_time") != "" and j.inventario.quantidade("pocao_time") == n - 1, "time inteiro não gasta")
	# fartura
	var fk := Progressao.chave_fragmento("ventrilho")
	j.efeitos["pocao_fartura"] = 60.0
	var antes := j.inventario.quantidade(fk)
	j.adicionar_mistico(Mistico.criar("ventrilho", 5, rng, {"hp": 5, "atk": 5, "def": 5}))
	_ok(j.inventario.quantidade(fk) - antes == 6 * HoraEspecie.mult_fragmentos("ventrilho"), "fartura dobra os fragmentos")


func _parte(j: Jogador, n: int, teste: Callable) -> float:
	var c := 0
	for i in n:
		var m := Mistico.criar("ventrilho", 10, rng)
		m.sortear_individuo(rng, 0)
		if teste.call(m):
			c += 1
	return c / float(n)


func _chances() -> void:
	var j := _mago()
	Pocoes.aplicar(j)
	var cint := func(m): return m.cintilante
	var prisma := func(m): return m.prismatica()
	var bom := func(m): return mini(m.iv.hp, mini(m.iv.atk, m.iv.def)) >= 12
	var a := _parte(j, 20000, cint)
	j.efeitos = {"pocao_cintilante": 60.0, "pocao_talento": 60.0, "pocao_faro": 60.0, "pocao_desafio": 60.0}
	Pocoes.aplicar(j)
	var b := _parte(j, 20000, cint)
	var p := _parte(j, 40000, prisma)
	var t := _parte(j, 6000, bom)
	print("cintilante: %.2f%% sem poção, %.2f%% com (alvo 5%%); prismática com poção %.2f%%; IV alto %.1f%%" % [a * 100, b * 100, p * 100, t * 100])
	_ok(a < 0.025 and b > 0.044 and b < 0.057, "1 em 20 com a poção")
	_ok(p > 0.003 and p < 0.008, "1 em 10 cintilantes é prismática")
	_ok(t > 0.3 and t < 0.38, "1 em 3 com IV alto")
	var alfas := 0
	for i in 8000:
		alfas += 1 if Alfa.sortear(j, rng) else 0
	_ok(absf(alfas / 8000.0 - 0.25) < 0.025, "1 em 4 é Alfa")
	var mapa := Mapa.carregar("reino_floresta")
	var area: Array = []
	for z in mapa.zonas:
		for e in z.get("especies", []):
			if not e in area:
				area.append(e)
	var raras := func() -> float:
		var c := 0
		for i in 8000:
			if Dados.especies[Campanha.sortear_especie(area, 40, 0, rng)].raridade in ["rara", "epica"]:
				c += 1
		return c / 8000.0
	var com: float = raras.call()
	j.efeitos.clear()
	Pocoes.aplicar(j)
	var sem: float = raras.call()
	print("raras e super raras na floresta: %.0f%% sem, %.0f%% com o Faro" % [sem * 100, com * 100])
	_ok(com > sem * 1.6, "o Faro traz raras")
	var o := 0
	for i in 4000:
		o += Pocoes.achar_orvalho(j, "alfa", rng)
	_ok(absf(o / 4000.0 - 0.3) < 0.03, "Orvalho dos Alfas")


func _cria(id: String, iv: Array, cint := false, giro := 0.5, tam := 1.0) -> Mistico:
	var m := Mistico.criar(id, 40, rng, {"atk": iv[0], "def": iv[1], "hp": iv[2]})
	m.cintilante = cint
	m.cor_giro = giro if cint else 0.0
	var e: Dictionary = Dados.especies[id]
	m.peso_kg = float(e.peso_kg) * tam * tam
	m.altura_m = float(e.altura_m) * tam
	return m


func _marcas() -> void:
	var comum := _cria("ventrilho", [5, 5, 5])
	_ok(Extraordinaria.marcas(comum).is_empty() and Extraordinaria.um_em(comum) == 1, "comum não tem marca")
	var c := _cria("ventrilho", [5, 5, 5], true)
	_ok(Extraordinaria.nome(c) == "" and Extraordinaria.um_em(c) == 100, "só cintilante: 1 em 100")
	var x := _cria("ventrilho", [15, 15, 15], true)
	_ok(Extraordinaria.nome(x) == "Extraordinária" and Extraordinaria.um_em(x) == 409600, "cintilante e perfeita: 1 em 409.600")
	var u := _cria("slumbrax", [15, 15, 15], true, 1.4)
	_ok(u.prismatica() and Extraordinaria.nome(u) == "Única", "prismática, perfeita e lendária")
	_ok(Extraordinaria.tamanho(_cria("ventrilho", [5, 5, 5], false, 0, 1.25)) == "Gigante" and Extraordinaria.tamanho(_cria("ventrilho", [5, 5, 5], false, 0, 0.8)) == "Miúda", "tamanhos")
	for par in [[100, "1 em 100"], [4500, "1 em 4.500"], [409600, "1 em 410 mil"], [1500000, "1 em 1,5 milhão"], [450560000, "1 em 450,6 milhões"], [3000000000, "1 em 3 bilhões"]]:
		_ok(Extraordinaria.texto_um_em(par[0]) == par[1], "%s virou %s" % [par[1], Extraordinaria.texto_um_em(par[0])])
	# a chegada conta, avisa e dá Orvalho; o save guarda a cor viva
	var j := _mago()
	j.avisos.clear()
	var antes := j.inventario.quantidade(Pocoes.ORVALHO)
	j.adicionar_mistico(u)
	_ok(int(j.diario.get("extraordinarias", 0)) == 1 and int(j.diario.get("prismaticas", 0)) == 1, "contou")
	_ok(j.inventario.quantidade(Pocoes.ORVALHO) == antes + 2, "cintilante dá 2 de Orvalho")
	_ok(j.avisos.any(func(a): return a is Dictionary and String(a.get("recompensa", ["", ""])[1]) == "ÚNICA!"), "letreiro")
	var v := Mistico.from_dict(JSON.parse_string(JSON.stringify(u.to_dict())))
	_ok(v.prismatica(), "o save guarda")
	print("única: ", Extraordinaria.texto_um_em(Extraordinaria.um_em(u)), " · ", j.avisos.back())


func _foto(n: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("res://prints/%s.png" % n)


func _fotos() -> void:
	var j := _mago(30)
	j.inventario.adicionar("orvalho_estelar", 7)
	j.inventario.adicionar("flor_visao", 4)
	j.inventario.adicionar("erva_cura", 23)
	var t := TelaPocoes.new()
	t.jogador = j
	root.add_child(t)
	await _foto("pocoes_tela")
	t.botoes.pocao_cintilante.fazer.pressed.emit()
	t.botoes.pocao_cintilante.beber.pressed.emit()
	_ok(Colecao.efeito_ativo(j, "pocao_cintilante"), "preparou e bebeu pela tela")
	await _foto("pocoes_valendo")
	t.queue_free()
	Colecao.avancar_efeitos(j, 9999.0)
	Pocoes.aplicar(j)
	var f := ColorRect.new()
	f.color = Color("#2a2140")
	f.size = Vector2(1280, 720)
	root.add_child(f)
	for i in 4:
		for k in 2:
			var a := ArteCriatura.new()
			a.de_mistico(_cria(["slumbrax", "jaguaraz"][k], [9, 9, 9], i > 0, [0.0, 0.5, 1.2, 1.7][i]))
			a.position = Vector2(20 + i * 312, 20 + k * 350)
			a.size = Vector2(300, 320)
			f.add_child(a)
	await create_timer(1.0).timeout
	await _foto("pocoes_prismatica")
	f.queue_free()
