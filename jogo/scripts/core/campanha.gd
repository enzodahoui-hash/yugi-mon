class_name Campanha
extends RefCounted
## Ordem dos reinos e regras de encontros (GDD 3, 4.4, 4.5).

static var _cache_listas: Dictionary = {}  # listas dos sorteios especiais (refeitas se o nº de espécies mudar)


## Ordem da campanha a partir do elemento inicial:
## reino natal → reinos que o inicial vence → neutros → reinos que o vencem, e o nêmesis por último.
static func ordem_reinos(inicial: String) -> Array:
	Dados.garantir()
	var nemesis: String = Dados.reinos.nemesis[inicial]
	var vence: Array = Dados.elementos[inicial].forte_contra.filter(func(e): return Dados.reinos.reinos.has(e))
	var perde: Array = Dados.counters_de(inicial).filter(func(e): return Dados.reinos.reinos.has(e))
	var ordem: Array = [inicial]
	ordem.append_array(vence)
	for r in Dados.reinos.reinos:
		if r != inicial and not r in vence and not r in perde:
			ordem.append(r)
	for r in perde:
		if r != nemesis:
			ordem.append(r)
	ordem.append(nemesis)
	return ordem


## Chance de encontro a cada passo em área de encontro, conforme a Percepção.
static func chance_encontro(percepcao: int) -> float:
	var c: Dictionary = Dados.progressao.encontros
	return minf(c.chance_max, c.chance_por_passo_base + percepcao * c.chance_por_ponto_percepcao)


## Nível de um selvagem da grama: varia de filhote até um pouco acima do time (faixas em progressao.json → encontros).
## `piso`: o menor nível do lugar (o Ermo não tem filhote de nível 1).
static func nivel_selvagem(id: String, nivel_time: int, percepcao: int, rng: RandomNumberGenerator, piso := 1) -> int:
	var enc: Dictionary = Dados.progressao.encontros
	if nivel_time < int(enc.variado_desde) or String(Dados.especies[id].raridade) in Dados.LENDARIAS:
		return nivel_encontro(nivel_time, percepcao, rng)
	var total := 0.0
	for f in enc.faixas_nivel:
		total += float(f[0])
	var r := rng.randf() * total
	var faixa: Array = enc.faixas_nivel[-1]
	for f in enc.faixas_nivel:
		r -= float(f[0])
		if r <= 0.0:
			faixa = f
			break
	var n := roundi(nivel_time * rng.randf_range(float(faixa[1]), float(faixa[2])))
	if float(faixa[1]) >= 1.0:
		n = nivel_time + rng.randi_range(1, int(enc.forte_ate)) + int(percepcao / 10)
	return clampi(maxi(n, nivel_minimo_da_forma(id)), piso, int(Dados.progressao.mistico.nivel_max))


## Forma evoluída não aparece abaixo do nível em que a anterior evolui.
static func nivel_minimo_da_forma(id: String) -> int:
	var linha := Dados.linha_de(id)
	var i := linha.find(id)
	if i <= 0:
		return 1
	var ev = Dados.especies[String(linha[i - 1])].get("evolucao")
	return int(ev.get("nivel", 1)) if ev is Dictionary else 1


static func eh_filhote(nivel: int, nivel_time: int) -> bool:
	var enc: Dictionary = Dados.progressao.encontros
	return nivel_time >= int(enc.variado_desde) and nivel <= nivel_time * float(enc.filhote_ate)


## Nível que paga XP, Pó e Aço: selvagem abaixo do time paga pela média entre os dois, para a variação não atrasar ninguém.
static func nivel_do_premio(b: Batalha) -> int:
	var s := 0
	for m in b.time:
		s += m.nivel
	var media: int = s / maxi(1, b.time.size())
	return b.inimigo.nivel if b.inimigo.nivel >= media else (b.inimigo.nivel + media + 1) / 2


## Nível da criatura encontrada: acompanha o jogador (a espécie não fica mais forte por região).
static func nivel_encontro(nivel_jogador: int, percepcao: int, rng: RandomNumberGenerator) -> int:
	var v: int = Dados.progressao.encontros.variacao_nivel
	var bonus := int(percepcao / 10)
	return clampi(nivel_jogador + rng.randi_range(-v, v) + bonus, 1, int(Dados.progressao.mistico.nivel_max))


