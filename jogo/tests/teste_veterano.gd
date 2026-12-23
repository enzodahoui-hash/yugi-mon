extends SceneTree
## Nível 40 a 50: a criatura para de ganhar XP; cada nível pede Marcas de Batalha, que ela só ganha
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
	_checar(int(c.marcas) == 3, "nível 40 pede 3 Marcas")
	_checar(not Progressao.fortalecer(m, j.inventario), "sem Marcas não sobe, nem com Pó e Doce")
	_checar(m.nivel == 40 and j.inventario.quantidade("doce_universal") == 5, "Doce Universal não é gasto para subir nível")
	# vitória com ela no time dá Marca
	for i in 3:
		Colecao.dar_xp_mistico(j, m, 500)
	_checar(int(c.essencia) == 60, "nível 40 pede 60 de Essência Mística")
	_checar(not Progressao.fortalecer(m, j.inventario) and m.marcas_batalha == 3 and m.nivel == 40, "sem Essência Mística não sobe e não perde as Marcas")
	j.inventario.essencia_mistica = 100
	_checar(m.marcas_batalha == 3, "3 vitórias = 3 Marcas (tem %d)" % m.marcas_batalha)
	_checar(Progressao.fortalecer(m, j.inventario) and m.nivel == 41 and m.marcas_batalha == 0 and j.inventario.essencia_mistica == 40, "com 3 Marcas e a Essência sobe para 41 e gasta as duas")
	_checar(int(Progressao.custo_fortalecer(m).essencia) == 90, "cada nível sai mais caro")
	for i in 9:
		Colecao.dar_xp_mistico(j, m, 1)
	_checar(m.marcas_batalha == 9, "as Marcas acumulam além do que o nível pede")
	_checar(int(Progressao.custo_fortalecer(m).marcas) == 4, "nível 41 pede 4 Marcas")
	# abaixo do 40 não junta Marcas
	var novo := Mistico.criar(m.especie_id, 10, rng)
	Colecao.dar_xp_mistico(j, novo, 10)
	_checar(novo.marcas_batalha == 0, "abaixo do 40 não ganha Marca")
	_checar(int(Progressao.custo_fortalecer(novo).marcas) == 0, "abaixo do 40 não pede Marca")
	_checar(int(Progressao.custo_fortalecer(novo).essencia) == 0, "abaixo do 40 não pede Essência")
	# no 50 não junta mais
	var top := Mistico.criar(m.especie_id, 50, rng)
	_checar(not Progressao.ganhar_marca(top), "no 50 não ganha Marca")
	# super raras (épicas) e lendárias: até o 55, com o mesmo teto de PM
	var lend: String = "jaguaraz"
	var epica: String = "rubrinho"  # a linha termina em Rubroclavo, épica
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
	_checar(maior >= 4480 and maior <= 4502, "a mais forte continua chegando a 4.500 (chegou a %d)" % maior)
	var l := Mistico.criar(lend, 50, rng, perfeito)
	_checar(Progressao.ganhar_marca(l), "lendária no 50 ainda ganha Marca")
	j.inventario.essencia_mistica = 5000
	l.marcas_batalha = 200
	var antes := l.pm()
	while Progressao.fortalecer(l, j.inventario):
		pass
	_checar(l.nivel == 55 and l.pm() > antes and not Progressao.ganhar_marca(l), "sobe do 50 ao 55 e para (%d)" % l.nivel)
	_checar(j.inventario.essencia_mistica == 2900 and l.marcas_batalha == 125, "do 50 ao 55: 2.100 de Essência e 75 Marcas (sobrou %d e %d)" % [j.inventario.essencia_mistica, l.marcas_batalha])
	_checar(Mistico.from_dict(l.to_dict()).nivel == 55 and Mistico.from_dict(l.to_dict()).pm() == l.pm(), "o nível 55 fica no save")
	# save
	m.marcas_batalha = 7
	var d := m.to_dict()
	_checar(Mistico.from_dict(d).marcas_batalha == 7, "Marcas ficam no save")
	d.erase("marcas_batalha")
	_checar(Mistico.from_dict(d).marcas_batalha == 0, "save antigo carrega com 0 Marcas")
	print("VETERANO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)
