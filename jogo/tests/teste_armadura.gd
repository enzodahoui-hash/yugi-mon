extends SceneTree
## Armadura do mago (E1 a E6, E8 a E10): peças, reforço sem quebrar, passar o reforço, conjunto de reino, linhas
## extras, quedas de cada atividade, três conjuntos salvos, Poder do Mago, carta do cajado, save, telas, e a garantia
## de que nada disso entra em duelo contra mago.

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"
var rng := RandomNumberGenerator.new()


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _novo(nivel := 34) -> Jogador:
	var j := Jogador.novo("Teste", "agua", rng)
	j.nivel = nivel
	j.estabulo.clear()
	j.time_ids.clear()
	for id in ["brasalim", "marevoa", "tatuzim"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		j.estabulo.append(m)
		j.time_ids.append(m.uid)
	return j


func _conjunto(j: Jogador, conj: String, rar: String, nv := 0) -> Array:
	var r: Array = []
	for s in Armadura.ORDEM:
		var p := Armadura.ganhar(j, s, rar, conj, rng)
		p.nv = nv
		Armadura.vestir(j, int(p.uid))
		r.append(p)
	return r


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_armadura.json"
	Config.caminho = "user://teste_armadura.cfg"
	Festas.desligada = true
	Dados.garantir()
	rng.seed = 21
	await process_frame
	_pecas()
	_reforco()
	_passar_e_linhas()
	_quedas()
	_salvos_e_poder()
	_cartas()
	_album()
	await _duelo_sem_armadura()
	await _mundo()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogador.caminho_save))
	print("teste_armadura: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)


func _pecas() -> void:
	var j := _novo()
	var fogo: Mistico = j.estabulo[0]
	var agua: Mistico = j.estabulo[1]
	var antes := Espiritos.bonus_criatura(j, fogo)
	_ok(Armadura.no_corpo(j).is_empty() and Armadura.bonus(j, "captura") == 0.0, "começa sem armadura")
	for s in Armadura.ORDEM:
		for c in Armadura.cfg().conjuntos:
			_ok(ResourceLoader.exists("res://arte/itens/%s.png" % Armadura.icone(s, c)), "ícone %s %s" % [s, c])
	var l := _conjunto(j, "fogo", "lendaria", 10)
	for p in l:
		p.linhas = []
	_ok(l.size() == 5 and Armadura.no_corpo(j).size() == 5, "veste as cinco")
	var b := Armadura.bonus_luta(j, ["fogo"])
	print("  cinco lendárias +10 de fogo: ataque +%.1f%%, defesa +%.1f%%, vida +%.1f%%" % [b.atk * 100, b.def * 100, b.hp * 100])
	_ok([b.atk, b.def, b.hp].all(func(v): return v > 0.06 and v <= 0.1001), "a armadura no máximo para em +10%")
	_ok(Armadura.bonus_luta(j, ["agua"]).atk < b.atk, "o conjunto só ajuda o tipo dele")
	var dep := Espiritos.bonus_criatura(j, fogo)
	_ok(is_equal_approx(dep.atk - antes.atk, b.atk) and is_equal_approx(dep.hp - antes.hp, b.hp), "o bônus chega na criatura")
	_ok(Espiritos.bonus_criatura(j, agua).atk < dep.atk, "criatura de outro reino ganha menos")
	_ok(Captura.bonus_do_mago(j) >= 0.11 and Armadura.percepcao(j) > int(j.atributos.percepcao), "o chapéu ajuda a captura e os encontros")
	_ok(is_equal_approx(Armadura.bonus(j, "aco"), 0.16), "as luvas rendem +16%% de Aço: %f" % Armadura.bonus(j, "aco"))
	var v1 := Oficina.mult_velocidade(j)
	var o := {"falta": 1000.0, "total": 1000.0, "inc": "fixa"}
	var p1 := Ovos.passos(j, o, "fixa")
	Armadura.tirar(j, "botas")
	_ok(v1 > Oficina.mult_velocidade(j) and v1 / Oficina.mult_velocidade(j) < 1.07 and p1 < Ovos.passos(j, o, "fixa"), "as botas andam um pouco mais e chocam antes")
	_ok(int(Armadura.contagem(j).fogo) == 4 and Armadura.bonus_luta(j, ["fogo"]).def < b.def, "com quatro peças some o bônus de defesa")
	# o save guarda tudo
	var k: Jogador = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Armadura.no_corpo(k).size() == 4 and is_equal_approx(Armadura.bonus(k, "captura"), Armadura.bonus(j, "captura")), "o save guarda a armadura")
	_ok(Armadura.buscar(k, int(l[0].uid)).conj == "fogo", "acha a peça depois do save")
	# mochila cheia: a comum mais fraca vira pó
	var po := j.inventario.quantidade("po_espiritual")
	for i in 70:
		Armadura.ganhar(j, "luvas", "comum", "agua", rng)
	_ok(Armadura.pecas(j).size() == int(Armadura.cfg().mochila) and j.inventario.quantidade("po_espiritual") > po and Armadura.no_corpo(j).size() == 4, "a mochila cheia desmonta as fracas sozinha")


