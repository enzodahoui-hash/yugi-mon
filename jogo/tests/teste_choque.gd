extends SceneTree
## Choque de Magos: quem ganha de quem, choque, dobro, cartas, repetição igual, equilíbrio e a tela inteira jogada até o fim.

var falhas := 0


func _ok(v: bool, nome: String) -> void:
	if not v:
		falhas += 1
		print("FALHOU: ", nome)


func _time(sem: int, nv := 25, n := 3) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = sem
	var ids: Array = Dados.especies.keys().filter(func(id): return String(Dados.especies[id].raridade) in ["comum", "incomum", "rara"])
	var t: Array = []
	for i in n:
		var m := Mistico.criar(String(ids[r.randi_range(0, ids.size() - 1)]), nv, r)
		m.sortear_golpes(r)
		t.append(m)
	return t


func _novo(sem := 1, nv := 25) -> DueloChoque:
	var deck: Array = DueloChoque.mago("treinadora_vela").deck
	return DueloChoque.new(_time(sem, nv), _time(sem + 1000, nv), deck, deck, sem)


func _hp(d: DueloChoque, q: int) -> float:
	return d.lados[q].eu().hp


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_choque.json"
	Dados.garantir()
	_regras()
	_retratos()
	_dobro()
	_cartas()
	_repete()
	_equilibrio()
	_save()
	if DisplayServer.get_name() != "headless":
		await _tela()
	print("Tudo certo: teste_choque OK" if falhas == 0 else "%d falhas" % falhas)
	quit(1 if falhas else 0)


func _regras() -> void:
	var d := _novo()
	d.jogar(0, "atacar")
	_ok(d.estado == DueloChoque.Estado.ESCOLHA and d.rodada == 1, "nada acontece antes de os dois escolherem")
	_ok(not d.jogar(0, "contra"), "não dá para mudar depois de escolher")
	d.jogar(1, "contra")
	_ok(_hp(d, 0) < d.lados[0].eu().hp_max and _hp(d, 1) == d.lados[1].eu().hp_max, "contra-ataque devolve o ataque e sai inteiro")
	d = _novo()
	d.lados[1].carga = 1
	d.jogar(0, "atacar")
	d.jogar(1, "carregar")
	_ok(d.lados[1].carga == 0 and _hp(d, 1) < d.lados[1].eu().hp_max and _hp(d, 0) == d.lados[0].eu().hp_max, "ataque quebra a carga")
	d = _novo()
	var mana: int = d.lados[0].mana
	d.jogar(0, "carregar")
	d.jogar(1, "contra")
	_ok(d.lados[0].carga == 1 and d.lados[0].mana == mana + 2, "carregar passa pelo contra-ataque e ainda rende mana")
	d.jogar(0, "carregar")
	d.jogar(1, "contra")
	_ok("supremo" in d.acoes(0) and not "carregar" in d.acoes(0), "com duas cargas aparece o golpe supremo")
	var e := _novo()
	e.lados[0].carga = 2
	e.jogar(0, "supremo")
	e.jogar(1, "contra")
	var guarda: float = e.lados[1].eu().hp_max - _hp(e, 1)
	d.jogar(0, "supremo")
	d.jogar(1, "trocar", 1)
	_ok(d.lados[1].atual == 1 and d.lados[1].time[1].hp < d.lados[1].time[1].hp_max and d.lados[1].time[0].hp == d.lados[1].time[0].hp_max, "na troca, quem entra leva o golpe")
	_ok(d.lados[0].carga == 0 and guarda > 0.0, "o supremo gasta a carga e passa menos na guarda")
	d = _novo()
	d.jogar(0, "atacar")
	d.jogar(1, "atacar")
	_ok(d.estado == DueloChoque.Estado.CHOQUE, "dois ataques viram Choque")
	_ok(d.parte(1.0, 0.2) > 0.6 and d.parte(0.2, 1.0) < 0.4, "a força decide a disputa")
	d.resolver_choque(1.0, 0.0)
	_ok(d.estado != DueloChoque.Estado.CHOQUE and d.lados[1].sofreu > 0.0 and d.lados[0].sofreu > 0.0, "o Choque fere os dois")
	d = _novo()
	d.lados[1].time[0].hp = 1.0
	d.lados[1].time[1].hp = 0.0
	d.jogar(0, "atacar")
	d.jogar(1, "carregar")
	_ok(d.lados[1].atual == 2 and d.lados[1].folego and d.lados[1].carga == 2, "a última entra com o Último Fôlego e a carga cheia")
	_ok(d.lados[1].time[0].m.hp == d.lados[1].time[0].m.hp_max, "a criatura de verdade não se machuca")


