class_name Raids
extends RefCounted
## Raids (Fase H6, docs/briefings/raids-aprendizes-captura.md §2): fendas que aparecem no mapa de cada
## reino por 1 hora (até 2 por reino), Pergaminho de Fenda para entrar (1 grátis por dia), chefe gigante
## por estrelas e recompensas. A batalha está em batalha_raid.gd. Números em data/raids.json.
## No save: Jogador.raid = {fendas: {mapa: [fenda]}, proxima: {mapa: hora}, gratis_dia, feitas, vencidas, perfeitos}.
## Uma fenda: {x, y, torre, estrelas, chefe, elemento, abre, expira}. Ela nasce em cima de uma Torre (data/torres.json):
## até `abre` é um casulo com contagem; depois o chefe fica no altar por 1 hora. Fenda de save antigo não tem `abre`.

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/raids.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func estrela(n: int) -> Dictionary:
	return dados().estrelas.get(str(n), {})


## Os números desta fenda: os da estrela, com as trocas do treino quando é a fenda de treino.
static func regra(f: Dictionary) -> Dictionary:
	var e := estrela(int(f.estrelas))
	if bool(f.get("mitica", false)):
		return e.merged(dados().mitica.regra, true)
	return e.merged(dados().treino.regra, true) if bool(f.get("treino", false)) else e


## Fica aberta até vencer (treino e mítica); as outras somem na primeira tentativa.
static func fica(f: Dictionary) -> bool:
	return bool(f.get("treino", false)) or bool(f.get("mitica", false))


## "★★★", "de treino" ou "Mítica": como as telas chamam esta fenda depois de "Raid".
static func rotulo(f: Dictionary) -> String:
	if bool(f.get("mitica", false)):
		return "Mítica"
	return "de treino" if bool(f.get("treino", false)) else "★".repeat(int(f.estrelas))


static func agora() -> int:
	return int(Time.get_unix_time_from_system())


static func hoje() -> String:
	return Time.get_date_string_from_system()


# ---------------------------------------------------------------- fendas no mapa

## Fendas abertas no mapa (sem as que já expiraram na hora `t`).
static func fendas_de(j: Jogador, mapa_id: String, t := -1) -> Array:
	if t < 0:
		t = agora()
	return (j.raid.fendas.get(mapa_id, []) as Array).filter(func(f): return int(f.expira) > t)


## O casulo já se abriu? (o chefe está no altar)
static func aberta(f: Dictionary, t := -1) -> bool:
	return int(f.get("abre", 0)) <= (t if t >= 0 else agora())


## A fenda que está nesta torre ({} = nenhuma).
static func na_torre(j: Jogador, mapa_id: String, torre: String, t := -1) -> Dictionary:
	for f in fendas_de(j, mapa_id, t):
		if String(f.get("torre", "")) == torre:
			return f
	return {}


static func fenda_em(j: Jogador, mapa_id: String, c: Vector2i, t := -1) -> Dictionary:
	for f in fendas_de(j, mapa_id, t):
		if int(f.x) == c.x and int(f.y) == c.y:
			return f
	return {}


## Tira as expiradas e, se for a hora, põe um casulo novo numa torre livre do reino.
## Retorna true se alguma fenda apareceu ou sumiu.
static func atualizar_fendas(j: Jogador, mapa: Mapa, rng: RandomNumberGenerator, t := -1) -> bool:
	if t < 0:
		t = agora()
	if mapa.reino == "" or not mapa.exterior:
		return false
	var antes: Array = j.raid.fendas.get(mapa.id, [])
	_cuidar_do_treino(j, mapa, rng, t)
	_cuidar_da_mitica(j, mapa, rng, t)
	var abertas := fendas_de(j, mapa.id, t)
	var mudou := abertas.size() != antes.size()
	if j.nivel >= int(dados().nivel_min) and abertas.filter(func(x): return not fica(x)).size() < Eventos.max_fendas(int(dados().max_por_reino)) and t >= int(j.raid.proxima.get(mapa.id, 0)):
		var f := nova_fenda(j, mapa, abertas, rng, t)
		if not f.is_empty():
			abertas.append(f)
			j.raid.proxima[mapa.id] = t + Eventos.intervalo_fendas(int(dados().intervalo_s))
			mudou = true
	j.raid.fendas[mapa.id] = abertas
	return mudou


