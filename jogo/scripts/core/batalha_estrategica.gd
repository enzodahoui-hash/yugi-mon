class_name BatalhaEstrategica
extends Batalha
## Batalha estratégica (magos, rivais, provas, chefes e modos de jogo). O encontro selvagem
## com captura continua sendo a Batalha clássica.
##
## Cada lado tem uma grade 3x3: coluna 0 = frente, 1 = meio, 2 = trás; linha 0 a 2.
## Todos agem uma vez por rodada, na ordem da velocidade. Golpes corpo a corpo só alcançam a
## coluna ocupada mais à frente do outro lado; golpes à distância alcançam qualquer um.
## Frente: +20% no dano corpo a corpo. Trás: −25% de dano recebido (raids e Ozne: 10% e 10%). Mover gasta a ação.
## Todas as mecânicas de golpe (estados, carga, recuo, dreno…) vêm da Batalha clássica.

const FRENTE := 0
const MEIO := 1
const TRAS := 2
const TIPOS_CORPO := ["corpo", "sequencia"]

signal vez_mudou(m: Mistico)
signal rodada_mudou(n: int)
signal moveu(m: Mistico, de: Vector2i, para: Vector2i)
signal combo(nome: String, el1: String, el2: String)
signal convergencia(do_inimigo: bool, conv: Dictionary, quem: Array)
signal clima_mudou(id: String)
signal carta_usada(do_inimigo: bool, carta_id: String)
## Golpe em dupla (H4): nome, os dois Místicos e o lado.
signal dupla(nome: String, quem: Array, do_inimigo: bool)

var modo: Dictionary = {}
var inimigos: Array[Mistico] = []
## Mistico -> Vector2i(coluna, linha) no próprio lado
var casa: Dictionary = {}
var rodada := 0
var max_rodadas := 15
## Quem ainda age nesta rodada, na ordem
var ordem: Array[Mistico] = []
## Ordem completa da rodada (barra do topo)
var ordem_rodada: Array[Mistico] = []
## Quem está agindo agora
var atual: Mistico
var nome_adversario := "Adversário"
var nome_jogador := "Você"
## Sinergias ativas de cada lado (entradas de data/sinergias.json) e o bônus somado
var sinergias_jogador: Array = []
var sinergias_inimigo: Array = []
var _bonus := {true: {}, false: {}}  # do_inimigo -> {efeito: valor, "dano_el": {el: valor}}
## Quem foi atingido nesta rodada: alvo -> [{"m": atacante, "el": elemento do golpe}]
var _atingidos := {}
var _combo_ativo: Dictionary = {}
var combos_feitos := 0
## Medidor de Sinergia de cada lado (0 a 100): chave = é o lado inimigo?
var medidor := {false: 0, true: 0}
var convergencias_feitas := 0
## Clima da arena ("" = nenhum) e quantas rodadas ainda dura
var clima := ""
var clima_rodadas := 0
## Baralho do mago adversário (a mesma regra do jogador: mana por rodada, 1 carta por rodada)
var deck_ini: Array = []
var carta_ini := ""
var mana_ini := 0
var carta_ini_usada := false
var supremo_ini_usado := false
var cartas_usadas := {false: 0, true: 0}
## Escala do dano no modo (deixa a luta mais longa e estratégica)
var escala_dano := 1.0
## Golpes em dupla: custo no medidor, quem já gastou a ação numa dupla e quantas saíram.
const CUSTO_DUPLA := 50
var _cansado := {}
var duplas_feitas := 0
## Combinações de classe passivas ativas no começo (textos para a tela e o registro).
var passivas: Array = []
## Aprendiz de reforço (H5): o Místico dele fica do lado do jogador, mas a IA joga por ele,
## com as cartas do aprendiz e sem gastar a mana, o medidor nem as cartas do jogador.
var reforcos: Array[Mistico] = []
var reforco_info: Dictionary = {}  # o último aprendiz posto (a Arena só leva um)
var cartas_reforco := 0
var _info_reforco := {}  # Mistico -> info do aprendiz dele
var _ultima_carta := {}  # id do aprendiz -> rodada da última carta (a 1ª sai já na 1ª vez dele)
## Reservas dos aprendizes (raids): Místico em campo -> os próximos que entram quando ele cair.
var _reservas := {}
var _supremo_aprendiz := {}  # id do aprendiz -> já usou o Supremo nesta raid
## id do aprendiz -> uid do Místico que ele mais usou nesta batalha (para o favorito).
var usado_por := {}
## Nos ataques automáticos o mago rival joga pela mesma regra (cada um em quem está de frente). Nas raids, não.
var rival_pelo_plano := false
## Nível do mago rival nos duelos: chance de cada jogada dele ser pensada; no resto ele segue o plano.
## É fixo por rival e não muda com o seu Auto. −1 = pensa sempre (chefes e Ozne).
const NIVEIS_RIVAL := {"aluno": 0.0, "mago": 0.15, "mestre": 0.4}
## O time do rival é escolhido a dedo e o seu é o que você capturou: este ajuste de dano deixa cada nível na taxa de
## vitória combinada (no Auto, com deck de 12: aluno 50 a 55%, mago 48%, mestre 42%). Medido em teste_duelos.
const FORCA_RIVAL := {"aluno": 0.8, "mago": 0.7, "mestre": 0.87}
var forca_rival := 1.0
var esperteza := -1.0
## Regras dos duelos contra magos (aprovadas pelo dono em 24/12). Raids e Ozne ficam com as antigas.
var bonus_frente := 0.2
var defesa_tras := 0.25
var tam_mao := 3
## Cartas na mão de cada lado. No jogador, carta_atual é a escolhida e está dentro de `mao`.
var mao: Array = []
var _i_mao := 0
var mao_ini: Array = []
var dano_total := {false: 0, true: 0}  # dano causado por cada lado (desempate)
var _vez_do_plano := {}  # Mistico -> posição do próximo golpe de quem alterna
signal reforco_entrou(novo: Mistico, antigo: Mistico)


func _init(p_time: Array[Mistico], p_inimigos: Array[Mistico], p_modo: Dictionary = {}, semente := -1, p_deck: Array = [], p_deck_ini: Array = []) -> void:
	super(p_time, p_inimigos[0], p_deck if p_modo.get("cartas", true) else [], semente)
	inimigos = p_inimigos
	modo = p_modo
	max_rodadas = int(modo.get("max_rodadas", 15))
	escala_dano = float(modo.get("escala_dano", 1.0))
	if modo.get("cartas", true):
		deck_ini = p_deck_ini.duplicate()
		_embaralhar(deck_ini)
	if modo.get("mana_cheia", false):  # Desafio do Mês
		mana = mana_max
	mana_ini = mana
	if modo.get("raid", false) or modo.get("final", false):
		bonus_frente = 0.1
		defesa_tras = 0.1
		tam_mao = 1
	bonus_frente = float(modo.get("bonus_frente", bonus_frente))
	formacao_padrao(time)
	formacao_padrao(inimigos)
	_preparar_objetivo()
	sinergias_jogador = sinergias_de(time)
	sinergias_inimigo = sinergias_de(inimigos)
	_bonus[false] = _somar(sinergias_jogador)
	_bonus[true] = _somar(sinergias_inimigo)
	golpe_acertou.connect(_ao_acertar)
	var cl := String(modo.get("clima", modo.get("clima_inicial", "")))
	if cl != "":
		mudar_clima(cl, 99)


