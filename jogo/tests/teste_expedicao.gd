extends SceneTree
## Fase K7: expedição com o jogo fechado. 1 encontro a cada 20 min (comum ou incomum do reino, sem dragão
## nem lendária), no máximo 8 horas (24 encontros), cada um gasta 1 selo (sem selo: só visto), nenhum XP,
## relógio para trás não dá nada, batedor sai do time e volta, save com e sem a expedição.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_expedicao.json"
	Dados.garantir()
	rng.seed = 2020
	_especies()
	_fluxo()
	_limites()
	_save()
	print("EXPEDICAO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _especies() -> void:
	for reino in ["", "fogo", "agua", "pedra"]:
		var l := Colecao.especies_expedicao(reino)
		_checar(not l.is_empty(), "reino %s tem espécies" % reino)
		for id in l:
			var e: Dictionary = Dados.especies[id]
			_checar(e.raridade in ["comum", "incomum"], "%s é comum/incomum" % id)
			_checar(String(e.get("classe", "")) != "dragao", "%s não é dragão" % id)


func _novo() -> Jogador:
	var j := Jogador.novo("T", "fogo", rng)
	var m := Mistico.criar("marevoa", 12, rng)
	j.adicionar_mistico(m)
	j.time_ids.append(m.uid)
	return j


func _fluxo() -> void:
	var j := _novo()
	var batedor: String = j.time_ids[1]
	_checar(Colecao.iniciar_expedicao(j, batedor, "fogo", 1000.0) == "", "manda o batedor")
	_checar(not batedor in j.time_ids, "batedor sai do time")
	_checar(Colecao.iniciar_expedicao(j, j.time_ids[0], "fogo", 1000.0) != "", "não manda o único do time")
	_checar(Colecao.resolver_expedicao(j, rng, 1000.0 + 600).is_empty(), "10 min: nada")
	var nivel := j.nivel
	var xp := j.xp
	var xps := {}
	for m in j.estabulo:
		xps[m.uid] = [m.nivel, m.xp]
	var selos0 := j.inventario.quantidade("selo_cobre")
	var est0 := j.estabulo.size()
	var r := Colecao.resolver_expedicao(j, rng, 1000.0 + 3600)
	_checar(r.size() == 3, "1 hora: 3 encontros (%d)" % r.size())
	_checar(j.inventario.quantidade("selo_cobre") == selos0 - 3, "gastou 3 selos")
	var capt := r.filter(func(e): return e.capturado).size()
	_checar(j.estabulo.size() == est0 + capt, "capturados no estábulo")
	_checar(j.nivel == nivel and j.xp == xp, "nenhum XP de mago")
	for m in j.estabulo:
		if xps.has(m.uid):
			_checar(m.nivel == xps[m.uid][0] and m.xp == xps[m.uid][1], "nenhum XP de Místico")
	_checar(Colecao.resolver_expedicao(j, rng, 1000.0 + 3600).is_empty(), "o mesmo tempo não conta duas vezes")
	Colecao.encerrar_expedicao(j)
	_checar(batedor in j.time_ids and j.expedicao.is_empty(), "batedor volta ao time")


func _limites() -> void:
	var j := _novo()
	Colecao.iniciar_expedicao(j, j.time_ids[1], "agua", 1000.0)
	var r := Colecao.resolver_expedicao(j, rng, 1000.0 + 20 * 3600)
	_checar(r.size() == 24, "no máximo 8 horas (24 encontros): %d" % r.size())
	var j2 := _novo()
	Colecao.iniciar_expedicao(j2, j2.time_ids[1], "agua", 5000.0)
	_checar(Colecao.resolver_expedicao(j2, rng, 1000.0).is_empty(), "relógio para trás: nada")
	_checar(float(j2.expedicao.inicio) == 1000.0, "relógio para trás: recomeça de agora")
	var j3 := _novo()
	for s in ["selo_cobre", "selo_prata", "selo_ouro"]:
		j3.inventario.remover(s, j3.inventario.quantidade(s))
	Colecao.iniciar_expedicao(j3, j3.time_ids[1], "pedra", 0.0)
	var est0 := j3.estabulo.size()
	var vistas0: int = j3.diario.especies_vistas.size()
	var r3 := Colecao.resolver_expedicao(j3, rng, 3600.0)
	_checar(r3.size() == 3 and r3.all(func(e): return not e.capturado and e.selo == ""), "sem selo: só vistos")
	_checar(j3.estabulo.size() == est0 and j3.diario.especies_vistas.size() >= vistas0, "sem selo não captura, conta no Bestiário")
	# cintilante: 1 em 800 (amostra grande)
	var cint := 0
	var j4 := _novo()
	j4.inventario.adicionar("selo_cobre", 100000)
	Colecao.iniciar_expedicao(j4, j4.time_ids[1], "fogo", 0.0)
	var t := 0.0
	for i in 400:
		t += 8 * 3600
		for e in Colecao.resolver_expedicao(j4, rng, t):
			if e.cintilante:
				cint += 1
	_checar(cint >= 2 and cint <= 30, "cintilantes raros na expedição (%d em 9600)" % cint)


func _save() -> void:
	var j := _novo()
	Colecao.iniciar_expedicao(j, j.time_ids[1], "fogo", 1234.0)
	j.salvar()
	var c := Jogador.carregar()
	_checar(String(c.expedicao.reino) == "fogo" and float(c.expedicao.inicio) == 1234.0, "expedição no save")
	_checar(Colecao.expedicao_ativa(c), "expedição ativa depois de carregar")
