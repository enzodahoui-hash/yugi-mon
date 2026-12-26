class_name Batalha
extends RefCounted
## Regras de uma batalha 3 contra 1 (GDD seção 5). Não depende de telas:
## a interface só chama os métodos públicos e escuta o sinal `evento`.
##
## Fluxo de um turno: o jogador age primeiro (só um buff de prioridade do inimigo passa a frente;
## nesse caso o inimigo age dentro de novo_turno()). O jogador pode usar 1 carta (ação extra) e depois
## escolhe golpe OU troca, o que encerra a ação dele.

signal evento(texto: String, tipo: String)  # tipo: "info", "bom", "ruim", "sistema"
signal estado_mudou(novo: String)
## Para animações: alvo_inimigo = true quando o inimigo levou o golpe.
signal golpe_acertou(alvo_inimigo: bool, valor: int, mult: float, hp_restante: int, hp_max: int)
## Só para efeitos visuais: elemento que o golpe usou (já com a fusão), emitido logo antes de golpe_acertou.
signal golpe_elemento(elemento: String, alvo_inimigo: bool)
signal troca(indice: int)
## Um golpe de carga começou (o atacante concentra energia neste turno).
signal golpe_carregando(do_jogador: bool, elemento: String)
## Cura (cartas, regeneração, dreno): a tela mostra o número verde e anima a barra.
signal hp_mudou(alvo_inimigo: bool, valor: int, hp_restante: int, hp_max: int)
## Golpe de apoio (sem dano) ou proteção: a tela mostra a aura em quem usou.
signal golpe_suporte(atac: Mistico, g: Dictionary)

enum Estado { AGUARDANDO_JOGADOR, TROCA_OBRIGATORIA, CAPTURA, CAPTURADO, FUGIU, DERROTA, VITORIA, AGUARDANDO_DESVIO }

var time: Array[Mistico] = []
var ativo := 0
var inimigo: Mistico
var estado: Estado = Estado.AGUARDANDO_JOGADOR
var turno := 0
var jogador_primeiro := true
var mana := 0
var mana_max := 10
var mana_por_turno := 2
var deck: Array = []
var carta_atual := ""
var carta_usada_no_turno := false
var descartes := 2
var aprisionado := false
var falhas_captura := 0
var selo_captura := ""  # selo da captura clássica ("" se foi no arremesso)
var bonus_captura := 0.0  # Espíritos: soma na chance de captura (fração)
var sem_sorte := false  # Enigma de Duelo: dano médio, sem crítico nem erro; efeito com chance entra se ela for de metade para cima
var talentos_jog: Dictionary = {}  # Árvore Arcana do jogador: dano_<tipo>, afinidade, pele_elemental, mestre_elementos, ultimo_folego
var _ultimo_folego_usado := false
var rng := RandomNumberGenerator.new()
var _novo_turno_pendente := false
## Batalha guiada (a primeira do jogo): o jogador sempre age primeiro, o inimigo nunca derruba
## o Místico do jogador e a captura é garantida. Só vale para esta batalha; as regras normais não mudam.
var guiada := false
## O jogador saiu correndo (botão Fugir): termina sem vitória nem recompensa.
var jogador_fugiu := false
## Batalha selvagem comum: um golpe do inimigo tira no máximo 1/3 da vida de um Místico do jogador
## (pedido do dono: dois golpes não podem derrubar ninguém). Raids, ginásios e chefes não usam.
var amigavel := false
## Chefe de saga: fases que disparam quando a vida dele cai ({vida, texto, buffs, cura, elementos}) e vitória sem captura
## (a criatura vem na história). `abertura` troca a frase do começo.
var fases: Array = []
var sem_captura := false
var abertura := ""
const TETO_DANO_AMIGAVEL := 0.34
## Selvagem Alfa (core/alfa.gd): junta força num turno e solta no outro. Quem se defende leva pouco e ele fica sem fôlego.
var alfa := false
var alfa_preparo := ""  # o golpe que ele está preparando ("" = nenhum)
var em_guarda := false
var _alfa_cansado := false
var alfa_soltos := 0  # golpes carregados que ele soltou e quantos foram segurados (lição da derrota)
var alfa_defendidos := 0
var _alfa_soltando := false
var _alfa_desde := 0
## Selvagem fraco demais: vale o botão "Vencer já".
var facil := false
var vencida_ja := false
## Último golpe aplicado (só para a tela escolher a animação; não muda regra nenhuma).
var ultimo_golpe: Dictionary = {}
## Quem bateu e quem apanhou no último golpe (a tela estratégica usa para achar as criaturas).
var ultimo_atac: Mistico
var ultimo_alvo: Mistico
var ultimo_curado: Mistico
## Golpe supremo: só 1 por batalha.
var supremo_usado := false
## Corrente arcana: cartas em turnos seguidos ficam mais fortes (+10% por elo, até 3).
var corrente := 0
var _turno_ultima_carta := -10
## Expansão de golpes (H3): último golpe de cada um (Proteger falha se repetir), usos na batalha
## (Bola de Magma cresce), último elemento recebido (Escamas Reluzentes), reviver 1 vez por lado,
## foto do HP e estados no começo do turno (Areia do Tempo, Ciclo Eterno) e turno com cartas grátis.
var _ultimo_usado := {}
var _protecoes := {}  # quantas vezes cada um já se protegeu na luta (o automático para na 3ª)
var _usos := {}
var _ultimo_el_recebido := {}
var _reviveu := {}
var _foto_anterior := {}
var _foto_atual := {}
var _mana_gratis := {false: -1, true: -1}
## Golpe em dupla (H4): força extra pelas formas dos dois e quem participa.
var _mult_dupla := 1.0
var _dupla_atual: Array = []


func _init(p_time: Array[Mistico], p_inimigo: Mistico, p_deck: Array, semente := -1) -> void:
	Dados.garantir()
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	time = p_time
	inimigo = p_inimigo
	deck = p_deck.duplicate()
	_embaralhar(deck)
	var cfg: Dictionary = Dados.config_cartas
	mana = cfg.mana.inicial
	mana_max = cfg.mana.maximo
	mana_por_turno = cfg.mana.por_turno
	descartes = cfg.descartes_por_batalha


func comecar() -> void:
	if abertura != "":
		_emitir(abertura, "sistema")
	else:
		_emitir("Um %s selvagem apareceu!" % inimigo.nome if inimigo.apelido == "" else "%s, o Procurado, apareceu!" % inimigo.apelido, "sistema")
	novo_turno()


func mistico_ativo() -> Mistico:
	return time[ativo]


func carta() -> Dictionary:
	return Dados.cartas.get(carta_atual, {})


# ---------------------------------------------------------------- turnos

func novo_turno() -> void:
	turno += 1
	mana = mini(mana_max, mana + mana_por_turno)
	carta_usada_no_turno = false
	em_guarda = false
	_fotografar(time + [inimigo])
	if _efeitos_de_turno():
		return
	mistico_ativo().passar_turno_buffs()
	inimigo.passar_turno_buffs()
	if carta_atual == "":
		_comprar()
	# pedido do dono (16/12): o jogador sempre age primeiro; só um golpe/carta de prioridade do inimigo
	# (buff "primeiro") passa a frente, e o mesmo buff no Místico do jogador devolve a vez.
	jogador_primeiro = true
	if inimigo.buffs.has("primeiro") and not guiada:
		jogador_primeiro = false
	if mistico_ativo().buffs.has("primeiro") or alfa_preparo != "":
		jogador_primeiro = true
	_emitir("— Turno %d: %s —" % [turno, "você age primeiro" if jogador_primeiro else "o inimigo age primeiro"], "sistema")
	_mudar_estado(Estado.AGUARDANDO_JOGADOR)
	if not jogador_primeiro:
		_acao_inimigo()


func pode_agir() -> bool:
	return estado == Estado.AGUARDANDO_JOGADOR


func jogador_golpe(indice: int) -> void:
	if not pode_agir():
		return
	var a := mistico_ativo()
	if _perde_acao(a):
		_fim_acao_jogador()
		return
	var gid: String = a.golpes[indice]
	if a.buffs.has("carga"):  # golpe concentrado no turno anterior: solta agora
		gid = String(a.buffs.carga.golpe)
	elif not golpe_usavel(a, gid, inimigo):
		if not sem_golpe_usavel(a, inimigo):
			return
		gid = GOLPE_IMPROVISO  # nenhum golpe disponível: luta com o que tem
	_usar_golpe(a, inimigo, gid, true)
	_fim_acao_jogador()


## Quando nenhum golpe equipado pode ser usado (recarga, medo, golpe final), sai uma Investida.
const GOLPE_IMPROVISO := "investida"


func sem_golpe_usavel(m: Mistico, alvo: Mistico = null) -> bool:
	for gid in m.golpes:
		if golpe_usavel(m, gid, alvo):
			return false
	return not m.buffs.has("carga")


## O golpe está livre? (golpes fortes com recarga esperam alguns turnos)
func golpe_pronto(m: Mistico, gid: String) -> bool:
	return not m.buffs.has("recarga_" + gid)


