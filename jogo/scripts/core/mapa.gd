class_name Mapa
extends RefCounted
## Grade do mapa (data/mapas/*.json): passabilidade, zonas, placas, NPCs,
## portas entre mapas e caminhos (BFS). A legenda de cada mapa está no JSON.

## Tiles que bloqueiam a passagem (exterior e interior).
const BLOQUEIA := "@#~^TPYrfslRQbwvHCMFXONGuZzJjVaKUnqkhIidmWBtcApLEx1234567890"
## Tiles de chão "puro" (o resto é objeto em cima de um chão).
const CHAO := ".,\"=:g~_^#Wje-"
## Prédios de vários tiles: letra do prédio -> letras de porta que fazem parte dele.
const PREDIOS := {"H": "D", "C": "d", "M": "m", "G": "u", "Z": "z", "J": "j", "V": "a", "I": "i", "E": "x", "1": "2", "3": "4", "F": "", "X": "", "K": "", "U": "", "L": "", "t": "", "g": ""}

var id: String
var nome: String
var largura: int
var altura: int
var exterior := true
var grade: Array[String] = []
var digital := ""  # md5 da grade como veio do arquivo (a casa do jogador muda a grade depois)
var especies_selvagens: Array = []
var zonas: Array = []
var placas: Dictionary = {}
var npcs: Dictionary = {}
var portas: Dictionary = {}
var loja: Dictionary = {}
var falas_portas: Dictionary = {}
## Tema visual do reino (chão chao_<tema>.png, casas, objetos e escola).
var tema := ""
var reino := ""
var casas: Array = []
## letra -> [sprites] de objetos de 1 tile e letra -> sprite de prédio (somam-se aos padrões)
var sprites: Dictionary = {}
var predios: Dictionary = {}
## letras extras que bloqueiam a passagem (objetos do reino)
var bloqueia := ""
## onde o jogador aparece ao chegar de viagem (-1 = início "S")
var chegada := Vector2i(-1, -1)
## letras de objetos que ficam sobre a água (o chão embaixo deles é água)
var sobre_agua := ""
## letras de prédios/tapetes desenhados rente ao chão (o jogador anda por cima)
var no_chao := "g"
## Interiores (Fase I, gerados por ferramentas/gerar_interiores.py): imagem da sala vazia
## (arte/interiores/<casca>.png; sem a arte, uma casca provisória feita por código na cor do tema),
## quantas linhas de parede no fundo, móveis [{s, x, y, w, luz?}], ações "x,y" -> {tipo, dica, ...},
## partículas do elemento no ar, alunos que passeiam [{sprite, pontos}] e se a sala é escura (mina).
var casca := ""
var parede := 4
var cor_tema := ""
var moveis: Array = []
var acoes: Dictionary = {}
var particulas := ""
var passeios: Array = []
var escuro := false
## Coisas de festa postas por cima do mapa (Festas.aplicar): célula -> "arvore", "guardia", "teo" ou "monte". Bloqueiam.
var extras: Dictionary = {}
var festa_area := Rect2i()  # base da árvore da festa (vazio = sem festa aqui)
var escuridao := 0.6  # 0..1: quanto a escuridão fora da lanterna cobre (mais fundo = mais escuro)


static func carregar(p_id: String) -> Mapa:
	var caminho_arq := "res://data/mapas/%s.json" % p_id
	if not FileAccess.file_exists(caminho_arq):
		caminho_arq = "res://data/mapas/reino_inicial.json"
	var d = JSON.parse_string(FileAccess.get_file_as_string(caminho_arq))
	var m := Mapa.new()
	m.id = d.id
	m.nome = d.nome
	m.largura = int(d.largura)
	m.altura = int(d.altura)
	m.exterior = d.get("exterior", true)
	for linha in d.grade:
		m.grade.append(linha)
	m.especies_selvagens = d.get("especies_selvagens", [])
	m.zonas = d.get("zonas", [])
	m.placas = d.get("placas", {})
	m.npcs = d.get("npcs", {})
	m.portas = d.get("portas", {})
	m.loja = d.get("loja", {})
	m.falas_portas = d.get("falas_portas", {})
	m.tema = d.get("tema", "")
	m.reino = d.get("reino", "")
	m.casas = d.get("casas", [])
	m.sprites = d.get("sprites", {})
	m.predios = d.get("predios", {})
	m.bloqueia = d.get("bloqueia", "")
	m.sobre_agua = d.get("sobre_agua", "")
	m.no_chao = d.get("no_chao", "g")
	var ch: Array = d.get("chegada", [])
	if ch.size() == 2:
		m.chegada = Vector2i(int(ch[0]), int(ch[1]))
	m.casca = String(d.get("casca", ""))
	m.parede = int(d.get("parede", 4))
	m.cor_tema = String(d.get("cor_tema", ""))
	m.moveis = d.get("moveis", [])
	m.acoes = d.get("acoes", {})
	m.particulas = String(d.get("particulas", ""))
	m.passeios = d.get("passeios", [])
	m.escuro = bool(d.get("escuro", false))
	m.escuridao = float(d.get("escuridao", 0.6)) if float(d.get("escuridao", 0.0)) > 0.0 else 0.6
	m.digital = "".join(m.grade).md5_text()
	# portas para os interiores (data/interiores.json): somam-se às do mapa sem editar o mapa gerado
	var ent: Dictionary = Interiores.entradas(m.id)
	for k in ent:
		m.portas[k] = ent[k]
	return m


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < largura and c.y < altura


