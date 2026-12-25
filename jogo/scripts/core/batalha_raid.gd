class_name BatalhaRaid
extends BatalhaEstrategica
## Raid (Fase H6): seus 6 Místicos + 1 de cada aprendiz (os outros 2 de reserva) contra um chefe gigante.
## O chefe age várias vezes por rodada, tem escudo que aparece em fases (100%, 60%, 30% da vida) e,
## a cada 3 rodadas, prepara um golpe especial em área: a batalha para em AGUARDANDO_DESVIO até a tela
## (ou o teste) chamar resolver_desvio() com "perfeito", "parcial" ou "falhou". Cada perfeito
## racha o escudo do chefe e dá 1 de mana; 2 seguidos dão Foco ao seu líder. Lendárias de 5 estrelas voltam para uma 2ª fase. Limite de 20 rodadas.
## Números em data/raids.json.

signal especial_preparado(nome: String, direcao: Vector2i, alvo: Mistico)
signal desvio_resolvido(resultado: String)
signal escudo_mudou(valor: int, maximo: int)
signal fase_mudou(fase: int)
## Desvio perfeito com o chefe sem escudo: quanto tirou e a vida que sobrou (para a tela).
signal contragolpe(valor: int, hp: int)

var chefe: Mistico
var info: Dictionary = {}
var estrelas := 1
var fase := 1
var escudo_chefe := 0
var escudo_max := 0
var _limiar := 0  # índice do próximo limiar de escudo
var _especial_rodada := -1
## Golpe especial esperando o desvio: {nome, elemento, poder, direcao}.
var desvio_pendente: Dictionary = {}
var desvios_perfeitos := 0
var perfeitos_seguidos := 0
var desvios := {"perfeito": 0, "parcial": 0, "falhou": 0}
var dano_jogador := 0
var dano_aprendizes := 0
const DIRECOES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


func _init(p_time: Array[Mistico], p_chefe: Mistico, p_modo: Dictionary, p_info: Dictionary, semente := -1, p_deck: Array = []) -> void:
	var m := p_modo.duplicate()
	m["raid"] = true
	var ini: Array[Mistico] = [p_chefe]
	super(p_time, ini, m, semente, p_deck, [])
	chefe = p_chefe
	info = p_info
	estrelas = int(info.get("estrelas", 1))
	casa[chefe] = Vector2i(0, 1)  # o gigante fica na frente, no meio
	nome_adversario = chefe.nome
	golpe_acertou.connect(_contar_dano)


func comecar() -> void:
	_emitir("Uma fenda de %d estrela%s se abriu: %s gigante!" % [estrelas, "" if estrelas == 1 else "s", chefe.nome], "sistema")
	_checar_escudo()
	_preparar_passivas()
	for p in passivas:
		_emitir(p, "sistema")
	_nova_rodada()


# ---------------------------------------------------------------- o chefe

## O chefe age `acoes` vezes por rodada, espalhado pela ordem.
func _ajustar_ordem() -> void:
	if chefe.caido() or not chefe in ordem:
		return
	var outros: Array[Mistico] = []
	for x in ordem:
		if x != chefe:
			outros.append(x)
	var a := maxi(1, int(info.get("acoes", 1)))
	var n := outros.size()
	var res: Array[Mistico] = []
	var vezes := 0
	for i in n + 1:
		while vezes < a and i >= int(float(n) * (float(vezes) + 0.5) / float(a)):
			res.append(chefe)
			vezes += 1
		if i < n:
			res.append(outros[i])
	ordem = res


func _acao_ia(m: Mistico, do_jogador: bool) -> void:
	if m == chefe and rodada % int(Raids.dados().especial_a_cada) == 0 and _especial_rodada != rodada:
		_preparar_especial()
		return
	super(m, do_jogador)


func _preparar_especial() -> void:
	_especial_rodada = rodada
	var el := chefe.elemento_principal()
	if el == "neutro":
		el = String(chefe.elementos[-1])
	desvio_pendente = {"nome": "Fúria de %s" % chefe.nome, "elemento": el,
		"poder": int(info.get("poder_especial", 80)) + (20 if fase > 1 else 0),
		"direcao": DIRECOES[rng.randi_range(0, 3)], "area": true, "tipo": "especial", "anim": "varre"}
	_emitir("⚠ %s prepara %s! Deslize para desviar!" % [chefe.nome, desvio_pendente.nome], "ruim")
	estado = Estado.AGUARDANDO_DESVIO
	especial_preparado.emit(String(desvio_pendente.nome), desvio_pendente.direcao, lider())


func aguardando_desvio() -> bool:
	return estado == Estado.AGUARDANDO_DESVIO


## O Místico do jogador que recebe o anel (e o Foco): o primeiro dos seus de pé.
func lider() -> Mistico:
	var v := vivos(proprios())
	return v[0] if not v.is_empty() else null


## Redução de dano de cada resultado.
static func reducao(resultado: String) -> float:
	var d: Dictionary = Raids.dados().desvio
	return {"perfeito": float(d.reducao_perfeito), "parcial": float(d.reducao_parcial)}.get(resultado, 0.0)


## Classifica o deslize: `erro` = segundos entre o deslize e o encaixe do anel (negativo = cedo).
static func julgar(erro: float, direcao_certa: bool, janela_maior := false) -> String:
	if not direcao_certa:
		return "falhou"
	var d: Dictionary = Raids.dados().desvio
	var meia := (float(d.janela_maior) if janela_maior else float(d.janela_perfeito)) * 0.5
	if absf(erro) <= meia:
		return "perfeito"
	if absf(erro) <= meia + float(d.margem):
		return "parcial"
	return "falhou"