func _reforco() -> void:
	var j := _novo()
	var p := Armadura.ganhar(j, "cajado", "rara", "fogo", rng)
	Armadura.vestir(j, int(p.uid))
	j.inventario.aco_negro = 0
	_ok(Armadura.motivo_reforco(j, p).contains("Forja"), "reforçar precisa da Forja da casa")
	j.oficina.append(String(Forja.fornalha(0).no))
	_ok(Forja.aberta(j, 0) and Armadura.motivo_reforco(j, p).contains("Aço"), "e de Aço")
	j.inventario.aco_negro = 100000000
	j.inventario.adicionar("fragmento_minerio", 100000)
	var falhou_cedo := 0
	var gasto := {}
	var pior := 0
	for vez in 200:
		p.nv = 0
		p.falhas = 0
		var antes := j.inventario.aco_negro
		var seguidas := 0
		while int(p.nv) < 10:
			var nv := int(p.nv)
			var r := Armadura.reforcar(j, int(p.uid), rng)
			_ok(r.ok, "tenta")
			if r.subiu:
				seguidas = 0
			else:
				seguidas += 1
				pior = maxi(pior, seguidas)
				_ok(int(p.nv) == nv, "a falha não tira nível")
				if nv < 5:
					falhou_cedo += 1
			if int(p.nv) == 7 and r.subiu:
				gasto[7] = int(gasto.get(7, 0)) + antes - j.inventario.aco_negro
		gasto[10] = int(gasto.get(10, 0)) + antes - j.inventario.aco_negro
	print("  reforço de uma peça rara: até o +7 custa %s de Aço em média, até o +10 %s; pior sequência de falhas %d" % [Rotina.milhar(gasto[7] / 200), Rotina.milhar(gasto[10] / 200), pior])
	_ok(falhou_cedo == 0, "do +1 ao +5 nunca falha")
	_ok(pior <= 9, "a chance cresce até garantir")
	_ok(AuraMago.grau(j) == 3 and Armadura.reforcar(j, int(p.uid), rng).ok == false, "no +10 a aura está no máximo e não reforça mais")
	p.nv = 6
	_ok(AuraMago.grau(j) == 0, "no +6 ainda não tem aura")
	p.nv = 7
	_ok(AuraMago.grau(j) == 1, "o +7 acende a aura")


