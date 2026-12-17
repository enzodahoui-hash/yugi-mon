class_name Inventario
extends RefCounted
## Itens e moedas do jogador (GDD 8 e 9).

signal mudou

var aco_negro := 0      # moeda comum
var essencia_arcana := 0  # moeda rara
var essencia_mistica := 0  # moeda da Árvore Arcana (Fase N)
var itens: Dictionary = {}  # id -> quantidade
var cartas: Dictionary = {}  # id -> quantidade (coleção/álbum)


func adicionar(id: String, qtd := 1) -> void:
	itens[id] = itens.get(id, 0) + qtd
	mudou.emit()


func quantidade(id: String) -> int:
	return itens.get(id, 0)


func remover(id: String, qtd := 1) -> bool:
	if qtd <= 0:
		return true
	if quantidade(id) < qtd:
		return false
	itens[id] -= qtd
	if itens[id] == 0:
		itens.erase(id)
	mudou.emit()
	return true


func gastar_aco(v: int) -> bool:
	if aco_negro < v:
		return false
	aco_negro -= v
	mudou.emit()
	return true


func to_dict() -> Dictionary:
	return {"aco_negro": aco_negro, "essencia_arcana": essencia_arcana, "essencia_mistica": essencia_mistica, "itens": itens, "cartas": cartas}


static func from_dict(d: Dictionary) -> Inventario:
	var inv := Inventario.new()
	inv.aco_negro = int(d.get("aco_negro", 0))
	inv.essencia_arcana = int(d.get("essencia_arcana", 0))
	inv.essencia_mistica = int(d.get("essencia_mistica", 0))
	for k in d.get("itens", {}):
		inv.itens[k] = int(d.itens[k])
	for k in d.get("cartas", {}):
		inv.cartas[k] = int(d.cartas[k])
	return inv