func tile(c: Vector2i) -> String:
	return grade[c.y][c.x] if dentro(c) else "#"


func passavel(c: Vector2i) -> bool:
	if not dentro(c) or extras.has(c):
		return false
	if portas.has("%d,%d" % [c.x, c.y]):
		return true
	var t := tile(c)
	return not t in BLOQUEIA and (bloqueia == "" or not t in bloqueia)


func encontrar(t: String) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for y in altura:
		for x in largura:
			if grade[y][x] == t:
				r.append(Vector2i(x, y))
	return r


func porta_em(c: Vector2i) -> Dictionary:
	return portas.get("%d,%d" % [c.x, c.y], {})


func zona_em(c: Vector2i) -> Dictionary:
	for z in zonas:
		var r: Array = z.ret
		if c.x >= int(r[0]) and c.y >= int(r[1]) and c.x <= int(r[2]) and c.y <= int(r[3]):
			return z
	return {}


## Espécies que aparecem nesta posição (a zona pode restringir a lista do mapa).
func especies_em(c: Vector2i) -> Array:
	var z := zona_em(c)
	if not z.is_empty() and not (z.get("especies", []) as Array).is_empty():
		return z.especies
	return especies_selvagens


## Chão que fica embaixo de um objeto (para desenhar o tile certo).
func chao_de(c: Vector2i) -> String:
	var t := tile(c)
	if t in CHAO and not (exterior and t in "Wje"):  # W, j, e só são piso no interior
		return t
	if not exterior:
		return "."
	if sobre_agua != "" and t in sobre_agua:
		return "~"
	# chão debaixo de prédios grandes que ficam fora da grama
	if t in "12":
		return "g"
	if t in "34":
		return ":"
	var conta := {}
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var n := tile(c + d)
		if n == "-":
			n = ":"  # lajota decorada conta como piso de pedra
		if n in ".,\"=:g":
			conta[n] = conta.get(n, 0) + 1
	if conta.has(":"):
		return ":"
	if conta.has("g"):
		return "g"
	if conta.get("=", 0) >= 1 and t in "SDONdumzjaix":
		return "="
	if conta.get("=", 0) >= 2:
		return "="
	return "."


## Quem flutua (tapete e vassoura) também passa sobre água, lava e canteiros.
func passavel_voando(c: Vector2i) -> bool:
	return passavel(c) or (exterior and dentro(c) and not extras.has(c) and tile(c) in Montarias.FLUTUA)


## Caminho mais curto (4 direções). Se o destino bloqueia, vai até um vizinho dele.
func caminho(de: Vector2i, para: Vector2i, voa := false) -> Array[Vector2i]:
	var livre: Callable = passavel_voando if voa else passavel
	var alvos: Array[Vector2i] = []
	if livre.call(para):
		alvos.append(para)
	else:
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if livre.call(para + d):
				alvos.append(para + d)
	if alvos.is_empty():
		return []
	var veio := {de: de}
	var fila: Array[Vector2i] = [de]
	var achou := Vector2i(-1, -1)
	while not fila.is_empty():
		var c: Vector2i = fila.pop_front()
		if c in alvos:
			achou = c
			break
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if livre.call(n) and not veio.has(n):
				veio[n] = c
				fila.append(n)
	if achou == Vector2i(-1, -1):
		return []
	var r: Array[Vector2i] = []
	var c := achou
	while c != de:
		r.push_front(c)
		c = veio[c]
	return r
