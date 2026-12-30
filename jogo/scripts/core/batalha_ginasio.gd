class_name BatalhaGinasio
extends RefCounted
## Luta de ginásio em tempo real, um contra um: tocar dá o golpe rápido e enche a energia, a energia solta o golpe
## carregado. A guardiã bate sem parar, quase no seu ritmo, e a energia dela também enche: aí ela para, se encolhe (o preparo,
## sem nenhum aviso escrito) e solta o carregado. Esquivar na hora certa faz esse golpe errar. Vence quem derrubar todas antes do tempo.
## Só regras: a tela chama `tick(dt)` e as ações, e lê o que aconteceu em `eventos` (e limpa).
## Números em data/ginasios.json ("batalha"). Tipos e afinidade são os mesmos das outras batalhas.

class Lutador:
	extends RefCounted
	var m: Mistico
	var hp := 1.0
	var hp_max := 1.0
	var atk := 1.0
	var def := 1.0
	var energia := 0.0
	var guarda: Dictionary = {}  # só nas guardiãs
	var rapido: Dictionary = {}
	var carregado: Dictionary = {}

	func caiu() -> bool:
		return hp <= 0.0

enum Estado { LUTANDO, VITORIA, DERROTA }

var time: Array[Lutador] = []
var guardas: Array[Lutador] = []
var atual := 0
var ini_atual := 0
var estado := Estado.LUTANDO
var restante := 240.0
var eventos: Array = []
var caidas: Array = []  # guardiãs derrotadas (os dicionários da torre)
var rng := RandomNumberGenerator.new()
var esquivas := 0
var entraram: Array = []  # criaturas do jogador que estiveram em campo (só elas ganham a vitória do nível 40+)

var _c: Dictionary
var _ocupado := 0.0       # não pode agir
var _carga := -1.0        # golpe carregado do jogador saindo
var _quer_carga := false  # pedido no meio de um golpe rápido: sai assim que der
var _esquiva := 0.0       # janela em que o dano quase não passa
var _espera_esquiva := 0.0
var _quer_esquiva := 0    # deslize guardado: -1 ou 1
var _pausa := 0.8         # troca de guardiã / de criatura
var _ini_t := 1.6         # até o próximo golpe rápido da guardiã
var ini_preparo := -1.0   # > 0: ela se encolhe e o golpe carregado cai em X s
var ini_preparo_total := 1.0
var _ini_bote := false    # o golpe rápido dela já saiu e cai quando _ini_t zerar: a tela mostra o movimento antes do dano
var _ini_segura := -1.0   # energia cheia: quantos golpes rápidos ela ainda dá antes de preparar
var desvios_perfeitos := 0
var escolha := -1.0       # > 0: a sua caiu e o mago tem X s para mandar outra (a luta espera)


func _init(p_time: Array, p_guardas: Array, semente := -1) -> void:
	_c = _numeros()
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	restante = float(_c.tempo_max)
	for m in p_time:
		time.append(_lutador(m, 1.0, 1.0))
	if not time.is_empty():
		entraram.append(time[0].m)
	for g in p_guardas:  # [{m, fator, guarda}]
		var l := _lutador(g.m, float(g.fator), float(_c.ini_hp))
		l.guarda = g.get("guarda", {})
		l.energia = float(_c.ini_energia_inicio)
		guardas.append(l)


## Os números da luta; a raid (core/luta_raid.gd) troca alguns.
func _numeros() -> Dictionary:
	return Ginasios.cfg().batalha


## `f` é quanto sobra do PM pelo ânimo: o PM é ataque × √defesa × √vida, então cada atributo leva a raiz de f.
func _lutador(m: Mistico, f: float, mult_hp: float) -> Lutador:
	var l := Lutador.new()
	var r := sqrt(f)
	l.m = m
	l.hp_max = maxf(1.0, m.hp_max * r * mult_hp)
	l.hp = l.hp_max
	l.atk = m.atk * r
	l.def = maxf(1.0, m.def * r)
	var gs := golpes_de(m)
	l.rapido = gs[0]
	l.carregado = gs[1]
	return l


## [rápido, carregado]: entre os golpes que ela sabe, o de dano mais fraco e o mais forte.
static func golpes_de(m: Mistico) -> Array:
	var gs: Array = []
	for id in m.golpes:
		var g: Dictionary = Dados.golpes.get(id, {})
		if float(g.get("poder", 0)) > 0.0:
			gs.append(g)
	if gs.is_empty():
		gs.append(Dados.golpes.investida)
	gs.sort_custom(func(a, b): return float(a.poder) < float(b.poder))
	return [gs[0], gs[-1]]


func eu() -> Lutador:
	return time[atual]


func ini() -> Lutador:
	return guardas[ini_atual]


func vivos() -> int:
	return time.filter(func(l): return not l.caiu()).size()


func _dano(a: Lutador, d: Lutador, g: Dictionary, poder: float) -> Array:
	return _dano_com(a, d, g, poder, rng.randf_range(0.92, 1.08))


