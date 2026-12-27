class_name Colecao
extends RefCounted
## Fase K (docs/briefings/exploracao-e-colecao.md): totens rúnicos, mochila com limite, itens de tempo
## (Vela do Laço e Chá do Estudo), XP de mago por coleção, recompensas depois do nível 50 e a expedição.
## Regras sem tela: o mundo e as telas chamam estas funções. Números em data/totens.json e
## data/progressao.json (xp_colecao, recompensa_5_niveis).

const INCENSOS := ["vela_laco", "cha_estudo", "isca_aromatica", "pocao_cintilante", "pocao_talento",
	"pocao_faro", "pocao_fartura", "pocao_desafio"]  # itens de tempo usados pela mochila
static var _dados: Dictionary = {}

## Categorias da mochila (tela de coleção e limite). Itens fora daqui caem em "materiais".
const CATEGORIAS := {
	"cura": ["pocao", "super_pocao", "reviver", "pocao_time"],
	"selos": ["selo_cobre", "selo_prata", "selo_ouro", "selo_diamante"],
	"frutas": ["jabuticaba_runica", "pitanga_dourada", "caja_gemeo"],
	"incensos": INCENSOS,
}
const NOME_CATEGORIA := {"cura": "Cura", "selos": "Selos", "frutas": "Frutas", "incensos": "Vela e Chá",
	"cartas": "Cartas", "materiais": "Materiais"}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/totens.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func categoria(id: String) -> String:
	for c in CATEGORIAS:
		if id in CATEGORIAS[c]:
			return c
	if id == "carta_aleatoria" or id == "carta_suprema":
		return "cartas"
	return "materiais"


# ================================================================ mochila

static func limite_mochila() -> int:
	return int(dados().mochila.limite)


## Quantos itens contam no limite (consumíveis do dia a dia).
static func itens_na_mochila(j: Jogador) -> int:
	var conta: Array = dados().mochila.conta_no_limite
	var n := 0
	for id in j.inventario.itens:
		if categoria(id) in conta:
			n += int(j.inventario.itens[id])
	return n


## Pedido do dono: a mochila não tem limite (limite 0 em totens.json = sem limite).
static func mochila_cheia(j: Jogador) -> bool:
	return limite_mochila() > 0 and itens_na_mochila(j) >= limite_mochila()


## Descarta itens (hoje nenhuma tela usa: vender rende Aço).
static func descartar(j: Jogador, id: String, qtd := 1) -> bool:
	return j.inventario.remover(id, mini(qtd, j.inventario.quantidade(id)))


## Venda na mochila (pedido do dono): metade do preço da loja; o que a loja não vende
## vale pela raridade. Sempre menos do que custa comprar, então não dá lucro infinito.
const VENDA_RARIDADE := {"comum": 3, "incomum": 8, "rara": 20, "epica": 50, "épica": 50, "lendaria": 150}
static var _precos_loja: Dictionary = {}
## Selos que ficaram mais caros na loja (23/12) continuam valendo o mesmo na venda: encarecer não pode virar renda.
const VENDA_FIXA := {"selo_prata": 22, "selo_ouro": 60, "selo_diamante": 300}


static func preco_venda(id: String) -> int:
	if _precos_loja.is_empty():
		_precos_loja = Mapa.carregar("reino_inicial").loja
	if VENDA_FIXA.has(id):
		return int(VENDA_FIXA[id])
	var p = _precos_loja.get(id)
	if p is float or p is int:
		return maxi(1, int(p) / 2)
	return int(VENDA_RARIDADE.get(String(Dados.itens.get(id, {}).get("raridade", "comum")), 3))


## Vende `qtd` (ou tudo, com qtd < 0). Retorna o Aço Negro ganho.
static func vender(j: Jogador, id: String, qtd := 1) -> int:
	var n := j.inventario.quantidade(id) if qtd < 0 else mini(qtd, j.inventario.quantidade(id))
	if n <= 0 or not j.inventario.remover(id, n):
		return 0
	var ganho := n * preco_venda(id)
	j.inventario.aco_negro += ganho
	return ganho


# ================================================================ totens (K1)

static func dia_de(unix: float) -> String:
	return Time.get_date_string_from_unix_time(int(unix))