## Põe o Místico do aprendiz no time (antes da formação). info: Aprendizes.info_batalha().
## `reserva`: os outros Místicos do mesmo aprendiz, que entram (na mesma casa) quando este cair.
func adicionar_reforco(m: Mistico, info: Dictionary, reserva: Array = []) -> void:
	reforcos.append(m)
	reforco_info = info
	_info_reforco[m] = info
	_reservas[m] = reserva.duplicate()
	usado_por[String(info.get("id", ""))] = m.uid
	time.append(m)
	formacao_padrao(time)
	sinergias_jogador = sinergias_de(time)
	_bonus[false] = _somar(sinergias_jogador)


func eh_reforco(m: Mistico) -> bool:
	return m in reforcos


func info_de(m: Mistico) -> Dictionary:
	return _info_reforco.get(m, {})


## Aprendiz com o Místico caído e reserva: o próximo entra na mesma casa.
func _trocar_reforcos_caidos() -> void:
	for m in reforcos.duplicate():
		if not m.caido() or (_reservas.get(m, []) as Array).is_empty():
			continue
		var novo: Mistico = _reservas[m].pop_front()
		var info: Dictionary = _info_reforco[m]
		reforcos.append(novo)
		_info_reforco[novo] = info
		_reservas[novo] = _reservas[m]
		_reservas.erase(m)
		time.append(novo)
		casa[novo] = casa[m]
		usado_por[String(info.get("id", ""))] = novo.uid
		_emitir("%s chama %s para a luta!" % [String(info.get("nome", "Aprendiz")), novo.nome], "bom")
		reforco_entrou.emit(novo, m)


## Os Místicos do próprio jogador (sem o reforço).
func proprios() -> Array[Mistico]:
	var r: Array[Mistico] = []
	for m in time:
		if not m in reforcos:
			r.append(m)
	return r


# ---------------------------------------------------------------- medidor, Convergência e clima

static var _conv: Dictionary = {}


static func dados_conv() -> Dictionary:
	if _conv.is_empty():
		_conv = JSON.parse_string(FileAccess.get_file_as_string("res://data/convergencias.json"))
	return _conv


static func clima_info(id: String) -> Dictionary:
	return dados_conv().climas.get(id, {})


func _ganhar_medidor(do_inimigo: bool, v: int) -> void:
	medidor[do_inimigo] = clampi(int(medidor[do_inimigo]) + v, 0, 100)


## Cada acerto enche o medidor de quem bateu; super efetivo e combo enchem mais; perder um
## aliado dá um pouco ao lado que perdeu (chance de virar o jogo).
func _ao_acertar(alvo_inimigo: bool, dano: int, mult: float, hp: int, _hpm: int) -> void:
	dano_total[not alvo_inimigo] += dano
	if alvo_inimigo and objetivo.get("tipo", "") == "portao":
		objetivo.vida = maxi(0, int(objetivo.vida) - dano)
	if ultimo_golpe.get("tique", false) or ultimo_golpe.get("convergencia", false) or ultimo_golpe.get("dupla", false):
		return  # a dupla gasta o medidor: os acertos dela não o enchem de volta
	var regras: Dictionary = dados_conv().medidor
	var v := int(regras.por_acerto)
	if mult > 1.0:
		v += int(regras.super_efetivo)
	if ultimo_golpe.has("_combo") and int(ultimo_golpe.get("_i", 0)) == 0:
		v += int(regras.combo)
	_ganhar_medidor(not alvo_inimigo, v)
	if hp <= 0:
		_ganhar_medidor(alvo_inimigo, int(regras.por_queda_aliada))


## O lado pode usar a Convergência? Medidor cheio e os 3 Místicos de pé.
func pode_convergir(do_inimigo: bool) -> bool:
	var lado: Array[Mistico] = inimigos if do_inimigo else time
	return int(medidor[do_inimigo]) >= 100 and lado.size() >= 3 and vivos(lado).size() >= 3 \
		and not convergencia_de(do_inimigo).is_empty()


## Qual Convergência o time faz (pelos elementos principais dos 3 primeiros de pé).
func convergencia_de(do_inimigo: bool) -> Dictionary:
	var els: Array = []
	for m in vivos(inimigos if do_inimigo else time).slice(0, 3):
		els.append(m.elemento_principal())
	els.sort()
	for c in dados_conv().convergencias:
		if c.elementos == els:
			return c
	return {}


func jogador_convergencia() -> bool:
	if not pode_agir() or not pode_convergir(false):
		return false
	_convergir(false)
	_proxima_vez()
	return true


func _convergir(do_inimigo: bool) -> void:
	var conv := convergencia_de(do_inimigo)
	var meus := vivos(inimigos if do_inimigo else time).slice(0, 3)
	var deles := vivos(time if do_inimigo else inimigos)
	medidor[do_inimigo] = 0
	convergencias_feitas += 1
	convergencia.emit(do_inimigo, conv, meus)
	_emitir("CONVERGÊNCIA! %s: %s" % [nome_adversario if do_inimigo else nome_jogador, conv.nome], "ruim" if do_inimigo else "bom")
	for alvo in deles:
		var total := 0.0
		for m in meus:
			var g := {"nome": conv.nome, "poder": float(conv.poder) / 3.0, "elemento": m.elemento_principal(), "tipo": "area"}
			total += _calcular(m, alvo, g, false).dano * _mod_posicao(m, alvo, g)
		var dano := maxi(1, roundi(total))
		if guiada and not _eh_ini(alvo):
			dano = clampi(dano, 0, alvo.hp - 1)
		alvo.hp = maxi(0, alvo.hp - dano)
		ultimo_atac = meus[0]
		ultimo_alvo = alvo
		ultimo_golpe = {"convergencia": true, "elemento": conv.dominante, "nome": conv.nome, "_i": 0, "_n": 1}
		golpe_acertou.emit(_eh_ini(alvo), dano, 1.0, alvo.hp, alvo.hp_max)
		_emitir("%s sofreu %d de dano." % [alvo.nome, dano], "ruim" if do_inimigo else "bom")
	for ef in conv.efeitos:
		var v := float(ef.valor)
		match String(ef.tipo):
			"queimadura", "veneno":
				for a in vivos(time if do_inimigo else inimigos):
					a.buffs[ef.tipo] = {"turnos": 3, "valor": v}
			"congelar":
				for a in vivos(time if do_inimigo else inimigos):
					if _chance(v):
						a.buffs.congelado = {"turnos": 9, "valor": 1}
						_emitir("%s congelou!" % a.nome, "ruim" if do_inimigo else "bom")
			"cura_time":
				for a in meus:
					_curar(a, roundi(a.hp_max * v), "A Convergência cura %s" % a.nome)
			"regen_time":
				for a in meus:
					a.buffs.regen = {"turnos": 3, "valor": v}
			"escudo_time":
				for a in meus:
					a.buffs.escudo = {"turnos": 3, "valor": roundi(a.hp_max * v)}
			"primeiro_time":
				for a in meus:
					a.buffs.primeiro = {"turnos": 2, "valor": 1}
	mudar_clima(String(conv.clima), int(dados_conv().rodadas_clima))


func mudar_clima(id: String, rodadas: int) -> void:
	clima = id
	clima_rodadas = rodadas + 1  # a rodada atual não conta
	clima_mudou.emit(id)
	if id != "":
		var c := clima_info(id)
		_emitir("O clima mudou: %s! %s" % [c.nome, c.texto], "sistema")


## Multiplicador do clima sobre o dano de um golpe.
func _mod_clima(atac: Mistico, g: Dictionary) -> float:
	if clima == "":
		return 1.0
	var c := clima_info(clima)
	var el := String(g.get("elemento", ""))
	var f := 1.0
	if c.has("mais") and el == c.mais:
		f += float(c.valor)
	if c.has("menos") and el == c.menos:
		f -= float(c.valor)
	if c.has("distancia") and not String(g.get("tipo", "")) in TIPOS_CORPO:
		f += float(c.distancia)
	return f