## Congelado ou atordoado: perde esta ação (e o estado acaba). Sono: perde até acordar.
## Petrificado: perde 1 ação. Paralisia: 25% de perder a ação.
func _perde_acao(m: Mistico) -> bool:
	var tipo := "bom" if _eh_ini(m) else "ruim"
	for k in ["congelado", "atordoado"]:
		if m.buffs.has(k):
			m.buffs.erase(k)
			_emitir("%s está %s e não consegue agir!" % [m.nome, "congelado" if k == "congelado" else "atordoado"], tipo)
			return true
	if m.buffs.has("sono"):
		_emitir("%s está dormindo…" % m.nome, tipo)
		return true
	if m.buffs.has("petrificado") and not m.buffs.petrificado.get("perdeu", false):
		m.buffs.petrificado["perdeu"] = true
		_emitir("%s está petrificado e não se move." % m.nome, tipo)
		return true
	if m.buffs.has("paralisia") and _chance(0.25):
		_emitir("%s está paralisado e não consegue agir!" % m.nome, tipo)
		return true
	return false


## Sorteio de um efeito. No Enigma de Duelo não há sorteio.
func _chance(p: float) -> bool:
	return p >= 0.5 if sem_sorte else rng.randf() < p


## Guarda HP e estados de todos no começo do turno (a Areia do Tempo e o Ciclo Eterno voltam a ela).
func _fotografar(todos: Array) -> void:
	_foto_anterior = _foto_atual
	_foto_atual = {}
	for m in todos:
		_foto_atual[m] = {"hp": m.hp, "estados": m.buffs.keys().filter(func(k): return Dados.estado_ruim(k))}


## Usa um golpe com todas as mecânicas: carga, recarga, precisão, vários acertos, recuo,
## dreno, estados, mudanças de atributo e os efeitos da expansão (H3: área, cura do time,
## barreiras, efeitos em si mesmo, golpes das lendárias…).
func _usar_golpe(atac: Mistico, alvo: Mistico, gid: String, do_jogador: bool) -> void:
	var g: Dictionary = Dados.golpes[gid].duplicate()
	g["_id"] = gid
	if g.get("carga", false) and not atac.buffs.has("carga"):
		atac.buffs.carga = {"turnos": 3, "valor": 0, "golpe": gid, "no_ar": bool(g.get("no_ar", false))}
		golpe_carregando.emit(do_jogador, String(g.elemento))
		if g.get("no_ar", false):  # Mergulho Celeste: sobe e fica fora de alcance até mergulhar
			_emitir("%s sobe alto no céu para %s…" % [atac.nome, g.nome], "info" if do_jogador else "ruim")
		else:
			_emitir("%s concentra energia para %s…" % [atac.nome, g.nome], "info" if do_jogador else "ruim")
		return
	atac.buffs.erase("carga")
	if int(g.get("recarga", 0)) > 0:
		atac.buffs["recarga_" + gid] = {"turnos": int(g.recarga) + 1, "valor": 0}
	if g.get("rapido", false):
		atac.buffs.primeiro = {"turnos": 2, "valor": 1}
	if String(g.get("tipo", "")) in ["corpo", "sequencia"] and atac.buffs.has("sangramento"):
		atac.buffs.sangramento["corpo"] = true  # sangramento dobra no próximo tique
	var repetiu: bool = _ultimo_usado.get(atac, "") == gid
	_ultimo_usado[atac] = gid
	if atac.buffs.has("confusao") and _chance(0.3):
		var dc := maxi(1, roundi(_calcular(atac, atac, {"poder": maxf(30.0, float(g.poder)) * 0.5, "elemento": "neutro"}).dano))
		_ferir(atac, dc)
		_emitir("%s está confuso e se acertou! (−%d HP)" % [atac.nome, dc], "bom" if not do_jogador else "ruim")
		return
	if g.has("so_alvo_fraco") and float(alvo.hp) > float(alvo.hp_max) * float(g.so_alvo_fraco):
		_emitir("%s tentou %s, mas %s ainda está forte demais." % [atac.nome, g.nome, alvo.nome], "bom" if not do_jogador else "ruim")
		return
	if g.get("proteger", false):
		if repetiu:
			_emitir("%s tentou se proteger de novo e falhou!" % atac.nome, "bom" if not do_jogador else "ruim")
			return
		atac.buffs.protegido = {"turnos": 2, "valor": 0}
		_protecoes[atac] = int(_protecoes.get(atac, 0)) + 1
		ultimo_golpe = g
		ultimo_atac = atac
		golpe_suporte.emit(atac, g)
		_emitir("%s usou %s e se protege de todo dano!" % [atac.nome, g.nome], "info" if do_jogador else "ruim")
		return
	var total := 0
	if int(g.poder) > 0:
		var prec := float(g.get("precisao", 1.0))
		if atac.buffs.has("cego"):
			prec -= float(atac.buffs.cego.valor)
		if atac.buffs.has("lama"):
			prec -= 0.25
		if not g.get("rapido", false) and (prec < 0.5 if sem_sorte else rng.randf() > prec):
			ultimo_golpe = g
			_emitir("%s usou %s, mas errou!" % [atac.nome, g.nome], "bom" if not do_jogador else "ruim")
			return
		for t in _alvos_do_golpe(atac, alvo, g):
			total += _golpe_em(atac, t, g, do_jogador)
	else:  # golpe de apoio: sem dano, só efeitos
		ultimo_golpe = g
		ultimo_atac = atac
		ultimo_alvo = alvo
		golpe_suporte.emit(atac, g)
		_emitir("%s usou %s!" % [atac.nome, g.nome], "info" if do_jogador else "ruim")
		for t in _alvos_do_golpe(atac, alvo, g):
			_efeitos_no_alvo(atac, t, g, do_jogador)
	_efeitos_proprios(atac, alvo, g, do_jogador, total)
	_usos[atac] = _usos.get(atac, {})
	_usos[atac][gid] = int(_usos[atac].get(gid, 0)) + 1


## Quem voa (campo "anim" das espécies, Fase J): o Terremoto não acerta.
static func voa(m: Mistico) -> bool:
	return String(Dados.especies.get(m.especie_id, {}).get("anim", "anda")) == "voa"


## No meio do Mergulho Celeste (subiu e ainda não mergulhou): nenhum golpe o alcança.
static func no_ar(m: Mistico) -> bool:
	return m.buffs.has("carga") and bool(m.buffs.carga.get("no_ar", false))


## Um golpe com dano em um alvo (vários acertos, elementos por acerto, dreno, recuo, estados).
func _golpe_em(atac: Mistico, t: Mistico, g: Dictionary, do_jogador: bool) -> int:
	if g.get("nao_acerta_voadores", false) and (voa(t) or no_ar(t)):
		_emitir("%s está no ar: %s não o alcança." % [t.nome, g.nome], "info")
		return 0
	if g.get("quebra_escudo", false) and (t.buffs.has("escudo") or t.buffs.has("barreira")):
		t.buffs.erase("escudo")
		t.buffs.erase("barreira")
		_emitir("%s quebrou a proteção de %s!" % [atac.nome, t.nome], "info" if do_jogador else "ruim")
	var n := 1
	if g.has("acertos"):
		n = rng.randi_range(int(g.acertos[0]), int(g.acertos[1]))
	var total := 0
	var hits := 0
	for i in n:
		if t.caido():
			break
		var gi := g
		if g.has("elementos_acertos") or g.get("divide_poder", false):
			gi = g.duplicate()
			if g.has("elementos_acertos"):
				var els: Array = g.elementos_acertos
				gi.elemento = els[i % els.size()]
			if g.get("divide_poder", false):
				gi.poder = float(g.poder) / float(n)
		var d := _aplicar_golpe(atac, t, gi, do_jogador, 1.0, i, n)
		total += d
		hits += 1
		if d > 0 and g.get("estado_por_acerto", false) and not t.caido():
			_aplicar_estados(atac, t, g, do_jogador)
	if n > 1:
		_emitir("Acertou %d vezes! (%d de dano no total)" % [hits, total], "info" if do_jogador else "ruim")
	if total <= 0:
		return 0
	if float(g.get("dreno", 0.0)) > 0.0 and not atac.caido():
		_curar(atac, roundi(total * float(g.dreno)), "%s absorveu energia do golpe" % atac.nome)
	if float(g.get("recuo", 0.0)) > 0.0 and not atac.caido():
		var r := mini(roundi(total * float(g.recuo)), atac.hp - 1)
		if r > 0:
			atac.hp -= r
			ultimo_golpe = {"tique": true}
			ultimo_alvo = atac
			golpe_acertou.emit(_eh_ini(atac), r, 1.0, atac.hp, atac.hp_max)
			_emitir("%s sofreu %d de recuo." % [atac.nome, r], "ruim" if do_jogador else "bom")
	if not g.get("estado_por_acerto", false):
		_efeitos_no_alvo(atac, t, g, do_jogador)
	else:
		_buffs_no_alvo(t, g)
	return total


## Estados, perda de atributo e remoção de buffs no alvo.
func _efeitos_no_alvo(atac: Mistico, t: Mistico, g: Dictionary, do_jogador: bool) -> void:
	if t.caido():
		return
	_aplicar_estados(atac, t, g, do_jogador)
	_buffs_no_alvo(t, g)
	if g.get("remove_buffs", false):
		var tirou := false
		for k in BUFFS_REMOVIVEIS:
			if t.buffs.has(k):
				t.buffs.erase(k)
				tirou = true
		if tirou:
			_emitir("%s perdeu as proteções e melhorias!" % t.nome, "bom" if do_jogador else "ruim")