## O totem está pronto para girar? `chave` = "mapa:x,y".
static func totem_pronto(j: Jogador, chave: String, agora := -1.0) -> bool:
	if agora < 0:
		agora = Time.get_unix_time_from_system()
	return float(j.mundo.get("totens", {}).get(chave, 0)) <= agora


static func segundos_para_totem(j: Jogador, chave: String, agora := -1.0) -> int:
	if agora < 0:
		agora = Time.get_unix_time_from_system()
	return maxi(0, ceili(float(j.mundo.get("totens", {}).get(chave, 0)) - agora))


## Gira um totem. Retorna {ok, motivo, itens: {id: qtd}, xp, primeiro_do_dia, subiu}.
static func girar_totem(j: Jogador, chave: String, rng: RandomNumberGenerator, agora := -1.0) -> Dictionary:
	if agora < 0:
		agora = Time.get_unix_time_from_system()
	var d := dados()
	if not totem_pronto(j, chave, agora):
		return {"ok": false, "motivo": "O disco ainda está apagado. Volta a brilhar em %d s." % segundos_para_totem(j, chave, agora)}
	if mochila_cheia(j):
		return {"ok": false, "motivo": "Mochila cheia (%d/%d). Use ou venda itens na Mochila." % [itens_na_mochila(j), limite_mochila()]}
	if not j.mundo.has("totens"):
		j.mundo["totens"] = {}
	j.mundo.totens[chave] = agora + Eventos.recarga_totem(float(d.recarga_s))
	var itens := {}
	var n := rng.randi_range(int(d.itens_por_giro[0]), int(d.itens_por_giro[1]))
	var tabela: Array = (d.tabela as Array).filter(func(e): return j.nivel >= int(e.get("nivel_min", 0)))
	var total := 0.0
	for e in tabela:
		total += float(e.peso)
	for i in n:
		var r := rng.randf() * total
		for e in tabela:
			r -= float(e.peso)
			if r <= 0.0:
				var q := rng.randi_range(int(e.qtd[0]), int(e.qtd[1]))
				itens[e.id] = int(itens.get(e.id, 0)) + q
				break
	if rng.randf() < Espiritos.bonus(j, "totem") and not tabela.is_empty():  # Espíritos: um item a mais
		var ex: Dictionary = tabela[rng.randi_range(0, tabela.size() - 1)]
		itens[ex.id] = int(itens.get(ex.id, 0)) + int(ex.qtd[0])
	if rng.randf() < 0.3:
		itens["po_espiritual"] = int(itens.get("po_espiritual", 0)) + 1
	for id in itens:
		itens[id] = int(itens[id]) * Eventos.mult_do_totem(String(id))  # Festival dos Totens: frutas em dobro
		j.inventario.adicionar(id, itens[id])
	if Ginasios.liberado(j) and rng.randf() < float(Ginasios.cfg().totem_doce):  # doce para as guardiãs dos ginásios
		itens["doce_animo"] = 1
		j.inventario.adicionar("doce_animo", 1)
	var t_esp := Espiritos.achados(j, "totem", rng, 1.0, "cacador")
	var hoje := dia_de(agora)
	var primeiro: bool = String(j.mundo.get("totem_dia", "")) != hoje
	j.mundo["totem_dia"] = hoje
	var xp := int(d.xp) + (int(d.xp_primeiro_do_dia) if primeiro else 0)
	var subiu := dar_xp_mago(j, xp)
	j.diario["totens_girados"] = int(j.diario.get("totens_girados", 0)) + 1
	var ovo := Ovos.tentar_do_totem(j, rng)  # às vezes o totem dá um ovo (choca andando)
	return {"ok": true, "itens": itens, "xp": xp * mult_xp(j), "primeiro_do_dia": primeiro, "subiu": subiu, "espirito": t_esp, "ovo": ovo}


# ================================================================ itens de tempo (K4, K5)

## Segundos de jogo restantes do efeito (0 = apagado).
static func efeito_restante(j: Jogador, id: String) -> float:
	return float(j.efeitos.get(id, 0.0))


static func efeito_ativo(j: Jogador, id: String) -> bool:
	return efeito_restante(j, id) > 0.0