## Qual abertura de treino vale agora: uma na terça e outra no sábado (F11); cada uma fica até a próxima.
static func vez_do_treino(t: int) -> int:
	var d := Eventos.dia_da_semana(t)
	return Eventos.semana(t) * 2 + (-1 if d < 1 else 0 if d < 5 else 1)


## Tem treino agora? (do 18 ao 29, até vencer)
static func treino_disponivel(j: Jogador, t := -1) -> bool:
	return j.nivel >= int(dados().treino.nivel) and j.nivel < int(dados().nivel_min) \
		and int(j.raid.get("treino_vez", -1)) != vez_do_treino(t if t >= 0 else agora())


## A fenda de treino aberta: {mapa, f} ({} = nenhuma).
static func treino_de(j: Jogador) -> Dictionary:
	for k in j.raid.fendas:
		for f in j.raid.fendas[k]:
			if bool(f.get("treino", false)):
				return {"mapa": String(k), "f": f}
	return {}


## Só existe uma fenda de treino, sempre no reino onde o mago está.
static func _cuidar_do_treino(j: Jogador, mapa: Mapa, rng: RandomNumberGenerator, t: int) -> void:
	var tem := treino_de(j)
	var vale := treino_disponivel(j, t)
	if not tem.is_empty() and (not vale or String(tem.mapa) != mapa.id):
		remover_fenda(j, String(tem.mapa), tem.f)
		tem = {}
	if not vale or not tem.is_empty():
		return
	var f := nova_fenda(j, mapa, fendas_de(j, mapa.id, t), rng, t)
	if f.is_empty():
		return
	f.merge({"treino": true, "estrelas": 1, "chefe": escolher_chefe(1, mapa.reino, rng), "abre": t, "expira": t + 7 * 86400}, true)
	var l: Array = fendas_de(j, mapa.id, t)
	l.append(f)
	j.raid.fendas[mapa.id] = l


# ---------------------------------------------------------------- Fenda Mítica

## O mítico desta semana (o mesmo para todos). Os de `depois_de_ozne` só vêm para quem venceu a batalha final.
static func mitico_da_semana(j: Jogador, t := -1) -> String:
	var c: Dictionary = dados().mitica
	var sem := Eventos.semana(t if t >= 0 else agora())
	var id := String(c.rodizio[posmod(sem, c.rodizio.size())])
	if id in c.depois_de_ozne and not Final.vencida(j):
		var outros: Array = c.rodizio.filter(func(x): return not x in c.depois_de_ozne)
		id = String(outros[posmod(int(floorf(float(sem) / c.rodizio.size())), outros.size())])
	return id


static func mitica_disponivel(j: Jogador, t := -1) -> bool:
	return j.nivel >= int(dados().mitica.nivel) and int(j.raid.get("mitica_semana", -1)) != Eventos.semana(t if t >= 0 else agora())


## A Fenda Mítica aberta: {mapa, f} ({} = nenhuma).
static func mitica_de(j: Jogador) -> Dictionary:
	for k in j.raid.fendas:
		for f in j.raid.fendas[k]:
			if bool(f.get("mitica", false)):
				return {"mapa": String(k), "f": f}
	return {}


