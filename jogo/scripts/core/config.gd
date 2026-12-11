class_name Config
extends RefCounted
## Opções do jogo (não fazem parte do save): ficam em user://config.cfg.
## Hoje: nível dos efeitos visuais da batalha ("completo" ou "reduzido").
## Testes trocam `caminho` para nunca mexer na configuração real.

static var caminho := "user://config.cfg"
static var _carregado := false
static var _efeitos := "completo"


static func _garantir() -> void:
	if _carregado:
		return
	_carregado = true
	var cf := ConfigFile.new()
	if cf.load(caminho) == OK:
		var v := String(cf.get_value("video", "efeitos", "completo"))
		_efeitos = v if v in ["completo", "reduzido"] else "completo"


static func efeitos() -> String:
	_garantir()
	return _efeitos


static func efeitos_completos() -> bool:
	return efeitos() == "completo"


static func definir_efeitos(v: String) -> void:
	_garantir()
	_efeitos = v if v in ["completo", "reduzido"] else "completo"
	var cf := ConfigFile.new()
	cf.load(caminho)  # mantém outras opções que existirem
	cf.set_value("video", "efeitos", _efeitos)
	cf.save(caminho)


## Esquece o que está na memória (o próximo acesso relê o arquivo).
static func recarregar() -> void:
	_carregado = false
	_efeitos = "completo"