func _efeitos_do_clima() -> void:
	if clima == "":
		return
	var c := clima_info(clima)
	for m in vivos(time + inimigos):
		var imune := String(c.get("imune", "-")) in m.elementos
		if c.has("dano_rodada") and not imune:
			var d := maxi(1, roundi(m.hp_max * float(c.dano_rodada)))
			m.hp = maxi(0, m.hp - d)
			ultimo_golpe = {"tique": true, "elemento": "pantano"}
			ultimo_alvo = m
			golpe_acertou.emit(_eh_ini(m), d, 1.0, m.hp, m.hp_max)
			_emitir("A névoa tóxica fere %s (%d)." % [m.nome, d], "bom" if _eh_ini(m) else "ruim")
		if c.has("cura_elemento") and String(c.cura_elemento) in m.elementos and m.hp < m.hp_max:
			_curar(m, maxi(1, roundi(m.hp_max * float(c.valor))), "A floresta viva cura %s" % m.nome)
		if c.has("congela") and not "neve" in m.elementos and _chance(float(c.congela)):
			m.buffs.congelado = {"turnos": 9, "valor": 1}
			_emitir("A nevasca congelou %s!" % m.nome, "bom" if _eh_ini(m) else "ruim")


# ---------------------------------------------------------------- sinergias

static var _tabela: Dictionary = {}


static func tabela() -> Dictionary:
	if _tabela.is_empty():
		_tabela = JSON.parse_string(FileAccess.get_file_as_string("res://data/sinergias.json"))
	return _tabela


## Entrada da tabela para um par de elementos (ordem não importa), ou {}.
static func sinergia_par(a: String, b: String) -> Dictionary:
	for s in tabela().sinergias:
		var e: Array = s.elementos
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			return s
	return {}


## Sinergias de um time: cada par de elementos vindo de dois Místicos diferentes conta uma vez.
static func sinergias_de(lado: Array) -> Array:
	var r: Array = []
	var vistos := {}
	for i in lado.size():
		for j in range(i + 1, lado.size()):
			for ea in lado[i].elementos:
				for eb in lado[j].elementos:
					var s := sinergia_par(String(ea), String(eb))
					if not s.is_empty() and not vistos.has(s.nome):
						vistos[s.nome] = true
						r.append(s)
	return r


static func _somar(lista: Array) -> Dictionary:
	var lim := float(tabela().get("limite", 0.3))
	var b := {"dano_el": {}}
	for s in lista:
		var v := float(s.valor)
		if s.efeito == "dano_el":
			b.dano_el[s.elemento] = minf(lim, float(b.dano_el.get(s.elemento, 0.0)) + v)
		else:
			b[s.efeito] = minf(lim, float(b.get(s.efeito, 0.0)) + v)
	return b


## Texto curto do efeito de uma sinergia (tela de formação).
static func texto_sinergia(s: Dictionary) -> String:
	var v := roundi(float(s.valor) * 100)
	match String(s.efeito):
		"dano_el": return "+%d%% dano de %s" % [v, Dados.nome_elemento(s.elemento)]
		"ataque": return "+%d%% dano" % v
		"defesa": return "−%d%% dano recebido" % v
		"critico": return "+%d%% chance de crítico" % v
		"vel": return "+%d%% velocidade" % v
		"vel_inimigo": return "inimigos −%d%% velocidade" % v
		"cura_turno": return "cura %d%% do HP por rodada" % v
	return ""


func bonus_de(m: Mistico) -> Dictionary:
	return _bonus[_eh_ini(m)]


## Velocidade efetiva: sinergias do próprio time e do time adversário.
func vel_efetiva(m: Mistico) -> int:
	var meu: Dictionary = _bonus[_eh_ini(m)]
	var deles: Dictionary = _bonus[not _eh_ini(m)]
	var vc := float(clima_info(clima).get("vel", 0.0)) if clima != "" else 0.0
	# estados: Dança Dracônica/Corrida (+), Lento, Encharcado (−10%), Enraizado (−20%)
	var ve := float(m.buffs.get("buff_vel", {}).get("valor", 0.0)) - float(m.buffs.get("lento", {}).get("valor", 0.0))
	ve -= (0.1 if m.buffs.has("encharcado") else 0.0) + (0.2 if m.buffs.has("enraizado") else 0.0)
	return roundi(m.vel * maxf(0.2, 1.0 + float(meu.get("vel", 0.0)) - float(deles.get("vel_inimigo", 0.0)) + vc + ve))


## Formação inicial: um por coluna na linha do meio; depois preenche as outras linhas.
func formacao_padrao(lado: Array) -> void:
	var linhas := [1, 0, 2]
	for i in lado.size():
		casa[lado[i]] = Vector2i(i % 3, linhas[mini(int(i / 3), 2)])


# ---------------------------------------------------------------- consultas

func _eh_ini(m: Mistico) -> bool:
	return m in inimigos


func lado_de(m: Mistico) -> Array[Mistico]:
	return inimigos if _eh_ini(m) else time


func oponentes(m: Mistico) -> Array[Mistico]:
	return time if _eh_ini(m) else inimigos


func vivos(lado: Array[Mistico]) -> Array[Mistico]:
	var r: Array[Mistico] = []
	for m in lado:
		if not m.caido():
			r.append(m)
	return r


## Quem ocupa uma casa do lado (null se vazia; caídos não ocupam).
func quem_esta(lado: Array[Mistico], c: Vector2i) -> Mistico:
	for m in lado:
		if not m.caido() and casa.get(m, Vector2i(-9, -9)) == c:
			return m
	return null


func eh_corpo(gid: String) -> bool:
	return String(Dados.golpes.get(gid, {}).get("tipo", "projetil")) in TIPOS_CORPO


## Alvos que o golpe alcança: corpo a corpo só a coluna ocupada mais à frente.
func alvos_validos(atac: Mistico, gid: String) -> Array[Mistico]:
	var r := _alvos_alcance(atac, gid)
	var g: Dictionary = Dados.golpes.get(gid, {})
	if g.has("so_alvo_fraco"):  # Golpe Final: só em quem está abaixo do limite de HP
		r = r.filter(func(m: Mistico) -> bool: return float(m.hp) <= float(m.hp_max) * float(g.so_alvo_fraco))
	if atac.buffs.has("provocado"):  # Provocado: só ataca quem o provocou (se alcançar)
		var por = atac.buffs.provocado.get("por")
		if por is Mistico and por in r:
			var so: Array[Mistico] = [por]
			return so
	return r


func _alvos_alcance(atac: Mistico, gid: String) -> Array[Mistico]:
	var ops := vivos(oponentes(atac))
	if not eh_corpo(gid) or ops.is_empty():
		return ops
	var frente := 9
	for m in ops:
		frente = mini(frente, casa[m].x)
	var r: Array[Mistico] = []
	for m in ops:
		if casa[m].x == frente:
			r.append(m)
	return r


func _mod_posicao(atac: Mistico, alvo: Mistico, g: Dictionary) -> float:
	var f := escala_dano * (forca_rival if _eh_ini(atac) else 1.0)
	var ba: Dictionary = _bonus[_eh_ini(atac)]
	var bd: Dictionary = _bonus[_eh_ini(alvo)]
	f *= 1.0 + float(ba.get("ataque", 0.0)) + float(ba.dano_el.get(String(g.get("elemento", "")), 0.0))
	f *= _mod_clima(atac, g)
	f /= 1.0 + float(bd.get("defesa", 0.0))
	if not _combo_ativo.is_empty():
		f *= 1.0 + float(tabela().get("bonus_combo", 0.25))
		ultimo_golpe["_combo"] = _combo_ativo.nome
		ultimo_golpe["_combo_el"] = _combo_ativo.el1
	if casa.has(atac) and casa[atac].x == FRENTE and String(g.get("tipo", "")) in TIPOS_CORPO:
		f *= 1.0 + bonus_frente
	if _tem_mestre(atac):  # Mestre e Aprendiz: a forma menor +30% com a maior em campo
		f *= 1.3
	if atac.buffs.has("laco"):  # Laço de Família: o próximo golpe +25%
		f *= 1.0 + float(atac.buffs.laco.valor)
	if casa.has(alvo) and casa[alvo].x == TRAS:
		f *= 1.0 - defesa_tras
	return f


