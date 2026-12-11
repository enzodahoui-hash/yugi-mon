class_name Modos
## Modos de batalha (data/modos_batalha.json): tamanho dos times, rodadas, cartas, captura,
## fuga, clima, regras extras e recompensas. A tela de batalha se adapta ao modo.

static var _modos: Dictionary = {}


static func todos() -> Dictionary:
	if _modos.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/modos_batalha.json"))
		_modos = d.modos if d is Dictionary else {}
	return _modos


static func modo(id: String) -> Dictionary:
	return todos().get(id, {})


static var _adv: Dictionary = {}


## Mago adversário (data/adversarios.json).
static func adversario(id: String) -> Dictionary:
	if _adv.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/adversarios.json"))
		_adv = d.adversarios if d is Dictionary else {}
	return _adv.get(id, {})
