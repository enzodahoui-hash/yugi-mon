class_name Captura
extends RefCounted
## Captura com arremesso (Fase H7, docs/briefings/raids-aprendizes-captura.md §3): uma sessão de captura.
## Cada arremesso gasta 1 chance (e a fruta escolhida). Se o selo acerta, o anel de precisão no momento
## define o acerto (Boa, Muito boa, Excelente); o Místico às vezes rebate o selo; senão, o selo balança
## 1 a 3 vezes e confirma (ou o Místico escapa). Acabaram as chances: ele foge.
## Chance final = chance da espécie × selo × acerto × curva × fruta. Números em data/captura.json.

## Os selos do mago, do mais simples ao melhor. Selo novo: aqui, cartas.json (selos), itens.json, captura.json e guia_itens.json.
const SELOS := ["cobre", "prata", "ouro", "diamante"]
const COR_SELO := {"raid": Color("#b07cff"), "cobre": Color("#c87533"), "prata": Color("#d8dde6"), "ouro": Color("#f2c14e"), "diamante": Color("#8ff0ff")}

static var bonus_excelente := 0.0  # Luvas do Mural da Oficina: a faixa de Excelente fica maior

static var _dados: Dictionary = {}

var mistico: Mistico
var chances := 5
var chances_total := 5
var selo_mult := 1.0
var mult_fuga := 1.0  # mítica: cada semana que ela escapou aumenta a chance (Raids.mult_mitica)
var arremessos := 0
var acertos := 0
var xp_ganho := 0
var fragmentos_x := 1
var resultado := ""  # "", "capturado", "fugiu" ou "desistiu"
## O arremesso que capturou foi Excelente? (K6: +50 XP de coleção)
var excelente := false
var raid := false  # chefe de raid: usa "chance_base_raid" de captura.json
var rng := RandomNumberGenerator.new()
var bonus_captura := 0.0  # espíritos e Vínculo (fração), o mesmo da captura clássica
var excelentes := 0  # arremessos Excelentes desta captura (conquistas)
var selo_usado := ""  # selo do último arremesso
## Lendária na natureza: fica até ser capturada ou fugir (risco pequeno por falha), sem tentativas contadas.
var fica := false
## Guardiã de ginásio: tentativas da torre, chance que sobe a cada falha e mais tentativas por Lumes (captura.json → torre).
var torre := false
var extras_compradas := 0
var pode_comprar := false  # dá para pagar mais tentativas: ela espera em vez de fugir na última
var falhas := 0
var paciencia := 0.0  # chance que as falhas já somaram contra a lendária na natureza (cada selo soma o seu tanto)


static func na_torre(m: Mistico, semente := -1) -> Captura:
	var c := Captura.new(m, int(dados().torre.tentativas), 1.0, semente)
	c.torre = true
	c.fica = false
	return c


## Preço de mais tentativas em Lumes (0 = já comprou todas).
func preco_extra() -> int:
	return int(dados().torre.extra_preco) if torre and extras_compradas < int(dados().torre.extra_vezes) else 0


func comprar_extra(j: Jogador) -> bool:
	var p := preco_extra()
	if p <= 0 or acabou() or Ginasios.lumes(j) < p:
		return false
	Ginasios.estado(j).lumes = Ginasios.lumes(j) - p
	extras_compradas += 1
	chances += int(dados().torre.extra)
	chances_total += int(dados().torre.extra)
	return true


## Uma fruta avulsa por Lumes, na hora da captura.
static func comprar_fruta(j: Jogador, id: String) -> bool:
	var p := int(dados().torre.frutas.get(id, 0))
	if p <= 0 or Ginasios.lumes(j) < p:
		return false
	Ginasios.estado(j).lumes = Ginasios.lumes(j) - p
	j.inventario.adicionar(id, 1)
	return true


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/captura.json"))
		_dados = d if d is Dictionary else {}
	return _dados


func _init(m: Mistico, p_chances: int, p_selo_mult := 1.0, semente := -1, p_raid := false) -> void:
	Dados.garantir()
	raid = p_raid
	mistico = m
	chances = p_chances
	chances_total = p_chances
	fica = not p_raid and lendaria(m)
	selo_mult = p_selo_mult
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()


# ---------------------------------------------------------------- chances