func _bonus_critico(atac: Mistico) -> float:
	return float(_bonus[_eh_ini(atac)].get("critico", 0.0))


## Combo: se um aliado já acertou este alvo nesta rodada com um golpe de elemento que combina.
func combo_possivel(atac: Mistico, alvo: Mistico, gid: String) -> Dictionary:
	var el := String(Dados.golpes[gid].get("elemento", "neutro"))
	for h in _atingidos.get(alvo, []):
		if h.m == atac or _eh_ini(h.m) != _eh_ini(atac) or h.el == el:
			continue
		var s := sinergia_par(String(h.el), el)
		if s.has("combo"):
			return {"nome": s.combo, "el1": String(h.el), "el2": el}
	return {}


func _usar_golpe(atac: Mistico, alvo: Mistico, gid: String, do_jogador: bool) -> void:
	var carregando: bool = bool(Dados.golpes[gid].get("carga", false)) and not atac.buffs.has("carga")
	var c_cl := clima_info(clima) if clima != "" else {}
	if not carregando and c_cl.has("erro") and not String(c_cl.get("imune", "-")) in atac.elementos and _chance(float(c_cl.erro)):
		_emitir("%s não enxerga na tempestade de areia e erra!" % atac.nome, "bom" if _eh_ini(atac) else "ruim")
		atac.buffs.erase("carga")
		return
	_combo_ativo = {} if carregando else combo_possivel(atac, alvo, gid)
	if not _combo_ativo.is_empty():
		combos_feitos += 1
		combo.emit(_combo_ativo.nome, _combo_ativo.el1, _combo_ativo.el2)
		_emitir("Combo! %s (+%d%%)" % [_combo_ativo.nome, roundi(float(tabela().get("bonus_combo", 0.25)) * 100)], "bom" if do_jogador else "ruim")
	super(atac, alvo, gid, do_jogador)
	_combo_ativo = {}
	if not carregando and atac.buffs.has("laco") and not atac.caido():
		atac.buffs.erase("laco")
		_curar(atac, roundi(atac.hp_max * 0.1), "Laço de Família: %s" % atac.nome)
	if not carregando:
		if not _atingidos.has(alvo):
			_atingidos[alvo] = []
		_atingidos[alvo].append({"m": atac, "el": String(Dados.golpes[gid].get("elemento", "neutro"))})


## Dano estimado (sem sorteio) — a tela mostra sobre cada alvo e a IA usa para escolher.
func dano_estimado(atac: Mistico, alvo: Mistico, gid: String) -> int:
	var g: Dictionary = Dados.golpes[gid]
	var d: float = _calcular(atac, alvo, g, false).dano * _mod_posicao(atac, alvo, g)
	if g.has("acertos"):
		d *= (float(g.acertos[0]) + float(g.acertos[1])) / 2.0
	return roundi(d)


# ---------------------------------------------------------------- fluxo

func comecar() -> void:
	_emitir("%s desafia você! (%d contra %d)" % [nome_adversario, time.size(), inimigos.size()], "sistema")
	_preparar_passivas()
	for p in passivas:
		_emitir(p, "sistema")
	_nova_rodada()


func _nova_rodada() -> void:
	if _entregou():
		return
	if max_rodadas > 0 and rodada >= max_rodadas:
		_fim_por_tempo()
		return
	rodada += 1
	turno = rodada
	_fotografar(time + inimigos)
	if rodada > 1:
		if _efeitos_de_turno():
			return
		for m in time + inimigos:
			m.passar_turno_buffs()
		if clima != "":
			clima_rodadas -= 1
			if clima_rodadas <= 0:
				var antigo := clima_info(clima)
				clima = ""
				clima_mudou.emit("")
				_emitir("O clima %s passou." % antigo.get("nome", ""), "sistema")
			else:
				_efeitos_do_clima()
				if _verificar():
					return
	mana = mini(mana_max, mana + mana_por_turno)
	carta_usada_no_turno = false
	if carta_atual == "":
		_comprar()
	if rodada > 1 or tam_mao > 1:  # nos duelos os dois lados começam com a mesma mana
		mana_ini = mini(int(Dados.config_cartas.mana.maximo), mana_ini + int(Dados.config_cartas.mana.por_turno))
	carta_ini_usada = false
	_comprar_ini()
	_atingidos.clear()
	ordem = vivos(time + inimigos)
	var sorteio := {}
	for m in ordem:
		sorteio[m] = rng.randf()
	ordem.sort_custom(func(a: Mistico, b: Mistico) -> bool:
		var va := vel_efetiva(a) + (1000 if a.buffs.has("primeiro") else 0)
		var vb := vel_efetiva(b) + (1000 if b.buffs.has("primeiro") else 0)
		if va != vb:
			return va > vb
		return a.atk > b.atk if a.atk != b.atk else sorteio[a] > sorteio[b])  # empate de velocidade: quem tem mais ATQ
	_ajustar_ordem()
	ordem_rodada = ordem.duplicate()
	rodada_mudou.emit(rodada)
	_emitir("— Rodada %d —" % rodada, "sistema")
	_proxima_vez()


## Gancho para a raid (o chefe age várias vezes na rodada).
func _ajustar_ordem() -> void:
	pass


## Passa a vez para o próximo vivo. A IA age sozinha; o jogador recebe AGUARDANDO_JOGADOR.
func _proxima_vez() -> void:
	while true:
		_trocar_reforcos_caidos()
		if _verificar():
			return
		if ordem.is_empty():
			_nova_rodada()
			return
		var m: Mistico = ordem.pop_front()
		if m.caido():
			continue
		atual = m
		vez_mudou.emit(m)
		if _cansado.has(m):
			_cansado.erase(m)
			_emitir("%s recupera o fôlego depois do golpe em dupla." % m.nome, "info")
			continue
		if _perde_acao(m):
			continue
		if m in reforcos:
			_acao_ia(m, true)
			continue
		if _rival_sozinho(m):
			_acao_ia(m, false)
			if estado == Estado.AGUARDANDO_DESVIO:  # raid: o chefe prepara o golpe especial
				return
			continue
		ativo = maxi(0, time.find(m))
		_mudar_estado(Estado.AGUARDANDO_JOGADOR)
		return


## O computador joga por esta criatura? No duelo entre jogadores (DueloPvp), nunca.
func _rival_sozinho(m: Mistico) -> bool:
	return _eh_ini(m)


func pode_agir() -> bool:
	return estado == Estado.AGUARDANDO_JOGADOR and atual != null and not _eh_ini(atual)


## O jogador usa o golpe `indice` do Místico da vez no `alvo`.
func jogador_golpe_em(indice: int, alvo: Mistico) -> bool:
	if not pode_agir():
		return false
	var a := atual
	var gid: String = a.golpes[indice]
	if a.buffs.has("carga"):
		gid = String(a.buffs.carga.golpe)
	elif not golpe_usavel(a, gid):
		if not sem_golpe_usavel(a):
			return false
		gid = GOLPE_IMPROVISO
	if not alvo in alvos_validos(a, gid):
		return false
	_usar_golpe(a, alvo, gid, true)
	_proxima_vez()
	return true