## Usa um item de tempo: +30 min, sem passar de 60 min. Retorna "" ou o motivo.
static func usar_efeito(j: Jogador, id: String) -> String:
	var e: Dictionary = dados().efeitos.get(id, {})
	if e.is_empty():
		return "Este item não tem efeito de tempo."
	var maximo := float(e.max_min) * 60.0
	if efeito_restante(j, id) >= maximo - 1.0:
		return "%s já está no máximo (%d min)." % [e.nome, int(e.max_min)]
	if not j.inventario.remover(id):
		return "Você não tem %s." % e.nome
	j.efeitos[id] = minf(maximo, efeito_restante(j, id) + float(e.min) * 60.0)
	return ""


## Passa o tempo de jogo dos efeitos. Retorna os nomes dos que acabaram agora.
static func avancar_efeitos(j: Jogador, dt: float) -> Array:
	var acabou: Array = []
	for id in j.efeitos.keys():
		var antes := float(j.efeitos[id])
		if antes <= 0.0:
			j.efeitos.erase(id)
			continue
		var depois := antes - dt
		if depois <= 0.0:
			j.efeitos.erase(id)
			acabou.append(String(dados().efeitos.get(id, {}).get("nome", id)))
		else:
			j.efeitos[id] = depois
	return acabou


## Isca Aromática: chance de encontro por passo na grama alta.
static func chance_encontro(j: Jogador, base: float) -> float:
	if not efeito_ativo(j, "isca_aromatica"):
		return base
	var e: Dictionary = dados().efeitos.isca_aromatica
	return maxf(base, minf(float(e.chance_max), base * float(e.mult_encontro)))


## Isca Aromática: na área, só quem é do elemento do reino (sem nenhum, fica a área toda).
static func area_da_isca(j: Jogador, area: Array, elemento: String) -> Array:
	if elemento == "" or not efeito_ativo(j, "isca_aromatica"):
		return area
	var r := area.filter(func(id): return elemento in Dados.especies[id].elementos)
	return area if r.is_empty() else r


## Chá do Estudo: XP do mago e dos Místicos em dobro.
static func mult_xp(j: Jogador) -> int:
	return 2 if efeito_ativo(j, "cha_estudo") else 1


## Dá XP ao mago já com o Chá. Retorna quantos níveis subiu.
static func dar_xp_mago(j: Jogador, xp: int) -> int:
	return j.dar_xp(roundi(xp * Criador.mult_xp() * mult_xp(j) * Descanso.mult() * (Espiritos.mult(j, "xp") + Armadura.bonus(j, "xp")) * Lar.mult(j, "xp_mago") * (1.0 + Cozinha.bonus(j, "xp_mago"))))


## Dá XP a um Místico já com o Chá.
## `lutou`: venceu e esteve em campo. Aí também entra a Marca de Batalha (do nível 40 até o máximo).
static func dar_xp_mistico(j: Jogador, m: Mistico, xp: int, lutou := true, pontos := 1) -> int:
	if lutou:
		Progressao.ganhar_marca(m, pontos)
	return Progressao.dar_xp(m, roundi(xp * Criador.mult_xp() * mult_xp(j) * Descanso.mult() * Atributos.mult_xp_criaturas(j) * Casa.mult_xp_altar(j, m) * Companheiro.mult_xp(j, m) * (Espiritos.mult(j, "xp") + Armadura.bonus(j, "xp")) * Lar.mult(j, "xp") * MoveisVivos.mult_xp(j) * (1.0 + Cozinha.bonus(j, "xp"))), Progressao.limite_do_mago(j.nivel))


## A Vela do Laço vale para este encontro? Lendárias, supremas, cintilantes e a batalha guiada têm batalha.
static func captura_direta(j: Jogador, m: Mistico) -> bool:
	if not efeito_ativo(j, "vela_laco"):
		return false
	return not m.raridade in Dados.LENDARIAS and not m.cintilante


# ================================================================ XP de coleção (K6)

static func _xpc() -> Dictionary:
	Dados.garantir()
	return Dados.progressao.get("xp_colecao", {})


