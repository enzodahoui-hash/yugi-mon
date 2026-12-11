extends SceneTree
## Efeitos visuais da batalha: força um golpe de cada um dos 7 elementos (com o fundo e o
## ambiente daquele elemento), uma carta, um desmaio e uma captura, e salva prints
## prints/efeito_<nome>.png. Também confere a opção "Efeitos: completo / reduzido" (config.cfg).

const ELEMENTOS := ["fogo", "agua", "floresta", "neve", "pantano", "vento", "pedra"]
## Efetividade forçada em alguns prints para mostrar os dois casos especiais.
const MULT := {"fogo": 2.0, "agua": 0.5}

var cena: Control


## Amostra de cada TIPO de golpe (um tipo por elemento; o fogo mostra dois).
const GOLPE_TIPO := {"fogo": ["brasa_arremessada", "coracao_magma"], "agua": ["jato_marinho"], "floresta": ["chicote_raiz"],
	"pedra": ["tremor_raso"], "vento": ["lamina_vento"], "neve": ["cristal_sedento"], "pantano": ["bolhas_acidas"]}


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_efeitos.json"  # nunca toca no save real
	Config.caminho = "user://teste_config_efeitos.cfg"  # nunca toca na configuração real
	Dados.garantir()

	# opção salva e relida do arquivo
	Config.definir_efeitos("reduzido")
	Config.recarregar()
	assert(Config.efeitos() == "reduzido", "a opção reduzido deveria voltar do config.cfg")
	Config.definir_efeitos("completo")
	Config.recarregar()
	assert(Config.efeitos_completos(), "a opção completo deveria voltar do config.cfg")

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var time: Array[Mistico] = [Mistico.criar("brasalim", 12, rng), Mistico.criar("marevoa", 12, rng), Mistico.criar("gelino", 12, rng)]
	cena = load("res://scenes/batalha.tscn").instantiate()
	cena.time_inicial = time
	cena.inimigo_inicial = Campanha.criar_selvagem(_especie_de("fogo"), 12, 3, rng)
	root.add_child(cena)
	await create_timer(0.45).timeout
	await _print("entrada")
	await _esperar_livre()

	for el in ELEMENTOS:
		cena._iniciar(time, Campanha.criar_selvagem(_especie_de(el), 12, 3, rng))
		await _esperar_livre()
		for m in time:
			m.hp = m.hp_max
		cena.arte_jog.caido = false
		cena.arte_jog.visible = true
		cena._dissolver(0.0, cena.arte_jog)
		await create_timer(0.6).timeout  # deixa o ambiente do elemento aparecer
		var ini: Mistico = cena.batalha.inimigo
		cena._fila.append({"tipo": "dano", "ini": true, "valor": 37, "mult": MULT.get(el, 1.0), "hp": ini.hp, "max": ini.hp_max, "el": el})
		cena._tocar_fila()
		var maximo := await _contar_durante(0.6 if MULT.get(el, 1.0) > 1.0 else 0.54)
		assert(maximo > 0, "golpe de %s deveria soltar partículas" % el)
		assert(cena._amb != null, "fundo de %s deveria ter partículas de ambiente" % el)
		await _print(el)
		await _esperar_livre()
		# golpe especial (escurece, aproxima o atacante, aura e golpe maior)
		cena._fila.append({"tipo": "dano", "ini": true, "valor": 60, "mult": 1.0, "hp": ini.hp, "max": ini.hp_max, "el": el, "especial": true})
		cena._tocar_fila()
		await create_timer(0.55).timeout
		await _print(el + "_carga")
		await create_timer(0.62).timeout
		await _print(el + "_especial")
		await _esperar_livre()
		assert(is_equal_approx(cena.tela.scale.x, 1.0), "a câmera deveria voltar ao normal depois do especial")
		# amostras de TIPO de golpe neste elemento (print no instante do impacto)
		for gid in GOLPE_TIPO.get(el, []):
			var g: Dictionary = Dados.golpes[gid]
			var n := 3 if g.has("acertos") else 1
			for k in n:
				cena._fila.append({"tipo": "dano", "ini": true, "valor": 22 if n > 1 else 48, "mult": 1.0, "hp": ini.hp, "max": ini.hp_max,
					"el": el, "gtipo": String(g.tipo), "i": k, "n": n, "especial": int(g.poder) >= 80})
			cena._tocar_fila()
			var lim := Time.get_ticks_msec() + 6000
			while cena.arte_ini.modulate.r < 2.5 and Time.get_ticks_msec() < lim:
				await process_frame
			for f in 3:
				await process_frame
			await _print_nome("golpe_%s_%s" % [g.tipo, el])
			await _esperar_livre()
		# os 3 golpes supremos do elemento, usados pela carta de verdade; print no pico (câmera lenta)
		for sid in ["supremo_" + el, "supremo_%s_2" % el, "supremo_%s_3" % el]:
			ini.hp_max = 9999
			ini.hp = 9999
			cena._hp_vis.ini = [9999, 9999]
			for m in time:
				m.hp = m.hp_max
				m.buffs.clear()
			cena._hp_vis.jog = [time[0].hp, time[0].hp_max]
			cena.arte_jog.caido = false
			cena._dissolver(0.0, cena.arte_jog)
			var bs: Batalha = cena.batalha
			bs.estado = Batalha.Estado.AGUARDANDO_JOGADOR
			bs.carta_usada_no_turno = false
			bs.supremo_usado = false
			bs.carta_atual = sid
			bs.mana = bs.mana_max
			cena._atualizar()
			cena._usar_carta()
			assert(bs.supremo_usado, "o golpe supremo %s deveria ter sido usado" % sid)
			var limite := Time.get_ticks_msec() + 9000
			while Engine.time_scale >= 1.0 and Time.get_ticks_msec() < limite:
				await process_frame
			assert(Engine.time_scale < 1.0, "o supremo %s deveria ter câmera lenta no impacto" % sid)
			var pico := Time.get_ticks_msec() + 140
			while Time.get_ticks_msec() < pico:
				await process_frame
			await _print_nome(sid)
			await _esperar_livre()
			assert(is_equal_approx(Engine.time_scale, 1.0), "a câmera lenta deveria acabar")

	# carta: Fusão Elemental voando até o centro
	var b: Batalha = cena.batalha
	b.estado = Batalha.Estado.AGUARDANDO_JOGADOR
	b.carta_usada_no_turno = false
	b.carta_atual = "fusao"
	b.mana = b.mana_max
	cena._atualizar()
	cena._usar_carta()
	await create_timer(1.45).timeout
	await _print("carta")
	await _esperar_livre()
	assert(b.mistico_ativo().buffs.has("fusao"), "a carta deveria ter sido usada pela regra normal")

	# desmaio do seu Místico (só visual)
	var a: Mistico = b.mistico_ativo()
	cena._fila.append({"tipo": "dano", "ini": false, "valor": a.hp, "mult": 1.0, "hp": 0, "max": a.hp_max, "el": "pedra"})
	cena._tocar_fila()
	await create_timer(1.0).timeout
	await _print("desmaio")
	await _esperar_livre()
	await create_timer(0.6).timeout
	var prog: float = (cena.arte_jog.material as ShaderMaterial).get_shader_parameter("progresso")
	assert(prog > 0.9, "o Místico caído deveria estar dissolvido (%s)" % prog)

	# captura com selo de ouro
	b.inimigo.hp = 0
	b._verificar()
	assert(b.estado == Batalha.Estado.CAPTURA)
	cena._mostrar_captura()
	await create_timer(0.3).timeout
	await _print("escolha_selo")
	cena._tentar("ouro")
	await create_timer(1.1).timeout
	await _print("captura")
	await create_timer(2.5).timeout

	# modo reduzido: golpe sem partículas
	Config.definir_efeitos("reduzido")
	for c in cena.sobreposicao.get_children():
		c.queue_free()  # fecha a janela de fim da captura
	cena._iniciar(time, Campanha.criar_selvagem(_especie_de("fogo"), 12, 3, rng))
	await _esperar_livre()
	await create_timer(1.2).timeout
	var ini2: Mistico = cena.batalha.inimigo
	cena._fila.append({"tipo": "dano", "ini": true, "valor": 12, "mult": 1.0, "hp": ini2.hp, "max": ini2.hp_max, "el": "fogo"})
	cena._tocar_fila()
	assert(await _contar_durante(0.6) == 0, "no modo reduzido o golpe não solta partículas")
	await _esperar_livre()
	Config.definir_efeitos("completo")

	# nada fica acumulado depois dos efeitos
	await create_timer(1.5).timeout
	assert(cena.camada_fx.get_child_count() <= 2, "efeitos deveriam sumir sozinhos (%d)" % cena.camada_fx.get_child_count())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	print("EFEITOS OK")
	quit()


func _especie_de(el: String) -> String:
	for id in Dados.especies:
		if String(Dados.especies[id].elementos[0]) == el:
			return id
	return Dados.especies.keys()[0]


func _particulas(no: Node) -> int:
	var n := 0
	for c in no.get_children():
		if c is CPUParticles2D:
			n += 1
	return n


## Espera `seg` segundos e devolve o maior número de emissores vistos na camada de golpes.
func _contar_durante(seg: float) -> int:
	var maximo := 0
	var fim := Time.get_ticks_msec() + int(seg * 1000)
	while Time.get_ticks_msec() < fim:
		maximo = maxi(maximo, _particulas(cena.camada_fx))
		await process_frame
	return maximo


func _esperar_livre() -> void:
	for i in 600:
		if not cena._tocando:
			return
		await process_frame


func _print(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/efeito_%s.png" % nome)


func _print_nome(nome: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png("res://prints/%s.png" % nome)
