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
## Captura dos Místicos comuns: "classica" (escolher o selo) ou "arremesso" (a tela da H7).
## Lendárias na natureza (nível 50+) e raids sempre usam o arremesso.
static var _captura := "classica"
## Animações (Fase J): "completas" ou "reduzidas" (sem balanço, paralaxe e câmera de cinema;
## a respiração e as ações continuam). Para PCs fracos, celular e quem enjoa com movimento.
static var _animacoes := "completas"
## K3: depois de vencer um selvagem, o selo padrão é jogado sozinho (ligada por padrão).
static var _captura_auto := false  # desligada: a janela deixa escolher fruta e selo
## Vídeo e interface (menu de Configurações).
static var _tela_cheia := false
static var _vsync := true
static var _minimapa := true
## Som: volume de cada canal (0 a 100) e o botão de calar tudo.
const VOLUMES := {"Musica": 60, "Efeitos": 80, "Vozes": 70, "Interface": 60}
static var _volumes := VOLUMES.duplicate()
static var _mudo := false


static func _garantir() -> void:
	if _carregado:
		return
	_carregado = true
	var cf := ConfigFile.new()
	if cf.load(caminho) == OK:
		var v := String(cf.get_value("video", "efeitos", "completo"))
		_efeitos = v if v in ["completo", "reduzido"] else "completo"
		_janela_maior = bool(cf.get_value("acessibilidade", "janela_desvio_maior", false))
		var an := String(cf.get_value("acessibilidade", "animacoes", "completas"))
		_animacoes = an if an in ["completas", "reduzidas"] else "completas"
		var cp := String(cf.get_value("jogo", "captura", "classica"))
		_captura = cp if cp in ["classica", "arremesso"] else "classica"
		_captura_auto = bool(cf.get_value("jogo", "captura_automatica_v2", false))  # chave nova: começa desligada para todos
		_tela_cheia = bool(cf.get_value("video", "tela_cheia", false))
		_vsync = bool(cf.get_value("video", "vsync", true))
		_minimapa = bool(cf.get_value("interface", "minimapa", true))
		for c in VOLUMES:
			_volumes[c] = clampi(int(cf.get_value("audio", String(c).to_lower(), VOLUMES[c])), 0, 100)
		_mudo = bool(cf.get_value("audio", "mudo", false))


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


static func animacoes_completas() -> bool:
	_garantir()
	return _animacoes == "completas"


static func definir_animacoes(v: String) -> void:
	_garantir()
	_animacoes = v if v in ["completas", "reduzidas"] else "completas"
	var cf := ConfigFile.new()
	cf.load(caminho)
	cf.set_value("acessibilidade", "animacoes", _animacoes)
	cf.save(caminho)


static func captura_arremesso() -> bool:
	_garantir()
	return _captura == "arremesso"


static func definir_captura(v: String) -> void:
	_garantir()
	_captura = v if v in ["classica", "arremesso"] else "classica"
	var cf := ConfigFile.new()
	cf.load(caminho)
	cf.set_value("jogo", "captura", _captura)
	cf.save(caminho)


static func captura_automatica() -> bool:
	_garantir()
	return _captura_auto


static func definir_captura_automatica(v: bool) -> void:
	_garantir()
	_captura_auto = v
	var cf := ConfigFile.new()
	cf.load(caminho)
	cf.set_value("jogo", "captura_automatica_v2", v)
	cf.save(caminho)


static func _gravar(secao: String, chave: String, valor) -> void:
	var cf := ConfigFile.new()
	cf.load(caminho)
	cf.set_value(secao, chave, valor)
	cf.save(caminho)


static func tela_cheia() -> bool:
	_garantir()
	return _tela_cheia


static func definir_tela_cheia(v: bool) -> void:
	_garantir()
	_tela_cheia = v
	_gravar("video", "tela_cheia", v)
	aplicar_video()


static func vsync() -> bool:
	_garantir()
	return _vsync


static func definir_vsync(v: bool) -> void:
	_garantir()
	_vsync = v
	_gravar("video", "vsync", v)
	aplicar_video()


static func minimapa() -> bool:
	_garantir()
	return _minimapa


static func definir_minimapa(v: bool) -> void:
	_garantir()
	_minimapa = v
	_gravar("interface", "minimapa", v)


static func volume(canal: String) -> int:
	_garantir()
	return int(_volumes.get(canal, 100))


static func definir_volume(canal: String, v: int) -> void:
	_garantir()
	_volumes[canal] = clampi(v, 0, 100)
	_gravar("audio", canal.to_lower(), _volumes[canal])


static func mudo() -> bool:
	_garantir()
	return _mudo


static func definir_mudo(v: bool) -> void:
	_garantir()
	_mudo = v
	_gravar("audio", "mudo", v)


## Aplica tela cheia e V-Sync na janela (sem efeito nos testes sem janela).
static func aplicar_video() -> void:
	_garantir()
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if _tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if _vsync else DisplayServer.VSYNC_DISABLED)


## Esquece o que está na memória (o próximo acesso relê o arquivo).
static func recarregar() -> void:
	_carregado = false
	_efeitos = "completo"
	_janela_maior = false
	_captura = "classica"
	_animacoes = "completas"
	_captura_auto = false
	_tela_cheia = false
	_vsync = true
	_minimapa = true
	_volumes = VOLUMES.duplicate()
	_mudo = false