## Compatível com a Batalha clássica: golpe no melhor alvo alcançável.
func jogador_golpe(indice: int) -> void:
	if not pode_agir():
		return
	var gid: String = atual.golpes[indice]
	var alvos := alvos_validos(atual, String(atual.buffs.carga.golpe) if atual.buffs.has("carga") else gid)
	if not alvos.is_empty():
		jogador_golpe_em(indice, alvos[0])


# ---------------------------------------------------------------- cartas

## Cartas que precisam de um alvo inimigo (as outras agem no Místico da vez).
const CARTAS_COM_ALVO := ["chama", "congelar", "veneno", "debuff_atk", "supremo", "reforco", "fusao"]


func pode_usar_carta() -> bool:
	if carta_atual == "" or String(carta().get("efeito", "")) == "prisao":
		return false
	return pode_agir() and super()


func carta_precisa_alvo(cid: String = "") -> bool:
	var c: Dictionary = Dados.cartas.get(cid if cid != "" else carta_atual, {})
	return String(c.get("efeito", "")) in CARTAS_COM_ALVO


## O jogador usa a carta da mão; o Místico da vez é quem a usa, `alvo` é o inimigo atingido.
## A carta não gasta a vez (como na batalha clássica): depois ainda dá para golpear.
func jogador_carta(alvo: Mistico = null) -> bool:
	if not pode_usar_carta():
		return false
	if alvo == null or alvo.caido() or not _eh_ini(alvo):
		var ops := vivos(inimigos)
		if ops.is_empty():
			return false
		alvo = ops[0]
	var cid := carta_atual
	inimigo = alvo
	usar_carta()
	cartas_usadas[false] += 1
	carta_usada.emit(false, cid)
	return true


## Completa a mão. A carta usada ou descartada (carta_atual vazia) sai do lugar dela.
func _comprar() -> void:
	if carta_atual == "" and _i_mao < mao.size():
		mao.remove_at(_i_mao)
	while mao.size() < tam_mao and not deck.is_empty():
		mao.append(deck.pop_front())
	_i_mao = clampi(_i_mao, 0, maxi(0, mao.size() - 1))
	carta_atual = String(mao[_i_mao]) if not mao.is_empty() else ""


func _comprar_ini() -> void:
	while mao_ini.size() < tam_mao and not deck_ini.is_empty():
		mao_ini.append(deck_ini.pop_front())
	carta_ini = String(mao_ini[0]) if not mao_ini.is_empty() else ""


## Escolhe qual carta da mão será usada ou descartada.
func escolher_carta(i: int) -> void:
	if i >= 0 and i < mao.size():
		_i_mao = i
		carta_atual = String(mao[i])


func indice_mao() -> int:
	return _i_mao


## Quantas cartas o rival ainda tem (mão e deck).
func cartas_do_rival() -> int:
	return mao_ini.size() + deck_ini.size()


## Política de cartas da IA (e do jogador automático): usa quando ajuda.
func _ia_carta(m: Mistico, do_jogador: bool) -> void:
	if not modo.get("cartas", true):
		return
	var alvos := vivos(oponentes(m))
	if alvos.is_empty():
		return
	var alvo: Mistico = alvos[0]
	for a in alvos:
		if a.hp < alvo.hp:
			alvo = a
	if do_jogador:
		var antes := _i_mao
		for i in maxi(1, mao.size()):
			escolher_carta(i)
			if pode_usar_carta() and _quer_usar(carta(), m):
				jogador_carta(alvo)
				return
		escolher_carta(antes)
		return
	if carta_ini_usada:
		return
	var c: Dictionary = {}
	for cid_i in mao_ini:
		var ci: Dictionary = Dados.cartas.get(cid_i, {})
		if ci.is_empty() or mana_ini < custo_carta(ci, true) or (String(ci.efeito) == "supremo" and supremo_ini_usado) or not _quer_usar(ci, m):
			continue
		c = ci
		carta_ini = String(cid_i)
		break
	if c.is_empty():
		return
	mana_ini -= custo_carta(c, true)
	carta_ini_usada = true
	var cid := carta_ini
	mao_ini.erase(cid)
	cartas_usadas[true] += 1
	carta_usada.emit(true, cid)
	_emitir("%s usa a carta %s!" % [nome_adversario, c.nome], "ruim")
	_efeito_carta_ia(c, m, alvo, false)
	_comprar_ini()


## Efeito de uma carta usada pela IA (adversário ou aprendiz de reforço), sem passar pela mão do jogador.
func _efeito_carta_ia(c: Dictionary, m: Mistico, alvo: Mistico, do_jogador: bool) -> void:
	var forca := 1.5 if String(c.get("elemento", "")) in m.elementos and c.efeito != "supremo" else 1.0
	match String(c.efeito):
		"chama", "mare", "escudo", "vento", "congelar", "dreno", "veneno":
			_efeito_elemental(String(c.efeito), c, forca, m, alvo)
		"supremo":
			if not do_jogador:
				supremo_ini_usado = true
			_aplicar_golpe(m, alvo, {"nome": c.nome, "elemento": String(c.get("elemento", "")), "poder": int(c.poder), "supremo": true, "anim": String(c.get("anim", "varre")), "ignora_escudo": c.get("ignora_escudo", false)}, do_jogador)
		"buff_atk", "buff_def":
			m.buffs[c.efeito] = {"turnos": c.turnos, "valor": c.valor}
		"debuff_atk":
			alvo.buffs.debuff_atk = {"turnos": c.turnos, "valor": c.valor}
		"cura", "oleo":
			_curar(m, roundi(m.hp_max * float(c.valor)), "Carta %s" % c.nome)
			if c.efeito == "oleo" and "metal" in m.elementos:  # Fase L3: Óleo Arcano também blinda o Metal
				m.buffs.buff_def = {"turnos": int(c.turnos), "valor": float(c.valor_def)}
		"reforco":
			var outros := vivos(lado_de(m)).filter(func(x): return x != m)
			if not outros.is_empty():
				var r: Mistico = outros[rng.randi_range(0, outros.size() - 1)]
				_aplicar_golpe(r, alvo, Dados.golpes[r.golpes[0]], do_jogador, float(c.valor))
		"fusao":
			var melhor := "fogo"
			for e in Dados.ELEMENTOS_REINO:
				if e != "neutro" and Dados.multiplicador(e, alvo.elementos) > Dados.multiplicador(melhor, alvo.elementos):
					melhor = e
			m.buffs.fusao = {"turnos": c.turnos, "valor": 0, "elemento": melhor}


