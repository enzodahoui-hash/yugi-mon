extends SceneTree
## Ferramenta: acha lutas para o Enigma de Duelo. PARTE=0 a 2 e QUANTAS por parte; SEG = tempo máximo.
## Só serve a luta em que o Auto e o "golpe mais forte" perdem e uma busca com desvios ao acaso vence de vez em quando.

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	Jogador.caminho_save = "user://gerar_enigmas.json"
	Dados.garantir()
	EnigmaDuelo._cfg = {"lutas": []}
	var parte := int(OS.get_environment("PARTE"))
	var quantas := int(OS.get_environment("QUANTAS"))
	var seg := int(OS.get_environment("SEG"))
	rng.seed = 7000 + parte
	var bases: Array = Dados.especies.keys().filter(func(x):
		var e: Dictionary = Dados.especies[x]
		return Progressao.especie_base(x) == x and e.raridade in ["comum", "incomum", "rara", "epica"] and not e.get("arte_pendente", false) and not e.has("festa") and not e.get("so_saga", false))
	var t0 := Time.get_ticks_msec()
	var n := 0
	var vistas := 0
	while n < quantas and Time.get_ticks_msec() - t0 < seg * 1000:
		vistas += 1
		var p := _sortear(bases)
		if _ganha(p, "auto") or _ganha(p, "forte"):
			continue
		var melhor: Array = []
		var v := 0
		var total := 36
		for k in total:
			var s := _tentar(p, 0.35)
			if not s.is_empty():
				v += 1
				if melhor.is_empty() or s.size() < melhor.size():
					melhor = s
			if k == 11 and v >= 5:  # fácil demais
				break
		if v < 2 or v > 8:
			continue
		p["solucao"] = melhor
		p["taxa"] = snappedf(float(v) / total, 0.01)
		n += 1
		print("ENIGMA ", JSON.stringify(p))
	print("vistas %d, achadas %d em %d s" % [vistas, n, (Time.get_ticks_msec() - t0) / 1000])
	quit()


func _sortear(bases: Array) -> Dictionary:
	var lados: Array = []
	var usados: Array = []
	for l in 2:
		var t: Array = []
		while t.size() < 3:
			var b := String(bases[rng.randi() % bases.size()])
			if b in usados:
				continue
			usados.append(b)
			var nv := 30 + (rng.randi_range(0, 3) if l == 1 else 0)
			var m := Mistico.criar(Rivais.forma(b, nv), nv, rng)
			m.sortear_golpes(rng)
			t.append([m.especie_id, nv, m.golpes])
		lados.append(t)
	var cartas := ["furia_arcana", "escudo_runas", "maldicao", "bencao", "oleo_arcano", "brasa_viva", "mare_serena", "muralha_basalto", "passo_do_vento", "toque_glacial", "raiz_sedenta", "nevoa_toxica"]
	var d: Array = []
	var dr: Array = []
	for k in 4:
		d.append(cartas.pop_at(rng.randi() % cartas.size()))
	for k in 2:
		dr.append(["furia_arcana", "escudo_runas", "bencao", "maldicao"][rng.randi() % 4])
	return {"time": lados[0], "rival": lados[1], "deck": d, "deck_rival": dr, "rodadas": rng.randi_range(5, 8), "semente": rng.randi_range(1, 99999)}


func _ganha(p: Dictionary, como: String) -> bool:
	if como == "forte":
		return not _tentar(p, 0.0).is_empty()
	var b := EnigmaDuelo.batalha(p)
	b.comecar()
	var k := 0
	while b.pode_agir() and k < 200:
		k += 1
		b.acao_do_plano()
	return b.estado == Batalha.Estado.VITORIA


## Joga uma vez, desviando do golpe mais forte com chance `eps`. Devolve as jogadas se venceu.
func _tentar(p: Dictionary, eps: float) -> Array:
	var b := EnigmaDuelo.batalha(p)
	b.comecar()
	var feitas: Array = []
	var k := 0
	while b.pode_agir() and k < 120:
		k += 1
		var a: Array = []
		if b.pode_usar_carta() and rng.randf() < (0.6 if eps > 0.0 else 1.0):
			var vivos: Array = range(b.inimigos.size()).filter(func(i): return not b.inimigos[i].caido())
			var i_mao := rng.randi() % b.mao.size() if eps > 0.0 else 0
			a = ["c", i_mao, vivos[rng.randi() % vivos.size()] if eps > 0.0 else vivos[0]]
			if EnigmaDuelo.jogar(b, a):
				feitas.append(a)
				if not b.pode_agir():
					break
		var ops := _opcoes(b)
		if ops.is_empty():
			return []
		a = ops[rng.randi() % ops.size()][1] if rng.randf() < eps else ops[0][1]
		if not EnigmaDuelo.jogar(b, a):
			return []
		feitas.append(a)
	return feitas if b.estado == Batalha.Estado.VITORIA else []


func _opcoes(b: BatalhaEstrategica) -> Array:
	var m := b.atual
	var r: Array = []
	for i in m.golpes.size():
		var gid := String(m.buffs.carga.golpe) if m.buffs.has("carga") else String(m.golpes[i])
		if not m.buffs.has("carga") and not b.golpe_usavel(m, gid):
			if not b.sem_golpe_usavel(m):
				continue
			gid = Batalha.GOLPE_IMPROVISO
		for alvo in b.alvos_validos(m, gid):
			var d := float(b.dano_estimado(m, alvo, gid))
			if d >= alvo.hp:
				d *= 1.5
			r.append([d, ["g", i, b.inimigos.find(alvo)]])
	if r.is_empty():  # não alcança ninguém: anda para a frente
		for y in 3:
			for x in 3:
				if b.quem_esta(b.time, Vector2i(x, y)) == null:
					r.append([-x, ["m", x, y]])
	r.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
	return r
