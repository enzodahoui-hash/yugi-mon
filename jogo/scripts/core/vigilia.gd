class_name Vigilia
extends RefCounted
## Vigília (pedido do dono): o mago trabalha sozinho com o jogo aberto, até minimizado, a noite inteira.
## Na mina ele bate nas pedras e vai de veio em veio, no mesmo ritmo da mineração à mão.
## Na grama alta ele procura Místicos e arremessa os selos sozinho (sem batalha e sem fruta).
## Tudo conta pelo relógio real: se o computador segurar os quadros (janela minimizada, aba do
## navegador em segundo plano), o atraso é alcançado de uma vez quando o jogo volta a rodar.
## Não vai para o save: fechar o jogo encerra a vigília (a Expedição é a caça com o jogo fechado).

static var _cfg: Dictionary = {}

var modo := ""  # "mina" ou "grama"
var inicio := 0.0  # relógio do sistema (segundos)
var ultimo := 0.0
var acum := 0.0  # segundos guardados para o próximo encontro (grama)
var aco := 0
var itens := {}  # id -> quantidade
var batidas := 0
var encontros := 0
var capturas: Array = []  # [{especie, nivel, cintilante}]
var fugiram := 0
var selos_gastos := 0
var fim := ""  # por que acabou ("" = ainda rodando)


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/vigilia.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func comecar(p_modo: String, agora: float) -> Vigilia:
	var v := Vigilia.new()
	v.modo = p_modo
	v.inicio = agora
	v.ultimo = agora
	return v


func limite_s() -> float:
	return float(cfg().get("max_horas", 12)) * 3600.0


func duracao() -> float:
	return ultimo - inicio


## Quanto tempo real passou desde a última chamada (sem passar do limite de horas). Relógio para trás: 0.
func passo(agora: float) -> float:
	var d := clampf(agora - ultimo, 0.0, maxf(0.0, limite_s() - duracao()))
	ultimo += d
	if duracao() >= limite_s() - 0.001 and fim == "":
		fim = "Fim das %d horas de vigília." % int(cfg().get("max_horas", 12))
	return d


## Encontros que cabem no tempo guardado (grama alta).
func encontros_devidos(segundos: float) -> int:
	acum += segundos
	var intervalo := float(cfg().get("intervalo_grama_s", 30))
	var n := int(acum / intervalo)
	acum -= n * intervalo
	return n


func somar_batida(r: Dictionary) -> void:
	batidas += 1
	aco += int(r.get("aco", 0))
	for it in r.get("itens", {}):
		itens[it] = int(itens.get(it, 0)) + int(r.itens[it])


static func tem_selo(j: Jogador) -> bool:
	return Colecao._selo_para_expedicao(j) != ""


## Arremessos automáticos num Místico encontrado: selo padrão (ou o mais barato), mira média, sem curva.
## Retorna {resultado, selos, textos}. Sem selo nenhum: ele foge sem gastar nada.
static func tentar_captura(j: Jogador, m: Mistico, local: String, rng: RandomNumberGenerator) -> Dictionary:
	var s := Captura.new(m, int(Dados.config_cartas.captura_max_tentativas), 1.0, rng.randi() & 0x7fffffff)
	s.bonus_captura = Captura.bonus_do_mago(j)
	var gastos := 0
	while not s.acabou():
		var selo := Colecao._selo_para_expedicao(j)
		if selo == "":
			s.desistir()
			break
		j.inventario.remover("selo_" + selo)
		gastos += 1
		s.selo_mult = float(Dados.config_cartas.selos[selo].multiplicador)
		var anel := rng.randf_range(float(cfg().get("anel_min", 0.45)), 1.0)
		s.arremessar(rng.randf() < float(cfg().get("pontaria", 0.85)), anel, false)
	var txt := s.aplicar(j, local)
	return {"resultado": s.resultado, "selos": gastos, "textos": txt}


func registrar_encontro(m: Mistico, res: Dictionary) -> void:
	encontros += 1
	selos_gastos += int(res.get("selos", 0))
	if res.resultado == "capturado":
		capturas.append({"especie": m.especie_id, "nivel": m.nivel, "cintilante": m.cintilante})
	else:
		fugiram += 1


static func tempo_txt(s: float) -> String:
	var h := int(s / 3600.0)
	var mi := int(fmod(s, 3600.0) / 60.0)
	return "%dh %02dmin" % [h, mi] if h > 0 else "%d min" % mi