const BUFFS_REMOVIVEIS := ["escudo", "buff_def", "buff_atk", "buff_vel", "esquiva", "reflexo", "barreira", "invisivel",
	"furia", "foco", "petrificado", "protegido", "carga_eletrica"]
const VERBO_ESTADO := {"queimadura": "está queimando", "veneno": "foi envenenado", "congelado": "congelou",
	"atordoado": "ficou atordoado", "cego": "ficou ofuscado", "encharcado": "ficou encharcado", "enraizado": "foi enraizado",
	"sangramento": "está sangrando", "paralisia": "ficou paralisado", "sono": "adormeceu", "confusao": "ficou confuso",
	"medo": "ficou com medo", "marcado": "foi marcado", "maldicao": "foi amaldiçoado", "lama": "ficou enlameado",
	"provocado": "foi provocado", "lento": "ficou lento"}


func _aplicar_estados(atac: Mistico, t: Mistico, g: Dictionary, do_jogador: bool) -> void:
	var lista: Array = []
	if g.has("estado"):
		lista.append(g.estado)
	lista.append_array(g.get("estados", []))
	for e in lista:
		if _chance(float(e.chance)) and not t.buffs.has(e.id):
			var b := {"turnos": int(e.turnos), "valor": e.valor}
			for extra in ["crescente", "incuravel"]:
				if e.get(extra, false):
					b[extra] = true
			if e.id == "provocado":
				b["por"] = atac
			t.buffs[e.id] = b
			_emitir("%s %s!" % [t.nome, VERBO_ESTADO.get(e.id, e.id)], "bom" if do_jogador else "ruim")


func _buffs_no_alvo(t: Mistico, g: Dictionary) -> void:
	var lista: Array = g.get("buffs", []).duplicate()
	if g.has("buff"):
		lista.append(g.buff)
	for b in lista:
		if String(b.alvo) == "si" or t.caido():
			continue
		t.buffs[b.stat] = {"turnos": int(b.turnos) + 1, "valor": maxf(float(b.valor), float(t.buffs.get(b.stat, {}).get("valor", 0.0)))}


## Efeitos em quem usou o golpe e no time dele (curas, buffs, barreiras, golpes das lendárias…).
func _efeitos_proprios(atac: Mistico, alvo: Mistico, g: Dictionary, do_jogador: bool, total: int) -> void:
	if atac.caido():
		return
	if String(g.get("classe", "")) == "lutador":  # cada golpe de lutador seguido soma ao próximo
		var passo := _passo_embalo(atac)
		atac.buffs.embalo = {"turnos": 3, "valor": minf(passo.y, float(atac.buffs.get("embalo", {}).get("valor", 0.0)) + passo.x)}
	else:
		atac.buffs.erase("embalo")
	if total > 0 and atac.buffs.has("carga_eletrica") and String(g.elemento) in ["agua", "vento"]:
		atac.buffs.erase("carga_eletrica")
	if total <= 0 and int(g.poder) > 0:
		return  # errou ou foi bloqueado: nada do resto acontece
	var lista: Array = g.get("buffs", []).duplicate()
	if g.has("buff"):
		lista.append(g.buff)
	for b in lista:
		if String(b.alvo) == "si":
			atac.buffs[b.stat] = {"turnos": int(b.turnos) + 1, "valor": maxf(float(b.valor), float(atac.buffs.get(b.stat, {}).get("valor", 0.0)))}
	for ef in g.get("efeito_proprio", []):
		var t := int(ef.turnos) + 1
		match String(ef.id):
			"escudo":
				atac.buffs.escudo = {"turnos": t, "valor": roundi(atac.hp_max * float(ef.valor))}
			"barreira":
				var els: Array = ef.get("elementos", []).duplicate()
				if ef.get("ultimo_elemento", false) and _ultimo_el_recebido.has(atac):
					els = [_ultimo_el_recebido[atac]]
				atac.buffs.barreira = {"turnos": t, "valor": 0, "elementos": els}
			_:
				atac.buffs[ef.id] = {"turnos": t, "valor": float(ef.valor)}
		_emitir("%s ganhou %s." % [atac.nome, Dados.nome_estado(String(ef.id))], "info" if do_jogador else "ruim")
	for chave in ["efeito_time", "efeito_dupla"]:  # golpes em dupla: efeito no time ou nos dois da dupla
		if not g.has(chave):
			continue
		var ef: Dictionary = g[chave]
		var quem: Array = _aliados(atac) if chave == "efeito_time" else _dupla_atual.filter(func(x): return not x.caido())
		for a in quem:
			if String(ef.id) == "escudo":
				a.buffs.escudo = {"turnos": int(ef.turnos) + 1, "valor": roundi(a.hp_max * float(ef.valor))}
			else:
				a.buffs[ef.id] = {"turnos": int(ef.turnos) + 1, "valor": float(ef.valor)}
		_emitir("%s: %s para %s." % [g.nome, Dados.nome_estado(String(ef.id)), "o time" if chave == "efeito_time" else "a dupla"], "info" if do_jogador else "ruim")
	if float(g.get("cura", 0.0)) > 0.0:
		_curar(atac, roundi(atac.hp_max * float(g.cura)), "%s se recupera" % atac.nome)
	if float(g.get("cura_time", 0.0)) > 0.0:
		for a in _aliados(atac):
			_curar(a, roundi(a.hp_max * float(g.cura_time)), "%s cura %s" % [g.nome, a.nome])
	if float(g.get("cura_aliado", 0.0)) > 0.0:
		var pior: Mistico = atac
		for a in _aliados(atac):
			if float(a.hp) / a.hp_max < float(pior.hp) / pior.hp_max:
				pior = a
		_curar(pior, roundi(pior.hp_max * float(g.cura_aliado)), "%s cura %s" % [g.nome, pior.nome])
	if float(g.get("dreno_time", 0.0)) > 0.0 and total > 0:
		for a in _aliados(atac):
			_curar(a, roundi(total * float(g.dreno_time)), "%s cura %s" % [g.nome, a.nome])
	if g.has("buff_time"):
		var bt: Dictionary = g.buff_time
		for a in _aliados(atac):
			a.buffs[bt.stat] = {"turnos": int(bt.turnos) + 1, "valor": maxf(float(bt.valor), float(a.buffs.get(bt.stat, {}).get("valor", 0.0)))}
		_emitir("O time de %s fica mais %s!" % [atac.nome, "forte" if bt.stat == "buff_atk" else "veloz"], "info" if do_jogador else "ruim")
	if int(g.get("barreira_time", 0)) > 0:
		for a in _aliados(atac):
			a.buffs.barreira = {"turnos": int(g.barreira_time) + 1, "valor": 0, "elementos": []}
		_emitir("Uma barreira envolve o time de %s." % atac.nome, "info" if do_jogador else "ruim")
	if g.get("limpa", false):
		_limpar_estados(atac)
	if g.has("cura_turno_time"):
		for a in _aliados(atac):
			a.buffs.regen = {"turnos": int(g.cura_turno_time.turnos), "valor": float(g.cura_turno_time.valor)}
		_emitir("Uma luz prateada envolve o time de %s." % atac.nome, "info" if do_jogador else "ruim")
	if float(g.get("reviver_um", 0.0)) > 0.0 and not _reviveu.get(_eh_ini(atac), false):
		for a in _aliados(atac, true):
			if a.caido():
				_reviveu[_eh_ini(atac)] = true
				a.buffs.clear()
				a.hp = maxi(1, roundi(a.hp_max * float(g.reviver_um)))
				ultimo_curado = a
				hp_mudou.emit(_eh_ini(a), a.hp, a.hp, a.hp_max)
				_emitir("%s voltou à batalha com %d HP!" % [a.nome, a.hp], "bom" if do_jogador else "ruim")
				break
	if g.get("desfazer_dano", false) and _foto_anterior.has(atac):
		var antes := int(_foto_anterior[atac].hp)
		if antes > atac.hp:
			_curar(atac, antes - atac.hp, "A areia do tempo devolve %s ao turno anterior" % atac.nome)
	if g.get("voltar_turno_time", false):
		for a in _aliados(atac):
			if not _foto_anterior.has(a):
				continue
			var f: Dictionary = _foto_anterior[a]
			if int(f.hp) > a.hp:
				_curar(a, int(f.hp) - a.hp, "O ciclo devolve %s ao turno anterior" % a.nome)
			for k in a.buffs.keys():
				if Dados.estado_ruim(k) and not k in f.estados and not a.buffs[k].get("incuravel", false):
					a.buffs.erase(k)
	if float(g.get("cura_aliados_floresta", 0.0)) > 0.0:
		for a in _aliados(atac):
			if a != atac and "floresta" in a.elementos:
				_curar(a, roundi(a.hp_max * float(g.cura_aliados_floresta)), "O fogo-fátuo protege %s" % a.nome)
	if g.get("mana_gratis", false):
		_mana_gratis[_eh_ini(atac)] = turno
		_emitir("As cartas giram: neste turno elas não gastam mana!", "info" if do_jogador else "ruim")
	if g.has("clima"):
		_golpe_clima(String(g.clima.id), int(g.clima.rodadas))
	if g.get("troca", false):
		_troca_rapida(atac)