func _passar_e_linhas() -> void:
	var j := _novo()
	j.inventario.aco_negro = 10000000
	var a := Armadura.ganhar(j, "manto", "comum", "agua", rng)
	var b := Armadura.ganhar(j, "manto", "lendaria", "neve", rng)
	var c := Armadura.ganhar(j, "luvas", "rara", "neve", rng)
	a.nv = 7
	_ok(a.linhas.is_empty() and b.linhas.size() == 3 and c.linhas.size() == 1, "linhas extras: 0, 3 e 1")
	_ok(b.linhas.map(func(l): return l[0]).size() == 3 and b.linhas[0][0] != b.linhas[1][0] and b.linhas[1][0] != b.linhas[2][0] and b.linhas[0][0] != b.linhas[2][0], "sem linha repetida")
	_ok(Armadura.passar(j, int(a.uid), int(c.uid)) != "" and int(a.nv) == 7, "manto não passa para luva")
	_ok(Armadura.doadora(j, b) == a, "acha quem pode passar o reforço")
	var custo := Armadura.custo_passar(a, b)
	var antes := j.inventario.aco_negro
	_ok(Armadura.passar(j, int(a.uid), int(b.uid)) == "" and int(a.nv) == 0 and int(b.nv) == 7 and antes - j.inventario.aco_negro == custo, "o reforço passa inteiro, pagando Aço")
	print("  passar +7 de comum para lendária: %s de Aço" % Rotina.milhar(custo))
	_ok(custo > 10000, "passar não sai de graça")
	var po := j.inventario.quantidade("po_espiritual")
	_ok(Armadura.sortear_de_novo(j, int(b.uid), 0, rng) != "" or po >= 20, "sortear pede Pó")
	j.inventario.adicionar("po_espiritual", 1000)
	for i in 30:
		_ok(Armadura.sortear_de_novo(j, int(b.uid), 1, rng) == "" and b.linhas.size() == 3 and b.linhas[1][0] not in [b.linhas[0][0], b.linhas[2][0]], "a linha nova não repete as outras")
	Armadura.vestir(j, int(b.uid))
	_ok(not Armadura.desmontar(j, int(b.uid)) and Armadura.desmontar(j, int(c.uid)), "peça em conjunto salvo não é desmontada")
	# não dá para lucrar: reforçar, passar e desmontar
	for r in Armadura.RARIDADES:
		for r2 in Armadura.RARIDADES:
			for n in range(1, 11):
				var d := {"peca": "manto", "conj": "neve", "rar": r, "nv": n, "linhas": [], "uid": 1, "falhas": 0}
				var e := {"peca": "manto", "conj": "neve", "rar": r2, "nv": 0, "linhas": [], "uid": 2, "falhas": 0}
				var pago := 0
				for k in n:
					pago += Armadura._aco_do(d, k)
				pago += Armadura.custo_passar(d, e)
				e.nv = n
				_ok(int(Armadura.devolve(e).aco) < pago, "desmontar devolve menos do que custou (%s para %s +%d)" % [r, r2, n])


func _quedas() -> void:
	var j := _novo()
	var baixo := _novo(10)
	for x in [["raid", "cajado"], ["ginasio", "manto"], ["mina", "luvas"], ["invasao", "botas"], ["cerco", "chapeu"], ["torre", "chapeu"]]:
		var n := 0
		for i in 4000:
			var id := Armadura.sortear_queda(j, x[0], "fogo", rng, 2)
			if id != "":
				n += 1
				var d := Armadura.do_item(id)
				_ok(d.peca == x[1] and d.conj == "fogo", "%s solta %s: %s" % [x[0], x[1], id])
			_ok(Armadura.sortear_queda(baixo, x[0], "fogo", rng, 2) == "", "antes do nível 17 não cai")
		print("  %s: %s em %.1f%% das vezes" % [x[0], x[1], n / 40.0])
		_ok(n > 0, "%s solta alguma" % x[0])
	_ok(Armadura.sortear_queda(j, "torre", "", rng, 0, true) != "" and Armadura.sortear_queda(j, "cerco", "agua", rng, 0, true) != "", "o chefe e o castelo sempre soltam")
	_ok(Armadura.conj_do_tipo("dragao", rng) == "fogo" and Armadura.conj_do_tipo("metal", rng) == "pedra", "dragão e metal têm reino")
	var id := Armadura.item("botas", "epica", "vento")
	Rotina.dar(j, id, 1)
	_ok(Armadura.pecas(j).size() == 1 and Armadura.pecas(j)[0].linhas.size() == 2 and Rotina.nome_item(id) == "Botas da Ventania" and ColunaLuz.raridade(id) == "epica", "o prêmio vira peça, com nome e luz")
	var antes := PremioRaid.retrato(j)
	Armadura.ganhar(j, "botas", "comum", "vento", rng)
	_ok(PremioRaid.ganhos(antes, PremioRaid.retrato(j)).any(func(x): return x[0] == "armadura_botas_comum_vento"), "a peça comum aparece no painel de prêmios")


