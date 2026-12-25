class_name Companheiro
extends RefCounted
## Místico companheiro (Fase M7): mora na casa, ganha amizade de 0 a 10 e tem um diário próprio.
## Save (Jogador.companheiro): {uid, pontos: {uid: n}, diario: {uid: {...}}, fruta_dia: {uid: dia},
## carinho_dia: {uid: dia}, ultimo_dia_casa, dias_seguidos, presente_dia, lar: [passos feitos]}.
## A amizade fica no uid do Místico: trocar de companheiro não apaga nada.

const PONTOS_POR_NIVEL := 100
const NOMES := ["Desconhecido", "Desconhecido", "Conhecido", "Conhecido", "Amigo", "Amigo", "Parceiro", "Parceiro", "Parceiro", "Inseparável", "Inseparável"]
## Quanto cada coisa vale (o dono ajusta): 10 níveis = 1.000 pontos.
const GANHO := {"vitoria": 4, "captura": 6, "passos_100": 1, "fruta": 25, "carinho": 15, "dia_seguido": 10}
## Tarefa da casa conforme o elemento (só animação e balão).
const TAREFAS := {"fogo": ["acende a lareira", "🔥"], "agua": ["rega a horta", "💧"], "floresta": ["cuida das plantas", "🌿"],
	"pedra": ["arruma os baús", "📦"], "vento": ["espana as estantes", "🪶"], "neve": ["gela as frutas da cozinha", "❄"],
	"pantano": ["cuida da estufa", "🍄"], "metal": ["conserta o relógio", "⚙"], "eletrico": ["acende as lâmpadas", "⚡"], "fantasma": ["assusta os ratos da despensa", "👻"], "dragao": ["guarda o cofre de Aço", "🔥"], "neutro": ["arruma a casa", "✨"]}


static func estado(j: Jogador) -> Dictionary:
	var c := j.companheiro
	if not c.has("uid"):
		c["uid"] = ""
	for k in ["pontos", "diario", "fruta_dia", "carinho_dia"]:
		if not c.has(k):
			c[k] = {}
	if not c.has("lar"):
		c["lar"] = []
	return c


static func dia(agora: int) -> int:
	return int(agora / 86400)


static func atual(j: Jogador) -> Mistico:
	var uid := String(estado(j).uid)
	if uid == "":
		return null
	for m in j.estabulo:
		if m.uid == uid:
			return m
	return null


static func pontos(j: Jogador, uid: String) -> int:
	return int(estado(j).pontos.get(uid, 0))


static func nivel(j: Jogador, uid: String) -> int:
	return mini(10, pontos(j, uid) / PONTOS_POR_NIVEL)


static func nome_nivel(n: int) -> String:
	return NOMES[clampi(n, 0, 10)]


static func diario(j: Jogador, uid: String) -> Dictionary:
	var d: Dictionary = estado(j).diario
	if not d.has(uid):
		d[uid] = {"inicio": int(Time.get_unix_time_from_system()), "batalhas": 0, "vitorias": 0, "capturas": 0,
			"maior_dano": 0, "golpes": {}, "reinos": {}, "marcos": []}
	return d[uid]


static func escolher(j: Jogador, m: Mistico) -> void:
	var c := estado(j)
	c.uid = m.uid
	var d := diario(j, m.uid)
	marco(j, m.uid, "Veio morar com você")
	_lar(j, "escolheu")
	if d.marcos.size() == 1:
		pass


static func marco(j: Jogador, uid: String, texto: String) -> void:
	var d := diario(j, uid)
	(d.marcos as Array).append({"texto": texto, "data": Time.get_date_string_from_system()})


## Soma pontos de amizade. Retorna o texto do novo nível, se subiu.
static func ganhar(j: Jogador, uid: String, qtd: int) -> String:
	if uid == "":
		return ""
	var antes := nivel(j, uid)
	estado(j).pontos[uid] = pontos(j, uid) + qtd
	var depois := nivel(j, uid)
	if depois > antes:
		if nome_nivel(depois) != nome_nivel(antes):
			marco(j, uid, "Virou %s" % nome_nivel(depois))
		return "Amizade com o companheiro: nível %d (%s)!" % [depois, nome_nivel(depois)]
	return ""