## Embalo do lutador: (quanto soma por golpe, teto). A estratégica melhora com 2 lutadores (Combo de Arena).
func _passo_embalo(_atac: Mistico) -> Vector2:
	return Vector2(0.1, 0.5)


## Quem é do time de `m` (na batalha selvagem: o time inteiro do jogador, ou só o selvagem).
func _aliados(m: Mistico, com_caidos := false) -> Array[Mistico]:
	var r: Array[Mistico] = []
	for a in ([inimigo] if m == inimigo else time):
		if com_caidos or not a.caido():
			r.append(a)
	return r


## Quem o golpe atinge: o alvo, ou todos os oponentes em campo se for de área.
func _alvos_do_golpe(atac: Mistico, alvo: Mistico, g: Dictionary) -> Array[Mistico]:
	if not g.get("area", false):
		return [alvo]
	var r: Array[Mistico] = []
	for o in _oponentes_em_campo(atac):
		if not o.caido():
			r.append(o)
	return r if not r.is_empty() else [alvo]


func _oponentes_em_campo(m: Mistico) -> Array[Mistico]:
	return [mistico_ativo()] if m == inimigo else [inimigo]


## Tira os estados ruins (a queimadura do Fogo-Fátuo Guardião não sai).
func _limpar_estados(m: Mistico) -> void:
	for k in m.buffs.keys():
		if Dados.estado_ruim(k) and not m.buffs[k].get("incuravel", false):
			m.buffs.erase(k)
	_emitir("%s ficou livre dos estados ruins." % m.nome, "info")


## Começo do jogo (inimigo até o nível 10): um golpe só não derruba um Místico do jogador que estava
## com a vida cheia; ele fica com 1 HP. Pedido do dono (16/12), depois de perder de cara para um raro.
const NIVEL_AGUENTA_FIRME := 10


func _aguenta_firme(alvo: Mistico, dano: int) -> bool:
	return not _eh_ini(alvo) and inimigo.nivel <= NIVEL_AGUENTA_FIRME and alvo.hp == alvo.hp_max \
		and alvo.hp > 1 and dano >= alvo.hp


## Dano sem golpe (tiques, confusão, reflexo) que respeita a batalha guiada.
func _ferir(m: Mistico, d: int, el := "") -> void:
	if guiada and not _eh_ini(m):
		d = clampi(d, 0, m.hp - 1)
	m.hp = maxi(0, m.hp - d)
	ultimo_golpe = {"tique": true, "elemento": el}
	ultimo_alvo = m
	if el != "":
		golpe_elemento.emit(el, _eh_ini(m))
	golpe_acertou.emit(_eh_ini(m), d, 1.0, m.hp, m.hp_max)


## Golpe que muda o clima (só a batalha estratégica tem clima).
func _golpe_clima(_id: String, _rodadas: int) -> void:
	pass


## Troca Rápida: na batalha selvagem, o próximo Místico de pé entra no lugar.
func _troca_rapida(atac: Mistico) -> void:
	if _eh_ini(atac) or atac.caido():
		return
	for k in range(1, time.size()):
		var i := (ativo + k) % time.size()
		if not time[i].caido():
			ativo = i
			troca.emit(i)
			_emitir("%s volta e %s entra!" % [atac.nome, time[i].nome], "info")
			return


## Golpe utilizável agora? (recarga, medo impede golpes de carga, golpe final só com o alvo fraco)
func golpe_usavel(m: Mistico, gid: String, alvo: Mistico = null) -> bool:
	if not golpe_pronto(m, gid):
		return false
	var g: Dictionary = Dados.golpes.get(gid, {})
	if m.buffs.has("medo") and g.get("carga", false) and not m.buffs.has("carga"):
		return false
	if alvo != null and g.has("so_alvo_fraco") and float(alvo.hp) > float(alvo.hp_max) * float(g.so_alvo_fraco):
		return false
	return true


## Turnos que faltam para o golpe sair da recarga (0 = pronto).
func recarga_restante(m: Mistico, gid: String) -> int:
	return int(m.buffs.get("recarga_" + gid, {}).get("turnos", 0))


## Valor de um golpe para a IA: dano esperado, ou o quanto um golpe de apoio ajuda agora.
func valor_ia(atac: Mistico, alvo: Mistico, gid: String, dano: float) -> float:
	var g: Dictionary = Dados.golpes[gid]
	if not golpe_usavel(atac, gid, alvo):
		return -1.0
	if int(g.poder) > 0:
		return dano * (float(_alvos_do_golpe(atac, alvo, g).size()) if g.get("area", false) else 1.0)
	var base := float(_calcular(atac, alvo, {"poder": 55, "elemento": atac.elemento_principal()}, false).dano)
	var v := 0.0
	if g.has("cura") or g.has("cura_time") or g.has("cura_aliado"):
		var falta := 0.0
		for a in _aliados(atac):
			falta = maxf(falta, 1.0 - float(a.hp) / a.hp_max)
		if falta > 0.4:
			v = maxf(v, base * 1.1)
	if g.has("efeito_proprio") or g.has("buff_time") or g.has("barreira_time") or g.has("buffs") or g.has("buff"):
		var id := ""
		if g.has("efeito_proprio"):
			id = String(g.efeito_proprio[0].id)
		elif g.has("buffs"):
			id = String(g.buffs[0].stat)
		elif g.has("buff_time"):
			id = String(g.buff_time.stat)
		if id == "" or not atac.buffs.has(id):
			v = maxf(v, base * 0.5)
	for e in g.get("estados", []):
		if not alvo.buffs.has(e.id):
			v = maxf(v, base * 0.6 * float(e.chance))
	# no máximo 3 vezes: contra quem voa e mergulha, bater no ar e se proteger no mergulho não acabava nunca
	if g.get("proteger", false) and int(_protecoes.get(atac, 0)) < 3 and atac.hp < atac.hp_max * 0.35 and _ultimo_usado.get(atac, "") != gid:
		v = base * 0.6
	if g.get("limpa", false):
		for k in atac.buffs:
			if Dados.estado_ruim(k):
				v = maxf(v, base * 0.8)
	return v


func jogador_trocar(indice: int) -> void:
	if indice == ativo or time[indice].caido():
		return
	if estado == Estado.TROCA_OBRIGATORIA:
		ativo = indice
		troca.emit(indice)
		_emitir("Você chamou %s!" % mistico_ativo().nome, "info")
		_mudar_estado(Estado.AGUARDANDO_JOGADOR)
		if _novo_turno_pendente:
			_novo_turno_pendente = false
			novo_turno()
		return
	if not pode_agir():
		return
	if mistico_ativo().buffs.has("enraizado"):
		_emitir("%s está enraizado e não pode sair!" % mistico_ativo().nome, "ruim")
		return
	ativo = indice
	troca.emit(indice)
	_emitir("Você chamou %s!" % mistico_ativo().nome, "info")
	_fim_acao_jogador()


func _fim_acao_jogador() -> void:
	if _verificar():
		return
	if jogador_primeiro:
		_acao_inimigo()
		if estado == Estado.TROCA_OBRIGATORIA:
			_novo_turno_pendente = true
			return
		if estado != Estado.AGUARDANDO_JOGADOR:
			return
	novo_turno()


func _acao_inimigo() -> void:
	if _perde_acao(inimigo):
		if alfa_preparo != "":
			alfa_preparo = ""
			_alfa_desde = turno
			_emitir("%s perdeu a força que juntava!" % inimigo.nome_exibido(), "bom")
		return
	if alfa and _turno_do_alfa():
		return
	var alvo := mistico_ativo()
	if inimigo.buffs.has("carga"):
		_usar_golpe(inimigo, alvo, String(inimigo.buffs.carga.golpe), false)
		_verificar()
		return
	var prontos: Array = []
	for gid in inimigo.golpes:
		if golpe_usavel(inimigo, gid, alvo):
			prontos.append(gid)
	if prontos.is_empty():
		prontos = [GOLPE_IMPROVISO]
	var melhor: String = prontos[0]
	var melhor_dano := -1.0
	for gid in prontos:
		var g: Dictionary = Dados.golpes[gid]
		var d: float = _calcular(inimigo, alvo, g, false).dano * (float(g.acertos[0] + g.acertos[1]) / 2.0 if g.has("acertos") else 1.0)
		d *= float(g.get("precisao", 1.0)) * (0.6 if g.get("carga", false) else 1.0)
		d = valor_ia(inimigo, alvo, gid, d)
		if d > melhor_dano:
			melhor_dano = d
			melhor = gid
	if prontos.size() > 1 and rng.randf() < 0.25:  # às vezes varia o golpe
		melhor = prontos[rng.randi_range(0, prontos.size() - 1)]
	_usar_golpe(inimigo, alvo, melhor, false)
	_verificar()


