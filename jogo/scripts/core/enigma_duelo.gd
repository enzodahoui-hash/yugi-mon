class_name EnigmaDuelo
extends RefCounted
## Enigma de Duelo (F13, aprovada em 26/12): uma luta montada por dia, sem sorte, com tentativas livres. Vence quem
## derruba os três antes do limite de rodadas. As lutas ficam em data/enigmas_duelo.json, achadas por
## tests/gerar_enigmas_duelo.gd: o Auto perde, jogar no golpe mais forte perde e há uma solução gravada em cada uma.
## Também guarda quantos duelos o jogador vence no Auto e na mão.
## Save: Jogador.diario.enigma_duelo {dia, tentativas, feito, total} e Jogador.diario.auto_mao {auto: [lutas, vitórias], mao: [...]}.

const IV := {"hp": 12, "atk": 12, "def": 12}
static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/enigmas_duelo.json"))
	return _cfg


static func liberado(j: Jogador) -> bool:
	return Passos.aberto(j, "enigma")


static func estado(j: Jogador, t: int) -> Dictionary:
	var e: Dictionary = j.diario.get_or_add("enigma_duelo", {"dia": -1, "tentativas": 0, "feito": false, "total": 0})
	if int(e.dia) != Rotina.dia(t):
		e.dia = Rotina.dia(t)
		e.tentativas = 0
		e.feito = false
	return e


## A luta de hoje: a mesma o dia todo; a lista inteira passa antes de repetir.
static func de_hoje(t: int) -> Dictionary:
	var l: Array = cfg().lutas
	return l[posmod(Rotina.dia(t), l.size())]


## Um lado: [[espécie, nível, [golpes]], ...] já pronto para lutar.
static func lado(l: Array) -> Array[Mistico]:
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var res: Array[Mistico] = []
	for x in l:
		var m := Mistico.criar(String(x[0]), int(x[1]), r, IV)
		m.golpes = (x[2] as Array).duplicate()
		res.append(m)
	return res


static func modo(p: Dictionary) -> Dictionary:
	var md: Dictionary = Modos.modo("mago").duplicate(true)
	md.merge({"max_rodadas": int(p.rodadas), "so_derrubando": true, "clima": String(p.get("clima", ""))}, true)
	return md


## Regras da luta sem sorte, iguais na tela, no gerador e no teste.
static func preparar(b: BatalhaEstrategica) -> void:
	b.sem_sorte = true
	b.esperteza = -1.0
	b.rival_pelo_plano = true  # o rival segue sempre o mesmo plano
	b.forca_rival = 1.0


static func batalha(p: Dictionary) -> BatalhaEstrategica:
	var b := BatalhaEstrategica.new(lado(p.time), lado(p.rival), modo(p), int(p.semente), p.deck, p.deck_rival)
	preparar(b)
	return b


## Uma jogada gravada: ["g", golpe, inimigo], ["c", posição na mão, inimigo] ou ["m", x, y]. Devolve se valeu.
static func jogar(b: BatalhaEstrategica, a: Array) -> bool:
	match String(a[0]):
		"g":
			return b.jogador_golpe_em(int(a[1]), b.inimigos[int(a[2])])
		"c":
			b.escolher_carta(int(a[1]))
			return b.jogador_carta(b.inimigos[int(a[2])])
		"m":
			return b.jogador_mover(Vector2i(int(a[1]), int(a[2])))
	return false


## Dica depois de `dica_depois` tentativas: a primeira jogada da solução, em palavras.
static func dica(p: Dictionary) -> String:
	var b := batalha(p)
	b.comecar()
	var txt: Array = []
	for a in p.solucao:
		if not b.pode_agir():
			break
		var quem := b.atual.nome
		match String(a[0]):
			"g":
				txt.append("%s usa %s em %s" % [quem, Dados.golpes[b.atual.golpes[int(a[1])]].nome, b.inimigos[int(a[2])].nome])
			"c":
				txt.append("jogue a carta %s" % Dados.cartas[b.mao[int(a[1])]].nome)
			"m":
				txt.append("%s vai para %s" % [quem, ["a frente", "o meio", "trás"][int(a[1])]])
		if String(a[0]) != "c" or txt.size() >= 2:
			break
		jogar(b, a)
	return "Comece assim: %s." % ", depois ".join(txt)


static func registrar(j: Jogador, venceu: bool, t: int) -> Dictionary:
	var e := estado(j, t)
	if not e.feito:
		e.tentativas = int(e.tentativas) + 1
	if not venceu or e.feito:
		return {"venceu": venceu, "itens": [], "tentativas": int(e.tentativas)}
	e.feito = true
	e.total = int(e.total) + 1
	var itens: Array = cfg().premio.duplicate(true)
	if int(e.tentativas) == 1:
		itens.append_array(cfg().premio_de_primeira)
	for it in itens:
		Rotina.dar(j, String(it[0]), int(it[1]))
	return {"venceu": true, "itens": itens, "tentativas": int(e.tentativas)}


# ================================================================ Auto contra mão

static func anotar(j: Jogador, no_auto: bool, venceu: bool) -> void:
	var e: Dictionary = j.diario.get_or_add("auto_mao", {"auto": [0, 0], "mao": [0, 0]})
	var l: Array = e["auto" if no_auto else "mao"]
	l[0] = int(l[0]) + 1
	l[1] = int(l[1]) + (1 if venceu else 0)


## A comparação do fim do duelo ("" = ainda não há o que comparar).
static func comparar(j: Jogador) -> String:
	var e: Dictionary = j.diario.get("auto_mao", {})
	if e.is_empty():
		return ""
	var minimo := int(cfg().comparar_min)
	var a: Array = e.auto
	var m: Array = e.mao
	var pa := roundi(100.0 * int(a[1]) / maxf(1, int(a[0])))
	var pm := roundi(100.0 * int(m[1]) / maxf(1, int(m[0])))
	if int(a[0]) >= minimo and int(m[0]) >= minimo:
		return "No Auto você vence %d%% dos duelos. Na mão, %d%%." % [pa, pm]
	if int(a[0]) >= minimo:
		return "No Auto você vence %d%% dos duelos. Jogue %d na mão para comparar." % [pa, minimo - int(m[0])]
	return ""
