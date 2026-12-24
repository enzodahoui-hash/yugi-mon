extends SceneTree
## Fase J (docs/briefings/animacao-batalha.md): criaturas vivas e arena 2.5D.
## J1: "anim" em todas as espécies, estilo lido pela arte, contorno do elemento (buff, carga, Medidor cheio),
## material de criatura viva, opção de animações. Com vídeo, salva prints anim_<prefixo>_*.png;
## o prefixo vem da variável de ambiente ANIM_PREFIXO (padrão "depois"; "antes" para o código antigo).

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_animacao.json"  # nunca toca no save real
	Config.caminho = "user://teste_config_animacao.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	Config.recarregar()
	Dados.garantir()
	rng.seed = 9909
	if OS.get_environment("ANIM_PREFIXO") != "antes":
		_j1()
		await _j2()
		await _j3()
	if DisplayServer.get_name() != "headless" and has_method("_prints"):
		await call("_prints")
	print("ANIMACAO %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _j1() -> void:
	var conta := {}
	for id in Dados.especies:
		var a := String(Dados.especies[id].get("anim", ""))
		_checar(a in ["anda", "voa", "nada", "pesado", "inquieto"], "%s tem anim válido (%s)" % [id, a])
		conta[a] = int(conta.get(a, 0)) + 1
	_checar(Dados.especies.ventrilho.anim == "voa" and Dados.especies.botinho.anim == "nada", "ave voa, boto nada")
	_checar(Dados.especies.socalim.anim == "inquieto" and Dados.especies.jabutita.anim == "pesado", "lutador inquieto, jabuti pesado")
	_checar(Dados.especies.grimorix.anim == "voa", "Grimorix voa")
	print("anim: %s" % conta)
	var arte := ArteCriatura.new()
	root.add_child(arte)
	arte.especie_id = "ventrilho"
	_checar(arte.estilo == "voa", "a arte lê o estilo da espécie")
	_checar(arte.material is ShaderMaterial and (arte.material as ShaderMaterial).shader.resource_path.ends_with("criatura_viva.gdshader"), "toda criatura usa o material de criatura viva")
	arte.queue_free()
	var m := Mistico.criar("brasalim", 10, rng)
	_checar(not ArteCriatura.deve_brilhar(m), "sem buff: sem contorno")
	m.buffs.barreira = {"turnos": 2, "valor": 10}
	_checar(ArteCriatura.deve_brilhar(m), "com barreira: contorno do elemento")
	m.buffs.clear()
	m.buffs.veneno = {"turnos": 2, "valor": 5}
	_checar(not ArteCriatura.deve_brilhar(m), "estado ruim não acende")
	_checar(ArteCriatura.deve_brilhar(m, true), "Medidor cheio acende")
	m.buffs.carga = {"turnos": 3, "valor": 0, "golpe": "investida"}
	m.hp = 0
	_checar(not ArteCriatura.deve_brilhar(m), "caído não brilha")
	_checar(Config.animacoes_completas(), "padrão: animações completas")
	Config.definir_animacoes("reduzidas")
	Config.recarregar()
	_checar(not Config.animacoes_completas(), "opção de animações reduzidas salva")
	Config.definir_animacoes("completas")


## J2: as ações só mexem na pose (nunca em posição/escala do nó) e voltam ao normal sozinhas.
func _j2() -> void:
	var a := ArteCriatura.new()
	a.size = Vector2(300, 300)
	root.add_child(a)
	a.especie_id = "socalim"
	await process_frame
	var pos := a.position
	var m := Mistico.criar("socalim", 20, rng)
	var d := AnimAcao.antecipar(a, m, true)
	_checar(d > 0.1 and d < 0.5, "antecipação do lutador tem os socos (%.2f s)" % d)
	_checar(AnimAcao.antecipar(a, Mistico.criar("ventrilho", 20, rng), false) <= 0.12, "antecipação comum é curta")
	AnimAcao.disparar(a, true)
	AnimAcao.levar_dano(a, true, true)
	AnimAcao.voltar(a)
	AnimAcao.vitoria(a)
	await create_timer(1.6).timeout
	_checar(a.pose_desloc.length() < 0.5 and a.pose_esmaga.distance_to(Vector2.ONE) < 0.01 and absf(a.pose_giro) < 0.01, "pose volta ao normal")
	_checar(a.position == pos and a.scale == Vector2.ONE, "ações não mexem na posição nem na escala do nó")
	AnimAcao.desmaiar(a)
	await create_timer(0.6).timeout
	_checar(a.pose_giro > 0.6 and a.self_modulate.r < 0.7, "desmaio tomba e tira a cor")
	AnimAcao.zerar(a)
	_checar(a.pose_giro == 0.0 and a.self_modulate == Color.WHITE, "zerar desfaz o desmaio")
	var tempos := AnimAcao.evoluir(a)
	_checar(float(tempos[0]) < float(tempos[1]), "evolução tem pico antes do fim")
	await create_timer(1.6).timeout
	_checar(a.pose_esmaga.distance_to(Vector2.ONE) < 0.01 and a.self_modulate == Color.WHITE, "evolução termina normal")
	a.queue_free()


## J3: chão em perspectiva, câmera só com animações completas, batalha inteira com as reduzidas.
func _j3() -> void:
	var tela := _tela_estrategica()
	root.add_child(tela)
	await process_frame
	var tras := tela.pos_casa(true, Vector2i(1, 0))
	var frente := tela.pos_casa(true, Vector2i(1, 2))
	_checar(tela.escala_casa(Vector2i(0, 0)) == 0.82 and is_equal_approx(tela.escala_casa(Vector2i(0, 1)), 0.91) and is_equal_approx(tela.escala_casa(Vector2i(0, 2)), 1.0), "linhas 0,82 / 0,91 / 1,0")
	_checar(tras.y < frente.y and absf(tras.x - 640.0) < absf(frente.x - 640.0), "linha de trás mais alta e mais junta (trapézio)")
	tela._camera(Vector2(300, 300), 1.13, 0.025, 0.01)
	await _esperar()
	_checar(tela.palco.scale.x > 1.1 and absf(tela.palco.rotation) > 0.01, "câmera aproxima e gira (%s, %s)" % [tela.palco.scale, tela.palco.rotation])
	var folga := (tela.palco.scale.x - 1.0) * 640.0
	_checar(absf(tela.palco.position.x) <= folga, "câmera não mostra a borda")
	tela._camera_volta(0.01)
	await _esperar()
	_checar(tela.palco.scale == Vector2.ONE and tela.palco.position == Vector2.ZERO, "câmera volta")
	Config.definir_animacoes("reduzidas")
	tela._camera(Vector2(300, 300), 1.13, 0.025, 0.01)
	await _esperar()
	_checar(tela.palco.scale == Vector2.ONE, "animações reduzidas: sem câmera")
	tela._process(0.5)
	_checar(tela.fundo.position == TelaEstrategica.FUNDO_POS, "animações reduzidas: sem paralaxe")
	tela.queue_free()
	# uma batalha inteira com as animações reduzidas, em velocidade alta
	var t2 := _tela_estrategica()
	root.add_child(t2)
	await process_frame
	t2.comecar_luta()
	Engine.time_scale = 20.0
	var b := t2.batalha
	for i in 200000:
		if b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA] and not t2.tocando:
			break
		if not t2.tocando and b.pode_agir():
			t2.jogar_automatico()
		await process_frame
	Engine.time_scale = 1.0
	_checar(b.estado in [Batalha.Estado.VITORIA, Batalha.Estado.DERROTA], "batalha termina com animações reduzidas")
	t2.queue_free()
	Config.definir_animacoes("completas")


