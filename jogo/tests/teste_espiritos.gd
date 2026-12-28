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
	# repetido fica guardado para a Fusão; desfazer dá Pó
	var po0 := j.inventario.quantidade("po_espiritual")
	Espiritos.ganhar(j, "forjador")
	_checar(Espiritos.copias(j, "forjador") == 1 and j.inventario.quantidade("po_espiritual") == po0, "raro repetido vira cópia, não Pó")
	_checar(Espiritos.desfazer(j, ["forjador"]) == 12 and Espiritos.copias(j, "forjador") == 0 and j.inventario.quantidade("po_espiritual") == po0 + 12, "desfazer um raro dá 12 de Pó")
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
	# relíquias
	_checar(Reliquias.cfg().pecas.size() == 24, "24 relíquias")
	for id in Reliquias.cfg().pecas:
		_checar(ResourceLoader.exists("res://arte/itens/rel_%s.png" % id), "ícone de " + id)
	_checar(Reliquias.encaixes(j, "gotelim").size() == 1, "incomum tem 1 encaixe")
	_checar(Reliquias.encaixes(j, "aurelion").size() == 3, "lendário tem 3 encaixes")
	var enc_f := Reliquias.encaixes(j, "forjador")
	_checar(enc_f.size() == 2 and enc_f[1].aberto, "raro 5★ tem os 2 encaixes abertos")
	j.espiritos["corujasabia"] = {"estrelas": 1, "reliquias": []}
	_checar(not Reliquias.encaixes(j, "corujasabia")[1].aberto, "2º encaixe do raro fecha antes de 3★")
	Reliquias.ganhar(j, "amuleto_minerador", "comum")
	Reliquias.ganhar(j, "selo_capataz", "rara")
	Reliquias.ganhar(j, "amuleto_brasa", "epica")
	var u1 := String(j.reliquias[0].uid)
	var u2 := String(j.reliquias[1].uid)
	var u3 := String(j.reliquias[2].uid)
	_checar(u1 != u2 and u2 != u3, "uids diferentes")
	var aco_antes := Espiritos.bonus(j, "aco")
	_checar(Reliquias.por(j, "forjador", 0, u1) == "", "põe amuleto no encaixe 1")
	_checar(Reliquias.por(j, "forjador", 1, u3) != "", "não repete amuleto no mesmo espírito")
	_checar(Reliquias.por(j, "forjador", 1, u2) == "", "põe selo no encaixe 2")
	_checar(Reliquias.conjuntos_ativos(j, "forjador") == ["forja"], "conjunto Forja ativo com 2 peças")
	_checar(Espiritos.bonus(j, "aco") >= minf(5.0, aco_antes + 0.06 + 0.15) - 0.0001 or Espiritos.bonus(j, "aco") == 4.0, "selo e conjunto somam Aço")
	var bf := Reliquias.bonus_espirito(j, "forjador")
	_checar(is_equal_approx(float(bf.atk), 0.02) and is_equal_approx(float(bf.aco), 0.06 + 0.15), "bônus das relíquias do Forjador")
	# nível
	j.inventario.aco_negro = 100000
	var r1 := Reliquias.buscar(j, u1)
	_checar(Reliquias.custo_nivel(r1) == 1000, "nível 2 da comum custa 1.000")
	_checar(Reliquias.fortalecer(j, u1) == "" and int(r1.nivel) == 2 and is_equal_approx(Reliquias.valor(r1), 0.022), "nível 2 = +10% do valor")
	var lend := {"uid": "x", "id": "anel_rede", "raridade": "lendaria", "nivel": 1}
	var tot := 0
	while Reliquias.custo_nivel(lend) > 0:
		tot += Reliquias.custo_nivel(lend)
		lend.nivel = int(lend.nivel) + 1
	_checar(tot == 108000, "lendária até o nível 10 custa 108.000 de Aço (%d)" % tot)
	# trocar destrói, tirar devolve
	Reliquias.ganhar(j, "amuleto_geada", "comum")
	var u4 := String(j.reliquias[-1].uid)
	_checar(Reliquias.por(j, "forjador", 0, u4) == "" and Reliquias.buscar(j, u1).is_empty(), "pôr por cima destrói a antiga")
	var aco0 := j.inventario.aco_negro
	_checar(Reliquias.tirar(j, "forjador", 0) == "" and j.inventario.aco_negro == aco0 - 3000 and not Reliquias.buscar(j, u4).is_empty(), "Pinça tira inteira por 3.000 Aço")
	_checar(Reliquias.desmontar(j, u2) != "" and not Reliquias.buscar(j, u2).is_empty(), "não desmonta presa")
	var po1 := j.inventario.quantidade("po_espiritual")
	Reliquias.desmontar(j, u3)
	_checar(j.inventario.quantidade("po_espiritual") == po1 + 8 and Reliquias.buscar(j, u3).is_empty(), "desmontar épica dá 8 de pó")
	# drop
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 3
	var n0 := j.reliquias.size()
	Reliquias.tentar_drop(j, 1.0, rng2, "brasa", "raid5")
	_checar(j.reliquias.size() == n0 + 1 and String(Reliquias.peca(j.reliquias[-1].id).conjunto) == "brasa" and String(j.reliquias[-1].raridade) != "comum", "drop de raid 5★ do conjunto certo, nunca comum")
	# save
	j.salvar()
	var k := Jogador.carregar()
	_checar(k.espiritos.size() == j.espiritos.size() and Espiritos.estrelas(k, "forjador") == 5, "save guarda espíritos e estrelas")
	_checar(k.espiritos_equipados == j.espiritos_equipados, "save guarda equipados")
	_checar(k.reliquias.size() == j.reliquias.size() and Reliquias.no_encaixe(k, "forjador", 1) == u2, "save guarda relíquias e encaixes")
	var velho := j.to_dict()
	velho.erase("espiritos")
	velho.erase("espiritos_equipados")
	var v := Jogador.from_dict(velho)
	_checar(v.espiritos.is_empty() and v.espiritos_equipados.is_empty(), "save antigo abre sem espíritos")
	# tela
	var tela := TelaEspiritos.new()
	tela.jogador = j
	tela.theme = Tema.obter()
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
	tela.sel = "aurelion"
	tela.filtro = ""
	tela._montar()
	await _print("espiritos_subir_estrela")
	tela.sel = "forjador"
	tela.encaixe = 0
	tela.aba = "reliquias"
	tela._montar()
	await _print("espiritos_reliquias")
	await _toques()
	tela.queue_free()
	print("ESPIRITOS OK" if falhas == 0 else "ESPIRITOS FALHOU (%d)" % falhas)
	quit(1 if falhas > 0 else 0)