func _salvos_e_poder() -> void:
	var j := _novo()
	for id in Espiritos.lista().slice(0, 6).map(func(e): return String(e.id)):
		j.espiritos[id] = {"estrelas": 1, "reliquias": []}
	var fraca := Armadura.ganhar(j, "luvas", "comum", "pedra", rng)
	var forte := Armadura.ganhar(j, "luvas", "epica", "pedra", rng)
	var cj := Armadura.ganhar(j, "cajado", "rara", "fogo", rng)
	var p0 := PoderMago.total(j)
	Armadura.vestir(j, int(fraca.uid))
	Armadura.vestir(j, int(cj.uid))
	_ok(PoderMago.total(j) > p0, "vestir sobe o Poder do Mago")
	_ok(Armadura.melhor_solta(j, "luvas") == forte and PoderMago.facil(j).any(func(x): return x.acao == "armadura"), "avisa da peça melhor")
	_ok(ProximoPasso.lista(j, 0).any(func(x): return x.id == "armadura"), "o próximo passo também avisa")
	_ok(Armadura.usar_salvo(j, 2) and int(Espiritos.decks(j).ativo) == 1 and int(Armadura.vestidas(j).luvas) == int(forte.uid), "Mina: veste as melhores luvas e troca os espíritos")
	_ok(Armadura.usar_salvo(j, 1) and int(Armadura.vestidas(j).luvas) == int(fraca.uid) and int(Espiritos.decks(j).ativo) == 0, "Luta: volta o que estava salvo")
	_ok(not Armadura.usar_salvo(j, 1), "tocar no mesmo não faz nada")
	Armadura.montar(j)
	_ok(int(Armadura.vestidas(j).luvas) == int(forte.uid) and Armadura.em_uso(j, int(forte.uid)), "vestir as melhores")
	_ok(Armadura.fracas(j).has(fraca) and not Armadura.fracas(j).has(forte), "a fraca pode ser desmontada")
	_ok(PoderMago.facil(j).size() <= 3 and PoderMago.partes(j).size() == 7, "a lista é curta")


func _cartas() -> void:
	var j := _novo()
	var ids: Array = Dados.cartas_do_deck()
	_ok(not ids.any(func(c): return String(c).begins_with("cajado_")) and Armadura.cfg().cartas.size() == 14, "a carta do cajado não vem em envelope")
	for i in 80:
		_ok(not j.abrir_envelope(false).begins_with("cajado_"), "envelope não dá carta de cajado")
	for conj in Armadura.cfg().conjuntos:
		for rar in ["comum", "rara", "epica", "lendaria"]:
			var p := {"peca": "cajado", "conj": conj, "rar": rar}
			_ok((Armadura.carta_de(p) != "") == (rar in ["epica", "lendaria"]), "só épico e lendário têm carta")
			if Armadura.carta_de(p) != "":
				var c: Dictionary = Dados.cartas[Armadura.carta_de(p)]
				_ok(ResourceLoader.exists("res://arte/cartas/%s.png" % c.arte), "a carta tem arte")
				var time: Array[Mistico] = [Mistico.criar("tatuzim", 30, rng)]
				var b := Batalha.new(time, Mistico.criar("marevoa", 30, rng), ["furia_arcana", "maldicao"], 3)
				var a := Armadura.ganhar(j, "cajado", rar, conj, rng)
				Armadura.vestir(j, int(a.uid))
				Armadura.aplicar_batalha(j, b)
				b.comecar()
				_ok(b.carta_atual == Armadura.carta_de(p) and b.deck.size() == 2, "a carta do cajado é a primeira da luta")
				b.usar_carta()
				_ok(b.carta_atual != Armadura.carta_de(p) and not b.deck.has(Armadura.carta_de(p)), "e só sai uma vez")