## Chances da raid: 5 + 1 por aprendiz que lutou + 1 se o seu time deu mais dano + 2 com 3 perfeitos.
static func chances_raid(n_aprendizes: int, dano_jogador: int, dano_aprendizes: int, perfeitos: int) -> int:
	var c: Dictionary = dados().chances
	var n := int(c.base) + int(c.por_aprendiz) * n_aprendizes
	if dano_jogador > dano_aprendizes:
		n += int(c.mais_dano)
	if perfeitos >= int(c.perfeitos_min):
		n += int(c.por_perfeitos)
	return mini(n, int(c.max))


static func chance_especie(m: Mistico, de_raid := false) -> float:
	if de_raid:
		return float(dados().chance_base_raid.get(m.raridade, 0.1))
	return float(Dados.config_cartas.captura_base.get(m.raridade, 0.3)) * mult_estagio(m.especie_id)


## Fase L6: forma evoluída é mais difícil de capturar (captura.json → mult_estagio).
static func mult_estagio(especie_id: String) -> float:
	var e: Dictionary = Dados.especies.get(especie_id, {})
	if String(e.get("raridade", "")) in Dados.LENDARIAS:
		return 1.0
	var me: Array = dados().get("mult_estagio", [])
	var est := Dados.estagio(especie_id)
	return float(me[est]) if est < me.size() else 1.0


## Verde (fácil), amarelo ou vermelho (difícil), pela chance da espécie.
static func dificuldade(m: Mistico) -> String:
	var c := chance_especie(m)
	var d: Dictionary = dados().dificuldade
	return "facil" if c >= float(d.facil) else ("media" if c >= float(d.media) else "dificil")


## O acerto pelo tamanho do anel na hora do impacto (fração do raio, 0 a 1).
static func acerto_por_anel(anel: float) -> String:
	var a: Dictionary = dados().acertos
	for id in ["excelente", "muito_boa", "boa"]:
		if anel <= float(a[id].anel_max) * (1.0 + bonus_excelente if id == "excelente" else 1.0) + 0.0001:
			return id
	return "boa"


## Tamanho do anel no tempo t (encolhe e cresce sem parar).
static func anel_em(t: float) -> float:
	var p := float(dados().periodo_anel)
	var mn := float(dados().anel_min)
	return mn + (1.0 - mn) * (0.5 + 0.5 * cos(TAU * t / p))


## Bônus de captura do mago: espíritos equipados e o atributo Vínculo.
static func bonus_do_mago(j: Jogador) -> float:
	return Espiritos.bonus(j, "captura") + Atributos.bonus_captura(j) + Cozinha.bonus(j, "captura") + Armadura.bonus(j, "captura") if j else 0.0


## Conta para as conquistas: de primeira e rara com Selo de Cobre.
static func contar(j: Jogador, m: Mistico, de_primeira: bool, selo: String) -> void:
	if de_primeira:
		j.diario["capturas_de_primeira"] = int(j.diario.get("capturas_de_primeira", 0)) + 1
	if selo == "cobre" and (m.raridade == "epica" or lendaria(m)):
		j.diario["raras_no_cobre"] = int(j.diario.get("raras_no_cobre", 0)) + 1


## Quantos selos o mago tem, somando todos os tipos.
static func total_de_selos(j: Jogador) -> int:
	var n := 0
	for s in SELOS:
		n += j.inventario.quantidade("selo_" + s)
	return n


## O selo que já vem escolhido na tela: contra lendária, o melhor; nas outras, o Diamante fica por último para não ser gasto à toa.
static func selo_sugerido(j: Jogador, m: Mistico) -> String:
	for s in (["diamante", "ouro", "prata", "cobre"] if lendaria(m) else ["ouro", "prata", "cobre", "diamante"]):
		if j.inventario.quantidade("selo_" + s) > 0:
			return s
	return ""


static func lendaria(m: Mistico) -> bool:
	return m.raridade in Dados.LENDARIAS


## Quanto a chance já subiu com as falhas (0.25 = +25%).
func bonus_erros() -> float:
	if torre:
		return minf(float(dados().torre.cresce_max), falhas * float(dados().torre.cresce))
	var l: Dictionary = dados().lendaria
	return minf(float(l.cresce_max), paciencia)