func _achar(t: Control, chave: String, valor: Variant) -> Button:
	for b in t.find_children("*", "Button", true, false):
		if b.has_meta(chave) and b.get_meta(chave) == valor and not _saindo(b):
			return b
	return null


## O botão está num painel que já foi mandado embora (a tela remontou)?
func _saindo(b: Node) -> bool:
	var n := b
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


## A tela inteira só pelos toques: aba, encaixe, pôr, trocar (2 toques), nível, tirar e desmontar.
func _toques() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Toques", "fogo", rng)
	j.nivel = 60
	j.inventario.aco_negro = 50000
	for id in ["forjador", "aurelion", "fagulhim", "gotelim", "brotelim"]:
		Espiritos.ganhar(j, id)
	j.espiritos["forjador"]["estrelas"] = 3
	j.espiritos_equipados = ["forjador", "fagulhim"]
	Reliquias.ganhar(j, "amuleto_brasa", "rara")
	var a := String(j.reliquias[-1].uid)
	Reliquias.ganhar(j, "amuleto_concha", "comum")
	var b := String(j.reliquias[-1].uid)
	Reliquias.ganhar(j, "cristal_igneo", "epica")
	var c := String(j.reliquias[-1].uid)
	for i in 3:
		Reliquias.ganhar(j, "anel_magma", "comum")
	for r in ["selo_perola", "anel_raiz", "cristal_abissal", "selo_fogofatuo"]:
		Reliquias.ganhar(j, r, ["comum", "rara", "epica", "lendaria"][r.length() % 4])
	var t := TelaEspiritos.new()
	t.jogador = j
	t.theme = Tema.obter()
	root.add_child(t)
	await process_frame
	await _print("espiritos_colecao")
	_achar(t, "aba", "reliquias").pressed.emit()
	_checar(t.sel == "forjador" and t.encaixe == 0, "abre no primeiro encaixe livre")
	_achar(t, "reliquia", a).pressed.emit()
	t.btn_rel.por.pressed.emit()
	_checar(Reliquias.no_encaixe(j, "forjador", 0) == a, "Pôr no encaixe prende a escolhida")
	_achar(t, "encaixe", 1).pressed.emit()
	_achar(t, "reliquia", b).pressed.emit()
	_checar(t.btn_rel.por.disabled, "o segundo amuleto não entra")
	_achar(t, "reliquia", c).pressed.emit()
	await _print("espiritos_reliquias_bolsa")
	t.btn_rel.por.pressed.emit()
	_checar(Reliquias.conjuntos_ativos(j, "forjador") == ["brasa"], "duas da Brasa fecham o conjunto")
	_achar(t, "encaixe", 0).pressed.emit()
	_achar(t, "reliquia", b).pressed.emit()
	t.btn_rel.por.pressed.emit()
	_checar(Reliquias.no_encaixe(j, "forjador", 0) == a, "a troca pede o segundo toque")
	await _print("espiritos_reliquias_trocar")
	t.btn_rel.por.pressed.emit()
	_checar(Reliquias.no_encaixe(j, "forjador", 0) == b and Reliquias.buscar(j, a).is_empty(), "no segundo toque troca")
	t.btn_rel.nivel_preso.pressed.emit()
	_checar(int(Reliquias.buscar(j, b).nivel) == 2, "sobe o nível da que está presa")
	t.btn_rel.tirar.pressed.emit()
	_checar(Reliquias.no_encaixe(j, "forjador", 0) == "" and not Reliquias.buscar(j, b).is_empty(), "Tirar devolve à bolsa")
	_achar(t, "reliquia", b).pressed.emit()
	t.btn_rel.desmontar.pressed.emit()
	_checar(not Reliquias.buscar(j, b).is_empty(), "a de nível 2 pede o segundo toque")
	t.btn_rel.desmontar.pressed.emit()
	_checar(Reliquias.buscar(j, b).is_empty(), "e desmonta no segundo")
	_achar(t, "filtro", "Anéis").pressed.emit()
	_checar(_achar(t, "reliquia", Reliquias.buscar(j, t.rel).uid) != null and String(Reliquias.peca(Reliquias.buscar(j, t.rel).id).peca) == "anel", "o filtro mostra só anéis")
	_achar(t, "aba", "espiritos").pressed.emit()
	_achar(t, "filtro", "Só os meus").pressed.emit()
	_checar(_achar(t, "espirito", "umbravel") == null and _achar(t, "espirito", "aurelion") != null, "Só os meus esconde os que faltam")
	t.queue_free()


func _print(nome: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