## A tela mostra a rodada passo a passo: cada evento traz a mesa daquele instante, não a do fim.
func _retratos() -> void:
	var d := _novo()
	d.lados[0].carga = 2
	d.lados[0].eu().hp = 1.0
	d.jogar(0, "supremo")
	d.jogar(1, "atacar")
	var danos: Array = d.eventos.filter(func(e): return e.tipo == "dano")
	_ok(int(danos[0].foto.lados[0].atual) == 0 and danos[0].foto.lados[0].hp[0] == 1.0 and danos[0].foto.lados[1].hp[0] < d.lados[1].time[0].hp_max, "o primeiro golpe mostra só o primeiro dano")
	_ok(d.eventos[0].foto.lados[1].hp[0] == d.lados[1].time[0].hp_max, "na revelação ninguém apanhou ainda")


func _dobro() -> void:
	var d := _novo()
	_ok(not d.pode_pedir(0), "na primeira rodada ninguém pede dobro")
	d.jogar(0, "carregar")
	d.jogar(1, "carregar")
	_ok(d.pedir(0) and not d.jogar(0, "atacar"), "o pedido para o duelo até a resposta")
	_ok(not d.responder(0, true), "quem pediu não responde")
	d.responder(1, true)
	_ok(d.valor == 2 and not d.pode_pedir(0) and d.pode_pedir(1), "aceitou: vale 2, e o próximo pedido é do outro")
	d.pedir(1)
	d.responder(0, false)
	_ok(d.estado == DueloChoque.Estado.FIM and d.vencedor == 1 and d.valor == 2, "quem corre perde o que valia antes")


func _cartas() -> void:
	for id in Dados.cartas_do_deck():
		var ef := String(Dados.cartas[id].efeito)
		_ok(DueloChoque.texto_carta(id) != "" or ef == "prisao", "a carta %s tem texto no Choque" % id)
		if ef == "prisao":
			continue
		var d := _novo(7)
		d.lados[0].mao = [id]
		d.lados[0].mana = 6
		d.lados[0].eu().hp *= 0.5
		d.lados[1].carga = 1
		var antes := d.marca() + str(d.lados[0].efeitos) + str(d.lados[1].efeitos)
		d.jogar(0, "contra", -1, 0)
		d.jogar(1, "contra")
		_ok(d.eventos.any(func(e): return e.tipo == "carta") and antes != d.marca() + str(d.lados[0].efeitos) + str(d.lados[1].efeitos), "a carta %s funciona" % id)
	var g := _novo(7)
	g.lados[0].mao = ["toque_glacial"]
	g.lados[0].mana = 6
	g.jogar(0, "contra", -1, 0)
	g.jogar(1, "contra")
	_ok(not "carregar" in g.acoes(1), "congelado não carrega na rodada seguinte")
	g.jogar(0, "contra")
	g.jogar(1, "contra")
	_ok("carregar" in g.acoes(1), "o gelo passa")


## Joga até o fim. `eu`: como o lado 0 escolhe ("mago", "sorte", "so_atacar", "le").
func _partida(sem: int, eu: String, nv := 25) -> DueloChoque:
	var d := _novo(sem, nv)
	var vela := MagoChoque.new(d, 1, DueloChoque.mago("treinadora_vela"), sem + 5)
	var meu := MagoChoque.new(d, 0, {"forca": [0.35, 0.7]} if eu != "le" else {"forca": [0.5, 0.9]}, sem + 9)
	for passo in 200:
		match d.estado:
			DueloChoque.Estado.FIM:
				break
			DueloChoque.Estado.ESCOLHA:
				if eu == "so_atacar":
					d.jogar(0, "atacar", -1, meu.carta())
				elif eu == "sorte":
					var a: Array = d.acoes(0)
					d.jogar(0, a[meu.rng.randi_range(0, a.size() - 1)], d.reservas(0)[0] if not d.reservas(0).is_empty() else -1, meu.carta())
				elif eu == "le":  # responde às manias que o jogo ensina
					var faz := ""
					for m in vela.info.manias:
						if vela._vale(String(m.quando)):
							faz = String(m.faz)
					var resp := ""
					for a in DueloChoque.GANHA:
						if DueloChoque.GANHA[a] == faz and a in d.acoes(0):
							resp = a
					if d.lados[1].carga == 2:
						resp = "contra"
					if resp != "":
						d.jogar(0, resp, -1, meu.carta())
					else:
						meu.jogar()
				else:
					meu.jogar()
				vela.jogar()
			DueloChoque.Estado.CHOQUE:
				d.resolver_choque(meu.forca(), vela.forca())
			DueloChoque.Estado.TROCA:
				for q in 2:
					if d.falta_entrar(q):
						d.entrar(q, (meu if q == 0 else vela).melhor_reserva())
	return d


