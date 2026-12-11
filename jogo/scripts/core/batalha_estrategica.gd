class_name BatalhaEstrategica
extends Batalha
## Batalha estratégica (magos, rivais, provas, chefes e modos de jogo). O encontro selvagem
## com captura continua sendo a Batalha clássica.
##
## Cada lado tem uma grade 3x3: coluna 0 = frente, 1 = meio, 2 = trás; linha 0 a 2.
## Todos agem uma vez por rodada, na ordem da velocidade. Golpes corpo a corpo só alcançam a
## coluna ocupada mais à frente do outro lado; golpes à distância alcançam qualquer um.
## Frente: +10% no dano corpo a corpo. Trás: −10% de dano recebido. Mover gasta a ação.
## Todas as mecânicas de golpe (estados, carga, recuo, dreno…) vêm da Batalha clássica.

const FRENTE := 0
const MEIO := 1
const TRAS := 2
const TIPOS_CORPO := ["corpo", "sequencia"]

signal vez_mudou(m: Mistico)
signal rodada_mudou(n: int)
signal moveu(m: Mistico, de: Vector2i, para: Vector2i)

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


func _init(p_time: Array[Mistico], p_inimigos: Array[Mistico], p_modo: Dictionary = {}, semente := -1) -> void:
	super(p_time, p_inimigos[0], [], semente)
	inimigos = p_inimigos
	modo = p_modo
	max_rodadas = int(modo.get("max_rodadas", 15))
	formacao_padrao(time)
	formacao_padrao(inimigos)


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
	var f := 1.0
	if casa.has(atac) and casa[atac].x == FRENTE and String(g.get("tipo", "")) in TIPOS_CORPO:
		f *= 1.1
	if casa.has(alvo) and casa[alvo].x == TRAS:
		f *= 0.9
	return f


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
	_nova_rodada()


func _nova_rodada() -> void:
	if max_rodadas > 0 and rodada >= max_rodadas:
		_fim_por_tempo()
		return
	rodada += 1
	turno = rodada
	if rodada > 1:
		if _efeitos_de_turno():
			return
		for m in time + inimigos:
			m.passar_turno_buffs()
	mana = mini(mana_max, mana + mana_por_turno)
	carta_usada_no_turno = false
	ordem = vivos(time + inimigos)
	var sorteio := {}
	for m in ordem:
		sorteio[m] = rng.randf()
	ordem.sort_custom(func(a: Mistico, b: Mistico) -> bool:
		var va := a.vel + (1000 if a.buffs.has("primeiro") else 0)
		var vb := b.vel + (1000 if b.buffs.has("primeiro") else 0)
		return va > vb if va != vb else sorteio[a] > sorteio[b])
	ordem_rodada = ordem.duplicate()
	rodada_mudou.emit(rodada)
	_emitir("— Rodada %d —" % rodada, "sistema")
	_proxima_vez()


## Passa a vez para o próximo vivo. A IA age sozinha; o jogador recebe AGUARDANDO_JOGADOR.
func _proxima_vez() -> void:
	while true:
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
		if _perde_acao(m):
			continue
		if _eh_ini(m):
			_acao_ia(m, false)
			continue
		ativo = time.find(m)
		_mudar_estado(Estado.AGUARDANDO_JOGADOR)
		return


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
	elif not golpe_pronto(a, gid):
		return false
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


## Move o Místico da vez para outra casa do próprio lado (troca com quem estiver lá). Gasta a ação.
func jogador_mover(para: Vector2i) -> bool:
	if not pode_agir() or para.x < 0 or para.x > 2 or para.y < 0 or para.y > 2:
		return false
	var de: Vector2i = casa[atual]
	if de == para:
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


## IA: escolhe golpe e alvo pelo dano esperado (prefere derrubar alguém), com um pouco de variação.
func _acao_ia(m: Mistico, do_jogador: bool) -> void:
	if m.buffs.has("carga"):
		var gc := String(m.buffs.carga.golpe)
		var alvos_c := alvos_validos(m, gc)
		if not alvos_c.is_empty():
			_usar_golpe(m, _melhor_alvo(m, gc, alvos_c), gc, do_jogador)
		return
	var opcoes: Array = []
	for gid in m.golpes:
		if not golpe_pronto(m, gid):
			continue
		var g: Dictionary = Dados.golpes[gid]
		for alvo in alvos_validos(m, gid):
			var d := float(dano_estimado(m, alvo, gid)) * float(g.get("precisao", 1.0)) * (0.6 if g.get("carga", false) else 1.0)
			if d >= alvo.hp:
				d *= 1.5
			opcoes.append({"g": gid, "a": alvo, "v": d})
	if opcoes.is_empty():
		_emitir("%s não alcança ninguém e espera." % m.nome, "info")
		return
	opcoes.sort_custom(func(x, y): return x.v > y.v)
	var escolha: Dictionary = opcoes[0]
	if opcoes.size() > 1 and rng.randf() < 0.2:
		escolha = opcoes[1]
	_usar_golpe(m, escolha.a, escolha.g, do_jogador)


func _melhor_alvo(m: Mistico, gid: String, alvos: Array[Mistico]) -> Mistico:
	var melhor: Mistico = alvos[0]
	var v := -1.0
	for a in alvos:
		var d := float(dano_estimado(m, a, gid)) * (1.5 if dano_estimado(m, a, gid) >= a.hp else 1.0)
		if d > v:
			v = d
			melhor = a
	return melhor


func _efeitos_de_turno() -> bool:
	for m in time + inimigos:
		if m.caido():
			continue
		for k in ["queimadura", "veneno"]:
			if m.buffs.has(k):
				var d := maxi(1, roundi(m.hp_max * float(m.buffs[k].valor)))
				m.hp = maxi(0, m.hp - d)
				ultimo_golpe = {"tique": true}
				ultimo_alvo = m
				golpe_elemento.emit("fogo" if k == "queimadura" else "pantano", _eh_ini(m))
				golpe_acertou.emit(_eh_ini(m), d, 1.0, m.hp, m.hp_max)
				_emitir("%s %s e perdeu %d HP." % [m.nome, "queima" if k == "queimadura" else "sofre com o veneno", d], "bom" if _eh_ini(m) else "ruim")
		if m.buffs.has("regen") and not m.caido():
			_curar(m, roundi(m.hp_max * float(m.buffs.regen.valor)), "A maré envolve %s" % m.nome)
	return _verificar()


func _verificar() -> bool:
	if estado in [Estado.VITORIA, Estado.DERROTA]:
		return true
	if vivos(inimigos).is_empty():
		_emitir("Vitória! O time de %s caiu." % nome_adversario, "bom")
		_mudar_estado(Estado.VITORIA)
		return true
	if vivos(time).is_empty():
		_emitir("Todos os seus Místicos caíram.", "ruim")
		_mudar_estado(Estado.DERROTA)
		return true
	return false


## Acabaram as rodadas: vence quem tiver mais vida (em proporção).
func _fim_por_tempo() -> void:
	var f := func(lado: Array[Mistico]) -> float:
		var s := 0.0
		for m in lado:
			s += float(m.hp) / maxf(1.0, float(m.hp_max))
		return s / maxf(1.0, float(lado.size()))
	var nos: float = f.call(time)
	var eles: float = f.call(inimigos)
	_emitir("Fim das %d rodadas! Vida restante: você %d%%, %s %d%%." % [max_rodadas, roundi(nos * 100), nome_adversario, roundi(eles * 100)], "sistema")
	_mudar_estado(Estado.VITORIA if nos > eles else Estado.DERROTA)