func _dano_com(a: Lutador, d: Lutador, g: Dictionary, poder: float, sorte: float) -> Array:
	var mult := Dados.multiplicador(String(g.elemento), d.m.elementos)
	var stab := 1.2 if g.elemento in a.m.elementos else 1.0
	var nivel := Mistico.fator(a.m.especie_id, a.m.nivel)  # a vida cresce com o nível: o dano acompanha, e a luta dura igual do 5 ao 50
	return [maxf(1.0, roundf(poder * nivel * (a.atk / d.def) * mult * stab * sorte * float(_c.mult_dano))), mult]


## O golpe sem sorteio, para as contas de antes da luta (time ideal, chance da raid).
func _media(a: Lutador, d: Lutador, g: Dictionary, poder: float) -> float:
	return float(_dano_com(a, d, g, poder, 1.0)[0])


func _poder_carregado(g: Dictionary) -> float:
	return clampf(float(g.poder), float(_c.carregado_min), float(_c.carregado_max))


# ================================================================ ações do jogador

func livre() -> bool:
	return estado == Estado.LUTANDO and escolha <= 0.0 and _pausa <= 0.0 and _ocupado <= 0.0 and _carga < 0.0 and not eu().caiu()


func tocar() -> bool:
	if not livre() or _quer_carga:
		return false
	_ocupado = float(_c.rapido_s)
	var r := _dano(eu(), ini(), eu().rapido, float(_c.poder_rapido))
	eu().energia = minf(_teto(), eu().energia + float(_c.energia_rapido))
	_ferir_guarda(r, false)
	return true


## O jogador guarda até `cargas_max` golpes carregados (pedido do dono, 24/12); a guardiã, só um.
func _teto() -> float:
	return 100.0 * float(_c.cargas_max)


## Golpes carregados guardados na criatura em campo.
func cargas() -> int:
	return int(eu().energia / 100.0)


func pode_carregar() -> bool:
	return eu().energia >= 100.0 and not eu().caiu()


func carregar() -> bool:
	if estado != Estado.LUTANDO or not pode_carregar():
		return false
	if not livre():  # no meio de outro golpe, até de outro carregado: sai logo atrás
		_quer_carga = true
		return true
	_quer_carga = false
	eu().energia -= 100.0
	_carga = float(_c.carregado_s)
	eventos.append({"tipo": "carregando", "golpe": eu().carregado})
	return true


## Esquivar vale para qualquer lado. Só não dá no meio do próprio golpe carregado. Pedido um tiquinho antes da hora
## (`esquiva_fila` s) fica guardado e sai assim que der: o deslize nunca se perde.
func esquivar(lado := 1) -> bool:
	if estado == Estado.LUTANDO and _espera_esquiva > 0.0 and _espera_esquiva <= float(_c.esquiva_fila) and _carga < 0.0 and not eu().caiu():
		_quer_esquiva = lado
		return true
	if estado != Estado.LUTANDO or _espera_esquiva > 0.0 or _carga >= 0.0 or eu().caiu():
		return false
	_esquiva = float(_c.esquiva_s)
	_espera_esquiva = float(_c.esquiva_espera)
	_ocupado = maxf(_ocupado, 0.3)
	eventos.append({"tipo": "esquiva", "lado": lado})
	return true


## Quem está em campo só sai quando cai (pedido do dono, 24/12). Aí o mago escolhe a próxima.
func pode_trocar(i: int) -> bool:
	return estado == Estado.LUTANDO and escolha > 0.0 and i >= 0 and i < time.size() and not time[i].caiu()


func trocar(i: int) -> bool:
	if not pode_trocar(i):
		return false
	escolha = -1.0
	atual = i
	_entrou()
	_pausa = float(_c.troca_s)  # a entrada: ninguém bate até ela pisar na arena
	_ini_t = maxf(_ini_t, 0.6)
	eventos.append({"tipo": "troca", "i": i})
	return true


func _entrou() -> void:
	if not eu().m in entraram:
		entraram.append(eu().m)


func desistir() -> void:
	if estado == Estado.LUTANDO:
		_acabar(false)


# ================================================================ o tempo

