class_name Aprendizes
extends RefCounted
## Aprendizes do mago (Fase H5, docs/briefings/raids-aprendizes-captura.md §1).
## A partir do nível 30 a Diretora apresenta alunos da Academia; o jogador escolhe 1 entre 3 candidatos
## por vaga (níveis 30/38/45), empresta até 3 Místicos a cada um e leva 1 aprendiz de reforço nos duelos
## de magos. Os aprendizes sobem de posto (Iniciante → Aprendiz → Adepto → Mago) com as batalhas e raids.
## Números em data/aprendizes.json. No save: Jogador.aprendizes, aprendizes_candidatos, emprestimo_espera.

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/aprendizes.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func candidato(id: String) -> Dictionary:
	return dados().candidatos.get(id, {})


static func nome(a: Dictionary) -> String:
	return String(candidato(String(a.id)).get("nome", "Aprendiz"))


static func elemento(a: Dictionary) -> String:
	return String(candidato(String(a.id)).get("elemento", "neutro"))


# ---------------------------------------------------------------- vagas e candidatos

## Quantas vagas o nível do mago já abriu (0 a 3).
static func vagas_liberadas(nivel: int) -> int:
	var n := 0
	for nv in dados().niveis_vaga:
		if nivel >= int(nv):
			n += 1
	return n


## Nível em que abre a próxima vaga (0 se já abriu todas).
static func proxima_vaga(nivel: int) -> int:
	for nv in dados().niveis_vaga:
		if nivel < int(nv):
			return int(nv)
	return 0


static func vaga_pendente(j: Jogador) -> bool:
	return vagas_liberadas(j.nivel) > j.aprendizes.size()