## O que o Alfa faz de diferente neste turno. False: ataca como qualquer um.
func _turno_do_alfa() -> bool:
	if _alfa_cansado:
		_alfa_cansado = false
		_emitir("%s está sem fôlego e não ataca." % inimigo.nome_exibido(), "bom")
		return true
	if alfa_preparo != "":
		var alvo := mistico_ativo()
		var g := _golpe_do_alfa(alfa_preparo)
		alfa_preparo = ""
		_alfa_desde = turno
		_emitir("%s soltou %s com tudo!" % [inimigo.nome_exibido(), g.nome], "ruim")
		_alfa_soltando = true
		alfa_soltos += 1
		alfa_defendidos += int(em_guarda)
		_golpe_em(inimigo, alvo, g, false)
		_alfa_soltando = false
		if em_guarda and not alvo.caido():
			_alfa_cansado = true
			_emitir("%s segurou o golpe! %s ficou sem fôlego." % [alvo.nome_exibido(), inimigo.nome_exibido()], "bom")
		_verificar()
		return true
	if turno - _alfa_desde < int(Alfa.cfg().cada) or inimigo.buffs.has("carga"):
		return false
	var melhor := ""
	var maior := 0.0
	for gid in inimigo.golpes:
		if int(Dados.golpes[gid].poder) <= 0 or Dados.golpes[gid].has("so_alvo_fraco"):
			continue
		var d := float(_calcular(inimigo, mistico_ativo(), _golpe_do_alfa(gid), false).bruto)
		if d > maior:
			maior = d
			melhor = gid
	if melhor == "":
		return false
	alfa_preparo = melhor
	golpe_carregando.emit(false, String(Dados.golpes[melhor].elemento))
	_emitir("%s está juntando força para %s! Defenda no próximo turno." % [inimigo.nome_exibido(), Dados.golpes[melhor].nome], "ruim")
	return true


## O golpe preparado: um acerto só, forte e sem os efeitos especiais do original.
func _golpe_do_alfa(gid: String) -> Dictionary:
	var g: Dictionary = Dados.golpes[gid]
	return {"_id": gid, "nome": g.nome, "elemento": g.elemento, "tipo": String(g.get("tipo", "projetil")), "anim": String(g.get("anim", "varre")),
		"poder": maxf(60.0, float(g.poder)) * float(Alfa.cfg().forca), "assinatura": true}


## O golpe preparado tira quanto? (com e sem defesa; a tela avisa antes)
func dano_do_alfa(defendendo := false) -> int:
	if alfa_preparo == "":
		return 0
	var alvo := mistico_ativo()
	var d := minf(float(_calcular(inimigo, alvo, _golpe_do_alfa(alfa_preparo), false).bruto) / (1.0 + float(alvo.bonus_esp.get("hp", 0.0))), alvo.hp_max * float(Alfa.cfg().teto))
	return roundi(d * (float(Alfa.cfg().guarda) if defendendo else 1.0))


func pode_defender() -> bool:
	return pode_agir() and alfa_preparo != ""


## Defender: gasta a vez para segurar o golpe carregado do Alfa.
func defender() -> void:
	if not pode_defender():
		return
	var a := mistico_ativo()
	if not _perde_acao(a):
		em_guarda = true
		_emitir("%s se prepara para segurar o golpe." % a.nome_exibido(), "info")
	_fim_acao_jogador()


## Vencer já: contra selvagem fraco demais, um golpe resolve.
func vencer_ja() -> void:
	if not facil or not pode_agir():
		return
	vencida_ja = true
	var a := mistico_ativo()
	var tirou := inimigo.hp
	ultimo_atac = a
	ultimo_alvo = inimigo
	ultimo_golpe = Dados.golpes[String(a.golpes[0])].duplicate()
	ultimo_golpe["_id"] = String(a.golpes[0])
	inimigo.hp = 0
	golpe_elemento.emit(String(ultimo_golpe.elemento), true)
	golpe_acertou.emit(true, tirou, 1.0, 0, inimigo.hp_max)
	_emitir("%s nem precisou de esforço." % a.nome_exibido(), "bom")
	_verificar()


# ---------------------------------------------------------------- previsão e automático (só leitura das regras)

## O que o golpe deve causar em `alvo` agora, com a conta de verdade (sem sortear nada):
## {min, max, media, mult, chance, nocaute: "" | "pode" | "certo", apoio, concentra, motivo}.
## `extra` multiplica o dano (combo da batalha estratégica).
func previsao(atac: Mistico, alvo: Mistico, gid: String, extra := 1.0) -> Dictionary:
	var r := {"min": 0, "max": 0, "media": 0, "mult": 1.0, "chance": 1.0, "nocaute": "", "apoio": false, "concentra": false, "motivo": ""}
	var g: Dictionary = Dados.golpes[gid].duplicate()
	g["_id"] = gid
	if int(g.poder) <= 0:
		r.apoio = true
		return r
	r.concentra = bool(g.get("carga", false)) and not atac.buffs.has("carga")
	var pre := _calcular(atac, alvo, g, false)
	r.mult = float(pre.mult)
	if g.get("nao_acerta_voadores", false) and (voa(alvo) or no_ar(alvo)):
		r.motivo = "não alcança quem voa"
		return r
	if no_ar(alvo):
		r.motivo = "está no alto"
		return r
	if alvo.buffs.has("protegido"):
		r.motivo = "está protegido"
		return r
	if not g.get("rapido", false):
		var prec := float(g.get("precisao", 1.0))
		if sem_sorte:
			prec = 1.0
		if atac.buffs.has("cego"):
			prec -= float(atac.buffs.cego.valor)
		if atac.buffs.has("lama"):
			prec -= 0.25
		r.chance = clampf(prec, 0.0, 1.0)
	var n0 := 1
	var n1 := 1
	if g.has("acertos"):
		n0 = int(g.acertos[0])
		n1 = int(g.acertos[1])
	r.min = _soma_prevista(atac, alvo, g, n0, 0.9, extra)
	r.max = _soma_prevista(atac, alvo, g, n0, 1.1, extra)
	for n in range(n0 + 1, n1 + 1):  # golpe que divide o poder: mais acertos nem sempre é mais dano
		r.min = mini(r.min, _soma_prevista(atac, alvo, g, n, 0.9, extra))
		r.max = maxi(r.max, _soma_prevista(atac, alvo, g, n, 1.1, extra))
	r.media = roundi((r.min + r.max) / 2.0)
	if r.min >= alvo.hp:
		r.nocaute = "certo"
	elif r.max >= alvo.hp:
		r.nocaute = "pode"
	return r


func _soma_prevista(atac: Mistico, alvo: Mistico, g: Dictionary, n: int, variacao: float, extra: float) -> int:
	var total := 0
	var quebra: bool = g.get("quebra_escudo", false)
	var escudo := int(alvo.buffs.escudo.valor) if alvo.buffs.has("escudo") and not quebra and not g.get("ignora_escudo", false) else 0
	var barreira: bool = alvo.buffs.has("barreira") and not quebra and not g.get("ignora_barreira", false)
	for i in n:
		var gi := g
		if g.has("elementos_acertos") or g.get("divide_poder", false):
			gi = g.duplicate()
			if g.has("elementos_acertos"):
				gi.elemento = g.elementos_acertos[i % (g.elementos_acertos as Array).size()]
			if g.get("divide_poder", false):
				gi.poder = float(g.poder) / float(n)
		var c := _calcular(atac, alvo, gi, false)
		if barreira:
			var bels: Array = alvo.buffs.barreira.get("elementos", [])
			if bels.is_empty() or c.elemento in bels:
				barreira = false
				continue
		var d := maxi(1, roundi(maxf(1.0, round(float(c.bruto) * variacao)) * extra * _mod_posicao(atac, alvo, gi) / (1.0 + float(alvo.bonus_esp.get("hp", 0.0)))))
		if i == 0 and atac.buffs.has("foco"):
			d = roundi(d * 1.5)
		var tira := mini(d, escudo)
		escudo -= tira
		d -= tira
		if amigavel and not _eh_ini(alvo):
			d = mini(d, ceili(alvo.hp_max * TETO_DANO_AMIGAVEL))
		total += d
	return total


## O golpe mais perigoso do inimigo contra quem está em campo: {gid, previsao} ou vazio.
func ameaca() -> Dictionary:
	var alvo := mistico_ativo()
	var melhor := {}
	var gids: Array = [String(inimigo.buffs.carga.golpe)] if inimigo.buffs.has("carga") else inimigo.golpes
	for gid in gids:
		if not inimigo.buffs.has("carga") and not golpe_usavel(inimigo, gid, alvo):
			continue
		var p := previsao(inimigo, alvo, gid)
		if not p.apoio and (melhor.is_empty() or int(p.media) > int(melhor.previsao.media)):
			melhor = {"gid": gid, "previsao": p}
	return melhor


## Como `m` se sai contra `outro`: x = maior vantagem dos golpes dele; y = maior vantagem de quem ataca ele.
func vantagem(m: Mistico, outro: Mistico) -> Vector2:
	var r := Vector2(0.0, 0.0)
	for gid in m.golpes:
		if int(Dados.golpes[gid].poder) > 0:
			r.x = maxf(r.x, Dados.multiplicador(String(Dados.golpes[gid].elemento), outro.elementos))
	for gid in outro.golpes:
		if int(Dados.golpes[gid].poder) > 0:
			r.y = maxf(r.y, Dados.multiplicador(String(Dados.golpes[gid].elemento), m.elementos))
	return r