## Carta do aprendiz de reforço: 1 a cada `carta_a_cada` rodadas, do deck dele. Iniciante e Aprendiz
## pegam qualquer carta; de Adepto em diante escolhe uma que ajuda agora, de preferência do elemento.
func _carta_reforco(m: Mistico) -> void:
	var info := info_de(m)
	if not modo.get("cartas", true) or info.is_empty():
		return
	var aid := String(info.get("id", info.get("nome", "")))
	if rodada - int(_ultima_carta.get(aid, -99)) < maxi(1, int(info.get("carta_a_cada", 3))):
		return
	var alvos := vivos(inimigos)
	if alvos.is_empty():
		return
	var alvo: Mistico = alvos[0]
	for a in alvos:
		if a.hp < alvo.hp:
			alvo = a
	# posto Mago: 1 Golpe Supremo de carta por raid, do elemento dele
	if modo.get("raid", false) and info.get("supremo_raid", false) and not _supremo_aprendiz.has(aid):
		var sid := "supremo_" + String(info.get("elemento", ""))
		if Dados.cartas.has(sid):
			_supremo_aprendiz[aid] = true
			_ultima_carta[aid] = rodada
			cartas_reforco += 1
			carta_usada.emit(false, sid)
			_emitir("%s (aprendiz) usa o Golpe Supremo %s!" % [String(info.get("nome", "Aprendiz")), Dados.cartas[sid].nome], "bom")
			_efeito_carta_ia(Dados.cartas[sid], m, alvo, true)
			return
	var deck_r: Array = info.get("deck", []).filter(func(id): return Dados.cartas.has(id) and String(Dados.cartas[id].get("efeito", "")) not in ["prisao", "supremo"])
	if deck_r.is_empty():
		return
	var cid := ""
	if info.get("escolhe_melhor", false):
		for id in deck_r:
			var c: Dictionary = Dados.cartas[id]
			if not _quer_usar(c, m):
				continue
			if cid == "" or (String(c.get("elemento", "")) in m.elementos and not String(Dados.cartas[cid].get("elemento", "")) in m.elementos):
				cid = id
	else:
		cid = deck_r[rng.randi_range(0, deck_r.size() - 1)]
	if cid == "":
		return
	_ultima_carta[aid] = rodada
	cartas_reforco += 1
	var carta_r: Dictionary = Dados.cartas[cid]
	carta_usada.emit(false, cid)
	_emitir("%s (aprendiz) usa a carta %s!" % [String(info.get("nome", "Aprendiz")), carta_r.nome], "bom")
	_efeito_carta_ia(carta_r, m, alvo, true)


## Move o Místico da vez para outra casa do próprio lado (troca com quem estiver lá). Gasta a ação.
func jogador_mover(para: Vector2i) -> bool:
	if not pode_agir() or para.x < 0 or para.x > 2 or para.y < 0 or para.y > 2:
		return false
	var de: Vector2i = casa[atual]
	if de == para:
		return false
	if atual.buffs.has("enraizado"):
		_emitir("%s está enraizado e não pode sair do lugar!" % atual.nome, "ruim")
		return false
	var outro := quem_esta(time, para)
	casa[atual] = para
	moveu.emit(atual, de, para)
	if outro:
		casa[outro] = de
		moveu.emit(outro, para, de)
	_emitir("%s foi para %s." % [atual.nome, ["a frente", "o meio", "trás"][para.x]], "info")
	_proxima_vez()
	return true


## Joga a vez do Místico do jogador com a mesma lógica da IA (testes e simulações).
func acao_automatica() -> void:
	if pode_agir():
		_acao_ia(atual, true)
		_proxima_vez()


# ---------------------------------------------------------------- ataques automáticos pelo plano

## Quem está de frente: o inimigo na mesma casa do outro lado. Caiu ou a casa está vazia: o mais perto dela
## (primeiro na mesma linha). null se não há ninguém de pé.
func alvo_de_frente(m: Mistico) -> Mistico:
	var melhor: Mistico = null
	var menor := INF
	var c: Vector2i = casa.get(m, Vector2i(0, 1))
	for a in vivos(oponentes(m)):
		var ca: Vector2i = casa[a]
		var d := absf(ca.y - c.y) * 3.0 + absf(ca.x - c.x) + ca.x * 0.1
		if d < menor:
			menor = d
			melhor = a
	return melhor


## O golpe do plano para agora: o escolhido ou, sem escolha, o próximo da fila (1º, 2º, 1º…). Golpe em recarga
## ou que não faria nada passa a vez para o outro. "" se nenhum serve.
func golpe_do_plano(m: Mistico) -> String:
	if m.buffs.has("carga"):
		return String(m.buffs.carga.golpe)
	var alvo := _alvo_do_plano(m)
	if alvo == null or m.golpes.is_empty():
		return ""
	var i0: int = m.golpes.find(m.plano) if m.plano in m.golpes else int(_vez_do_plano.get(m, 0)) % m.golpes.size()
	var reserva := ""
	for k in m.golpes.size():
		var gid: String = m.golpes[(i0 + k) % m.golpes.size()]
		if not golpe_usavel(m, gid, alvo):
			continue
		if valor_ia(m, alvo, gid, float(dano_estimado(m, alvo, gid))) > 0.0:
			return gid
		if reserva == "":
			reserva = gid
	return reserva


func _alvo_do_plano(m: Mistico) -> Mistico:
	if m.buffs.has("provocado"):  # Provocado: só ataca quem o provocou
		var por = m.buffs.provocado.get("por")
		if por is Mistico and not por.caido():
			return por
	return alvo_de_frente(m)


## Joga a vez do Místico do jogador pelo plano dele: o golpe escolhido (ou alternando) em quem está de frente,
## mesmo que esteja atrás da linha da frente. A carta da mão, a Convergência cheia e, para quem alterna, o golpe em
## dupla que compensa saem sozinhos.
func acao_do_plano() -> void:
	if not pode_agir():
		return
	_agir_pelo_plano(atual, true)
	_proxima_vez()


func _agir_pelo_plano(m: Mistico, do_jogador: bool) -> void:
	_ia_carta(m, do_jogador)
	if _verificar():
		return
	if pode_convergir(_eh_ini(m)) and not m.buffs.has("carga"):
		_convergir(_eh_ini(m))
		return
	var gid := golpe_do_plano(m)
	var alvo := _alvo_do_plano(m)
	if alvo == null:
		return
	if gid == "":
		if not sem_golpe_usavel(m):
			_emitir("%s espera a recarga." % m.nome, "info")
			return
		gid = GOLPE_IMPROVISO
	if m.plano == "" and not m.buffs.has("carga"):
		var dp := _ia_dupla(m, float(dano_estimado(m, alvo, gid)))
		if not dp.is_empty():
			_fazer_dupla(m, dp.parceiro, String(dp.golpe), do_jogador)
			return
	if not m.buffs.has("carga") and gid in m.golpes:
		_vez_do_plano[m] = m.golpes.find(gid) + 1  # a próxima vez começa pelo golpe seguinte
	_usar_golpe(m, alvo, gid, do_jogador)


## IA: escolhe golpe e alvo pelo dano esperado (prefere derrubar alguém), com um pouco de variação.
func _acao_ia(m: Mistico, do_jogador: bool) -> void:
	var ref := m in reforcos
	if not ref and _eh_ini(m) and (rival_pelo_plano if esperteza < 0.0 else rng.randf() >= esperteza):
		_agir_pelo_plano(m, do_jogador)
		return
	if ref:
		_carta_reforco(m)
	else:
		_ia_carta(m, do_jogador)
	if _verificar():
		return
	if not ref and pode_convergir(_eh_ini(m)) and not m.buffs.has("carga"):
		_convergir(_eh_ini(m))
		return
	if m.buffs.has("carga"):
		var gc := String(m.buffs.carga.golpe)
		var alvos_c := alvos_validos(m, gc)
		if not alvos_c.is_empty():
			_usar_golpe(m, _melhor_alvo(m, gc, alvos_c), gc, do_jogador)
		return
	var opcoes: Array = []
	for gid in m.golpes:
		if not golpe_usavel(m, gid):
			continue
		var g: Dictionary = Dados.golpes[gid]
		for alvo in alvos_validos(m, gid):
			var d := float(dano_estimado(m, alvo, gid)) * float(g.get("precisao", 1.0)) * (0.6 if g.get("carga", false) else 1.0)
			if d >= alvo.hp and int(g.poder) > 0:
				d *= 1.5
			d = valor_ia(m, alvo, gid, d)
			if d < 0.0:
				continue
			if not combo_possivel(m, alvo, gid).is_empty():
				d *= 1.25
			d *= _peso_objetivo(alvo)
			opcoes.append({"g": gid, "a": alvo, "v": d})
	if opcoes.is_empty() and sem_golpe_usavel(m):
		for alvo in alvos_validos(m, GOLPE_IMPROVISO):
			opcoes.append({"g": GOLPE_IMPROVISO, "a": alvo, "v": 1.0})
	if opcoes.is_empty():
		_emitir("%s não alcança ninguém e espera." % m.nome, "info")
		return
	opcoes.sort_custom(func(x, y): return x.v > y.v)
	var dp := {} if ref else _ia_dupla(m, float(opcoes[0].v))
	if not dp.is_empty():
		_fazer_dupla(m, dp.parceiro, String(dp.golpe), do_jogador)
		return
	var escolha: Dictionary = opcoes[0]
	if opcoes.size() > 1 and rng.randf() < 0.2:
		escolha = opcoes[1]
	_usar_golpe(m, escolha.a, escolha.g, do_jogador)