## Os 3 candidatos da vaga aberta. Ficam no save até a escolha (reabrir mostra os mesmos).
## Prefere elementos diferentes e nunca repete quem já é aprendiz.
static func candidatos(j: Jogador, rng: RandomNumberGenerator) -> Array:
	if not vaga_pendente(j):
		return []
	if not j.aprendizes_candidatos.is_empty():
		return j.aprendizes_candidatos
	var ja := j.aprendizes.map(func(a): return String(a.id))
	var livres: Array = []
	for id in dados().candidatos:
		if not id in ja:
			livres.append(id)
	# embaralha e pega um por elemento antes de repetir elemento
	for i in range(livres.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t = livres[i]
		livres[i] = livres[k]
		livres[k] = t
	var escolhidos: Array = []
	var els := {}
	for id in livres:
		var el := String(candidato(id).elemento)
		if not els.has(el):
			els[el] = true
			escolhidos.append(id)
		if escolhidos.size() >= int(dados().candidatos_por_vaga):
			break
	for id in livres:
		if escolhidos.size() >= int(dados().candidatos_por_vaga):
			break
		if not id in escolhidos:
			escolhidos.append(id)
	j.aprendizes_candidatos = escolhidos
	return escolhidos


## O jogador escolhe um candidato para a vaga aberta. Retorna "" ou o motivo.
static func escolher(j: Jogador, id: String) -> String:
	if not vaga_pendente(j):
		return "Nenhuma vaga aberta."
	if not id in j.aprendizes_candidatos:
		return "Esse aluno não é candidato agora."
	j.aprendizes.append(novo(id))
	j.aprendizes_candidatos = []
	return ""


static func novo(id: String) -> Dictionary:
	return {"id": id, "posto": 0, "batalhas": 0, "vitorias": 0, "raids": 0, "emprestados": [], "usos": {}}


static func buscar(j: Jogador, id: String) -> Dictionary:
	for a in j.aprendizes:
		if String(a.id) == id:
			return a
	return {}


# ---------------------------------------------------------------- empréstimo

## Id do aprendiz que está com o Místico (ou "").
static func com_quem(j: Jogador, uid: String) -> String:
	for a in j.aprendizes:
		if uid in a.emprestados:
			return String(a.id)
	return ""


static func agora() -> int:
	return int(Time.get_unix_time_from_system())


## Segundos que faltam para o Místico poder ser emprestado de novo (0 = pode).
static func espera_restante(j: Jogador, uid: String, t := -1) -> int:
	if t < 0:
		t = agora()
	return maxi(0, int(j.emprestimo_espera.get(uid, 0)) - t)


## Motivo para não poder emprestar (ou "").
static func motivo_nao_emprestar(j: Jogador, a: Dictionary, uid: String, t := -1) -> String:
	var m := j.buscar(uid)
	if m == null:
		return "Místico não encontrado."
	if com_quem(j, uid) != "":
		return "Já está com %s." % nome(buscar(j, com_quem(j, uid)))
	if Guilda.em_servico(j, uid):
		return "Está num serviço da Guilda."
	if Ginasios.defendendo(j, uid):
		return "Está defendendo um ginásio."
	if a.emprestados.size() >= int(dados().max_misticos):
		return "%s já tem %d Místicos." % [nome(a), int(dados().max_misticos)]
	var e := espera_restante(j, uid, t)
	if e > 0:
		return "Voltou há pouco: pode emprestar de novo em %s." % texto_tempo(e)
	if uid in j.time_ids and j.time().filter(func(x): return x.uid != uid).is_empty():
		return "É o único Místico do seu time."
	return ""


## Empresta o Místico ao aprendiz: sai do seu time (continua seu e conta no Bestiário).
static func emprestar(j: Jogador, aprendiz_id: String, uid: String, t := -1) -> String:
	var a := buscar(j, aprendiz_id)
	if a.is_empty():
		return "Aprendiz não encontrado."
	var motivo := motivo_nao_emprestar(j, a, uid, t)
	if motivo != "":
		return motivo
	a.emprestados.append(uid)
	j.time_ids.erase(uid)
	j.completar_time()
	return ""


## O Místico volta para você; só pode ser emprestado de novo depois da espera (1 dia).
static func devolver(j: Jogador, uid: String, t := -1) -> bool:
	var id := com_quem(j, uid)
	if id == "":
		return false
	buscar(j, id).emprestados.erase(uid)
	j.emprestimo_espera[uid] = (agora() if t < 0 else t) + int(dados().espera_reemprestar_s)
	return true


static func texto_tempo(s: int) -> String:
	if s >= 3600:
		return "%dh%02d" % [int(s / 3600), int(s % 3600 / 60)]
	return "%d min" % maxi(1, ceili(s / 60.0))


# ---------------------------------------------------------------- postos

static func posto(a: Dictionary) -> Dictionary:
	var ps: Array = dados().postos
	return ps[clampi(int(a.get("posto", 0)), 0, ps.size() - 1)]


## O próximo posto (vazio se já é Mago).
static func proximo_posto(a: Dictionary) -> Dictionary:
	var ps: Array = dados().postos
	var i := int(a.get("posto", 0)) + 1
	return ps[i] if i < ps.size() else {}


## Sobe de posto enquanto cumprir os requisitos. Retorna os nomes dos postos novos.
static func atualizar_posto(a: Dictionary) -> Array:
	var novos: Array = []
	while true:
		var p := proximo_posto(a)
		if p.is_empty() or int(a.batalhas) < int(p.batalhas) or int(a.raids) < int(p.raids):
			break
		a.posto = int(a.posto) + 1
		novos.append(String(p.nome))
	return novos


## Nível máximo com que os Místicos emprestados lutam (Mago: o nível do mago).
static func limite_nivel(a: Dictionary, nivel_mago: int) -> int:
	var l := int(posto(a).limite_nivel)
	return mini(nivel_mago, int(Dados.progressao.mistico.nivel_max)) if l <= 0 else l  # K9: mago até 80, Místicos até 50


## Cartas que o aprendiz leva: o deck base e, de Adepto em diante, a carta do elemento dele.
static func deck(a: Dictionary) -> Array:
	var d: Array = dados().deck_base.duplicate()
	if posto(a).get("carta_propria", false):
		var c := carta_propria(elemento(a))
		if c != "":
			d.append(c)
	return d


static func carta_propria(el: String) -> String:
	for id in Dados.cartas_do_deck():
		var c: Dictionary = Dados.cartas[id]
		if String(c.get("elemento", "")) == el and String(c.get("efeito", "")) != "supremo":
			return id
	return ""


## O Místico que o aprendiz leva para a batalha: o de maior poder, preferindo o elemento dele.
static func escolher_mistico(j: Jogador, a: Dictionary) -> Mistico:
	var melhor: Mistico = null
	var nota := -1.0
	for uid in a.emprestados:
		var m := j.buscar(uid)
		if m == null:
			continue
		var n := float(m.pm()) * (1.0 + float(dados().bonus_elemento) if elemento(a) in m.elementos else 1.0)
		if n > nota:
			nota = n
			melhor = m
	return melhor


## Cópia de batalha do Místico emprestado: nível limitado pelo posto, vida cheia e bônus de elemento.
## O original não muda durante a luta.
static func mistico_de_batalha(j: Jogador, a: Dictionary, m: Mistico) -> Mistico:
	var c := Mistico.from_dict(m.to_dict())
	c.nivel = mini(c.nivel, limite_nivel(a, j.nivel))
	c.recalcular(false)
	fortalecer(c, a)
	return c


## Bônus do Místico de reforço: vínculo com o aprendiz (sempre) + elemento do aprendiz (se combinar).
static func fortalecer(c: Mistico, a: Dictionary) -> void:
	var b := 1.0 + float(dados().get("bonus_reforco", 0.0))
	if elemento(a) in c.elementos:
		b += float(dados().bonus_elemento)
	c.atk = roundi(c.atk * b)
	c.def = roundi(c.def * b)


## Configuração do aprendiz na batalha (lida por BatalhaEstrategica.adicionar_reforco).
static func info_batalha(a: Dictionary) -> Dictionary:
	var p := posto(a)
	return {"id": String(a.id), "nome": nome(a), "elemento": elemento(a), "posto": String(p.nome), "deck": deck(a),
		"carta_a_cada": int(p.carta_a_cada), "escolhe_melhor": bool(p.escolhe_melhor), "supremo_raid": bool(p.supremo_raid)}


## Registra uma batalha em que o aprendiz foi junto. Retorna os postos que ele ganhou.
static func registrar_batalha(a: Dictionary, venceu: bool, uid_usado := "", raid := false) -> Array:
	a.batalhas = int(a.batalhas) + 1
	if venceu:
		a.vitorias = int(a.vitorias) + 1
	if raid:
		a.raids = int(a.raids) + 1
	if uid_usado != "":
		a.usos[uid_usado] = int(a.usos.get(uid_usado, 0)) + 1
	return atualizar_posto(a)


## Uid do Místico que o aprendiz mais usou (ou "").
static func favorito(a: Dictionary) -> String:
	var r := ""
	var n := 0
	for uid in a.usos:
		if int(a.usos[uid]) > n:
			n = int(a.usos[uid])
			r = String(uid)
	return r


## Os Místicos do aprendiz para a raid, já como cópias de batalha: o 1º entra, os outros ficam de reserva.
static func misticos_de_raid(j: Jogador, a: Dictionary) -> Array[Mistico]:
	var r: Array[Mistico] = []
	var lista: Array = a.emprestados.map(func(uid): return j.buscar(uid)).filter(func(m): return m != null)
	var el := elemento(a)
	lista.sort_custom(func(x, y): return float(x.pm()) * (1.1 if el in x.elementos else 1.0) > float(y.pm()) * (1.1 if el in y.elementos else 1.0))
	for m in lista:
		r.append(mistico_de_batalha(j, a, m))
	return r


## Aprendizes que podem ir de reforço agora (têm ao menos 1 Místico emprestado).
static func disponiveis(j: Jogador) -> Array:
	return j.aprendizes.filter(func(a): return not a.emprestados.is_empty())


## Quando o jogador leva um aprendiz de reforço, o adversário também ganha um 4º Místico (do nível médio
## do time dele), para a luta ficar 4 contra 4 (decisão de equilíbrio do dono: ~62% contra a Vela).
static func extra_do_adversario(time_inimigo: Array, especies: Array, rng: RandomNumberGenerator) -> Mistico:
	var soma := 0
	for m in time_inimigo:
		soma += int(m.nivel)
	var nivel := roundi(float(soma) / maxi(1, time_inimigo.size()))
	var m := Mistico.criar(String(especies[rng.randi_range(0, especies.size() - 1)]), maxi(1, nivel), rng)
	m.sortear_sexo(rng)
	m.sortear_golpes(rng)
	return m