## Depois de uma batalha: vitória e captura com o companheiro no time.
static func ao_batalhar(j: Jogador, time: Array, venceu: bool, capturou: bool) -> String:
	var uid := String(estado(j).uid)
	if uid == "":
		return ""
	var junto := false
	for m in time:
		if m.uid == uid:
			junto = true
	if not junto:
		return ""
	var d := diario(j, uid)
	d.batalhas = int(d.batalhas) + 1
	var txt := ""
	if venceu:
		d.vitorias = int(d.vitorias) + 1
		if int(d.vitorias) == 1:
			marco(j, uid, "Primeira vitória juntos")
		txt = ganhar(j, uid, GANHO.vitoria)
	if capturou:
		d.capturas = int(d.capturas) + 1
		var t2 := ganhar(j, uid, GANHO.captura)
		txt = t2 if t2 != "" else txt
	return txt


static func ao_andar(j: Jogador, passos: int) -> void:
	var m := atual(j)
	if m == null or not m in j.time() or passos % 100 != 0:
		return
	ganhar(j, m.uid, GANHO.passos_100)


## Quantas casas do mapa ela anda para achar 1 fragmento da própria família.
static func passos_por_fragmento(m: Mistico) -> int:
	var t: Dictionary = Dados.progressao.get("companheira_passos", {})
	return maxi(1, int(t.get(m.raridade, t.get("comum", 300))))


## Quantas casas faltam para o próximo fragmento.
static func passos_faltando(j: Jogador, m: Mistico) -> int:
	return maxi(1, ceili(passos_por_fragmento(m) - float(estado(j).get("passos_frag", {}).get(m.uid, 0.0))))


## Quem caminha ao lado do mago (Jogador.companheiro_uid) acha fragmentos andando. O que ela já andou fica guardado
## quando o mago troca de companheira. Devolve quantos fragmentos achou neste passo.
static func andar(j: Jogador, peso := 1.0) -> int:
	var m := j.buscar(j.companheiro_uid)
	if m == null or peso <= 0.0:
		return 0
	var c := estado(j)
	if not c.has("passos_frag"):
		c["passos_frag"] = {}
	var total := float(c.passos_frag.get(m.uid, 0.0)) + peso
	var por := passos_por_fragmento(m)
	var n := int(total / por)
	c.passos_frag[m.uid] = total - n * por
	if n > 0:
		j.inventario.adicionar(Progressao.chave_fragmento(m.especie_id), n)
	return n


static func ao_visitar_reino(j: Jogador, mapa_id: String) -> void:
	var m := atual(j)
	if m == null or not m in j.time() or not mapa_id.begins_with("reino_"):
		return
	var d := diario(j, m.uid)
	if not d.reinos.has(mapa_id):
		d.reinos[mapa_id] = Time.get_date_string_from_system()


## Fruta de captura: 1 por dia. Retorna "" ou o motivo.
static func dar_fruta(j: Jogador, agora: int) -> String:
	var m := atual(j)
	if m == null:
		return "Escolha um companheiro primeiro."
	var c := estado(j)
	if int(c.fruta_dia.get(m.uid, -1)) == dia(agora):
		return "%s já comeu a fruta de hoje." % m.nome_exibido()
	var fruta := ""
	for f in Casa.FRUTAS_HORTA:
		if j.inventario.quantidade(f) > 0:
			fruta = f
			break
	if fruta == "":
		return "Você não tem fruta de captura (totens, horta ou loja)."
	j.inventario.remover(fruta, 1)
	c.fruta_dia[m.uid] = dia(agora)
	ganhar(j, m.uid, GANHO.fruta)
	_lar(j, "fruta")
	return ""


