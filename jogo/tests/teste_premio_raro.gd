extends SceneTree
## Prêmio raro (M6): quem acende a coluna de luz, a ordem no painel, o som, o texto sem repetição e as telas.

var falhas := 0
var com_janela := DisplayServer.get_name() != "headless"


func _ok(c: bool, t: String) -> void:
	if not c:
		falhas += 1
		print("  FALHOU: ", t)


func _colunas(n: Node) -> int:
	return n.find_children("*", "Control", true, false).filter(func(x): return x is ColunaLuz).size()


func _foto(nome: String) -> void:
	await create_timer(1.6).timeout
	if com_janela:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_premio_raro.json"
	Config.caminho = "user://teste_premio_raro.cfg"
	Dados.garantir()
	await process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_ok(ColunaLuz.raridade("selo_diamante") == "epica" and ColunaLuz.raridade("tesouro_grimorio") == "lendaria" and ColunaLuz.raridade("cristal_reaprender") == "epica", "épico e lendário acendem")
	_ok(["pocao", "selo_ouro", "tesouro_bronze", "doce_universal", "aco", "frag_botinho", "essencia", "nada"].all(func(x): return ColunaLuz.raridade(x) == ""), "o que cai toda hora não acende")
	for id in Dados.itens:
		_ok(ColunaLuz.raridade(String(id)) in ["", "epica", "lendaria"], "raridade de %s" % id)
	var j := Jogador.novo("Teste", "fogo", rng)
	j.nivel = 40
	var antes := PremioRaid.retrato(j)
	var ep := Espiritos.sortear("epico", rng)
	Espiritos.ganhar(j, ep)
	Espiritos.ganhar(j, Espiritos.sortear("incomum", rng))
	Reliquias.ganhar(j, "anel_magma", "lendaria")
	Reliquias.ganhar(j, "anel_raiz", "comum")
	j.inventario.aco_negro += 900
	Rotina.dar(j, "tesouro_cristal", 1)
	Rotina.dar(j, "super_pocao", 3)
	var g := PremioRaid.ganhos(antes, PremioRaid.retrato(j))
	_ok(g.size() == 5 and ColunaLuz.raros(g).size() == 3, "relíquia e espírito raros viram ícone; os comuns, não (%s)" % str(g))
	_ok(g.slice(0, 3) == ColunaLuz.raros(g) and g[3][0] == "aco", "os raros vêm primeiro")
	_ok(PremioRaid.sem_raros("+1 Gotelim (espírito incomum), +1 Anel de Magma (relíquia lendária)") == "+1 Gotelim (espírito incomum)", "o texto não repete o ícone")
	_ok(PremioRaid.sem_raros("+1 X (espírito épico)") == "" and PremioRaid.sem_raros("Pronto, acabou (bem)") == "Pronto, acabou (bem)", "e o resto fica como estava")
	var tela := Control.new()
	tela.size = Vector2(1280, 720)
	root.add_child(tela)
	var cl := ColunaLuz.acender(tela, "tesouro_grimorio", Vector2(100, 200))
	_ok(cl != null and cl.forte and ColunaLuz.acender(tela, "pocao", Vector2.ZERO) == null, "só o raro tem coluna")
	await create_timer(0.3).timeout
	_ok(Som.ultimo_efeito == "premio_lendario", "som próprio do lendário")
	cl.free()
	for id in ["premio_epico", "premio_lendario"]:
		_ok(ResourceLoader.exists("res://audio/sfx/%s.wav" % id), "som %s existe" % id)
	_ok(ColunaLuz.festejar(tela, [["pocao", 2]]) == null, "sem raro, sem festa")

	var pr := PremioRaid.new()
	pr.montar(g + [["po_arcano", 1200], ["frag_botinho", 9], ["selo_ouro", 3]], ["Capturado: Embersire, PM 2.410!", "+1 Gotelim (espírito incomum), +1 Anel de Magma (relíquia lendária)"], 5)
	root.add_child(pr)
	_ok(_colunas(pr) == 3, "três colunas no painel da raid")
	await _foto("premio_raro_raid")
	pr.free()

	var fundo := ColorRect.new()
	fundo.color = Color("#2b2140")
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var cx := PanelContainer.new()
	cx.position = Vector2(400, 180)
	cx.theme = Tema.obter()
	fundo.add_child(cx)
	cx.add_child(PremioLuta.criar([["selo_diamante", 1], ["aco", 640], ["po_arcano", 80], ["selo_prata", 2], ["super_pocao", 1]], ["+320 XP de mago"]))
	await _foto("premio_raro_luta")
	cx.free()
	var f := ColunaLuz.festejar(fundo, [["tesouro_estelar", 1], ["tesouro_grimorio", 1], ["selo_ouro", 4]])
	_ok(f != null and _colunas(f) == 2, "a festa mostra só os raros")
	await _foto("premio_raro_torre")
	await create_timer(3.0).timeout
	_ok(not is_instance_valid(f), "e some sozinha")
	print("teste_premio_raro: ", "FALHOU (%d)" % falhas if falhas else "tudo certo, OK")
	quit(1 if falhas else 0)