func _repete() -> void:
	var iguais := 0
	for s in 60:
		var a := _partida(s, "mago")
		var b := _novo(s)
		b.repetir(a.registro)
		iguais += int(a.marca() == b.marca())
	_ok(iguais == 60, "repetir a gravação dá o mesmo duelo (%d de 60)" % iguais)


func _equilibrio() -> void:
	var n := 300
	for nv in [8, 25, 50]:
		var r := {}
		var rodadas := 0
		var acabou := 0
		for modo in ["mago", "sorte", "so_atacar", "le"]:
			var v := 0
			for s in n:
				var d := _partida(s * 7 + nv, modo, nv)
				v += int(d.vencedor == 0)
				if modo == "mago":
					rodadas += d.rodada
					acabou += int(d.estado == DueloChoque.Estado.FIM)
			r[modo] = roundi(100.0 * v / n)
		var media := float(rodadas) / n
		print("nível %d: vence %s %%, %.1f rodadas" % [nv, r, media])
		_ok(acabou == n, "todo duelo acaba no nível %d" % nv)
		_ok(media >= 7.0 and media <= 14.0, "duração boa no nível %d (%.1f rodadas)" % [nv, media])
		_ok(int(r.so_atacar) <= 45, "só atacar não ganha no nível %d (%d%%)" % [nv, r.so_atacar])
		_ok(int(r.le) >= int(r.sorte) + 12, "ler as manias vale a pena no nível %d" % nv)


func _save() -> void:
	var j := Jogador.new()
	_ok(DueloChoque.registrar(j, false, 4) == 0 and int(DueloChoque.ficha(j).pontos) == 0, "os pontos não ficam negativos")
	DueloChoque.registrar(j, true, 4)
	DueloChoque.registrar(j, false, 1)
	var f := DueloChoque.ficha(j)
	_ok(int(f.pontos) == 3 and int(f.recorde) == 4 and int(f.vitorias) == 1 and int(f.derrotas) == 2, "pontos, recorde e placar")
	var ms: Array = DueloChoque.mago("treinadora_vela").manias
	for m in ms:
		_ok(DueloChoque.aprender_mania(j, "treinadora_vela") == String(m.texto), "aprende uma mania por duelo")
	_ok(DueloChoque.aprender_mania(j, "treinadora_vela") == "" and DueloChoque.manias_vistas(j, "treinadora_vela") == ms.size(), "depois da última, nada novo")


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/choque_%s.png" % nome)


func _achar(no: Node, nome: String) -> Button:
	return no.find_child(nome, true, false) as Button


