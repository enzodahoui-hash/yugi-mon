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
	# save
	m.marcas_batalha = 7
	var d := m.to_dict()
	_checar(Mistico.from_dict(d).marcas_batalha == 7, "Marcas ficam no save")
	d.erase("marcas_batalha")
	_checar(Mistico.from_dict(d).marcas_batalha == 0, "save antigo carrega com 0 Marcas")
	print("VETERANO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)
