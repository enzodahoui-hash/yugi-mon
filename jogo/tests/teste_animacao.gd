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
	_checar(Dados.especies.grimorix.anim == "voa", "Grimórix voa")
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
	tela.queue_free()


func _print(nome: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/%s.png" % nome)