## Só existe uma, sempre no reino onde o mago está, com o mítico da semana.
static func _cuidar_da_mitica(j: Jogador, mapa: Mapa, rng: RandomNumberGenerator, t: int) -> void:
	var tem := mitica_de(j)
	var vale := mitica_disponivel(j, t)
	var quem := mitico_da_semana(j, t)
	if not tem.is_empty() and (not vale or String(tem.mapa) != mapa.id or String(tem.f.chefe) != quem):
		remover_fenda(j, String(tem.mapa), tem.f)
		tem = {}
	if not vale or not tem.is_empty():
		return
	var f := nova_fenda(j, mapa, fendas_de(j, mapa.id, t), rng, t)
	if f.is_empty():
		return
	f.merge({"mitica": true, "estrelas": 5, "chefe": quem, "abre": t, "expira": t + 7 * 86400}, true)
	var l: Array = fendas_de(j, mapa.id, t)
	l.append(f)
	j.raid.fendas[mapa.id] = l


## Quanto a chance de captura cresceu por ele já ter escapado (1 = nada).
static func mult_mitica(j: Jogador) -> float:
	var c: Dictionary = dados().mitica
	return 1.0 + minf(float(c.cresce_max), int(j.raid.get("mitica_fugas", 0)) * float(c.cresce))


## Quantas vezes o mago perdeu para o mítico desta semana (F5: cada derrota tira um pouco da vida dele).
static func perdas_mitica(j: Jogador, t := -1) -> int:
	var p: Dictionary = j.raid.get("mitica_perdas", {})
	return int(p.get("n", 0)) if int(p.get("semana", -1)) == Eventos.semana(t if t >= 0 else agora()) else 0


## Fração da vida que ele já perdeu por cansaço.
static func cansaco(perdas: int) -> float:
	var c: Dictionary = dados().mitica
	return minf(float(c.cansa_max), perdas * float(c.cansa))


## Depois da captura: pegou = começa de novo; escapou = a próxima é mais fácil.
static func contar_mitica(j: Jogador, pegou: bool) -> void:
	j.raid["mitica_fugas"] = 0 if pegou else int(j.raid.get("mitica_fugas", 0)) + 1


## Onde encontrar um mítico (Bestiário).
static func onde_mitica(id: String) -> String:
	var c: Dictionary = dados().mitica
	if not id in c.rodizio:
		return "Você ainda não viu esta criatura mítica. Ela guarda o topo da Torre de Ozne."
	return "Você ainda não viu esta criatura mítica. Ela vem na Fenda Mítica, uma por semana a partir do nível de mago %d%s." % [
		int(c.nivel), ", depois que Ozne for vencido" if id in c.depois_de_ozne else ""]


static func nova_fenda(j: Jogador, mapa: Mapa, abertas: Array, rng: RandomNumberGenerator, t: int) -> Dictionary:
	var livres := Ginasios.torres_do_mapa(mapa.id).filter(func(tr): return not abertas.any(func(f): return String(f.get("torre", "")) == String(tr.id)))
	if livres.is_empty():
		return {}
	var c: Dictionary = livres[rng.randi_range(0, livres.size() - 1)]
	var abre := t + int(dados().casulo_s)
	var est := sortear_estrelas(j.nivel, rng)
	return {"x": int(c.x), "y": int(c.y), "torre": String(c.id), "estrelas": est, "elemento": mapa.reino,
		"chefe": escolher_chefe(est, mapa.reino, rng), "abre": abre, "expira": abre + int(dados().duracao_s)}


static func remover_fenda(j: Jogador, mapa_id: String, f: Dictionary) -> void:
	var lista: Array = j.raid.fendas.get(mapa_id, [])
	for i in lista.size():
		if int(lista[i].x) == int(f.x) and int(lista[i].y) == int(f.y):
			lista.remove_at(i)
			return