## Aplica o golpe especial com o resultado do desvio e continua a batalha.
func resolver_desvio(resultado: String) -> bool:
	if not aguardando_desvio():
		return false
	var g := desvio_pendente
	desvio_pendente = {}
	estado = Estado.AGUARDANDO_JOGADOR  # _proxima_vez() decide de quem é a vez
	desvios[resultado] = int(desvios.get(resultado, 0)) + 1
	match resultado:
		"perfeito":
			desvios_perfeitos += 1
			perfeitos_seguidos += 1
			_emitir("Perfeito! O time desviou de %s." % g.nome, "bom")
			_premiar_perfeito()
		"parcial":
			perfeitos_seguidos = 0
			_emitir("Desvio! %s pegou de raspão." % g.nome, "bom")
		_:
			perfeitos_seguidos = 0
			_emitir("%s acertou em cheio!" % g.nome, "ruim")
	desvio_resolvido.emit(resultado)
	var esc := 1.0 - reducao(resultado)
	for alvo in vivos(time):
		if chefe.caido():
			break
		_aplicar_golpe(chefe, alvo, g, false, esc)
	var foco := int(Raids.dados().desvio.perfeitos_para_foco)
	if perfeitos_seguidos >= foco and lider():
		perfeitos_seguidos = 0
		lider().buffs.foco = {"turnos": 99, "valor": 0}
		_emitir("%s entra em Foco: o próximo golpe é crítico!" % lider().nome, "bom")
	_proxima_vez()
	return true


## Desvio perfeito também ataca: tira um pedaço do escudo do chefe e dá mana. Sem escudo, o contragolpe vai na vida
## (sem derrubar: o golpe final é sempre das criaturas).
func _premiar_perfeito() -> void:
	var d: Dictionary = Raids.dados().desvio
	mana = mini(mana_max, mana + int(d.perfeito_mana))
	var forca := ceili(escudo_max * float(d.perfeito_escudo))
	if escudo_chefe <= 0:
		var antes := chefe.hp
		chefe.hp = maxi(1, chefe.hp - forca)
		dano_jogador += antes - chefe.hp
		_emitir("O contragolpe tirou %d de %s!" % [antes - chefe.hp, chefe.nome], "bom")
		contragolpe.emit(antes - chefe.hp, chefe.hp)
		_checar_escudo()
		return
	var tira := mini(escudo_chefe, forca)
	escudo_chefe -= tira
	escudo_mudou.emit(escudo_chefe, escudo_max)
	_emitir("O contragolpe rachou o escudo: −%d!" % tira if escudo_chefe > 0 else "O escudo de %s se partiu!" % chefe.nome, "bom")


# ---------------------------------------------------------------- escudo e fases

func _absorver(alvo: Mistico, dano: int) -> int:
	if alvo != chefe or escudo_chefe <= 0:
		return 0
	var a := mini(dano, escudo_chefe)
	escudo_chefe -= a
	escudo_mudou.emit(escudo_chefe, escudo_max)
	if escudo_chefe <= 0:
		_emitir("O escudo de %s se partiu!" % chefe.nome, "bom")
	return a


## Ao cruzar 100%, 60% e 30% da vida, o chefe ergue um escudo novo.
func _checar_escudo() -> void:
	var lim: Array = Raids.dados().escudo.limiares
	var f := float(chefe.hp) / maxf(1.0, float(chefe.hp_max))
	while _limiar < lim.size() and f <= float(lim[_limiar]) + 0.0001 and not chefe.caido():
		_limiar += 1
		escudo_max = roundi(chefe.hp_max * float(Raids.dados().escudo.fracao))
		escudo_chefe = escudo_max
		escudo_mudou.emit(escudo_chefe, escudo_max)
		_emitir("%s ergue um escudo de %d!" % [chefe.nome, escudo_chefe], "ruim")


func _contar_dano(alvo_inimigo: bool, valor: int, _mult: float, _hp: int, _hpm: int) -> void:
	if not alvo_inimigo:
		return
	if ultimo_atac != null and eh_reforco(ultimo_atac):
		dano_aprendizes += valor
	else:
		dano_jogador += valor
	_checar_escudo()


func _verificar() -> bool:
	if chefe.caido() and fase < int(info.get("fases", 1)) and not estado in [Estado.VITORIA, Estado.DERROTA]:
		fase += 1
		chefe.hp = chefe.hp_max
		chefe.atk = roundi(chefe.atk * 1.15)
		chefe.buffs.clear()
		_limiar = 0
		_emitir("%s se ergue de novo, ainda mais forte! Fase %d!" % [chefe.nome, fase], "ruim")
		fase_mudou.emit(fase)
		ultimo_curado = chefe
		hp_mudou.emit(true, chefe.hp_max, chefe.hp, chefe.hp_max)
		_checar_escudo()
		return false
	return super()


## Acabaram as rodadas: a fenda se fecha e a raid falha.
func _fim_por_tempo() -> void:
	_emitir("O tempo acabou! A fenda se fecha e %s escapa." % chefe.nome, "ruim")
	_mudar_estado(Estado.DERROTA)


## Joga sozinho até o fim (testes e simulação). `desvio`: função que devolve o resultado de cada desvio.
func jogar_ate_o_fim(desvio: Callable, max_passos := 2000) -> void:
	var p := 0
	while p < max_passos:
		p += 1
		if aguardando_desvio():
			resolver_desvio(String(desvio.call()))
		elif pode_agir():
			acao_automatica()
		else:
			break