## E11: o álbum lembra de tudo, dá título e moldura, e não dá força.
func _album() -> void:
	var j := _novo()
	_ok(Conquistas.titulos(j).is_empty() and AlbumArmadura.arte_moldura(j) == "" and AlbumArmadura.total() == 35, "começa sem nada")
	# save de antes do álbum: as peças que já tinha entram
	var p := Armadura.ganhar(j, "botas", "rara", "neve", rng)
	Armadura.estado(j).erase("album")
	_ok(AlbumArmadura.tem(j, "botas", "neve", "rara") and not AlbumArmadura.tem(j, "botas", "neve", "epica") and AlbumArmadura.achadas(j) == 1, "save antigo já entra com as peças que tem")
	Armadura.desmontar(j, int(p.uid))
	_ok(Armadura.pecas(j).is_empty() and AlbumArmadura.achadas(j) == 1, "desmontar não tira do álbum")
	var antes := j.avisos.size()
	for s in Armadura.ORDEM:
		_ok(Conquistas.titulos(j).is_empty(), "título só com as cinco")
		Armadura.ganhar(j, s, "comum", "fogo", rng)
	_ok(Conquistas.titulos(j).any(func(t): return t.id == "album:fogo" and t.texto == "Mago da Fornalha") and j.avisos.size() == antes + 1, "reino completo: título e um aviso")
	for s in ["chapeu", "manto", "luvas", "botas"]:
		Armadura.ganhar(j, s, "comum", "agua", rng)
	Armadura.montar(j)
	_ok(ProximoPasso.lista(j, 0).any(func(x): return x.id == "album" and String(x.texto).contains("Cajado da Maré Alta")), "o próximo passo diz a peça que falta")
	for s in ["chapeu", "manto", "luvas", "botas"]:
		AlbumArmadura.estado(j).erase(s + "_agua")
	antes = j.avisos.size()
	Armadura.ganhar(j, "botas", "comum", "fogo", rng)
	_ok(j.avisos.size() == antes and AlbumArmadura.achadas(j) == 6, "peça repetida não avisa de novo")
	j.titulo_ativo = "album:fogo"
	_ok(Conquistas.titulo(j) == "Mago da Fornalha", "o título funciona")
	for c in Armadura.cfg().conjuntos:
		for s in Armadura.ORDEM:
			Armadura.ganhar(j, s, "comum", c, rng)
	_ok(AlbumArmadura.achadas(j) == 35 and AlbumArmadura.molduras(j).map(func(m): return m.id) == ["album_ferro", "album_prata", "album_ouro"], "35 peças: três molduras")
	_ok(AlbumArmadura.arte_moldura(j).ends_with("album_ouro.png") and Conquistas.titulos(j).any(func(t): return t.texto == "Guardião do Arsenal"), "a melhor aparece sozinha, e o título do álbum inteiro")
	AlbumArmadura.escolher_moldura(j, "album_ferro")
	_ok(AlbumArmadura.usando(j, "album_ferro") and not AlbumArmadura.usando(j, "album_ouro"), "dá para escolher outra")
	AlbumArmadura.escolher_moldura(j, "nenhuma")
	_ok(AlbumArmadura.arte_moldura(j) == "" and AlbumArmadura.usando(j, "nenhuma"), "ou nenhuma")
	for c in Armadura.cfg().conjuntos:
		for s in Armadura.ORDEM:
			Armadura.ganhar(j, s, "lendaria", c, rng)
	_ok(AlbumArmadura.molduras(j).size() == 4, "todas lendárias: a Moldura Arcana")
	for m in AlbumArmadura.cfg().molduras:
		_ok(ResourceLoader.exists("res://arte/ui/moldura_album_%s.png" % m.id), "arte da " + String(m.nome))
	var k: Jogador = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(AlbumArmadura.achadas(k, "lendaria") == 35 and AlbumArmadura.usando(k, "nenhuma") and Conquistas.titulo(k) == "Mago da Fornalha", "o save guarda")
	# nada de força: tirando as peças, sobra zero
	for s in Armadura.ORDEM:
		Armadura.tirar(k, s)
	_ok(Armadura.bonus(k, "captura") == 0.0 and Armadura.bonus_luta(k, ["fogo"]).atk == 0.0 and PoderMago.partes(k).any(func(x): return x[0] == "Armadura" and int(x[1]) == 0), "o álbum não dá força nenhuma")


