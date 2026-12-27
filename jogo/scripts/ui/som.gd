class_name Som
extends RefCounted
## Som do jogo (Fase O1): efeitos, gritos das criaturas, música e vinhetas. Chame de qualquer lugar:
##   Som.efeito("moeda")   Som.voz("brasalim")   Som.base("reino_fogo")   Som.jingle("vitoria")
## Arquivo que não existe = silêncio, sem erro. Volumes ficam em Config (aba Áudio das Opções).
##
## Música: `base` é a do lugar (mapa ou menu). Uma tela que tem música própria (batalha, raid)
## chama `entrar(self, id)`; quando ela sai da árvore, a música do lugar volta de onde parou.

const PASTA_FX := "res://audio/sfx/%s.wav"
const PASTA_VOZ := "res://audio/vozes/%s.wav"
const PASTA_MUSICA := "res://audio/musica/%s.ogg"
const CANAIS := ["Musica", "Efeitos", "Vozes", "Interface"]
const TROCA_S := 1.0          ## segundos para uma música virar a outra
const REPETICAO_MS := 45      ## o mesmo efeito duas vezes nesse intervalo toca uma só

## Ajuste de cada efeito (dB) em volta do volume da categoria: os arquivos têm todos o mesmo pico.
const AJUSTE := {
	"ui_clique": -13.0, "ui_abrir": -11.0, "ui_fechar": -12.0, "ui_erro": -10.0, "passo": -21.0, "batida_mina": -13.0,
	"moeda": -10.0, "aco": -9.0, "recompensa": -8.0, "doce": -8.0, "critico": -5.0, "golpe_metal": -7.0, "golpe_eletrico": -8.0,
	"golpe_neve": -7.0, "arremesso": -8.0, "captura_tremer": -6.0, "carta": -9.0, "buff": -9.0, "debuff": -9.0, "cura": -8.0,
	"suspense": -7.0, "batimento": -2.0, "bau_estouro": -3.0, "porta": -11.0, "encontro": -10.0, "bonus": -11.0, "viagem": -9.0,
	"totem_girar": -11.0, "login": -9.0, "nivel": -10.0, "premio_epico": -8.0, "premio_lendario": -6.0, "conquista": -10.0, "evolucao": -8.0,
}
const INTERFACE := ["ui_clique", "ui_abrir", "ui_fechar", "ui_erro", "selo_gravar"]
## Quem toca se a faixa pedida não existir.
const RESERVA := {
	"mansao": "casa", "fenda": "batalha_raid", "criacao": "menu", "tema_principal": "menu", "ginasio": "escola",
	"reino_ozne_noite": "reino_ozne_dia",
}
const LOJAS := ["int_mercado", "int_alquimista", "int_ferreiro", "int_joalheria", "int_moveis", "int_taverna"]

# o que foi pedido por último (os testes conferem por aqui, com ou sem placa de som)
static var ultimo_efeito := ""
static var ultima_voz := ""
static var ultimo_jingle := ""
static var tocando := ""        ## música que deve estar soando agora ("" = silêncio)
static var contagem := {}       ## efeito → quantas vezes tocou

static var _base := ""
static var _pilha: Array = []   ## [{dono: id do nó, id: música}]
static var _ultimo_ms := {}
static var _no: Tocador


# ================================================================ pedidos

static func efeito(id: String, vol_db := 0.0, tom := 1.0, variar := 0.05) -> void:
	var agora := Time.get_ticks_msec()
	if agora - int(_ultimo_ms.get(id, -9999)) < REPETICAO_MS:
		return
	_ultimo_ms[id] = agora
	ultimo_efeito = id
	contagem[id] = int(contagem.get(id, 0)) + 1
	var t := _tocador()
	if t:
		t.tocar(PASTA_FX % id, "Interface" if id in INTERFACE else "Efeitos", float(AJUSTE.get(id, -6.0)) + vol_db, tom * randf_range(1.0 - variar, 1.0 + variar))


## Golpe de um elemento (cai no neutro se o elemento não tiver som próprio).
static func golpe(elemento: String, vol_db := 0.0, tom := 1.0) -> void:
	var id := "golpe_" + elemento
	efeito(id if ResourceLoader.exists(PASTA_FX % id) else "golpe_neutro", vol_db, tom)


static func voz(especie: String, vol_db := 0.0, tom := 1.0) -> void:
	ultima_voz = especie
	var t := _tocador()
	if t:
		t.tocar(PASTA_VOZ % especie, "Vozes", vol_db - 7.0, tom * randf_range(0.98, 1.02))