## XP de mago por uma captura (chamar DEPOIS de pôr o Místico no estábulo).
## `primeira`: era a 1ª captura da linha? (o chamador sabe antes de adicionar). Retorna textos.
static func ao_capturar(j: Jogador, m: Mistico, primeira: bool, excelente := false) -> Array:
	var c := _xpc()
	var xp := int(c.get("captura", 0))
	var partes: Array = []
	if excelente:
		xp += int(c.get("excelente", 0))
		partes.append("arremesso Excelente")
	if primeira:
		xp += int(c.get("primeira_especie", 0))
		partes.append("espécie nova")
	if m.cintilante:
		xp += int(c.get("cintilante", 0))
		partes.append("Cintilante")
	var txt: Array = []
	var do_dia := Eventos.bonus_essencia(m.especie_id)
	var ess := Talentos.ganhar_essencia(j, roundi(Talentos.essencia_captura(j, m, primeira) * (1.0 + do_dia)))
	if do_dia > 0.0:
		Eventos.estado(j).capturas_tipo = int(Eventos.estado(j).capturas_tipo) + 1
	txt.append("+%d Seiva Arcana%s" % [ess, "" if do_dia <= 0.0 else " (%s: +%d%%)" % ["Caçada Elemental" if Eventos.ativo() == "cacada" else "tipo do dia", roundi(do_dia * 100)]])
	var subiu := dar_xp_mago(j, xp)
	txt.append("+%d XP de mago pela captura%s" % [xp * mult_xp(j), (" (" + ", ".join(partes) + ")") if not partes.is_empty() else ""])
	if subiu > 0:
		txt.append("Você subiu para o nível de mago %d!" % j.nivel)
	return txt


## Era a 1ª captura desta linha evolutiva? (antes de adicionar)
static func primeira_captura(j: Jogador, especie_id: String) -> bool:
	return int(j.diario.especies_capturadas.get(Progressao.especie_base(especie_id), 0)) == 0


## XP de mago por evoluir. Retorna textos.
static func ao_evoluir(j: Jogador, nova_especie: String) -> Array:
	var c := _xpc()
	var ev: Dictionary = j.diario.get("evolucoes", {})
	var primeira := int(ev.get(nova_especie, 0)) == 0
	ev[nova_especie] = int(ev.get(nova_especie, 0)) + 1
	j.diario["evolucoes"] = ev
	var xp := int(c.get("evoluir", 0)) + (int(c.get("primeira_evolucao", 0)) if primeira else 0)
	var txt: Array = ["+%d XP de mago pela evolução%s" % [xp * mult_xp(j), " (1ª vez!)" if primeira else ""]]
	var ess := Talentos.ganhar_essencia(j, roundi(int(Talentos.cfg().essencia.evoluir) * Talentos.mult_essencia(j)))
	txt.append("+%d Seiva Arcana" % ess)
	if dar_xp_mago(j, xp) > 0:
		txt.append("Você subiu para o nível de mago %d!" % j.nivel)
	return txt


# ================================================================ expedição (K7)

static func expedicao_ativa(j: Jogador) -> bool:
	return not j.expedicao.is_empty() and j.buscar(String(j.expedicao.get("batedor", ""))) != null


## Manda um batedor. Ele sai do time enquanto explora. Retorna "" ou o motivo.
static func iniciar_expedicao(j: Jogador, uid: String, reino: String, agora := -1.0) -> String:
	if agora < 0:
		agora = Time.get_unix_time_from_system()
	var m := j.buscar(uid)
	if m == null:
		return "Escolha um Místico."
	if Aprendizes.com_quem(j, uid) != "":
		return "Este Místico está emprestado a um aprendiz."
	if Guilda.em_servico(j, uid):
		return "Este Místico está num serviço da Guilda."
	if Ginasios.defendendo(j, uid):
		return "Este Místico está defendendo um ginásio."
	if uid in j.time_ids and j.time_ids.size() <= 1:
		return "Ele é o único do seu time."
	j.time_ids.erase(uid)
	j.expedicao = {"batedor": uid, "reino": reino, "inicio": agora}
	return ""


## Chama o batedor de volta (ele volta para o time se houver vaga).
static func encerrar_expedicao(j: Jogador) -> void:
	var uid := String(j.expedicao.get("batedor", ""))
	j.expedicao = {}
	if j.buscar(uid) and j.time_ids.size() < 3 and not uid in j.time_ids:
		j.time_ids.append(uid)


## Marca agora como o começo do tempo "fechado" (o mundo chama ao salvar: o tempo com o jogo aberto não conta).
static func marcar_expedicao(j: Jogador, agora := -1.0) -> void:
	if j.expedicao.is_empty():
		return
	if agora < 0:
		agora = Time.get_unix_time_from_system()
	j.expedicao.inicio = agora