func tick(dt: float) -> void:
	if estado != Estado.LUTANDO:
		return
	if escolha > 0.0:  # a luta e o relógio param; quem demora demais recebe a próxima da fila
		escolha -= dt
		if escolha <= 0.0:
			escolha = 0.001
			trocar(_proxima())
		return
	restante -= dt
	_espera_esquiva = maxf(0.0, _espera_esquiva - dt)
	if restante <= 0.0:
		restante = 0.0
		eventos.append({"tipo": "tempo"})
		_acabar(false)
		return
	if _pausa > 0.0:
		_pausa -= dt
		return
	_ocupado = maxf(0.0, _ocupado - dt)
	if _quer_esquiva != 0 and _espera_esquiva <= 0.0:
		var lado := _quer_esquiva
		_quer_esquiva = 0
		esquivar(lado)
	if _quer_carga and livre():
		carregar()
	if _carga >= 0.0:
		_carga -= dt
		if _carga < 0.0:
			_carga = -1.0
			_ferir_guarda(_dano(eu(), ini(), eu().carregado, _poder_carregado(eu().carregado) * 3.0), true)
			if estado != Estado.LUTANDO or _pausa > 0.0:
				return
	if ini_preparo > 0.0:
		ini_preparo -= dt
		if ini_preparo <= 0.0:
			_golpe_da_guarda(true)
	else:
		_ini_t -= dt
		if not _ini_bote and _ini_t <= float(_c.ini_bote_s) and not _vai_preparar():
			_ini_bote = true
			_ini_t = maxf(_ini_t, float(_c.ini_bote_min_s))
			eventos.append({"tipo": "bote", "s": _ini_t, "golpe": ini().rapido})
		if _ini_t <= 0.0:
			if not _ini_bote:
				_ini_segura = -1.0
				ini_preparo_total = rng.randf_range(float(_c.ini_preparo_s[0]), float(_c.ini_preparo_s[1]))
				ini_preparo = ini_preparo_total
				eventos.append({"tipo": "preparo", "s": ini_preparo_total, "golpe": ini().carregado})
			else:
				_ini_bote = false
				_ini_segura = maxf(-1.0, _ini_segura - 1.0) if _ini_segura > 0.0 else _ini_segura
				_golpe_da_guarda(false)
	_esquiva = maxf(0.0, _esquiva - dt)


## Com a energia cheia ela ainda dá de 0 a `ini_segura_max` golpes rápidos: não dá para contar, só olhando.
func _vai_preparar() -> bool:
	if ini().energia < 100.0:
		return false
	if _ini_segura < 0.0:
		_ini_segura = rng.randi_range(0, int(_c.ini_segura_max))
	return _ini_segura <= 0.0


func _golpe_da_guarda(forte: bool) -> void:
	ini_preparo = -1.0
	_ini_t = rng.randf_range(float(_c.ini_ritmo[0]), float(_c.ini_ritmo[1]))
	var l := ini()
	var g: Dictionary = l.carregado if forte else l.rapido
	var r := _dano(l, eu(), g, _poder_carregado(g) * float(_c.ini_mult_carregado) if forte else float(_c.ini_poder_rapido))
	var esquivou := _esquiva > 0.0
	if esquivou:
		var tira := float(_c.esquiva_reduz_forte if forte else _c.esquiva_reduz)
		r[0] = 0.0 if tira >= 1.0 else maxf(1.0, roundf(float(r[0]) * (1.0 - tira)))
		esquivas += 1
		if forte:  # o carregado passou no vazio: metade da energia de presente
			desvios_perfeitos += 1
			eu().energia = minf(_teto(), eu().energia + float(_c.energia_desvio))
	l.energia = 0.0 if forte else minf(100.0, l.energia + float(_c.ini_energia))
	eu().hp = maxf(0.0, eu().hp - _segurar(float(r[0])))
	eu().energia = minf(_teto(), eu().energia + float(_c.energia_sofrer))
	eventos.append({"tipo": "dano", "em": "eu", "dano": int(r[0]), "mult": r[1], "forte": forte, "esquivou": esquivou, "golpe": g})
	if eu().caiu():
		_quer_esquiva = 0
		_carga = -1.0
		_quer_carga = false
		eventos.append({"tipo": "caiu", "quem": "eu", "i": atual})
		if vivos() == 0:
			_acabar(false)
			return
		escolha = float(_c.escolha_s)
		eventos.append({"tipo": "escolha"})
		if vivos() == 1:  # só sobrou uma: não há o que escolher
			trocar(_proxima())


## Dano que chega mesmo na criatura em campo (a raid tem o Último Fôlego da Árvore Arcana).
func _segurar(d: float) -> float:
	return d


func _proxima() -> int:
	for i in time.size():
		var k := (atual + 1 + i) % time.size()
		if not time[k].caiu():
			return k
	return atual


func _ferir_guarda(r: Array, forte: bool) -> void:
	var l := ini()
	l.hp = maxf(0.0, l.hp - float(r[0]))
	l.energia = minf(100.0, l.energia + float(_c.ini_energia_sofrer) * (4.0 if forte else 1.0))
	eventos.append({"tipo": "dano", "em": "ini", "dano": int(r[0]), "mult": r[1], "forte": forte, "esquivou": false, "golpe": eu().carregado if forte else eu().rapido})
	if not l.caiu():
		return
	caidas.append(l.guarda)
	ini_preparo = -1.0
	_ini_bote = false
	_ini_segura = -1.0
	eventos.append({"tipo": "caiu", "quem": "ini", "i": ini_atual})
	if ini_atual + 1 >= guardas.size():
		_acabar(true)
		return
	ini_atual += 1
	_pausa = 1.0
	_ini_t = 0.8
	eventos.append({"tipo": "proxima", "i": ini_atual})


func _acabar(venceu: bool) -> void:
	estado = Estado.VITORIA if venceu else Estado.DERROTA
	eventos.append({"tipo": "fim", "venceu": venceu})
