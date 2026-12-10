class_name Mapa
extends RefCounted
## Grade do mapa (data/mapas/*.json), passabilidade e caminhos (BFS).

const BLOQUEIA := "#~HMOwvbX"
const INTERAGE := "Dmwvb" + "OX"

var id: String
var nome: String
var largura: int
var altura: int
var grade: Array[String] = []
var especies_selvagens: Array = []


static func carregar(p_id: String) -> Mapa:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas/%s.json" % p_id))
	var m := Mapa.new()
	m.id = d.id
	m.nome = d.nome
	m.largura = int(d.largura)
	m.altura = int(d.altura)
	for linha in d.grade:
		m.grade.append(linha)
	m.especies_selvagens = d.especies_selvagens
	return m


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < largura and c.y < altura


func tile(c: Vector2i) -> String:
	return grade[c.y][c.x] if dentro(c) else "#"


func passavel(c: Vector2i) -> bool:
	return dentro(c) and not tile(c) in BLOQUEIA


func encontrar(t: String) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for y in altura:
		for x in largura:
			if grade[y][x] == t:
				r.append(Vector2i(x, y))
	return r


## Caminho mais curto (4 direções). Se o destino bloqueia, vai até um vizinho dele.
func caminho(de: Vector2i, para: Vector2i) -> Array[Vector2i]:
	var alvos: Array[Vector2i] = []
	if passavel(para):
		alvos.append(para)
	else:
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if passavel(para + d):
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
			if passavel(n) and not veio.has(n):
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