## Grito de uma criatura: a brilhante canta um pouco mais agudo.
static func voz_de(m: Mistico, vol_db := 0.0, tom := 1.0) -> void:
	if m:
		voz(m.especie_id, vol_db, tom * (1.06 if m.cintilante else 1.0))


## Música do lugar. Pedir a mesma de novo não recomeça.
static func base(id: String) -> void:
	_base = id
	_aplicar()


## Música de uma tela, enquanto ela existir. id "" = silêncio.
static func entrar(dono: Node, id: String) -> void:
	for p in _pilha:
		if p.dono == dono.get_instance_id():
			p.id = id
			_aplicar()
			return
	var chave := dono.get_instance_id()
	_pilha.append({"dono": chave, "id": id})
	dono.tree_exited.connect(func(): sair(chave), CONNECT_ONE_SHOT)
	_aplicar()


static func sair(chave: int) -> void:
	_pilha = _pilha.filter(func(p): return p.dono != chave)
	_aplicar()


## Vinheta curta por cima (vitória, captura, revelação): a música abaixa e volta sozinha.
static func jingle(id: String) -> void:
	ultimo_jingle = id
	var t := _tocador()
	if t:
		t.tocar_jingle(PASTA_MUSICA % id)


## Música de cada mapa. `noite`: no Reino de Ozne, à noite no relógio de verdade, toca a versão noturna.
static func musica_do_mapa(id: String, noite := false) -> String:
	if id == "reino_inicial":
		return "reino_ozne_noite" if noite else "reino_ozne_dia"
	if id.begins_with("reino_") or id == Ermo.MAPA:
		return id
	if id.begins_with("casa_mansao"):
		return existente("mansao")
	if id.begins_with("casa_"):
		return "casa"
	if id.begins_with("int_escola") or id.begins_with("int_ginasio"):
		return "escola"
	if id.begins_with("int_mina") or id.begins_with("int_covil"):
		return "mina"
	if id.begins_with("int_fendas") or id.begins_with("int_torre"):
		return "reino_ozne_noite"
	for l in LOJAS:
		if id.begins_with(l):
			return "loja"
	return "casa"


static func eh_noite() -> bool:
	var h := int(Time.get_time_dict_from_system().hour)
	return h >= 19 or h < 6


static func existente(id: String) -> String:
	if id == "" or ResourceLoader.exists(PASTA_MUSICA % id):
		return id
	return existente(String(RESERVA[id])) if RESERVA.has(id) else ""


# ================================================================ volumes

static func preparar_canais() -> void:
	for c in CANAIS:
		if AudioServer.get_bus_index(c) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, c)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:  # muitos sons juntos não estouram a caixa de som
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, lim)
	aplicar_volumes()


static func aplicar_volumes() -> void:
	AudioServer.set_bus_mute(0, Config.mudo())
	for c in CANAIS:
		var i := AudioServer.get_bus_index(c)
		if i >= 0:
			var v := Config.volume(c) / 100.0
			AudioServer.set_bus_mute(i, v <= 0.0)
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, pow(v, 1.6))))


# ================================================================ por dentro

static func _aplicar() -> void:
	var id := existente(String(_pilha[-1].id) if not _pilha.is_empty() else _base)
	if id == tocando:
		return
	tocando = id
	var t := _tocador()
	if t:
		t.trocar_musica(id)


## O nó que toca, criado na primeira vez. Sem janela (testes) não há nó: só os registros.
static func _tocador() -> Tocador:
	if _no != null and is_instance_valid(_no):
		return _no
	if DisplayServer.get_name() == "headless":
		return null
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null:
		return null
	preparar_canais()
	_no = Tocador.new()
	_no.name = "Som"
	arvore.root.add_child.call_deferred(_no)
	return _no


