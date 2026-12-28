class_name Sequencia
extends RefCounted
## Sequência de vitórias: cada batalha vencida seguida aumenta o prêmio das próximas (Pó, Aço e XP).
## Uma derrota comum desce um degrau (o marco anterior). Derrota difícil não mexe: raid, liga, Circuito (24/12).
## Sair correndo também não. Marco já pago hoje não paga de novo ao subir outra vez.
## Também é aqui que as batalhas contam para as conquistas (duelos, vitórias perfeitas, supremos...).
## Save: Jogador.diario (seq_vitorias, seq_recorde, seq_pago [dia, marco] e os contadores abaixo). Números em rotina.json.


static func cfg() -> Dictionary:
	return Rotina.cfg().sequencia_vitorias


static func atual(j: Jogador) -> int:
	return int(j.diario.get("seq_vitorias", 0))


static func recorde(j: Jogador) -> int:
	return int(j.diario.get("seq_recorde", 0))


## Bônus da próxima vitória (0.0 a teto). A primeira vitória da chama ainda não dá nada.
static func bonus(j: Jogador) -> float:
	return minf(float(cfg().teto), atual(j) * float(cfg().por_vitoria))


static func mult(j: Jogador) -> float:
	return 1.0 + bonus(j)


## O bônus que valia para a vitória que acabou de ser somada (uma a menos).
static func mult_anterior(j: Jogador) -> float:
	return 1.0 + minf(float(cfg().teto), maxi(0, atual(j) - 1) * float(cfg().por_vitoria))


## Próximo marco com prêmio: {vitorias, itens}. Depois do último da lista, repete a cada `repete`.
static func proximo_marco(j: Jogador) -> Dictionary:
	for m in cfg().marcos:
		if int(m.vitorias) > maxi(atual(j), pago_hoje(j)):
			return {"vitorias": int(m.vitorias), "itens": m.itens}
	var r: Dictionary = cfg().repete
	return {"vitorias": (maxi(atual(j), pago_hoje(j)) / int(r.cada) + 1) * int(r.cada), "itens": r.itens}


## O maior marco que já pagou hoje (0 = nenhum).
static func pago_hoje(j: Jogador) -> int:
	var p: Array = j.diario.get("seq_pago", [0, 0])
	return int(p[1]) if int(p[0]) == Rotina.dia(int(Time.get_unix_time_from_system())) else 0


## Para onde a sequência cai numa derrota comum: o marco logo abaixo.
static func degrau_abaixo(n: int) -> int:
	var r: Dictionary = cfg().repete
	var ultimo := int(cfg().marcos[-1].vitorias)
	if n > ultimo + int(r.cada):
		return maxi(ultimo, int((n - 1) / int(r.cada)) * int(r.cada))
	var d := 0
	for m in cfg().marcos:
		if int(m.vitorias) < n:
			d = int(m.vitorias)
	return d


static func _itens_do_marco(n: int) -> Array:
	for m in cfg().marcos:
		if int(m.vitorias) == n:
			return m.itens
	var ultimo := int(cfg().marcos[-1].vitorias)
	var r: Dictionary = cfg().repete
	return r.itens if n > ultimo and n % int(r.cada) == 0 else []


static func _mais(j: Jogador, chave: String, n := 1) -> void:
	j.diario[chave] = int(j.diario.get(chave, 0)) + n


## Soma uma vitória. Retorna os textos (o prêmio do marco também vira símbolo na tela).
static func vencer(j: Jogador) -> Array:
	var txt: Array = []
	_mais(j, "seq_vitorias")
	var n := atual(j)
	j.diario["seq_recorde"] = maxi(recorde(j), n)
	var itens := _itens_do_marco(n) if n > pago_hoje(j) else []
	if not itens.is_empty():
		j.diario["seq_pago"] = [Rotina.dia(int(Time.get_unix_time_from_system())), n]
		itens = itens.filter(func(it): return not (String(it[0]).begins_with("bau_espiritual") or String(it[0]).begins_with("espirito_") or String(it[0]).begins_with("reliquia_")) or Rotina.tem_bau(j))
		if itens.is_empty():
			itens = cfg().sem_bau
		for it in itens:
			Rotina.dar(j, String(it[0]), int(it[1]))
		txt.append("%d vitórias seguidas! +%s" % [n, Rotina.texto_itens(itens)])
		j.avisos.append({"recompensa": ["chama_sequencia", "%d vitórias seguidas!" % n, "+" + Rotina.texto_itens(itens), "#ff9a3c"]})
	elif n >= 2:
		txt.append("Sequência: %d vitórias (próxima com +%d%% nos prêmios)" % [n, roundi(bonus(j) * 100)])
	return txt


static func perder(j: Jogador) -> Array:
	var n := atual(j)
	var d := degrau_abaixo(n)
	j.diario["seq_vitorias"] = d
	if d == 0:
		j.diario.erase("seq_pago")
		return ["A sequência de %d vitórias acabou. Recorde: %d." % [n, recorde(j)]] if n >= 2 else []
	return ["A sequência desceu um degrau: de %d para %d vitórias." % [n, d]]


## Fim de qualquer batalha com o time do jogador. tipo: "selvagem", "duelo", "raid" ou "final".
## Soma os contadores das conquistas e mexe na sequência. `dificil`: liga e Circuito, onde perder não custa a sequência.
static func fim_de_batalha(j: Jogador, b: Batalha, tipo: String, venceu: bool, dificil := false) -> Array:
	if b.supremo_usado:
		_mais(j, "supremos_usados")
	return fim_de_luta(j, b.time, b.rng, tipo, venceu, func(): return Talentos.premiar_batalha(j, b, tipo), dificil)


## O mesmo para qualquer luta: `time` são os Místicos que lutaram do lado do mago; `premiar` paga a Seiva e diz quanto.
static func fim_de_luta(j: Jogador, time: Array, rng: RandomNumberGenerator, tipo: String, venceu: bool, premiar: Callable, dificil := false) -> Array:
	if tipo in ["duelo", "final"]:
		_mais(j, "duelos_vencidos" if venceu else "duelos_perdidos")
	if not venceu:
		if tipo == "raid" or dificil:
			return ["Derrota difícil: sua sequência de %d vitórias continua." % atual(j)] if dificil and atual(j) >= 2 else []
		return perder(j)
	if Time.get_datetime_dict_from_system().hour in [2, 3, 4]:
		_mais(j, "vitorias_madrugada")
	var de_pe: Array = []
	for m in time:
		if not m.caido():
			de_pe.append(m)
	if de_pe.size() == time.size() and time.size() >= 2:
		_mais(j, "vitorias_perfeitas")
	if de_pe.size() == 1 and time.size() >= 2 and de_pe[0].hp <= de_pe[0].hp_max * 0.1:
		_mais(j, "vitorias_por_um_fio")
	if time.size() == 3:
		var base := {}
		for m in time:
			base[Progressao.especie_base(m.especie_id)] = true
		if base.size() == 1:
			_mais(j, "vitorias_time_gemeo")
	var ess := int(premiar.call())
	var txt := vencer(j)
	if ess > 0:
		txt.push_front("+%d Seiva Arcana" % ess)
	var esp := Espiritos.achados(j, tipo, rng)
	if esp != "":
		txt.append(esp)
	return txt