## Espécies que a expedição encontra no reino: comuns e incomuns da natureza, sem dragões nem lendárias.
static func especies_expedicao(reino: String) -> Array:
	Dados.garantir()
	var r: Array = []
	var mapa_id := "reino_inicial" if reino == "" or reino == "ozne" else "reino_" + reino
	if not FileAccess.file_exists("res://data/mapas/%s.json" % mapa_id):
		return r
	var m := Mapa.carregar(mapa_id)
	for z in m.zonas:
		for id in z.get("especies", []):
			var e: Dictionary = Dados.especies.get(id, {})
			if e.is_empty() or e.raridade not in ["comum", "incomum"] or String(e.get("classe", "")) == "dragao":
				continue
			if e.get("na_natureza", true) == false or id in r:
				continue
			r.append(id)
	return r


## Resolve o tempo fechado: 1 encontro por intervalo (até o máximo de horas), cada um gasta 1 selo.
## Retorna [{especie, nivel, capturado, cintilante, selo}]. Relógio para trás não dá nada.
static func resolver_expedicao(j: Jogador, rng: RandomNumberGenerator, agora := -1.0) -> Array:
	if not expedicao_ativa(j):
		return []
	if agora < 0:
		agora = Time.get_unix_time_from_system()
	var cfg: Dictionary = dados().expedicao
	var inicio := float(j.expedicao.get("inicio", agora))
	var passou := agora - inicio
	if passou <= 0:
		j.expedicao.inicio = agora
		return []
	var intervalo := float(cfg.intervalo_min) * 60.0
	var maximo := int(float(cfg.max_horas) * 3600.0 / intervalo)
	var n := mini(maximo, int(passou / intervalo))
	if n <= 0:
		return []
	n += int(Oficina.valor(j, "expedicao_extra"))  # Rede de Expedição
	# o resto do intervalo continua contando
	j.expedicao.inicio = agora - fmod(passou, intervalo) if int(passou / intervalo) <= maximo else agora
	var especies := especies_expedicao(String(j.expedicao.get("reino", "")))
	if especies.is_empty():
		return []
	var batedor := j.buscar(String(j.expedicao.batedor))
	var res: Array = []
	for i in n:
		var id: String = Campanha.sortear_especie(especies, mini(j.nivel, 49), 0, rng)
		var nv := clampi(batedor.nivel + rng.randi_range(-3, 1), 2, int(Dados.progressao.mistico.nivel_max))
		var m := Mistico.criar(id, Progressao.nivel_chegada(id, "expedicao", nv), rng)
		m.sortear_golpes(rng)
		m.sortear_sexo(rng)
		m.cintilante = rng.randi_range(1, int(cfg.cintilante_1_em)) == 1
		if m.cintilante:
			m.virar_cintilante(rng)
		var base := Progressao.especie_base(id)
		j.diario.especies_vistas[base] = int(j.diario.especies_vistas.get(base, 0)) + 1
		if m.cintilante:
			j.diario.cintilantes_vistos[id] = int(j.diario.cintilantes_vistos.get(id, 0)) + 1
		var item := {"especie": id, "nivel": nv, "capturado": false, "cintilante": m.cintilante, "selo": ""}
		var selo := _selo_para_expedicao(j)
		if selo != "":
			j.inventario.remover("selo_" + selo)
			item.selo = selo
			var chance := minf(0.95, float(Dados.config_cartas.captura_base[m.raridade]) * Captura.mult_estagio(m.especie_id) * float(Dados.config_cartas.selos[selo].multiplicador))
			if rng.randf() < chance:
				j.adicionar_mistico(m, "Expedição")
				Bolsa.abrir_vaga(j)
				j.diario.capturas += 1
				item.capturado = true
		res.append(item)
	j.diario["expedicoes"] = int(j.diario.get("expedicoes", 0)) + 1
	return res


## O selo padrão, se houver; senão o mais barato que houver.
static func _selo_para_expedicao(j: Jogador) -> String:
	if j.inventario.quantidade("selo_" + j.selo_padrao) > 0:
		return j.selo_padrao
	for s in Captura.SELOS:
		if j.inventario.quantidade("selo_" + s) > 0:
			return s
	return ""