## Botão Auto: joga pelo jogador (carta útil + melhor golpe; se alguém caiu, chama o melhor substituto).
func acao_automatica() -> void:
	if estado == Estado.TROCA_OBRIGATORIA:
		var quem := -1
		var nota := -1.0
		for i in time.size():
			if time[i].caido():
				continue
			var v := vantagem(time[i], inimigo)
			var n := (0.5 + v.x) / (0.5 + v.y) * time[i].hp
			if n > nota:
				nota = n
				quem = i
		if quem >= 0:
			jogador_trocar(quem)
		return
	if not pode_agir():
		return
	var a := mistico_ativo()
	if pode_usar_carta() and _quer_usar(carta(), a):
		usar_carta()
		if not pode_agir():
			return
	var melhor := 0
	var valor := -2.0
	for i in a.golpes.size():
		var gid: String = a.golpes[i]
		var p := previsao(a, inimigo, gid)
		var v := valor_ia(a, inimigo, gid, float(p.media) * float(p.chance) * (0.6 if p.concentra else 1.0))
		if p.nocaute == "certo":
			v *= 1.5
		if v > valor:
			valor = v
			melhor = i
	jogador_golpe(melhor)

func _quer_usar(c: Dictionary, m: Mistico) -> bool:
	match String(c.get("efeito", "")):
		"cura", "oleo":
			return m.hp < m.hp_max * 0.6
		"mare":
			return m.hp < m.hp_max * 0.8
		"prisao", "":
			return false
	return true


# ---------------------------------------------------------------- dano

func _calcular(atac: Mistico, alvo: Mistico, g: Dictionary, variar := true) -> Dictionary:
	var el: String = g.elemento
	var m := Dados.multiplicador(el, alvo.elementos)
	if g.get("melhor_elemento", false):  # assume o elemento mais forte contra o alvo
		for e in Dados.ELEMENTOS_REINO:
			if e != "neutro" and Dados.multiplicador(e, alvo.elementos) > m:
				m = Dados.multiplicador(e, alvo.elementos)
				el = e
	if atac.buffs.has("fusao"):
		var fe: String = atac.buffs.fusao.elemento
		var mf := Dados.multiplicador(fe, alvo.elementos)
		if mf > m:
			m = mf
			el = fe
	var stab := 1.2 if g.elemento in atac.elementos else 1.0
	var variacao := rng.randf_range(0.9, 1.1) if variar and not sem_sorte else 1.0
	var poder := float(g.poder)
	if g.get("desespero", false):  # até o dobro com pouco HP
		poder *= 1.0 + (1.0 - float(atac.hp) / maxf(1.0, float(atac.hp_max)))
	if g.get("contra", false) and atac.buffs.has("apanhou"):
		poder *= 1.6
	poder *= _mod_expansao(atac, alvo, g, el)
	var defesa := float(alvo.def) if g.get("ignora_escudo", false) else alvo.def_efetiva()
	if g.get("ignora_escudo", false) and alvo.buffs.has("debuff_def"):
		defesa = alvo.def_efetiva()
	if not talentos_jog.is_empty():  # Árvore Arcana (só o lado do jogador)
		if not _eh_ini(atac):
			poder *= 1.0 + float(talentos_jog.get("dano_" + el, 0.0)) + (float(talentos_jog.get("afinidade", 0.0)) if m > 1.0 else 0.0) \
				+ (float(talentos_jog.get("mestre_elementos", 0.0)) if stab > 1.0 else 0.0)
		elif m > 1.0:
			poder *= 1.0 - float(talentos_jog.get("pele_elemental", 0.0))
	var bruto := poder * (atac.atk_efetivo() / maxf(1.0, defesa)) * m * stab * 0.55
	return {"dano": maxf(1.0, round(bruto * variacao)), "bruto": bruto, "mult": m, "elemento": el}


func _aplicar_golpe(atac: Mistico, alvo: Mistico, g: Dictionary, do_jogador: bool, escala := 1.0, acerto := 0, de := 1) -> int:
	var r := _calcular(atac, alvo, g)
	ultimo_atac = atac
	ultimo_alvo = alvo
	ultimo_golpe = g.duplicate()
	ultimo_golpe["_i"] = acerto
	ultimo_golpe["_n"] = de
	if g.get("lendario", false):  # golpe de lendária: animação de golpe supremo no 1º acerto
		ultimo_golpe["supremo"] = acerto == 0
	var lado_bom := "bom" if not _eh_ini(alvo) else "ruim"
	if alvo.buffs.has("protegido"):
		_emitir("%s usou %s, mas %s se protegeu!" % [atac.nome, g.nome, alvo.nome], lado_bom)
		return 0
	if no_ar(alvo):
		_emitir("%s está no alto: %s não o alcança." % [alvo.nome, g.nome], lado_bom)
		return 0
	if alvo.buffs.has("barreira") and not g.get("ignora_barreira", false):
		var bels: Array = alvo.buffs.barreira.get("elementos", [])
		if bels.is_empty() or r.elemento in bels:
			alvo.buffs.erase("barreira")
			_emitir("A barreira de %s anulou %s!" % [alvo.nome, g.nome], lado_bom)
			return 0
	var pode_esquivar: bool = not g.get("rapido", false) and not alvo.buffs.has("enraizado")
	if pode_esquivar and alvo.buffs.has("esquiva") and _chance(float(alvo.buffs.esquiva.valor)):
		_emitir("%s usou %s, mas %s se esquivou como o vento!" % [atac.nome, g.nome, alvo.nome], lado_bom)
		return 0
	if pode_esquivar and alvo.buffs.has("invisivel") and _chance(float(alvo.buffs.invisivel.valor)):
		_emitir("%s usou %s, mas %s sumiu na névoa!" % [atac.nome, g.nome, alvo.nome], lado_bom)
		return 0
	var dano := maxi(1, roundi(r.dano * escala * _mod_posicao(atac, alvo, g) / (1.0 + float(alvo.bonus_esp.get("hp", 0.0)))))
	if _alfa_soltando:
		dano = maxi(1, roundi(minf(dano, alvo.hp_max * float(Alfa.cfg().teto)) * (float(Alfa.cfg().guarda) if em_guarda else 1.0)))
	var chance_crit := float(g.get("critico", 0.0)) + (float(atac.buffs.critico.valor) if atac.buffs.has("critico") else 0.0) + _bonus_critico(atac)
	var critico := chance_crit > 0.0 and not sem_sorte and rng.randf() < chance_crit
	if atac.buffs.has("foco"):  # Foco: este golpe é crítico garantido
		critico = true
		atac.buffs.erase("foco")
	if critico:
		dano = roundi(dano * 1.5)
	ultimo_golpe["_critico"] = critico
	var absorvido := 0
	if alvo.buffs.has("escudo") and not g.get("ignora_escudo", false):
		absorvido = mini(dano, int(alvo.buffs.escudo.valor))
		dano -= absorvido
		alvo.buffs.escudo.valor = int(alvo.buffs.escudo.valor) - absorvido
		if int(alvo.buffs.escudo.valor) <= 0:
			alvo.buffs.erase("escudo")
	var extra := _absorver(alvo, dano)
	dano -= extra
	absorvido += extra
	if guiada and not _eh_ini(alvo):
		dano = clampi(dano, 0, alvo.hp - 1)
	elif _aguenta_firme(alvo, dano):
		dano = alvo.hp - 1
		_emitir("%s aguentou firme com 1 HP!" % alvo.nome, "info")
	elif not _eh_ini(alvo) and dano >= alvo.hp and alvo.hp > 1 and float(talentos_jog.get("ultimo_folego", 0.0)) > 0.0 and not _ultimo_folego_usado:
		_ultimo_folego_usado = true
		dano = alvo.hp - 1
		_emitir("Último Fôlego: %s ficou de pé com 1 HP!" % alvo.nome, "bom")
	if amigavel and not _eh_ini(alvo) and not _alfa_soltando:
		dano = mini(dano, ceili(alvo.hp_max * TETO_DANO_AMIGAVEL))
	alvo.hp = maxi(0, alvo.hp - dano)
	if not _eh_ini(atac) and not g.get("supremo", false):  # M7: diário do companheiro (golpe mais usado, maior dano)
		var gs: Dictionary = atac.estatisticas.get("golpes", {})
		gs[String(g.get("nome", ""))] = int(gs.get(String(g.get("nome", "")), 0)) + 1
		atac.estatisticas["golpes"] = gs
		atac.estatisticas["maior_dano"] = maxi(int(atac.estatisticas.get("maior_dano", 0)), dano)
	if dano > 0:
		alvo.buffs.apanhou = {"turnos": 1, "valor": 0}
		if alvo.buffs.has("sono"):
			alvo.buffs.erase("sono")
			_emitir("%s acordou com o golpe!" % alvo.nome, "info")
	_ultimo_el_recebido[alvo] = r.elemento
	golpe_elemento.emit(r.elemento, _eh_ini(alvo))
	golpe_acertou.emit(_eh_ini(alvo), dano, r.mult, alvo.hp, alvo.hp_max)
	var txt := "%s usou %s e causou %d de dano." % [atac.nome, g.nome, dano]
	if acerto > 0:
		txt = "  +%d de dano." % dano
	if critico:
		txt += " Crítico!"
	if absorvido > 0:
		txt += " (o escudo absorveu %d)" % absorvido
	if r.elemento != g.elemento:
		txt = "%s usou %s (fundido com %s) e causou %d de dano." % [atac.nome, g.nome, Dados.nome_elemento(r.elemento), dano]
	if r.mult > 1.0:
		txt += " É super eficaz!"
	elif r.mult < 1.0:
		txt += " Não é muito eficaz…"
	if acerto > 0 and r.mult != 1.0:
		txt = "  +%d de dano." % dano + (" Crítico!" if critico else "")
	_emitir(txt, "info" if do_jogador else "ruim")
	if atac.buffs.has("dreno") and dano > 0 and not atac.caido():
		_curar(atac, roundi(dano * float(atac.buffs.dreno.valor)), "%s drenou a vida do golpe" % atac.nome)
	if dano > 0 and atac != alvo and not atac.caido():
		var volta := 0
		if alvo.buffs.has("reflexo"):
			volta += roundi(dano * float(alvo.buffs.reflexo.valor))
		if alvo.buffs.has("revide") and String(g.get("tipo", "")) in ["corpo", "sequencia"]:
			volta += roundi(dano * float(alvo.buffs.revide.valor))
		if volta > 0:
			var ug := ultimo_golpe
			_ferir(atac, volta)
			ultimo_golpe = ug
			_emitir("%s devolveu %d de dano a %s!" % [alvo.nome, volta, atac.nome], "bom" if not _eh_ini(alvo) else "ruim")
	return dano


