class_name MoveisVivos
extends RefCounted
## Móveis com função (Fase O, seção 4): Lareira, Banheira, Caixa de Música, Piano, Mesa de Duelo, Aquário, Poleiro,
## Relógio Arcano. Aqui ficam só as regras; a tela é ui/moveis_ui.gd. Save: dentro de Jogador.casa (`uso_dia`,
## `descanso_ate`, `musica`), tudo com valor padrão.

const DESCANSO_S := 3600        # o calor da lareira dura 1 hora de relógio
const DESCANSO_XP := 0.05
const AMIZADE_BANHO := 10       # por criatura do time, uma vez por dia
const AMIZADE_NINAR := 15       # companheiro e pet, uma vez por dia
const DUELO_ACO := 150
const DUELO_ITENS := [["tesouro_prata", 1], ["selo_prata", 3]]
const MUSICAS := [["", "A de sempre", "A música da sua casa"], ["casa_valsa", "Valsa da Sala", "Leve, para receber visitas"],
	["casa_noturno", "Noturno da Lareira", "Lenta, para o fim do dia"], ["casa_ragtime", "Dedos Saltitantes", "Alegre e apressada"]]


# ================================================================ uma vez por dia

static func _usos(j: Jogador) -> Dictionary:
	var c := Casa.estado(j)
	if not c.has("uso_dia"):
		c["uso_dia"] = {}
	return c.uso_dia


static func disponivel(j: Jogador, chave: String, t := -1) -> bool:
	return Rotina.dia(Rotina.agora() if t < 0 else t) > int(_usos(j).get(chave, -1))


## Marca o uso de hoje. Voltar o relógio não libera de novo (guarda o dia mais novo).
static func usar(j: Jogador, chave: String, t := -1) -> bool:
	if not disponivel(j, chave, t):
		return false
	_usos(j)[chave] = Rotina.dia(Rotina.agora() if t < 0 else t)
	return true


# ================================================================ lareira, banheira e caixa de música

static func descansar(j: Jogador, t := -1) -> void:
	Casa.estado(j)["descanso_ate"] = (Rotina.agora() if t < 0 else t) + DESCANSO_S


static func descanso_s(j: Jogador, t := -1) -> int:
	var falta := int(Casa.estado(j).get("descanso_ate", 0)) - (Rotina.agora() if t < 0 else t)
	return falta if falta > 0 and falta <= DESCANSO_S else 0  # relógio atrasado não estica o descanso


## Multiplicador de XP das criaturas pelo descanso na lareira.
static func mult_xp(j: Jogador, t := -1) -> float:
	return 1.0 + (DESCANSO_XP if descanso_s(j, t) > 0 else 0.0)


## Cura o time sempre; a amizade do time cresce uma vez por dia. Devolve quantas criaturas ganharam amizade.
static func banho(j: Jogador, t := -1) -> int:
	j.curar_time()
	if not usar(j, "banho", t):
		return 0
	for mi in j.time():
		Companheiro.ganhar(j, mi.uid, AMIZADE_BANHO)
	return j.time().size()


## A canção de ninar: companheiro e pet ganham amizade uma vez por dia. Devolve os nomes de quem ouviu.
static func ninar(j: Jogador, t := -1) -> Array:
	var quem: Array = []
	for mi in [Companheiro.atual(j), Lar.pet(j)]:
		if mi != null and not mi in quem:
			quem.append(mi)
	if quem.is_empty() or not usar(j, "ninar", t):
		return []
	for mi in quem:
		Companheiro.ganhar(j, mi.uid, AMIZADE_NINAR)
	return quem.map(func(x): return x.nome_exibido())


# ================================================================ piano

static func musica(j: Jogador) -> String:
	var m := String(Casa.estado(j).get("musica", ""))
	return m if MUSICAS.any(func(x): return x[0] == m) else ""


static func escolher_musica(j: Jogador, id: String) -> void:
	Casa.estado(j)["musica"] = id


# ================================================================ criaturas à mostra

## Até `n` criaturas suas desse elemento: favoritas primeiro, depois as mais fortes, sem repetir a espécie.
static func criaturas(j: Jogador, elemento: String, n: int) -> Array:
	var l: Array = j.estabulo.filter(func(x): return elemento in x.elementos)
	l.sort_custom(func(a, b):
		if a.favorito != b.favorito:
			return a.favorito
		return a.pm() > b.pm() if a.pm() != b.pm() else a.uid < b.uid)
	var r: Array = []
	var especies := {}
	for x in l:
		if r.size() < n and not especies.has(x.especie_id):
			especies[x.especie_id] = true
			r.append(x)
	return r


# ================================================================ mesa de duelo

