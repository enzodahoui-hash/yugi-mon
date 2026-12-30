class_name LutaRaid
extends BatalhaGinasio
## A raid (refeita em 28/12, pedido do dono): em tempo real, uma criatura sua por vez contra o chefe gigante. Toque ataca,
## a energia solta o golpe carregado e deslizar desvia tanto do golpe comum quanto do especial, que doem bem menos.
## Todo golpe do chefe tem preparo visível (`bote` e `preparo`) e o dano cai no fim dele, junto com a animação.
## Por cima da luta de ginásio entram: escudo em 100%, 60% e 30% da vida, 2ª fase, os aprendizes atacando sozinhos ao
## lado e os bônus do mago (espíritos e armadura). Números em data/raids.json → "luta". Só regras, sem tela.

class Aliado:
	extends RefCounted
	var l: Lutador
	var info: Dictionary = {}
	var fila: Array = []  # Mistico de reserva
	var t := 1.0
	var dano := 0
	var supremo := false  # posto Mago: o primeiro golpe carregado dele vale o dobro

var chefe: Mistico
var estrelas := 1
var fases := 1
var forca_ajuda := 1.0       # na Raid Lendária vem muita gente e cada golpe deles vale menos
var fase := 1
var escudo := 0.0
var escudo_max := 0.0
var aliados: Array = []      # Aliado, um por aprendiz ou andarilho
var usado_por := {}          # id do aprendiz -> uid da última criatura dele que lutou
var dano_jogador := 0
var dano_aprendizes := 0
var talentos: Dictionary = {}  # Árvore Arcana (Talentos.efeitos_batalha): dano por tipo, afinidade, pele e último fôlego
var golpes_do_chefe := 0     # para as dicas da primeira raid
var _limiar := 0
var _desde_esquiva := 99.0
var _folego_usado := false


func _init(p_time: Array, p_chefe: Mistico, p_info: Dictionary, semente := -1, ajuda: Array = [], p_talentos := {}, energia_inicial := 0.0) -> void:
	talentos = p_talentos
	chefe = p_chefe
	estrelas = int(p_info.get("estrelas", 1))
	fases = int(p_info.get("fases", 1))
	forca_ajuda = float(p_info.get("forca_ajuda", 1.0))
	super(p_time, [{"m": p_chefe, "fator": 1.0, "guarda": {}}], semente)
	restante = tempo_total()
	ini().hp_max = maxf(1.0, p_chefe.hp_max * float(_c.vida_chefe))
	ini().hp = ini().hp_max
	for l in time:  # a mana de começo do mago (Arcano e armadura) vira energia
		l.energia = minf(_teto(), energia_inicial)
	for r in ajuda:  # [Mistico, info, reservas], como em Andarilhos.reforcos_raid
		var a := Aliado.new()
		a.l = _lutador(r[0], 1.0, 1.0)
		a.info = r[1]
		a.supremo = bool(a.info.get("supremo_raid", false))
		a.fila = (r[2] as Array).duplicate()
		a.t = rng.randf_range(0.8, float(_c.aliado_ritmo[1]))
		aliados.append(a)
		usado_por[String(a.info.get("id", ""))] = r[0].uid
	_checar_escudo()


func _numeros() -> Dictionary:
	var c: Dictionary = Ginasios.cfg().batalha.merged(Raids.dados().luta, true)
	if Config.janela_maior():  # acessibilidade: mais tempo no desvio
		c.esquiva_s = float(c.esquiva_s) * 1.4
		c.perfeito_s = float(c.perfeito_s) * 1.4
	return c


func _lutador(m: Mistico, f: float, mult_hp: float) -> Lutador:
	var l := super(m, f, mult_hp)
	l.atk = m.atk_efetivo()
	l.def = maxf(1.0, m.def_efetiva())
	if m != chefe:
		l.hp_max *= 1.0 + float(m.bonus_esp.get("hp", 0.0))
		l.hp = maxf(1.0, l.hp_max * clampf(float(m.hp) / maxf(1.0, m.hp_max), 0.0, 1.0))
	return l


## A Árvore Arcana vale como na luta por turnos: soma no golpe do lado do mago e tira do que o chefe bate com vantagem.
func _dano_com(a: Lutador, d: Lutador, g: Dictionary, poder: float, sorte: float) -> Array:
	if talentos.is_empty():
		return super(a, d, g, poder, sorte)
	var mult := Dados.multiplicador(String(g.elemento), d.m.elementos)
	if a.m != chefe:
		poder *= 1.0 + float(talentos.get("dano_" + String(g.elemento), 0.0)) + (float(talentos.get("afinidade", 0.0)) if mult > 1.0 else 0.0) \
			+ (float(talentos.get("mestre_elementos", 0.0)) if g.elemento in a.m.elementos else 0.0)
	elif mult > 1.0:
		poder *= 1.0 - float(talentos.get("pele_elemental", 0.0))
	return super(a, d, g, poder, sorte)