## Risco de a lendária fugir se este arremesso falhar.
static func risco_fuga(p_selo: String, fruta: String, acertou := true, curva := false) -> float:
	var l: Dictionary = dados().lendaria
	var r := float(l.fuga.get(p_selo, l.fuga.cobre)) + (0.0 if fruta != "" else float(l.sem_fruta))
	if acertou and curva:
		r *= float(l.curva_acalma)
	return r + (0.0 if acertou else float(l.errou))


## Ela ainda não foge neste arremesso, aconteça o que acontecer?
func arremesso_livre() -> bool:
	return fica and arremessos < int(dados().lendaria.livres)


## Frutas de captura que caem de vitórias (`queda` em data/captura.json). Já entram na mochila; devolve {id: quantas}.
static func ganhar_frutas(j: Jogador, quantas: int, rng: RandomNumberGenerator) -> Dictionary:
	var pesos: Dictionary = dados().queda.pesos
	var total := 0.0
	for id in pesos:
		total += float(pesos[id])
	var r := {}
	for i in quantas:
		var x := rng.randf() * total
		for id in pesos:
			x -= float(pesos[id])
			if x <= 0.0:
				r[id] = int(r.get(id, 0)) + 1
				j.inventario.adicionar(id, 1)
				break
	return r


static func texto_frutas(f: Dictionary) -> String:
	return ", ".join(f.keys().map(func(id): return "+%d %s" % [int(f[id]), Dados.itens[id].nome]))


static func mult_fruta(fruta: String) -> float:
	return float(dados().frutas.get(fruta, {}).get("mult", 1.0))


## Chance da espécie nesta captura (na torre, a forma evoluída pesa menos).
func base() -> float:
	if not torre:
		return chance_especie(mistico, raid)
	var me: Array = dados().torre.mult_estagio
	var est := 0 if lendaria(mistico) else Dados.estagio(mistico.especie_id)
	return float(Dados.config_cartas.captura_base.get(mistico.raridade, 0.3)) * float(me[mini(est, me.size() - 1)])


## Chance final de um arremesso certeiro.
func chance(acerto: String, curva: bool, fruta := "") -> float:
	var c := base() * selo_mult * mult_fuga * float(dados().acertos[acerto].mult) * mult_fruta(fruta) * (1.0 + bonus_captura) * (1.0 + bonus_erros())
	if curva:
		c *= float(dados().curva.mult)
	return minf(float(dados().chance_max), c)


func acabou() -> bool:
	return resultado != ""


# ---------------------------------------------------------------- arremesso

## Um arremesso. `acertou`: o selo chegou no Místico; `anel`: tamanho do anel no impacto; `curva`: saiu
## em curva; `fruta`: id da fruta usada (o chamador já tirou da mochila).
## Retorna {resultado: errou|rebateu|capturado|escapou|fugiu, acerto, balancos, chance, xp}.
func arremessar(acertou: bool, anel: float, curva: bool, fruta := "") -> Dictionary:
	if acabou() or chances <= 0:
		return {}
	if not fica:
		chances -= 1
	arremessos += 1
	var r := {"resultado": "errou", "acerto": "", "balancos": 0, "chance": 0.0, "xp": 0}
	if acertou:
		var ac := acerto_por_anel(anel)
		r.acerto = ac
		acertos += 1
		if ac == "excelente":
			excelentes += 1
		var xp := int(dados().acertos[ac].xp) + (int(dados().curva.xp) if curva else 0)
		if arremessos == 1:
			xp += int(dados().primeiro_arremesso_xp)
		r.xp = xp
		xp_ganho += xp
		if rng.randf() < float(dados().defesa.get(mistico.raridade, 0.05)):
			r.resultado = "rebateu"
		else:
			r.chance = chance(ac, curva, fruta)
			var bal: Array = dados().balancos
			r.balancos = rng.randi_range(int(bal[0]), int(bal[1]))
			if rng.randf() < float(r.chance):
				r.resultado = "capturado"
				resultado = "capturado"
				excelente = ac == "excelente"
				fragmentos_x = int(dados().frutas.get(fruta, {}).get("fragmentos_x", 1))
			else:
				r.resultado = "escapou"
	if resultado == "" and fica:
		paciencia += float(dados().lendaria.cresce.get(selo_usado, 0.0))
		if arremessos > int(dados().lendaria.livres) and rng.randf() < risco_fuga(selo_usado, fruta, acertou, curva):
			resultado = "fugiu"
			r["fugiu"] = true
	if resultado == "":
		falhas += 1
	if resultado == "" and chances <= 0 and not (torre and pode_comprar):
		resultado = "fugiu"
		if r.resultado in ["errou", "rebateu", "escapou"]:
			r["fugiu"] = true
	return r