# ---------------------------------------------------------------- golpes em dupla e combinações de classe (H4)

static func _classe(m: Mistico) -> String:
	return String(Dados.especies[m.especie_id].get("classe", ""))


## As duas espécies (ou classes) desta entrada de dupla estão neste par?
static func par_combina(d: Dictionary, a: Mistico, b: Mistico) -> bool:
	if d.has("especies"):
		var la := Dados.linha_de(String(d.especies[0]))
		var lb := Dados.linha_de(String(d.especies[1]))
		return (a.especie_id in la and b.especie_id in lb) or (a.especie_id in lb and b.especie_id in la)
	if d.has("especie"):
		var le := Dados.linha_de(String(d.especie))
		return (a.especie_id in le and _classe(b) == String(d.classe)) or (b.especie_id in le and _classe(a) == String(d.classe))
	var cs: Array = d.get("classes", [])
	return cs.size() == 2 and ((_classe(a) == cs[0] and _classe(b) == cs[1]) or (_classe(a) == cs[1] and _classe(b) == cs[0]))


## Golpes em dupla que `m` pode fazer agora com um aliado de pé: [{golpe, parceiro, nome}].
func duplas_de(m: Mistico) -> Array:
	var r: Array = []
	if m == null or m.caido() or m in reforcos:
		return r
	for p in vivos(lado_de(m)):
		if p == m or p in reforcos:
			continue
		for d in Dados.duplas:
			if Dados.golpes.has(d.golpe) and par_combina(d, m, p):
				r.append({"golpe": String(d.golpe), "parceiro": p, "nome": String(Dados.golpes[d.golpe].nome)})
	return r


func pode_dupla(do_inimigo: bool) -> bool:
	return int(medidor[do_inimigo]) >= CUSTO_DUPLA


func jogador_dupla(gid: String, parceiro: Mistico) -> bool:
	if not pode_agir() or not pode_dupla(false):
		return false
	if not duplas_de(atual).any(func(d): return d.golpe == gid and d.parceiro == parceiro):
		return false
	_fazer_dupla(atual, parceiro, gid, true)
	_proxima_vez()
	return true


## Golpe em dupla: gasta o medidor e a ação dos dois; cada forma acima da 1ª soma +10% ao poder.
func _fazer_dupla(m: Mistico, p: Mistico, gid: String, do_jogador: bool) -> void:
	var g: Dictionary = Dados.golpes[gid]
	var lado := _eh_ini(m)
	medidor[lado] = int(medidor[lado]) - CUSTO_DUPLA
	if p in ordem:
		ordem.erase(p)
	else:
		_cansado[p] = true
	duplas_feitas += 1
	dupla.emit(String(g.nome), [m, p], lado)
	_emitir("GOLPE EM DUPLA! %s e %s: %s" % [m.nome, p.nome, g.nome], "ruim" if lado else "bom")
	var atac := m
	if gid == "dupla_montaria_de_guerra" and _classe(p) == "lutador":
		atac = p  # o lutador salta das costas do dragão
	_mult_dupla = 1.0 + 0.1 * (Dados.estagio(m.especie_id) + Dados.estagio(p.especie_id))
	_dupla_atual = [m, p]
	var quem: Array = [m, p] if gid == "dupla_sopro_duplo" else [atac]
	for q in quem:
		var alvos := alvos_validos(q, gid)
		if alvos.is_empty():
			alvos = vivos(oponentes(q))
		if alvos.is_empty():
			break
		_usar_golpe(q, _melhor_alvo(q, gid, alvos), gid, do_jogador)
	_mult_dupla = 1.0
	_dupla_atual = []


## IA: usa a dupla quando ela rende mais que os dois golpes separados e o medidor não vai para a Convergência.
func _ia_dupla(m: Mistico, melhor_sozinho: float) -> Dictionary:
	if not pode_dupla(_eh_ini(m)) or int(medidor[_eh_ini(m)]) >= 100:
		return {}
	var melhor := {}
	var valor := melhor_sozinho * 2.2
	for d in duplas_de(m):
		var g: Dictionary = Dados.golpes[d.golpe]
		var alvos := vivos(oponentes(m))
		if alvos.is_empty():
			return {}
		_mult_dupla = 1.0 + 0.1 * (Dados.estagio(m.especie_id) + Dados.estagio(d.parceiro.especie_id))
		var v := 0.0
		for a in (alvos if g.get("area", false) else [alvos[0]]):
			v += float(_calcular(m, a, g, false).dano) * _mod_posicao(m, a, g)
		_mult_dupla = 1.0
		if g.has("acertos"):
			v *= (float(g.acertos[0]) + float(g.acertos[1])) / 2.0
		if d.golpe == "dupla_sopro_duplo":
			v *= 2.0
		if v > valor:
			valor = v
			melhor = d
	return melhor


## Combinações de classe passivas: Laço de Família (macho e fêmea da mesma espécie), Mestre e
## Aprendiz (mesma linha, formas diferentes) e Combo de Arena (2 lutadores).
func _preparar_passivas() -> void:
	for lado in [time, inimigos]:
		var dono := nome_adversario if lado == inimigos else nome_jogador
		for i in lado.size():
			for j in range(i + 1, lado.size()):
				var a: Mistico = lado[i]
				var b: Mistico = lado[j]
				if a.especie_id == b.especie_id and ((a.sexo == "macho" and b.sexo == "femea") or (a.sexo == "femea" and b.sexo == "macho")):
					for x in [a, b]:
						x.buffs.laco = {"turnos": 99, "valor": 0.25}
					passivas.append("Laço de Família (%s): %s e %s — o próximo golpe de cada um +25%% e cura 10%%." % [dono, a.nome, b.nome])
				elif a.especie_id != b.especie_id and b.especie_id in Dados.linha_de(a.especie_id) \
						and not passivas.any(func(t): return String(t).begins_with("Mestre e Aprendiz (%s)" % dono)):
					passivas.append("Mestre e Aprendiz (%s): a forma menor fica +30%% mais forte com a maior em campo." % dono)
		if lado.filter(func(x): return _classe(x) == "lutador").size() >= 2:
			passivas.append("Combo de Arena (%s): cada golpe de lutador soma +15%% ao próximo, até +60%%." % dono)


## Mestre e Aprendiz: há em campo, do mesmo lado, uma forma MAIOR da mesma linha?
func _tem_mestre(m: Mistico) -> bool:
	if not lado_de(m).has(m):
		return false
	var linha := Dados.linha_de(m.especie_id)
	for a in vivos(lado_de(m)):
		if a != m and a.especie_id in linha and Dados.estagio(a.especie_id) > Dados.estagio(m.especie_id):
			return true
	return false


func _passo_embalo(atac: Mistico) -> Vector2:
	if vivos(lado_de(atac)).filter(func(x): return _classe(x) == "lutador").size() >= 2:
		return Vector2(0.15, 0.6)  # Combo de Arena
	return Vector2(0.1, 0.5)