## Sorteia a espécie de um encontro. Peso por raridade; lendária não entra aqui (sortear_lendaria).
## pref_elemento: elemento do reino; as espécies dele pesam peso_elemento_reino (só nos sorteios especiais).
static var mult_raras := 1.0  # Poção do Faro (Pocoes.aplicar)


static func sortear_especie(especies_area: Array, nivel_jogador: int, percepcao: int, rng: RandomNumberGenerator, pref_elemento := "") -> String:
	var pesos := {"comum": 60.0, "incomum": 28.0, "rara": (9.0 + percepcao * 0.1) * mult_raras, "epica": (2.5 + percepcao * 0.05) * mult_raras, "lendaria": 0.0, "mitica": 0.0, "suprema": 0.0}
	var total := 0.0
	var pref := float(Dados.progressao.encontros.get("peso_elemento_reino", 1.0)) if pref_elemento != "" else 1.0
	var ps: Array[float] = []
	for id in especies_area:
		var p := _peso(id, pesos, nivel_jogador)
		if pref_elemento != "" and pref_elemento in Dados.especies[id].elementos:
			p *= pref
		p *= Eventos.peso(id)  # tipo do dia: 3× mais comum
		ps.append(p)
		total += p
	if total <= 0.0:
		return especies_area[0]
	var r := rng.randf() * total
	for i in especies_area.size():
		var id: String = especies_area[i]
		r -= ps[i]
		if r <= 0.0:
			return id
	return especies_area[-1]


static func _peso(id: String, pesos: Dictionary, nivel_jogador: int) -> float:
	var e: Dictionary = Dados.especies[id]
	if nivel_jogador < int(e.get("nivel_minimo_jogador", 0)) or e.get("na_natureza", true) == false:
		return 0.0
	var p := float(pesos.get(e.raridade, 1.0))
	if e.raridade in Dados.LENDARIAS:
		return p  # L6: lendárias não mudam
	var enc: Dictionary = Dados.progressao.encontros
	var est := Dados.estagio(id)
	var nmin: Array = enc.get("nivel_min_estagio", [])
	if est < nmin.size() and nivel_jogador < int(nmin[est]):
		return 0.0
	var pe: Array = enc.get("peso_estagio", [])
	return p * (float(pe[est]) if est < pe.size() else 1.0)


## Lendárias que podem sair da grama em qualquer reino (pedido do dono em 24/12). Mítica não: só na Fenda Mítica.
static func lendarias_selvagens() -> Array:
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.raridade) == "lendaria" and not id in Raids.dados().chefe_exclui and e.get("na_natureza", true) != false and not e.get("arte_pendente", false):
			r.append(id)
	return r


static func chance_lendaria(nivel_jogador: int) -> float:
	var enc: Dictionary = Dados.progressao.encontros
	return float(enc.lendaria_chance) if nivel_jogador >= int(enc.lendaria_nivel_min_jogador) else 0.0


## Do nível 20 em diante, a mesma chance em todo encontro da grama (números em progressao.json → encontros). Sorteio igual entre todas. "" = não foi desta vez. A Vigília não usa: lendária é para quem está jogando.
static func sortear_lendaria(j: Jogador, rng: RandomNumberGenerator) -> String:
	if not vem_lendaria(j, chance_lendaria(j.nivel), rng):
		return ""
	var l := lendarias_selvagens()
	return String(l[rng.randi_range(0, l.size() - 1)]) if not l.is_empty() else ""


## Quantos encontros faltam, no máximo, para a próxima lendária da grama. A primeira da vida vem mais cedo.
static func garantia_lendaria(j: Jogador) -> int:
	var enc: Dictionary = Dados.progressao.encontros
	var teto := int(enc.lendaria_garantia if int(j.diario.get("lendarias_grama", 0)) > 0 else enc.lendaria_primeira)
	return maxi(1, teto - int(j.diario.get("sem_lendaria", 0)))


## Um encontro na grama, contado: vem lendária? Pela chance ou porque a garantia chegou.
static func vem_lendaria(j: Jogador, chance: float, rng: RandomNumberGenerator) -> bool:
	if chance <= 0.0:
		return false
	if rng.randf() < chance or garantia_lendaria(j) <= 1:
		j.diario["sem_lendaria"] = 0
		j.diario["lendarias_grama"] = int(j.diario.get("lendarias_grama", 0)) + 1
		return true
	j.diario["sem_lendaria"] = int(j.diario.get("sem_lendaria", 0)) + 1
	return false