## A fruta só é gasta quando o selo fecha na criatura (ela escapou ou foi capturada). Selo no vazio ou rebatido não
## gasta (pedido do dono, 24/12).
static func gasta_fruta(r: Dictionary) -> bool:
	return String(r.get("resultado", "")) in ["escapou", "capturado"]


## Carta de Aprisionamento: captura garantida; gasta a carta da coleção (e uma cópia do deck).
func usar_aprisionamento(j: Jogador) -> bool:
	if acabou() or int(j.inventario.cartas.get("aprisionamento", 0)) <= 0:
		return false
	j.inventario.cartas.aprisionamento = int(j.inventario.cartas.aprisionamento) - 1
	if int(j.inventario.cartas.aprisionamento) <= 0:
		j.inventario.cartas.erase("aprisionamento")
	j.deck.erase("aprisionamento")
	resultado = "capturado"
	return true


func desistir() -> void:
	if not acabou():
		resultado = "desistiu"


## Coloca o capturado no estábulo: fragmentos (dobro com o Cajá Gêmeo), XP do arremesso para o mago.
## Retorna textos para mostrar.
func aplicar(j: Jogador, local: String) -> Array:
	var txt: Array = []
	if resultado == "capturado":
		var m := mistico
		var dado := RandomNumberGenerator.new()
		dado.randomize()
		Progressao.chegar(m, "selvagem", dado)  # Vela do Laço e Vigília (30/12): o mesmo teto da grama. Torre e raid já vêm no nível certo
		m.hp = m.hp_max
		m.buffs.clear()
		var primeira := Colecao.primeira_captura(j, m.especie_id)
		j.adicionar_mistico(m, local)
		j.diario.capturas += 1
		txt.append_array(Colecao.ao_capturar(j, m, primeira))
		var no_time := j.time_ids.size() < 3
		if no_time:
			j.time_ids.append(m.uid)
		txt.append("%s %s (+%d fragmentos)" % [m.nome, "entrou no seu time!" if no_time else "foi para o seu estábulo!", 3 * fragmentos_x])
	elif resultado == "fugiu":
		txt.append("%s fugiu." % mistico.nome)
	txt.append_array(aplicar_extras(j))
	return txt


## Só os extras do arremesso (XP de mago; fragmentos a mais do Cajá Gêmeo), para quando outro código
## já pôs o capturado no estábulo (a captura na natureza passa pela Campanha).
func aplicar_extras(j: Jogador) -> Array:
	var txt: Array = []
	j.diario["arremessos_excelentes"] = int(j.diario.get("arremessos_excelentes", 0)) + excelentes
	excelentes = 0
	if resultado == "capturado" and arremessos > 0:
		Captura.contar(j, mistico, arremessos == 1, selo_usado)
		var dado := RandomNumberGenerator.new()
		dado.randomize()
		var esp := Espiritos.achados(j, "captura", dado, Talentos.parte_captura)
		if esp != "":
			txt.append(esp)
	if resultado == "capturado" and fragmentos_x > 1:
		j.inventario.adicionar(Progressao.chave_fragmento(mistico.especie_id), 3 * (fragmentos_x - 1))
		txt.append("Cajá Gêmeo: fragmentos em dobro!")
	if resultado == "capturado" and excelente:
		xp_ganho += int(Dados.progressao.get("xp_colecao", {}).get("excelente", 0))
		excelente = false  # conta uma vez só
	if xp_ganho > 0:
		txt.append("+%d XP de mago pelos arremessos" % (xp_ganho * Colecao.mult_xp(j)))
		if Colecao.dar_xp_mago(j, xp_ganho) > 0:
			txt.append("Você subiu para o nível de mago %d!" % j.nivel)
	return txt