## Expansão de golpes: time, oponentes, clima e troca de lugar na grade.
func _aliados(m: Mistico, com_caidos := false) -> Array[Mistico]:
	return lado_de(m).duplicate() if com_caidos else vivos(lado_de(m))


func _oponentes_em_campo(m: Mistico) -> Array[Mistico]:
	return vivos(oponentes(m))


func _golpe_clima(id: String, rodadas: int) -> void:
	mudar_clima(id, rodadas)


## Troca Rápida: depois do golpe, troca de casa com o aliado de pé mais atrás.
func _troca_rapida(atac: Mistico) -> void:
	if atac.caido():
		return
	var outro: Mistico = null
	for a in vivos(lado_de(atac)):
		if a != atac and (outro == null or casa[a].x > casa[outro].x):
			outro = a
	if outro == null:
		return
	var de: Vector2i = casa[atac]
	casa[atac] = casa[outro]
	casa[outro] = de
	moveu.emit(atac, de, casa[atac])
	moveu.emit(outro, casa[atac], de)
	_emitir("%s trocou de lugar com %s." % [atac.nome, outro.nome], "info")


func _melhor_alvo(m: Mistico, gid: String, alvos: Array[Mistico]) -> Mistico:
	var melhor: Mistico = alvos[0]
	var v := -1.0
	for a in alvos:
		var d := float(dano_estimado(m, a, gid)) * (1.5 if dano_estimado(m, a, gid) >= a.hp else 1.0) * _peso_objetivo(a)
		if d > v:
			v = d
			melhor = a
	return melhor


func _efeitos_de_turno() -> bool:
	for m in time + inimigos:
		if m.caido():
			continue
		_tique_estados(m)
		var cura := float(_bonus[_eh_ini(m)].get("cura_turno", 0.0))
		if cura > 0.0 and not m.caido() and m.hp < m.hp_max:
			_curar(m, maxi(1, roundi(m.hp_max * cura)), "Sinergia: %s" % m.nome)
		if m.buffs.has("regen") and not m.caido():
			_curar(m, roundi(m.hp_max * float(m.buffs.regen.valor)), "A maré envolve %s" % m.nome)
	return _verificar()


func _verificar() -> bool:
	if estado in [Estado.VITORIA, Estado.DERROTA]:
		return true
	if not objetivo.is_empty() and _verificar_objetivo():
		return true
	if vivos(inimigos).is_empty():
		_emitir("Vitória! O time de %s caiu." % nome_adversario, "bom")
		_mudar_estado(Estado.VITORIA)
		return true
	if vivos(proprios()).is_empty():
		_emitir("Todos os seus Místicos caíram.", "ruim")
		_mudar_estado(Estado.DERROTA)
		return true
	return false


# ---------------------------------------------------------------- objetivo (Torre sem Fim)

## Andar com objetivo: {tipo: "portao" | "reliquia", rodadas, vida, vida_max, guarda, leva, desde}. {} = luta comum.
## Portão: o dano causado nos rivais também racha o portão. Relíquia: derrubar quem a guarda e manter de pé quem a
## carrega até o fim da rodada seguinte. Derrubar o time inteiro também vence.
var objetivo := {}


func _preparar_objetivo() -> void:
	var o: Dictionary = modo.get("objetivo", {})
	if o.is_empty():
		return
	objetivo = o.duplicate()
	max_rodadas = mini(max_rodadas, int(o.rodadas))
	if o.tipo == "portao":
		var soma := 0
		for m in inimigos:
			soma += m.hp_max
		objetivo["vida_max"] = maxi(1, roundi(soma * float(o.vida)))
		objetivo["vida"] = objetivo.vida_max
	else:
		# fica na linha da frente, para todo golpe alcançar; entre as da frente, a de mais vida
		objetivo["guarda"] = inimigos.reduce(func(a, b): return b if casa[b].x < casa[a].x or (casa[b].x == casa[a].x and b.hp_max > a.hp_max) else a)
		objetivo["leva"] = null
		objetivo["desde"] = 0


## O que falta, em uma frase curta (a tela mostra em cima da arena).
func texto_objetivo() -> String:
	if objetivo.is_empty():
		return ""
	if objetivo.tipo == "portao":
		return "Quebre o portão até a rodada %d" % max_rodadas
	if objetivo.leva == null:
		return "Derrube %s e pegue a relíquia até a rodada %d" % [objetivo.guarda.nome, max_rodadas]
	return "%s leva a relíquia: segure até o fim da rodada %d" % [objetivo.leva.nome, int(objetivo.desde) + 1]


func _verificar_objetivo() -> bool:
	if objetivo.tipo == "portao":
		if int(objetivo.vida) > 0:
			return false
		_emitir("O portão caiu!", "bom")
		_mudar_estado(Estado.VITORIA)
		return true
	var leva: Mistico = objetivo.leva
	if not objetivo.guarda.caido() or (leva and not leva.caido()):
		return false
	var de_pe := vivos(proprios())
	if de_pe.is_empty():
		return false
	objetivo.leva = ultimo_atac if ultimo_atac in de_pe else de_pe[0]
	objetivo.desde = rodada
	_emitir(("%s caiu e %s pegou a relíquia! " % [leva.nome, objetivo.leva.nome] if leva else "%s pegou a relíquia! " % objetivo.leva.nome) + "Segure até o fim da rodada %d." % (rodada + 1), "bom")
	return false


func _entregou() -> bool:
	if objetivo.get("leva") == null or objetivo.leva.caido() or rodada <= int(objetivo.desde):
		return false
	_emitir("%s trouxe a relíquia de volta!" % objetivo.leva.nome, "bom")
	_mudar_estado(Estado.VITORIA)
	return true


## Quem escolhe alvo pensando dá mais valor à guardiã (do seu lado) e a quem leva a relíquia (do lado dela).
func _peso_objetivo(alvo: Mistico) -> float:
	return 2.5 if not objetivo.is_empty() and alvo in [objetivo.get("guarda"), objetivo.get("leva")] else 1.0


## Acabaram as rodadas: vence quem tiver mais vida (em proporção); no empate, quem causou mais dano.
func _fim_por_tempo() -> void:
	if not objetivo.is_empty():  # Torre sem Fim: o objetivo tem hora para acabar
		_emitir("Acabaram as %d rodadas e %s." % [max_rodadas, "o portão continua de pé" if objetivo.tipo == "portao" else "a relíquia não voltou"], "sistema")
		_mudar_estado(Estado.DERROTA)
		return
	if modo.get("so_derrubando", false):  # Enigma de Duelo: passou do limite, não resolveu
		_emitir("Acabaram as %d rodadas e o rival ainda está de pé." % max_rodadas, "sistema")
		_mudar_estado(Estado.DERROTA)
		return
	var f := func(lado: Array[Mistico]) -> float:
		var s := 0.0
		for m in lado:
			s += float(m.hp) / maxf(1.0, float(m.hp_max))
		return s / maxf(1.0, float(lado.size()))
	var nos: float = f.call(time)
	var eles: float = f.call(inimigos)
	_emitir("Fim das %d rodadas! Vida restante: você %d%%, %s %d%%." % [max_rodadas, roundi(nos * 100), nome_adversario, roundi(eles * 100)], "sistema")
	var ganhou := nos > eles
	if is_equal_approx(nos, eles):
		var eu := int(dano_total[false])
		var ele := int(dano_total[true])
		ganhou = eu > ele if eu != ele else rng.randf() < 0.5
		_emitir("Empate na vida: decide quem causou mais dano (você %d, %s %d)." % [eu, nome_adversario, ele], "sistema")
	_mudar_estado(Estado.VITORIA if ganhou else Estado.DERROTA)