func _duelo_sem_armadura() -> void:
	var j := _novo()
	_conjunto(j, "fogo", "lendaria", 10)
	var t := TelaEstrategica.new()
	t.jogador = j
	var time: Array[Mistico] = []
	time.assign(j.time())
	t.time_jogador = time
	var ini: Array[Mistico] = [Mistico.criar("marevoa", 30, rng), Mistico.criar("tatuzim", 30, rng), Mistico.criar("brasalim", 30, rng)]
	t.time_inimigo = ini
	t.modo = Modos.modo("3x3")
	root.add_child(t)
	await process_frame
	var tem: bool = (t.batalha.mao + t.batalha.deck).any(func(c): return String(c).begins_with("cajado_"))
	_ok(not tem and float(j.estabulo[0].bonus_esp.get("atk", 0.0)) <= 0.05, "duelo contra mago: sem carta do cajado e sem bônus")
	t.free()
	# na raid as peças valem no ataque, na defesa e na vida
	var f := {"chefe": "brasalim", "estrelas": 3, "elemento": "fogo"}
	var sem := LutaRaid.new(j.time(), Raids.criar_chefe(f, 30, 3, rng), Raids.info(f), 1)
	for m in j.time():
		m.bonus_esp = Espiritos.bonus_criatura(j, m)
	var com := LutaRaid.new(j.time(), Raids.criar_chefe(f, 30, 3, rng), Raids.info(f), 1)
	_ok(com.eu().atk > sem.eu().atk * 1.04 and com.eu().hp_max > sem.eu().hp_max * 1.02, "raid: a armadura vale (ataque %.0f e %.0f)" % [sem.eu().atk, com.eu().atk])
	Espiritos.limpar_bonus(j.time())


func _foto(nome: String) -> void:
	await create_timer(0.4).timeout
	if com_janela:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _fechar(mundo: Node) -> void:
	for c in mundo.camada_modal.get_children():
		mundo._fechar_modal(c)
	await create_timer(0.2).timeout
	mundo.bloqueado = false


