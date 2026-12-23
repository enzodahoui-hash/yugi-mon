extends SceneTree
## Arena das raids: com 3, 6 e 9 Místicos em campo, ninguém tampa ninguém, tudo cabe entre o topo e o
## painel, o chefe fica fora do espaço do time e o toque escolhe a criatura certa.

var falhas := 0
var rng := RandomNumberGenerator.new()
const IDS := ["brasoberano", "glaciomar", "silvanteon", "monturrak", "ciclonarca", "mangrakor", "nevascor", "brasalim", "marevoa"]


func _ok(c: bool, txt: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU: ", txt)


func _initialize() -> void:
	Dados.garantir()
	rng.seed = 7
	_rodar.call_deferred()


## Caixa do corpo na tela (a arte tem folga nas bordas do quadro).
func _corpo(t: TelaEstrategica, m: Mistico) -> Rect2:
	var l: float = t.TAM * t._escala(m)
	var pe: Vector2 = t._pe(m)
	return Rect2(pe - Vector2(l * 0.36, l * 0.84), Vector2(l * 0.72, l * 0.84))


func _foto(nome: String) -> void:
	for i in 8:
		await process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://prints/raid_arena_%s.png" % nome)


func _rodar() -> void:
	Config.caminho = "user://teste_arena_raid.cfg"
	Config.recarregar()
	for n in [3, 6, 9]:
		await _cena(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Config.caminho))
	print("ARENA RAID OK" if falhas == 0 else "ARENA RAID COM %d FALHAS" % falhas)
	quit(0 if falhas == 0 else 1)


func _cena(n: int) -> void:
	var f := {"estrelas": 4, "chefe": Raids.escolher_chefe(4, "fogo", rng), "tipo": "fogo", "x": 1, "y": 1}
	var t := TelaEstrategica.new()
	t.jogador = Jogador.novo("Teste", "fogo", rng)
	for i in n:
		t.time_jogador.append(Mistico.criar(IDS[i], 45, rng))
	t.raid_chefe = Raids.criar_chefe(f, 45, n, rng)
	t.raid_info = Raids.info(f)
	t.modo = Modos.modo("raid")
	t.auto_desvio = "perfeito"
	t.entrada_animada = false
	root.add_child(t)
	await process_frame
	if n == 9:
		await _foto("9_formacao")
	for a in t.time_jogador:
		var ca := _corpo(t, a)
		_ok(ca.position.y >= 116 and ca.end.y <= t.PAINEL_Y - 36, "%d em campo: %s cabe na altura" % [n, a.nome])
		_ok(ca.position.x >= 200, "%d em campo: %s não cobre o registro" % [n, a.nome])
		_ok(not ca.intersects(_corpo(t, t.raid_chefe)), "%d em campo: %s longe do chefe" % [n, a.nome])
		_ok(t._criatura_sob(t._centro(a), t.time_jogador) == a, "%d em campo: o toque acha %s" % [n, a.nome])
		_ok(t._casa_sob(t._centro(a) + Vector2(0, 30), true) == t.batalha.casa[a], "%d em campo: soltar em %s acha a casa" % [n, a.nome])
		var tapado := 0.0
		for b in t.time_jogador:
			if b != a and t.batalha.casa[b].y > t.batalha.casa[a].y:
				tapado += ca.intersection(_corpo(t, b)).get_area() / ca.get_area()
		_ok(tapado < 0.15, "%d em campo: %s com %d%% do corpo tapado" % [n, a.nome, roundi(tapado * 100)])
	t.comecar_luta()
	for i in 4000:
		if not t.tocando and t.batalha.pode_agir():
			break
		await process_frame
	var b: BatalhaRaid = t.batalha
	_ok(t.faixa_ordem.position.x >= 300 and t.faixa_ordem.position.x + t.faixa_ordem.size.x <= 1004, "%d em campo: a fila de turnos cabe" % n)
	if b.pode_agir():
		t.escolher_golpe(0)
		for l in t._rotulos_alvo:
			_ok(l.position.y >= 168, "%d em campo: o dano previsto não cobre a barra do chefe" % n)
	await create_timer(0.3).timeout
	await _foto(str(n))
	if n == 9:  # o resumo da vitória não cobre o time
		for m in t.time_jogador:
			t.resumo.por[m] = {"causado": 100, "recebido": 20, "criticos": 1, "derrubou": 0, "golpes": 2}
		t._mostrar_resumo(true)
		await create_timer(0.8).timeout
		var rs: Control = t.camada_ui.get_node("Resumo")
		for m in t.time_jogador:
			_ok(_corpo(t, m).end.x <= rs.position.x + 4.0, "o resumo não cobre %s" % m.nome)
		_ok(rs.position.x + rs.size.x <= 1280.0, "o resumo cabe na tela")
		await _foto("9_resumo")
	t.queue_free()
	await process_frame
