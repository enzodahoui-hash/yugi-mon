extends SceneTree
## Espíritos (Fase N): espaços por nível, 1 lendário, estrelas, bônus, Poder Espiritual, save, tela.

var falhas := 0


func _checar(c: bool, msg: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", msg)


func _initialize() -> void:
	Dados.garantir()
	Jogador.caminho_save = "user://teste_espiritos.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var j := Jogador.novo("Teste", "agua", rng)
	_checar(Espiritos.lista().size() == 42, "42 espíritos no JSON")
	for e in Espiritos.lista():
		_checar(ResourceLoader.exists("res://arte/criaturas/espirito_%s.png" % e.id), "arte de " + String(e.id))
	_checar(Espiritos.espacos(j) == 0 and Espiritos.verificar_presente(j) == "", "sem espaço e sem presente antes do 15")
	j.dar_xp(999999)
	_checar(j.nivel >= 15, "subiu de nível")
	_checar(j.espiritos.has("gotelim") and "gotelim" in j.espiritos_equipados, "presente do nível 15 é o básico do elemento inicial")
	_checar(not j.avisos.is_empty(), "aviso do presente para o mundo")
	j.nivel = 15
	_checar(Espiritos.espacos(j) == 1, "1 espaço no 15")
	Espiritos.ganhar(j, "forjador")
	_checar(Espiritos.equipar(j, "forjador") != "", "sem espaço livre não equipa")
	j.nivel = 35
	_checar(Espiritos.espacos(j) == 3, "3 espaços no 35")
	_checar(Espiritos.equipar(j, "forjador") == "", "equipa no espaço novo")
	_checar(is_equal_approx(Espiritos.mult(j, "aco"), 1.2), "Forjador +20% Aço")
	Espiritos.ganhar(j, "aurelion")
	_checar("aurelion" in j.espiritos_equipados, "espírito novo entra sozinho no espaço livre")
	j.nivel = 45
	Espiritos.ganhar(j, "maeforja")
	_checar(not "maeforja" in j.espiritos_equipados, "segundo lendário não entra sozinho")
	_checar(Espiritos.equipar(j, "maeforja") == "Só 1 lendário por vez.", "só 1 lendário")
	# bônus de tipo: Gotelim só para criaturas de Água
	var m: Mistico = j.time()[0]
	var b := Espiritos.bonus_criatura(j, m)
	var bp := Espiritos.bonus_poder(j)
	var esperado := 0.15 + bp + (0.08 if "agua" in m.elementos else 0.0)
	_checar(is_equal_approx(float(b.atk), esperado), "bônus de ataque soma Aurélion, tipo e poder (%.3f vs %.3f)" % [b.atk, esperado])
	m.bonus_esp = b
	_checar(m.atk_efetivo() > float(m.atk), "ataque efetivo maior com espírito")
	m.bonus_esp = {}
	# estrelas
	j.inventario.essencia_arcana = 0
	_checar(Espiritos.fortalecer(j, "forjador") != "", "sem essência não fortalece")
	j.inventario.essencia_arcana = 1000
	j.inventario.adicionar("po_espiritual", 500)
	_checar(Espiritos.fortalecer(j, "forjador") == "" and Espiritos.estrelas(j, "forjador") == 2, "fortalece para 2 estrelas")
	_checar(is_equal_approx(Espiritos.mult(j, "aco"), 1.25), "2 estrelas = +25% do valor")
	_checar(j.inventario.essencia_arcana == 990 and j.inventario.quantidade("po_espiritual") == 495, "custo da 2ª estrela 10 + 5")
	for i in 3:
		Espiritos.fortalecer(j, "forjador")
	_checar(Espiritos.estrelas(j, "forjador") == 5 and Espiritos.fortalecer(j, "forjador") != "", "máximo 5 estrelas")
	# duplicata vira pó
	var po0 := j.inventario.quantidade("po_espiritual")
	Espiritos.ganhar(j, "forjador")
	_checar(j.inventario.quantidade("po_espiritual") == po0 + 25, "raro repetido vira 25 de pó")
	# teto
	for id in ["tesoureiro", "lanterneiro"]:
		Espiritos.ganhar(j, id)
	j.nivel = 80
	Espiritos.remover(j, "aurelion")
	Espiritos.equipar(j, "maeforja")
	_checar(Espiritos.mult(j, "aco") <= 5.0, "teto do Aço")
	# poder espiritual: equipado vale o dobro
	var p1 := Espiritos.poder(j)
	Espiritos.remover(j, "maeforja")
	_checar(Espiritos.poder(j) == p1 - 1500, "lendário equipado soma o dobro no Poder")
	# captura e XP
	_checar(Espiritos.bonus(j, "captura") == 0.0, "sem bônus de captura")
	Espiritos.ganhar(j, "olhocacador")
	Espiritos.equipar(j, "olhocacador")
	_checar(is_equal_approx(Espiritos.bonus(j, "captura"), 0.1), "Olho do Caçador +10% captura")
	# save
	j.salvar()
	var k := Jogador.carregar()
	_checar(k.espiritos.size() == j.espiritos.size() and Espiritos.estrelas(k, "forjador") == 5, "save guarda espíritos e estrelas")
	_checar(k.espiritos_equipados == j.espiritos_equipados, "save guarda equipados")
	var velho := j.to_dict()
	velho.erase("espiritos")
	velho.erase("espiritos_equipados")
	var v := Jogador.from_dict(velho)
	_checar(v.espiritos.is_empty() and v.espiritos_equipados.is_empty(), "save antigo abre sem espíritos")
	# tela
	var tela := TelaEspiritos.new()
	tela.jogador = j
	root.add_child(tela)
	await process_frame
	await process_frame
	tela.sel = "umbravel"  # não tem: sombra
	tela._montar()
	await _print("espiritos_sombra")
	tela.sel = "maeforja"
	tela._montar()
	await _print("espiritos_lendario")
	tela.sel = "forjador"
	tela.filtro = "raro"
	tela._montar()
	await _print("espiritos_raros")
	tela.queue_free()
	print("ESPIRITOS OK" if falhas == 0 else "ESPIRITOS FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _print(nome: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