func _mundo() -> void:
	var j := _novo()
	for x in ["tutorial_visto", "batalha_guiada_feita", "rastreio_entregue", "intro_feita"]:
		j.mundo[x] = true
	Passos.estado(j)
	var mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = j
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	await create_timer(1.4).timeout
	for i in 60:
		if not mundo.bloqueado: break
		mundo._avancou.emit()
		await process_frame
	await _fechar(mundo)
	mundo.abrir_armadura()
	await _foto("armadura_vazia")
	await _fechar(mundo)
	# um mago no meio do caminho
	var l := _conjunto(j, "agua", "rara", 3)
	l[0].conj = "fogo"
	l[4].rar = "epica"
	l[4].nv = 6
	l[4].linhas = [["captura", 0.02], ["mana", 1.0]]
	for i in 16:
		Armadura.ganhar(j, Armadura.ORDEM[i % 5], Armadura.sortear_raridade("bom", rng), Armadura.cfg().conjuntos.keys()[i % 7], rng)
	j.oficina.append(String(Forja.fornalha(0).no))
	j.inventario.aco_negro = 480000
	j.inventario.adicionar("fragmento_minerio", 60)
	j.inventario.adicionar("po_espiritual", 90)
	mundo.abrir_armadura(int(l[4].uid))
	await create_timer(0.3).timeout
	var t: TelaArmadura = mundo.camada_modal.get_children().filter(func(x): return x is TelaArmadura)[0]
	await _foto("armadura_tela")
	_ok(t.botoes.has("reforcar") and not t.botoes.reforcar.disabled, "dá para reforçar")
	l[4].falhas = 9
	t.botoes.reforcar.pressed.emit()
	_ok(int(l[4].nv) == 7, "o botão reforça")
	await _foto("armadura_reforcou")
	t.botoes.linha_0.pressed.emit()
	await _foto("armadura_sortear")
	for c in t.get_children():
		if c is JanelaSim:
			c.btn_sim.pressed.emit()
	await process_frame
	t.botoes.salvo_2.pressed.emit()
	_ok(Armadura.ativo(j) == 2, "o botão troca o conjunto")
	t.botoes.fracas.pressed.emit()
	await process_frame
	for c in t.get_children():
		if c is JanelaSim and not c.is_queued_for_deletion():
			c.btn_sim.pressed.emit()
	await process_frame
	_ok(Armadura.fracas(j).is_empty(), "desmonta as fracas")
	await _foto("armadura_mina")
	t.botoes.salvo_1.pressed.emit()
	# o álbum
	for i in 30:
		Armadura.ganhar(j, Armadura.ORDEM[i % 5], Armadura.sortear_raridade("bom", rng), Armadura.cfg().conjuntos.keys()[(i * 3) % 7], rng)
	for s in Armadura.ORDEM:
		Armadura.ganhar(j, s, "epica", "vento", rng)
	t.atualizar()
	await _foto("armadura_com_album")
	t.botoes.album.pressed.emit()
	_ok(t.album and Armadura.estado(j).album_novas.is_empty(), "abre o álbum e as novas contam como vistas")
	t.botoes.album_botas_agua.pressed.emit()
	await _foto("armadura_album")
	t.botoes.moldura_album_ferro.pressed.emit()
	_ok(AlbumArmadura.usando(j, "album_ferro"), "o botão usa a moldura")
	t.botoes.album.pressed.emit()
	_ok(not t.album, "volta às peças")
	await _fechar(mundo)
	mundo.abrir_armadura(-1, true)
	await process_frame
	_ok(mundo.camada_modal.get_child(-1).album, "o próximo passo abre direto no álbum")
	await _fechar(mundo)
	mundo.abrir_ficha("poder")
	await _foto("ficha_poder")
	await _fechar(mundo)
	mundo.abrir_oficios("forja")
	await _foto("forja_armadura")
	await _fechar(mundo)
	# a luta selvagem, com a carta do cajado na mão
	var tb: Control = load("res://scenes/batalha.tscn").instantiate()
	tb.jogador = j
	var time: Array[Mistico] = []
	time.assign(j.time())
	tb.time_inicial = time
	tb.inimigo_inicial = Mistico.criar("tatuzim", 30, rng)
	mundo.camada_modal.add_child(tb)
	for i in 40: await process_frame
	while tb._tocando: await process_frame
	_ok(tb.batalha.carta_atual == "cajado_agua_epica", "a carta do cajado está na mão: %s" % tb.batalha.carta_atual)
	await _foto("armadura_luta")
	mundo.free()