## O duelo inteiro jogado na tela, dentro do mundo, com as regras e o prêmio de verdade.
func _tela() -> void:
	seed(4)
	var j := Jogador.novo("Lua", "fogo", RandomNumberGenerator.new())
	j.genero = "menino"
	j.nivel = 32
	j.time_ids.clear()
	for x in _time(21, 28, 5):
		j.adicionar_mistico(x)
		j.time_ids.append(x.uid)
	j.deck = ["furia_arcana", "furia_arcana", "escudo_runas", "bencao", "toque_glacial", "muralha_basalto", "maldicao", "brasa_viva"]
	j.mundo["intro_feita"] = true
	j.mundo["nivel_festejado"] = 99
	var m = load("res://scenes/mundo.tscn").instantiate()
	m.jogador = j
	m.entrada_real = false
	m._vaga_apresentada = true
	root.add_child(m)
	m._ate_conquistas = 99999
	for i in 6:
		await process_frame
	var aco: int = j.inventario.aco_negro
	m.bloqueado = false
	m.rng.seed = 5  # o mesmo duelo em toda execução
	m.choque_ui.abrir()
	var t: TelaChoque = m.choque_ui.tela
	t.semente = 12
	DueloChoque.aprender_mania(j, t.rival_id)
	t._montar_preparo()
	await create_timer(0.3).timeout
	await _foto("preparo")
	t.comecar(true)
	var fotos := {}
	var meu := MagoChoque.new(t.d, 0, {"forca": [0.6, 0.9]}, 3)
	var ini := Time.get_ticks_msec()
	while t.d.estado != DueloChoque.Estado.FIM and Time.get_ticks_msec() - ini < 75000:
		await process_frame
		if t._veu_folego.modulate.a > 0.95 and not fotos.has("folego"):
			fotos["folego"] = true
			await _foto("folego")
		for n in t._fx.get_children():
			if n is ColorRect and not fotos.has("supremo"):
				fotos["supremo"] = true
				await create_timer(0.35 / t.ritmo).timeout
				await _foto("supremo")
		if t._escolhendo:
			t.pausada = true
			if not fotos.has("escolha") and t.d.rodada == 2:
				fotos["escolha"] = true
				t._relogio = 3.4
				for i in 3:
					if t._carta < 0:
						t.separar_carta(i)
				await create_timer(0.3).timeout
				await _foto("escolha")
				t.d.lados[1].carga = 1
			t.ritmo = 1.0 if fotos.size() < 4 else 2.0
			var acao: String = "atacar" if t.d.rodada in [1, 3] else ["contra", "supremo", "carregar", "atacar"][t.d.rodada % 4]
			if t.d.rodada == 3 and not fotos.has("choque"):  # força o Choque para a foto
				t._escolhendo = false
				t.d.jogar(0, "atacar")
				t.d.jogar(1, "atacar")
				t._escolha_feita.emit()
				while t._disputa.is_empty():
					await process_frame
					if fotos.has("choque"):
						break
				for i in 7:
					t.tocar()
					await create_timer(0.08).timeout
				t.pausada = true
				await _foto("disputa")
				t.pausada = false
				fotos["choque"] = true
				continue
			if t.d.rodada >= 4 and not fotos.has("supremo"):
				t.d.lados[0].carga = 2
				acao = "supremo"
			if not acao in t.d.acoes(0):
				acao = "atacar"
			t.pausada = false
			t.escolher(acao)
			if not fotos.has("revela"):
				fotos["revela"] = true
				await create_timer(1.15).timeout
				await _foto("revela")
		elif t.d.estado == DueloChoque.Estado.PEDIDO and t.d.pendente == 1 and t._painel.get_child_count() > 0:
			if not fotos.has("dobro"):
				fotos["dobro"] = true
				await create_timer(0.2).timeout
				await _foto("dobro")
			t.responder(true)
		elif t.d.estado == DueloChoque.Estado.TROCA and t.d.falta_entrar(0) and t._painel.get_child_count() > 0:
			if not fotos.has("troca"):
				fotos["troca"] = true
				await create_timer(0.2).timeout
				await _foto("troca")
			t.entrar(meu.melhor_reserva())
	_ok(t.d.estado == DueloChoque.Estado.FIM, "o duelo na tela chega ao fim")
	_ok(fotos.has("supremo") and fotos.has("folego"), "o golpe supremo e o Último Fôlego aparecem")
	var fim := Time.get_ticks_msec()
	while int(DueloChoque.ficha(j).vitorias) + int(DueloChoque.ficha(j).derrotas) == 0 and Time.get_ticks_msec() - fim < 20000:
		await process_frame  # a última cena ainda está passando
	await create_timer(0.4).timeout
	await _foto("fim")
	var f := DueloChoque.ficha(j)
	_ok(int(f.vitorias) + int(f.derrotas) == 1, "o placar conta o duelo")
	_ok(j.inventario.aco_negro == aco + (int(ChoqueUI.premio().aco_negro) if t.d.vencedor == 0 else 0) or t.d.vencedor == 0, "só a vitória paga")
	t.fechou.emit("")
	await process_frame
	await process_frame
	await process_frame
	_ok(not is_instance_valid(t), "a tela fecha e o mapa volta")
	print("fotos: ", fotos.keys(), " vencedor ", t.d.vencedor if is_instance_valid(t) else -1)
