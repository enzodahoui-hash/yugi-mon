extends SceneTree
## Recordes pessoais (F6): só melhora, a frase diz quanto, o andar do Desafio recomeça no mês novo e a aba da Ficha mostra tudo.

var falhas := 0


func _ok(c: bool, nome: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_recordes.json"  # nunca toca no save real
	Dados.garantir()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var j := Jogador.novo("Teste", "fogo", rng)
	var t := 1798300000
	_ok(Recordes.marcar(j, "raid:3", 12, t).begins_with("Primeiro recorde: 12 rodadas"), "a primeira vitória vira recorde")
	_ok(Recordes.marcar(j, "raid:3", 12, t) == "" and Recordes.marcar(j, "raid:3", 15, t) == "", "empatar ou piorar não é recorde")
	_ok(Recordes.marcar(j, "raid:3", 9, t) == "Novo recorde! 9 rodadas, 3 rodadas a menos que antes.", "a frase diz quanto melhorou")
	_ok(Recordes.marcar(j, "raid:3", 0, t) == "" and Recordes.valor(j, "raid:3") == 9, "valor vazio não entra")
	_ok(Recordes.marcar(j, "torre", 95, t).contains("1 min 35 s") and Recordes.marcar(j, "torre", 88, t).contains("7 segundos a menos"), "tempo da torre")
	_ok(Recordes.id_raid({"estrelas": 5, "mitica": true}) == "raid_s:mitica" and Recordes.id_raid({"estrelas": 4}) == "raid_s:4", "a mítica tem recorde próprio")
	_ok(Recordes.desafio(j, 2, 8, t) != "" and Recordes.do_desafio(j, 2, t) == 8, "recorde do andar")
	var outro := t + 40 * 86400
	_ok(Recordes.do_desafio(j, 2, outro) == 0 and Recordes.desafio(j, 2, 11, outro).begins_with("Primeiro") and Recordes.do_desafio(j, 2, outro) == 11, "mês novo começa do zero")
	j.diario["circuito"] = {"temporada": 4, "div": 3, "topo": 4, "lutas": 9, "titulos": [{"temporada": 2, "div": 1}, {"temporada": 3, "div": 2}]}
	_ok(Recordes.temporadas(j).map(func(x): return int(x.div)) == [4, 2, 1], "temporadas da mais nova para a mais antiga")
	j = Jogador.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_ok(Recordes.valor(j, "raid:3") == 9 and Recordes.valor(j, "torre") == 88, "o recorde volta do save")
	_ok(Recordes.valor(Jogador.novo("Novo", "agua", rng), "torre") == 0, "save sem recordes abre vazio")
	if DisplayServer.get_name() != "headless":
		for k in 7:
			Recordes.desafio(j, k, 6 + k)
		var f := TelaFicha.new()
		f.jogador = j
		f.aba = "recordes"
		root.add_child(f)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png("res://prints/ficha_recordes.png")
		for c in f.get_children():
			if c is Control:
				_ok((c as Control).get_global_rect().end.y <= 720.0, "a aba cabe na tela")
	print("RECORDES %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)