static func carinho(j: Jogador, agora: int) -> String:
	var m := atual(j)
	if m == null:
		return "Escolha um companheiro primeiro."
	var c := estado(j)
	if int(c.carinho_dia.get(m.uid, -1)) == dia(agora):
		return "%s já ganhou carinho hoje. Ele parece muito feliz." % m.nome_exibido()
	c.carinho_dia[m.uid] = dia(agora)
	ganhar(j, m.uid, GANHO.carinho)
	return ""


## Ao entrar em casa: conta os dias seguidos e entrega os presentes da amizade (3: fruta; 5: item comum).
## Retorna os textos para mostrar.
static func chegar_em_casa(j: Jogador, agora: int, rng: RandomNumberGenerator) -> Array:
	var m := atual(j)
	var c := estado(j)
	var r: Array = []
	if m == null:
		return r
	var hoje := dia(agora)
	var ult := int(c.get("ultimo_dia_casa", -1))
	if ult == hoje:
		return r
	c.dias_seguidos = int(c.get("dias_seguidos", 0)) + 1 if ult == hoje - 1 else 1
	c.ultimo_dia_casa = hoje
	if int(c.dias_seguidos) > 1:
		ganhar(j, m.uid, GANHO.dia_seguido)
	var nv := nivel(j, m.uid)
	if nv >= 3:
		var f: String = Casa.FRUTAS_HORTA[rng.randi_range(0, 1)]
		j.inventario.adicionar(f, 1)
		r.append("%s trouxe 1 %s da horta." % [m.nome_exibido(), Dados.itens[f].nome if Dados.itens.has(f) else f])
	if nv >= 5:
		var it: String = ["pocao", "selo_cobre", "selo_cobre", "super_pocao"][rng.randi_range(0, 3)]
		j.inventario.adicionar(it, 1)
		r.append("%s deixou 1 %s na porta." % [m.nome_exibido(), Dados.itens[it].nome if Dados.itens.has(it) else it])
	return r


## Amizade 7+: +5% de XP para ele mesmo.
static func mult_xp(j: Jogador, m: Mistico) -> float:
	return 1.05 if String(estado(j).uid) == m.uid and nivel(j, m.uid) >= 7 else 1.0


## Amizade 10: o companheiro anda atrás do mago no mapa.
static func segue_no_mapa(j: Jogador) -> Mistico:
	var m := atual(j)
	return m if m != null and nivel(j, m.uid) >= 10 else null


static func titulo(j: Jogador) -> String:
	var m := atual(j)
	return "Inseparável" if m != null and nivel(j, m.uid) >= 10 else ""


## Missão "Um lar para alguém" (Casinha): escolher, pôr a caminha e o comedouro, dar a 1ª fruta.
static func _lar(j: Jogador, passo: String) -> void:
	var c := estado(j)
	if not passo in c.lar:
		(c.lar as Array).append(passo)
	if j.missoes.has("m_lar") and String(j.missoes.m_lar.estado) == "ativa":
		j.missoes.m_lar.progresso = passos_lar(j)
		if int(j.missoes.m_lar.progresso) >= 3:
			j.missoes.m_lar.estado = "pronta"


static func passos_lar(j: Jogador) -> int:
	var c := estado(j)
	var n := 0
	if "escolheu" in c.lar:
		n += 1
	if "fruta" in c.lar:
		n += 1
	var tem_cama := false
	var tem_comida := false
	for mv in Casa.estado(j).moveis:
		var cm := String(Casa.movel(String(mv.id)).get("companheiro", ""))
		tem_cama = tem_cama or cm == "cama"
		tem_comida = tem_comida or cm == "comer"
	if tem_cama and tem_comida:
		n += 1
	return n


static func conferir_lar(j: Jogador) -> void:
	_lar(j, "conferir")


## Móvel preferido: os do elemento dele primeiro.
static func prefere(m: Mistico, d: Dictionary) -> bool:
	return String(d.get("elemento", "")) in m.elementos