class Tocador extends Node:
	const VOZES_SIMULTANEAS := 14
	var _livres: Array[AudioStreamPlayer] = []
	var _musicas: Array[AudioStreamPlayer] = []   # duas: uma entra enquanto a outra sai
	var _ids := ["", ""]
	var _niveis := [0.0, 0.0]
	var _atual := 0
	var _vinheta: AudioStreamPlayer
	var _abaixa := 1.0
	var _posicao := {}     # onde cada música parou
	var _vez := 0
	var _cache := {}
	const MUSICAS_NA_WEB := 4
	var _recentes: Array = []

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		for i in VOZES_SIMULTANEAS:
			var p := AudioStreamPlayer.new()
			add_child(p)
			_livres.append(p)
		for i in 2:
			var p := AudioStreamPlayer.new()
			p.bus = "Musica"
			p.volume_db = -80.0
			add_child(p)
			_musicas.append(p)
		_vinheta = AudioStreamPlayer.new()
		_vinheta.bus = "Musica"
		add_child(_vinheta)

	func _ready() -> void:
		if Som.tocando != "":
			trocar_musica(Som.tocando)
		# clique em qualquer botão do jogo, os que já existem e os que nascerem
		get_tree().node_added.connect(_ligar_botao)
		for b in get_tree().root.find_children("*", "BaseButton", true, false):
			_ligar_botao(b)

	func _ligar_botao(n: Node) -> void:
		if n is BaseButton and not n.pressed.is_connected(_clique):
			n.pressed.connect(_clique)

	func _clique() -> void:
		Som.efeito("ui_clique")

	func _som(caminho: String) -> AudioStream:
		if not _cache.has(caminho):
			_cache[caminho] = load(caminho) if ResourceLoader.exists(caminho) else null
		return _cache[caminho]

	func tocar(caminho: String, canal: String, db: float, tom: float) -> void:
		if not is_inside_tree():
			return
		var s := _som(caminho)
		if s == null:
			return
		var p: AudioStreamPlayer = null
		for q in _livres:
			if not q.playing:
				p = q
				break
		if p == null:  # tudo ocupado: corta o mais antigo
			p = _livres[_vez]
			_vez = (_vez + 1) % _livres.size()
		p.stream = s
		p.bus = canal
		p.volume_db = db
		p.pitch_scale = clampf(tom, 0.3, 3.0)
		p.play()

	func trocar_musica(id: String) -> void:
		if not is_inside_tree():
			return
		var novo := 1 - _atual
		if id != "" and _ids[_atual] == id:
			return
		if id != "" and _ids[novo] == id and _musicas[novo].playing:
			_atual = novo  # voltou antes de a outra sumir: só inverte
			set_process(true)
			return
		_guardar(novo)
		_musicas[novo].stop()
		_ids[novo] = id
		_niveis[novo] = 0.0
		_atual = novo
		if id != "":
			var s := _som(Som.PASTA_MUSICA % id)
			if s is AudioStreamOggVorbis:
				s.loop = true
			_musicas[novo].stream = s
			_usar_recente(id)
			_musicas[novo].volume_db = -80.0
			if s:
				_musicas[novo].play(float(_posicao.get(id, 0.0)))
		set_process(true)

	## No navegador cada música tocada fica aberta na memória (uns 20 MB) e o motor não solta sozinho:
	## guarda as 4 últimas e solta as outras, para o jogo aberto a noite inteira não pesar.
	func _usar_recente(id: String) -> void:
		if not OS.has_feature("web"):
			return
		_recentes.erase(id)
		_recentes.append(id)
		var k := 0
		while _recentes.size() > MUSICAS_NA_WEB and k < _recentes.size():
			var velha: String = _recentes[k]
			if velha in _ids:
				k += 1
				continue
			_recentes.remove_at(k)
			var s: AudioStream = _cache.get(Som.PASTA_MUSICA % velha)
			_cache.erase(Som.PASTA_MUSICA % velha)
			if s:
				for p in _musicas:
					if p.stream == s:
						p.stream = null
				JavaScriptBridge.eval("(function(){try{GodotAudio.sample_driver.removeStream('%d')}catch(e){}})()" % s.get_instance_id())

	func _guardar(i: int) -> void:
		if _ids[i].begins_with("batalha"):
			return  # batalha começa sempre do começo
		if _ids[i] != "" and _musicas[i].playing:
			_posicao[_ids[i]] = _musicas[i].get_playback_position()

	func tocar_jingle(caminho: String) -> void:
		var s := _som(caminho)
		if s == null or not is_inside_tree():
			return
		_vinheta.stream = s
		_vinheta.volume_db = 1.0
		_vinheta.play()
		set_process(true)

	func _process(dt: float) -> void:
		dt = minf(dt, 0.1)
		var alvo_abaixa := 0.12 if _vinheta.playing else 1.0
		_abaixa = move_toward(_abaixa, alvo_abaixa, dt * (5.0 if alvo_abaixa < _abaixa else 0.9))
		var parado := _abaixa == alvo_abaixa and not _vinheta.playing
		for i in 2:
			var alvo := 1.0 if i == _atual and _ids[i] != "" else 0.0
			_niveis[i] = move_toward(_niveis[i], alvo, dt / Som.TROCA_S)
			if _niveis[i] != alvo:
				parado = false
			_musicas[i].volume_db = linear_to_db(maxf(0.0001, sin(_niveis[i] * PI / 2.0) * _abaixa))
			if _niveis[i] <= 0.0 and i != _atual and _musicas[i].playing:
				_guardar(i)
				_musicas[i].stop()
				_ids[i] = ""
		if parado:
			set_process(false)