## Dragões que podem aparecer em qualquer reino: as primeiras formas.
static func dragoes_selvagens() -> Array:
	if int(_cache_listas.get("dragoes_selvagens_n", -1)) == Dados.especies.size():
		return _cache_listas["dragoes_selvagens"]
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("classe", "")) == "dragao" and Progressao.especie_base(id) == id:
			r.append(id)
	_cache_listas["dragoes_selvagens_n"] = Dados.especies.size()
	_cache_listas["dragoes_selvagens"] = r
	return r


## Insetos (não evoluem) que podem aparecer em qualquer reino (L1). Lendárias e as fora da natureza não entram.
static func insetos_selvagens() -> Array:
	if int(_cache_listas.get("insetos_selvagens_n", -1)) == Dados.especies.size():
		return _cache_listas["insetos_selvagens"]
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("classe", "")) == "inseto" and not e.raridade in Dados.LENDARIAS and e.get("na_natureza", true) != false:
			r.append(id)
	_cache_listas["insetos_selvagens_n"] = Dados.especies.size()
	_cache_listas["insetos_selvagens"] = r
	return r


## Autômatos (tipo Metal) de 1ª forma que podem aparecer em qualquer reino (L1).
static func automatos_selvagens() -> Array:
	if int(_cache_listas.get("automatos_selvagens_n", -1)) == Dados.especies.size():
		return _cache_listas["automatos_selvagens"]
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("classe", "")) == "automato" and not e.raridade in Dados.LENDARIAS and Progressao.especie_base(id) == id:
			r.append(id)
	_cache_listas["automatos_selvagens_n"] = Dados.especies.size()
	_cache_listas["automatos_selvagens"] = r
	return r


## Lutadores que treinam nas arenas e escolas: os que não são lendários e não estão na forma final.
static func lutadores_arena() -> Array:
	if int(_cache_listas.get("lutadores_arena_n", -1)) == Dados.especies.size():
		return _cache_listas["lutadores_arena"]
	var r: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("classe", "")) == "lutador" and not e.raridade in Dados.LENDARIAS and e.has("evolucao"):
			r.append(id)
	_cache_listas["lutadores_arena_n"] = Dados.especies.size()
	_cache_listas["lutadores_arena"] = r
	return r


## Sorteia o encontro de uma área: às vezes (raro) um dragão de qualquer reino, senão uma espécie da área.
## Em área de pedra ou terra (area_de_lutadores), 1 em 40 encontros é um lutador (provisório até as escolas).
## Fase L1: dragão, inseto e autômato em toda zona (chance_dragao, chance_inseto, chance_automato), com a espécie
## do elemento do reino pesando ×3. Lutadores: chance_lutador (zero desde a Maratona 2: são das escolas).
static func sortear_encontro(especies_area: Array, nivel_jogador: int, percepcao: int, rng: RandomNumberGenerator, area_lutadores := false, elemento_reino := "") -> String:
	var enc: Dictionary = Dados.progressao.encontros
	for par in [["chance_dragao", dragoes_selvagens()], ["chance_inseto", insetos_selvagens()], ["chance_automato", automatos_selvagens()]]:
		var chance := float(enc.get(par[0], 0.0))
		if chance > 0.0 and rng.randf() < chance and not (par[1] as Array).is_empty():
			var id := sortear_especie(par[1], nivel_jogador, percepcao, rng, elemento_reino)
			if _peso(id, {"comum": 1.0, "incomum": 1.0, "rara": 1.0, "epica": 1.0}, nivel_jogador) > 0.0:
				return id
	var cl := float(enc.get("chance_lutador", 0.0))
	if area_lutadores and cl > 0.0 and rng.randf() < cl:
		var lut := lutadores_arena()
		if not lut.is_empty():
			return sortear_especie(lut, nivel_jogador, percepcao, rng, elemento_reino)
	return sortear_especie(especies_area, nivel_jogador, percepcao, rng)