## Escudo extra que absorve dano antes da vida (o escudo do chefe da raid). Retorna quanto absorveu.
func _absorver(_alvo: Mistico, _dano: int) -> int:
	return 0


## Bônus de dano da expansão: estados do alvo (encharcado, marcado, bonus_se), carga elétrica,
## golpe final de execução, embalo do lutador e a Bola de Magma que cresce a cada uso.
func _mod_expansao(atac: Mistico, alvo: Mistico, g: Dictionary, el: String) -> float:
	var f := 1.0
	var bonus: Dictionary = g.get("bonus_se", {})
	for est in bonus:
		if alvo.buffs.has(est):
			f *= float(bonus[est])
	if alvo.buffs.has("encharcado") and not bonus.has("encharcado"):
		if g.get("choque", false):
			f *= 1.5
		elif el == "neve":
			f *= 1.25
	if alvo.buffs.has("marcado"):
		f *= 1.25
	if atac.buffs.has("carga_eletrica") and el in ["agua", "vento"]:
		f *= 1.5
	if float(g.get("executor", 0.0)) > 0.0:
		f *= 1.0 + float(g.executor) * (1.0 - float(alvo.hp) / maxf(1.0, float(alvo.hp_max)))
	if String(g.get("classe", "")) == "lutador" and atac.buffs.has("embalo"):
		f *= 1.0 + float(atac.buffs.embalo.valor)
	if g.get("dupla", false):
		f *= _mult_dupla
	if float(g.get("cresce_seguido", 0.0)) > 0.0:
		f *= 1.0 + float(g.cresce_seguido) * int(_usos.get(atac, {}).get(String(g.get("_id", "")), 0))
	return f


## Este Místico é do lado inimigo? (a batalha estratégica tem vários inimigos)
func _eh_ini(m: Mistico) -> bool:
	return m == inimigo


## Chance extra de crítico (sinergias da batalha estratégica).
func _bonus_critico(_atac: Mistico) -> float:
	return 0.0


## Modificador de dano pela posição no campo (só a batalha estratégica usa).
func _mod_posicao(_atac: Mistico, _alvo: Mistico, _g: Dictionary) -> float:
	return 1.0


## Cura um Místico e avisa a tela (número verde e barra subindo).
func _curar(m: Mistico, v: int, motivo: String) -> void:
	if m.buffs.has("maldicao") and v > 0:  # Maldição: a cura vira dano pela metade
		var d := mini(maxi(1, v / 2), m.hp - 1) if m.hp > 1 else 0
		if d > 0:
			_ferir(m, d)
			_emitir("A maldição transforma a cura de %s em dano (−%d)." % [m.nome, d], "bom" if _eh_ini(m) else "ruim")
		return
	v = mini(v, m.hp_max - m.hp)
	if v <= 0:
		return
	m.hp += v
	ultimo_curado = m
	hp_mudou.emit(_eh_ini(m), v, m.hp, m.hp_max)
	_emitir("%s: +%d HP." % [motivo, v], "bom")


## Queimadura, veneno e maré agem no começo de cada turno. True se a batalha saiu do fluxo.
func _efeitos_de_turno() -> bool:
	for m: Mistico in [inimigo, mistico_ativo()]:
		if m.caido():
			continue
		_tique_estados(m)
		if m.buffs.has("regen") and not m.caido():
			_curar(m, roundi(m.hp_max * float(m.buffs.regen.valor)), "A maré envolve %s" % m.nome)
	return _verificar()


## Estados que tiram HP no começo do turno: queimadura (a Chama Violeta dobra no 3º tique),
## veneno, sangramento (dobra se usou golpe corpo a corpo) e o aperto do Abraço Constritor.
func _tique_estados(m: Mistico) -> void:
	var textos := {"queimadura": "queima", "veneno": "sofre com o veneno", "sangramento": "sangra", "enraizado": "é apertado pelas raízes"}
	var cor_el := {"queimadura": "fogo", "veneno": "pantano", "sangramento": "", "enraizado": "floresta"}
	for k in ["queimadura", "veneno", "sangramento", "enraizado"]:
		if m.caido() or not m.buffs.has(k) or float(m.buffs[k].get("valor", 0.0)) <= 0.0:
			continue
		var b: Dictionary = m.buffs[k]
		var f := float(b.valor)
		b["n"] = int(b.get("n", 0)) + 1
		if b.get("crescente", false) and int(b.n) == 3:
			f *= 2.0
		if k == "sangramento" and b.get("corpo", false):
			f *= 2.0
			b.erase("corpo")
		var d := maxi(1, roundi(m.hp_max * f))
		_ferir(m, d, String(cor_el[k]))
		_emitir("%s %s e perdeu %d HP." % [m.nome, textos[k], d], "bom" if _eh_ini(m) else "ruim")


## Retorna true se a batalha saiu do fluxo normal (vitória, derrota ou troca obrigatória).
func _mudar_fase() -> void:
	while not fases.is_empty() and not inimigo.caido() and inimigo.hp <= inimigo.hp_max * float(fases[0].vida):
		var f: Dictionary = fases.pop_front()
		_emitir(String(f.texto), "sistema")
		if f.has("elementos"):
			inimigo.elementos = f.elementos.duplicate()
		if f.has("cura"):
			_curar(inimigo, roundi(inimigo.hp_max * float(f.cura)), inimigo.nome_exibido())
		for k in f.get("buffs", {}):
			var v: Array = f.buffs[k]
			inimigo.buffs[k] = {"turnos": int(v[0]) + 1, "valor": roundi(inimigo.hp_max * float(v[1])) if k == "escudo" else float(v[1])}


func _verificar() -> bool:
	_mudar_fase()
	if inimigo.caido() and sem_captura:
		_emitir("Você venceu %s!" % inimigo.nome_exibido(), "bom")
		_mudar_estado(Estado.FUGIU)
		return true
	if inimigo.caido():
		_emitir("%s foi derrotado e está enfraquecido!" % inimigo.nome_exibido(), "bom")
		if aprisionado:
			_emitir("O Selo de Aprisionamento se fecha… %s foi capturado!" % inimigo.nome_exibido(), "sistema")
			_mudar_estado(Estado.CAPTURADO)
		else:
			_mudar_estado(Estado.CAPTURA)
		return true
	if mistico_ativo().caido():
		_emitir("%s caiu!" % mistico_ativo().nome, "ruim")
		for m in time:
			if not m.caido():
				_emitir("Escolha outro Místico para entrar.", "sistema")
				_mudar_estado(Estado.TROCA_OBRIGATORIA)
				return true
		_emitir("Todos os seus Místicos caíram. Você voltou para casa.", "ruim")
		_mudar_estado(Estado.DERROTA)
		return true
	return false


# ---------------------------------------------------------------- cartas

func pode_usar_carta() -> bool:
	if carta_atual != "" and carta().get("efeito", "") == "supremo" and supremo_usado:
		return false
	return estado == Estado.AGUARDANDO_JOGADOR and carta_atual != "" and not carta_usada_no_turno and mana >= custo_carta(carta())


## Custo da carta agora (a Página Final deixa as cartas do time grátis no turno).
func custo_carta(c: Dictionary, do_inimigo := false) -> int:
	return 0 if int(_mana_gratis[do_inimigo]) == turno else int(c.get("custo", 0))


