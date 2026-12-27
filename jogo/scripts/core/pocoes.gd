class_name Pocoes
extends RefCounted
## Poções do mago (27/12): receitas, preparo e o que cada uma muda nos encontros. Números em data/pocoes.json,
## tempo de cada uma em totens.json (`efeitos`), contado pelo mesmo relógio da Vela e do Chá (Colecao).

const ORVALHO := "orvalho_estelar"
static var _d: Dictionary = {}


static func cfg() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://data/pocoes.json"))
	return _d


static func receita(id: String) -> Dictionary:
	return cfg().receitas.get(id, {})


static func liberado(j: Jogador) -> bool:
	return Passos.aberto(j, "pocoes")


## Quantas dá para preparar com o que há na mochila e no baú de casa.
static func quantas(j: Jogador, id: String) -> int:
	var n := 999
	for i in receita(id).ingredientes:
		n = mini(n, Casa.quanto_tem(j, i) / int(receita(id).ingredientes[i]))
	return n


static func fazer(j: Jogador, id: String) -> bool:
	if quantas(j, id) < 1:
		return false
	for i in receita(id).ingredientes:
		Casa.gastar(j, i, int(receita(id).ingredientes[i]))
	j.inventario.adicionar(id)
	j.diario["pocoes_feitas"] = int(j.diario.get("pocoes_feitas", 0)) + 1
	return true


## Bebe uma. Retorna "" ou o motivo de não dar.
static func beber(j: Jogador, id: String) -> String:
	if id != "pocao_time":
		var e := Colecao.usar_efeito(j, id)
		aplicar(j)
		return e
	var precisa := j.time().filter(func(m): return m.hp < m.hp_max)
	if precisa.is_empty():
		return "O time já está inteiro."
	if not j.inventario.remover(id):
		return "Você não tem %s." % Dados.itens[id].nome
	for m in precisa:
		m.hp = m.hp_max
	return ""


## O que uma poção ativa vale agora (padrao se ela não foi bebida).
static func _vale(j: Jogador, id: String, chave: String, padrao: float) -> float:
	return float(receita(id)[chave]) if Colecao.efeito_ativo(j, id) else padrao


static func mult_fragmentos(j: Jogador) -> int:
	return int(_vale(j, "pocao_fartura", "mult_fragmentos", 1.0))


## Liga nos sorteios o que está valendo. O mundo chama sempre que o relógio das poções anda.
static func aplicar(j: Jogador) -> void:
	Mistico.piso_cintilante = _vale(j, "pocao_cintilante", "piso_cintilante", 0.0)
	Mistico.piso_talento = _vale(j, "pocao_talento", "piso_talento", 0.0)
	Campanha.mult_raras = _vale(j, "pocao_faro", "mult_raras", 1.0)
	Alfa.piso_chance = _vale(j, "pocao_desafio", "piso_alfa", 0.0)


## Orvalho Estelar de uma vitória ("alfa" ou "raid", com as estrelas). Retorna quantos deu.
static func achar_orvalho(j: Jogador, fonte: String, rng: RandomNumberGenerator, estrelas := 1) -> int:
	var o: Dictionary = cfg().orvalho
	var chance: float = float(o.alfa) if fonte == "alfa" else float(o.raid_por_estrela) * estrelas
	if rng.randf() >= chance:
		return 0
	j.inventario.adicionar(ORVALHO)
	return 1
