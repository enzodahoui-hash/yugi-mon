class_name Config
extends RefCounted
## Opções do jogo (não fazem parte do save): ficam em user://config.cfg.
## Hoje: nível dos efeitos visuais da batalha ("completo" ou "reduzido").
## Testes trocam `caminho` para nunca mexer na configuração real.

static var caminho := "user://config.cfg"
static var _carregado := false
static var _efeitos := "completo"
## Acessibilidade: janela maior (0,5 s) para o desvio perfeito nas raids.
static var _janela_maior := false


static func _garantir() -> void:
	if _carregado:
		return
	_carregado = true
	var cf := ConfigFile.new()
	if cf.load(caminho) == OK:
		var v := String(cf.get_value("video", "efeitos", "completo"))
		_efeitos = v if v in ["completo", "reduzido"] else "completo"
		_janela_maior = bool(cf.get_value("acessibilidade", "janela_desvio_maior", false))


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


static func janela_maior() -> bool:
	_garantir()
	return _janela_maior


static func definir_janela_maior(v: bool) -> void:
	_garantir()
	_janela_maior = v
	var cf := ConfigFile.new()
	cf.load(caminho)
	cf.set_value("acessibilidade", "janela_desvio_maior", v)
	cf.save(caminho)


## Esquece o que está na memória (o próximo acesso relê o arquivo).
static func recarregar() -> void:
	_carregado = false
	_efeitos = "completo"
	_janela_maior = false