## Efeitos elementais (cartas de elemento e o extra dos golpes supremos). `f` multiplica a força.
func _efeito_elemental(efeito: String, c: Dictionary, f: float, quem: Mistico = null, alvo: Mistico = null) -> void:
	var a := quem if quem else mistico_ativo()
	var ini := alvo if alvo else inimigo
	var t := int(c.get("turnos", 3))
	var v := float(c.get("valor", 0.0)) * f
	match efeito:
		"chama":
			a.buffs.buff_atk = {"turnos": t, "valor": maxf(v, float(a.buffs.get("buff_atk", {}).get("valor", 0.0)))}
			a.buffs.critico = {"turnos": t, "valor": minf(0.6, float(c.get("critico", 0.25)) * f)}
			ini.buffs.queimadura = {"turnos": t, "valor": float(c.get("queima", 0.08)) * f}
			_emitir("Carta %s: %s arde em chamas (ATK e crítico sobem) e %s começa a queimar!" % [c.nome, a.nome, ini.nome], "bom")
		"mare":
			a.buffs.regen = {"turnos": t, "valor": v}
			_emitir("Carta %s: uma maré serena envolve %s." % [c.nome, a.nome], "bom")
			_curar(a, roundi(a.hp_max * v), "A maré envolve %s" % a.nome)
		"escudo":
			a.buffs.escudo = {"turnos": t, "valor": roundi(a.hp_max * v)}
			_emitir("Carta %s: %s ergue um escudo que absorve %d de dano." % [c.nome, a.nome, roundi(a.hp_max * v)], "bom")
		"vento":
			a.buffs.primeiro = {"turnos": t, "valor": 1}
			a.buffs.esquiva = {"turnos": t, "valor": minf(0.6, v)}
			_emitir("Carta %s: %s fica leve como o vento (age primeiro e pode esquivar)." % [c.nome, a.nome], "bom")
		"congelar":
			ini.buffs.congelado = {"turnos": 9, "valor": 1}
			_emitir("Carta %s: %s congelou e vai perder a próxima ação!" % [c.nome, ini.nome], "bom")
			if f > 1.0:
				ini.buffs.debuff_atk = {"turnos": 2, "valor": 0.2}
				_emitir("O frio também enfraquece %s." % ini.nome, "bom")
		"dreno":
			a.buffs.dreno = {"turnos": t, "valor": minf(0.8, v)}
			_emitir("Carta %s: raízes ligam %s à vida do ini." % [c.nome, a.nome], "bom")
		"veneno":
			ini.buffs.veneno = {"turnos": t, "valor": v}
			ini.buffs.debuff_def = {"turnos": t, "valor": minf(0.5, float(c.get("defesa", 0.3)) * f)}
			_emitir("Carta %s: %s foi envenenado e perdeu defesa!" % [c.nome, ini.nome], "bom")


func usar_carta() -> void:
	if not pode_usar_carta():
		return
	var c := carta()
	mana -= custo_carta(c)
	carta_usada_no_turno = true
	var a := mistico_ativo()
	# combos: corrente arcana (cartas em turnos seguidos) e carta do mesmo elemento da criatura
	corrente = mini(corrente + 1, 3) if _turno_ultima_carta == turno - 1 else 0
	_turno_ultima_carta = turno
	var forca := 1.0 + 0.1 * corrente
	if corrente > 0:
		_emitir("Corrente arcana ×%d: a carta fica %d%% mais forte." % [corrente + 1, corrente * 10], "sistema")
	var el_carta := String(c.get("elemento", ""))
	if el_carta != "" and el_carta in a.elementos and c.efeito != "supremo":
		forca *= 1.5
		_emitir("Combo de elemento! %s e a carta vibram juntos." % a.nome, "sistema")
	match c.efeito:
		"chama", "mare", "escudo", "vento", "congelar", "dreno", "veneno":
			_efeito_elemental(c.efeito, c, forca)
		"supremo":
			supremo_usado = true
			_emitir("GOLPE SUPREMO: %s!" % c.nome, "sistema")
			_aplicar_golpe(a, inimigo, {"nome": c.nome, "elemento": el_carta, "poder": int(c.poder), "supremo": true, "anim": String(c.get("anim", "varre")), "ignora_escudo": c.get("ignora_escudo", false)}, true)
			if not inimigo.caido() and String(c.get("extra", "")) != "":
				_efeito_elemental(String(c.extra), c, 1.0)
		"buff_atk", "buff_def":
			a.buffs[c.efeito] = {"turnos": c.turnos, "valor": c.valor}
			_emitir("Carta %s: %s ficou mais %s!" % [c.nome, a.nome, "forte" if c.efeito == "buff_atk" else "resistente"], "bom")
		"debuff_atk":
			inimigo.buffs.debuff_atk = {"turnos": c.turnos, "valor": c.valor}
			_emitir("Carta %s: %s enfraqueceu!" % [c.nome, inimigo.nome_exibido()], "bom")
		"cura", "oleo":
			var v := roundi(a.hp_max * c.valor)
			a.hp = mini(a.hp_max, a.hp + v)
			_emitir("Carta %s: %s recuperou %d HP." % [c.nome, a.nome, v], "bom")
			if c.efeito == "oleo" and "metal" in a.elementos:  # Fase L3: Óleo Arcano também blinda o Metal
				a.buffs.buff_def = {"turnos": int(c.turnos), "valor": float(c.valor_def)}
				_emitir("%s ficou mais resistente!" % a.nome, "bom")
		"reforco":
			var reserva: Array = []
			for i in time.size():
				if i != ativo and not time[i].caido():
					reserva.append(time[i])
			if reserva.is_empty():
				_emitir("Não há Místicos na reserva para ajudar.", "ruim")
			else:
				var r: Mistico = reserva[rng.randi_range(0, reserva.size() - 1)]
				_emitir("%s veio de reforço!" % r.nome, "bom")
				_aplicar_golpe(r, inimigo, Dados.golpes[r.golpes[0]], true, c.valor)
		"fusao":
			var melhor := "fogo"
			for e in Dados.ELEMENTOS_REINO:
				if e != "neutro" and Dados.multiplicador(e, inimigo.elementos) > Dados.multiplicador(melhor, inimigo.elementos):
					melhor = e
			a.buffs.fusao = {"turnos": c.turnos, "valor": 0, "elemento": melhor}
			_emitir("Carta %s: %s fundiu seu poder com %s!" % [c.nome, a.nome, Dados.nome_elemento(melhor)], "bom")
		"prisao":
			aprisionado = true
			_emitir("Carta %s: um selo envolve %s…" % [c.nome, inimigo.nome_exibido()], "bom")
	# Carta usada só volta ao deck depois da batalha (GDD 5.1).
	carta_atual = ""
	_comprar()
	_verificar()


func descartar_carta() -> void:
	if estado != Estado.AGUARDANDO_JOGADOR or carta_atual == "" or descartes <= 0 or carta_usada_no_turno:
		return
	_emitir("Você descartou %s. Ela não volta nesta batalha." % carta().nome, "info")
	descartes -= 1
	carta_atual = ""
	_comprar()


func _comprar() -> void:
	carta_atual = deck.pop_front() if not deck.is_empty() else ""


# ---------------------------------------------------------------- captura

var fruta_captura := ""  # fruta escolhida para o próximo selo (Jabuticaba/Pitanga: mais chance; Cajá: fragmentos em dobro)


func chance_captura(selo_id: String) -> float:
	if guiada:
		return 1.0
	var base: float = Dados.config_cartas.captura_base[inimigo.raridade] * Captura.mult_estagio(inimigo.especie_id)
	return minf(0.95, base * Dados.config_cartas.selos[selo_id].multiplicador * Captura.mult_fruta(fruta_captura) * (1.0 + bonus_captura))


## Retorna "capturado", "escapou" ou "fugiu".
func tentar_captura(selo_id: String) -> String:
	if estado != Estado.CAPTURA:
		return ""
	selo_captura = selo_id
	var selo: Dictionary = Dados.config_cartas.selos[selo_id]
	if rng.randf() < chance_captura(selo_id):
		_emitir("O %s brilhou… %s foi capturado!" % [selo.nome, inimigo.nome_exibido()], "sistema")
		_mudar_estado(Estado.CAPTURADO)
		return "capturado"
	falhas_captura += 1
	if falhas_captura >= int(Dados.config_cartas.captura_max_tentativas):
		_emitir("%s se libertou e fugiu!" % inimigo.nome_exibido(), "ruim")
		_mudar_estado(Estado.FUGIU)
		return "fugiu"
	_emitir("%s escapou do selo! (%d/%d)" % [inimigo.nome_exibido(), falhas_captura, Dados.config_cartas.captura_max_tentativas], "ruim")
	return "escapou"


## Fim da captura com arremesso (H7) na batalha clássica: capturou ou o Místico foi embora.
func concluir_captura(capturou: bool) -> void:
	if estado != Estado.CAPTURA:
		return
	if capturou:
		_emitir("%s foi capturado!" % inimigo.nome_exibido(), "sistema")
		_mudar_estado(Estado.CAPTURADO)
	else:
		_mudar_estado(Estado.FUGIU)


## Botão Fugir (pedido do dono): sai da batalha selvagem na vez do jogador. Não vale na batalha guiada.
func fugir() -> bool:
	if guiada or not pode_agir():
		return false
	jogador_fugiu = true
	_emitir("Você recolheu seus Místicos e saiu da batalha.", "sistema")
	_mudar_estado(Estado.FUGIU)
	return true


func desistir_captura() -> void:
	if estado == Estado.CAPTURA:
		_mudar_estado(Estado.FUGIU)


# ---------------------------------------------------------------- util

func _mudar_estado(e: Estado) -> void:
	estado = e
	estado_mudou.emit(Estado.keys()[e])


func _emitir(t: String, tipo: String) -> void:
	evento.emit(t, tipo)


func _embaralhar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