## Elemento do reino de um mapa ("reino_fogo" → "fogo"; Ozne e interiores → "").
static func elemento_do_mapa(mapa_id: String) -> String:
	var el := mapa_id.trim_prefix("reino_")
	return el if el != mapa_id and Dados.ELEMENTOS_REINO.has(el) else ""


## A área é de pedra ou terra? (todo o mapa listado em lutador_mapas ou zona com palavra de lutador_zonas_com)
static func area_de_lutadores(mapa_id: String, nome_zona: String) -> bool:
	var enc: Dictionary = Dados.progressao.encontros
	if mapa_id in enc.get("lutador_mapas", []):
		return true
	for palavra in enc.get("lutador_zonas_com", []):
		if nome_zona.contains(String(palavra)):
			return true
	return false


## Cria um selvagem com força ajustada ao tamanho do time (balanceado para 3 contra 1).
## Easter egg do dono: o arbusto ao lado da Academia, perto do rio, no Reino de Ozne.
## De vez em quando, em vez de frutas, salta dele um Místico Épico ou Lendário.
const ARBUSTO_SECRETO_MAPA := "reino_inicial"
const ARBUSTO_SECRETO := Vector2i(64, 34)
const ARBUSTO_SECRETO_RECARGA := 20 * 60  # segundos de tempo real


static func eh_arbusto_secreto(mapa_id: String, c: Vector2i) -> bool:
	return mapa_id == ARBUSTO_SECRETO_MAPA and c == ARBUSTO_SECRETO


## Segundos até o arbusto secreto acordar de novo (0 = pronto).
static func arbusto_secreto_espera(j: Jogador, agora: float) -> int:
	var t := float(j.mundo.get("arbusto_secreto_t", 0.0))
	return maxi(0, int(t + ARBUSTO_SECRETO_RECARGA - agora))


## Sorteia a espécie do arbusto secreto: 80% Épica, 20% Lendária (do nível 20 de mago em diante; antes, sempre Épica).
static func especie_arbusto_secreto(rng: RandomNumberGenerator, nivel_jogador := 50) -> String:
	var lendarias := lendarias_selvagens()
	if chance_lendaria(nivel_jogador) > 0.0 and rng.randf() < 0.2 and not lendarias.is_empty():
		return lendarias[rng.randi_range(0, lendarias.size() - 1)]
	var epicas: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.raridade) == "epica" and e.get("na_natureza", true) != false:
			epicas.append(id)
	return epicas[rng.randi_range(0, epicas.size() - 1)]