## Estrelas da fenda: só as que o nível do mago permite, pelo peso de cada uma.
static func sortear_estrelas(nivel: int, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	var ops: Array = []
	for k in dados().peso_estrelas:
		if nivel >= int(estrela(int(k)).nivel_min):
			ops.append(int(k))
			total += float(dados().peso_estrelas[k])
	if ops.is_empty():
		return 1
	var r := rng.randf() * total
	for n in ops:
		r -= float(dados().peso_estrelas[str(n)])
		if r <= 0.0:
			return n
	return ops[-1]


## Espécies que podem ser chefe: forma final comum (1–2★), dragão final (3★) ou lendária (4–5★).
static func candidatos_chefe(tipo: String) -> Array:
	var r: Array = []
	for id in Dados.especies:
		if id in dados().chefe_exclui:
			continue
		var e: Dictionary = Dados.especies[id]
		if e.get("so_saga", false):  # criatura de saga só se ganha na história dela (core/sagas.gd)
			continue
		var cl := String(e.get("classe", ""))
		var final: bool = not e.has("evolucao") and Dados.estagio(id) > 0
		match tipo:
			"final":
				if final and cl == "" and not e.raridade in Dados.LENDARIAS:
					r.append(id)
			"dragao":
				if final and cl == "dragao" and not e.raridade in Dados.LENDARIAS:
					r.append(id)
			"lendaria":
				if e.raridade == "lendaria":
					r.append(id)
	return r


## Escolhe o chefe, de preferência do elemento do reino.
static func escolher_chefe(estrelas: int, elemento: String, rng: RandomNumberGenerator) -> String:
	var todos := candidatos_chefe(String(estrela(estrelas).chefe))
	var do_reino := todos.filter(func(id): return elemento in Dados.especies[id].elementos)
	var lista := do_reino if not do_reino.is_empty() else todos
	return String(lista[rng.randi_range(0, lista.size() - 1)])


# ---------------------------------------------------------------- pergaminho

## Pergaminhos que dá para usar agora: os da mochila + o grátis do dia, se ainda não usou.
static func pergaminhos(j: Jogador, dia := "") -> int:
	if dia == "":
		dia = hoje()
	return j.inventario.quantidade(String(dados().pergaminho)) + (1 if gratis_disponivel(j, dia) else 0)


static func gratis_disponivel(j: Jogador, dia := "") -> bool:
	return String(j.raid.get("gratis_dia", "")) != (dia if dia != "" else hoje())


## Gasta 1 pergaminho (o grátis do dia primeiro). Retorna false se não tem.
static func gastar_pergaminho(j: Jogador, dia := "") -> bool:
	if dia == "":
		dia = hoje()
	if gratis_disponivel(j, dia):
		j.raid.gratis_dia = dia
		return true
	return j.inventario.remover(String(dados().pergaminho))


# ---------------------------------------------------------------- o chefe

## Cria o chefe gigante. A vida escala com o tamanho do grupo (9 = referência).
static func criar_chefe(f: Dictionary, nivel_grupo: int, lutadores: int, rng: RandomNumberGenerator) -> Mistico:
	var e := regra(f)
	var escala := pow(float(lutadores) / float(dados().grupo_referencia), float(dados().expoente_grupo))
	var nv := clampi(nivel_grupo + int(e.nivel_rel), 1, Progressao.nivel_max_de(String(f.chefe)))
	var m := Mistico.criar(String(f.chefe), nv, rng, null, float(e.mult_hp) * escala * (1.0 - cansaco(int(f.get("perdas", 0)))), float(e.mult_atk))
	m.sortear_golpes(rng)
	m.ajustar_sexo()
	return m


## O chefe vencido, já do tamanho normal, para a tela de captura: mesma espécie, no nível de chegada
## das raids (o resto é treino).
static func capturavel(chefe: Mistico, rng: RandomNumberGenerator, percepcao := 0) -> Mistico:
	var m := Mistico.criar(chefe.especie_id, Progressao.nivel_chegada(chefe.especie_id, "raid", chefe.nivel), rng)
	m.sortear_individuo(rng, percepcao)
	m.sortear_golpes(rng)
	return m


## Chances de arremesso ganhas na raid.
static func chances_captura(b: BatalhaRaid, aprendizes_que_lutaram: int) -> int:
	return Captura.chances_raid(aprendizes_que_lutaram, b.dano_jogador, b.dano_aprendizes, b.desvios_perfeitos)


## Quanto a vitória vale para quem está do nível 40 em diante: estrelas + 1; a mítica vale 10.
static func pontos_de_batalha(f: Dictionary) -> int:
	if bool(f.get("mitica", false)):
		return Progressao.quanto_vale("raid_mitica")
	return Progressao.quanto_vale("raid_treino") if bool(f.get("treino", false)) else int(f.estrelas) + 1


## Configuração da batalha para BatalhaRaid.
static func info(f: Dictionary) -> Dictionary:
	var e := regra(f)
	return {"estrelas": int(f.estrelas), "acoes": int(e.acoes), "fases": int(e.fases), "poder_especial": int(e.poder_especial)}


# ---------------------------------------------------------------- resultado

## Aplica o fim da raid: recompensas na vitória e registro dos aprendizes. Retorna textos.
static func aplicar_resultado(j: Jogador, f: Dictionary, b: BatalhaRaid, aprendizes: Array, rng: RandomNumberGenerator) -> Array:
	var txt: Array = []
	var venceu := b.estado == Batalha.Estado.VITORIA
	j.raid.feitas = int(j.raid.get("feitas", 0)) + 1
	j.raid.perfeitos = int(j.raid.get("perfeitos", 0)) + b.desvios_perfeitos
	var est := int(f.estrelas)
	txt.append_array(Sequencia.fim_de_batalha(j, b, "raid", venceu))
	if venceu:
		if bool(f.get("treino", false)):
			j.raid["treino_vez"] = vez_do_treino(agora())
			j.raid["treinos"] = int(j.raid.get("treinos", 0)) + 1
		if bool(f.get("mitica", false)):
			j.raid["mitica_semana"] = Eventos.semana(agora())
			j.raid["miticas"] = int(j.raid.get("miticas", 0)) + 1
		j.raid.vencidas = int(j.raid.get("vencidas", 0)) + 1
		# mural das lendárias no Santuário das Fendas (I4): lendárias vencidas em raid (ausente = vazio)
		if String(Dados.especies.get(String(f.chefe), {}).get("raridade", "")) in Dados.LENDARIAS:
			var lv: Array = j.raid.get("lendarias_vencidas", []).duplicate()
			if not String(f.chefe) in lv:
				lv.append(String(f.chefe))
			j.raid["lendarias_vencidas"] = lv
		var r: Dictionary = dados().recompensas
		var parte := 1.0
		if bool(f.get("treino", false)):  # o segundo treino da semana paga metade (F11)
			parte = float(dados().treino.segundo) if int(j.raid.get("treino_semana", -1)) == Eventos.semana(agora()) else 1.0
			j.raid["treino_semana"] = Eventos.semana(agora())
		var po := roundi(int(r.po_arcano_por_estrela) * est * parte)
		var aco := roundi(int(r.aco_por_estrela) * est * parte)
		var frag := maxi(1, roundi(int(r.fragmentos_por_estrela) * est * parte))
		j.inventario.adicionar("po_arcano", po)
		j.inventario.aco_negro += aco
		j.diario.aco_total += aco
		j.inventario.adicionar(Progressao.chave_fragmento(String(f.chefe)), frag)
		txt.append("Raid vencida! +%d Pó Arcano, +%d Aço Negro, +%d fragmentos de %s" % [po, aco, frag, Dados.especies[f.chefe].nome])
		if rng.randf() < float(r.chance_diamante_por_estrela) * est:
			j.inventario.adicionar("selo_diamante", 1)
			txt.append("+1 Selo de Diamante!")
		if Pocoes.achar_orvalho(j, "raid", rng, est) > 0:
			txt.append("+1 Orvalho Estelar")
		if rng.randf() < float(r.chance_envelope_supremo_por_estrela) * est:
			var c := j.abrir_envelope(true)
			txt.append("Carta rara: %s!" % Dados.cartas[c].nome)
		elif rng.randf() < float(r.chance_envelope):
			var c := j.abrir_envelope(false)
			txt.append("Carta: %s" % Dados.cartas[c].nome)
		var dr: Dictionary = Espiritos.cfg().chances.raid
		if dr.has(str(est)):
			var t_esp := Espiritos.tentar_drop(j, float(dr[str(est)][1]), String(dr[str(est)][0]), rng)
			if t_esp != "":
				txt.append(t_esp)
		if Espiritos.liberados(j):
			Espiritos.ganhar_varios(j, "incomum", 2 * est, rng)
			txt.append("+%d Espíritos Incomuns" % (2 * est))
		var crel: Dictionary = Reliquias.cfg()
		var t_rel := Reliquias.tentar_drop(j, float(crel.chances.raid.get(str(est), 0.0)), rng,
			String(crel.conjunto_por_elemento.get(String(f.get("elemento", "")), "")), "raid5" if est >= 5 else "normal")
		if t_rel != "":
			txt.append(t_rel)
		if Espiritos.liberados(j) and not j.espiritos.is_empty():
			Reliquias.ganhar_varias(j, "comum", est, rng, String(crel.conjunto_por_elemento.get(String(f.get("elemento", "")), "")))
			txt.append("+%d Relíquia%s Comu%s" % [est, "" if est == 1 else "s", "m" if est == 1 else "ns"])
		var t_arm := Armadura.achar(j, "raid", String(f.get("elemento", "")), rng, est - 1)
		if t_arm != "":
			txt.append(t_arm)
		var bau := Eventos.bau_da_fenda(est)
		if bau != "":
			Rotina.dar(j, bau, 1)
			txt.append("Fendas em Fúria: +1 %s (abra na Rotina)" % Rotina.nome_item(bau))
		j.inventario.adicionar("po_espiritual", 2 * est)
		txt.append("+%d Pó Espiritual" % (2 * est))
		var xp := int(r.xp_por_estrela) * est
		var t_desc := Descanso.usar(j)
		if t_desc != "":
			txt.append(t_desc)
		for m in b.proprios():
			Colecao.dar_xp_mistico(j, m, xp, true, pontos_de_batalha(f))
		if Colecao.dar_xp_mago(j, int(r.xp_mago_por_estrela) * est) > 0:
			txt.append("Você subiu para o nível de mago %d!" % j.nivel)
		var fr: Dictionary = Captura.dados().raid_frutas
		var ganhou: Array = []
		for id in fr:
			var q := rng.randi_range(int(fr[id][0]), int(fr[id][1])) if fr[id] is Array else (1 if rng.randf() < float(fr[id]) else 0)
			if q > 0:
				j.inventario.adicionar(id, q)
				ganhou.append("%d× %s" % [q, Dados.itens[id].nome])
		if not ganhou.is_empty():
			txt.append("Frutas: " + ", ".join(ganhou))
	else:
		if bool(f.get("mitica", false)):
			j.raid["mitica_perdas"] = {"semana": Eventos.semana(agora()), "n": perdas_mitica(j) + 1}
			txt.append("%s ficou cansado: tem %d%% menos vida até a semana virar." % [Dados.especies[String(f.chefe)].nome, roundi(100.0 * cansaco(perdas_mitica(j)))])
		if not bool(f.get("treino", false)):
			if String(j.raid.get("perda_dia", "")) != hoje():  # F4: a primeira derrota do dia não custa o pergaminho
				j.raid["perda_dia"] = hoje()
				j.inventario.adicionar(String(dados().pergaminho), 1)
				txt.append("Primeira derrota do dia: o pergaminho voltou para você.")
			elif not fica(f):
				txt.append("A fenda se fechou. O pergaminho foi perdido.")
	for a in aprendizes:
		var uid := String(b.usado_por.get(String(a.id), ""))
		for p in Aprendizes.registrar_batalha(a, venceu, uid, true):
			txt.append("%s agora é %s!" % [Aprendizes.nome(a), p])
	return txt