func _segurar(d: float) -> float:
	if d >= eu().hp and eu().hp > 1.0 and float(talentos.get("ultimo_folego", 0.0)) > 0.0 and not _folego_usado:
		_folego_usado = true
		eventos.append({"tipo": "folego"})
		return eu().hp - 1.0
	return d


func venceu() -> bool:
	return estado == Estado.VITORIA


## Segundos de luta até aqui (recorde).
func segundos() -> int:
	return ceili(tempo_total() - restante)


func tempo_total() -> float:
	return float(_c.tempo_longo if fases > 1 or _longa() else _c.tempo_max)


func _longa() -> bool:
	return chefe.raridade == "mitica"


## Lugar do jogador entre todos que bateram no chefe (1 = quem mais feriu).
func lugar_no_dano() -> int:
	return 1 + aliados.filter(func(a): return a.dano > dano_jogador).size()


## As criaturas do próprio mago.
func proprios() -> Array:
	return time.map(func(l): return l.m)


## Quem caiu fica com 0 de vida até uma poção; quem ficou de pé volta inteiro (Jogador.depois_da_luta).
func guardar_caidas() -> void:
	for l in time:
		if l.caiu():
			l.m.hp = 0


# ================================================================ o tempo

func tick(dt: float) -> void:
	var parado := estado != Estado.LUTANDO or escolha > 0.0
	_desde_esquiva += dt
	super(dt)
	if parado or estado != Estado.LUTANDO or _pausa > 0.0:
		return
	for a in aliados:
		if a.l.caiu():
			continue
		a.t -= dt
		if a.t <= 0.0:
			a.t = rng.randf_range(float(_c.aliado_ritmo[0]), float(_c.aliado_ritmo[1]))
			a.l.energia += float(_c.aliado_energia)
			var forte: bool = a.l.energia >= 100.0
			var g: Dictionary = a.l.carregado if forte else a.l.rapido
			if forte:
				a.l.energia = 0.0
			var r := _dano(a.l, ini(), g, _poder_carregado(g) * (6.0 if a.supremo else 3.0) if forte else float(_c.poder_rapido) * 2.0)
			r[0] = maxf(1.0, roundf(float(r[0]) * forca_ajuda))
			if forte and a.supremo:
				a.supremo = false
				eventos.append({"tipo": "supremo", "a": a})
			_ferir_chefe(r, forte, g, a)
			if estado != Estado.LUTANDO or _pausa > 0.0:
				return


func esquivar(lado := 1) -> bool:
	var antes := _esquiva
	var ok := super(lado)
	if ok and _esquiva > antes:
		_desde_esquiva = 0.0
	return ok


func _golpe_da_guarda(forte: bool) -> void:
	golpes_do_chefe += 1
	# perfeito: deslizou bem na hora do especial
	var perfeito := forte and _esquiva > 0.0 and _desde_esquiva <= float(_c.perfeito_s)
	var antes := desvios_perfeitos
	var energia := eu().energia
	var eu_antes := eu()
	super(forte)
	if forte and desvios_perfeitos > antes and not perfeito:  # desviou, mas cedo: menos dano, sem prêmio
		desvios_perfeitos = antes
		eu_antes.energia = minf(_teto(), energia + float(_c.energia_sofrer))
	if perfeito:
		eventos.append({"tipo": "perfeito"})
		_contragolpe()
	for a in aliados:  # o especial pega todo mundo; o golpe comum só espirra em quem está ao lado
		if a.l.caiu() or not (forte or rng.randf() < float(_c.aliado_alvo)):
			continue
		var r := _dano(ini(), a.l, ini().carregado if forte else ini().rapido, _poder_carregado(ini().carregado) * float(_c.ini_mult_carregado) if forte else float(_c.ini_poder_rapido))
		a.l.hp = maxf(0.0, a.l.hp - float(r[0]) * (0.3 if rng.randf() < 0.5 else 1.0))
		eventos.append({"tipo": "aliado_ferido", "a": a, "forte": forte})
		if a.l.caiu():
			_reserva(a)


func _reserva(a: Aliado) -> void:
	eventos.append({"tipo": "aliado_caiu", "a": a})
	if a.fila.is_empty():
		return
	var m: Mistico = a.fila.pop_front()
	a.l = _lutador(m, 1.0, 1.0)
	a.t = 1.6
	usado_por[String(a.info.get("id", ""))] = m.uid
	eventos.append({"tipo": "aliado_entrou", "a": a})


## Desvio perfeito também ataca: racha o escudo ou fere o chefe, sem derrubar (proposta R1).
func _contragolpe() -> void:
	var forca := ini().hp_max * float(_c.contragolpe)
	if escudo > 0.0:
		escudo = maxf(0.0, escudo - forca)
		eventos.append({"tipo": "escudo", "quebrou": escudo <= 0.0})
		return
	var tira := minf(forca, ini().hp - 1.0)
	ini().hp -= tira
	dano_jogador += int(tira)
	_checar_escudo()