## O selvagem da primeira batalha do jogo: da área, sem vantagem de tipo contra a criatura do jogador e com até 85% do PM dela.
static func primeiro_selvagem(area: Array, meu: Mistico, rng: RandomNumberGenerator) -> Mistico:
	var bons: Array = []
	for id in area:
		var e: Dictionary = Dados.especies.get(id, {})
		if e.is_empty() or String(e.raridade) in ["epica", "lendaria", "suprema"] or Dados.linha_de(id)[0] != id:
			continue
		if (e.elementos as Array).all(func(el): return Dados.multiplicador(String(el), meu.elementos) <= 1.0):
			bons.append(id)
	if bons.is_empty():
		bons = area
	var m: Mistico
	var ids := bons.duplicate()
	for i in range(ids.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = ids[i]; ids[i] = ids[k]; ids[k] = x
	for id in ids:
		for nv in [3, 2, 1]:
			m = Mistico.criar(id, nv, rng)
			if m.pm() <= meu.pm() * 0.85:
				return m
	return m


static func criar_selvagem(id: String, nivel: int, tamanho_time: int, rng: RandomNumberGenerator) -> Mistico:
	var cfg: Dictionary = Dados.config_cartas.selvagem
	var f := clampf(tamanho_time / 3.0, 0.34, 1.0)
	var mh := 1.0 + (float(cfg.mult_hp) - 1.0) * f
	var ma := 1.0 + (float(cfg.mult_atk) - 1.0) * f
	var curta: Dictionary = cfg.curta
	if nivel > int(curta.nivel) and String(Dados.especies[id].raridade) in curta.raridades:
		mh *= float(curta.hp)
		ma *= float(curta.atk)
	var m := Mistico.criar(id, nivel, rng, null, mh, ma)
	m.sortear_golpes(rng)
	return m


## Aplica o resultado de uma batalha selvagem no jogador. Retorna um resumo legível.
static func aplicar_resultado(j: Jogador, b: Batalha, local: String) -> Dictionary:
	var resumo := {"texto": [], "missoes_prontas": []}
	var ini := b.inimigo
	if b.jogador_fugiu:  # saiu correndo: só conta que viu a espécie
		var bf := Progressao.especie_base(b.inimigo.especie_id)
		j.diario.especies_vistas[bf] = j.diario.especies_vistas.get(bf, 0) + 1
		j.diario["saidas"] = int(j.diario.get("saidas", 0)) + 1
		resumo.texto.append("Você saiu da batalha. Sem recompensas desta vez.")
		return resumo
	var venceu := b.estado == Batalha.Estado.CAPTURADO or b.estado == Batalha.Estado.FUGIU
	var nv_pago := nivel_do_premio(b)
	j.diario.batalhas += 1
	var base := Progressao.especie_base(ini.especie_id)
	j.diario.especies_vistas[base] = j.diario.especies_vistas.get(base, 0) + 1
	if ini.cintilante:
		j.diario.cintilantes_vistos[ini.especie_id] = int(j.diario.cintilantes_vistos.get(ini.especie_id, 0)) + 1
	for m in b.time:
		m.estatisticas.batalhas += 1
	resumo.texto.append_array(Sequencia.fim_de_batalha(j, b, "selvagem", venceu))
	if venceu:
		j.diario.vitorias += 1
		j.diario["derrotas_seguidas"] = 0
		var xp_txt := 1
		var mult_seq := Sequencia.mult_anterior(j)  # o bônus que esta vitória já tinha
		var xp := roundi((20 + nv_pago * 6) * mult_seq * (float(Alfa.cfg().xp_vencer_ja) if b.vencida_ja else 1.0))
		var pago := float(Alfa.cfg().premio) if b.alfa else 1.0
		if b.alfa:
			j.diario["alfas"] = int(j.diario.get("alfas", 0)) + 1
			var sorte := RandomNumberGenerator.new()
			sorte.randomize()
			Pocoes.achar_orvalho(j, "alfa", sorte)
			resumo.texto.append("Selvagem Alfa vencido: Pó Arcano e Aço Negro ×%d!" % int(pago))
		var t_desc := Descanso.usar(j)
		if t_desc != "":
			resumo.texto.append(t_desc)
			xp_txt = Descanso.mult()
		var fraco := false  # nível baixo demais para dar ponto de batalha a alguém do time
		for m in b.time:
			if not m.caido():
				m.estatisticas.vitorias += 1
				var marcas_antes := m.marcas_batalha
				var conta := Progressao.selvagem_conta(m, ini.nivel)
				var subiu := Colecao.dar_xp_mistico(j, m, xp, conta, Progressao.quanto_vale("alfa" if b.alfa else "selvagem"))
				if not conta and m.nivel >= Progressao.nivel_veterano() and m.nivel < Progressao.nivel_max_de(m.especie_id):
					fraco = true
				if m.marcas_batalha > marcas_antes:
					resumo.texto.append("⚔ Vitória com %s: %s" % [m.nome_exibido(), "%d de %d para o próximo nível" % [m.marcas_batalha, Progressao.marcas_para_subir(m)] \
						if m.marcas_batalha < Progressao.marcas_para_subir(m) else "já pode subir de nível na ficha dela"])
				if subiu > 0:
					resumo.texto.append("%s subiu para o nível %d!" % [m.nome_exibido(), m.nivel])
		if fraco:
			resumo.texto.append("⚔ Selvagem fraco: não deu ponto de batalha")
		var dobro := Rotina.usar_vitoria(j, Rotina.agora())  # primeira vitória do dia: Pó e Aço multiplicados e um baú
		var mult_v := float(Rotina.cfg().primeira_vitoria.mult) if dobro else 1.0
		var po := roundi((60 + nv_pago * 5) * Lar.mult(j, "po") * mult_v * mult_seq * pago)  # pet de floresta/pântano em casa
		j.inventario.adicionar("po_arcano", po)
		j.inventario.adicionar(Progressao.chave_fragmento(ini.especie_id), 1)
		var aco := roundi((5 + nv_pago) * Lar.mult(j, "aco") * mult_v * mult_seq * pago * HoraAtiva.usar(j, float(HoraAtiva.cfg().vitoria_s)))
		j.inventario.aco_negro += aco
		j.diario.aco_total += aco
		resumo.texto.append("+%d XP para o time, +%d Pó Arcano, +%d Aço Negro" % [xp * xp_txt, po, aco])
		if dobro:
			var extra := Rotina.texto_itens(Rotina.premio_vitoria(j))
			resumo.texto.append("Primeira vitória do dia: Pó Arcano e Aço Negro ×%d e +%s!" % [int(mult_v), extra])
			j.avisos.append({"recompensa": ["vitoria_dia", "Primeira vitória do dia!", "+%d Pó Arcano, +%d Aço Negro (×%d) e +%s" % [po, aco, int(mult_v), extra], "#ffcc33"]})
		if Colecao.dar_xp_mago(j, roundi((15 + nv_pago * 3) * (float(Alfa.cfg().xp_vencer_ja) if b.vencida_ja else 1.0))) > 0:
			resumo.texto.append("Você subiu para o nível de mago %d!" % j.nivel)
		var ch: Dictionary = Espiritos.cfg().chances
		if j.nivel >= 15 and b.rng.randf() < float(ch.po_vitoria):
			j.inventario.adicionar("po_espiritual", 1)
			resumo.texto.append("+1 Pó Espiritual")
		Sagas.luta_limpa = Sagas.foi_limpa(b)
		resumo.missoes_prontas.append_array(Missoes.registrar(j, "vencer", 1, Dados.especies[ini.especie_id].elementos))
		Sagas.juntos(j, "vencer", 1, b.time)
		Sagas.luta_limpa = false
		resumo.missoes_prontas.append_array(Missoes.registrar(j, "nivel_mago"))
	else:
		j.diario.derrotas += 1
		var mesma: bool = String(j.diario.get("derrota_para", "")) == base
		j.diario["derrotas_seguidas"] = int(j.diario.get("derrotas_seguidas", 0)) + 1 if mesma else 1
		j.diario["derrota_para"] = base
		if int(j.diario.derrotas_seguidas) >= 3:
			j.diario["rival_3"] = 1
		for m in b.time:
			m.estatisticas.derrotas += 1
	if b.estado == Batalha.Estado.CAPTURADO:
		if b.selo_captura != "":
			Captura.contar(j, ini, b.falhas_captura == 0, b.selo_captura)
		ini.hp = ini.hp_max
		ini.buffs.clear()
		ini.recalcular(false)  # remove o bônus de selvagem: volta aos atributos normais da espécie
		var lutava_no := ini.nivel
		if Progressao.chegar(ini, "selvagem", b.rng):
			resumo.texto.append("%s lutava no nível %d e chega no %d: agora é treinar com você" % [ini.nome, lutava_no, ini.nivel])
		var primeira := Colecao.primeira_captura(j, ini.especie_id)
		j.adicionar_mistico(ini, local)
		j.diario.capturas += 1
		j.inventario.adicionar("po_arcano", 100)
		var no_time := j.time_ids.size() < 3
		if no_time:
			j.time_ids.append(ini.uid)
		resumo.texto.append("%s %s (+3 fragmentos, +100 Pó Arcano)" % [ini.nome, "entrou no seu time!" if no_time else "foi para o seu estábulo!"])
		resumo.texto.append_array(Colecao.ao_capturar(j, ini, primeira))
		resumo.missoes_prontas.append_array(Missoes.registrar(j, "capturar", 1, Dados.especies[ini.especie_id].elementos))
	elif b.estado == Batalha.Estado.FUGIU:
		j.diario.fugas += 1
	if venceu and b.rng.randf() < float(Captura.dados().queda.selvagem):
		resumo.texto.append(Captura.texto_frutas(Captura.ganhar_frutas(j, 1, b.rng)))
	# toda batalha lutada (sem sair correndo) tem chance de dar um Doce Universal
	if b.rng.randf() < float(Dados.progressao.get("doce_universal_chance", 0.15)):
		j.inventario.adicionar("doce_universal", 1)
		resumo["doce"] = true
		resumo.texto.append("+1 Doce Universal! Vale %d fragmentos da espécie que você escolher." % Progressao.fragmentos_por_doce())
	return resumo
