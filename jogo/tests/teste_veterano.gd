extends SceneTree
## Nível 40 a 50: a criatura para de ganhar XP; cada nível pede só Marcas de Batalha, que ela só ganha
## vencendo batalhas no time. O Doce Universal não substitui as Marcas. Save antigo carrega com 0 Marcas.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_veterano.json"  # nunca toca no save real
	Dados.garantir()
	rng.seed = 40
	var j := Jogador.new()
	var m := Mistico.criar("chamilo" if Dados.especies.has("chamilo") else Dados.especies.keys()[0], 39, rng)
	_checar(Progressao.nivel_veterano() == 40, "começa no nível 40")
	# XP leva até o 40 e para
	Progressao.dar_xp(m, 10000000)
	_checar(m.nivel == 40, "XP para no nível 40 (está %d)" % m.nivel)
	_checar(Progressao.dar_xp(m, 10000000) == 0 and m.nivel == 40 and m.xp == 0, "no 40 a XP não conta")
	# fortalecer pede Marcas
	j.inventario.adicionar("po_arcano", 999999)
	j.inventario.adicionar("doce_universal", 5)
	var c := Progressao.custo_fortalecer(m)
	_checar(int(c.marcas) == 10 and int(c.po_arcano) == 0, "nível 40 pede 10 pontos e nada de Pó")
	_checar(not Progressao.fortalecer(m, j.inventario), "sem Marcas não sobe, nem com Pó e Doce")
	_checar(m.nivel == 40 and j.inventario.quantidade("doce_universal") == 5, "Doce Universal não é gasto para subir nível")
	# vitória com ela no time dá Marca
	j.inventario.itens["po_arcano"] = 0
	j.inventario.essencia_mistica = 0
	j.inventario.aco_negro = 0
	for i in 9:
		Colecao.dar_xp_mistico(j, m, 500)
	_checar(not Progressao.fortalecer(m, j.inventario) and m.marcas_batalha == 9 and m.nivel == 40, "com 9 ainda não sobe e não perde nada")
	Colecao.dar_xp_mistico(j, m, 500, false)
	_checar(m.marcas_batalha == 9, "quem não lutou não ganha a vitória")
	Colecao.dar_xp_mistico(j, m, 500)
	_checar(Progressao.fortalecer(m, j.inventario) and m.nivel == 41 and m.marcas_batalha == 0, "com 10 pontos sobe para 41 sem Pó, Aço nem Essência")
	Colecao.dar_xp_mistico(j, m, 1, true, 3)  # torre: vale 3
	for i in 6:
		Colecao.dar_xp_mistico(j, m, 1)
	_checar(m.marcas_batalha == 9, "as Marcas acumulam além do que o nível pede")
	_checar(int(Progressao.custo_fortalecer(m).marcas) == 14, "nível 41 pede 14")
	# abaixo do 40 não junta Marcas
	var novo := Mistico.criar(m.especie_id, 10, rng)
	Colecao.dar_xp_mistico(j, novo, 10)
	_checar(novo.marcas_batalha == 0, "abaixo do 40 não ganha Marca")
	_checar(int(Progressao.custo_fortalecer(novo).marcas) == 0, "abaixo do 40 não pede Marca")
	_checar(int(Progressao.custo_fortalecer(novo).po_arcano) > 0, "abaixo do 40 é com Pó")
	# no 50 não junta mais
	var top := Mistico.criar(m.especie_id, 50, rng)
	_checar(not Progressao.ganhar_marca(top), "no 50 não ganha Marca")
	# super raras (épicas) e lendárias: até o 55, com o mesmo teto de PM
	var lend: String = "jaguaraz"
	var epica: String = "rubrinho"  # a linha termina em Cragmarex, épica
	_checar(Progressao.nivel_max_de(m.especie_id) == 50 and Progressao.nivel_max_de(lend) == 55 and Progressao.nivel_max_de(epica) == 55, "50 comum, 55 super rara e lendária")
	var perfeito := {"hp": 15, "atk": 15, "def": 15}
	var maior := 0
	for id in Dados.especies:
		var topo := Progressao.nivel_max_de(id)
		maior = maxi(maior, Mistico.criar(id, topo, rng, perfeito).pm())
		_checar(is_equal_approx(Mistico.fator(id, topo), 2.2), "%s chega ao teto só no nível máximo" % id)
		_checar(is_equal_approx(Mistico.fator(id, 40), 1.9), "%s: até o 40 nada muda" % id)
		for nv in range(1, topo):
			if Mistico.fator(id, nv + 1) <= Mistico.fator(id, nv):
				_checar(false, "%s perde força do %d para o %d" % [id, nv, nv + 1])
			if absf(Mistico.nivel_do_fator(id, Mistico.fator(id, nv)) - nv) > 0.01:
				_checar(false, "%s: conta de volta do nível %d" % [id, nv])
	_checar(maior >= 4780 and maior <= 4820, "a mais forte (mítica) chega a 4.800 (chegou a %d)" % maior)
	var l := Mistico.criar(lend, 50, rng, perfeito)
	_checar(Progressao.ganhar_marca(l), "lendária no 50 ainda ganha Marca")
	l.marcas_batalha = 345
	var antes := l.pm()
	while Progressao.fortalecer(l, j.inventario):
		pass
	_checar(l.nivel == 55 and l.pm() > antes and not Progressao.ganhar_marca(l), "sobe do 50 ao 55 e para (%d)" % l.nivel)
	_checar(l.marcas_batalha == 55, "do 50 ao 55: 290 pontos (sobrou %d)" % l.marcas_batalha)
	_checar(Mistico.from_dict(l.to_dict()).nivel == 55 and Mistico.from_dict(l.to_dict()).pm() == l.pm(), "o nível 55 fica no save")
	# chegada (pedido do dono em 25/12): ninguém entra na bolsa quase no máximo
	var ceu := RandomNumberGenerator.new()
	ceu.seed = 7
	for par in [["selvagem", 30], ["torre", 30], ["raid", 25], ["ovo", 20], ["saga", 25], ["expedicao", 25]]:
		for id in Dados.especies:
			var teto := maxi(int(par[1]), Campanha.nivel_minimo_da_forma(id))
			_checar(Progressao.nivel_chegada(id, par[0], 50) <= teto and Progressao.nivel_chegada(id, par[0], 8) == 8, "%s de %s chega no %d" % [id, par[0], teto])
	var velho := Mistico.criar(m.especie_id, 48, ceu)
	var pm_antes := velho.pm()
	_checar(Progressao.chegar(velho, "selvagem", ceu) and velho.nivel <= 32 and velho.pm() < pm_antes * 0.65, "a selvagem do 48 chega no 30, com menos de 65%% do PM (%d de %d)" % [velho.pm(), pm_antes])
	_checar(velho.golpes.all(func(g): return g in velho.golpes_aprendidos()) and velho.golpes.size() > 0 and velho.hp == velho.hp_max, "com golpes que ela já sabe e vida cheia")
	_checar(not Progressao.chegar(Mistico.criar(m.especie_id, 12, ceu), "selvagem", ceu), "do nível baixo ela chega igual")
	# Vela do Laço e Vigília entram pela mesma porta (pedido do dono em 30/12)
	for caso in [["brasalim", 48, 30], ["brasalim", 12, 12]]:
		var dono := Jogador.novo("Teto", "fogo", ceu)
		var s := Captura.new(Mistico.criar(caso[0], caso[1], ceu), 3)
		s.resultado = "capturado"
		s.aplicar(dono, "Rota do Norte")
		var na_bolsa: Mistico = dono.estabulo.back()
		_checar(na_bolsa.nivel == caso[2] and na_bolsa.hp == na_bolsa.hp_max and na_bolsa.pm() == Mistico.criar(caso[0], caso[2], ceu, na_bolsa.iv).pm(), "Vela do Laço: do %d chega no %d (%d)" % [caso[1], caso[2], na_bolsa.nivel])
		var dorme := Jogador.novo("Vigia", "fogo", ceu)
		dorme.inventario.adicionar("selo_ouro", 300)
		var pegou := 0
		for i in 60:
			if Vigilia.tentar_captura(dorme, Mistico.criar(caso[0], caso[1], ceu), "Rota do Norte", ceu).get("resultado", "") == "capturado":
				pegou += 1
				_checar(dorme.estabulo.back().nivel == caso[2], "Vigília: do %d chega no %d" % [caso[1], caso[2]])
			if pegou >= 3:
				break
		_checar(pegou > 0, "a Vigília capturou no teste")
	_checar(Progressao.selvagem_conta(top, 25) and not Progressao.selvagem_conta(top, 24), "selvagem com menos da metade do nível não conta")
	_checar(Raids.pontos_de_batalha({"estrelas": 4}) == 5 and Raids.pontos_de_batalha({"estrelas": 5, "mitica": true}) == 10, "raid vale mais")
	# a criatura não sobe além do nível do mago + 10; o que passou guarda e espera
	var jl := Jogador.new()
	jl.nivel = 20
	var preso := Mistico.criar(m.especie_id, 29, ceu)
	Colecao.dar_xp_mistico(jl, preso, 9000000)
	_checar(preso.nivel == 30 and preso.xp < Progressao.xp_para_nivel_mistico(30), "mago 20: para no 30 (%d)" % preso.nivel)
	jl.inventario.adicionar("po_arcano", 999999)
	_checar(not Progressao.fortalecer(preso, jl.inventario, Progressao.limite_do_mago(20)) and jl.inventario.quantidade("po_arcano") == 999999, "Pó também não passa do limite e não é gasto")
	_checar(Progressao.fortalecer(preso, jl.inventario, Progressao.limite_do_mago(21)) and preso.nivel == 31, "mago 21: sobe para o 31")
	var acima := Mistico.criar(m.especie_id, 38, ceu)
	Colecao.dar_xp_mistico(jl, acima, 9000000)
	_checar(acima.nivel == 38, "quem já estava acima fica como está")
	# save
	m.marcas_batalha = 7
	var d := m.to_dict()
	_checar(Mistico.from_dict(d).marcas_batalha == 7, "Marcas ficam no save")
	d.erase("marcas_batalha")
	_checar(Mistico.from_dict(d).marcas_batalha == 0, "save antigo carrega com 0 Marcas")
	print("VETERANO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)