func _ferir_guarda(r: Array, forte: bool) -> void:
	_ferir_chefe(r, forte, eu().carregado if forte else eu().rapido, null)


func _ferir_chefe(r: Array, forte: bool, g: Dictionary, a: Aliado) -> void:
	var l := ini()
	var d := minf(float(r[0]), escudo + l.hp)
	if a:
		dano_aprendizes += int(d)
		a.dano += int(d)
	else:
		dano_jogador += int(d)
		l.energia = minf(100.0, l.energia + float(_c.ini_energia_sofrer) * (4.0 if forte else 1.0))
	var no_escudo := minf(escudo, d)
	if escudo > 0.0:
		escudo -= no_escudo
		if escudo <= 0.0:
			eventos.append({"tipo": "escudo", "quebrou": true})
	l.hp = maxf(0.0, l.hp - (d - no_escudo))
	eventos.append({"tipo": "dano", "em": "ini", "dano": int(d), "mult": r[1], "forte": forte, "esquivou": false, "golpe": g, "aliado": a, "escudo": no_escudo > 0.0})
	if not l.caiu():
		_checar_escudo()
		return
	ini_preparo = -1.0
	_ini_bote = false
	_ini_segura = -1.0
	if fase < fases:
		fase += 1
		l.hp = l.hp_max
		l.atk *= 1.15
		l.energia = 0.0
		_limiar = 0
		_pausa = 1.6
		_ini_t = 1.4
		eventos.append({"tipo": "fase", "n": fase})
		_checar_escudo()
		return
	caidas.append(l.guarda)
	eventos.append({"tipo": "caiu", "quem": "ini", "i": 0})
	_acabar(true)


func _checar_escudo() -> void:
	var lim: Array = Raids.dados().escudo.limiares
	while _limiar < lim.size() and ini().hp / ini().hp_max <= float(lim[_limiar]) + 0.0001:
		_limiar += 1
		escudo_max = roundf(ini().hp_max * float(Raids.dados().escudo.fracao))
		escudo = escudo_max
		eventos.append({"tipo": "escudo", "quebrou": false})


# ================================================================ previsão (RaidChance)

## Joga até o fim sem tela: bate sem parar e desvia de cada golpe comum e de cada especial com essas chances. Para medir.
func jogar_sozinha(desvia_comum: float, desvia_especial: float, r: RandomNumberGenerator) -> void:
	var vai := false
	while estado == Estado.LUTANDO:
		tocar()
		if pode_carregar() and ini_preparo < 0.0:
			carregar()
		for e in eventos:
			if e.tipo == "bote":
				vai = r.randf() < desvia_comum
			elif e.tipo == "preparo":
				vai = r.randf() < desvia_especial
		eventos.clear()
		if vai and ((_ini_bote and _ini_t < 0.25) or (ini_preparo > 0.0 and ini_preparo < 0.3)):
			esquivar(1)
			vai = false
		tick(0.05)


## Dano que o grupo deve dar até cair ÷ vida do chefe com escudos e fases, sem sorteio nenhum.
func previsto() -> float:
	var c := _c
	var por_carga := 100.0 / float(c.energia_rapido)
	var ajuda := 0.0
	for a in aliados:
		var n := 100.0 / float(c.aliado_energia)
		var ritmo := (float(c.aliado_ritmo[0]) + float(c.aliado_ritmo[1])) / 2.0
		ajuda += (n * _media(a.l, ini(), a.l.rapido, float(c.poder_rapido) * 2.0) + _media(a.l, ini(), a.l.carregado, _poder_carregado(a.l.carregado) * 3.0)) / ((n + 1.0) * ritmo) * forca_ajuda
	var golpes := 100.0 / float(c.ini_energia)  # comuns entre um especial e outro
	var ciclo := (golpes + 1.0) * (float(c.ini_ritmo[0]) + float(c.ini_ritmo[1])) / 2.0 + float(c.ini_preparo_s[0])
	var dano := 0.0
	var tempo := 0.0
	for l in time:
		var bate := (por_carga * _media(l, ini(), l.rapido, float(c.poder_rapido)) + _media(l, ini(), l.carregado, _poder_carregado(l.carregado) * 3.0)) \
			/ (por_carga * float(c.rapido_s) + float(c.carregado_s))
		var apanha := (golpes * _media(ini(), l, ini().rapido, float(c.ini_poder_rapido)) * (1.0 - 0.33 * float(c.esquiva_reduz)) \
			+ _media(ini(), l, ini().carregado, _poder_carregado(ini().carregado) * float(c.ini_mult_carregado)) * (1.0 - 0.5 * float(c.esquiva_reduz_forte))) / ciclo
		var vive := minf(l.hp / maxf(1.0, apanha), tempo_total() - tempo)
		tempo += vive
		dano += vive * bate
	dano += ajuda * tempo * 0.8  # eles também caem
	var esc: Dictionary = Raids.dados().escudo
	return dano / (ini().hp_max * fases * (1.0 + float(esc.fracao) * esc.limiares.size()))