## O time que a mesa conjura hoje: 3 espécies de elementos diferentes, as mesmas o dia todo, já na forma do nível.
static func time_da_mesa(nivel: int, t := -1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9173 + Rotina.dia(Rotina.agora() if t < 0 else t) * 31
	var els := Dados.ELEMENTOS_REINO.duplicate()
	for i in range(els.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = els[i]
		els[i] = els[k]
		els[k] = x
	var r: Array = []
	for el in els.slice(0, 3):
		var ops: Array = Dados.especies.keys().filter(func(id):
			var e: Dictionary = Dados.especies[id]
			return el in e.elementos and String(e.raridade) in ["comum", "incomum", "rara"] and not e.has("festa") \
				and String(e.get("classe", "")) != "lutador" and Progressao.especie_base(id) == id)
		ops.sort()
		if not ops.is_empty():
			r.append(forma_no_nivel(String(ops[rng.randi_range(0, ops.size() - 1)]), nivel))
	return r


## A forma que a espécie teria nesse nível, seguindo a evolução natural dela.
static func forma_no_nivel(especie: String, nivel: int) -> String:
	var id := especie
	for i in 3:
		var ev = Dados.especies[id].get("evolucao")
		if not ev is Dictionary or not Dados.especies.has(String(ev.get("para", ""))) or nivel < int(ev.get("nivel", 999)):
			break
		id = String(ev.para)
	return id


## Prêmio da primeira vitória do dia na mesa. Devolve [] se já ganhou hoje.
static func premio_mesa(j: Jogador, t := -1) -> Array:
	if not usar(j, "mesa_duelo", t):
		return []
	var itens: Array = DUELO_ITENS.duplicate(true)
	itens.append(["aco_negro", DUELO_ACO])
	for it in itens:
		Rotina.dar(j, String(it[0]), int(it[1]))
	return itens


# ================================================================ Relógio Arcano

## O que está pronto agora, para o jogador não precisar abrir tela por tela: [{icone, titulo, texto, pronto}].
static func agenda(j: Jogador, t := -1) -> Array:
	var ag := Rotina.agora() if t < 0 else t
	var r: Array = []
	var pd := Rotina.presente_disponivel(j, ag)
	r.append({"icone": "calendario_rotina", "titulo": "Presente do dia", "texto": "Pegue na Rotina [Y]" if pd else "Já pegou. O próximo vem à meia-noite", "pronto": pd})
	var feitos := Rotina.feitos(j, ag)
	var total := Rotina.desafios(j, ag).size()
	r.append({"icone": "pergaminho", "titulo": "Desafios do dia", "texto": "%d de %d completos" % [feitos, total], "pronto": feitos < total})
	var vd := Rotina.vitoria_disponivel(j, ag)
	r.append({"icone": "chama_sequencia", "titulo": "Primeira vitória do dia", "texto": "A próxima vitória dá prêmio" if vd else "Prêmio de hoje já ganho", "pronto": vd})
	if Festas.ativa() != "":
		var pf := Festas.presente_disponivel(j)
		r.append({"icone": "floco_estrela", "titulo": String(Festas.info().nome), "texto": "Presente do dia com a Nívea, na praça" if pf else "Presente de hoje já aberto", "pronto": pf})
	if Eventos.carta_disponivel(j):
		r.append({"icone": "carta_semana", "titulo": "Carta da semana", "texto": "O Pregoeiro está com ela, na praça", "pronto": true})
	if j.nivel >= int(Raids.dados().nivel_min):
		var rg := Raids.gratis_disponivel(j)
		r.append({"icone": "ev_fendas", "titulo": "Raid grátis do dia", "texto": "Nenhum pergaminho gasto" if rg else "Já usada hoje", "pronto": rg})
	if Oficios.aberto(j, "jardim"):
		var n := Jardim.prontos(j, ag)
		r.append({"icone": "trevo_dourado", "titulo": "Jardim", "texto": "%d canteiro%s para colher" % [n, "" if n == 1 else "s"] if n > 0 else "Nada para colher ainda", "pronto": n > 0})
	var ch := Ovos.chocando(j)
	var livres := Ovos.guardados(j).size()
	if ch.size() + livres > 0:
		r.append({"icone": "ovo_lendaria", "titulo": "Ovos", "texto": "%d chocando, %d esperando incubadora" % [ch.size(), livres], "pronto": livres > 0})
	if tem_movel(j, "duelo_mesa"):
		var md := disponivel(j, "mesa_duelo", ag)
		r.append({"icone": "ev_torneio", "titulo": "Mesa de Duelo", "texto": "O desafio de hoje espera" if md else "Desafio de hoje vencido", "pronto": md})
	if tem_movel(j, "banho"):
		var bd := disponivel(j, "banho", ag)
		r.append({"icone": "banho_espuma", "titulo": "Banho do time", "texto": "Dá amizade ao time" if bd else "O time já tomou banho hoje", "pronto": bd})
	return r


## Tem em casa algum móvel com essa ação?
static func tem_movel(j: Jogador, acao: String) -> bool:
	for mv in Casa.estado(j).moveis:
		if String(Casa.movel(String(mv.id)).get("acao", "")) == acao:
			return true
	return false