## Alguns quadros e um pouco de tempo: com janela o 1º quadro pode passar de 0,1 s e o timer
## venceria antes de o tween dar o primeiro passo.
func _esperar() -> void:
	for i in 4:
		await process_frame
	await create_timer(0.1).timeout


func _tela_estrategica() -> TelaEstrategica:
	var t: Array[Mistico] = []
	for id in ["ventrilho", "silvanteon", "jabutita"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		t.append(m)
	var ini: Array[Mistico] = []
	for id in ["botareu", "socalim", "nevascor"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		ini.append(m)
	var tela := TelaEstrategica.new()
	tela.time_jogador = t
	tela.time_inimigo = ini
	tela.modo = Modos.modo("mago")
	tela.nome_adversario = "Treinadora Vela"
	return tela


func _prints() -> void:
	var pre := OS.get_environment("ANIM_PREFIXO")
	if pre == "":
		pre = "depois"
	# galeria: um de cada estilo, lado a lado
	var fundo := ColorRect.new()
	fundo.color = Color("#2a2440")
	fundo.size = Vector2(1280, 720)
	root.add_child(fundo)
	var ids := ["ventrilho", "botareu", "jabutita", "socalim", "silvanteon", "grimorix", "ciclonarca", "nevascor"]
	var artes: Array = []
	for i in ids.size():
		var a := ArteCriatura.new()
		a.size = Vector2(280, 280)
		a.position = Vector2(30 + (i % 4) * 310, 60 + int(i / 4) * 330)
		fundo.add_child(a)
		a.especie_id = ids[i]
		if i == 4 and "brilho" in a:
			a.brilho = 1.0  # com buff
		var l := Tema.label("%s (%s)" % [Dados.especies[ids[i]].nome, String(Dados.especies[ids[i]].get("anim", "-"))], 16, Color.WHITE, true)
		l.position = a.position + Vector2(10, 280)
		fundo.add_child(l)
		artes.append(a)
	var c := Mistico.criar("ciclonarca", 30, rng)
	c.virar_cintilante(rng)
	artes[6].de_mistico(c)
	for i in 40:
		await process_frame
	await _print("anim_%s_galeria" % pre)
	for i in 50:  # meio ciclo depois: respiração, voo e balanço em outro ponto
		await process_frame
	await _print("anim_%s_galeria_2" % pre)
	fundo.queue_free()
	# batalha estratégica com um buff ativo
	var t: Array[Mistico] = []
	for id in ["ventrilho", "silvanteon", "jabutita"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		t.append(m)
	var ini: Array[Mistico] = []
	for id in ["botareu", "socalim", "nevascor"]:
		var m := Mistico.criar(id, 30, rng)
		m.sortear_golpes(rng)
		ini.append(m)
	t[1].buffs.barreira = {"turnos": 3, "valor": 20}
	var tela := TelaEstrategica.new()
	tela.time_jogador = t
	tela.time_inimigo = ini
	tela.modo = Modos.modo("mago")
	tela.nome_adversario = "Treinadora Vela"
	root.add_child(tela)
	tela.comecar_luta()
	for i in 60:
		await process_frame
	await _print("anim_%s_estrategica" % pre)
	if pre == "depois":  # J2: poses no meio das ações
		var aj: ArteCriatura = tela._arte[t[2]]
		var ai: ArteCriatura = tela._arte[ini[1]]
		AnimAcao.antecipar(aj, t[2], false)
		AnimAcao.levar_dano(ai, true, true)
		AnimAcao.desmaiar(tela._arte[ini[2]])
		AnimAcao.vitoria(tela._arte[t[0]])
		await create_timer(0.1).timeout
		await _print("anim_j2_acoes")
		# J3: câmera de supremo sobre o atacante
		tela._camera(tela._centro(t[2]).lerp(tela._centro(ini[0]), 0.35), 1.13, -0.025, 0.05)
		await create_timer(0.2).timeout
		await _print("anim_j3_camera")
		tela._camera_volta(0.01)
		tela.visible = false  # as Opções não abrem por cima da batalha no jogo
		var op := TelaOpcoes.new()
		root.add_child(op)
		await _print("anim_j3_opcoes")
		op.queue_free()
	tela.queue_free()


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
