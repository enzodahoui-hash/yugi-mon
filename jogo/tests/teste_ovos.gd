extends SceneTree
## Ovos dos totens: o totem às vezes dá ovo, a chocadeira tem limite, todos os ovos chocam juntos pela
## distância andada (os raros demoram mais), o chocado vai para o estábulo com IV bom e fragmentos,
## a aba de Ovos abre, e um save antigo sem ovos carrega com a lista vazia.
## Com vídeo, salva a tela de Ovos em prints/ovos.png.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_ovos.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 777
	_regras()
	_totem()
	_chocar()
	_save()
	_doce()
	if DisplayServer.get_name() != "headless":
		await _prints()
	print("OVOS %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _regras() -> void:
	var d := []
	for r in Ovos.ORDEM:
		var inf := Ovos.info(r)
		_checar(not inf.is_empty(), "raridade %s configurada" % r)
		d.append(float(inf.distancia))
		_checar(not Ovos.especies_possiveis(r).is_empty(), "há espécies para ovo %s" % r)
		for id in Ovos.especies_possiveis(r):
			_checar(String(Dados.especies[id].raridade) == r, "%s é %s" % [id, r])
	for i in range(1, d.size()):
		_checar(d[i] > d[i - 1], "ovo mais raro demora mais")
	var cont := {}
	for i in 4000:
		var r := Ovos.sortear_raridade(rng)
		cont[r] = int(cont.get(r, 0)) + 1
	_checar(int(cont.get("comum", 0)) > int(cont.get("epica", 0)) * 4, "épico é bem mais raro que comum")


func _totem() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	var ganhou := 0
	var agora := 1_800_000_000.0
	for i in 60:
		var r := Colecao.girar_totem(j, "reino_inicial:%d,10" % i, rng, agora)
		_checar(r.ok, "giro %d funciona" % i)
		if String(r.get("ovo", "")) != "":
			ganhou += 1
		for id in r.itens:
			j.inventario.remover(id, int(r.itens[id]))  # mochila não enche no teste
	_checar(ganhou >= 5, "totem dá ovo de vez em quando (%d em 60)" % ganhou)
	_checar(Ovos.lista(j).size() <= int(Ovos.cfg().max_ovos), "chocadeira respeita o limite")
	while not Ovos.cheio(j):
		Ovos.adicionar(j, "comum")
	_checar(Ovos.adicionar(j, "comum") == "", "chocadeira cheia não aceita ovo")


func _chocar() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	j.nivel = 20
	Ovos.adicionar(j, "comum")
	Ovos.adicionar(j, "epica")
	var est0 := j.estabulo.size()
	var dc := float(Ovos.info("comum").distancia)
	var chocou: Array = []
	for i in int(dc) - 1:
		chocou.append_array(Ovos.andar(j, 1.0, rng))
	_checar(chocou.is_empty(), "não choca antes da distância")
	chocou.append_array(Ovos.andar(j, 1.0, rng))
	_checar(chocou.size() == 1 and String(chocou[0].raridade) == "comum", "ovo comum choca na distância certa")
	_checar(Ovos.lista(j).size() == 1, "ovo épico continua chocando")
	_checar(j.estabulo.size() == est0 + 1, "chocado entra no estábulo")
	var m: Mistico = chocou[0].mistico
	var lo := int(Ovos.cfg().iv_min)
	_checar(int(m.iv.hp) >= lo and int(m.iv.atk) >= lo and int(m.iv.def) >= lo, "chocado tem IV bom")
	var fk := Progressao.chave_fragmento(m.especie_id)
	_checar(j.inventario.quantidade(fk) >= int(Ovos.info("comum").fragmentos), "chocado dá bastante fragmento (%d)" % j.inventario.quantidade(fk))
	var falta := float(Ovos.lista(j)[0].falta)
	_checar(is_equal_approx(falta, float(Ovos.info("epica").distancia) - dc), "o épico andou junto")
	chocou = Ovos.andar(j, falta, rng)
	_checar(chocou.size() == 1 and String(chocou[0].mistico.raridade) == "epica", "ovo épico dá criatura épica")
	_checar(int(j.diario.get("ovos_chocados", 0)) == 2, "contador de chocados")


func _save() -> void:
	var j := Jogador.novo("T", "fogo", rng)
	Ovos.adicionar(j, "rara")
	Ovos.andar(j, 10.0, rng)
	j.salvar()
	var c := Jogador.carregar()
	_checar(c != null and Ovos.lista(c).size() == 1 and is_equal_approx(float(Ovos.lista(c)[0].falta), float(Ovos.info("rara").distancia) - 10.0), "ovos ficam no save")
	c.mundo.erase("ovos")
	_checar(Ovos.lista(c).is_empty(), "save antigo sem ovos fica com a lista vazia")


## Doce Universal: 15% por batalha; evolui no lugar dos fragmentos (o nível continua valendo).
func _doce() -> void:
	_checar(is_equal_approx(float(Dados.progressao.get("doce_universal_chance", 0)), 0.15), "chance do doce é 15%")
	_checar(Dados.itens.has("doce_universal"), "Doce Universal cadastrado")
	var j := Jogador.novo("T", "fogo", rng)
	var m := Mistico.criar("brasalim", 30, rng)
	j.adicionar_mistico(m, "Teste")
	j.inventario.remover(Progressao.chave_fragmento("brasalim"), j.inventario.quantidade(Progressao.chave_fragmento("brasalim")))
	_checar(not Progressao.checar_evolucao(m, j.inventario).pode, "sem fragmentos nem doce não evolui")
	j.inventario.adicionar("doce_universal", 1)
	var c := Progressao.checar_evolucao(m, j.inventario)
	_checar(c.pode and c.get("usa_doce", false), "com o doce evolui")
	_checar(Progressao.evoluir(m, j.inventario) and j.inventario.quantidade("doce_universal") == 0, "evoluir gasta 1 doce")
	var baixo := Mistico.criar("brasalim", 2, rng)
	j.inventario.adicionar("doce_universal", 1)
	_checar(not Progressao.checar_evolucao(baixo, j.inventario).pode, "o doce não pula o nível")
	j.inventario.adicionar(Progressao.chave_fragmento("ramagal"), 100)
	var r2 := Mistico.criar("ramagal", 30, rng)
	_checar(Progressao.evoluir(r2, j.inventario) and j.inventario.quantidade("doce_universal") == 1, "com fragmentos, guarda o doce")


func _prints() -> void:
	# aviso de recompensa em destaque no mundo
	var jm := Jogador.novo("Aprendiz", "fogo", rng)
	jm.mundo.tutorial_visto = true
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = jm
	cena.entrada_real = false
	root.add_child(cena)
	for i in 120:
		await process_frame
	cena._recompensa("doce_universal", "Doce Universal!", "Evolui qualquer criatura no lugar dos fragmentos.", Color("#c58cff"))
	await create_timer(0.9).timeout
	_checar(cena.ultima_recompensa == "Doce Universal!", "aviso de recompensa aparece")
	root.get_texture().get_image().save_png("res://prints/recompensa_doce.png")
	await create_timer(2.0).timeout
	cena.queue_free()
	await process_frame
	var j := Jogador.novo("Aprendiz", "fogo", rng)
	for r in ["comum", "incomum", "rara", "epica", "comum"]:
		Ovos.adicionar(j, r)
	Ovos.lista(j)[0].falta = 20.0
	Ovos.lista(j)[2].falta = 410.0
	j.diario["ovos_chocados"] = 4
	var t := TelaOvos.new()
	t.jogador = j
	root.add_child(t)
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png("res://prints/ovos.png")
	t.queue_free()
