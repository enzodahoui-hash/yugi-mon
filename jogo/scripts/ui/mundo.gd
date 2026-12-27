extends Control
## Mundo explorável em pixel art (GDD 3, 4.4, 6, 8, 10, 12).
## Tiles de 16 px desenhados em escala 3x. Chão pré-montado numa textura
## (2 quadros para a água), objetos e personagens ordenados por profundidade.
## Movimento por WASD/setas ou clique; [E] interage; portas levam a outros mapas.

const ESC := 3
const T := 16 * ESC  # tamanho do tile na tela
const PASSO := 0.17  # segundos por passo (24/12: era 0.15; o dono achou o boneco rápido demais a pé)
const ARTE := "res://arte/mapa/"

var jogador: Jogador
var mapa: Mapa
var rng := RandomNumberGenerator.new()
var pos := Vector2i.ZERO
var pos_vis := Vector2.ZERO
var direcao := Vector2i.DOWN
var caminho: Array[Vector2i] = []
var _cooldown_passo := 0.0
var _alvo_interacao := Vector2i(-1, -1)
var _t := 0.0
var _passos := 0
var camera := Vector2.ZERO
var _cam_sobe := 0.0  # quanto a câmera sobe para mostrar o prédio grande à frente (px, suavizado)
const AUTOSALVAR_A_CADA := 120.0  # segundos explorando
var _tempo_autosave := 0.0
var aviso_salvando: Label
const MINI_POS := Vector2(1038, 504)
var painel_minimapa: PanelContainer
var btn_lugares: Button
## Os testes com janela desligam o teclado e o mouse reais (o dono pode estar usando o PC).
var entrada_real := true
## Mineração: 3 golpes de picareta por batida; impacto solta faíscas, lascas e poeira.
const GOLPES_POR_BATIDA := 3
const COR_PEDRA := {"branca": Color("#e8e4f0"), "verde": Color("#6fd08a"), "azul": Color("#5ab4ff"),
	"vermelha": Color("#ff6a5a"), "amarela": Color("#ffd65a")}
var _fx_mina: Array = []        # partículas {p, v, vida, max, cor, tam, tipo}
var _textos_mina: Array = []    # textos flutuando {p, txt, cor, vida, grande}
var _fase_golpe_ant := 0.0
var _tremor_pedra := 0.0
var _tique := 0.0
var revelado := PackedByteArray()
var pedras := {}  # "x,y" -> PedraMineracao
## Vigília: o mago trabalha sozinho (mina ou grama alta). null = parada.
var vigilia: Vigilia = null
var painel_vigilia: PanelContainer
var _vig_titulo: Label
var _vig_info: Label
var _vig_selos: Button  # troca os selos com a vigília rodando (só na grama)
var _avisos_vigilia: Array = []
var _vig_salvar := 0.0
var _vig_busca := 0.0
var _vig_painel_t := 0.0
var _fps_antes := -1
var _pular_recarga := false
var minerando := Vector2i(-1, -1)
var _progresso_batida := 0.0
var bloqueado := false
## A Diretora já apresentou a vaga de aprendiz nesta sessão (se o jogador fechar sem escolher,
## a escolha continua no estábulo e ela volta a falar na próxima vez que o jogo abrir).
var _vaga_apresentada := false
var _tempo_fendas := 0.0  # a cada 30 s confere se uma fenda de raid abriu ou fechou
var _zona_atual := ""

# arte
var _tex := {}  # nome -> Texture2D
var _chao: Array[Texture2D] = []
var _objetos: Array = []  # [{y, tex, rect, cel, tipo}]
var _luzes: Array = []  # [{p: Vector2 (mundo), r: float, cor: Color}]
var _fumacas: Array = []  # pontos (mundo) de onde sai fumaça: telhado das casas
var _borboletas: Array = []
var _minimapa_img: Image
var _minimapa_tex: ImageTexture
var _mini_chao: Image
var lugares: Array[Dictionary] = []  # lugares da cidade (Lugares.da_cidade), com o ponto da faixa do nome
var _agua_viva: Texture2D  # brilhos e espuma da água, 4 quadros numa folha 2x2 (chão pintado)

# interface
var mundo_cv: Control
var efeitos_cv: Control
## Névoa de exploração: 1 pixel por tile, esticada com filtro suave (borda em degradê, sem quadrados).
var nevoa_cv: Control
var _nevoa_img: Image
var _nevoa_tex: ImageTexture
const COR_NEVOA := Color(0.04, 0.03, 0.09)
var companheiro: Mistico  # quem segue o mago (desenhado junto com o mundo, no tamanho dele)
var _comp_olha := -1.0
var _comp_vis := Vector2.INF
var hud_info: Label
var hud_moedas: HBoxContainer  # botões: Aço, Selos e Time
var hud_xp: ProgressBar
var hud_missao: RichTextLabel
var barra_mina: ProgressBar
var barra_mina_lbl: Label
var barra_mina_dica: Label
var marca_golpe: Control  # o trecho dourado da barra (golpe certeiro)
var _zona_golpe := Vector2(0.6, 0.14)  # começo e largura, em fração da barra
var _tentou_golpe := false
var _acertou_golpe := false
var _batida_rapida := false
var rng_visual := RandomNumberGenerator.new()  # onde cai o dourado: não mexe no sorteio das recompensas
var _vig_instante := -1.0  # ponto da Vigília em que caiu a batida alcançada de uma vez
var painel_mina: PanelContainer
var toasts: VBoxContainer
var camada_modal: Control
var dica: Label
var faixa_zona: PanelContainer
var faixa_zona_lbl: Label
var minimapa: Control
var btn_mini_zoom: Button
var btn_mapa: Button
var veu: ColorRect


var _acoes: AcoesInterior
var festa_ui: FestaUI  # festa da época: neve, árvore, montes, botão do HUD
var semana_ui: SemanaUI  # tipo do dia, evento do fim de semana, Pregoeiro
var passos_ui: PassosUI
var cronica_ui: CronicaUI  # a história: pistas, perseguições, agentes do Eclipse, balões de quem tem missão
var torre_ui: TorreSemFimUI  # Torre sem Fim (nível 45) e efeitos dos marcos do mago
var desafio_mes_ui: DesafioMesUI  # Desafio do Mês: 12 andares com regras
var enigma_ui: EnigmaUI  # Enigma de Duelo do dia
var rivais_ui: RivaisUI  # Vela, Darian e o mago de outra Ordem: duelo marcado da semana
var circuito_ui: CircuitoUI  # Circuito dos Magos: séries de 5 duelos
var guilda_ui: GuildaUI  # Procurados, serviços e posto da Guilda
var montarias_ui: MontariasUI
var btn_montar: Button
var andarilhos_ui: AndarilhosUI  # magos que andam entre as torres
var ginasios_ui: GinasiosUI  # Torres (ginásios de rua) e raids em cima delas
var _aura_t := -9.0  # aura das relíquias (ui/aura_mago.gd)
var _aura_grau := 0
var _aura_cor := Color.WHITE
var cerco_ui: CercoUI  # cerco de domingo: bandeiras no castelo, tela e lutas (core/cerco.gd)
var baus_ui: BausUI  # baús do dia espalhados pelos reinos e o Mapa do Tesouro (core/baus_mundo.gd)
var invasao_ui: InvasaoUI  # Alfas dourados no mapa por 10 minutos (core/invasao.gd)
var ermo_ui: ErmoUI  # o lugar sombrio do nível 40 (core/ermo.gd)
var ultimo_fim := -1  # como acabou a última luta com criatura selvagem (Batalha.Estado)
var rua_ui: RuaUI  # a Vela na porta da Arena e o Darian com um duelo por dia
var falas_ui: FalasUI  # balões dos moradores por perto
var _conhecidos_salvos := -1
var casa_ui: CasaUI  # Fase M: casa do jogador (decorar, armazém, loja de móveis, companheiro)
## Fase K: totem girando (animação curta), HUD dos itens de tempo e o retorno da expedição.
var toque: ControleToque    # joystick e botão de ação (celular)
var painel_missao: PanelContainer
var barra_hud: HBoxContainer
var _escala_feita := 1.0
var foto_ativa := false       # Modo Foto (ui/modo_foto.gd): câmera solta e aproximação
var foto_zoom := 1.0
var foto_desvio := Vector2.ZERO
var _giros_totem := {}  # "x,y" -> tempo restante da animação
var hud_efeitos: HBoxContainer
var _tempo_hud_efeitos := 0.0
var retorno_expedicao: Array = []
var btn_rastreio: Button
var _tex_lanterna: GradientTexture2D


func _ready() -> void:
	_acoes = AcoesInterior.new(self)
	circuito_ui = CircuitoUI.new(self)
	rivais_ui = RivaisUI.new(self)
	enigma_ui = EnigmaUI.new(self)
	desafio_mes_ui = DesafioMesUI.new(self)
	torre_ui = TorreSemFimUI.new(self)
	casa_ui = CasaUI.new(self)
	festa_ui = FestaUI.new(self)
	semana_ui = SemanaUI.new(self)
	passos_ui = PassosUI.new(self)
	cronica_ui = CronicaUI.new(self)
	guilda_ui = GuildaUI.new(self)
	ginasios_ui = GinasiosUI.new(self)
	andarilhos_ui = AndarilhosUI.new(self)
	rua_ui = RuaUI.new(self)
	ermo_ui = ErmoUI.new(self)
	invasao_ui = InvasaoUI.new(self)
	cerco_ui = CercoUI.new(self)
	baus_ui = BausUI.new(self)
	montarias_ui = MontariasUI.new(self)
	falas_ui = FalasUI.new(self)
	rng.randomize()
	Dados.garantir()
	Tema.aplicar(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	if jogador == null:
		jogador = Jogador.carregar()
	if jogador == null:
		jogador = Jogador.novo("Aprendiz", "fogo", rng)
	if Missoes.ativas(jogador).is_empty() and jogador.missoes.is_empty():
		Missoes.iniciar(jogador, "m01_primeira_captura")
	Missoes.atualizar_jornada(jogador)  # saves antigos também entram na Jornada dos Reinos
	Oficina.migrar(jogador)
	Passos.estado(jogador)  # save de antes: o que já estava aberto continua aberto
	var t_ped := Mercado.trocar_pedras(jogador)  # as pedras de evolução guardadas viram Aço e Gemas
	if Jogador.recuperado != "":
		jogador.avisos.append(Jogador.recuperado)
		Jogador.recuperado = ""
	if t_ped != "":
		jogador.avisos.append(t_ped)
	TorreSemFim.dar_marcos(jogador)  # prêmios de mostrar dos níveis 45 a 75
	var t_esp := Espiritos.verificar_presente(jogador)  # saves que já passaram do nível 15 ganham o primeiro espírito
	if t_esp != "":
		jogador.avisos.append(t_esp)
	for b in BausEspirito.verificar(jogador):  # saves que já passaram do 20 ganham o Dourado de boas-vindas
		jogador.avisos.append({"bau": b})
	_aplicar_espiritos()
	if not jogador.mundo.get("tutorial_visto", false):
		jogador.mundo["novato"] = true  # a interface começa simples (ver novato())
	_montar()
	_ligar_salvar_ao_sair()
	casa_ui.montar()
	festa_ui.montar()
	semana_ui.montar()
	passos_ui.montar()
	_entrar_mapa(String(jogador.mundo.get("mapa", "reino_inicial")), Vector2i(int(jogador.mundo.x), int(jogador.mundo.y)))
	_atualizar_hud()
	festa_ui.conferir_fim()
	# entrada com fade: cobre a montagem do mapa (nada de quadro cinza)
	veu.color.a = 1.0
	create_tween().tween_property(veu, "color:a", 0.0, 0.35)
	retorno_expedicao = Colecao.resolver_expedicao(jogador, rng)
	HoraEspecie.carregar(jogador)
	var volta := Descanso.chegar(jogador, Rotina.agora())
	if not retorno_expedicao.is_empty() or int(volta.ganhou) > 0:
		_autosalvar()
	if int(volta.fora) >= int(Descanso.cfg().tela_dias) and not novato():
		abrir_volta.call_deferred(int(volta.fora))
	elif not retorno_expedicao.is_empty():
		call_deferred("mostrar_retorno_expedicao", retorno_expedicao)
	if int(volta.ganhou) > 0 and int(volta.fora) < int(Descanso.cfg().tela_dias):
		_toast("Você descansou %d dia%s: XP em dobro nas próximas %d lutas." % [volta.fora, "" if int(volta.fora) == 1 else "s", Descanso.lutas(jogador)], Tema.BOM)
	if not jogador.mundo.get("tutorial_visto", false):
		jogador.mundo.tutorial_visto = true
		_autosalvar()
		await get_tree().process_frame
		_dialogo_ozne_intro()
	elif entrada_real and Rotina.presente_disponivel(jogador, Rotina.agora()):
		get_tree().create_timer(1.3).timeout.connect(func():  # o Presente do Dia se apresenta sozinho
			if is_inside_tree() and not bloqueado and Rotina.presente_disponivel(jogador, Rotina.agora()):
				abrir_rotina())


# ================================================================ mapas

## A música do lugar; em casa, a que o Piano Encantado escolheu.
func musica_daqui() -> String:
	if Casa.eh_casa(mapa.id) and MoveisVivos.musica(jogador) != "":
		return Som.existente(MoveisVivos.musica(jogador))
	return Som.musica_do_mapa(mapa.id, Som.eh_noite())


func _entrar_mapa(id: String, onde: Vector2i, na_chegada := false) -> void:
	_comp_vis = Vector2.INF
	var na_troca := mapa != null
	if na_troca:
		_salvar_estado_mundo()
	if id == "casa_jogador" or (id.begins_with("casa_jogador_") and id != Casa.mapa_do_nivel(jogador)):
		id = Casa.mapa_do_nivel(jogador)  # save antigo ou casa de um nível que já ficou para trás
		na_chegada = true
	if id.begins_with("casa_mansao_") and Casa.nivel(jogador) < 5:
		id = Casa.mapa_do_nivel(jogador)
		na_chegada = true
	mapa = Mapa.carregar(id)
	if Casa.eh_casa(mapa.id):
		Casa.montar(jogador, mapa.id)
		Casa.aplicar_moveis(jogador, mapa)
	Casa.aplicar_exterior(jogador, mapa)
	festa_ui.ao_entrar()  # antes do chão e dos objetos: a neve entra na arte deles
	semana_ui.ao_entrar()  # depois da festa, que limpa os extras do mapa
	ginasios_ui.ao_entrar()
	rua_ui.ao_entrar()
	ermo_ui.ao_entrar()
	invasao_ui.ao_entrar()
	cerco_ui.ao_entrar()
	baus_ui.ao_entrar()
	andarilhos_ui.ao_entrar()
	Companheiro.ao_visitar_reino(jogador, mapa.id)
	jogador.mundo.mapa = mapa.id
	Rastreio.registrar_visita(jogador, mapa.id, int(Time.get_unix_time_from_system()))
	MetaSemana.visitar(jogador, mapa.id, Rotina.agora())
	if mapa.id.begins_with("reino_") and mapa.id != "reino_inicial":
		Missoes.registrar(jogador, "visitar_reino", 1, [mapa.id.trim_prefix("reino_")])
	if mapa.id.begins_with("int_escola_") and mapa.id.ends_with("_saguao"):
		Missoes.registrar(jogador, "visitar_escola", 1, [mapa.id.trim_prefix("int_escola_").trim_suffix("_saguao")])
	if na_chegada and mapa.chegada != Vector2i(-1, -1):
		onde = mapa.chegada
	if not (mapa.passavel_voando(onde) if Montarias.flutua(jogador, mapa) else mapa.passavel(onde)):
		var s: Array[Vector2i] = mapa.encontrar("S")
		onde = s[0] if not s.is_empty() else Vector2i(mapa.largura / 2, mapa.altura / 2)
	pos = onde
	pos_vis = Vector2(pos)
	cronica_ui.ao_entrar()
	caminho.clear()
	minerando = Vector2i(-1, -1)
	_zona_atual = ""
	_carregar_estado_mundo()
	_montar_nevoa()
	_montar_chao()
	_montar_objetos()
	_montar_minimapa()
	_revelar()
	_checar_zona()
	Som.base(musica_daqui())
	_atualizar_fendas()
	minimapa.get_parent().visible = _minimapa_visivel()
	btn_lugares.visible = mapa.exterior
	_atualizar_camera()
	if casa_ui:
		casa_ui.ao_entrar()
	if na_troca:
		_autosalvar()


func _carregar_estado_mundo() -> void:
	revelado = PackedByteArray()
	revelado.resize(mapa.largura * mapa.altura)
	if not mapa.exterior:
		revelado.fill(1)
	else:
		var salvo: String = jogador.mundo.get("revelado_" + mapa.id, "")
		if salvo != "":
			var b := Marshalls.base64_to_raw(salvo)
			if b.size() == revelado.size():
				revelado = b
		# zonas seguras (cidades) já começam conhecidas
		for z in mapa.zonas:
			if (z.get("especies", []) as Array).is_empty():
				var rr: Array = z.ret
				for y in range(int(rr[1]), int(rr[3]) + 1):
					for x in range(int(rr[0]), int(rr[2]) + 1):
						if mapa.dentro(Vector2i(x, y)):
							revelado[y * mapa.largura + x] = 1
	pedras.clear()
	var agora := Time.get_unix_time_from_system()
	var cels_pedra: Array[Vector2i] = []
	for letra in PEDRA_LETRA:
		cels_pedra.append_array(mapa.encontrar(letra))
	for c in cels_pedra:
		var p := PedraMineracao.criar(_tipo_pedra(mapa.tile(c)))
		var k := _k(c)
		if jogador.mundo.pedras.has(_ks(c)):
			var d: Dictionary = jogador.mundo.pedras[_ks(c)]
			p.batidas_restantes = int(d.batidas)
			var falta := float(d.pronta_em) - agora
			if falta > 0:
				p.recarga_restante = falta
			elif p.batidas_restantes <= 0:
				p.batidas_restantes = int(p.dados().batidas)
		pedras[k] = p


func _salvar_estado_mundo() -> void:
	Colecao.marcar_expedicao(jogador)  # K7: só o tempo com o jogo fechado conta
	Descanso.marcar(jogador, Rotina.agora())
	jogador.mundo.mapa = mapa.id
	jogador.mundo.x = pos.x
	jogador.mundo.y = pos.y
	if mapa.exterior:
		jogador.mundo["revelado_" + mapa.id] = Marshalls.raw_to_base64(revelado)
	var agora := Time.get_unix_time_from_system()
	for k in pedras:
		var p: PedraMineracao = pedras[k]
		var pk: PackedStringArray = String(k).split(",")
		jogador.mundo.pedras[_ks(Vector2i(int(pk[0]), int(pk[1])))] = {"batidas": p.batidas_restantes, "pronta_em": agora + p.recarga_restante}


func salvar() -> void:
	_salvar_estado_mundo()
	if jogador.salvar():
		_toast("Jogo salvo.", Tema.BOM)


# salvamento automático e silencioso (troca de mapa, fim de batalha, fechar a janela)
func _autosalvar() -> void:
	if mapa == null or jogador == null:
		return
	_salvar_estado_mundo()
	_tempo_autosave = 0.0
	if jogador.salvar() and aviso_salvando and is_inside_tree():
		aviso_salvando.modulate.a = 1.0
		create_tween().tween_property(aviso_salvando, "modulate:a", 0.0, 1.2).set_delay(0.6)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_autosalvar()
	elif what == NOTIFICATION_APPLICATION_PAUSED:  # o celular pode fechar o jogo que ficou para trás
		_autosalvar()
	# Vigília com a janela minimizada ou atrás de outra: menos quadros, mesmo ritmo (conta pelo relógio)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and vigilia and _fps_antes < 0:
		_fps_antes = Engine.max_fps
		Engine.max_fps = int(Vigilia.cfg().get("fps_minimizado", 10))
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_restaurar_fps()


## No navegador, trocar de aba, bloquear a tela ou fechar salva na hora: depois disso a página pode não rodar mais.
var _js_sumiu: JavaScriptObject


func _ligar_salvar_ao_sair() -> void:
	if not OS.has_feature("web") or _js_sumiu != null:
		return
	_js_sumiu = JavaScriptBridge.create_callback(_pagina_sumiu)
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _js_sumiu)


func _pagina_sumiu(_args: Array) -> void:
	if not is_inside_tree() or String(JavaScriptBridge.eval("document.visibilityState")) != "hidden":
		return
	_autosalvar()
	# o Godot só passa o arquivo para o navegador no quadro seguinte, e página escondida não tem mais quadros:
	# o save vai direto para o mesmo lugar (o IndexedDB que o motor usa como disco)
	var texto := FileAccess.get_file_as_string(Jogador.caminho_save)
	if texto == "":
		return
	JavaScriptBridge.eval("""(function(k, t) {
		var q = indexedDB.open('/userfs');
		q.onsuccess = function() {
			var s = q.result.transaction('FILE_DATA', 'readwrite').objectStore('FILE_DATA'), g = s.get(k);
			g.onsuccess = function() {
				var v = g.result || {mode: 33206};
				v.timestamp = new Date();
				v.contents = new TextEncoder().encode(t);
				s.put(v, k);
			};
		};
	})(%s, %s)""" % [JSON.stringify(ProjectSettings.globalize_path(Jogador.caminho_save)), JSON.stringify(texto)])


func _exit_tree() -> void:
	if _js_sumiu != null:
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _js_sumiu)
		_js_sumiu = null


func _restaurar_fps() -> void:
	if _fps_antes >= 0:
		Engine.max_fps = _fps_antes
		_fps_antes = -1


func _k(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


## Chave salva no jogo: o reino inicial guarda só "x,y" (saves antigos); os outros mapas, "mapa:x,y".
func _ks(c: Vector2i) -> String:
	return _k(c) if mapa.id == "reino_inicial" else "%s:%d,%d" % [mapa.id, c.x, c.y]


## Letra da grade -> tipo de pedra de mineração.
const PEDRA_LETRA := {"w": "branca", "v": "verde", "8": "azul", "9": "vermelha", "0": "amarela"}


## Nos reinos, as pedras "8", "9" e "0" melhoram conforme o reino fica mais
## adiante na campanha do jogador (do 1º ao 7º reino da ordem dele).
func _tipo_pedra(letra: String) -> String:
	if mapa.reino == "" or not letra in "890":
		return PEDRA_LETRA[letra]
	if not Dados.reinos.nemesis.has(jogador.elemento_inicial):
		return "azul"
	var etapa := Campanha.ordem_reinos(jogador.elemento_inicial).find(mapa.reino) + 1
	var escada := ["verde", "azul", "azul", "vermelha", "vermelha", "amarela", "amarela"]
	if etapa == 1 and letra == "9":
		return "azul"  # a 1ª capital da campanha já tem verde E azul
	var deslocamento: int = {"8": 0, "9": 1, "0": 2}[letra]
	return escada[clampi(etapa - 1 + deslocamento - 1, 0, 6)] if etapa > 0 else "verde"


# ================================================================ arte: chão

func _textura(nome: String) -> Texture2D:
	var com_neve: Texture2D = festa_ui.textura(nome) if festa_ui else null
	if com_neve:
		return com_neve
	if not _tex.has(nome):
		var p := ARTE + nome + ".png"
		_tex[nome] = load(p) if ResourceLoader.exists(p) else null
	return _tex[nome]


func _montar_chao() -> void:
	_agua_viva = null  # a água do mapa anterior não pode continuar correndo dentro da sala
	if not mapa.exterior and mapa.casca != "":  # Fase I: a sala inteira é uma imagem (ou a casca provisória)
		var tex := Interiores.textura_casca(mapa)
		if Casa.eh_casa(mapa.id) and Decoracao.aceita(mapa.casca):  # piso e parede escolhidos pelo jogador
			tex = Decoracao.sala_do(jogador, mapa.id, mapa.casca)
		_chao.clear()
		_chao.append(tex)
		_chao.append(tex)
		_mini_chao = Image.create(mapa.largura, mapa.altura, false, Image.FORMAT_RGBA8)
		return
	if _chao_pintado():
		return
	var info = JSON.parse_string(FileAccess.get_file_as_string(ARTE + "chao.json"))
	var arq := ARTE + "chao.png"
	if mapa.tema != "" and ResourceLoader.exists(ARTE + "chao_%s.png" % mapa.tema):
		arq = ARTE + "chao_%s.png" % mapa.tema
	var atlas: Image = (load(arq) as Texture2D).get_image()
	if atlas.is_compressed():
		atlas.decompress()
	atlas.convert(Image.FORMAT_RGBA8)
	var tiles: Dictionary = info.tiles
	_chao.clear()
	for quadro in 2:
		var img := Image.create(mapa.largura * 16, mapa.altura * 16, false, Image.FORMAT_RGBA8)
		for y in mapa.altura:
			for x in mapa.largura:
				var c := Vector2i(x, y)
				var esc := _tile_chao(c, quadro, tiles)
				img.blit_rect(atlas, Rect2i(int(esc[0]) * 16, int(esc[1]) * 16, 16, 16), Vector2i(x * 16, y * 16))
		_chao.append(ImageTexture.create_from_image(img))
		if quadro == 0:
			# cores do minimapa: a média de cada tile do chão do próprio reino
			_mini_chao = img.duplicate()
			_mini_chao.resize(mapa.largura, mapa.altura, Image.INTERPOLATE_LANCZOS)


## Chão pintado por inteiro (ferramentas/gerar_chao_pintado.py): uma imagem por mapa e, à parte, só o que se mexe
## na água. Vale enquanto a grade for a mesma de quando ele foi pintado; se o mapa mudou, monta por tiles.
func _chao_pintado() -> bool:
	_agua_viva = null
	var base := ARTE + "chao/" + mapa.id
	if not mapa.exterior or not ResourceLoader.exists(base + ".png"):
		return false
	var indice = JSON.parse_string(FileAccess.get_file_as_string(ARTE + "chao/indice.json"))
	if not indice is Dictionary or String(indice.get(mapa.id, "")) != mapa.digital:
		return false
	_chao.clear()
	_chao.append(load(base + ".png"))
	_chao.append(_chao[0])
	_agua_viva = load(base + "_agua.png")
	_mini_chao = (load(base + "_mini.png") as Texture2D).get_image().duplicate()
	if _mini_chao.is_compressed():
		_mini_chao.decompress()
	_mini_chao.convert(Image.FORMAT_RGBA8)
	return true


func _mascara(c: Vector2i, iguais: String) -> int:
	var m := 0
	var bits := [[Vector2i.UP, 1], [Vector2i.RIGHT, 2], [Vector2i.DOWN, 4], [Vector2i.LEFT, 8]]
	for b in bits:
		var n: Vector2i = c + b[0]
		if not mapa.dentro(n) or mapa.chao_de(n) in iguais:
			m |= int(b[1])
	return m


## Piso de pedra encostado em grama, terra ou água vira meio-fio (pedras escuras e largas).
func _borda_da_praca(c: Vector2i) -> bool:
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var n: Vector2i = c + d
		if mapa.dentro(n) and not mapa.chao_de(n) in ":-":
			return true
	return false


func _tile_chao(c: Vector2i, quadro: int, tiles: Dictionary) -> Array:
	var h := absi(hash(c * 7919))
	var t := mapa.chao_de(c)
	if not mapa.exterior:
		match mapa.tile(c):
			"#":
				return tiles.borda[0]
			"W":
				return tiles.parede[0]
			"j":
				return tiles.parede[1]
			"E":
				return tiles.borda[0]
		return tiles.madeira[h % tiles.madeira.size()]
	match t:
		"~":
			var m := _mascara(c, "~_")
			var v := "agua%d_v" % quadro
			if m == 15 and tiles.has(v) and h % 4 > 0:
				return tiles[v][h % 4 - 1]
			return tiles["agua%d" % quadro][m]
		"_":
			return tiles.ponte[0]
		"=":
			return tiles.caminho[_mascara(c, "=:_")]
		":":
			if tiles.has("piso_borda") and _borda_da_praca(c):
				return tiles.piso_borda[0]
			if tiles.has("piso_var") and h % 9 < 2:
				return tiles.piso_var[(h / 9) % tiles.piso_var.size()]
			return tiles.piso_pedra[h % 2]
		"-":
			if tiles.has("lajota"):
				return tiles.lajota[c.y % 3]
			return tiles.piso_pedra[h % 2]
		"g":
			return tiles.cascalho[h % 3]
		"^":
			var topo := 0 if mapa.tile(c + Vector2i.UP) == "^" else 1
			var base := 0 if mapa.tile(c + Vector2i.DOWN) == "^" else 2
			return tiles.penhasco[topo | base]
		"\"":
			return tiles.grama_alta[h % tiles.grama_alta.size()]
		",":
			return tiles.flores[h % 3]
	return tiles.grama[h % 4] if h % 7 else tiles.flores[h % 3]


# ================================================================ arte: objetos

const SPRITE_1 := {
	"T": ["arvore_0", "arvore_1", "arvore_2", "arvore_0", "arvore_1", "arvore_3", "arvore_4"], "P": ["pinheiro_0", "pinheiro_1", "pinheiro_2"],
	"Y": ["arvore_outono", "arvore_outono_1"],
	"r": ["rocha"], "f": ["cerca_0"], "s": ["placa"], "l": ["poste"], "R": ["pilar"], "Q": ["pilar_quebrado"],
	"n": ["banco"], "q": ["poco"], "k": ["barris"], "h": ["cerca_viva_0", "cerca_viva_1"],
	"5": ["obj_agua_barco"], "6": ["obj_agua_redes"], "7": ["obj_agua_ancora"],
}
const SPRITE_1_INT := {"B": ["estante"], "c": ["cristais"], "A": ["bau"], "k": ["caldeirao"], "p": ["vaso"], "e": ["capacho"]}
const SPRITE_PREDIO := {
	"H": "casa_jogador_1", "M": "torre_ozne", "G": "salao_guilda", "E": "academia_arcana", "1": "mina_entrada", "3": "templo_ruina", "Z": "biblioteca", "J": "santuario", "V": "arena",
	"F": "fonte", "X": "portao", "U": "estatua",
}
## Objetos dos reinos que brilham (parte do nome -> cor da luz).
const LUZ_OBJ := {
	"ermo_lanterna": Color(0.4, 0.95, 0.78, 0.24), "ermo_cogumelo": Color(0.45, 0.9, 1.0, 0.16), "ermo_cristal": Color(0.72, 0.5, 1.0, 0.24),
	"lanterna": Color(1, 0.82, 0.45, 0.22), "tocha": Color(1, 0.7, 0.35, 0.24), "braseiro": Color(1, 0.55, 0.25, 0.26),
	"fogueira": Color(1, 0.6, 0.3, 0.26), "fenda_lava": Color(1, 0.45, 0.15, 0.22), "cristal": Color(0.65, 0.8, 1.0, 0.22),
	"caldeirao": Color(0.55, 1.0, 0.55, 0.16),
}
const SPRITE_PREDIO_INT := {"L": "cama", "t": "mesa", "g": "tapete"}


## Loja com fachada própria: procura a entrada logo abaixo do prédio e usa fachada_<tipo> se a arte existir.
func _fachada_loja(r: Rect2i) -> String:
	var ent := Interiores.entradas(mapa.id)
	for yy in [r.end.y, r.end.y - 1]:
		for xx in range(r.position.x, r.end.x):
			var info = ent.get("%d,%d" % [xx, yy])
			if info == null:
				continue
			var partes := String(info.get("mapa", "")).split("_")
			if partes.size() >= 2 and _textura("fachada_" + partes[1]) != null:
				return "fachada_" + partes[1]
	return ""


func _montar_objetos() -> void:
	_objetos.clear()
	_luzes.clear()
	_fumacas.clear()
	var visto := {}
	var regioes := SPRITE_PREDIO.duplicate() if mapa.exterior else SPRITE_PREDIO_INT.duplicate()
	if mapa.exterior:
		regioes["C"] = ""
		regioes["I"] = ""
		regioes["K"] = ""
	regioes.merge(mapa.predios, true)
	var simples: Dictionary = (SPRITE_1 if mapa.exterior else SPRITE_1_INT).duplicate()
	simples.merge(mapa.sprites, true)
	for y in mapa.altura:
		for x in mapa.largura:
			var c := Vector2i(x, y)
			if visto.has(c):
				continue
			var t := mapa.tile(c)
			if regioes.has(t):
				var cels := _regiao(c, t, visto)
				var r := _caixa(cels)
				var nome: String = regioes[t]
				var h := absi(hash(r.position))
				match t:
					"C":
						var lista_casas: Array = mapa.casas if not mapa.casas.is_empty() else ["casa_vermelha", "casa_verde", "casa_azul"]
						nome = lista_casas[(r.position.x * 7 + r.position.y * 13) % lista_casas.size()]
					"I":
						# nas capitais o sobrado usa a arte das casas do próprio reino
						nome = ["sobrado_0", "sobrado_1"][h % 2] if mapa.casas.is_empty() else String(mapa.casas[h % mapa.casas.size()])
					"K":
						nome = "barraca_%d" % ((r.position.x / 2) % 3)  # vizinhas nunca vendem a mesma coisa
					"U":
						if nome == "estatua" and (r.position.x / 2) % 2 == 0:
							nome = "estatua_1"
				if t in "CIG" and mapa.exterior:
					var fach := _fachada_loja(r)
					if fach != "":
						nome = fach
				_add_sprite(nome, r, t, r.position, t in mapa.no_chao)
				if mapa.exterior and not _objetos.is_empty() and _objetos[-1].cel == r.position and not _objetos[-1].chao:
					_objetos[-1]["sombra"] = true
					_objetos[-1]["area"] = r
				if nome == "fonte" and not _objetos.is_empty():
					_objetos[-1]["fonte"] = true
					_luzes.append({"p": _objetos[-1].rect.position + Vector2(63, 17), "r": T * 1.3, "cor": Color(0.55, 0.85, 1.0, 0.18)})
				if t in "CI" and mapa.exterior and h % 3 != 0 and not _objetos.is_empty():
					var rr: Rect2 = _objetos[-1].rect
					_fumacas.append(rr.position + Vector2(rr.size.x * (0.68 if h % 2 else 0.3), rr.size.y * 0.12))
				if t in "JGZME":
					_luzes.append({"p": (Vector2(r.position) + Vector2(r.size.x / 2.0, r.size.y)) * T, "r": T * 2.2, "cor": Color(1, 0.85, 0.5, 0.18)})
			elif simples.has(t):
				var lista: Array = simples[t]
				var h2 := absi(hash(c * 31))
				if t == "f" and lista[0] == "cerca_0":  # a cerca se liga às vizinhas: cima 1, direita 2, baixo 4, esquerda 8
					var liga := 0
					for b in [[Vector2i.UP, 1], [Vector2i.RIGHT, 2], [Vector2i.DOWN, 4], [Vector2i.LEFT, 8]]:
						if mapa.dentro(c + b[0]) and mapa.tile(c + b[0]) == "f":
							liga |= int(b[1])
					lista = ["cerca_%d" % liga]
				_add_sprite(lista[h2 % lista.size()], Rect2i(c, Vector2i.ONE), t, c, t == "e" or (mapa.exterior and t in mapa.no_chao))
				if t == "l":
					_luzes.append({"p": (Vector2(c) + Vector2(0.5, -0.7)) * T, "r": T * 1.6, "cor": Color(1, 0.85, 0.45, 0.22)})
				if t == "c":
					_luzes.append({"p": (Vector2(c) + Vector2(0.5, 0.2)) * T, "r": T * 1.8, "cor": Color(0.7, 0.6, 1.0, 0.25)})
				var nome_obj: String = lista[h2 % lista.size()]
				if nome_obj.begins_with("obj_") or nome_obj.begins_with("mina_"):
					for chave in LUZ_OBJ:
						if chave in nome_obj:
							_luzes.append({"p": (Vector2(c) + Vector2(0.5, 0.1)) * T, "r": T * 1.7, "cor": LUZ_OBJ[chave]})
							break
	# Fase I: móveis das salas (sprite alinhado pela base; sem a arte, um provisório na cor do tema)
	for mv in mapa.moveis:
		var nome_mv := String(mv.s)
		var larg := int(mv.get("w", 1))
		if _textura(nome_mv) == null:
			_tex[nome_mv] = Interiores.movel_provisorio(larg, mapa.cor_tema)
		var cel_mv := Vector2i(int(mv.x), int(mv.y))
		_add_sprite(nome_mv, Rect2i(cel_mv, Vector2i(larg, 1)), "m", cel_mv, bool(mv.get("chao", false)))
		if int(mv.get("giro", 0)) == 1 and not _objetos.is_empty():  # Modo Decorar: R espelha o móvel
			_objetos[-1]["espelho"] = true
		if mv.has("tinta") and not _objetos.is_empty():
			_objetos[-1]["tex"] = Decoracao.pintado(_objetos[-1].tex, nome_mv, String(mv.tinta))
		if mv.has("luz"):
			_luzes.append({"p": (Vector2(cel_mv) + Vector2(larg / 2.0, -0.4)) * T, "r": T * 2.0, "cor": Color(String(mv.luz), 0.22)})
	_montar_lugares()
	# borboletas e vaga-lumes
	_borboletas.clear()
	if mapa.exterior:
		for i in 26:
			var c := Vector2i(rng.randi_range(0, mapa.largura - 1), rng.randi_range(0, mapa.altura - 1))
			if mapa.tile(c) in ",.\"":
				_borboletas.append({"o": Vector2(c) * T, "f": rng.randf() * TAU, "cor": [Color("#ffd1e8"), Color("#fff3a0"), Color("#c6e2ff"), Color("#ffffff")][i % 4]})


## Letreiro com o símbolo do lugar ao lado de cada porta, e o ponto onde a faixa com o nome aparece.
func _montar_lugares() -> void:
	lugares = Lugares.da_cidade(mapa)
	for l in lugares:
		var esq: Vector2i = l.portas[0]
		var dir_x := esq.x
		for p in l.portas:
			if p.y == esq.y:
				dir_x = maxi(dir_x, p.x)
				esq.x = mini(esq.x, p.x)
		var topo := float(esq.y - 3) * T
		var fim := Vector2(dir_x + 1, esq.y + 1) * T
		for o in _objetos:
			if o.has("area") and (o.area as Rect2i).grow(1).has_point(esq):
				topo = o.rect.position.y
				fim.y = maxf(fim.y, o.rect.end.y)
				break
		l["centro"] = Vector2((esq.x + dir_x + 1) * T / 2.0, topo)
		if l.tipo == "morada" or _textura("letreiro_" + String(l.tipo)) == null:
			continue
		var tex := _textura("letreiro_" + String(l.tipo))
		var tam := Vector2(tex.get_size()) * ESC
		_objetos.append({"y": fim.y + 1.0, "tex": tex, "rect": Rect2(Vector2(fim.x + 4, fim.y - tam.y + 6), tam), "cel": Vector2i(-9, -9),
			"tipo": "letreiro", "chao": false})


func _regiao(inicio: Vector2i, t: String, visto: Dictionary) -> Array[Vector2i]:
	var portas: String = Mapa.PREDIOS.get(t, "")
	var r: Array[Vector2i] = []
	var fila: Array[Vector2i] = [inicio]
	visto[inicio] = true
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		r.append(c)
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if visto.has(n) or not mapa.dentro(n):
				continue
			var tn := mapa.tile(n)
			# barracas vizinhas são objetos separados (2 tiles cada)
			if t == "K" and (n.x - inicio.x >= 2 or n.x < inicio.x):
				continue
			if tn == t or (portas != "" and tn in portas):
				visto[n] = true
				fila.append(n)
	return r


func _caixa(cels: Array[Vector2i]) -> Rect2i:
	var mn := cels[0]
	var mx := cels[0]
	for c in cels:
		mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
		mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
	return Rect2i(mn, mx - mn + Vector2i.ONE)


## Sprite alinhado pela base e centralizado na área (em tiles).
func _add_sprite(nome: String, area: Rect2i, tipo: String, cel: Vector2i, no_chao := false) -> void:
	var tex := _textura(nome)
	if tex == null:
		return
	var tam := Vector2(tex.get_size()) * ESC
	# prédio grande com versão nítida (<nome>_hd.png): ocupa o mesmo espaço, com 3x mais detalhe
	var hd := _textura(nome + "_hd")
	if hd != null:
		tex = hd
	var base_y := float(area.end.y) * T
	var x := (area.position.x + area.size.x / 2.0) * T - tam.x / 2.0
	var rect := Rect2(Vector2(x, base_y - tam.y), tam)
	if no_chao:
		rect = Rect2(Vector2(area.position) * T + (Vector2(area.size) * T - tam) / 2.0, tam)
	_objetos.append({"y": -1.0 if no_chao else base_y, "tex": tex, "rect": rect, "cel": cel, "tipo": tipo, "chao": no_chao})


# ================================================================ minimapa

const MINI_Q := 6  # pixels de cada casa na imagem do minimapa
var _desenho_mapa: MapaDesenho


func _montar_minimapa() -> void:
	_desenho_mapa = MapaDesenho.new(self)
	_minimapa_img = _desenho_mapa.imagem(MINI_Q)
	_minimapa_tex = ImageTexture.create_from_image(_minimapa_img)


## Pixels por casa: de perto acompanha o mago; de longe mostra o mapa inteiro.
func _escala_mini() -> float:
	var inteiro := minf(minimapa.size.x / mapa.largura, minimapa.size.y / mapa.altura)
	return maxf(inteiro, float(MINI_Q)) if not bool(jogador.mundo.get("mini_longe", false)) else inteiro


## Canto do mapa que aparece no minimapa, em pixels do desenho.
func _canto_mini(e: float) -> Vector2:
	var tudo := Vector2(mapa.largura, mapa.altura) * e
	var o := (pos_vis + Vector2(0.5, 0.5)) * e - minimapa.size / 2.0
	for k in 2:
		o[k] = clampf(o[k], 0.0, tudo[k] - minimapa.size[k]) if tudo[k] > minimapa.size[k] else (tudo[k] - minimapa.size[k]) / 2.0
	return o.round()


func _alternar_mini() -> void:
	jogador.mundo["mini_longe"] = not bool(jogador.mundo.get("mini_longe", false))
	btn_mini_zoom.text = "+" if jogador.mundo.mini_longe else "−"


var _alvo_mini := Vector2i(-1, -1)
var _alvo_mini_t := -9.0


## O lugar da missão seguida mais perto do mago (-1, -1 = não é neste mapa). Confere uma vez por segundo.
func alvo_missao_perto() -> Vector2i:
	if absf(_t - _alvo_mini_t) < 1.0:
		return _alvo_mini
	_alvo_mini_t = _t
	_alvo_mini = Vector2i(-1, -1)
	var id := _missao_em_aberto()
	if id == "" or not mapa.exterior:
		return _alvo_mini
	var a: Dictionary = cronica_ui.alvos(id.trim_prefix(Cronica.PREFIXO)) if id.begins_with(Cronica.PREFIXO) else _alvos_missao(id)
	for c in a.get("celulas", []):
		if _alvo_mini.x < 0 or (c - pos).length_squared() < (_alvo_mini - pos).length_squared():
			_alvo_mini = c
	return _alvo_mini


## Mapa grande [F2].
func abrir_mapa() -> void:
	if bloqueado:
		return
	if not mapa.exterior:
		_toast("Saia para a rua para ver o mapa.", Tema.TEXTO_SUAVE)
		return
	var t := TelaMapa.new()
	t.mundo = self
	t.jogador = jogador
	_abrir_modal(t)


# ================================================================ interface

func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color("#0b0918")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	mundo_cv = Control.new()
	mundo_cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	mundo_cv.mouse_filter = Control.MOUSE_FILTER_PASS
	mundo_cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mundo_cv.draw.connect(_desenhar_mundo)
	mundo_cv.gui_input.connect(_clique_mundo)
	add_child(mundo_cv)


	nevoa_cv = Control.new()
	nevoa_cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	nevoa_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nevoa_cv.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat_nevoa := ShaderMaterial.new()
	mat_nevoa.shader = load("res://shaders/nevoa.gdshader")
	nevoa_cv.material = mat_nevoa
	nevoa_cv.draw.connect(_desenhar_nevoa)
	add_child(nevoa_cv)
	efeitos_cv = Control.new()
	efeitos_cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	efeitos_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	efeitos_cv.draw.connect(_desenhar_efeitos)
	add_child(efeitos_cv)

	# HUD superior esquerdo
	var p := PanelContainer.new()
	p.position = Vector2(14, 12)
	p.custom_minimum_size = Vector2(340, 0)
	p.add_theme_stylebox_override("panel", Tema.moldura_ui("hud_painel"))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	hud_info = Tema.label("", 18, Tema.TEXTO, true)
	v.add_child(hud_info)
	hud_titulo = Tema.label("", 14, Tema.OURO)  # título escolhido na Ficha do Mago
	hud_titulo.visible = false
	v.add_child(hud_titulo)
	hud_xp = ProgressBar.new()
	hud_xp.custom_minimum_size = Vector2(0, 8)
	hud_xp.show_percentage = false
	hud_xp.add_theme_stylebox_override("fill", Tema.caixa(Tema.OURO, 4, Color(0, 0, 0, 0), 0, 0))
	hud_xp.add_theme_stylebox_override("background", Tema.caixa(Color(0, 0, 0, 0.4), 4, Color(0, 0, 0, 0), 0, 0))
	v.add_child(hud_xp)
	hud_moedas = HBoxContainer.new()  # só o que se usa no mapa; Gemas e Seiva aparecem nas telas que gastam
	hud_moedas.add_theme_constant_override("separation", 6)
	v.add_child(hud_moedas)
	for par in [["aco_negro", Color("#9fe3ff")], ["selo_cobre", Tema.TEXTO], ["", Tema.TEXTO]]:
		var bm := Button.new()  # tocar abre a ficha da moeda na Mochila; no Time, a tela das criaturas
		bm.focus_mode = Control.FOCUS_NONE
		bm.add_theme_font_size_override("font_size", 16)
		bm.add_theme_color_override("font_color", par[1])
		for e in ["normal", "pressed", "focus"]:
			bm.add_theme_stylebox_override(e, Tema.caixa(Color(0, 0, 0, 0.0), 8, Color(0, 0, 0, 0), 0, 2))
		bm.add_theme_stylebox_override("hover", Tema.caixa(Color(1, 1, 1, 0.1), 8, Color(0, 0, 0, 0), 0, 2))
		if par[0] != "":
			bm.icon = load("res://arte/itens/%s.png" % par[0])
			bm.add_theme_constant_override("icon_max_width", 24)
			bm.pressed.connect(func(): abrir_mochila(par[0]))
			bm.tooltip_text = "Aço Negro: ver para que serve" if par[0] == "aco_negro" else "Selos de captura: ver os seus"
		else:
			bm.pressed.connect(func(): abrir_estabulo())
			bm.tooltip_text = "Seu time"
		hud_moedas.add_child(bm)
	# K4/K5: Vela do Laço e Chá do Estudo com o tempo restante, lado a lado
	hud_efeitos = HBoxContainer.new()
	hud_efeitos.add_theme_constant_override("separation", 10)
	v.add_child(hud_efeitos)

	# sequência de vitórias: chama com o número e o bônus da próxima vitória
	hud_seq = PanelContainer.new()
	hud_seq.add_theme_stylebox_override("panel", Tema.caixa(Color("#2a1630", 0.92), 14, Color("#ff9a3c"), 2, 5))
	hud_seq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_seq.visible = false
	add_child(hud_seq)
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 6)
	hs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_seq.add_child(hs)
	hs.add_child(Tema.icone_item("chama_sequencia", 28))
	hud_seq_lbl = Tema.label("", 14, Color("#ffcf7a"), true)
	hs.add_child(hud_seq_lbl)
	_hud_painel = p

	# missão atual (superior direito)
	var pm := PanelContainer.new()
	pm.position = Vector2(860, 12)  # o pergaminho tem 416 px: em 866 passava 2 px da borda
	pm.custom_minimum_size = Vector2(400, 0)
	pm.add_theme_stylebox_override("panel", Tema.moldura_ui("hud_pergaminho"))
	add_child(pm)
	painel_missao = pm
	hud_missao = RichTextLabel.new()
	hud_missao.bbcode_enabled = true
	hud_missao.fit_content = true
	hud_missao.custom_minimum_size = Vector2(340, 0)
	hud_missao.add_theme_color_override("default_color", Color("#4a3620"))
	hud_missao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pm.add_child(hud_missao)
	# clicar na missão leva o mago andando até onde ela se resolve
	pm.mouse_filter = Control.MOUSE_FILTER_STOP
	pm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pm.tooltip_text = "Clique para ir até a missão"
	pm.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			ir_para_missao())

	# minimapa (inferior direito)
	var pmini := PanelContainer.new()
	painel_minimapa = pmini
	pmini.position = MINI_POS
	pmini.add_theme_stylebox_override("panel", Tema.moldura_ui("hud_mini"))
	add_child(pmini)
	minimapa = Control.new()
	minimapa.custom_minimum_size = Vector2(206, 164)
	minimapa.clip_contents = true
	minimapa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	minimapa.draw.connect(_desenhar_marcador_mini)
	# clicar no minimapa leva o mago andando até o ponto (pedido do dono)
	minimapa.mouse_filter = Control.MOUSE_FILTER_STOP
	minimapa.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	minimapa.tooltip_text = "Clique para ir até lá"
	minimapa.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and mapa != null:
			var e := _escala_mini()
			var c := Vector2i(((ev.position + _canto_mini(e)) / e).floor())
			andar_ate(c))
	pmini.add_child(minimapa)
	btn_mini_zoom = Tema.botao("−", _alternar_mini)
	btn_mini_zoom.focus_mode = Control.FOCUS_NONE
	btn_mini_zoom.add_theme_font_size_override("font_size", 20)
	for est in ["normal", "hover", "pressed"]:
		btn_mini_zoom.add_theme_stylebox_override(est, Tema.caixa(Color(0.1, 0.07, 0.2, 0.85), 7, Tema.OURO, 1, 0))
	btn_mini_zoom.custom_minimum_size = Vector2.ZERO
	btn_mini_zoom.position = Vector2(174, 4)
	btn_mini_zoom.size = Vector2(28, 28)
	btn_mini_zoom.tooltip_text = "Ver de perto ou o mapa inteiro"
	minimapa.add_child(btn_mini_zoom)
	# em cima da moldura; o painel é um Container, então os dois ficam num nó solto
	var solto := Control.new()
	solto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	solto.size_flags_horizontal = 0
	solto.size_flags_vertical = 0
	pmini.add_child(solto)
	btn_lugares = Tema.botao("Lugares [Tab]", abrir_cidade)
	btn_lugares.tooltip_text = "Todos os lugares da cidade, com botão de ir até lá"
	btn_mapa = Tema.botao("Mapa [F2]", abrir_mapa)
	btn_mapa.tooltip_text = "O mapa inteiro, com o nome de cada lugar"
	for par in [[btn_lugares, -8.0, 114.0], [btn_mapa, 112.0, 98.0]]:
		var bt: Button = par[0]
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", 14)
		for est in ["normal", "hover", "pressed"]:
			var cx: StyleBox = Tema.obter().get_stylebox(est, "Button").duplicate()
			cx.set_content_margin_all(4)
			bt.add_theme_stylebox_override(est, cx)
		bt.custom_minimum_size = Vector2.ZERO
		bt.position = Vector2(par[1], -48)
		bt.size = Vector2(par[2], 30)
		solto.add_child(bt)

	# barra de botões (inferior esquerdo): ícone, nome e tecla
	var hb := HBoxContainer.new()
	hb.position = Vector2(12, 638)
	barra_hud = hb
	hb.add_theme_constant_override("separation", 6)
	add_child(hb)
	# 5 botões: Time e Mochila diretos; Criaturas, Mago e Menu abrem um menu pequeno (as teclas seguem valendo)
	hb.add_child(Tema.botao_dock("⚔", "Time", "T", abrir_time))
	hb.add_child(Tema.botao_dock("bau_madeira", "Mochila", "B", abrir_mochila))
	btn_casa = Tema.botao_dock("ramo_casa", "Casa", "L", ir_para_casa)
	hb.add_child(btn_casa)
	btn_rotina = Tema.botao_dock("calendario_rotina", "Rotina", "Y", abrir_rotina)
	hb.add_child(btn_rotina)
	selo_rotina = Tema.label("!", 15, Color.WHITE, true)  # presente do dia esperando
	selo_rotina.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo_rotina.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo_rotina.size = Vector2(22, 22)
	selo_rotina.position = Vector2(62, -6)
	selo_rotina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selo_rotina.add_theme_stylebox_override("normal", Tema.caixa(Color("#e0414f"), 11, Color.WHITE, 2, 0))
	btn_rotina.add_child(selo_rotina)
	btn_criaturas = _botao_grupo("trevo_dourado", "Criaturas", func(): return [
		["trevo_dourado", "Criaturas" + ("  (%d prontas!)" % _n_prontas if _n_prontas > 1 else ("  (1 pronta!)" if _n_prontas == 1 else "")), "C", "Time, todas e as prontas para evoluir",
			abrir_evolucao if _n_prontas > 0 else abrir_colecao],
		["flor_visao", "Bestiário", "K", "As espécies e onde cada uma vive", abrir_bestiario],
		["ovo_lendaria", "Ovos", "U", "Ovos dos totens e incubadoras", abrir_ovos]])
	hb.add_child(btn_criaturas)
	selo_evolucao = Tema.label("", 15, Color.WHITE, true)  # espécies prontas para evoluir
	selo_evolucao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo_evolucao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo_evolucao.size = Vector2(22, 22)
	selo_evolucao.position = Vector2(62, -6)
	selo_evolucao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selo_evolucao.add_theme_stylebox_override("normal", Tema.caixa(Color("#2f9e63"), 11, Color.WHITE, 2, 0))
	selo_evolucao.visible = false
	btn_criaturas.add_child(selo_evolucao)
	selo_casa = selo_evolucao.duplicate()
	btn_casa.add_child(selo_casa)
	btn_mago = _botao_grupo("essencia_mistica", "Mago", func(): return [
		["ficha_mago", "Ficha do Mago" + ("  (%d pontos!)" % jogador.pontos_livres if jogador.pontos_livres > 0 else ""), "M", "Atributos, conquistas, títulos e números", abrir_ficha],
		["carta_aleatoria", "Deck", "X", "Cartas que vão para a batalha", abrir_deck],
		["po_espiritual", "Espíritos", "G", "Espíritos e relíquias equipados", abrir_espiritos],
		["arm_chapeu_agua", "Armadura", "", "Cinco peças, reforço e conjuntos" if Armadura.liberada(jogador) else "Abre no nível %d do mago" % int(Armadura.cfg().nivel), abrir_armadura],
		["essencia_mistica", "Árvore Arcana", "H", "Talentos com Seiva Arcana", abrir_arvore],
		["ramo_picaretas", "Oficina", "O", "Picaretas e desbloqueios", abrir_oficina],
		["montaria_vassoura", "Montarias", "Shift", "Com Lumes ou suas criaturas", montarias_ui.abrir_loja],
		["✦", "Trajes", "V", "Roupas do mago", abrir_trajes]])
	hb.add_child(btn_mago)
	selo_mago = Tema.label("!", 15, Color.WHITE, true)  # pontos de atributo esperando
	selo_mago.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo_mago.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo_mago.size = Vector2(22, 22)
	selo_mago.position = Vector2(62, -6)
	selo_mago.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selo_mago.add_theme_stylebox_override("normal", Tema.caixa(Color("#e0414f"), 11, Color.WHITE, 2, 0))
	btn_mago.add_child(selo_mago)
	hb.add_child(_botao_grupo("⚙", "Menu", func():
		var itens: Array = [["pergaminho", "Livro de Missões", "J", "A Crônica, histórias e missões", abrir_diario],
			["calendario_rotina", "Semana dos Reinos", "Q", "Tipo do dia, eventos e Torneio", semana_ui.abrir],
			["vigilia" if ResourceLoader.exists("res://arte/itens/vigilia.png") else "lanterna_mineiro", "Vigília", "N", "O mago minera ou caça sozinho", alternar_vigilia]]
		if BausMundo.liberado(jogador):
			itens.append(["bau_reforcado", "Baús e tesouros", "", "Mapa do Tesouro completo: ache o X" if BausMundo.tem_mapa(jogador) else "%d abertos hoje  ·  %d de %d pedaços do mapa" % [int(BausMundo.estado(jogador).abertos), mini(int(BausMundo.estado(jogador).pedacos), int(BausMundo.cfg().mapa.pedacos)), int(BausMundo.cfg().mapa.pedacos)], baus_ui.abrir])
		if Pocoes.liberado(jogador):
			itens.append(["pocao_cintilante", "Poções", "", "Prepare e beba: cintilantes, IV alto, raras, Alfas", abrir_pocoes])
		if Guilda.estado(jogador).aberta:
			itens.append(["contrato_guilda", "Guilda", "", "Procurados, serviços, posto e Brasões", guilda_ui.abrir])
		if Circuito.liberado(jogador):
			itens.append(["circuito_" + String(Circuito.info(int(Circuito.estado(jogador).div)).id), "Circuito dos Magos", "", "%dº lugar entre 20 na divisão %s" % [Circuito.posicao_agora(jogador), Circuito.nome(int(Circuito.estado(jogador).div))], circuito_ui.abrir])
		if EnigmaDuelo.liberado(jogador):
			itens.append(["cristal_reaprender", "Enigma de Duelo", "", "Resolvido! Amanhã tem outro" if EnigmaDuelo.estado(jogador, Rotina.agora()).feito else "Uma luta sem sorte por dia, com prêmio", enigma_ui.abrir])
		if TresRivais.liberado(jogador):
			itens.append(["escudo_duelo", "Três Rivais", "", "Duelos marcados desta semana: faltam %d de 3" % TresRivais.faltam(jogador), rivais_ui.abrir])
		if DesafioMes.liberado(jogador):
			itens.append(["desafio_mes", "Desafio do Mês", "", "12 andares com regras: %d de 36 estrelas" % DesafioMes.total(jogador), desafio_mes_ui.abrir])
		if TorreSemFim.liberado(jogador):
			itens.append(["torre_sem_fim", "Torre sem Fim", "", "Andar %d  ·  recorde %d" % [int(TorreSemFim.estado(jogador).andar) + 1, TorreSemFim.recorde(jogador)], torre_ui.abrir])
		itens.append(["ginasio", "Ginásios", "", "Suas torres, guardiãs e Lumes", ginasios_ui.abrir_painel])
		if Cerco.liberado(jogador):
			itens.append(["cerco", "Cerco de Domingo", "", ("O castelo é seu até domingo" if Cerco.desconto(jogador) > 0.0 else "É hoje: tome o castelo") if Cerco.domingo() else "Começa em %s" % Eventos.duracao(Cerco.falta()), cerco_ui.abrir])
		itens.append(["modo_foto", "Modo Foto", "Z", "Sem painéis, com zoom, filtros e moldura", abrir_foto])
		itens.append(["cristal_reaprender", "Salvar", "", "Guarda o jogo agora", salvar])
		itens.append(["⚙", "Opções", "", "Som, tela e controles", abrir_opcoes])
		if Criador.ligado():
			itens.append(["cristal_reaprender", "Modo criador", "F1", "Nível, XP, doces, frutas e o que mais quiser", abrir_criador])
		return itens))

	btn_montar = Tema.botao_dock("montaria_cervo", "Montar", "Shift", montarias_ui.alternar)
	btn_montar.visible = false
	hb.add_child(btn_montar)

	dica = Tema.label("", 16, Tema.OURO, true)
	dica.position = Vector2(390, 602)
	dica.add_theme_stylebox_override("normal", Tema.caixa(Color(0.07, 0.05, 0.13, 0.92), 9, Color(Tema.OURO, 0.75), 2, 3))  # lê-se em cima de qualquer cenário
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dica.visible = false
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(dica)

	painel_mina = PanelContainer.new()
	painel_mina.position = Vector2(400, 540)
	painel_mina.custom_minimum_size = Vector2(480, 0)
	painel_mina.visible = false
	add_child(painel_mina)
	var vm := VBoxContainer.new()
	painel_mina.add_child(vm)
	barra_mina_lbl = Tema.label("", 15)
	vm.add_child(barra_mina_lbl)
	barra_mina = ProgressBar.new()
	barra_mina.custom_minimum_size = Vector2(0, 10)
	barra_mina.show_percentage = false
	barra_mina.max_value = 1.0
	barra_mina.add_theme_stylebox_override("fill", Tema.caixa(Color("#9fe3ff"), 5, Color(0, 0, 0, 0), 0, 0))
	vm.add_child(barra_mina)
	marca_golpe = Control.new()
	marca_golpe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca_golpe.draw.connect(_desenhar_marca_golpe)
	barra_mina.add_child(marca_golpe)
	barra_mina_dica = Tema.label("", 14, Tema.TEXTO_SUAVE)
	vm.add_child(barra_mina_dica)
	rng_visual.randomize()

	painel_vigilia = PanelContainer.new()
	painel_vigilia.position = Vector2(380, 436)
	painel_vigilia.custom_minimum_size = Vector2(520, 0)
	painel_vigilia.add_theme_stylebox_override("panel", Tema.moldura_ui("hud_painel"))
	painel_vigilia.visible = false
	add_child(painel_vigilia)
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 12)
	painel_vigilia.add_child(hv)
	var ic_vig := "vigilia" if ResourceLoader.exists("res://arte/itens/vigilia.png") else "lanterna_mineiro"
	if ResourceLoader.exists("res://arte/itens/%s.png" % ic_vig):
		hv.add_child(Tema.icone_item(ic_vig, 44))
	var vv := VBoxContainer.new()
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(vv)
	_vig_titulo = Tema.label("", 18, Tema.OURO, true)
	vv.add_child(_vig_titulo)
	_vig_info = Tema.label("", 14, Tema.TEXTO)
	_vig_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vv.add_child(_vig_info)
	_vig_selos = Tema.botao("Selos", func(): abrir_selos_vigilia())
	_vig_selos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vig_selos.focus_mode = Control.FOCUS_NONE
	hv.add_child(_vig_selos)
	var bp := Tema.botao("Parar", func(): parar_vigilia("Você encerrou a vigília."))
	bp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bp.focus_mode = Control.FOCUS_NONE
	hv.add_child(bp)

	faixa_zona = PanelContainer.new()
	faixa_zona.add_theme_stylebox_override("panel", Tema.moldura_ui("hud_faixa"))
	faixa_zona.position = Vector2(440, 498)  # acima da barra de botões e abaixo da fachada da escola
	faixa_zona.custom_minimum_size = Vector2(400, 0)
	faixa_zona.modulate.a = 0.0
	faixa_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa_zona)
	faixa_zona_lbl = Tema.label("", 26, Tema.OURO, true)
	faixa_zona_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa_zona.add_child(faixa_zona_lbl)

	toasts = VBoxContainer.new()
	toasts.position = Vector2(866, 150)
	toasts.custom_minimum_size = Vector2(400, 0)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)

	aviso_salvando = Tema.label("salvando…", 14, Tema.TEXTO_SUAVE)
	aviso_salvando.position = Vector2(1040, 694)  # embaixo do minimapa: em cima ficava atrás do botão Lugares
	aviso_salvando.add_theme_constant_override("outline_size", 5)
	aviso_salvando.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.9))
	aviso_salvando.modulate.a = 0.0
	aviso_salvando.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aviso_salvando)

	toque = ControleToque.new()
	toque.mundo = self
	add_child(toque)

	camada_modal = Control.new()
	camada_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(camada_modal)

	veu = ColorRect.new()
	veu.color = Color(0, 0, 0, 0)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veu)


## O minimapa vale para os reinos; com a Bússola de Veios, também para a mina.
func _minimapa_visivel() -> bool:
	return Config.minimapa() and (mapa.exterior or (not pedras.is_empty() and Oficina.ve_veios(jogador)))


## Bússola de Veios: um losango na cor de cada pedra (apagado enquanto ela está esgotada).
func _desenhar_veios_mini(cv: Control, esc: Vector2) -> void:
	for k in pedras:
		var pk: PackedStringArray = String(k).split(",")
		var pd: PedraMineracao = pedras[k]
		var o := (Vector2(int(pk[0]), int(pk[1])) + Vector2(0.5, 0.5)) * esc
		var cor: Color = COR_PEDRA.get(pd.tipo, Color.WHITE)
		if pd.esgotada():
			cv.draw_colored_polygon(_losango(o, 2.5), Color(cor.darkened(0.55), 0.8))
		else:
			cv.draw_colored_polygon(_losango(o, 5.0), Color(0.05, 0.03, 0.1, 0.9))
			cv.draw_colored_polygon(_losango(o, 3.5), cor)


static func _losango(o: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)])


## Lanterna de Cristal: etiqueta em cima de cada pedra, legível mesmo no escuro.
func _desenhar_etiquetas_pedra(c: CanvasItem) -> void:
	if pedras.is_empty() or not Oficina.ve_pedras(jogador):
		return
	var fonte := get_theme_default_font()
	for k in pedras:
		var pk: PackedStringArray = String(k).split(",")
		var cel := Vector2i(int(pk[0]), int(pk[1]))
		if mapa.exterior and revelado[cel.y * mapa.largura + cel.x] == 0:
			continue
		var o := Vector2(cel) * T + Vector2(T / 2.0, -T * 0.42) - camera
		if o.x < -60 or o.y < -20 or o.x > size.x + 60 or o.y > size.y + 40:
			continue
		var pd: PedraMineracao = pedras[k]
		var cor: Color = COR_PEDRA.get(pd.tipo, Color.WHITE)
		var txt := "%d/%d" % [pd.batidas_restantes, int(pd.dados().batidas)]
		if pd.esgotada():
			var s := ceili(pd.recarga_restante)
			txt = "volta em %d:%02d" % [s / 60, s % 60]
			cor = cor.darkened(0.35)
		var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var r := Rect2((o - Vector2((w + 24) / 2.0, 10)).round(), Vector2(w + 24, 20))
		c.draw_style_box(_caixa_etiqueta(pd.tipo, cor), r)
		c.draw_colored_polygon(_losango(r.position + Vector2(10, 10), 4.5), cor)
		c.draw_string(fonte, r.position + Vector2(18, 15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE if not pd.esgotada() else Color("#b9b3cc"))


var _caixas_etiqueta := {}
func _caixa_etiqueta(tipo: String, cor: Color) -> StyleBox:
	var ch := tipo + cor.to_html()
	if not _caixas_etiqueta.has(ch):
		_caixas_etiqueta[ch] = Tema.caixa(Color(0.07, 0.05, 0.13, 0.88), 7, cor, 1, 0)
	return _caixas_etiqueta[ch]


func _desenhar_marcador_mini() -> void:
	if mapa == null or _minimapa_tex == null:
		return
	var e := _escala_mini()
	var canto := _canto_mini(e)
	minimapa.draw_rect(Rect2(Vector2.ZERO, minimapa.size), MapaDesenho.NEVOA)
	minimapa.draw_set_transform(-canto)  # daqui em diante, tudo em casas do mapa vezes a escala
	minimapa.draw_texture_rect(_minimapa_tex, Rect2(Vector2.ZERO, Vector2(mapa.largura, mapa.altura) * e), false)
	MapaDesenho.por_cima(self, minimapa, Vector2(e, e), 18.0 if e >= 5.0 else 14.0)
	MapaDesenho.mago(self, minimapa, (pos_vis + Vector2(0.5, 0.5)) * e, 7.0)
	minimapa.draw_set_transform(Vector2.ZERO)
	var a := alvo_missao_perto()
	if a.x >= 0:  # longe da vista, o destino fica na borda e mostra a direção
		var p := (Vector2(a) + Vector2(0.5, 0.5)) * e - canto
		MapaDesenho.alvo(self, minimapa, p.clamp(Vector2(10, 10), minimapa.size - Vector2(10, 10)))


## Tamanho da interface (Opções): 1, 1,25 ou 1,5. Dentro de casa o painel já ocupa a altura toda, então fica 1.
func escala_hud() -> float:
	return 1.0 if mapa and Casa.eh_casa(mapa.id) else Config.escala_ui() / 100.0


func topo_da_barra() -> float:
	return barra_hud.position.y


## Aumenta cada painel do HUD a partir do canto em que ele mora. Em 100% nada muda de lugar.
func _arrumar_hud() -> void:
	var s := escala_hud()
	toasts.position.y = maxf(150.0, painel_missao.position.y + painel_missao.size.y * s + 10.0)  # pergaminho com 5 linhas não cobre o aviso
	if s == 1.0 and _escala_feita == 1.0:
		return
	var trocou := s != _escala_feita
	_escala_feita = s
	if trocou:
		_atualizar_hud()
		for p in [_hud_painel, painel_missao]:
			p.reset_size()
	var e := Vector2(s, s)
	for p in [_hud_painel, painel_missao, painel_minimapa, barra_hud, dica, painel_mina, painel_vigilia, toasts, semana_ui.botao, passos_ui.botao, festa_ui.botao, hud_seq]:
		if p:
			p.scale = e
	painel_missao.position.x = 1266.0 - painel_missao.size.x * s
	painel_minimapa.position = MINI_POS - painel_minimapa.size * (s - 1.0)
	barra_hud.position.y = 638.0 - barra_hud.size.y * (s - 1.0)
	var sobe := 638.0 - barra_hud.position.y  # o que fica acima da barra sobe junto com ela
	for par in [[dica, 602.0], [painel_mina, 540.0], [painel_vigilia, 436.0]]:
		var n: Control = par[0]
		n.position = Vector2(640.0 - n.size.x * s / 2.0, par[1] - sobe - n.size.y * (s - 1.0))
	faixa_zona.position.y = 498.0 - sobe
	toasts.position.x = 1266.0 - 400.0 * s


## Abertura com metade das falas e barra simples até a 1ª captura (C1, aprovada pelo dono em 24/12).
const COMECO_SIMPLES := true


## Jogo recém-começado: até a primeira captura (ou a terceira batalha), Festa, Tipo do dia, Rotina, Criaturas e
## Mago ficam guardados. As teclas seguem valendo. Save antigo não tem a marca e vê tudo.
func novato() -> bool:
	return COMECO_SIMPLES and bool(jogador.mundo.get("novato", false)) and int(jogador.diario.get("capturas", 0)) == 0 and int(jogador.diario.get("batalhas", 0)) < 3


var _era_novato := false


func _mostrar_botoes_do_hud() -> void:
	var n := novato()
	for b in [btn_rotina, btn_criaturas, btn_mago]:
		if b == null:
			continue
		if _era_novato and not n:  # apareceu agora: um pulo para o olho achar
			var tw: Tween = b.create_tween()
			for k in 3:
				tw.tween_property(b, "scale", Vector2(1.15, 1.15), 0.16)
				tw.tween_property(b, "scale", Vector2.ONE, 0.16)
		b.visible = not n
	if _era_novato and not n:
		_toast("Novos botões na barra: Rotina, Criaturas e Mago.", Tema.OURO)
		festa_ui.conferir_fim.call_deferred()  # o convite da festa esperou até aqui
	_era_novato = n


func _atualizar_hud() -> void:
	_mostrar_botoes_do_hud()
	if festa_ui:
		festa_ui.atualizar()
	if semana_ui:
		semana_ui.atualizar()
	if selo_rotina:
		var n_baus := Tesouros.total(jogador)  # baús esperando para abrir aparecem com o número
		selo_rotina.visible = Rotina.presente_disponivel(jogador, Rotina.agora()) or n_baus > 0 or MetaSemana.pendente(jogador, Rotina.agora())
		selo_rotina.text = str(mini(n_baus, 99)) if n_baus > 0 else "!"
	for aviso in Missoes.avisos:
		_toast(aviso, Tema.OURO)
	Missoes.avisos.clear()
	var cl := jogador.classe()
	hud_info.text = "%s  ·  %s  ·  Nv %d" % [jogador.nome, cl.get("nome", ""), jogador.nivel]
	var tit := Conquistas.titulo(jogador)
	hud_titulo.text = "“%s”" % tit
	hud_titulo.visible = tit != ""
	if selo_mago:
		selo_mago.visible = jogador.pontos_livres > 0
	_atualizar_sequencia()
	hud_xp.max_value = Progressao.xp_para_nivel_mago(jogador.nivel)
	hud_xp.value = jogador.xp
	var inv := jogador.inventario
	var curto := escala_hud() > 1.0
	hud_moedas.get_child(0).text = Tema.curto(inv.aco_negro) if curto else Rotina.milhar(inv.aco_negro)
	hud_moedas.get_child(1).text = Tema.curto(Captura.total_de_selos(jogador))
	hud_moedas.get_child(2).text = "Time %d/3" % jogador.time().size()
	if cronica_ui:
		cronica_ui.atualizar()
	hud_missao.text = _texto_da_missao()
	_atualizar_companheiro()
	if painel_minimapa and mapa:
		painel_minimapa.visible = _minimapa_visivel()
	if btn_rastreio:
		btn_rastreio.visible = Rastreio.desbloqueado(jogador)


## O pergaminho do HUD: a missão que o mago segue, por inteiro, e quantas outras esperam no Livro.
func _texto_da_missao() -> String:
	var id := _missao_em_aberto()
	if id == "" and not _proximo_passo().is_empty():  # sem missão: o que está mais perto de acabar (F2)
		var px := _proximo_passo()
		return "[color=#7a2a1a][b]Próximo passo · %s[/b][/color]\n[color=#4a3620]%s[/color]\n[color=#2f7a3a]%s[/color]" % [px.titulo, px.texto,
			"Clique para ir até lá" if px.acao == "mitica" else "Clique para abrir"]
	if id == "":  # nada aberto ainda: guia até o Portão dos Reinos (clicar leva até ele)
		var abertos := _destinos_viagem().filter(func(d): return d.aberto and d.id != mapa.id).size()
		return "[color=#7a2a1a][b]Próximo passo[/b][/color]\n[color=#4a3620]Use o Portão dos Reinos para viajar (%d reino%s aberto%s).[/color]\n[color=#2f7a3a]Clique aqui para ir até o portão.[/color]" % [abertos, "" if abertos == 1 else "s", "" if abertos == 1 else "s"]
	var r := TelaMissoes.resumo(jogador, id)
	var d := Missoes.def(id)
	var t := "[color=%s][b]%s[/b][/color]\n[color=#4a3620]%s[/color]" % ["#5a2a7a" if r.historia else ("#1f5a8a" if d.has("reino") else "#7a2a1a"),
		(("Jornada · " if d.has("reino") else "") + String(r.titulo)), r.texto]
	if d.has("reino") and String(d.objetivo.tipo) == "visitar_reino":
		for dest in _destinos_viagem():
			if dest.get("tema", "") == d.reino and not dest.aberto:
				t += "\n[color=#a33a20]Abre no nível de mago %d.[/color]" % dest.nivel
	if r.historia and not Sagas.sem_lugar(jogador, id.trim_prefix(Cronica.PREFIXO)) and mapa.id != Cronica.mapa_de(id.trim_prefix(Cronica.PREFIXO)) and mapa.exterior:
		t += "\n[color=#a33a20]Em %s: viaje pelo Portão dos Reinos.[/color]" % Cronica.nome_reino(id.trim_prefix(Cronica.PREFIXO))
	if r.pronta:
		t += "\n[color=#2f7a3a]Pronta! Fale com %s.[/color]" % Missoes.nome_giver(id)
	var outras := _missoes_abertas().size() - 1
	return t + "\n" + ("%d / %d   ·   " % [r.feito, r.total] if int(r.total) > 0 and not r.pronta else "") + "[color=#2f7a3a]Clique para ir[/color]" + ("[color=#7a5a38]   ·   +%d [lb]J[rb][/color]" % outras if outras > 0 else "")


var _proximo := {}
var _proximo_t := -99999


## O próximo passo do pergaminho, refeito de 3 em 3 segundos (a conta olha a Oficina inteira).
func _proximo_passo() -> Dictionary:
	if Time.get_ticks_msec() - _proximo_t > 3000:
		_proximo_t = Time.get_ticks_msec()
		_proximo = ProximoPasso.atual(jogador, Rotina.agora())
	return _proximo


func seguir_proximo_passo() -> void:
	_proximo_t = -99999
	var p := _proximo_passo()
	match String(p.get("acao", "")):
		"semana":
			abrir_rotina("semana")
		"circuito":
			circuito_ui.abrir()
		"rivais":
			rivais_ui.abrir()
		"enigma":
			enigma_ui.abrir()
		"placar_ordens":
			ginasios_ui.abrir_placar()
		"desafio":
			desafio_mes_ui.abrir()
		"torre":
			torre_ui.abrir()
		"invasao":
			invasao_ui.abrir()
		"cerco":
			cerco_ui.abrir()
		"baus":
			baus_ui.abrir()
		"armadura":
			abrir_armadura(int(p.extra))
		"album":
			abrir_armadura(-1, true)
		"oficina":
			abrir_oficina(String(p.extra))
		"mitica":
			var f: Dictionary = p.extra.f
			if String(p.extra.mapa) != mapa.id or not ir_ate_alvos({"celulas": [Vector2i(int(f.x), int(f.y))], "interagir": true, "onde": "a Fenda Mítica"}):
				_toast("A Fenda Mítica abre no reino onde você estiver. Vá para a rua.", Tema.OURO)


## Tudo que está em aberto: histórias ("cron:<id>") e missões.
func _missoes_abertas() -> Array:
	var r: Array = Cronica.ativas(jogador).map(func(x): return Cronica.PREFIXO + String(x))
	for id in jogador.missoes:
		if String(jogador.missoes[id].estado) != "concluida" and not Missoes.def(id).is_empty():
			r.append(id)
	return r


## A missão do HUD: a escolhida no Livro; senão uma pronta, a história deste mapa, a primeira missão ou outra história.
func _missao_em_aberto() -> String:
	var abertas := _missoes_abertas()
	var seg := String(jogador.mundo.get("missao_seguida", ""))
	if seg in abertas:
		return seg
	for id in abertas:
		if jogador.missoes.has(id) and String(jogador.missoes[id].estado) == "pronta":
			return id
	for id in abertas:
		if String(id).begins_with(Cronica.PREFIXO) and mapa and Cronica.mapa_de(String(id).trim_prefix(Cronica.PREFIXO)) == mapa.id:
			return id
	for id in abertas:
		if jogador.missoes.has(id):
			return id
	return String(abertas[0]) if not abertas.is_empty() else ""


## Portas desta sala que dão para a rua (ou, se nenhuma dá, todas).
func saidas_da_sala() -> Array:
	var rua: Array = []
	var todas: Array = []
	for k in mapa.portas:
		var p: PackedStringArray = String(k).split(",")
		var c := Vector2i(int(p[0]), int(p[1]))
		todas.append(c)
		if String(mapa.portas[k].get("mapa", "")).begins_with("reino_"):
			rua.append(c)
	return todas if rua.is_empty() else rua


## Onde a missão se resolve neste mapa: lista de células candidatas e se é para interagir ao chegar.
func _alvos_missao(id: String) -> Dictionary:
	var pedido := Missoes.giver(id).begins_with("npc_")
	if jogador.missoes[id].estado == "pronta":
		if pedido:  # quem pediu está na capital do reino, não é o Ozne
			for k in mapa.npcs:
				if String(mapa.npcs[k].get("pedido", "")) == id:
					var q: PackedStringArray = String(k).split(",")
					return {"celulas": [Vector2i(int(q[0]), int(q[1]))], "interagir": true, "onde": Missoes.nome_giver(id)}
			if not mapa.exterior:
				return {"celulas": saidas_da_sala(), "interagir": false, "onde": "a saída"}
			return {"celulas": mapa.encontrar("X"), "interagir": true, "onde": "o Portão dos Reinos (fale com %s)" % Missoes.nome_giver(id)}
		return {"celulas": mapa.encontrar("O"), "interagir": true, "onde": "falar com " + Missoes.nome_giver(id)}
	var obj: Dictionary = Missoes.def(id).objetivo
	# missão de um reino (Jornada ou pedido): se não está nele, o caminho é o Portão dos Reinos
	if obj.has("elemento") and (pedido or Missoes.def(id).has("reino")) and mapa.id != "reino_" + String(obj.elemento):
		return {"celulas": mapa.encontrar("X"), "interagir": true, "onde": "o Portão dos Reinos (destino: %s)" % Dados.reinos.reinos[obj.elemento].nome}
	return alvos_do_objetivo(obj)


func alvos_do_objetivo(obj: Dictionary) -> Dictionary:
	match String(obj.tipo):
		"visitar_escola":
			var portas_escola: Array[Vector2i] = []
			for k in mapa.portas:
				if String(mapa.portas[k].get("mapa", "")) == "int_escola_%s_saguao" % obj.elemento:
					var xy: PackedStringArray = String(k).split(",")
					portas_escola.append(Vector2i(int(xy[0]), int(xy[1])))
			return {"celulas": portas_escola, "interagir": false, "onde": "a porta da escola"}
		"capturar", "vencer", "nivel_mago":
			return {"celulas": mapa.encontrar("\""), "interagir": false, "onde": "a grama alta"}
		"minerar_batidas":
			var cs: Array[Vector2i] = []
			for k in pedras:
				var p: PackedStringArray = String(k).split(",")
				cs.append(Vector2i(int(p[0]), int(p[1])))
			return {"celulas": cs, "interagir": true, "onde": "as pedras de Aço Negro"}
		"coletar":
			return {"celulas": mapa.encontrar("b"), "interagir": true, "onde": "os arbustos"}
		"lar":
			var casa: Array[Vector2i] = []
			for c in mapa.encontrar("D"):
				if mapa.porta_em(c + Vector2i.DOWN).is_empty() and not mapa.porta_em(c).is_empty():
					casa.append(c)
			if casa.is_empty():
				casa = mapa.encontrar("D")
			return {"celulas": casa, "interagir": false, "onde": "a sua casa"}
	return {"celulas": [], "interagir": false, "onde": ""}


## Anda (sem teleporte) até a célula passável mais perto de `alvo`. Devolve se achou caminho.
func andar_ate(alvo: Vector2i) -> bool:
	if bloqueado or mapa == null:
		return false
	guilda_ui.seguindo = false
	alvo = Vector2i(clampi(alvo.x, 0, mapa.largura - 1), clampi(alvo.y, 0, mapa.altura - 1))
	var melhor := Vector2i(-1, -1)
	for r in 6:  # o ponto clicado pode ser parede ou água: procura chão em volta
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := alvo + Vector2i(dx, dy)
				if mapa.dentro(c) and mapa.passavel(c) and (melhor.x < 0 or (c - alvo).length_squared() < (melhor - alvo).length_squared()):
					melhor = c
		if melhor.x >= 0:
			break
	if melhor.x < 0 or melhor == pos:
		return false
	var rota := mapa.caminho(pos, melhor, Montarias.flutua(jogador, mapa))
	if rota.is_empty():
		_toast("Não dá para chegar lá daqui.", Tema.TEXTO_SUAVE)
		return false
	caminho = rota
	_alvo_interacao = Vector2i(-1, -1)
	minerando = Vector2i(-1, -1)
	return true


## Clique no painel de missão (ou "Ir até lá" no Diário): anda sozinho até o ponto mais perto da missão.
func ir_para_missao(missao_id := "") -> void:
	if bloqueado:
		return
	var id := missao_id if missao_id != "" else _missao_em_aberto()
	if id.begins_with(Cronica.PREFIXO):
		cronica_ui.ir_para(id.trim_prefix(Cronica.PREFIXO))
		return
	if id == "" and not _proximo_passo().is_empty():
		seguir_proximo_passo()
		return
	var a: Dictionary
	if id == "":
		a = {"celulas": mapa.encontrar("X"), "interagir": true, "onde": "o Portão dos Reinos"}
		if a.celulas.is_empty():
			_toast("Saia para a rua: o Portão dos Reinos fica do lado de fora.", Tema.TEXTO_SUAVE)
			return
	else:
		a = _alvos_missao(id)
	if ir_ate_alvos(a):
		return
	if id == "":
		_toast("Não achei caminho até o Portão dos Reinos daqui.", Tema.TEXTO_SUAVE)
	else:
		_toast("%s: não dá para chegar daqui. %s" % [Missoes.def(id).titulo, Missoes.def(id).texto], Tema.TEXTO_SUAVE)


## Sai andando até a célula mais perto entre as de `a` ({celulas, interagir, onde}). false = nenhuma tem caminho.
func ir_ate_alvos(a: Dictionary) -> bool:
	guilda_ui.seguindo = false  # um destino novo cancela o "Ir até lá" da caça
	var cs: Array = a.celulas.duplicate()
	cs.sort_custom(func(x, y): return (x - pos).length_squared() < (y - pos).length_squared())
	for c in cs.slice(0, 12):  # tenta os mais perto até achar um caminho
		if c == pos:
			_toast("Você já está aqui: %s." % a.onde, Tema.TEXTO_SUAVE)
			return true
		var rota := mapa.caminho(pos, c, Montarias.flutua(jogador, mapa))
		if rota.is_empty() and (c - pos).length() > 1.01:
			continue
		caminho = rota
		_alvo_interacao = c if a.interagir else Vector2i(-1, -1)
		minerando = Vector2i(-1, -1)
		_toast("Indo até %s…" % a.onde, Tema.OURO)
		return true
	return false


## Painel da Cidade [Tab].
func abrir_cidade() -> void:
	if bloqueado:
		return
	if not mapa.exterior:
		_toast("Saia para a cidade para ver os lugares.", Tema.TEXTO_SUAVE)
		return
	var cena := TelaCidade.new()
	cena.mundo = self
	cena.jogador = jogador
	_abrir_modal(cena)


## Lugares da cidade (sem as casas de moradores) e, no fim, o totem aceso e a grama alta mais perto.
func lugares_do_painel() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for l in lugares:
		if l.tipo != "morada":
			r.append(l.duplicate())
	var totens: Array[Vector2i] = []
	for c in mapa.encontrar("@"):
		if Colecao.totem_pronto(jogador, _ks(c)):
			totens.append(c)
	var torres: Array[Vector2i] = []
	for tr in (Ginasios.torres_do_mapa(mapa.id) if mapa.exterior else []):
		torres.append(Vector2i(int(tr.x), int(tr.y)))
	for par in [["dominio", torres, true], ["totem", totens, true], ["grama", mapa.encontrar("\""), false]]:
		var cels: Array[Vector2i] = par[1]
		if cels.is_empty():
			continue
		var i := Lugares.info(par[0])
		r.append({"tipo": par[0], "nome": String(i.nome), "faz": String(i.faz), "portas": cels, "interagir": par[2], "em_breve": false})
	for l in r:
		var menor := 99999.0
		for c in l.portas:
			menor = minf(menor, Vector2(c - pos).length())
		l["passos"] = roundi(menor)
	return r


## Botão "Comprar no Mercado" da Mochila: o mago anda até o mercado desta cidade.
func ir_ao_mercado() -> void:
	if not mapa.exterior:
		_toast("Saia para a rua: todo mercado tem uma Banca de Frutas.", Tema.OURO)
		return
	for l in lugares_do_painel():
		if String(l.tipo) == "mercado":
			ir_ao_lugar(l)
			return
	_toast("Aqui não tem mercado. Procure em qualquer capital.", Tema.TEXTO_SUAVE)


func ir_ao_lugar(l: Dictionary, tela: Control = null) -> bool:
	if tela:
		_fechar_modal(tela)
	if vigilia:
		parar_vigilia("Você saiu andando.")
	var foi := ir_ate_alvos({"celulas": l.portas, "interagir": l.interagir, "onde": String(l.nome)})
	if not foi:
		_toast("Não achei caminho até %s daqui." % l.nome, Tema.TEXTO_SUAVE)
	return foi


func _atualizar_companheiro() -> void:
	companheiro = jogador.buscar(jogador.companheiro_uid)


## Recompensa em destaque: o ícone aparece grande no meio da tela com brilho, fica um instante e sobe
## sumindo. Não trava o jogo; várias seguidas entram em fila (uma depois da outra).
var _fila_recompensa := 0.0  # quando a fila de letreiros deve acabar (as conquistas esperam por ela)
var ultima_recompensa := ""  # testes
var _letreiros: Array = []   # esperando a vez: [ícone, título, texto, cor] ou [de, até] da festa de nível
var _letreiro: Control       # o que está no centro da tela agora
var _letreiro_t := 0.0
var _letreiro_dados: Array = []  # se uma tela abrir por cima antes da leitura, ele volta para a fila


## Letreiro no centro da tela. Um por vez: o próximo só entra quando o anterior sai, e nenhum aparece
## por cima de conversa, batalha ou tela aberta (espera o mago voltar ao mapa).
func _recompensa(icone: String, titulo: String, sub := "", cor := Tema.OURO) -> void:
	ultima_recompensa = titulo
	_letreiros.append([icone, titulo, sub, cor])
	_fila_recompensa = maxf(_fila_recompensa, Time.get_ticks_msec() / 1000.0) + 2.2
	_proximo_letreiro()


func _letreiro_na_tela() -> bool:
	return (is_instance_valid(_letreiro) and not _letreiro.is_queued_for_deletion()) or is_instance_valid(_resumo_conquistas)


func _proximo_letreiro() -> void:
	if _letreiros.is_empty() or bloqueado or _letreiro_na_tela():
		return
	var l: Array = _letreiros.pop_front()
	_letreiro_dados = l
	if l.size() == 2:
		festejar_nivel(int(l[0]), int(l[1]))
	else:
		_mostrar_letreiro(String(l[0]), String(l[1]), String(l[2]), l[3])


## Uma tela abriu: o letreiro sai da frente dela e, se ainda não deu tempo de ler, volta quando ela fechar.
func _recolher_letreiro() -> void:
	if not is_instance_valid(_letreiro) or _letreiro.is_queued_for_deletion():
		return
	if _t - _letreiro_t < 1.5 and not _letreiro_dados.is_empty():
		_letreiros.push_front(_letreiro_dados)
	_letreiro_dados = []
	_letreiro.queue_free()


## Clique no mapa com um letreiro já lido: ele sai e dá a vez ao próximo.
func _adiantar_letreiro() -> void:
	if not is_instance_valid(_letreiro) or _letreiro.is_queued_for_deletion() or _t - _letreiro_t < 0.7:
		return
	var r := _letreiro
	_letreiro = null
	var tw := create_tween()
	tw.tween_property(r, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func(): if is_instance_valid(r): r.queue_free())


func _mostrar_letreiro(icone: String, titulo: String, sub: String, cor: Color) -> void:
	var r := Control.new()
	_letreiro = r
	_letreiro_t = _t
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(420, 300)
	r.position = Vector2(640 - 210, 170)
	r.pivot_offset = Vector2(210, 110)
	r.modulate.a = 0.0
	r.z_index = 50
	add_child(r)
	var brilho := Control.new()
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brilho.size = r.size
	brilho.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		brilho.draw_circle(Vector2(210, 110), 104, Color(0.07, 0.05, 0.14, 0.78))
		brilho.draw_rect(Rect2(20, 190, 380, 100 if sub != "" else 52), Color(0.07, 0.05, 0.14, 0.82))
		for i in 12:
			var a := t * 0.8 + TAU * i / 12.0
			brilho.draw_line(Vector2(210, 110) + Vector2.from_angle(a) * 70, Vector2(210, 110) + Vector2.from_angle(a) * 150, Color(cor, 0.35), 6)
		brilho.draw_circle(Vector2(210, 110), 90, Color(cor, 0.22))
		brilho.draw_circle(Vector2(210, 110), 64, Color(cor, 0.28))
		brilho.draw_arc(Vector2(210, 110), 104, 0, TAU, 48, Color(cor, 0.9), 3))
	r.add_child(brilho)
	var ic: Control
	if icone.begins_with("res://") and ResourceLoader.exists(icone):  # arte de criatura
		var tr := TextureRect.new()
		tr.texture = load(icone)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic = tr
	else:
		ic = Tema.icone_item(icone, 128)
	ic.position = Vector2(146, 46)
	ic.size = Vector2(128, 128)
	r.add_child(ic)
	var l := Tema.label(titulo, 30, cor, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 196)
	l.size = Vector2(420, 40)
	r.add_child(l)
	if sub != "":
		var s := Tema.label(sub, 16, Tema.TEXTO, true)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.position = Vector2(0, 238)
		s.size = Vector2(420, 50)
		r.add_child(s)
	Som.efeito("recompensa")
	r.scale = Vector2(0.3, 0.3)
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(r, "scale", Vector2(1.12, 1.12), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(clampf(0.9 + sub.length() * 0.018, 1.1, 2.6))  # tempo de ler
	tw.tween_property(r, "position:y", r.position.y - 70, 0.5).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(r, "modulate:a", 0.0, 0.5)
	tw.tween_callback(r.queue_free)
	var gira := r.create_tween().set_loops()
	gira.tween_callback(brilho.queue_redraw).set_delay(0.05)


# ---------------------------------------------------------------- subir de nível

var _ate_conquistas := 0  # segundos até a próxima conferida das conquistas
var _aco_visto := -1
var _festa_nivel: Control


## Percebe o que mudou no jogador, venha de onde vier: gastou Aço (moeda) ou subiu de nível (festa).
func _notar_ganhos() -> void:
	var aco := jogador.inventario.aco_negro
	if aco < _aco_visto:
		Som.efeito("moeda")
	_aco_visto = aco
	var visto := int(jogador.mundo.get("nivel_festejado", 0))
	if visto <= 0:  # save de antes desta festa: começa a contar daqui
		jogador.mundo["nivel_festejado"] = jogador.nivel
	elif jogador.nivel > visto and not bloqueado and _t > 0.6:
		jogador.mundo["nivel_festejado"] = jogador.nivel
		festejar_nivel(visto, jogador.nivel)


## Festa de subir de nível: medalhão com o número, raios girando e o que esse nível abriu.
## Fica alguns segundos por cima do mundo, sem travar o jogo; clique some com ela.
func festejar_nivel(de: int, ate: int) -> void:
	if is_instance_valid(_festa_nivel):
		_festa_nivel.queue_free()
	elif _letreiro_na_tela():
		_letreiros.push_front([de, ate])
		return
	Som.jingle("conquista_jingle")
	_atualizar_hud()
	var itens := Marcos.entre(jogador, de, ate)
	var pontos := (ate - de) * int(Dados.progressao.mago.pontos_atributo_por_nivel)
	itens.push_front({"icone": "essencia_mistica", "texto": "+%d ponto%s de atributo" % [pontos, "" if pontos == 1 else "s"]})
	itens = itens.slice(0, 5)
	var alt := 262.0 + 38.0 * itens.size()
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(460, alt)  # termina antes da coluna de avisos da direita
	r.position = Vector2(400, maxf(70.0, 330.0 - alt / 2.0))
	r.pivot_offset = r.size / 2.0
	r.z_index = 60
	add_child(r)
	_festa_nivel = r
	_letreiro = r
	_letreiro_dados = [de, ate]
	_letreiro_t = _t
	var c := Vector2(230, 104)
	var fundo := Control.new()
	fundo.size = r.size
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.draw.connect(func():
		var t := _t
		fundo.draw_style_box(Tema.caixa(Color(0.07, 0.05, 0.14, 0.9), 20, Tema.OURO, 3, 0), Rect2(4, 104, 452, alt - 104))
		for i in 16:
			var a := t * 0.5 + TAU * i / 16.0
			fundo.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a - 0.05) * 74, c + Vector2.from_angle(a + 0.05) * 74,
				c + Vector2.from_angle(a + 0.09) * (150 + 12 * sin(t * 3 + i)), c + Vector2.from_angle(a - 0.09) * (150 + 12 * sin(t * 3 + i))]), Color(Tema.OURO, 0.22))
		fundo.draw_circle(c, 88, Color("#2a1c4a"))
		fundo.draw_circle(c, 78, Color("#7b45d6"))
		fundo.draw_circle(c, 68, Color("#4b2a94"))
		fundo.draw_arc(c, 88, 0, TAU, 64, Tema.OURO, 5, true)
		for i in 7:  # as 7 runas dos elementos em volta do medalhão
			fundo.draw_circle(c + Vector2.from_angle(-PI / 2 + TAU * i / 7.0 + t * 0.3) * 88, 7, Tema.cor_elemento(["fogo", "agua", "floresta", "pedra", "vento", "neve", "pantano"][i])))
	r.add_child(fundo)
	var num := Tema.label(str(ate), 74, Color.WHITE, true)
	num.add_theme_constant_override("outline_size", 12)
	num.add_theme_color_override("font_outline_color", Color("#1c1036"))
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.position = c - Vector2(90, 56)
	num.size = Vector2(180, 108)
	r.add_child(num)
	var ti := Tema.label("Nível de mago %d!" % ate, 34, Tema.OURO, true)
	ti.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ti.position = Vector2(4, 196)
	ti.size = Vector2(452, 46)
	r.add_child(ti)
	var linhas: Array = []
	for i in itens.size():
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.position = Vector2(22, 248 + 38 * i)
		h.size = Vector2(424, 34)
		h.add_theme_constant_override("separation", 10)
		var ic := String(itens[i].icone)
		if ic != "" and ResourceLoader.exists("res://arte/itens/%s.png" % ic):
			h.add_child(Tema.icone_item(ic, 32))
		else:
			var est := Tema.label("★", 22, Tema.OURO, true)
			est.custom_minimum_size = Vector2(32, 0)
			est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			h.add_child(est)
		var tx := Tema.label(String(itens[i].texto), 16, Tema.TEXTO, true)
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(tx)
		h.modulate.a = 0.0
		r.add_child(h)
		linhas.append(h)
	r.scale = Vector2(0.2, 0.2)
	r.modulate.a = 0.0
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(r, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for l in linhas:
		tw.tween_callback(Som.efeito.bind("bonus", -4.0))
		tw.tween_property(l, "modulate:a", 1.0, 0.22)
	tw.tween_interval(2.6 + 0.5 * itens.size())
	tw.tween_property(r, "modulate:a", 0.0, 0.5)
	tw.tween_callback(r.queue_free)
	var gira := r.create_tween().set_loops()
	gira.tween_callback(fundo.queue_redraw).set_delay(0.033)


func _recompensa_criatura(m: Mistico, titulo: String, sub := "") -> void:
	_recompensa("res://arte/criaturas/%s.png" % m.especie_id, titulo, sub, Tema.OURO)


func _toast(texto: String, cor := Tema.TEXTO) -> void:
	if texto.begins_with("Você subiu para o nível de mago"):
		return  # a festa de nível já conta isso no centro da tela
	if cor == Tema.RUIM:
		Som.efeito("ui_erro")
	if toasts.get_child_count() >= MAX_TOASTS:
		if cor != Tema.RUIM:  # erro responde na hora; o resto espera a vez
			_toasts_fila.append([texto, cor])
			if _toasts_fila.size() > 8:
				_toasts_fila.pop_front()
			return
		_tirar_toast()
	_por_toast(texto, cor)


const MAX_TOASTS := 3
var _toasts_fila: Array = []  # [texto, cor] esperando lugar no canto


## remove_child antes do queue_free: o queue_free só apaga no fim do quadro, e a contagem não cairia.
func _tirar_toast() -> void:
	var velho := toasts.get_child(0)
	toasts.remove_child(velho)
	velho.queue_free()


## Com fila, o aviso mais antigo sai depois de 1,8 s para dar lugar ao próximo.
func _proximo_toast() -> void:
	if _toasts_fila.is_empty():
		return
	if toasts.get_child_count() >= MAX_TOASTS:
		if _t - float(toasts.get_child(0).get_meta("t", 0.0)) < 1.8:
			return
		_tirar_toast()
	var x: Array = _toasts_fila.pop_front()
	_por_toast(x[0], x[1])


func _por_toast(texto: String, cor: Color) -> void:
	var p := PanelContainer.new()
	p.set_meta("t", _t)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.92), 10, cor, 2, 8))
	var l := Tema.label(texto, 15, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(370, 0)
	p.add_child(l)
	toasts.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(clampf(1.8 + texto.length() * 0.04, 3.5, 8.0))  # aviso longo fica mais
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


## Vários ganhos do mesmo momento (fim de batalha): um aviso só, uma linha para cada. O que já vai
## aparecer no centro da tela (nível, primeira vitória do dia, Doce Universal) não se repete aqui.
func _toast_ganhos(linhas: Array) -> void:
	var r := linhas.filter(func(t): return not (String(t).begins_with("Você subiu para o nível de mago") \
		or String(t).begins_with("Primeira vitória do dia") or String(t).begins_with("+1 Doce Universal!")))
	if not r.is_empty():
		_toast("\n".join(r), Tema.BOM)


func _checar_zona() -> void:
	var nome := mapa.nome
	if mapa.exterior:
		var z := mapa.zona_em(pos)
		nome = z.get("nome", mapa.nome)
	if nome == _zona_atual:
		return
	_zona_atual = nome
	faixa_zona_lbl.text = nome
	var tw := create_tween()
	tw.tween_property(faixa_zona, "modulate:a", 1.0, 0.35)
	tw.tween_interval(2.0)
	tw.tween_property(faixa_zona, "modulate:a", 0.0, 0.6)


# ================================================================ loop

func _process(dt: float) -> void:
	_t += dt
	_notar_ganhos()
	_proximo_letreiro()
	_proximo_toast()
	if is_instance_valid(_resumo_conquistas):  # espera a tela fechar
		_resumo_conquistas.visible = not bloqueado
	while not jogador.avisos.is_empty():
		var av = jogador.avisos.pop_front()
		if av is Dictionary and av.has("recompensa"):  # [ícone, título, texto, cor]
			var rc: Array = av.recompensa
			_recompensa(String(rc[0]), String(rc[1]), String(rc[2]), Color(String(rc[3])))
		elif av is Dictionary and av.has("bau"):  # baú ganho: o símbolo no centro da tela
			var inf := BausEspirito.info(String(av.bau))
			_recompensa(String(av.bau), String(inf.get("nome", "Baú Espiritual")) + "!", "Abra na tela de Espíritos (Mago ▸ Espíritos).", Color(String(inf.get("cor", "#ffcc33"))))
		else:
			_toast(String(av), Tema.OURO)
	for nome in Colecao.avancar_efeitos(jogador, dt):
		_toast("%s acabou." % nome, Tema.TEXTO_SUAVE)
		_atualizar_efeitos_hud()
	Pocoes.aplicar(jogador)
	_tempo_hud_efeitos += dt
	if _tempo_hud_efeitos >= 1.0:
		_tempo_hud_efeitos = 0.0
		_atualizar_efeitos_hud()
		var acabou := Cozinha.conferir_fim(jogador)
		if acabou != "":
			_toast("O efeito de %s acabou." % acabou, Tema.TEXTO_SUAVE)
			_aplicar_espiritos()
		if not bloqueado and not _ovos_prontos.is_empty():
			_mostrar_ovo_pronto()
		if not bloqueado:  # depois da batalha ou da tela aberta, o prêmio aparece no mundo
			_ate_prontas -= 1
			if _ate_prontas <= 0:
				_ate_prontas = 4
				_atualizar_prontas()
			verificar_rotina()
			festa_ui.verificar()
			guilda_ui.processar(1.0)
			_ate_conquistas -= 1
			if _ate_conquistas <= 0 and _t > 2.0 and _fila_recompensa < Time.get_ticks_msec() / 1000.0:  # um símbolo por vez
				_ate_conquistas = 3
				verificar_conquistas()
	jogador.diario.tempo_jogo_s = float(jogador.diario.get("tempo_jogo_s", 0.0)) + dt
	_arrumar_hud()
	var livre := semana_ui.posicionar(_hud_painel.position.y + _hud_painel.size.y * _hud_painel.scale.y + 8)
	if festa_ui.botao:  # HUD grande: o painel do mago cresce e a festa desce para a coluna da esquerda
		var tem_semana: bool = semana_ui.botao != null and semana_ui.botao.visible
		var baixo: float = livre.y - 5 + (semana_ui.botao.size.y * _escala_feita + 8 if tem_semana else 0.0)
		festa_ui.botao.position = Vector2(604, 14) if _escala_feita == 1.0 else Vector2(16, baixo)
	if passos_ui.botao:  # debaixo do aviso da semana (e da festa, quando ela desce para esta coluna)
		var y_p: float = livre.y - 5 + (semana_ui.botao.size.y * _escala_feita + 8 if semana_ui.botao != null and semana_ui.botao.visible else 0.0)
		if _escala_feita != 1.0 and festa_ui.botao and festa_ui.botao.visible:
			y_p += festa_ui.botao.size.y * _escala_feita + 8
		passos_ui.botao.position = Vector2(16, y_p)
	if casa_ui and casa_ui.painel and casa_ui.painel.visible:  # abaixo do painel do mago, encolhendo se não couber até a barra
		var pc: Control = casa_ui.painel
		pc.position.y = _hud_painel.position.y + _hud_painel.size.y * _hud_painel.scale.y + 4
		var sc := clampf((barra_hud.position.y - 6.0 - pc.position.y) / maxf(1.0, pc.get_combined_minimum_size().y), 0.8, 1.0)
		pc.scale = Vector2(sc, sc)
	if hud_seq and hud_seq.visible:  # logo abaixo do painel do mago, que muda de altura
		hud_seq.position = livre
	for k in _giros_totem.keys():
		_giros_totem[k] -= dt
		if _giros_totem[k] <= 0.0:
			_giros_totem.erase(k)
	_processar_vigilia()
	festa_ui.processar(dt)
	semana_ui.processar(dt)
	passos_ui.processar(dt)
	ginasios_ui.processar(dt)
	andarilhos_ui.processar(dt)
	invasao_ui.processar(dt)
	cerco_ui.processar(dt)
	baus_ui.processar(dt)
	montarias_ui.processar(dt)
	btn_montar.visible = mapa.exterior and Montarias.pronta(jogador) != ""
	cronica_ui.processar(dt)
	falas_ui.processar(dt)
	if not _pular_recarga:
		for k in pedras:
			pedras[k].avancar(dt * (1.0 + minf(0.6, Talentos.bonus(jogador, "recarga"))))
	_pular_recarga = false
	if not bloqueado and not _vaga_apresentada and Aprendizes.vaga_pendente(jogador):
		apresentar_aprendiz()
	if not bloqueado and Rastreio.desbloqueado(jogador) and not jogador.mundo.get("rastreio_entregue", false):
		entregar_rastreio()
	if not bloqueado:
		Rastreio.avancar(jogador, mapa.id, dt)
	if casa_ui:
		casa_ui.atualizar_companheiro(dt)
	_processar_mineracao(dt)  # segue batendo com a mochila ou outro menu aberto
	if not bloqueado:
		_processar_movimento(dt)
		_tempo_autosave += dt
		_tempo_fendas += dt
		if _tempo_fendas >= 30.0:
			_tempo_fendas = 0.0
			_atualizar_fendas()
		if _tempo_autosave >= AUTOSALVAR_A_CADA:
			_autosalvar()
	pos_vis = pos_vis.move_toward(Vector2(pos), dt / _passo())
	_tique = maxf(0.0, _tique - dt)
	_tremor_pedra = maxf(0.0, _tremor_pedra - dt)
	_avancar_fx_mina(dt)
	_atualizar_camera()
	# companheiro segue um pouco atrás e de lado, sem cobrir o mago
	# quanto maior a criatura, mais longe ela anda
	var meia := 0.0
	if companheiro:
		meia = CasaUI.altura_na_casa(companheiro) / T * 0.5 + montarias_ui.folga(direcao)
	var lado := Vector2(maxf(0.8, 0.35 + meia), 0.15) if direcao.y != 0 else Vector2(0, 0.1)
	var atras := pos_vis - Vector2(direcao) * (0.6 if direcao.y != 0 else maxf(0.6, 0.35 + meia)) + lado
	if _comp_vis == Vector2.INF:
		_comp_vis = atras
	_comp_vis = _comp_vis.lerp(atras, minf(1.0, dt * 7.0))
	if absf(pos_vis.x - _comp_vis.x) > 0.3:
		_comp_olha = signf(pos_vis.x - _comp_vis.x)  # olha para o mago
	_atualizar_dica()
	mundo_cv.queue_redraw()
	nevoa_cv.queue_redraw()
	efeitos_cv.queue_redraw()
	minimapa.queue_redraw()


## Modo Foto: a câmera anda solta, sem mostrar o vazio fora do mapa. Com zoom só o miolo da tela aparece.
func _camera_da_foto(alvo: Vector2, tela: Vector2, mundo_px: Vector2) -> void:
	var borda := (tela - tela / foto_zoom) / 2.0
	for eixo in 2:
		if mundo_px[eixo] <= tela[eixo] / foto_zoom:
			alvo[eixo] = (mundo_px[eixo] - tela[eixo]) / 2.0
			foto_desvio[eixo] = 0.0
			continue
		var quer := alvo[eixo] + foto_desvio[eixo]
		var fica := clampf(quer, -borda[eixo], mundo_px[eixo] - tela[eixo] + borda[eixo])
		foto_desvio[eixo] += fica - quer  # na borda o desvio não acumula
		alvo[eixo] = fica
	camera = alvo.round()


func _atualizar_camera() -> void:
	# usa o tamanho de referência enquanto o Control ainda não tem tamanho (evita tela cinza no 1º quadro)
	var tela := size if size.x > 0 and size.y > 0 else Vector2(1280, 720)
	var mundo_px := Vector2(mapa.largura, mapa.altura) * T
	var alvo := pos_vis * T + Vector2(T, T) / 2 - tela / 2
	# prédio grande logo acima do jogador: sobe a câmera até mostrar o telhado
	# (o jogador nunca fica a menos de 3 tiles da borda de baixo)
	var quer := 0.0
	var pe := (pos_vis.y + 1.0) * T
	for o in _objetos:
		var r: Rect2 = o.rect
		if o.chao or r.size.y < 6 * T or r.end.y > pe or pe - r.end.y > 5 * T:
			continue
		if r.end.x < alvo.x or r.position.x > alvo.x + tela.x:
			continue
		var topo := r.position.y - T * 0.5
		quer = maxf(quer, alvo.y - topo)
	quer = clampf(quer, 0.0, maxf(0.0, tela.y / 2 - 3.0 * T))
	if _modal_e_dialogo():  # a caixa de fala cobre a parte de baixo: o mago fica acima dela
		quer = minf(quer, -1.5 * T)
	_cam_sobe = lerpf(_cam_sobe, quer, 0.12)
	if absf(_cam_sobe - quer) < 0.5:
		_cam_sobe = quer
	alvo.y -= _cam_sobe
	if foto_ativa:
		_camera_da_foto(alvo, tela, mundo_px)
		return
	for eixo in 2:
		if mundo_px[eixo] <= tela[eixo]:
			alvo[eixo] = (mundo_px[eixo] - tela[eixo]) / 2.0
		else:
			alvo[eixo] = clampf(alvo[eixo], 0, mundo_px[eixo] - tela[eixo])
	camera = alvo.round()
	if _tique > 0.0:
		camera += Vector2(randf_range(-2, 2), randf_range(-1, 1)).round()


func _processar_movimento(dt: float) -> void:
	_cooldown_passo -= dt
	if _cooldown_passo > 0:
		return
	var d := Vector2i.ZERO
	if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
		d = Vector2i.UP
	elif Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
		d = Vector2i.DOWN
	elif Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
		d = Vector2i.LEFT
	elif Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
		d = Vector2i.RIGHT
	if not entrada_real:
		d = Vector2i.ZERO
	if d == Vector2i.ZERO and toque:
		d = toque.direcao
	if d != Vector2i.ZERO:
		if vigilia:
			parar_vigilia("Você saiu andando.")
		caminho.clear()
		guilda_ui.seguindo = false
		_alvo_interacao = Vector2i(-1, -1)
		direcao = d
		_tentar_passo(pos + d)
	elif not caminho.is_empty():
		var prox: Vector2i = caminho.pop_front()
		direcao = prox - pos
		_tentar_passo(prox)
	elif _alvo_interacao != Vector2i(-1, -1):
		var alvo := _alvo_interacao
		_alvo_interacao = Vector2i(-1, -1)
		if (alvo - pos).length() <= 1.01:
			direcao = alvo - pos if alvo != pos else direcao
			interagir(alvo)


## Tempo de um passo: as botas do Mural da Oficina deixam o mago mais rápido.
func _passo() -> float:
	return PASSO / Oficina.mult_velocidade(jogador) / Montarias.velocidade(jogador, mapa)


var _ovos_prontos: Array = []  # chocados esperando a vez de aparecer
var cena_ovo: AberturaOvo  # testes


## Mostra o próximo ovo chocado: os raros para cima ganham a cena; os outros, o símbolo no centro da tela.
func _mostrar_ovo_pronto() -> void:
	var ch: Dictionary = _ovos_prontos.pop_front()
	var mo: Mistico = ch.mistico
	_autosalvar()
	_toast("O %s chocou: %s%s! +%d fragmentos." % [ch.get("nome", "ovo"), mo.nome, " ★" if mo.cintilante else "", int(ch.fragmentos)], Tema.OURO)
	if bool(ch.get("filhote", false)):
		_toast("Herdou dos pais: HP %d · ATK %d · DEF %d (IV %d%%)." % [mo.iv.hp, mo.iv.atk, mo.iv.def, mo.iv_porcento()], Color("#ffb3d9"))
	if not bool(Ovos.info(String(ch.raridade)).get("cinema", false)) and not mo.cintilante:
		Som.efeito("ovo_chocar")
		Som.voz_de(mo)
		_recompensa_criatura(mo, "Chocou: %s!" % mo.nome, "+%d fragmentos" % int(ch.fragmentos))
		return
	cena_ovo = AberturaOvo.new()
	cena_ovo.resultado = ch
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_modal.add_child(cena_ovo)
	var c := cena_ovo
	c.terminou.connect(func(): _fechar_modal(c))


func _tentar_passo(c: Vector2i) -> void:
	var voa := Montarias.flutua(jogador, mapa)
	if not (mapa.passavel_voando(c) if voa else mapa.passavel(c)):
		_cooldown_passo = _passo() * 0.5
		return
	pos = c
	_passos += 1
	if _passos % 2 == 0 and not voa:
		Som.efeito("passo", 0.0, 1.0 if mapa.exterior else 1.25, 0.12)
	Companheiro.ao_andar(jogador, _passos)
	jogador.diario["casas_andadas"] = int(jogador.diario.get("casas_andadas", 0)) + 1  # desafio do dia "Ande N passos"
	if vigilia == null:  # na Vigília os passos não chocam ovos (pedido do dono)
		_ovos_prontos.append_array(Ovos.andar(jogador, Lar.mult(jogador, "ovos") * Montarias.peso_ovo(jogador, mapa), rng))
		_companheira_achou(Companheiro.andar(jogador, Montarias.peso_ovo(jogador, mapa)))
		Sagas.juntos(jogador, "andar", 1, [jogador.buscar(jogador.companheiro_uid)])
		var posto := Creche.andar(jogador, Lar.mult(jogador, "ovos") * Montarias.peso_ovo(jogador, mapa), rng)
		if not posto.is_empty():
			_ovo_da_creche(posto)
	_cooldown_passo = _passo()
	minerando = Vector2i(-1, -1)
	_revelar()
	_checar_zona()
	var porta := mapa.porta_em(pos)
	if not porta.is_empty():
		caminho.clear()
		_atravessar(porta)
		return
	if mapa.exterior and mapa.tile(pos) == "\"" and not voa:  # quem flutua não acorda a grama
		if vigilia == null and guilda_ui.pisou_grama():  # o Procurado do contrato apareceu
			return
		if rng.randf() < Colecao.chance_encontro(jogador, Campanha.chance_encontro(Armadura.percepcao(jogador))):
			caminho.clear()
			_encontro()


var _frag_t := -9.0  # quando a companheira achou o último fragmento (o "+1" sobe em cima dela)
var _frag_n := 0


## A companheira achou fragmentos andando: um "+1" pequeno sobe dela. O aviso grande só sai quando fecha a conta da evolução.
func _companheira_achou(n: int) -> void:
	var m := jogador.buscar(jogador.companheiro_uid)
	if n <= 0 or m == null:
		return
	_frag_t = _t
	_frag_n = n
	var ev = Dados.especies[m.especie_id].get("evolucao")
	if ev is Dictionary:
		var tem := jogador.inventario.quantidade(Progressao.chave_fragmento(m.especie_id))
		if tem >= int(ev.fragmentos) and tem - n < int(ev.fragmentos):
			_toast("%s juntou os %d fragmentos para evoluir!" % [m.nome_exibido(), int(ev.fragmentos)], Tema.OURO)


func _desenhar_fragmento(c: CanvasItem, p: Vector2) -> void:
	var k := (_t - _frag_t) / 1.8
	if k < 0.0 or k > 1.0:
		return
	var a := minf(1.0, (1.0 - k) * 2.5)
	var txt := "+%d fragmento%s" % [_frag_n, "" if _frag_n == 1 else "s"]
	var f := get_theme_default_font()
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var q := p + Vector2(-w * 0.5, -40.0 * (1.0 - pow(1.0 - k, 2.0)))
	c.draw_string_outline(f, q, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0.08, 0.04, 0.14, a))
	c.draw_string(f, q, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffd86b", a))


func _ovo_da_creche(o: Dictionary) -> void:
	var cor := Color(String(Ovos.info(String(o.r)).cor))
	_toast("A Cuidadora mandou avisar: nasceu um %s na Creche!" % Ovos.nome_de(o), Color("#ffb3d9"))
	_recompensa("ovo_" + String(o.r), Ovos.nome_de(o) + "!", "Já está chocando: ande para abrir." if Ovos.em(o) != "" else "Guardado: ponha numa incubadora [U].", cor)
	_autosalvar()


func _atravessar(porta: Dictionary) -> void:
	# portas dos interiores com condição: nível mínimo de mago, a torre (H8) e salas do covil trancadas
	if not AcoesInterior.porta_liberada(jogador, porta):
		pos -= direcao  # volta para a frente da porta
		pos_vis = Vector2(pos)
		if String(porta.get("trancada", "")) == "torre":
			_porta_torre()
		else:
			_dialogo(AcoesInterior.falas_porta_trancada(jogador, porta))
		return
	bloqueado = true
	Som.efeito("porta")
	var tw := create_tween()
	tw.tween_property(veu, "color:a", 1.0, 0.25)
	await tw.finished
	_entrar_mapa(String(porta.mapa), Vector2i(int(porta.x), int(porta.y)))
	direcao = Vector2i.DOWN if mapa.exterior else Vector2i.UP
	_process(0.0)
	var tw2 := create_tween()
	tw2.tween_property(veu, "color:a", 0.0, 0.3)
	await tw2.finished
	bloqueado = false


## Monta a imagem da névoa a partir de `revelado` (chamado ao entrar no mapa).
func _montar_nevoa() -> void:
	_nevoa_img = null
	_nevoa_tex = null
	if not mapa.exterior:
		return
	_nevoa_img = Image.create(mapa.largura, mapa.altura, false, Image.FORMAT_RGBA8)
	for y in mapa.altura:
		for x in mapa.largura:
			_nevoa_img.set_pixel(x, y, Color(COR_NEVOA, 0.0 if revelado[y * mapa.largura + x] else 0.96))
	# 1 px por tile; o shader nevoa.gdshader borra e recorta a borda em nuvem
	_nevoa_tex = ImageTexture.create_from_image(_nevoa_img)


func _desenhar_nevoa() -> void:
	if _nevoa_tex == null or mapa == null or not mapa.exterior:
		return
	# cada pixel fica no centro do seu tile; a borda do mapa repete a última linha (sem faixa clara)
	var r := Rect2(-camera, Vector2(mapa.largura, mapa.altura) * T)
	(nevoa_cv.material as ShaderMaterial).set_shader_parameter("leve", Config.qualidade_baixa())
	nevoa_cv.draw_texture_rect(_nevoa_tex, r, false)


func _revelar() -> void:
	if not mapa.exterior:
		return
	var raio := 7 + int(jogador.atributos.percepcao / 5)
	var mudou := false
	for y in range(pos.y - raio, pos.y + raio + 1):
		for x in range(pos.x - raio, pos.x + raio + 1):
			var c := Vector2i(x, y)
			if mapa.dentro(c) and (c - pos).length() <= raio + 0.5 and revelado[y * mapa.largura + x] == 0:
				revelado[y * mapa.largura + x] = 1
				if _nevoa_img:
					_nevoa_img.set_pixel(x, y, Color(COR_NEVOA, 0.0))
				if _minimapa_img:
					_desenho_mapa.pintar(_minimapa_img, c, MINI_Q)
				mudou = true
	if mudou and _nevoa_tex:
		_nevoa_tex.update(_nevoa_img)
	if mudou and _minimapa_tex:
		_minimapa_tex.update(_minimapa_img)


func _unhandled_input(ev: InputEvent) -> void:
	if bloqueado or not entrada_real:
		return
	if casa_ui and casa_ui.entrada(ev):
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_E, KEY_SPACE, KEY_ENTER:
				interagir(pos + direcao)
			KEY_F1:
				abrir_criador()
			KEY_F2:
				abrir_mapa()
			KEY_N:
				alternar_vigilia()
			KEY_SHIFT:
				montarias_ui.alternar()
			KEY_TAB:
				abrir_cidade()
			KEY_I:
				abrir_estabulo()
			KEY_J:
				abrir_diario()
			KEY_V:
				abrir_trajes()
			KEY_Z:
				abrir_foto()
			KEY_G:
				abrir_espiritos()
			KEY_M:
				abrir_ficha()
			KEY_H:
				abrir_arvore()
			KEY_O:
				abrir_oficina()
			KEY_K:
				abrir_bestiario()
			KEY_U:
				abrir_ovos()
			KEY_P:
				abrir_evolucao()
			KEY_L:
				ir_para_casa()
			KEY_Y:
				abrir_rotina()
			KEY_F:
				festa_ui.abrir()
			KEY_Q:
				semana_ui.abrir()
			KEY_B:
				abrir_mochila()
			KEY_C:
				abrir_colecao()
			KEY_X:
				abrir_deck()
			KEY_T:
				abrir_time()
			KEY_R:
				abrir_rastreio()


func _clique_mundo(ev: InputEvent) -> void:
	if not entrada_real:
		return
	if bloqueado:
		return
	if casa_ui and casa_ui.decorando:
		if ev is InputEventMouse:
			casa_ui.entrada(ev)
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var c := Vector2i(((ev.position + camera) / T).floor())
		if not mapa.dentro(c):
			return
		if vigilia:
			parar_vigilia("Você saiu andando.")
		_adiantar_letreiro()
		if minerando != Vector2i(-1, -1) and c == minerando:
			golpe_certeiro()
			return
		minerando = Vector2i(-1, -1)
		if not mapa.passavel(c) and _interage(c):
			if (c - pos).length() <= 1.01:
				direcao = c - pos if c != pos else direcao
				interagir(c)
				return
			caminho = mapa.caminho(pos, c, Montarias.flutua(jogador, mapa))
			_alvo_interacao = c
		else:
			caminho = mapa.caminho(pos, c, Montarias.flutua(jogador, mapa))
			_alvo_interacao = Vector2i(-1, -1)


func _interage(c: Vector2i) -> bool:
	return _texto_dica(c) != ""


func _texto_dica(f: Vector2i) -> String:
	if not mapa.extras.has(f):
		var bd := andarilhos_ui.dica(f)
		if bd != "":
			return bd
	var fd := _fenda_perto(f)
	if not fd.is_empty():
		return "[E] Fenda de raid %s" % Raids.rotulo(fd)
	if mapa.extras.has(f):
		var ex := String(mapa.extras[f])
		if cronica_ui.eh(ex):
			return cronica_ui.dica(ex)
		if ginasios_ui.eh(ex):
			return ginasios_ui.dica(ex)
		if rua_ui.eh(ex):
			return rua_ui.dica(ex)
		if invasao_ui.eh(ex):
			return invasao_ui.dica(ex)
		if cerco_ui.eh(ex):
			return cerco_ui.dica(ex)
		if baus_ui.eh(ex):
			return baus_ui.dica(ex)
		return semana_ui.dica(ex) if semana_ui.eh(ex) else festa_ui.dica(ex)
	var t := mapa.tile(f) if mapa.dentro(f) else ""
	if not mapa.exterior:
		var ac: Dictionary = AcoesInterior.acao_em(mapa, f)
		if not ac.is_empty():
			return String(ac.get("dica", "[E] Examinar"))
		if t == "N":
			return "[E] Conversar com %s" % mapa.npcs.get(_k(f), {}).get("nome", "alguém")
		if mapa.escuro and PEDRA_LETRA.has(t):
			var pm: PedraMineracao = pedras.get(_k(f))
			if pm:
				return ("[E] Minerar %s (%d batidas)" % [pm.dados().nome, pm.batidas_restantes]) if not pm.esgotada() else "Pedra esgotada: renasce em %ds" % int(pm.recarga_restante)
		match t:
			"L":
				return "[E] Descansar na cama (cura e salva)"
			"A":
				return "[E] Abrir o baú (Estábulo)"
			"t":
				return "[E] Ler o diário na mesa"
			"k":
				return "[E] Examinar o caldeirão"
			"B", "c":
				return "[E] Examinar"
		var peca := Curiosidades.em(mapa, f)
		return Curiosidades.dica(jogador, peca) if peca != "" else ""
	if ermo_ui.eh(t):
		return ermo_ui.dica(t)
	match t:
		"w", "v", "8", "9", "0":
			var p: PedraMineracao = pedras.get(_k(f))
			if p == null:
				return ""
			return ("[E] Minerar %s (%d batidas)" % [p.dados().nome, p.batidas_restantes]) if not p.esgotada() else "Pedra esgotada: renasce em %ds" % int(p.recarga_restante)
		"b":
			var pronta := float(jogador.mundo.arbustos.get(_ks(f), 0)) <= Time.get_unix_time_from_system()
			return "[E] Coletar no arbusto" if pronta else "Arbusto vazio: volte mais tarde"
		"@":
			var ch := _ks(f)
			return "[E] Girar o Totem Rúnico" if Colecao.totem_pronto(jogador, ch) else "Totem apagado: volta a brilhar em %d s" % Colecao.segundos_para_totem(jogador, ch)
		"O":
			return "[E] Falar com Ozne"
		"N":
			return "[E] Conversar com %s" % mapa.npcs.get(_k(f), {}).get("nome", "aldeão")
		"X":
			return "[E] Usar o Portão dos Reinos"
		"s":
			return "[E] Ler a placa"
		"K":
			return "[E] Comprar no mercado"
		"j":
			return "[E] Entrar no Santuário de Cura"
		"V", "a":
			return "[E] Duelar na Arena (Treinadora Vela)"
		"F":
			return "[E] Beber da fonte (cura o time)"
	if mapa.falas_portas.has(t):
		return "[E] Examinar"
	return ""


func _atualizar_dica() -> void:
	var txt := _texto_dica(pos + direcao)
	var porta_f := mapa.porta_em(pos + direcao)
	if not porta_f.is_empty():
		txt = "Entrar: %s" % String(porta_f.get("nome", porta_f.get("rotulo", ""))) if porta_f.has("nome") or porta_f.has("rotulo") else ("Sair" if Casa.eh_casa(mapa.id) and not Casa.eh_casa(String(porta_f.get("mapa", ""))) else "Entrar")
	if minerando != Vector2i(-1, -1):
		txt = ""
	if ControleToque.ativo:
		txt = txt.trim_prefix("[E] ")
	dica.visible = txt != "" and not bloqueado
	if dica.text != txt:
		dica.text = txt
		dica.reset_size()  # a caixa acompanha o texto
	dica.position.x = roundf(640.0 - dica.size.x * dica.scale.x / 2.0)
	var tl := "Lugares" if ControleToque.ativo else "Lugares  [Tab]"
	if btn_lugares.text != tl:
		btn_lugares.text = tl
		btn_lugares.set_deferred("size", Vector2(100 if ControleToque.ativo else 140, 30))


# ================================================================ interações

func interagir(c: Vector2i) -> void:
	if not mapa.extras.has(c):
		var bt := andarilhos_ui.em(c)
		if not bt.is_empty():
			andarilhos_ui.interagir(bt)
			return
	var ip := _passeio_em(c)
	if ip >= 0:
		var ps: Dictionary = mapa.passeios[ip]
		if ps.has("papel"):
			falas_ui.calar()
			if await cronica_ui.falar_com(String(ps.get("nome", ""))):
				return
			await _dialogo(Falas.conversar(jogador, mapa, ps, "p%d" % ip, rng))
			_depois_da_conversa()
			return
	var fd := _fenda_perto(c)
	if not fd.is_empty():
		abrir_fenda(fd)
		return
	if mapa.extras.has(c):
		if cronica_ui.eh(String(mapa.extras[c])):
			cronica_ui.interagir(c)
		elif ginasios_ui.eh(String(mapa.extras[c])):
			ginasios_ui.interagir(String(mapa.extras[c]))
		elif invasao_ui.eh(String(mapa.extras[c])):
			invasao_ui.interagir(String(mapa.extras[c]))
		elif cerco_ui.eh(String(mapa.extras[c])):
			cerco_ui.interagir(String(mapa.extras[c]))
		elif baus_ui.eh(String(mapa.extras[c])):
			baus_ui.interagir(String(mapa.extras[c]))
		elif rua_ui.eh(String(mapa.extras[c])):
			rua_ui.interagir(String(mapa.extras[c]))
		elif semana_ui.eh(String(mapa.extras[c])):
			semana_ui.interagir(c)
		else:
			festa_ui.interagir(c)
		return
	var t := mapa.tile(c)
	if not mapa.exterior:
		var ac: Dictionary = AcoesInterior.acao_em(mapa, c)
		if not ac.is_empty():
			_acoes.executar(ac, c)
			return
		if t == "N":
			_falar_npc(c)
			return
		if mapa.escuro and PEDRA_LETRA.has(t) and pedras.has(_k(c)):  # mina profunda
			var pm: PedraMineracao = pedras[_k(c)]
			if pm.esgotada():
				_toast("Esta pedra está esgotada. Renasce em %d s." % int(pm.recarga_restante), Tema.TEXTO_SUAVE)
			else:
				_minerar_em(c)
			return
		var peca := Curiosidades.em(mapa, c)
		if peca != "":
			_dialogo(Curiosidades.examinar(jogador, peca))
			return
		match t:
			"L":
				jogador.curar_time()
				salvar()
				_dialogo(["Você dorme profundamente. Seus Místicos recuperaram toda a energia.", "(Jogo salvo.)"])
			"A":
				abrir_estabulo()
			"t":
				abrir_diario()
			"k":
				_dialogo(["Um caldeirão borbulha com uma poção verde que nunca esfria.", "(As ervas dos arbustos viram receitas nos Ofícios da casa, no laboratório das escolas e no Alquimista.)"])
			"B":
				_dialogo(["Livros sobre os sete reinos. Um deles tem uma página arrancada… justamente a que falava de quem criou os Místicos."])
			"c":
				_dialogo(["Os cristais zumbem baixinho quando você se aproxima. Parecem reagir à sua Percepção."])
		return
	if ermo_ui.eh(t):
		ermo_ui.interagir(t)
		return
	match t:
		"w", "v", "8", "9", "0":
			var p: PedraMineracao = pedras[_k(c)]
			if p.esgotada():
				_toast("Esta pedra está esgotada. Renasce em %d s." % int(p.recarga_restante), Tema.TEXTO_SUAVE)
			else:
				_minerar_em(c)
		"b":
			if Campanha.eh_arbusto_secreto(mapa.id, c) and _arbusto_secreto_acorda():
				return
			_coletar(c)
		"@":
			girar_totem(c)
		"O":
			_falar_ozne()
		"N":
			_falar_npc(c)
		"s":
			_dialogo([String(mapa.placas.get(_k(c), "A placa está apagada pelo tempo."))])
		"X":
			abrir_viagem()
		"K":
			abrir_loja()
		"V", "a":  # parede ou porta: o caminho da cidade termina na porta
			_desafio_arena()
		"m":
			_porta_torre()
		"F":
			# a fonte encantada da praça também cura (a Lia conta que foi o Ozne quem a encantou)
			jogador.curar_time()
			_atualizar_hud()
			_toast("A água encantada da fonte curou todos os seus Místicos!", Tema.BOM)
		"j":
			jogador.curar_time()
			_dialogo(["Santuário de Cura. Uma luz verde e morna envolve seus Místicos.", "Seus Místicos recuperaram toda a energia!"])
		_:
			if mapa.falas_portas.has(t):
				_dialogo(mapa.falas_portas[t])


func _processar_mineracao(dt: float) -> void:
	if minerando == Vector2i(-1, -1):
		painel_mina.visible = false
		return
	var p: PedraMineracao = pedras[_k(minerando)]
	painel_mina.visible = true
	var dur := _duracao_da_batida()
	_progresso_batida += dt / dur
	var fase := fmod(_progresso_batida * GOLPES_POR_BATIDA, 1.0)
	if _fase_golpe_ant < IMPACTO_GOLPE and fase >= IMPACTO_GOLPE:
		_impacto_mina(minerando, p.tipo)
	_fase_golpe_ant = fase
	barra_mina.value = _progresso_batida
	barra_mina_lbl.text = "Minerando %s%s… %d s   (%d/%d)%s" % [p.dados().nome, " (Febre do Aço ×2)" if Eventos.ativo() == "aco" else "", ceili((1.0 - _progresso_batida) * dur), p.batidas_restantes, int(p.dados().batidas), "" if vigilia else "   ·   ande para parar"]
	_mostrar_golpe_certeiro()
	if _progresso_batida >= 1.0:
		_aplicar_batida(p, minerando)
		_nova_batida(_acertou_golpe)

## Começa a bater numa pedra; na pedra em que já está batendo, é a tentativa do golpe certeiro.
func _minerar_em(c: Vector2i) -> void:
	if minerando == c:
		golpe_certeiro()
		return
	minerando = c
	_nova_batida(false)


func _nova_batida(rapida: bool) -> void:
	_progresso_batida = 0.0
	_batida_rapida = rapida
	_tentou_golpe = false
	_acertou_golpe = false
	var g: Dictionary = Vigilia.cfg().golpe_certeiro
	_zona_golpe.y = clampf(maxf(float(g.largura), float(g.janela_min_s) / _duracao_da_batida()), 0.1, 0.3)
	_zona_golpe.x = rng_visual.randf_range(0.42, 0.92 - _zona_golpe.y)


func _duracao_da_batida() -> float:
	return Oficina.duracao_batida(jogador) * (float(Vigilia.cfg().golpe_certeiro.proxima) if _batida_rapida else 1.0)


## Golpe certeiro: apertar com a barra no dourado deixa a próxima batida mais rápida. Uma tentativa por batida;
## errar não tira nada. Na Vigília não vale: ela é o automático.
func golpe_certeiro() -> bool:
	if minerando == Vector2i(-1, -1) or vigilia or _tentou_golpe:
		return false
	_tentou_golpe = true
	_acertou_golpe = _progresso_batida >= _zona_golpe.x and _progresso_batida <= _zona_golpe.x + _zona_golpe.y
	if _acertou_golpe:
		Som.efeito("bonus")
		_estouro_mina(Vector2(minerando) * T + Vector2(T, T) / 2, Tema.OURO, 18, "brilho")
		_textos_mina.append({"p": Vector2(minerando) * T + Vector2(T / 2.0, -T * 0.4), "txt": "Golpe certeiro!", "cor": Tema.OURO, "vida": 1.1, "grande": true})
	return _acertou_golpe


func _mostrar_golpe_certeiro() -> void:
	marca_golpe.visible = vigilia == null
	barra_mina_dica.visible = vigilia == null
	if vigilia:
		return
	marca_golpe.queue_redraw()
	var resta := HoraAtiva.resta(jogador)
	var ativa := "   ·   Hora Ativa: Aço +50%% (%d min)" % ceili(resta / 60.0) if resta > 0.0 else ""
	var txt := "Aperte E no dourado: a próxima batida vem mais rápida"
	if _acertou_golpe:
		txt = "Certeiro! A próxima batida vem mais rápida"
	elif _tentou_golpe:
		txt = "Fora do dourado. Tente na próxima batida"
	elif ControleToque.ativo:
		txt = txt.replace("Aperte E", "Toque no botão")
	barra_mina_dica.text = txt + ativa
	barra_mina_dica.add_theme_color_override("font_color", Tema.OURO if _acertou_golpe else Tema.TEXTO_SUAVE)


func _desenhar_marca_golpe() -> void:
	var w := barra_mina.size.x
	var h := barra_mina.size.y
	var r := Rect2(_zona_golpe.x * w, -2, _zona_golpe.y * w, h + 4)
	marca_golpe.draw_rect(r, Color(Tema.OURO, 0.35 if _tentou_golpe and not _acertou_golpe else 0.95))
	marca_golpe.draw_rect(Rect2(clampf(_progresso_batida, 0.0, 1.0) * w - 2, -4, 4, h + 8), Color.WHITE)


## Uma batida na pedra `cel`: Aço, Golpe Lendário, Veio Duplo, espíritos, relíquias e itens.
## O reino da mina: "int_mina_pedra_1" → "pedra"; as de Ozne servem a qualquer reino.
func _elemento_da_mina() -> String:
	return Campanha.elemento_do_mapa("reino_" + mapa.id.get_slice("_", 2)) if mapa.id.begins_with("int_mina_") else Campanha.elemento_do_mapa(mapa.id)


## `visual` = false na Vigília alcançando o atraso: soma tudo sem efeitos nem avisos.
func _aplicar_batida(p: PedraMineracao, cel: Vector2i, visual := true) -> bool:
	var r := p.bater(rng, int(jogador.atributos.fortuna), Oficina.valor(jogador, "itens_pedra"))
	if r.is_empty():
		minerando = Vector2i(-1, -1)
		return false
	r.aco = roundi(int(r.aco) * Eventos.mult_aco(Espiritos.mult(jogador, "aco") + Armadura.bonus(jogador, "aco") + Oficina.bonus_aco(jogador) + Cozinha.bonus(jogador, "aco")))
	var gl := Oficina.golpe_lendario(jogador)
	if gl > 0 and (int(jogador.diario.batidas_mineracao) + 1) % gl == 0:
		r.aco = int(r.aco) * 5
		if visual:
			_toast("Golpe Lendário! Esta batida vale ×5.", Tema.OURO)
		if visual:
			_estouro_mina(Vector2(cel) * T + Vector2(T, T) / 2, Tema.OURO, 40, "brilho")
	if rng.randf() < Talentos.bonus(jogador, "veio_duplo"):
		r.aco = int(r.aco) * 2
		if visual:
			_toast("Veio Duplo! Aço em dobro.", Tema.OURO)
	if (r.itens as Dictionary).is_empty() and Missoes.ultima_batida(jogador):
		r.itens[p.achado_comum()] = 1
	r.aco = roundi(int(r.aco) * Lar.mult(jogador, "aco"))  # pet de fogo/pedra/metal em casa
	if vigilia:  # depois de 4 horas a Vigília rende menos; quem minera com a mão tem a Hora Ativa
		r.aco = roundi(int(r.aco) * Vigilia.rende(_vig_instante if _vig_instante >= 0.0 else vigilia.duracao()))
	else:
		r.aco = roundi(int(r.aco) * HoraAtiva.usar(jogador, _duracao_da_batida()))
	jogador.inventario.aco_negro += int(r.aco)
	jogador.diario.aco_total += int(r.aco)
	jogador.diario.batidas_mineracao += 1
	if String(p.tipo) == "amarela":
		jogador.diario["batidas_amarelas"] = int(jogador.diario.get("batidas_amarelas", 0)) + 1
	if vigilia:
		vigilia.somar_batida(r)
	if String(p.tipo) in ["azul", "vermelha", "amarela"]:
		var t_esp := Espiritos.achados(jogador, "mina", rng, float(Espiritos.cfg().chances.vigilia) if vigilia else 1.0, "forja")
		if t_esp != "":
			_aviso_mina(visual, t_esp, Tema.OURO)
		var t_arm := Armadura.achar(jogador, "mina", _elemento_da_mina(), rng, 0, float(Armadura.cfg().achar.mina.vigilia) if vigilia else 1.0)
		if t_arm != "":
			_aviso_mina(visual, t_arm, Tema.OURO)
	var topo := Vector2(cel) * T + Vector2(T / 2.0, -T * 0.4)
	if visual:
		_textos_mina.append({"p": topo, "txt": "+%d Aço Negro" % int(r.aco), "cor": Color("#9fe3ff"), "vida": 1.4, "grande": false})
		Som.efeito("aco")
	var k := 0
	for it in r.itens:
		var nome := _nome_item(it)
		if it in ["carta_aleatoria", "carta_suprema"]:  # envelope abre na hora: a carta vai para o deck
			nome = "Carta " + String(Dados.cartas[jogador.abrir_envelope(it == "carta_suprema")].nome)
		else:
			jogador.inventario.adicionar(it, int(r.itens[it]))
		k += 1
		# drop raro: texto dourado maior e estouro de brilho
		if visual:
			_textos_mina.append({"p": topo - Vector2(0, 26 * k), "txt": "★ %s" % nome, "cor": Tema.OURO, "vida": 2.2, "grande": true})
			Som.efeito("bonus")
			_estouro_mina(Vector2(cel) * T + Vector2(T, T) / 2, Tema.OURO, 26, "brilho")
		_aviso_mina(visual, "Encontrou: %s" % nome, Tema.OURO)
	for id in Missoes.registrar(jogador, "minerar_batidas"):
		_aviso_mina(visual, "Missão pronta: %s. Fale com %s!" % [Missoes.def(id).titulo, Missoes.nome_giver(id)], Tema.BOM)
	if p.esgotada():
		if visual:
			_toast("A pedra se esgotou.", Tema.TEXTO_SUAVE)
			Som.efeito("veio_quebra")
		minerando = Vector2i(-1, -1)
	if visual:
		_atualizar_hud()
	return true


## Aviso da mineração: na Vigília alcançando o atraso, guarda para o resumo em vez de piscar na tela.
func _aviso_mina(visual: bool, txt: String, cor: Color) -> void:
	if visual:
		_toast(txt, cor)
	elif vigilia and vigilia.fim == "" and _avisos_vigilia.size() < 40:
		_avisos_vigilia.append(txt)

## Momento em que a picareta acerta a pedra (fração do golpe).
const IMPACTO_GOLPE := 0.78


func _impacto_mina(cel: Vector2i, tipo: String) -> void:
	Som.efeito("batida_mina", 0.0, 1.0, 0.12)
	var cor: Color = COR_PEDRA.get(tipo, Color.WHITE)
	var ponto := Vector2(cel) * T + Vector2(T / 2.0, T * 0.55) - Vector2(cel - pos) * T * 0.3
	_estouro_mina(ponto, Color("#fff6c8"), 9, "faisca")
	_estouro_mina(ponto, cor, 7, "lasca")
	_estouro_mina(ponto + Vector2(0, T * 0.35), Color(0.85, 0.8, 0.72, 0.6), 4, "poeira")
	_tremor_pedra = 0.16
	_tique = 0.06


func _estouro_mina(ponto: Vector2, cor: Color, n: int, tipo: String) -> void:
	for i in n:
		var ang := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var vel := rng.randf_range(80, 220)
		var d := {"p": ponto, "v": Vector2(cos(ang), sin(ang)) * vel, "vida": 0.0, "cor": cor, "tipo": tipo,
			"max": rng.randf_range(0.3, 0.55), "tam": rng.randf_range(3, 6)}
		match tipo:
			"lasca":
				d.max = rng.randf_range(0.5, 0.8)
				d.tam = rng.randf_range(4, 8)
			"poeira":
				d.v = Vector2(rng.randf_range(-60, 60), rng.randf_range(-30, -10))
				d.max = rng.randf_range(0.5, 0.8)
				d.tam = rng.randf_range(8, 14)
			"brilho":
				d.v *= 1.4
				d.max = rng.randf_range(0.7, 1.1)
		_fx_mina.append(d)


func _avancar_fx_mina(dt: float) -> void:
	for i in range(_fx_mina.size() - 1, -1, -1):
		var f: Dictionary = _fx_mina[i]
		f.vida += dt
		if f.vida >= f.max:
			_fx_mina.remove_at(i)
			continue
		if f.tipo != "poeira":
			f.v.y += 700.0 * dt if f.tipo == "lasca" else 300.0 * dt
		f.p += f.v * dt
	for i in range(_textos_mina.size() - 1, -1, -1):
		var t: Dictionary = _textos_mina[i]
		t.vida -= dt
		t.p.y -= 34.0 * dt
		if t.vida <= 0.0:
			_textos_mina.remove_at(i)


func _desenhar_fx_mina(c: Control) -> void:
	for f in _fx_mina:
		var u: float = f.vida / f.max
		var p: Vector2 = (f.p - camera).round()
		var col: Color = f.cor
		match f.tipo:
			"faisca":
				col.a = 1.0 - u
				c.draw_rect(Rect2(p - Vector2(f.tam, 1.5), Vector2(f.tam * 2, 3)), col)
				c.draw_rect(Rect2(p - Vector2(1.5, f.tam), Vector2(3, f.tam * 2)), col)
			"lasca":
				col.a = 1.0 - u * u
				c.draw_rect(Rect2(p - Vector2(f.tam, f.tam) / 2, Vector2(f.tam, f.tam)), col.darkened(0.35))
				c.draw_rect(Rect2(p - Vector2(f.tam, f.tam) / 2, Vector2(f.tam - 2, f.tam - 2)), col)
			"poeira":
				col.a = 0.5 * (1.0 - u)
				c.draw_circle(p, f.tam * (0.6 + u), col)
			"brilho":
				col.a = 1.0 - u
				c.draw_circle(p, f.tam * 1.6, Color(col, col.a * 0.3))
				c.draw_rect(Rect2(p - Vector2(f.tam, 1.5), Vector2(f.tam * 2, 3)), col)
				c.draw_rect(Rect2(p - Vector2(1.5, f.tam), Vector2(3, f.tam * 2)), col)
	var fonte := ThemeDB.fallback_font
	for t in _textos_mina:
		var a := clampf(t.vida / 0.5, 0.0, 1.0)
		var tam := 24 if t.grande else 19
		var largura := fonte.get_string_size(t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p: Vector2 = (t.p - camera - Vector2(largura / 2, 0)).round()
		c.draw_string_outline(fonte, p, t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.1, 0.05, 0.15, a))
		c.draw_string(fonte, p, t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(t.cor, a))


func _coletar(c: Vector2i) -> void:
	var agora := Time.get_unix_time_from_system()
	if float(jogador.mundo.arbustos.get(_ks(c), 0)) > agora:
		_toast("O arbusto ainda está se recuperando.", Tema.TEXTO_SUAVE)
		return
	Missoes.garantir()
	var cfg: Dictionary = Missoes.dados.coleta
	jogador.mundo.arbustos[_ks(c)] = agora + float(cfg.recarga)
	var ganhos: Array = []
	for it in cfg.drops:
		var q := rng.randi_range(int(cfg.drops[it][0]), int(cfg.drops[it][1]))
		jogador.inventario.adicionar(it, q)
		ganhos.append("%d× %s" % [q, _nome_item(it)])
	var mult := 1.0 + int(jogador.atributos.fortuna) * 0.02
	for it in cfg.raros:
		if rng.randf() < float(cfg.raros[it]) * mult:
			jogador.inventario.adicionar(it)
			ganhos.append("[raro] %s" % _nome_item(it))
	_toast("Coletou: " + ", ".join(ganhos), Tema.BOM)
	for id in Missoes.registrar(jogador, "coletar"):
		_toast("Missão pronta: %s. Fale com %s!" % [Missoes.def(id).titulo, Missoes.nome_giver(id)], Tema.BOM)
	_atualizar_hud()


func _nome_item(id: String) -> String:
	if Dados.itens.has(id):
		return Dados.itens[id].nome
	if id.begins_with("frag_"):
		return "Fragmento de " + Dados.especies[id.substr(5)].nome
	return Oficios.nome(id)


# ================================================================ Ozne e diálogos

## Abertura curta: quem é ele, o vínculo, como andar e aonde ir. Pedreira, mercado e cura Ozne conta
## na entrega da primeira missão (_falar_ozne); as cartas, a primeira batalha explica.
func _dialogo_ozne_intro() -> void:
	var ini := jogador.estabulo[0]
	if not COMECO_SIMPLES:
		await _dialogo([
			"{sombrio}???: \"Ah… então você finalmente chegou.\"",
			"{surpreso}%s: \"Quem… quem é você? Como sabe que eu vinha?\"" % jogador.nome,
			"Ozne: \"Sou Ozne. Observo os sete reinos há mais tempo do que você imagina.\"",
			"Ozne: \"%s escolheu você. Os Místicos vivem em outro plano: só um mago sente a presença deles.\"" % ini.nome,
			"Ozne: \"Ande pela grama alta e eles virão. Vença, enfraqueça… e use um selo para criar um vínculo.\"",
			"Ozne: \"Nas batalhas, seu deck de cartas sorteia uma carta por turno. A mana enche a cada turno. Use com sabedoria.\"",
			"Ozne: \"A Pedreira do Aço Negro fica a leste. No Mercado da praça, o Aço compra selos e poções.\"",
			"Ozne: \"O Santuário de Cura e a cama da sua casa restauram seus Místicos.\"",
			"Ozne: \"Mova-se com WASD ou clicando. [E] interage. Venha falar comigo quando cumprir minhas tarefas.\"",
			"{serio}Ozne: \"…Os magos renegados da Ordem do Eclipse estão inquietos. Fique forte. Eu estarei por perto.\"",
			"{determinado}%s: \"Pode deixar. Eu vou me formar na Academia e ficar mais forte que todo mundo!\"" % jogador.nome,
			"{feliz}%s: \"Vamos, %s!\"" % [jogador.nome, ini.nome],
		])
		_atualizar_hud()
		return
	await _dialogo([
		"{sombrio}???: \"Ah… então você finalmente chegou.\"",
		"{surpreso}%s: \"Quem… quem é você? Como sabe que eu vinha?\"" % jogador.nome,
		"Ozne: \"Sou Ozne. Observo os sete reinos há mais tempo do que você imagina.\"",
		"Ozne: \"%s escolheu você. Os Místicos vivem em outro plano: só um mago sente a presença deles.\"" % ini.nome,
		"{explicando}Ozne: \"Vá até a grama alta e eles virão. Vença um deles e use um selo para criar um vínculo.\"",
		("Ozne: \"Use o direcional para andar, ou toque no lugar aonde quer ir. O pergaminho lá em cima mostra o caminho.\"" if ControleToque.ativo
			else "Ozne: \"Ande com WASD, ou clique no lugar aonde quer ir. O pergaminho lá em cima mostra o caminho.\""),
		"{serio}Ozne: \"…E fique forte. A Ordem do Eclipse está inquieta. Eu estarei por perto.\"",
		"{determinado}%s: \"Pode deixar. Vou me formar na Academia e ficar mais forte que todo mundo! Vamos, %s!\"" % [jogador.nome, ini.nome],
	])
	_atualizar_hud()


func _falar_ozne() -> void:
	if await cronica_ui.falar_com("Ozne"):
		return
	for id in jogador.missoes.keys():
		if jogador.missoes[id].estado == "pronta" and Missoes.giver(id) == "ozne":
			var d := Missoes.def(id)
			var rec := Missoes.entregar(jogador, id)
			Som.jingle("conquista_jingle")
			var linhas := [Falas.montar("Ozne", String(d.get("agradece", d.titulo + "… muito bem. Você aprende rápido."))), "Recompensa: " + rec]
			if COMECO_SIMPLES and id == "m01_primeira_captura":  # agora sim estas dicas servem para alguma coisa
				linhas.append("{explicando}Ozne: \"Seus Místicos se curam no Santuário de Cura ou na cama da sua casa. E o Aço Negro que você juntar compra selos e poções no Mercado da praça.\"")
			var nova := String(d.get("proxima", ""))
			if nova != "" and jogador.missoes.has(nova):
				linhas.append(Falas.montar("Ozne", String(Missoes.def(nova).get("fala", Missoes.def(nova).texto))))
				linhas.append("Nova missão: %s. %s" % [Missoes.def(nova).titulo, Missoes.def(nova).texto])
			if id == "m03_time_completo" or Missoes.ativas(jogador).is_empty():
				linhas.append("{sombrio}Ozne: \"Às vezes me pergunto se você entende o que está despertando…\" (ele sorri de um jeito estranho)")
			await _dialogo(linhas)
			_atualizar_hud()
			return
	var ativas: Array = Missoes.ativas(jogador).filter(func(m): return Missoes.giver(m) == "ozne")
	if ativas.is_empty():
		if Final.vencida(jogador):
			_dialogo(["{serio}Ozne: \"Ainda por aqui? Os sete reinos são seus agora. A torre está aberta, se quiser medir forças de novo.\""])
		elif Final.liberada(jogador):
			_dialogo(["{sombrio}Ozne: \"Arquimago… Venha à minha torre. Há uma última lição que só eu posso dar.\""])
		else:
			_dialogo(["{serio}Ozne: \"O portão a leste ainda não reconhece sua força. Continue treinando, jovem mago.\""] + _algo_mais_de_ozne())
	else:
		var d := Missoes.def(ativas[0])
		_dialogo([Falas.montar("Ozne", String(d.get("fala", d.texto))), "%s: %s (%d de %d)" % [d.titulo, d.texto, int(jogador.missoes[ativas[0]].progresso), int(d.objetivo.quantidade)]] + _algo_mais_de_ozne())


func _algo_mais_de_ozne() -> Array:
	var t := Falas.de_ozne(jogador, rng)
	return [t] if t != "" else []


func _missao_pronta(giver := "ozne") -> bool:
	for id in jogador.missoes:
		if jogador.missoes[id].estado == "pronta" and Missoes.giver(id) == giver:
			return true
	return false


## Mostra falas uma a uma. Formato de cada linha: "Nome: texto" (ou só narração).
## Um prefixo "{expressão}" escolhe o retrato: "{feliz}Ana: \"Oi!\"".
func _dialogo(linhas: Array) -> void:
	while _viajando:  # fala aberta no meio da viagem ficava presa: o fim da viagem solta o jogo
		await get_tree().process_frame
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.position = Vector2(24, 480)  # acima da barra de botões, sem encostar nela
	p.size = Vector2(1010, 150)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 16, Tema.OURO, 2, 16))
	p.set_meta("dialogo", true)
	camada_modal.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	var retrato := TextureRect.new()
	retrato.custom_minimum_size = Vector2(118, 118)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(retrato)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var s := Config.escala_ui() / 100.0
	var quem := Tema.label("", int(17 * s), Tema.OURO, true)
	v.add_child(quem)
	var l := Tema.label("", int(19 * s))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(820, 64 * s)
	v.add_child(l)
	if s > 1.0:  # fala grande: a caixa sobe e ocupa a largura toda
		p.position.y = 650.0 - 150.0 * s
		p.size = Vector2(1232, 150 * s)
	var seg := Tema.label("toque para continuar" if ControleToque.ativo else "[clique ou E para continuar]", int(13 * s), Tema.TEXTO_SUAVE)
	seg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(seg)
	for linha in linhas:
		var fala := _partes_fala(String(linha))
		quem.text = fala.nome
		quem.visible = fala.nome != ""
		var pixel := false
		retrato.texture = _retrato_de(fala.nome, fala.expressao)
		if retrato.texture == null:  # sem ilustração: o próprio boneco do mapa, ampliado
			var rosto := Retratos.para_fala(mapa, fala.nome, fala.expressao)
			retrato.texture = rosto.tex
			pixel = rosto.pixel
		retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		retrato.visible = retrato.texture != null
		l.custom_minimum_size.x = 820.0 if retrato.visible else 960.0
		l.text = fala.texto
		l.visible_ratio = 0.0
		var tw := create_tween()
		tw.tween_property(l, "visible_ratio", 1.0, minf(1.2, fala.texto.length() * 0.012))
		await _esperar_avanco()
		if tw.is_running():
			tw.kill()
			l.visible_ratio = 1.0
			await _esperar_avanco()
	p.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false


static func _partes_fala(linha: String) -> Dictionary:
	var exp := ""
	if linha.begins_with("{") and linha.find("}") > 0:
		exp = linha.substr(1, linha.find("}") - 1)
		linha = linha.substr(linha.find("}") + 1)
	if exp == "narra":  # narração da Crônica: "Primeira garrafa: …" não é o nome de ninguém
		return {"nome": "", "texto": linha, "expressao": ""}
	var dois := linha.find(": ")
	if dois > 0 and dois <= 24 and not linha.substr(0, dois).contains("\""):
		return {"nome": linha.substr(0, dois), "texto": linha.substr(dois + 2), "expressao": exp}
	return {"nome": "", "texto": linha, "expressao": exp}


## Retrato de quem fala: o protagonista (com o tom de pele escolhido) ou um personagem
## com arte em res://arte/personagens/<id>_<expressão>.png. Sem arte, sem retrato.
func _retrato_de(nome: String, exp: String) -> Texture2D:
	if nome == "":
		return null
	var e := exp if exp != "" else "neutro"
	if nome == jogador.nome:
		# se faltar a expressão pedida, usa outra que exista
		for tentativa in [e, "neutro", "feliz", "determinado", "surpreso"]:
			var t := Pele.textura(jogador.caminho_retrato(tentativa), jogador.tom_pele)
			if t:
				return t
		return null
	return Retratos.rosto(Retratos.id_de(nome), e)


signal _avancou


func _esperar_avanco() -> void:
	await _avancou


func _input(ev: InputEvent) -> void:
	if not bloqueado or camada_modal.get_child_count() == 0:
		return
	_toque_em_moeda(ev)
	if not entrada_real:
		return
	var avancar := false
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		avancar = true
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		avancar = true
	if avancar and _modal_e_dialogo():
		get_viewport().set_input_as_handled()
		_avancou.emit()


var _toque_ini := Vector2(-999, -999)


## Tocar num preço ou no desenho de um item, em qualquer tela, abre a ficha dele por cima (FichaItem).
func _toque_em_moeda(ev: InputEvent) -> void:
	if not ev is InputEventMouseButton or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if ev.pressed:
		_toque_ini = ev.position
		return
	if ev.position.distance_to(_toque_ini) > 10.0 or _modal_e_dialogo():
		return  # arrastou a lista, ou é uma conversa
	var tela: Node = camada_modal.get_child(camada_modal.get_child_count() - 1)
	if not tela is Control or tela.is_queued_for_deletion():
		return
	var qual := String(tela.get_script().resource_path) if tela.get_script() else ""
	if qual.contains("batalha") or qual.contains("estrategica") or qual.contains("captura"):
		return  # em luta e na captura o toque é do jogo
	var id := FichaItem.procurar(tela, ev.position)
	if id != "":
		get_viewport().set_input_as_handled()
		Som.efeito("ui_clique")
		FichaItem.abrir(tela, jogador, id, self)


func _modal_e_dialogo() -> bool:
	for c in camada_modal.get_children():
		if c.has_meta("dialogo"):
			return true
	return false


# ================================================================ batalha

## Arbusto secreto: se estiver pronto, solta um Épico ou Lendário. Retorna true se houve encontro.
func _arbusto_secreto_acorda() -> bool:
	var agora := Time.get_unix_time_from_system()
	if Campanha.arbusto_secreto_espera(jogador, agora) > 0:
		return false
	if not jogador.mundo.get("batalha_guiada_feita", false) and int(jogador.diario.get("batalhas", 0)) == 0:
		return false  # a primeira batalha do jogo é sempre a guiada
	jogador.mundo["arbusto_secreto_t"] = agora
	_toast("O arbusto treme… algo poderoso salta de dentro dele!", Tema.OURO)
	_encontro(Campanha.especie_arbusto_secreto(rng, jogador.nivel))
	return true


## Fim de luta (Jogador.depois_da_luta): quem caiu na grama, no ginásio, na raid ou num chefe fica caído até uma
## poção; em duelo contra mago (`treino`) todos voltam inteiros.
func _curar_quem_lutou(time_lutou: Array, treino := false) -> void:
	var caidas := Jogador.depois_da_luta(time_lutou, treino)
	if not caidas.is_empty():
		_toast("%s: use uma Poção para levantar." % (caidas[0].nome_exibido() + " caiu" if caidas.size() == 1 else "%d criaturas caíram" % caidas.size()), Tema.RUIM)


## Pergunta se quer levantar as caídas da lista agora, com o que tem na mochila. Sem item não pergunta.
func oferecer_reanimar(lista: Array, depois := Callable(), recusou := Callable()) -> JanelaSim:
	var w := JanelaReanimar.pedir(camada_modal, jogador, lista, func():
		bloqueado = false
		_atualizar_hud()
		_autosalvar()
		if depois.is_valid():
			depois.call(), func():
		bloqueado = false
		if recusou.is_valid():
			recusou.call())
	if w:
		bloqueado = true
		minerando = Vector2i(-1, -1)
		caminho.clear()
	return w


## `procurado`: o contrato da Guilda, quando quem saiu da moita é o Procurado (core/guilda.gd).
## `fundo`: cenário da luta (arte/batalha/<fundo>.png); vazio usa o do elemento do inimigo.
var _alfa_chamado := false  # o próximo Alfa veio do chamado do Bestiário: cobra quando a luta é aceita


## F19: gasta Pó para enfrentar um Alfa da espécie escolhida. A luta é na arena do elemento dela, de qualquer lugar.
func chamar_alfa(id: String) -> void:
	if bloqueado or Alfa.barra_chamado(jogador, id, Rotina.agora()) != "":
		return
	_alfa_chamado = true
	await _encontro(Progressao.especie_base(id), {}, String(Dados.especies[id].elementos[0]), true)
	_alfa_chamado = false


func _encontro(forcar_especie := "", procurado := {}, fundo := "", forcar_alfa := false) -> void:
	var time_vivo: Array[Mistico] = []
	for m in jogador.time():
		if not m.caido():
			time_vivo.append(m)
	if time_vivo.is_empty():
		_toast("Seu time está caído. Use uma Poção (Mochila) ou vá ao Santuário de Cura!", Tema.RUIM)
		return
	var area_lut := Campanha.area_de_lutadores(mapa.id, String(mapa.zona_em(pos).get("nome", "")))
	var area := Rastreio.com_isca(jogador, mapa.id, String(mapa.zona_em(pos).get("nome", "")), mapa.especies_em(pos))
	var iscado := area != mapa.especies_em(pos)
	if not iscado and Colecao.efeito_ativo(jogador, "isca_aromatica"):
		area = Colecao.area_da_isca(jogador, area, Campanha.elemento_do_mapa(mapa.id))
		iscado = true  # sem visitantes de fora enquanto a isca queima
	var id := forcar_especie
	var alfa := forcar_alfa
	if id == "":
		id = Ermo.sortear(jogador, area, rng, Rotina.agora()) if ermo_ui.aqui() \
			else Eventos.sortear_encontro(area, jogador.nivel, Armadura.percepcao(jogador), rng, area_lut, Campanha.elemento_do_mapa(mapa.id), iscado)
	if forcar_especie == "" and int(jogador.diario.get("batalhas", 0)) > 0:
		var da_festa := Festas.encontro(rng)  # na festa, às vezes é uma criatura da época que sai da grama
		if da_festa != "":
			id = da_festa
		var lend := Campanha.sortear_lendaria(jogador.nivel, rng) if not ermo_ui.aqui() else ""
		if lend != "":
			id = lend
		elif not String(Dados.especies[id].raridade) in Dados.LENDARIAS:
			alfa = Alfa.sortear(jogador, rng)
	var nivel := Campanha.nivel_selvagem(id, maxi(3, _nivel_medio_time()), int(jogador.atributos.percepcao), rng, Ermo.PISO_NIVEL if ermo_ui.aqui() else 1)
	var ini := Campanha.criar_selvagem(id, nivel, time_vivo.size(), rng)
	# a primeira batalha do jogo é guiada: selvagem de nível baixo, sem o bônus "3 contra 1"
	var guiada: bool = forcar_especie == "" and not jogador.mundo.get("batalha_guiada_feita", false) and int(jogador.diario.get("batalhas", 0)) == 0
	if guiada:
		ini = Campanha.primeiro_selvagem(area, time_vivo[0], rng)
	if guiada:
		ini.sortear_sexo(rng)  # sem sortear o IV de novo: o PM já foi conferido
	elif procurado.is_empty():
		ini.sortear_individuo(rng, int(jogador.atributos.percepcao), true, Campanha.eh_filhote(nivel, maxi(3, _nivel_medio_time())))
	else:
		ini = Guilda.criar_procurado(procurado, maxi(3, _nivel_medio_time()), time_vivo.size(), rng)
	if alfa:
		ini = Alfa.criar(id, maxi(3, _nivel_medio_time()), time_vivo.size(), rng, false)
		ini.sortear_individuo(rng, int(jogador.atributos.percepcao))
		Alfa.engrossar(ini)
		bloqueado = true
		var aceitou := await JanelaAlfa.perguntar(camada_modal, ini, time_vivo, invasao_ui.lutando >= 0)
		bloqueado = false
		if aceitou and _alfa_chamado:
			Alfa.cobrar_chamado(jogador, Rotina.agora())
			_autosalvar()  # sair no meio não devolve o chamado
		if not aceitou:
			jogador.diario.especies_vistas[Progressao.especie_base(ini.especie_id)] = int(jogador.diario.especies_vistas.get(Progressao.especie_base(ini.especie_id), 0)) + 1
			return
	# K4: com a Vela do Laço acesa, comuns vão direto para o arremesso (sem batalha)
	if not guiada and not alfa and procurado.is_empty() and Colecao.captura_direta(jogador, ini):
		if Captura.total_de_selos(jogador) > 0:
			await captura_rapida(ini)
			return
		_toast("Sem selos: a Vela do Laço não prende ninguém. Batalha!", Tema.RUIM)
	bloqueado = true
	minerando = Vector2i(-1, -1)
	Som.efeito("encontro")
	# transição: piscadas e fechamento em faixas
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0) if not Captura.lendaria(ini) else Color(1.0, 0.78, 0.2, 0.0)  # lendária: clarão dourado
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_modal.add_child(flash)
	var tw := create_tween()
	for i in (2 if not Captura.lendaria(ini) else 4):
		tw.tween_property(flash, "color:a", 0.9, 0.08)
		tw.tween_property(flash, "color:a", 0.0, 0.08)
	tw.tween_property(flash, "color", Color(0, 0, 0, 1), 0.25)
	await tw.finished
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	cena.jogador = jogador
	cena.time_inicial = time_vivo
	cena.inimigo_inicial = ini
	cena.local = _zona_atual
	cena.fundo = fundo if fundo != "" else ("ermo" if ermo_ui.aqui() else "")
	cena.guiada = guiada
	cena.amigavel = true
	cena.alfa = alfa
	cena.dourado = invasao_ui.lutando >= 0
	cena.facil = not guiada and procurado.is_empty() and Alfa.fraco(ini, _nivel_medio_time())
	var res := {}
	cena.premiar = func(b2: Batalha): return _premiar_selvagem(b2, cena, res)
	camada_modal.add_child(cena)
	flash.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: Batalha = await cena.terminou
	if res.is_empty():
		_premiar_selvagem(b, cena, res)
	cena.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if guiada:
		jogador.mundo["batalha_guiada_feita"] = true
	_curar_quem_lutou(b.time)
	# na grama a vitória é capturar ou deixar a criatura ir embora (o estado VITORIA é só dos duelos)
	var capturou := b.estado == Batalha.Estado.CAPTURADO
	var ganhou: bool = capturou or (b.estado == Batalha.Estado.FUGIU and not b.jogador_fugiu)
	ermo_ui.depois_da_batalha(ganhou, forcar_especie == "")
	ultimo_fim = b.estado
	if b.estado == Batalha.Estado.DERROTA:
		if novato():
			jogador.curar_time()
		var casa: Array[Vector2i] = mapa.encontrar("u" if ermo_ui.aqui() else "D")
		if not casa.is_empty():
			pos = casa[0] + Vector2i.DOWN
			pos_vis = Vector2(pos)
		if ermo_ui.aqui():
			_toast("O Vigia trouxe você para a porta do Abrigo. Entre: descansar aqui é de graça.", Tema.TEXTO_SUAVE)
		else:
			_toast("Você acordou em casa. Seus Místicos foram curados." if jogador.time().all(func(x): return not x.caido()) \
				else "Você acordou em casa. A cama e o Santuário levantam o time de graça; uma Poção levanta na hora.", Tema.TEXTO_SUAVE)
		oferecer_reanimar.call_deferred(jogador.time().filter(func(x): return x.caido()))  # depois de soltar o mapa
	for m in b.time:
		m.buffs.clear()
	if not procurado.is_empty():
		guilda_ui.fim_da_caca(procurado, ganhou, capturou)
	bloqueado = false
	_atualizar_hud()
	_autosalvar()


## Aplica o resultado da luta na grama e devolve o que o painel do fim mostra: {ganhos: [[id, quantidade]], linhas}.
## Guarda o resumo da campanha em `res`.
func _premiar_selvagem(b: Batalha, cena: Control, res: Dictionary) -> Dictionary:
	var antes: Dictionary = PremioRaid.retrato(jogador) if cena.antes_premio.is_empty() else cena.antes_premio
	var n_avisos := jogador.avisos.size()
	res.merge(Campanha.aplicar_resultado(jogador, b, _zona_atual))
	var linhas: Array = res.texto + cena.captura_extras
	var capturou := b.estado == Batalha.Estado.CAPTURADO
	var ganhou: bool = capturou or (b.estado == Batalha.Estado.FUGIU and not b.jogador_fugiu)
	var t_comp := Companheiro.ao_batalhar(jogador, b.time, ganhou, capturou)
	if t_comp != "":
		linhas.append(t_comp)
	Festas.fichas_da_batalha(jogador, b.inimigo.especie_id, ganhou, rng)
	if ganhou and invasao_ui.lutando >= 0:
		Invasao.venceu(jogador, invasao_ui.lutando)
	if ganhou and baus_ui.lutando >= 0:
		BausMundo.do_mapa(jogador, mapa.id)[baus_ui.lutando].caiu = true
	if ganhou:
		for id in Oficios.drop_batalha(jogador, b.inimigo.elementos, rng):
			linhas.append("+1 %s (despensa de casa)" % Oficios.nome(String(id)))
	return _fechar_premio(antes, n_avisos, linhas, res)


## Junta ícones e linhas de um fim de luta. Os letreiros de sequência e da primeira vitória viram linha do painel.
func _fechar_premio(antes: Dictionary, n_avisos: int, linhas: Array, res: Dictionary) -> Dictionary:
	var ficam: Array = jogador.avisos.slice(0, n_avisos)
	for av in jogador.avisos.slice(n_avisos):
		if not (av is Dictionary and av.has("recompensa") and String(av.recompensa[0]) in ["vitoria_dia", "chama_sequencia"]):
			ficam.append(av)
	jogador.avisos.assign(ficam)
	var prontas: Array = res.get("missoes_prontas", []).map(func(idm): return "Missão pronta: %s. Fale com %s!" % [Missoes.def(idm).titulo, Missoes.nome_giver(idm)])
	_autosalvar()  # o prêmio já é do jogador, mesmo se ele fechar o jogo no painel
	return {"ganhos": PremioRaid.ganhos(antes, PremioRaid.retrato(jogador)), "linhas": prontas + PremioLuta.resumir(linhas)}


## Arena: duelo de treino 3 contra 3 na batalha estratégica, contra a treinadora da Arena.
func _desafio_arena() -> void:
	if bloqueado:
		return
	var time_vivo: Array[Mistico] = []
	for m in jogador.time():
		if not m.caido():
			time_vivo.append(m)
	if time_vivo.is_empty():
		_dialogo(["{sorrindo}Vela: \"Seus Místicos estão exaustos. Descanse primeiro e volte para um duelo!\""])
		return
	if Circuito.liberado(jogador):
		var qual := await _acoes.menu("Arena", "Vela: \"Treino ou Circuito? No Circuito cada série vale pontos de divisão.\"", [
			{"texto": "Circuito dos Magos", "sub": "5 duelos seguidos, divisões e prêmio por vitórias"}, {"texto": "Duelo de treino com a Vela", "sub": "1 duelo, com aprendiz de reforço se quiser"}], "Vela")
		if qual == 0:
			circuito_ui.abrir()
		if qual != 1:
			return
	await _dialogo(["{sorrindo}Vela: \"Bem-vindo à Arena! Aqui é %d contra %d, cada um na sua casa: frente, meio e trás.\"" % [time_vivo.size(), time_vivo.size()],
		"{sorrindo}Vela: \"Corpo a corpo só alcança quem está na frente. Pense na formação!\""])
	var adv := Modos.adversario("treinadora_vela")
	var runa := await escolher_runa(String(adv.get("nome", "Vela")), time_vivo)
	if runa == "":
		return
	var modo: Dictionary = Modos.modo(String(adv.get("modo", "mago")))
	var nivel := maxi(3, _nivel_medio_time() + int(adv.get("nivel_rel", 0)))
	var especies: Array = adv.get("especies", [])
	if especies.is_empty():
		especies = (mapa.especies_selvagens if not mapa.especies_selvagens.is_empty() else Dados.especies.keys()).duplicate()
		especies.append_array(Campanha.lutadores_arena())  # lutadores treinam nas arenas
	var inimigos: Array[Mistico] = []
	for i in time_vivo.size():
		var ini := Mistico.criar(String(especies[rng.randi_range(0, especies.size() - 1)]), nivel, rng)
		ini.sortear_sexo(rng)
		ini.sortear_golpes(rng)
		inimigos.append(ini)
	var alvo := 0
	if Runas.teto(runa) > 0:  # com limite, os adversários têm PM parecido com o do seu time
		alvo = Runas.pm_alvo(time_vivo, runa, int(adv.get("nivel_rel", 0)))
		inimigos = Runas.montar_time(especies, alvo, time_vivo.size(), rng)
	var aprendiz := await _escolher_reforco()
	var original: Mistico = null
	bloqueado = true
	minerando = Vector2i(-1, -1)
	var cena := TelaEstrategica.new()
	cena.automatico = Config.batalha_automatica()
	cena.jogador = jogador
	cena.time_jogador = time_vivo.duplicate()  # o reforço entra nesta cópia, não no seu time
	cena.time_inimigo = inimigos
	if not aprendiz.is_empty():
		original = Aprendizes.escolher_mistico(jogador, aprendiz)
		cena.reforco = Aprendizes.mistico_de_batalha(jogador, aprendiz, original)
		cena.reforco_info = Aprendizes.info_batalha(aprendiz)
		if alvo > 0:
			cena.reforco.por_teto(Runas.teto(runa))
			inimigos.append_array(Runas.montar_time(especies, alvo, 1, rng))
		else:
			inimigos.append(Aprendizes.extra_do_adversario(inimigos, especies, rng))  # 4 contra 4
	Runas.aplicar(time_vivo, runa)
	Runas.aplicar_rival(inimigos, runa)
	cena.regra_liga = Runas.teto(runa) > 0
	cena.nivel_rival = "mago"
	cena.modo = modo
	cena.nome_adversario = String(adv.get("nome", "Adversário"))
	cena.deck_inimigo = adv.get("deck", [])
	cena.rival = AcoesInterior.rival_do_duelo(mapa, {"nome": cena.nome_adversario, "legenda": "Arena"}, runa)
	cena.pode_revanche = true
	cena.premio = {"aco": Runas.aco(runa, int(modo.get("recompensas", {}).get("aco_negro", 0))), "xp": int(modo.get("recompensas", {}).get("xp_misticos", 0))}
	camada_modal.add_child(cena)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaEstrategica = await cena.terminou
	var pedido: String = cena.pedido
	var usou_auto: bool = cena.usou_auto
	cena.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for m in b.time:
		m.buffs.clear()
	Runas.soltar(time_vivo)
	_curar_quem_lutou(b.time, true)
	var na_mao: bool = b.estado == Batalha.Estado.VITORIA and not usou_auto
	for t in Sequencia.fim_de_batalha(jogador, b, "duelo", b.estado == Batalha.Estado.VITORIA, Runas.teto(runa) > 0):
		_toast(t, Tema.OURO if b.estado == Batalha.Estado.VITORIA else Tema.TEXTO_SUAVE)
	if b.estado == Batalha.Estado.VITORIA:
		var rec: Dictionary = modo.get("recompensas", {})
		var aco_v := Runas.aco(runa, int(rec.get("aco_negro", 0)))
		if na_mao:
			aco_v = roundi(aco_v * (1.0 + AcoesInterior.BONUS_MAO))
		jogador.inventario.aco_negro += aco_v
		Runas.vencer(jogador, runa)
		var t_desc := Descanso.usar(jogador)
		if t_desc != "":
			_toast(t_desc, Tema.BOM)
		for m in time_vivo:
			Colecao.dar_xp_mistico(jogador, m, int(rec.get("xp_misticos", 0)))
		Colecao.dar_xp_mago(jogador, int(rec.get("xp_mago", 0)))
		if original:
			Colecao.dar_xp_mistico(jogador, original, int(rec.get("xp_misticos", 0)))
		_toast("Vitória na Arena%s! +%d Aço Negro" % [" (na mão, +25%)" if na_mao else "", aco_v], Tema.BOM)
	else:
		_toast("A Treinadora Vela venceu desta vez. Seus Místicos foram curados.", Tema.TEXTO_SUAVE)
		if pedido == "revanche":
			_desafio_arena.call_deferred()
		elif pedido == "time":
			abrir_time.call_deferred()
	if not aprendiz.is_empty():
		for p in Aprendizes.registrar_batalha(aprendiz, b.estado == Batalha.Estado.VITORIA, original.uid if original else ""):
			_toast("%s agora é %s!" % [Aprendizes.nome(aprendiz), p], Tema.OURO)
	bloqueado = false
	_atualizar_hud()
	_autosalvar()


signal _reforco_escolhido(a: Dictionary)


## Antes de um duelo de magos: escolhe 1 aprendiz (com Místico emprestado) para ir de reforço, ou nenhum.
func _escolher_reforco() -> Dictionary:
	var lista := Aprendizes.disponiveis(jogador)
	if lista.is_empty():
		return {}
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 16, Tema.OURO, 2, 18))
	p.position = Vector2(340, 190)
	p.custom_minimum_size = Vector2(600, 0)
	camada_modal.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Tema.label("Levar um aprendiz de reforço?", 22, Tema.OURO, true))
	v.add_child(Tema.label("Ele luta ao seu lado com 1 Místico emprestado, sozinho e com as próprias cartas.", 14, Tema.TEXTO_SUAVE))
	for a in lista:
		var m := Aprendizes.escolher_mistico(jogador, a)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		v.add_child(h)
		h.add_child(TelaAprendizes.retrato(String(a.id), 48))
		var b := Tema.botao("%s (%s) com %s, Nv %d" % [Aprendizes.nome(a), Aprendizes.posto(a).nome, m.nome_exibido(),
			mini(m.nivel, Aprendizes.limite_nivel(a, jogador.nivel))], func(): _reforco_escolhido.emit(a), true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(Tema.botao("Lutar sem reforço", func(): _reforco_escolhido.emit({})))
	var escolha: Dictionary = await _reforco_escolhido
	p.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false
	return escolha


## A Diretora Ilvara apresenta os candidatos quando o nível abre uma vaga (30, 38 e 45).
func apresentar_aprendiz() -> void:
	_vaga_apresentada = true
	var vaga := jogador.aprendizes.size() + 1
	var linhas: Array
	if vaga == 1:
		linhas = [
			"{aprovacao}Diretora Ilvara: \"%s! Você chegou ao nível de Mago Formado. A Academia inteira comenta.\"" % jogador.nome,
			"Diretora Ilvara: \"Todo mago formado assume um aprendiz. Separei três alunos que pediram para treinar com você.\"",
			"Diretora Ilvara: \"Empreste a eles alguns Místicos: cada um luta melhor com o próprio elemento. Nos duelos, um deles pode ir ao seu lado.\"",
		]
	else:
		linhas = [
			"{aprovacao}Diretora Ilvara: \"Nível %d! Você já pode orientar mais um aprendiz.\"" % jogador.nivel,
			"Diretora Ilvara: \"Escolha com cuidado: um bom time de aprendizes faz diferença nas raids que estão por vir.\"",
		]
	await _dialogo(linhas)
	abrir_aprendizes(true)


func abrir_aprendizes(escolha := false) -> void:
	if bloqueado:
		return
	var cena := TelaAprendizes.new()
	cena.jogador = jogador
	cena.modo_escolha = escolha
	cena.escolheu.connect(func(_id): _autosalvar())
	_abrir_modal(cena)


# ================================================================ raids (H6)

## Fecha as fendas vencidas e abre uma nova quando é a hora (só nos mapas dos reinos, nível 30+).
func _atualizar_fendas() -> void:
	var tinha: Array = Raids.fendas_de(jogador, mapa.id).map(func(f): return [int(f.x), int(f.y)])
	Raids.atualizar_fendas(jogador, mapa, rng)
	for nova in Raids.fendas_de(jogador, mapa.id):
		if [int(nova.x), int(nova.y)] in tinha or not nova.has("torre"):
			continue
		if bool(nova.get("treino", false)):
			_toast("Fenda de treino na Torre %s! Não gasta pergaminho." % Ginasios.info(String(nova.torre)).nome, Tema.OURO)
			continue
		if bool(nova.get("mitica", false)):
			_toast("Fenda Mítica na Torre %s! %s espera por você esta semana." % [Ginasios.info(String(nova.torre)).nome, Dados.especies[nova.chefe].nome], TelaTorre.COR_MITICA)
			continue
		_toast("Um casulo de raid %s apareceu na Torre %s! Abre em %d min." % ["★".repeat(int(nova.estrelas)), Ginasios.info(String(nova.torre)).nome, ceili((int(nova.abre) - Raids.agora()) / 60.0)], Tema.OURO)


## Fenda na célula olhada ou na que o mago pisa.
func _fenda_perto(c: Vector2i) -> Dictionary:
	if mapa.extras.has(c):
		return {}  # raid em cima de uma torre: quem cuida é ginasios_ui
	var f := Raids.fenda_em(jogador, mapa.id, c)
	return f if not f.is_empty() else Raids.fenda_em(jogador, mapa.id, pos)


## Portal violeta rachado no chão, com lascas flutuando e as estrelas em cima.
func _desenhar_fendas(c: Control) -> void:
	var fonte := get_theme_default_font()
	for f in Raids.fendas_de(jogador, mapa.id).filter(func(x): return not x.has("torre")):  # só as de saves antigos
		var p := Vector2(int(f.x), int(f.y)) * T + Vector2(T / 2.0, T * 0.62) - camera
		if p.x < -120 or p.y < -120 or p.x > size.x + 120 or p.y > size.y + 120:
			continue
		var pulso := 0.85 + 0.15 * sin(_t * 3.0 + p.x * 0.01)
		for i in 4:
			var r := Vector2(58, 24) * pulso * (1.0 - i * 0.2)
			var pts := PackedVector2Array()
			for k in 24:
				pts.append(p + Vector2(cos(TAU * k / 24.0) * r.x, sin(TAU * k / 24.0) * r.y))
			c.draw_colored_polygon(pts, Color(0.55 + i * 0.1, 0.25 + i * 0.12, 1.0, 0.18 + i * 0.16))
		for k in 5:  # rachaduras de luz
			var ang := TAU * k / 5.0 + 0.4
			c.draw_line(p, p + Vector2(cos(ang) * 40, sin(ang) * 14), Color(1, 0.9, 1, 0.8), 2.0)
		for k in 4:  # lascas de rocha flutuando
			var a := _t * 0.9 + k * 1.57
			var q := p + Vector2(cos(a) * 46, -26 - k * 7 + sin(_t * 2.0 + k) * 6)
			c.draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color(0.35, 0.25, 0.5, 0.95))
			c.draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 3)), Color(0.8, 0.6, 1.0, 0.9))
		var est := "★".repeat(int(f.estrelas))
		var w := fonte.get_string_size(est, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string_outline(fonte, p + Vector2(-w / 2, -62), est, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.9))
		c.draw_string(fonte, p + Vector2(-w / 2, -62), est, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.OURO)


signal _fenda_escolhida(r: Array)


## Entrada da fenda: escolhe os 6 Místicos, gasta o pergaminho e começa a raid.
func abrir_fenda(f: Dictionary, mapa_da_fenda := "", perguntou := false) -> void:
	if bloqueado:
		return
	if not perguntou and oferecer_reanimar(jogador.caidas().filter(func(x): return jogador.onde_esta(x.uid) == ""),
			abrir_fenda.bind(f, mapa_da_fenda, true), abrir_fenda.bind(f, mapa_da_fenda, true)) != null:
		return
	bloqueado = true
	minerando = Vector2i(-1, -1)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	if bool(f.get("mitica", false)):
		f["perdas"] = Raids.perdas_mitica(jogador)
	var tela := TelaEntradaRaid.new()
	tela.jogador = jogador
	tela.fenda = f
	tela.ajudantes = _magos_na_raid(f)
	camada_modal.add_child(tela)
	tela.entrar.connect(func(uids): _fenda_escolhida.emit([uids]))
	tela.cancelar.connect(func(): _fenda_escolhida.emit([]))
	var r: Array = await _fenda_escolhida
	tela.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false
	if r.is_empty() or not (bool(f.get("treino", false)) or Raids.gastar_pergaminho(jogador)):
		return
	await _raid(f, r[0], mapa_da_fenda)


## Andarilhos que entram junto: os da torre da fenda, até completar 3 reforços com os seus aprendizes.
func _magos_na_raid(f: Dictionary) -> Array:
	if not f.has("torre"):
		return []
	var n: int = jogador.aprendizes.filter(func(a): return not Aprendizes.misticos_de_raid(jogador, a).is_empty()).size()
	return andarilhos_ui.na_raid(String(f.torre)).slice(0, clampi(int(Andarilhos.cfg().reforcos_max) - n, 0, int(Andarilhos.cfg().ajuda_raid)))


## Leva o mago até a fenda de treino do reino (o botão do passo "Raids").
func ir_para_treino() -> void:
	var tr := Raids.treino_de(jogador)
	if tr.is_empty() or String(tr.mapa) != mapa.id:
		_toast("A fenda de treino aparece nas torres dos sete reinos. Viaje pelo Portão dos Reinos.", Tema.TEXTO_SUAVE)
		return
	ginasios_ui.ir_ate(String(tr.f.torre))


func _raid(f: Dictionary, uids: Array, mapa_da_fenda := "") -> void:
	var treino := bool(f.get("treino", false))
	if not Raids.fica(f):  # a de treino e a mítica ficam até vencer
		Raids.remover_fenda(jogador, mapa_da_fenda if mapa_da_fenda != "" else mapa.id, f)
	var time_raid: Array[Mistico] = []
	for uid in uids:
		var m := jogador.buscar(uid)
		if m:
			time_raid.append(m)
	var aprendizes: Array = []
	var reforcos: Array = []
	for a in jogador.aprendizes:
		var ms := Aprendizes.misticos_de_raid(jogador, a)
		if ms.is_empty():
			continue
		aprendizes.append(a)
		reforcos.append([ms[0], Aprendizes.info_batalha(a), ms.slice(1)])
	reforcos.append_array(Andarilhos.reforcos_raid(_magos_na_raid(f), int(Andarilhos.cfg().reforcos_max) - reforcos.size()))
	var nivel := _nivel_medio(time_raid)
	var chefe := Raids.criar_chefe(f, nivel, time_raid.size() + reforcos.size(), rng)
	bloqueado = true
	minerando = Vector2i(-1, -1)
	var cena := TelaEstrategica.new()
	cena.automatico = Config.batalha_automatica()
	cena.jogador = jogador
	cena.time_jogador = time_raid
	cena.raid_chefe = chefe
	cena.raid_info = Raids.info(f)
	cena.reforcos_raid = reforcos
	cena.licao = treino and int(jogador.raid.get("treinos", 0)) == 0  # a primeira ensina em 3 dicas, sem Auto
	cena.automatico = cena.automatico and not cena.licao
	cena.modo = Modos.modo("raid")
	cena.nome_adversario = chefe.nome
	camada_modal.add_child(cena)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaRaid = await cena.terminou
	cena.queue_free()
	for m in time_raid:
		m.buffs.clear()
	var textos: Array = []
	if b.estado == Batalha.Estado.VITORIA:  # H7: a tela de captura com arremesso
		var alvo := Raids.capturavel(chefe, rng, int(jogador.atributos.percepcao))
		var sessao := Captura.new(alvo, Raids.chances_captura(b, aprendizes.size()), 1.0, -1, true)
		var tc := TelaCaptura.new()
		tc.jogador = jogador
		tc.sessao = sessao
		tc.titulo = "Capture %s!" % alvo.nome_exibido()
		if bool(f.get("mitica", false)):
			sessao.mult_fuga = Raids.mult_mitica(jogador)
		camada_modal.add_child(tc)
		await tc.terminou
		tc.queue_free()
		if bool(f.get("mitica", false)):
			Raids.contar_mitica(jogador, sessao.resultado == "capturado")
			if sessao.resultado != "capturado":
				textos.append("%s escapou, mas deixou rastro: na próxima Fenda Mítica a chance é %s× maior." % [alvo.nome, String.num(Raids.mult_mitica(jogador), 1).replace(".", ",")])
		jogador.diario.especies_vistas[Progressao.especie_base(alvo.especie_id)] = int(jogador.diario.especies_vistas.get(Progressao.especie_base(alvo.especie_id), 0)) + 1
		textos.append_array(sessao.aplicar(jogador, "Fenda de raid"))
	if Raids.fica(f) and b.estado == Batalha.Estado.VITORIA:
		Raids.remover_fenda(jogador, mapa_da_fenda if mapa_da_fenda != "" else mapa.id, f)
	var antes := PremioRaid.retrato(jogador)
	var tudo: Array = textos + Raids.aplicar_resultado(jogador, f, b, aprendizes, rng)
	if b.estado == Batalha.Estado.VITORIA:
		if not treino:
			var rec := Recordes.marcar(jogador, Recordes.id_raid(f), b.rodada)
			if rec != "":
				tudo.push_front(rec)
		var pr := PremioRaid.new()
		pr.montar(PremioRaid.ganhos(antes, PremioRaid.retrato(jogador)), tudo, int(f.estrelas))
		camada_modal.add_child(pr)
		_autosalvar()  # o prêmio já é do jogador, mesmo se ele fechar o jogo aqui
		await pr.fechou
		pr.queue_free()
	else:
		for t in tudo:
			_toast(t, Tema.TEXTO_SUAVE)
		if treino:
			_toast("A fenda de treino continua aberta. Tente de novo quando quiser.", Tema.OURO)
		elif Raids.fica(f):
			_toast("A Fenda Mítica continua aberta até a semana virar.", TelaTorre.COR_MITICA)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curar_quem_lutou(time_raid)
	bloqueado = false
	_atualizar_hud()
	_autosalvar()


static func _nivel_medio(lista: Array) -> int:
	if lista.is_empty():
		return 30
	var s := 0
	for m in lista:
		s += m.nivel
	return int(s / lista.size())


func _nivel_medio_time() -> int:
	var t := jogador.time()
	if t.is_empty():
		return 5
	var s := 0
	for m in t:
		s += m.nivel
	return int(s / t.size())


# ================================================================ menus

func _abrir_modal(cena: Control) -> void:
	Som.efeito("ui_abrir")
	_fechar_grupo()  # o menu da barra não fica por cima da tela que abriu
	_recolher_letreiro()
	bloqueado = true  # a mineração continua com o menu aberto (pedido do dono)
	passos_ui.abriu_tela(cena)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_modal.add_child(cena)
	var fechar := Tema.botao("Fechar [Esc]", func(): _fechar_modal(cena))
	fechar.position = Vector2(1120, 666)
	fechar.set_meta("fechar_modal", true)  # telas que se remontam guardam este botão
	cena.add_child(fechar)


func _fechar_modal(cena: Control) -> void:
	Som.efeito("ui_fechar")
	cena.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false
	_atualizar_hud()


func abrir_pocoes() -> void:
	if bloqueado:
		return
	var t := TelaPocoes.new()
	t.jogador = jogador
	t.mudou.connect(func():
		_atualizar_efeitos_hud()
		_autosalvar())
	_abrir_modal(t)


func abrir_foto() -> void:
	if bloqueado:
		return
	if casa_ui and casa_ui.decorando:
		casa_ui.sair_decorar()
	var f := ModoFoto.new()
	f.mundo = self
	_abrir_modal(f)


func abrir_opcoes() -> void:
	if bloqueado:
		return
	var op := TelaOpcoes.new()
	op.jogador = jogador
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_modal.add_child(op)
	op.fechou.connect(func():
		camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bloqueado = false
		_atualizar_hud())


const TIME_POR_PAGINA := 18
var _time_pagina := 0
var _time_busca := ""
var _time_uma := false  # só a mais forte de cada espécie
var _time_filtro := ""
var _time_ordem := "forca"


## Aba Time: escolhe os 3 Místicos que lutam e quem entra primeiro.
func abrir_time(msg := "") -> void:
	if bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.FUNDO, 0.97)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	AbasCriaturas.por(raiz, self, jogador, "criaturas", "time")
	var p := PanelContainer.new()
	p.position = Vector2(8, 46)
	p.size = Vector2(1264, 614)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 16))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var aviso := Tema.label(msg if msg != "" else "%d de 3 no time. Clique num Místico para ver a ficha; o + põe no time e o ✓ tira." % jogador.time_ids.size(), 15, Tema.RUIM if msg != "" else Tema.TEXTO_SUAVE)
	aviso.position = Vector2(640, 20)
	raiz.add_child(aviso)
	var refazer := func(m: String):
		_fechar_modal(raiz)
		abrir_time(m)
	# as 3 vagas do time
	var vagas := HBoxContainer.new()
	vagas.add_theme_constant_override("separation", 12)
	v.add_child(vagas)
	var time := jogador.time()
	for i in 3:
		var caixa := PanelContainer.new()
		caixa.custom_minimum_size = Vector2(400, 150)
		var ocupada := i < time.size()
		caixa.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2 if ocupada else Color(Tema.PAINEL_2, 0.4),
			14, Tema.OURO if i == 0 and ocupada else Tema.BORDA, 2, 10))
		vagas.add_child(caixa)
		if not ocupada:
			var l := Tema.label("Vaga livre\nescolha um Místico abaixo", 16, Tema.TEXTO_SUAVE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			caixa.add_child(l)
			continue
		var m: Mistico = time[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		caixa.add_child(h)
		var a := ArteCriatura.new()
		a.custom_minimum_size = Vector2(96, 110)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(a)
		a.de_mistico(m)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 3)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
		c.add_child(Tema.label("1º · entra primeiro" if i == 0 else "%dº da fila" % (i + 1), 14, Tema.OURO, true))
		c.add_child(Tema.label(m.nome_exibido(), 18, Tema.TEXTO, true))
		c.add_child(Tema.label("Nv %d  ·  PM %d" % [m.nivel, m.pm()], 14, Tema.TEXTO_SUAVE))
		var els := HBoxContainer.new()
		els.add_theme_constant_override("separation", 4)
		for e in m.elementos:
			els.add_child(Tema.etiqueta_elemento(e))
		c.add_child(els)
		var bts := HBoxContainer.new()
		bts.add_theme_constant_override("separation", 6)
		c.add_child(bts)
		var tirar := Tema.botao("Tirar", func(): refazer.call(jogador.alternar_time(m.uid)))
		tirar.custom_minimum_size = Vector2(62, 32)
		tirar.add_theme_font_size_override("font_size", 14)
		bts.add_child(tirar)
		var ficha := Tema.botao("Ficha", func():
			_fechar_modal(raiz)
			abrir_estabulo(m.uid, true), true)
		ficha.custom_minimum_size = Vector2(62, 32)
		ficha.add_theme_font_size_override("font_size", 14)
		bts.add_child(ficha)
		if i > 0:
			var frente := Tema.botao("1º lugar", func():
				jogador.por_na_frente(m.uid)
				refazer.call(""))
			frente.custom_minimum_size = Vector2(84, 32)
			frente.add_theme_font_size_override("font_size", 14)
			bts.add_child(frente)
	# filtros: tipo, ordem e o botão Automático
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	v.add_child(barra)
	var auto := Tema.botao("⚡ Automático: os 3 mais fortes", func():
		jogador.time_automatico()
		refazer.call(""), true)
	auto.custom_minimum_size = Vector2(0, 36)
	auto.add_theme_font_size_override("font_size", 14)
	barra.add_child(auto)
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(14, 0)
	barra.add_child(espaco)
	barra.add_child(Tema.label("Ordem:", 14, Tema.TEXTO_SUAVE))
	for o in [["forca", "Força"], ["nivel", "Nível"], ["iv", "IV"], ["nome", "Nome"]]:
		var bo := Tema.botao(o[1], func():
			_time_ordem = o[0]
			_time_pagina = 0
			refazer.call(""))
		bo.custom_minimum_size = Vector2(0, 36)
		bo.add_theme_font_size_override("font_size", 14)
		if _time_ordem == o[0]:
			bo.add_theme_stylebox_override("normal", Tema.caixa(Color("#7b45d6"), 12, Tema.OURO, 2))
		barra.add_child(bo)
	var campo := LineEdit.new()
	campo.placeholder_text = "Buscar por nome…"
	campo.text = _time_busca
	campo.clear_button_enabled = true
	campo.custom_minimum_size = Vector2(230, 36)
	campo.name = "BuscaTime"
	barra.add_child(campo)
	var uma := Tema.botao("✓ Só a mais forte de cada" if _time_uma else "Só a mais forte de cada", func():
		_time_uma = not _time_uma
		_time_pagina = 0
		refazer.call(""))
	uma.name = "UmaPorEspecie"
	uma.tooltip_text = "Esconde as repetidas: fica só a de maior PM de cada espécie"
	uma.custom_minimum_size = Vector2(0, 36)
	uma.add_theme_font_size_override("font_size", 14)
	if _time_uma:
		uma.add_theme_stylebox_override("normal", Tema.caixa(Color("#7b45d6"), 12, Tema.OURO, 2))
	barra.add_child(uma)
	var tipos := HBoxContainer.new()
	tipos.add_theme_constant_override("separation", 5)
	v.add_child(tipos)
	var presentes: Array = [""]
	for m in jogador.estabulo:
		for e in m.elementos:
			if not e in presentes:
				presentes.append(e)
	for e in presentes:
		var nome_e: String = "Todos" if e == "" else Dados.nome_elemento(e)
		var bt := Tema.botao(nome_e, func():
			_time_filtro = e
			_time_pagina = 0
			refazer.call(""))
		bt.custom_minimum_size = Vector2(0, 32)
		bt.add_theme_font_size_override("font_size", 14)
		var cor_e: Color = Tema.OURO if e == "" else Tema.cor_elemento(e)
		var sel: bool = _time_filtro == e
		bt.add_theme_stylebox_override("normal", Tema.caixa(cor_e.darkened(0.3) if sel else cor_e.darkened(0.7), 10, Tema.OURO if sel else cor_e.darkened(0.2), 2, 8))
		bt.add_theme_color_override("font_color", Color.WHITE if sel else cor_e.lightened(0.3))
		tipos.add_child(bt)
	# a lista fica numa caixa só dela: digitar na busca refaz a lista e não a tela, sem perder o cursor
	var caixa_lista := VBoxContainer.new()
	caixa_lista.add_theme_constant_override("separation", 8)
	caixa_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(caixa_lista)
	_lista_do_time(raiz, caixa_lista, refazer)
	campo.text_changed.connect(func(x: String):
		_time_busca = x.strip_edges()
		_time_pagina = 0
		_lista_do_time(raiz, caixa_lista, refazer))
	_abrir_modal(raiz)


## As cartas da aba Time: filtro, ordem, busca e página.
func _lista_do_time(raiz: Control, v: VBoxContainer, refazer: Callable) -> void:
	for x in v.get_children():
		v.remove_child(x)
		x.queue_free()
	var todos: Array = jogador.estabulo.filter(func(x): return _time_filtro == "" or _time_filtro in x.elementos)
	match _time_ordem:
		"nivel":
			todos.sort_custom(func(x, y): return x.nivel > y.nivel or (x.nivel == y.nivel and x.pm() > y.pm()))
		"iv":
			todos.sort_custom(func(x, y): return x.iv_porcento() > y.iv_porcento() or (x.iv_porcento() == y.iv_porcento() and x.pm() > y.pm()))
		"nome":
			todos.sort_custom(func(x, y): return x.nome_exibido() < y.nome_exibido())
		_:
			todos.sort_custom(func(x, y): return x.pm() > y.pm())
	if _time_busca != "":
		todos = todos.filter(func(x): return Bolsa.bate_nome(x, _time_busca))
	if _time_uma:
		todos = Bolsa.mais_forte_de_cada(todos)
	# só a página atual vira carta: com 1.500 criaturas a aba abria em 1,8 s
	var n_pag := maxi(1, ceili(todos.size() / float(TIME_POR_PAGINA)))
	_time_pagina = clampi(_time_pagina, 0, n_pag - 1)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 8)
	v.add_child(cab)
	var qtd_l := Tema.label("Seus Místicos (%s de %s)" % [Rotina.milhar(todos.size()), Rotina.milhar(jogador.estabulo.size())], 19, Tema.OURO, true)
	qtd_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(qtd_l)
	if n_pag > 1:
		for passo in [-1, 1]:
			var bp := Tema.botao("◀" if passo < 0 else "▶", func():
				_time_pagina += passo
				_lista_do_time(raiz, v, refazer))
			bp.custom_minimum_size = Vector2(46, 32)
			bp.add_theme_font_size_override("font_size", 14)
			bp.disabled = (_time_pagina == 0) if passo < 0 else (_time_pagina >= n_pag - 1)
			cab.add_child(bp)
			if passo < 0:
				cab.add_child(Tema.label("Página %d de %d" % [_time_pagina + 1, n_pag], 14, Tema.TEXTO_SUAVE))
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.custom_minimum_size = Vector2(0, 200)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	rol.add_child(g)
	for m in todos.slice(_time_pagina * TIME_POR_PAGINA, (_time_pagina + 1) * TIME_POR_PAGINA):
		var no_time: bool = m.uid in jogador.time_ids
		var ocupado: bool = jogador.onde_esta(m.uid) != ""
		var b := Button.new()
		b.custom_minimum_size = Vector2(197, 164)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var cor := Tema.cor_elemento(m.elementos[0])
		b.add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.65), 12, Tema.OURO if no_time else cor.darkened(0.3), 3 if no_time else 2, 6))
		b.add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.5), 12, Tema.OURO, 3, 6))
		b.tooltip_text = "Clique para ver a ficha (fortalecer, evoluir, golpes)"
		b.pressed.connect(func():
			_fechar_modal(raiz)
			abrir_estabulo(m.uid, true))
		var vv := VBoxContainer.new()
		vv.set_anchors_preset(Control.PRESET_FULL_RECT)
		vv.add_theme_constant_override("separation", 0)
		vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(vv)
		var a := ArteCriatura.new()
		a.custom_minimum_size = Vector2(197, 116)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vv.add_child(a)
		a.de_mistico(m)
		var n := Tema.label(m.nome_exibido(), 14, Tema.TEXTO, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		vv.add_child(n)
		var info := "ocupada" if ocupado and not no_time else "Nv %d · PM %d · IV %d%%" % [m.nivel, m.pm(), m.iv_porcento()]
		var l := Tema.label(info, 14, Tema.OURO if no_time else (Tema.TEXTO_SUAVE if ocupado else cor.lightened(0.4)))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vv.add_child(l)
		for x in [n, l]:
			x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var selo := SeloRaridade.criar(m.raridade, 11)
		selo.position = Vector2(6, 5)
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(selo)
		# botãozinho no canto: põe ou tira do time sem abrir a ficha
		var bt_time := Tema.botao("✓" if no_time else "+", func(): refazer.call(jogador.alternar_time(m.uid)))
		# quadrado e só com o sinal: escrito "+ Time" ele cobria metade da criatura
		bt_time.add_theme_font_size_override("font_size", 24)
		for e in [["normal", 0.0], ["hover", 0.15], ["pressed", 0.0]]:
			bt_time.add_theme_stylebox_override(e[0], Tema.caixa((Color("#b98a1c") if no_time else Color("#4a2d8f")).lightened(e[1]), 10, Color(1, 1, 1, 0.5), 1, 0))
		bt_time.custom_minimum_size = Vector2(42, 42)
		bt_time.size = Vector2(42, 42)
		bt_time.position = Vector2(150, 5)
		bt_time.tooltip_text = "Tirar do time" if no_time else "Pôr no time"
		b.add_child(bt_time)
		g.add_child(b)
	if todos.is_empty():
		g.add_child(Tema.label("Nenhum Místico com esses filtros.", 16, Tema.TEXTO_SUAVE))


## Abre a ficha das criaturas. Com uid, já abre nela; com voltar_time, ao fechar volta para a aba Time.
func abrir_estabulo(uid := "", voltar_time := false, voltar := Callable()) -> void:
	if bloqueado:
		return
	var cena: Control = load("res://scenes/criatura.tscn").instantiate()
	cena.jogador = jogador
	if uid != "":
		for i in jogador.estabulo.size():
			if jogador.estabulo[i].uid == uid:
				cena.indice = i
	if voltar_time:
		cena.tree_exited.connect(func():
			if is_inside_tree() and not bloqueado:
				abrir_time.call_deferred())
	elif voltar.is_valid():
		cena.tree_exited.connect(func():
			if is_inside_tree() and not bloqueado:
				voltar.call_deferred())
	_abrir_modal(cena)


## Livro de Missões [J]: missões, Crônica, histórias dos moradores, a página e os números do Diário.
func abrir_diario(aba := "andamento") -> void:
	if bloqueado:
		return
	var d := jogador.diario
	var cena := TelaMissoes.new()
	cena.jogador = jogador
	cena.aba = aba
	cena.seguida = _missao_em_aberto()
	cena.numeros = [["Batalhas", str(d.batalhas)], ["Vitórias e derrotas", "%d e %d" % [d.vitorias, d.derrotas]], ["Capturas", str(d.capturas)],
		["Criaturas que escaparam", str(d.fugas)], ["Espécies vistas", str(d.especies_vistas.size())], ["Espécies capturadas", str(d.especies_capturadas.size())],
		["Cintilantes vistos", str(_soma(d.get("cintilantes_vistos", {})))], ["Cintilantes capturados", str(_soma(d.get("cintilantes_capturados", {})))],
		["Batidas de mineração", Rotina.milhar(int(d.batidas_mineracao))], ["Aço Negro minerado", Rotina.milhar(int(d.aco_total))],
		["Missões concluídas", str(d.missoes_concluidas)], ["Místicos guardados", str(jogador.estabulo.size())]]
	cena.ir.connect(func(id: String):
		_fechar_modal(cena)
		ir_para_missao(id))
	cena.seguir.connect(func(id: String):
		jogador.mundo["missao_seguida"] = id
		_atualizar_hud()
		_autosalvar())
	_abrir_modal(cena)


static func _soma(contagem: Dictionary) -> int:
	var t := 0
	for k in contagem:
		t += int(contagem[k])
	return t


func abrir_bestiario() -> void:
	if bloqueado:
		return
	var cena := TelaBestiario.new()
	cena.jogador = jogador
	cena.mundo = self
	_abrir_modal(cena)


## Montar deck: em cima o deck (clique tira), embaixo a coleção (clique põe).
## Guarda-roupa e loja de trajes (Ateliê Arcano): vestir os que tem, comprar os outros com Aço Negro.
## Tela dos Espíritos (Fase N). Antes do nível 15 mostra o aviso do Ozne.
func abrir_espiritos() -> void:
	if bloqueado:
		return
	if jogador.espiritos.is_empty() and jogador.nivel < Espiritos.nivel_do_espaco(0):
		_toast("Os espíritos aparecem no nível %d do mago. Ozne vai te ensinar a ouvi-los." % Espiritos.nivel_do_espaco(0), Tema.TEXTO_SUAVE)
		return
	var t := TelaEspiritos.new()
	t.jogador = jogador
	t.mudou.connect(func():
		_aplicar_espiritos()
		_autosalvar())
	_abrir_modal(t)


## Armadura do mago (core/armadura.gd). `uid`: peça que já abre escolhida.
func abrir_armadura(uid := -1, no_album := false) -> void:
	if bloqueado:
		return
	if not Armadura.liberada(jogador) and Armadura.pecas(jogador).is_empty():
		_toast("A armadura abre no nível %d do mago." % int(Armadura.cfg().nivel), Tema.TEXTO_SUAVE)
		return
	var t := TelaArmadura.new()
	t.jogador = jogador
	t.sel = uid
	if no_album:
		t.ready.connect(t.trocar_album)
	t.mudou.connect(func():
		_aplicar_espiritos()
		_aura_t = -9.0
		_autosalvar())
	t.abrir_mural.connect(func(no_id):
		_fechar_modal(t)
		abrir_oficina(no_id))
	_abrir_modal(t)


## Modo criador (só para o dono, ver core/criador.gd).
func abrir_criador() -> void:
	if bloqueado or not Criador.ligado():
		return
	var t := TelaCriador.new()
	t.jogador = jogador
	t.mudou.connect(func():
		_aplicar_espiritos()
		_atualizar_hud())
	t.tree_exiting.connect(func():
		if not t.copiou:  # acabou de copiar o jogo de verdade: salvar agora apagaria a cópia
			_autosalvar())
	_abrir_modal(t)


func abrir_arvore() -> void:
	if bloqueado:
		return
	if not Talentos.aberta(jogador):
		_toast("A Árvore Arcana abre no nível %d do mago." % int(Talentos.cfg().nivel_abre), Tema.TEXTO_SUAVE)
		return
	var t := TelaArvore.new()
	t.jogador = jogador
	t.mudou.connect(func():
		_aplicar_espiritos()
		_autosalvar())
	_abrir_modal(t)


func _botao_grupo(icone: String, nome: String, itens: Callable) -> Button:
	var b := Tema.botao_dock(icone, nome + " ▴", "", func(): pass)
	b.pressed.connect(func(): _abrir_grupo(b, itens.call()))
	return b


## Menu pequeno que sobe de um botão da barra: cada linha tem ícone, nome, para que serve e a tecla.
var _grupo_aberto: Control


func _fechar_grupo() -> void:
	if is_instance_valid(_grupo_aberto):
		_grupo_aberto.queue_free()
	_grupo_aberto = null


func _abrir_grupo(botao: Button, itens: Array) -> void:
	var era: bool = is_instance_valid(_grupo_aberto) and _grupo_aberto.get_meta("botao", null) == botao
	_fechar_grupo()
	if era or bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.set_meta("botao", botao)
	add_child(raiz)
	_grupo_aberto = raiz
	var fora := ColorRect.new()  # clicar fora fecha
	fora.color = Color(0, 0, 0, 0.0)
	fora.set_anchors_preset(Control.PRESET_FULL_RECT)
	fora.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_fechar_grupo())
	raiz.add_child(fora)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 14, Tema.OURO, 2, 8))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	for it in itens:
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal", Tema.caixa(Color(0, 0, 0, 0), 10, Color(0, 0, 0, 0), 0, 4))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2f72"), 10, Tema.OURO, 1, 4))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16122a"), 10, Tema.OURO, 1, 4))
		var acao: Callable = it[4]
		b.pressed.connect(func():
			_fechar_grupo()
			acao.call())
		var h := HBoxContainer.new()
		h.position = Vector2(8, 6)
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var ic: Control
		if ResourceLoader.exists("res://arte/itens/%s.png" % it[0]):
			ic = Tema.icone_item(String(it[0]), 38)
		else:
			ic = Tema.label(String(it[0]), 26, Tema.OURO, true)
			ic.custom_minimum_size = Vector2(38, 38)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", -2)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(t)
		t.add_child(Tema.label(String(it[1]) + ("   [%s]" % it[2] if String(it[2]) != "" else ""), 16, Tema.TEXTO))
		t.add_child(Tema.label(String(it[3]), 14, Tema.TEXTO_SUAVE))
		v.add_child(b)
	p.reset_size()
	var alto := itens.size() * 56 + 18
	var s := minf(escala_hud(), (botao.global_position.y - 14.0) / alto)
	p.scale = Vector2(s, s)
	p.position = Vector2(clampf(botao.global_position.x, 8, 1280 - 320 * s), botao.global_position.y - alto * s - 6)


# ================================================================ Ficha do Mago, conquistas e sequência

var btn_mago: Button  # testes
var selo_mago: Label
var hud_titulo: Label
var hud_seq: PanelContainer
var hud_seq_lbl: Label
var _hud_painel: PanelContainer
var ultimas_conquistas: Array = []  # testes: ids da última entrega
var _resumo_conquistas: Control


func abrir_ficha(aba := "atributos") -> void:
	if bloqueado:
		return
	var t := TelaFicha.new()
	t.jogador = jogador
	t.aba = aba if jogador.pontos_livres > 0 or aba != "atributos" else "conquistas"
	t.mudou.connect(func():
		_aplicar_espiritos()  # Liderança muda a vida das criaturas
		_autosalvar()
		_atualizar_hud())
	t.ir_para.connect(func(acao: String):
		_fechar_modal(t)
		{"espiritos": abrir_espiritos, "armadura": abrir_armadura, "arvore": abrir_arvore}[acao].call())
	_abrir_modal(t)


func _atualizar_sequencia() -> void:
	if hud_seq == null:
		return
	var n := Sequencia.atual(jogador)
	hud_seq.visible = n >= 2
	if n < 2:
		return
	var pr := Sequencia.proximo_marco(jogador)
	hud_seq_lbl.text = "%d vitórias seguidas  ·  +%d%%  ·  prêmio em %d" % [n, roundi(Sequencia.bonus(jogador) * 100), int(pr.vitorias) - n]


## Confere as conquistas (o mundo chama de tempos em tempos). Poucas: medalha no centro da tela, uma por vez.
## Muitas de uma vez (save que já tinha história): um resumo só, com o total de medalhas e prêmios.
func verificar_conquistas() -> void:
	var bonus_antes := Conquistas.bonus(jogador)
	var novas := Conquistas.verificar(jogador)
	if novas.is_empty():
		return
	ultimas_conquistas = novas.map(func(c): return String(c.id))
	if novas.size() > 4:
		_mostrar_resumo_conquistas(novas, bonus_antes)
	else:
		for c in novas:
			var md: Dictionary = Conquistas.medalha(String(c.id))
			var sub := "Conquista: %s  ·  +%s" % [String(c.texto), Rotina.texto_itens(Conquistas.premio(jogador, String(c.id)))]
			if c.has("titulo"):
				sub += "  ·  novo título!"
			_recompensa(String(md.icone), String(c.nome), sub, Color(String(md.cor)))
	_autosalvar()
	_atualizar_hud()


func _mostrar_resumo_conquistas(novas: Array, _bonus_antes: float) -> void:
	if is_instance_valid(_resumo_conquistas):
		_resumo_conquistas.queue_free()
	Som.jingle("conquista_jingle")
	var soma := {}
	var cont := {}
	var n_tit := 0
	for c in novas:
		cont[String(c.medalha)] = int(cont.get(String(c.medalha), 0)) + 1
		if c.has("titulo"):
			n_tit += 1
		for it in Conquistas.premio(jogador, String(c.id)):
			soma[String(it[0])] = int(soma.get(String(it[0]), 0)) + int(it[1])
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP  # clique no painel não faz o mago andar por trás
	raiz.z_index = 55
	add_child(raiz)
	_resumo_conquistas = raiz
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16, 0.97), 20, Tema.OURO, 3, 22))
	p.position = Vector2(350, 130)
	p.custom_minimum_size = Vector2(580, 0)
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := Tema.label("%d conquistas de uma vez!" % novas.size(), 32, Tema.OURO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := Tema.label("Tudo o que você já fez no jogo agora vale medalha, prêmio e força para as suas criaturas.", 16, Tema.TEXTO)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD
	s.custom_minimum_size = Vector2(530, 0)
	v.add_child(s)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	for m in Conquistas.MEDALHAS:
		if int(cont.get(m, 0)) == 0:
			continue
		var inf: Dictionary = Conquistas.cfg().medalhas[m]
		var mv := VBoxContainer.new()
		mv.add_child(Tema.icone_item(String(inf.icone), 84))
		var ml := Tema.label("%d× %s" % [int(cont[m]), inf.nome], 16, Color(String(inf.cor)), true)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mv.add_child(ml)
		h.add_child(mv)
	var itens: Array = []
	for k in soma:
		itens.append([k, soma[k]])
	for linha in [["Prêmios: +" + Rotina.texto_itens(itens), Tema.TEXTO],
		["Bônus das medalhas: +%s%% de ataque, defesa e vida para todas" % TelaFicha._num(Conquistas.bonus(jogador) * 100.0), Tema.BOM],
		["%d título%s para usar embaixo do nome" % [n_tit, "" if n_tit == 1 else "s"] if n_tit > 0 else "", Tema.OURO]]:
		if String(linha[0]) == "":
			continue
		var l := Tema.label(String(linha[0]), 16, linha[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(530, 0)
		v.add_child(l)
	var bs := HBoxContainer.new()
	bs.alignment = BoxContainer.ALIGNMENT_CENTER
	bs.add_theme_constant_override("separation", 12)
	v.add_child(bs)
	var fechar := func():
		if is_instance_valid(raiz):
			raiz.queue_free()
	bs.add_child(Tema.botao("Ver as conquistas", func():
		fechar.call()
		abrir_ficha("conquistas"), true))
	bs.add_child(Tema.botao("Continuar", fechar))
	p.pivot_offset = Vector2(290, 180)
	p.scale = Vector2(0.7, 0.7)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ================================================================ Rotina do Mago

var btn_criaturas: Button
var selo_evolucao: Label
var selo_casa: Label  # canteiros prontos para colher
var _n_colher := 0
var btn_rotina: Button  # testes
var selo_rotina: Label
var ultimo_desafio := ""  # testes


var tela_rotina: TelaRotina  # a última aberta


func abrir_rotina(aba := "hoje") -> void:
	if bloqueado:
		return
	var t := TelaRotina.new()
	t.aba = aba
	tela_rotina = t
	t.jogador = jogador
	t.mudou.connect(func():
		_autosalvar()
		_atualizar_hud())
	t.chamar_rara.connect(func():
		var id := MetaSemana.chamar(jogador, mapa.especies_selvagens, rng, Rotina.agora())
		_fechar_modal(t)
		if id != "":
			_encontro.call_deferred(id))
	_abrir_modal(t)


## Confere os Desafios do Dia: o que bateu o alvo entrega o prêmio com o símbolo no centro da tela.
func verificar_rotina() -> void:
	var novos := Rotina.verificar(jogador, Rotina.agora())
	for n in novos:
		var itens: Array = n.itens
		var ic := Rotina.icone_item(String(itens[0][0])) if not itens.is_empty() else "desafio_diario"
		if bool(n.completo):
			ultimo_desafio = "completo"
			_recompensa(ic, "Desafios do dia completos!", "Baú do Dia: " + Rotina.texto_itens(itens) + ". Abra na Rotina [Y].", Color("#b58cff"))
		else:
			ultimo_desafio = String(n.texto)
			_toast("Desafio do dia: %s ✓" % n.texto, Tema.BOM)
			_recompensa("desafio_diario", "Desafio do dia!", "%s  ·  +%s" % [n.texto, Rotina.texto_itens(itens)], Tema.BOM)
	if MetaSemana.carimbar(jogador, Rotina.agora()):
		var n := int(MetaSemana.estado(jogador, Rotina.agora()).selos)
		_toast("Selo da semana: %d de %d%s" % [n, int(MetaSemana.cfg().selos), ". Chame a criatura rara na Rotina!" if MetaSemana.pode_chamar(jogador, Rotina.agora()) else ""], Tema.OURO)
	if not novos.is_empty():
		_autosalvar()
		_atualizar_hud()


# ================================================================ ir para casa

var btn_casa: Button  # testes
var ultimo_aviso_casa := ""  # testes


## Botão Casa [L]: leva para a casa num piscar de runas. Em casa, volta para onde estava.
## Só com a Cabana (a casa de graça), mostra onde conseguir uma casa maior: Mural da Oficina, ramo Casa.
func ir_para_casa() -> void:
	if bloqueado:
		return
	if vigilia:
		_toast("Pare a Vigília antes de ir para casa [N].", Tema.TEXTO_SUAVE)
		return
	if Casa.eh_casa(mapa.id):
		var a: Dictionary = jogador.mundo.get("antes_casa", {})
		if a.is_empty():
			_toast("Você já está em casa.", Tema.TEXTO_SUAVE)
			return
		_teleporte(String(a.mapa), Vector2i(int(a.x), int(a.y)), "Voltando para %s…" % _nome_do_mapa(String(a.mapa)))
		return
	if Casa.nivel(jogador) <= 1:
		_janela_casa_cabana()
		return
	_ir_casa_agora()


func _ir_casa_agora() -> void:
	jogador.mundo["antes_casa"] = {"mapa": mapa.id, "x": pos.x, "y": pos.y}
	var n := String(Casa.info_nivel(Casa.nivel(jogador)).get("nome", "Casa"))
	ultimo_aviso_casa = "casa"
	_teleporte(Casa.mapa_do_nivel(jogador), Vector2i(-1, -1), "Indo para a sua %s…" % n)


## Só com a Cabana: explica onde conseguir a casa e deixa ir para a Cabana mesmo assim.
func _janela_casa_cabana() -> void:
	ultimo_aviso_casa = "oficina"
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.size = Vector2(1280, 720)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.OURO, 2))
	p.position = Vector2(360, 170)
	p.custom_minimum_size = Vector2(560, 0)
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Tema.icone_item("ramo_casa", 64))
	h.add_child(Tema.label("Sua casa", 28, Tema.OURO, true))
	v.add_child(h)
	var prox := Casa.info_nivel(2)
	var txt := Tema.label("Por enquanto você tem só a Cabana, a casinha de aprendiz.\n\nPara ter uma casa de verdade (%s e as próximas), abra o Mural da Oficina [O], ramo Casa: lá você desbloqueia e amplia com Aço Negro (a %s pede o nível %d de mago e %d Aço Negro)." % [
		String(prox.get("nome", "Casinha")), String(prox.get("nome", "Casinha")), int(prox.get("nivel_mago", 10)), int(prox.get("custo", 1500))], 17, Tema.TEXTO)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(520, 0)
	v.add_child(txt)
	v.add_child(Tema.botao("Abrir o Mural da Oficina (ramo Casa)", func():
		_fechar_modal(raiz)
		abrir_oficina("casa_%d" % (Casa.nivel(jogador) + 1)), true))
	v.add_child(Tema.botao("Ir para a Cabana mesmo assim", func():
		_fechar_modal(raiz)
		_ir_casa_agora()))
	_abrir_modal(raiz)


func _nome_do_mapa(id: String) -> String:
	if id == "reino_inicial":
		return "o Reino de Ozne"
	if id == Ermo.MAPA:
		return "o Ermo de Umbra"
	if id.begins_with("reino_"):
		return "o reino " + id.trim_prefix("reino_").capitalize()
	return "onde você estava"


## Teleporte curto com um círculo de runas (sem a vista do reino da viagem longa).
func _teleporte(id: String, onde: Vector2i, texto: String) -> void:
	_viajando = true
	Som.efeito("viagem")
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_STOP
	tela.modulate.a = 0.0
	camada_modal.add_child(tela)
	var t0 := Time.get_ticks_msec()
	tela.draw.connect(func():
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		tela.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.03, 0.12, 0.96))
		var c := Vector2(640, 330)
		for i in 3:
			var r := 90.0 + i * 46.0
			tela.draw_arc(c, r, t * (1.6 - i * 0.5), t * (1.6 - i * 0.5) + TAU * 0.8, 64, Color(Tema.OURO, 0.75 - i * 0.18), 3.0)
		for i in 12:
			var a := t * 0.9 + TAU * i / 12.0
			tela.draw_circle(c + Vector2.from_angle(a) * 160.0, 4.0, Color("#b58cff")))
	var lbl := Tema.label(texto, 24, Tema.OURO, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(1280, 40)
	lbl.position = Vector2(0, 520)
	tela.add_child(lbl)
	var giro := create_tween().set_loops(40)
	giro.tween_callback(tela.queue_redraw).set_delay(0.03)
	var tw := create_tween()
	tw.tween_property(tela, "modulate:a", 1.0, 0.35)
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		if Casa.eh_casa(id) or not Casa.eh_casa(mapa.id):
			pass
		else:
			jogador.mundo.erase("antes_casa")  # voltou: o próximo [L] leva para casa de novo
		_entrar_mapa(id, onde, onde == Vector2i(-1, -1))
		salvar())
	tw.tween_property(tela, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func():
		giro.kill()
		_viajando = false
		tela.queue_free()
		camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bloqueado = false
		_atualizar_hud())


func abrir_oficina(foco := "") -> void:
	if bloqueado:
		return
	var t := TelaOficina.new()
	t.jogador = jogador
	if foco != "":
		t.sel = foco  # já abre com a ficha deste nó (ex.: a próxima casa)
	t.mudou.connect(func():
		_aplicar_espiritos()
		_autosalvar())
	_abrir_modal(t)


## Ofícios da casa: Cozinha, Forja e Jardim (abre na aba pedida, ou na primeira aberta).
func abrir_oficios(aba := "") -> void:
	if bloqueado:
		return
	var t := TelaOficios.new()
	t.jogador = jogador
	if aba == "":
		aba = "jardim" if Oficios.avisos(jogador, int(Time.get_unix_time_from_system())) > 0 else "cozinha"
		for o in Oficios.TODOS:
			if Oficios.aberto(jogador, aba):
				break
			aba = o
	t.aba_atual = aba
	t.mudou.connect(func():
		_aplicar_espiritos()  # o prato pode mexer na chance de cintilante
		_atualizar_efeitos_hud()
		_atualizar_prontas()
		_autosalvar())
	t.abrir_mural.connect(func(no_id):
		_fechar_modal(t)
		abrir_oficina(no_id))
	t.abrir_armadura.connect(func():
		_fechar_modal(t)
		abrir_armadura())
	_abrir_modal(t)


func _aplicar_espiritos() -> void:
	Mistico.mult_cintilante = (1.0 + Espiritos.bonus(jogador, "cintilante")) * Oficina.mult_cintilante(jogador)
	Captura.bonus_excelente = Oficina.bonus_excelente(jogador)


func abrir_trajes(msg := "", erro := false) -> void:
	if bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(40, 24)
	p.size = Vector2(1200, 630)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 18))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Tema.label("Trajes · Ateliê Arcano", 28, Tema.OURO, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	topo.add_child(Tema.label("Aço Negro: %s" % Rotina.milhar(jogador.inventario.aco_negro), 19, Tema.OURO))
	v.add_child(Tema.label(msg if msg != "" else "Clique para vestir. Os trajes da loja custam Aço Negro; os de festa e do Torneio vêm como prêmio.", 15,
		(Tema.RUIM if erro else Tema.BOM) if msg != "" else Tema.TEXTO_SUAVE))
	var efs := TorreSemFim.efeitos(jogador)
	if AuraMago.grau(jogador) > 0:
		efs.append({"id": "reliquias", "nome": "Aura do mago %d de 3" % AuraMago.grau(jogador), "ligado": AuraMago.ligada(jogador)})
	if not Asas.minhas(jogador).is_empty():
		efs.append({"id": "asas", "nome": Asas.nome(Asas.em_uso(jogador)) if Asas.em_uso(jogador) != "" else "Asas", "ligado": Asas.em_uso(jogador) != ""})
	if not efs.is_empty():  # marcos do nível 55 e 70 e aura das relíquias: liga e desliga
		var le := HBoxContainer.new()
		le.add_theme_constant_override("separation", 10)
		le.add_child(Tema.label("Efeitos do mago:", 16, Tema.OURO, true))
		for ef in efs:
			var be := Tema.botao("%s: %s" % [ef.nome, "ligado" if ef.ligado else "desligado"], func():
				if ef.id == "asas":
					Asas.trocar(jogador)
				elif ef.id == "reliquias":
					jogador.mundo["aura_reliquias"] = not AuraMago.ligada(jogador)
				else:
					TorreSemFim.alternar(jogador, ef.id)
				jogador.salvar()
				_fechar_modal(raiz)
				abrir_trajes())
			be.add_theme_font_size_override("font_size", 14)
			le.add_child(be)
		v.add_child(le)
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(1150, 520 if efs.is_empty() else 472)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 10)
	rol.add_child(lista)
	var refazer := func(m: String, e: bool):
		_fechar_modal(raiz)
		abrir_trajes(m, e)
	var cats: Dictionary = {"basicos": "Básicos", "mago": "Trajes de mago", "armaduras": "Armaduras", "bichos": "Fantasias de bicho", "festa": "Festas, Torneio e marcos"}
	for tid in Dados.trajes:  # categoria nova nunca fica escondida
		if not cats.has(String(Dados.trajes[tid].categoria)):
			cats[String(Dados.trajes[tid].categoria)] = String(Dados.trajes[tid].categoria).capitalize()
	for cat in cats:
		if not Dados.trajes.keys().any(func(t2): return String(Dados.trajes[t2].categoria) == cat and Jogador.traje_tem_arte(t2, jogador.genero)):
			continue  # categoria em que nenhum traje tem desenho ainda
		lista.add_child(Tema.label(cats[cat], 20, Tema.OURO, true))
		var g := GridContainer.new()
		g.columns = 6
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		lista.add_child(g)
		for tid in Dados.trajes:
			var td: Dictionary = Dados.trajes[tid]
			if String(td.categoria) != cat:
				continue
			if not Jogador.traje_tem_arte(tid, jogador.genero):
				continue  # traje sem desenho aprovado não aparece na loja
			g.add_child(_cartao_traje(tid, td, refazer))
	_abrir_modal(raiz)


func _cartao_traje(tid: String, td: Dictionary, refazer: Callable) -> Control:
	var c := PanelContainer.new()
	var vestido: bool = jogador.traje == tid
	c.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 12, Tema.OURO if vestido else Tema.BORDA, 3 if vestido else 1, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	c.add_child(v)
	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(150, 150)
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var folha := jogador.uniforme_mapa() if tid == "aprendiz" else "traje_%s_%s" % [tid, jogador.genero]
	var tex := Pele.textura(ARTE + folha + ".png", jogador.tom_pele)
	if tex:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, 0, tex.get_width() / 3.0, tex.get_height() / 4.0)
		img.texture = at
	v.add_child(img)
	var nome := Tema.label(String(td.nome), 14, Tema.TEXTO)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.custom_minimum_size = Vector2(150, 40)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	var preco := int(td.preco)
	var b: Button
	if vestido:
		b = Tema.botao("Vestindo", func(): pass)
		b.disabled = true
	elif jogador.possui_traje(tid):
		b = Tema.botao("Vestir", func():
			var e := jogador.vestir_traje(tid)
			jogador.salvar()
			refazer.call(e if e != "" else "Você vestiu: %s." % td.nome, e != ""))
	elif preco < 0:
		b = Tema.botao(("Marco do mago" if tid.begins_with("marco_") else "Prêmio de festa") if td.has("origem") else "Recompensa de raid", func(): pass)
		b.tooltip_text = String(td.get("origem", ""))
		b.disabled = true
	else:
		b = Tema.botao("Comprar · %s Aço" % Rotina.milhar(preco), func():
			var e := jogador.comprar_traje(tid)
			if e == "":
				jogador.vestir_traje(tid)
				jogador.salvar()
			refazer.call(e if e != "" else "Comprado e vestido: %s!" % td.nome, e != ""))
	b.add_theme_font_size_override("font_size", 13)
	v.add_child(b)
	return c


func abrir_deck(msg := "", foco := "") -> void:
	if bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(40, 24)
	p.size = Vector2(1200, 630)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 18))
	raiz.add_child(p)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 18)
	p.add_child(lados)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lados.add_child(v)
	# à direita, a carta sob o mouse em tamanho de ler (no toque: a última tocada)
	var lado := PanelContainer.new()
	lado.custom_minimum_size = Vector2(290, 0)
	lado.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 14, Tema.BORDA, 1, 10))
	lados.add_child(lado)
	var ver := VBoxContainer.new()
	ver.add_theme_constant_override("separation", 4)
	lado.add_child(ver)
	var mostrar := func(id: String):
		for c in ver.get_children():
			c.queue_free()
		var cd: Dictionary = Dados.cartas[id]
		var sup := CenterContainer.new()
		var cv := CartaVisual.new()
		cv.custom_minimum_size = Vector2(230, 345)
		cv.so_arte = true
		cv.carta_id = id
		sup.add_child(cv)
		ver.add_child(sup)
		var n := Tema.label(String(cd.nome), 20, Tema.OURO, true)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ver.add_child(n)
		var r := Tema.label("%s  ·  %d de mana" % [String(CartaVisual.NOME_RARIDADE.get(cd.get("raridade", "comum"), cd.get("raridade", "comum"))).capitalize(), int(cd.custo)], 14, CartaVisual.COR_RARIDADE.get(String(cd.get("raridade", "comum")), Tema.TEXTO))
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ver.add_child(r)
		var tx := Tema.label(String(cd.texto), 16)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.add_theme_constant_override("line_spacing", -1)
		ver.add_child(tx)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Tema.label("Montar deck", 28, Tema.OURO, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	topo.add_child(Tema.label("%s: até %d cartas  ·  mínimo %d" % [jogador.classe().get("nome", ""), jogador.deck_max(), Jogador.DECK_MIN], 16, Tema.TEXTO_SUAVE))
	var aviso := Tema.label(msg if msg != "" else "Clique numa carta do deck para tirar e numa da coleção para pôr. A estrela marca as 12 que vão às ligas de 1.000 e 2.000.", 15,
		Tema.RUIM if msg != "" else Tema.TEXTO_SUAVE)
	v.add_child(aviso)
	var refazer := func(m: String, id: String):
		_fechar_modal(raiz)
		abrir_deck(m, id)
	# deck atual
	v.add_child(Tema.label("Seu deck  %d / %d" % [jogador.deck.size(), jogador.deck_max()], 18, Tema.OURO, true))
	var ids_deck: Array = []
	for c in jogador.deck:
		if not c in ids_deck:
			ids_deck.append(c)
	var na_liga := jogador.deck_liga()
	v.add_child(_fileira_cartas(ids_deck, func(id): return jogador.deck.count(id), func(id):
		refazer.call(jogador.tirar_do_deck(id), id), mostrar, na_liga, func(id):
			jogador.marcar_liga(id)
			refazer.call("", id)))
	# coleção (cópias fora do deck)
	var livres: Array = []
	var todas: Array = jogador.inventario.cartas.keys()
	todas.sort()
	for c in todas:
		if jogador.cartas_livres(c) > 0:
			livres.append(c)
	v.add_child(Tema.label("Coleção (fora do deck)", 18, Tema.OURO, true))
	if livres.is_empty():
		v.add_child(Tema.label("Todas as suas cartas já estão no deck. Ganhe mais em missões, escolas, envelopes e chefes.", 15, Tema.TEXTO_SUAVE))
	else:
		v.add_child(_fileira_cartas(livres, func(id): return jogador.cartas_livres(id), func(id):
			refazer.call(jogador.por_no_deck(id), id), mostrar))
	if foco != "" or not ids_deck.is_empty():
		mostrar.call(foco if foco != "" else String(ids_deck[0]))
	_abrir_modal(raiz)


## Fileira rolável de cartas clicáveis: a quantidade em cima da carta e o nome inteiro embaixo.
func _fileira_cartas(ids: Array, qtd: Callable, ao_clicar: Callable, ao_olhar: Callable, na_liga: Array = [], ao_marcar := Callable()) -> Control:
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, 214)
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	rol.add_child(h)
	for id in ids:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		h.add_child(col)
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 165)
		b.flat = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var cd: Dictionary = Dados.cartas[id]
		var cv := CartaVisual.new()
		cv.size = Vector2(110, 165)
		cv.carta_id = id
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cv)
		b.pressed.connect(func(): ao_clicar.call(id))
		b.mouse_entered.connect(func(): ao_olhar.call(id))
		b.focus_entered.connect(func(): ao_olhar.call(id))
		col.add_child(b)
		var n := int(qtd.call(id))
		if n > 1:
			var l := Tema.label("×%d" % n, 18, Tema.OURO, true)
			l.position = Vector2(12, 126)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
		if ao_marcar.is_valid():
			var e := Button.new()
			e.name = "Liga"
			e.text = "★" if id in na_liga else "☆"
			e.tooltip_text = "Vai para as ligas de 1.000 e 2.000" if id in na_liga else "Marcar para as ligas de 1.000 e 2.000"
			e.position = Vector2(66, 4)
			e.size = Vector2(40, 40)
			e.add_theme_font_size_override("font_size", 20)
			e.add_theme_color_override("font_color", Tema.OURO if id in na_liga else Tema.TEXTO)
			e.add_theme_stylebox_override("normal", Tema.caixa(Color(0.05, 0.03, 0.12, 0.85), 20, Tema.OURO, 1, 0))
			e.pressed.connect(func(): ao_marcar.call(id))
			b.add_child(e)
		var nome := Tema.label(String(cd.nome), 13)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.custom_minimum_size = Vector2(110, 34)
		nome.max_lines_visible = 2
		nome.add_theme_constant_override("line_spacing", -4)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nome)
	return rol


func abrir_mochila(item := "") -> void:
	if bloqueado:
		return
	var cena := TelaMochila.new()
	cena.abrir_em = item
	cena.jogador = jogador
	cena.mundo = self
	_abrir_modal(cena)


## O balcão da loja aberta (mapa.loja) e, nas praças, o que os Ofícios pedem. `extra`: grupos a mais ([título, [ofertas]]).
func abrir_loja(titulo := "Mercado da Praça", extra: Array = []) -> void:
	var grupos := [["", Mercado.ofertas(jogador, mapa.loja)]] + extra
	if mapa.loja.has("selo_cobre"):  # todo mercado tem a banca, no alto da lista
		grupos[0][0] = "Selos e poções"
		grupos.push_front(["Banca de Frutas", Mercado.banca(Sobras.total(jogador) >= int(Sobras.PRECOS.pitanga_dourada), jogador), "banca"])
	grupos.append(["Para os Ofícios da casa", Mercado.feira(jogador, mapa.id)])
	abrir_balcao(titulo, grupos)


func abrir_balcao(titulo: String, grupos: Array, sub := "") -> void:
	if bloqueado:
		return
	var t := TelaMercado.new()
	t.jogador = jogador
	t.mundo = self
	t.titulo = titulo
	t.sub = sub
	t.grupos = grupos
	_abrir_modal(t)


## Fecha o que estiver aberto e abre a Mochila já na ficha deste item.
func mochila_em(id: String) -> void:
	for c in camada_modal.get_children():
		if not c.is_queued_for_deletion():
			_fechar_modal(c)
	abrir_mochila(id)


# ================================================================ viagem entre reinos

## Destinos do Portão dos Reinos: o Reino de Ozne e os 7 reinos na ordem da campanha.
func _destinos_viagem() -> Array:
	var r := [{"id": "reino_inicial", "tema": "", "nome": "Reino de Ozne", "sub": "Cidade de Ozne · Academia Arcana", "nivel": 1, "aberto": true}]
	var ordem: Array = Campanha.ordem_reinos(jogador.elemento_inicial) if Dados.reinos.nemesis.has(jogador.elemento_inicial) else Dados.reinos.reinos.keys()
	var niveis: Array = Dados.reinos.get("viagem", {}).get("niveis", [1, 3, 7, 12, 18, 25, 33])
	for i in ordem.size():
		var tema: String = ordem[i]
		var info: Dictionary = Dados.reinos.reinos[tema]
		var nv := int(niveis[mini(i, niveis.size() - 1)])
		var aberto := jogador.nivel >= nv or i <= jogador.reinos_conquistados.size()
		r.append({"id": "reino_" + tema, "tema": tema, "nome": info.nome, "nivel": nv, "aberto": aberto, "etapa": i + 1,
			"sub": "%s · %s" % [Dados.nome_elemento(tema), info.get("escola", "")]})
	return r


func abrir_viagem(tapete := false) -> void:
	if bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.01, 0.06, 0.82)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(14, 14)  # 4 cartões de 293 px: a janela ocupa a largura toda sem passar da borda
	p.size = Vector2(1252, 636)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 18))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Tema.label("Tapete Voador" if tapete else "Portão dos Reinos", 30, Tema.OURO, true))
	v.add_child(Tema.label(("O tapete se desenrola e flutua." if tapete else "As runas se acendem.") + " Escolha para onde viajar. Os lugares abrem conforme você sobe de nível.", 15, Tema.TEXTO_SUAVE))
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	v.add_child(grade)
	for d in _destinos_viagem():
		d["tapete"] = tapete
		grade.add_child(_cartao_destino(d, raiz))
	v.add_child(_faixa_ermo(tapete, raiz))
	_abrir_modal(raiz)


func destino_ermo() -> Dictionary:
	return {"id": Ermo.MAPA, "tema": "ermo", "nome": "Ermo de Umbra", "nivel": int(Ermo.cfg().nivel), "aberto": Ermo.aberto(jogador),
		"sub": "Lendárias, dragões e fantasmas numa noite que não acaba"}


## O Ermo não é um reino: fica fora da grade, numa faixa larga embaixo dos oito cartões.
func _faixa_ermo(tapete: bool, raiz: Control) -> Control:
	var d := destino_ermo()
	d["tapete"] = tapete
	var cor := _cor_destino("ermo") if d.aberto else Color(0.3, 0.28, 0.4)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 92)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16), 12, cor, 2, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(269, 76)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.texture = _imagem_reino("ermo")
	if not d.aberto:
		img.modulate = Color(0.32, 0.3, 0.42)
	h.add_child(img)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(t)
	t.add_child(Tema.label(d.nome, 22, cor.lightened(0.3) if d.aberto else Tema.TEXTO_SUAVE, true))
	t.add_child(Tema.label(d.sub, 15, Tema.TEXTO_SUAVE))
	if mapa.id == Ermo.MAPA:
		h.add_child(Tema.label("Você está aqui", 16, Tema.BOM))
	elif d.aberto:
		var b := Tema.botao("Viajar", func(): _fechar_modal(raiz); _viajar(d), true)
		b.name = "viajar_ermo"
		b.custom_minimum_size = Vector2(269, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	else:
		h.add_child(Tema.label("Abre no nível %d de mago" % d.nivel, 16, Tema.RUIM))
	return p


func _cor_destino(tema: String) -> Color:
	return Tema.cor_elemento("fantasma" if tema == "ermo" else tema) if tema != "" else Tema.OURO


func _cartao_destino(d: Dictionary, raiz: Control) -> Control:
	var aqui: bool = mapa.id == d.id
	var cor := _cor_destino(d.tema)
	var cartao := PanelContainer.new()
	cartao.custom_minimum_size = Vector2(285, 196)
	cartao.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16), 12, cor if d.aberto else Color(0.3, 0.28, 0.4), 2, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	cartao.add_child(v)
	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(269, 92)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.texture = _imagem_reino(d.tema)
	if not d.aberto:
		img.modulate = Color(0.32, 0.3, 0.42)
	v.add_child(img)
	var titulo := Tema.label(("%d. " % d.etapa if d.has("etapa") else "") + String(d.nome), 18, cor.lightened(0.3) if d.aberto else Tema.TEXTO_SUAVE, true)
	v.add_child(titulo)
	var sub := Tema.label(d.sub, 13, Tema.TEXTO_SUAVE)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(269, 0)
	v.add_child(sub)
	var caca := not aqui and guilda_ui.destino() == String(d.id)
	if caca:
		cartao.add_theme_stylebox_override("panel", Tema.caixa(Color(0.2, 0.08, 0.1), 12, GuildaUI.COR, 4, 8))
		sub.text = "Seu Procurado está aqui"
		sub.add_theme_color_override("font_color", GuildaUI.COR)
	if aqui:
		v.add_child(Tema.label("Você está aqui", 15, Tema.BOM))
	elif d.aberto:
		v.add_child(Tema.botao("Viajar", func(): _fechar_modal(raiz); _viajar(d), true))
	else:
		v.add_child(Tema.label("Abre no nível %d de mago" % d.nivel, 15, Tema.RUIM))
	return cartao


func _imagem_reino(tema: String) -> Texture2D:
	for nome in ["vista_" + tema, "cidade_" + tema, tema + "_conceito"] if tema != "" else []:
		var arq := "res://arte/reinos/%s.png" % nome
		if ResourceLoader.exists(arq):
			return load(arq)
	return load("res://arte/batalha/inicial.png") if ResourceLoader.exists("res://arte/batalha/inicial.png") else null


## Tela de chegada: a vista 3D do reino, o nome e a escola; depois entra no mapa.
var _viajando := false  # a tela do reino está na frente: conversa nova espera ela sumir


func _viajar(d: Dictionary) -> void:
	_viajando = true
	Som.efeito("viagem")
	var onde: Vector2i = d.get("onde", Vector2i(-1, -1))
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.modulate.a = 0.0
	camada_modal.add_child(tela)
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(preto)
	var img := TextureRect.new()
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.texture = _imagem_reino(d.tema)
	img.pivot_offset = Vector2(640, 360)
	tela.add_child(img)
	var faixa := ColorRect.new()
	faixa.color = Color(0, 0, 0, 0.62)
	faixa.position = Vector2(0, 540)
	faixa.size = Vector2(1280, 180)
	tela.add_child(faixa)
	var cor := _cor_destino(d.tema)
	var nome := Tema.label(d.nome, 46, cor.lightened(0.35), true)
	nome.position = Vector2(60, 560)
	tela.add_child(nome)
	var sub := Tema.label(d.sub, 20, Tema.TEXTO)
	sub.position = Vector2(64, 630)
	tela.add_child(sub)
	if d.get("tapete", false):
		_voo_do_tapete(tela)
	var tw := create_tween()
	tw.tween_property(tela, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(img, "scale", Vector2(1.06, 1.06), 3.4).from(Vector2.ONE)
	tw.tween_interval(2.0)
	tw.tween_callback(func():
		_entrar_mapa(d.id, onde, onde == Vector2i(-1, -1))
		jogador.diario["viagens"] = int(jogador.diario.get("viagens", 0)) + 1
		salvar())
	tw.tween_property(tela, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func():
		_viajando = false
		tela.queue_free()
		camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bloqueado = false
		_atualizar_hud())


## O mago atravessa a vista do reino em cima do Tapete Voador.
func _voo_do_tapete(tela: Control) -> void:
	var voo := Control.new()
	voo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	voo.position = Vector2(-260, 330)
	tela.add_child(voo)
	var tapete: Texture2D = load(ARTE + "obj_int_casa_tapete_voador.png")
	var folha := Pele.textura(ARTE + jogador.sprite_mapa() + ".png", jogador.tom_pele)
	var q := Vector2(folha.get_width() / 3.0, folha.get_height() / 4.0)
	var ini := Time.get_ticks_msec()
	voo.draw.connect(func():
		var t := (Time.get_ticks_msec() - ini) / 1000.0
		var o := Vector2(0, sin(t * 3.1) * 14.0)
		for k in 9:  # rastro de brilho
			var f := fposmod(t * 0.9 + k * 0.111, 1.0)
			voo.draw_circle(o + Vector2(-60 - 190 * f, 20 + sin(k * 2.3 + t * 4.0) * 16.0), 5.0 * (1.0 - f) + 1.0, Color(1, 0.88, 0.5, 1.0 - f))
		var tam := Vector2(tapete.get_size()) * 5.0
		voo.draw_texture_rect(tapete, Rect2(o - tam / 2.0, tam), false)
		var tm := q * (5.0 * 24.0 / q.x)
		voo.draw_texture_rect_region(folha, Rect2(o + Vector2(-tm.x / 2.0, -tm.y + 6), tm), Rect2(Vector2(0, q.y * 2), q)))
	var tw := voo.create_tween().set_parallel()
	tw.tween_property(voo, "position:x", 1540.0, 3.3)
	tw.tween_property(voo, "position:y", 210.0, 3.3).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(_x): voo.queue_redraw(), 0.0, 1.0, 3.3)


func _painel_texto(titulo: String, linhas: Array) -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(240, 80)
	p.size = Vector2(800, 560)
	raiz.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Tema.label(titulo, 28, Tema.OURO, true))
	var l := Tema.label("\n".join(linhas), 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(760, 0)
	v.add_child(l)
	return raiz


func _shortcut_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE and is_instance_valid(_grupo_aberto):
		_fechar_grupo()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		for c in camada_modal.get_children():
			if c.has_method("fechar_aba") and c.fechar_aba():  # a aba aberta dentro da tela fecha primeiro
				get_viewport().set_input_as_handled()
				return
			if c.has_method("_atual") or c.get_child_count() > 0 and c.get_child(0) is ColorRect:
				_fechar_modal(c)
				return


## Rotina dos moradores (M2): anda até a última parada, espera, volta e espera de novo.
func _pos_vaivem(ps: Dictionary, i: int, dt: float) -> Vector2:
	var pts: Array = ps.pontos
	var compr := 0.0
	for k in pts.size() - 1:
		compr += Vector2(pts[k][0], pts[k][1]).distance_to(Vector2(pts[k + 1][0], pts[k + 1][1]))
	var vel := 1.3
	var pausa := float(ps.get("pausa", 2.0))
	var ida := compr / vel
	var ciclo := 2.0 * (ida + pausa)
	var t := fmod(_t + dt + i * 5.3, ciclo)
	var d := 0.0
	if t < pausa:
		d = 0.0
	elif t < pausa + ida:
		d = (t - pausa) * vel
	elif t < 2.0 * pausa + ida:
		d = compr
	else:
		d = compr - (t - 2.0 * pausa - ida) * vel
	for k in pts.size() - 1:
		var a := Vector2(pts[k][0], pts[k][1])
		var b := Vector2(pts[k + 1][0], pts[k + 1][1])
		var l := a.distance_to(b)
		if d <= l:
			return a.lerp(b, d / maxf(0.001, l))
		d -= l
	return Vector2(pts[-1][0], pts[-1][1])


## Moradores parados: pedido (M2), falas fixas ou sorteadas pelo papel.
func _falar_npc(c: Vector2i) -> void:
	var n: Dictionary = mapa.npcs.get(_k(c), {})
	if await cronica_ui.falar_com(String(n.get("nome", ""))):
		return
	if n.has("pedido") and not Missoes.def(String(n.pedido)).is_empty():
		await _falar_pedido(n)
		return
	if (n.get("falas", []) as Array).is_empty() and not n.has("papel"):
		_dialogo(["..."])
		return
	falas_ui.calar()
	await _dialogo(Falas.conversar(jogador, mapa, n, _k(c), rng))
	_depois_da_conversa()


## Conhecer gente conta para as conquistas e vai para o save.
func _depois_da_conversa() -> void:
	var n := Falas.conhecidos(jogador)
	if n != _conhecidos_salvos:
		_conhecidos_salvos = n
		_autosalvar()


## Pequenos pedidos dos moradores: usa o sistema de missões (giver = o morador).
func _falar_pedido(n: Dictionary) -> void:
	var id := String(n.pedido)
	var d := Missoes.def(id)
	var nome := String(n.get("nome", "Morador"))
	if not jogador.missoes.has(id):
		Missoes.iniciar(jogador, id)
		await _dialogo(["%s: \"%s\"" % [nome, String(d.get("fala", d.texto))], "Novo pedido: %s. %s" % [d.titulo, d.texto]])
	elif String(jogador.missoes[id].estado) == "pronta":
		var rec := Missoes.entregar(jogador, id)
		Som.jingle("conquista_jingle")
		await _dialogo(["%s: \"%s\"" % [nome, String(d.get("agradece", "Muito obrigado, aprendiz!"))], "Recompensa: " + rec])
		_autosalvar()
	elif String(jogador.missoes[id].estado) == "ativa":
		await _dialogo(["%s: \"Ainda conto com você: %s\"" % [nome, String(d.texto).to_lower()],
			"Progresso: %d / %d" % [int(jogador.missoes[id].progresso), int(d.objetivo.quantidade)]])
	else:
		await _dialogo(Falas.conversar(jogador, mapa, n, nome, rng))
		_depois_da_conversa()
	_atualizar_hud()


# ================================================================ desenho

func _desenhar_mundo() -> void:
	var c := mundo_cv
	var area := Rect2(camera - Vector2(T, T) * 2, size + Vector2(T, T) * 8)
	# chão (2 quadros para a água)
	var q := int(_t * 1.6) % 2
	c.draw_texture_rect(_chao[q], Rect2(-camera, Vector2(mapa.largura, mapa.altura) * T), false)
	if _agua_viva:
		var tq := Vector2(mapa.largura, mapa.altura) * 16.0
		var qa := int(_t * 2.6) % 4
		c.draw_texture_rect_region(_agua_viva, Rect2(-camera, tq * ESC), Rect2(Vector2(qa % 2, qa / 2) * tq, tq))
	if festa_ui.chao_neve:
		c.draw_texture_rect(festa_ui.chao_neve, Rect2(-camera, Vector2(mapa.largura, mapa.altura) * T), false)
	# decalques no chão (tapete, capacho)
	for o in _objetos:
		if o.chao:
			c.draw_texture_rect(o.tex, Rect2(o.rect.position - camera, o.rect.size), false)
	_desenhar_sombras(c, area)
	if not mapa.exterior:
		_desenhar_portas_nomeadas(c)
	# lista de desenho ordenada por profundidade
	var lista: Array = []
	for o in _objetos:
		if o.chao or not area.intersects(o.rect):
			continue
		lista.append(o)
	lista.append({"y": (pos_vis.y + 1) * T - 0.5, "tipo": "@"})
	lista.append_array(festa_ui.lista())
	lista.append_array(semana_ui.lista())
	lista.append_array(cronica_ui.lista())
	lista.append_array(ginasios_ui.lista())
	lista.append_array(rua_ui.lista())
	lista.append_array(invasao_ui.lista())
	lista.append_array(cerco_ui.lista())
	lista.append_array(baus_ui.lista())
	lista.append_array(andarilhos_ui.lista())
	for k in mapa.npcs:
		var p: PackedStringArray = String(k).split(",")
		var cel := Vector2i(int(p[0]), int(p[1]))
		lista.append({"y": (cel.y + 1) * T - 1.0, "tipo": "N", "cel": cel})
	for oz in mapa.encontrar("O"):
		lista.append({"y": (oz.y + 1) * T - 1.0, "tipo": "O", "cel": oz})
	for i in mapa.passeios.size():  # alunos andando entre pontos fixos (só enfeite: não bloqueiam)
		var pv := _pos_passeio(mapa.passeios[i], i)
		lista.append({"y": (pv.y + 1) * T - 1.0, "tipo": "passeio", "p": pv, "i": i})
	for k in pedras:
		var p2: PackedStringArray = String(k).split(",")
		var cel2 := Vector2i(int(p2[0]), int(p2[1]))
		lista.append({"y": (cel2.y + 1) * T - 2.0, "tipo": "pedra", "cel": cel2})
	for b in mapa.encontrar("b"):
		lista.append({"y": (b.y + 1) * T - 2.0, "tipo": "arbusto", "cel": b})
	for tt in mapa.encontrar("@"):
		lista.append({"y": (tt.y + 1) * T - 2.0, "tipo": "totem", "cel": tt})
	if casa_ui and companheiro and _comp_vis != Vector2.INF and not casa_ui.mora_aqui(companheiro.uid) and montarias_ui.mistico() == null:
		lista.append({"y": (_comp_vis.y + 1) * T - 0.7, "tipo": "seguidor"})
	if casa_ui and casa_ui.comp_pos.x >= 0:
		lista.append({"y": (casa_ui.comp_pos.y + 1) * T - 1.5, "tipo": "comp_casa"})
	if casa_ui and casa_ui.pet_pos.x >= 0:
		lista.append({"y": (casa_ui.pet_pos.y + 1) * T - 1.4, "tipo": "pet_casa"})
	lista.sort_custom(func(a, b): return a.y < b.y)
	for o in lista:
		match o.tipo:
			"@":
				torre_ui.no_chao(c)
				if absf(_t - _aura_t) > 0.5:  # procurar a relíquia mais forte a cada quadro pesaria
					_aura_t = _t
					_aura_grau = AuraMago.grau(jogador) if AuraMago.ligada(jogador) else 0
					_aura_cor = AuraMago.cor(jogador)
				AuraMago.desenhar(c, pos_vis * T - camera + Vector2(T * 0.5, T - 6), _aura_grau, _aura_cor, _t)
				_desenhar_jogador(c)
			"festa":
				festa_ui.desenhar(c, o)
			"semana":
				semana_ui.desenhar(c, o)
			"cron":
				cronica_ui.desenhar(c, o)
			"torre":
				ginasios_ui.desenhar(c, o)
			"rua":
				rua_ui.desenhar(c, o)
			"bot":
				andarilhos_ui.desenhar(c, o)
			"ouro":
				invasao_ui.desenhar(c, o)
			"cerco":
				cerco_ui.desenhar(c, o)
			"bau":
				baus_ui.desenhar(c, o)
			"seguidor":
				casa_ui.desenhar_seguidor(c, companheiro, _comp_vis, _comp_olha, pos_vis.distance_to(Vector2(pos)) > 0.02)
				_desenhar_fragmento(c, (_comp_vis + Vector2(0.5, 0.9)) * T - camera - Vector2(0, CasaUI.altura_na_casa(companheiro)))
			"comp_casa":
				casa_ui.desenhar_companheiro(c)
			"pet_casa":
				casa_ui.desenhar_pet(c)
			"N":
				var n: Dictionary = mapa.npcs.get(_k(o.cel), {})
				_desenhar_pessoa(c, String(n.get("sprite", "aldeao_0")), Vector2(o.cel), _olhar_npc(o.cel, int(n.get("olha", -1))), 0, false,
					Vector2.ZERO, _respiro(o.cel))
				cronica_ui.desenhar_marca(c, String(n.get("nome", "")), Vector2(o.cel))
			"O":
				_desenhar_pessoa(c, "ozne", Vector2(o.cel), 0, 0, false, Vector2.ZERO, _respiro(o.cel))
				var topo := Vector2(o.cel) * T - camera + Vector2(T / 2.0, -T * 0.55 + sin(_t * 3) * 3)
				if _missao_pronta() or cronica_ui.marca("Ozne") != "":
					_balao(c, topo, "!")
			"passeio":
				var ps: Dictionary = mapa.passeios[o.i]
				var vel := _pos_passeio(ps, o.i) - _pos_passeio(ps, o.i, -0.05)
				var parado := vel.length() < 0.001
				var lin := 0 if parado or vel.y > 0.001 else (3 if vel.y < -0.001 else (2 if vel.x > 0 else 1))
				# as folhas dos moradores têm uma pose por direção: um leve sobe e desce no passo dá vida
				var pulo := 0.0 if parado else absf(sin(_t * 11.0 + o.i)) * 0.06
				_desenhar_pessoa(c, String(ps.sprite), o.p - Vector2(0, pulo), lin, 0 if parado else int(_t * 6.0) % 3, false)
				cronica_ui.desenhar_marca(c, String(ps.get("nome", "")), o.p)
			"pedra":
				_desenhar_pedra(c, o.cel)
			"arbusto":
				var pronto := float(jogador.mundo.arbustos.get(_ks(o.cel), 0)) <= Time.get_unix_time_from_system()
				_desenhar_sprite_cel(c, "arbusto" if pronto else "arbusto_vazio", o.cel)
			"totem":
				_desenhar_totem(c, o.cel)
			_:
				if o.tipo in "TPY":
					# copas balançam levemente com o vento
					var sway := sin(_t * 1.3 + o.cel.x * 0.7) * 0.8
					c.draw_texture_rect(o.tex, Rect2(o.rect.position - camera + Vector2(sway, 0), o.rect.size), false)
				elif o.get("espelho", false):
					c.draw_texture_rect(o.tex, Rect2(o.rect.position - camera + Vector2(o.rect.size.x, 0), Vector2(-o.rect.size.x, o.rect.size.y)), false)
				else:
					c.draw_texture_rect(o.tex, Rect2(o.rect.position - camera, o.rect.size), false)
					if o.has("fonte") and not Config.qualidade_baixa():
						_agua_da_fonte(c, o.rect.position - camera)
				if o.tipo == "m" and casa_ui and Casa.eh_casa(mapa.id):
					casa_ui.moveis.sobre(c, o)
	if casa_ui:
		casa_ui.desenhar(c)
	# grama alta por cima dos pés do jogador
	if mapa.exterior and mapa.tile(pos) == "\"" and pos_vis.distance_to(Vector2(pos)) < 0.5:
		var frente := _textura("grama_alta_frente_" + mapa.tema) if mapa.tema != "" else null
		if frente == null:
			frente = _textura("grama_alta_frente")
		if frente:
			c.draw_texture_rect(frente, Rect2(Vector2(pos) * T - camera, Vector2(T, T)), false)
	if mapa.exterior:
		_desenhar_nomes_lugares(c)
	falas_ui.desenhar(c)
	# alvo do clique
	if not caminho.is_empty():
		var fim: Vector2i = caminho[-1]
		c.draw_arc(Vector2(fim) * T + Vector2(T, T) / 2 - camera, 12 + sin(_t * 6) * 2, 0, TAU, 24, Color(1, 1, 1, 0.75), 3)


## Posição de um aluno que passeia: anda em volta dos pontos, devagar, sem parar.
## Respiração de quem está parado: o corpo sobe e desce um pouquinho, cada um no seu ritmo.
func _respiro(cel: Vector2i) -> Vector2:
	return Vector2(1.0, 1.0 + 0.03 * maxf(0.0, sin(_t * 2.1 + cel.x * 1.7 + cel.y * 0.9)))


## Índice do morador em rotina que está na célula c (para conversar), ou -1.
func _passeio_em(c: Vector2i) -> int:
	for i in mapa.passeios.size():
		if Vector2i(_pos_passeio(mapa.passeios[i], i).round()) == c:
			return i
	return -1


func _pos_passeio(ps: Dictionary, i: int, dt := 0.0) -> Vector2:
	var pts: Array = ps.pontos
	if ps.get("vaivem", false) and pts.size() >= 2:
		return _pos_vaivem(ps, i, dt)
	if pts.size() < 2:
		return Vector2(pts[0][0], pts[0][1]) if pts.size() == 1 else Vector2.ZERO
	var compr := 0.0
	var trechos: Array = []
	for k in pts.size():
		var a := Vector2(pts[k][0], pts[k][1])
		var b := Vector2(pts[(k + 1) % pts.size()][0], pts[(k + 1) % pts.size()][1])
		trechos.append([a, b, a.distance_to(b)])
		compr += a.distance_to(b)
	var d := fmod((_t + dt) * 1.6 + i * 7.0, compr)
	for tr in trechos:
		if d <= tr[2]:
			return (tr[0] as Vector2).lerp(tr[1], d / maxf(0.001, tr[2]))
		d -= tr[2]
	return Vector2(pts[0][0], pts[0][1])


## Sombra dos prédios: a própria silhueta deitada para a direita (sol da esquerda) e um contato ao pé da parede.
func _desenhar_sombras(c: Control, area: Rect2) -> void:
	for o in _objetos:
		if not o.get("sombra", false) or not area.intersects(o.rect):
			continue
		var pe: Vector2 = Vector2(o.rect.position.x, o.rect.end.y) - camera
		var caixa := Rect2(0, -o.rect.size.y, o.rect.size.x, o.rect.size.y)
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.34, 0.42), pe + Vector2(0, -3)))
		c.draw_texture_rect(o.tex, caixa, false, Color(0.05, 0.02, 0.16, 0.30))
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 0.10), pe + Vector2(3, 6)))
		c.draw_texture_rect(o.tex, caixa, false, Color(0.05, 0.02, 0.16, 0.30))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Portas com nome dentro dos prédios: a porta para outra sala desenhada na parede com o nome em cima.
func _desenhar_portas_nomeadas(c: Control) -> void:
	var fonte := get_theme_default_font()
	for k in mapa.portas:
		var pt: Dictionary = mapa.portas[k]
		var rot := String(pt.get("rotulo", pt.get("nome", "")))
		if rot == "":
			continue
		var pk: PackedStringArray = String(k).split(",")
		var cel := Vector2i(int(pk[0]), int(pk[1]))
		var p := Vector2(cel) * T - camera
		if p.x < -200 or p.y < -200 or p.x > size.x + 200 or p.y > size.y + 200:
			continue
		if pt.has("rotulo"):
			# vão da porta na parede: moldura, fundo escuro e um brilho no chão
			var lateral := cel.x <= 1 or cel.x >= mapa.largura - 2
			var r := Rect2(p + Vector2(4, -T * 0.9), Vector2(T - 8, T * 1.9)) if not lateral else Rect2(p + Vector2(8, -T * 0.6), Vector2(T - 16, T * 1.6))
			c.draw_rect(r.grow(5), Color(0.25, 0.18, 0.1))
			c.draw_rect(r, Color(0.05, 0.03, 0.08))
			c.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 6), Vector2(r.size.x, 6)), Color(1, 0.85, 0.5, 0.25 + 0.1 * sin(_t * 2.0)))
		var tam := fonte.get_string_size(rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var centro := p + Vector2(T / 2.0, -T * 1.2)
		var caixa := Rect2(centro - Vector2(tam.x / 2 + 8, 12), Vector2(tam.x + 16, 22))
		c.draw_rect(caixa, Color(0.12, 0.08, 0.2, 0.88))
		c.draw_rect(caixa, Color(Tema.OURO, 0.85), false, 2.0)
		c.draw_string(fonte, caixa.position + Vector2(8, 16), rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


## Nome do lugar numa faixa acima do prédio, só quando o mago está perto (fica por cima de tudo).
func _desenhar_nomes_lugares(c: Control) -> void:
	var fonte := get_theme_default_font()
	var paineis: Array = [_hud_painel, painel_missao, semana_ui.botao if semana_ui else null, festa_ui.botao if festa_ui else null, passos_ui.botao if passos_ui else null]
	for l in lugares:
		var perto := 99.0
		for p in l.portas:
			perto = minf(perto, Vector2(p).distance_to(pos_vis))
		var a := clampf((7.0 - perto) / 2.0, 0.0, 1.0)
		if a <= 0.0:
			continue
		var tex := _textura("lugar_" + String(l.tipo))
		var tam := fonte.get_string_size(String(l.nome), HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		var larg := tam.x + (48.0 if tex else 22.0)
		var centro: Vector2 = l.centro - camera
		var caixa := Rect2(roundf(centro.x - larg / 2.0), roundf(maxf(centro.y - 26.0, 108.0)), larg, 30)
		for pn in paineis:  # não some embaixo dos painéis de cima
			if pn == null or not (pn as Control).is_visible_in_tree():
				continue
			var rp: Rect2 = (pn as Control).get_global_rect()
			if rp.intersects(caixa):
				caixa.position.y = rp.end.y + 6.0
		c.draw_rect(Rect2(caixa.position + Vector2(0, 3), caixa.size), Color(0, 0, 0, 0.35 * a))
		c.draw_rect(caixa, Color(0.10, 0.07, 0.18, 0.93 * a))
		c.draw_rect(caixa, Color(Tema.OURO, a), false, 2.0)
		if tex:
			c.draw_texture_rect(tex, Rect2(caixa.position + Vector2(8, 3), Vector2(24, 24)), false, Color(1, 1, 1, a))
		c.draw_string(fonte, caixa.position + Vector2(38 if tex else 11, 21), String(l.nome), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, a))


func _olhar_npc(cel: Vector2i, fixo := -1) -> int:
	if (cel - pos).length() <= 1.5:
		var d := pos - cel
		if absi(d.x) > absi(d.y):
			return 2 if d.x > 0 else 1
		return 0 if d.y >= 0 else 3
	if fixo >= 0:
		# sentado: olha para a frente e, de vez em quando, para o colega do lado
		var k := int(_t * 0.3 + absi(hash(cel)) % 11) % 11
		return [1, 2][absi(hash(cel)) % 2] if k == 0 else fixo
	return [0, 0, 1, 0, 2, 0][int(_t * 0.4 + absi(hash(cel)) % 7) % 6]


func _desenhar_sprite_cel(c: Control, nome: String, cel: Vector2i, mod := Color.WHITE) -> void:
	var tex := _textura(nome)
	if tex == null:
		return
	var tam := Vector2(tex.get_size()) * ESC
	if _textura(nome + "_hd") != null:  # mesma medida, com 3x mais detalhe
		tex = _textura(nome + "_hd")
	var p := Vector2(cel.x * T + (T - tam.x) / 2.0, (cel.y + 1) * T - tam.y) - camera
	c.draw_texture_rect(tex, Rect2(p, tam), false, mod)


func _desenhar_pedra(c: Control, cel: Vector2i) -> void:
	var p: PedraMineracao = pedras.get(_k(cel))
	var nome := "pedra_" + (p.tipo if p else String(PEDRA_LETRA.get(mapa.tile(cel), "branca")))
	if p and p.esgotada():
		_desenhar_sprite_cel(c, "rocha", cel, Color(0.6, 0.6, 0.68, 0.9))
		return
	var tremor := Vector2.ZERO
	if cel == minerando and _tremor_pedra > 0.0:
		tremor = Vector2(rng.randf_range(-3, 3), rng.randf_range(-1, 1)).round()
	var tex := _textura(nome)
	# a pedra perde tamanho e racha conforme as batidas acabam
	var resta := 1.0
	if p:
		resta = clampf(float(p.batidas_restantes) / maxf(1.0, float(p.dados().batidas)), 0.0, 1.0)
	var tam := (Vector2(tex.get_size()) * ESC * (0.8 + 0.2 * resta)).round()
	if _textura(nome + "_hd") != null:
		tex = _textura(nome + "_hd")
	var pp := Vector2(cel.x * T + (T - tam.x) / 2.0, (cel.y + 1) * T - tam.y) - camera + tremor
	c.draw_texture_rect(tex, Rect2(pp, tam), false)
	if resta < 0.75:
		var h := absi(hash(cel))
		var rachas := 1 + int((0.75 - resta) * 6.0)
		for k in mini(rachas, 4):
			var a := pp + tam * Vector2(0.3 + ((h >> (k * 3)) % 5) * 0.1, 0.25 + k * 0.12)
			var b := a + Vector2(((h >> (k * 2)) % 3 - 1) * 6, 8)
			c.draw_line(a, b, Color(0.12, 0.08, 0.16, 0.8), 2)
			c.draw_line(b, b + Vector2(4, 6), Color(0.12, 0.08, 0.16, 0.8), 2)
	# brilho periódico
	if fmod(_t + absi(hash(cel)) % 100 * 0.03, 2.4) < 0.2:
		var s := pp + Vector2(tam.x * 0.4, tam.y * 0.25)
		c.draw_line(s - Vector2(6, 0), s + Vector2(6, 0), Color.WHITE, 2)
		c.draw_line(s - Vector2(0, 6), s + Vector2(0, 6), Color.WHITE, 2)


func _desenhar_pessoa(c: Control, nome: String, cel_vis: Vector2, linha: int, quadro: int, sombra := true,
		desloc := Vector2.ZERO, escala := Vector2.ONE) -> void:
	var tex := _textura(nome)
	if tex == null:
		return
	var base := cel_vis * T - camera
	var s := _textura("sombra")
	if s:
		c.draw_texture_rect(s, Rect2(base + Vector2(0, T - 12), Vector2(T, 18)), false)
	# a folha tem 3 colunas x 4 linhas; o tamanho do quadro vem da própria imagem
	# (16x24 nos sprites antigos, 24x36 nos personagens processados do ChatGPT)
	var q := Vector2(tex.get_width() / 3.0, tex.get_height() / 4.0)
	var esc := roundf(24.0 * ESC / q.y)  # sempre ~72 px de altura, com pixels inteiros
	var tam := (q * esc * escala).round()
	var dest := Rect2((base + desloc + Vector2((T - tam.x) / 2.0, T - tam.y + 2)).round(), tam)
	c.draw_texture_rect_region(tex, dest, Rect2(Vector2(quadro, linha) * q, q))


func _desenhar_jogador(c: Control) -> void:
	var andando := pos_vis.distance_to(Vector2(pos)) > 0.02
	var linha := 0
	match direcao:
		Vector2i.LEFT:
			linha = 1
		Vector2i.RIGHT:
			linha = 2
		Vector2i.UP:
			linha = 3
	var quadro := (1 + _passos % 2) if andando else 0
	# a arte do protagonista muda com a fase de vida e leva o tom de pele escolhido;
	# sem a arte ainda, usa o mago provisório
	var spr := jogador.sprite_mapa()
	var chave := "%s#%d" % [spr, jogador.tom_pele]
	if not _tex.has(chave):
		_tex[chave] = Pele.textura(ARTE + spr + ".png", jogador.tom_pele)
	if montarias_ui.desenhar(c, chave if _tex[chave] else "mago", linha):
		return
	var asa := Asas.em_uso(jogador)
	if asa != "" and not _tex.has(asa):
		_tex[asa] = load(Asas.caminho(asa))
	var ombro := pos_vis * T - camera + Vector2(T / 2.0, T - 34)
	if asa != "" and linha != 3:
		AsasMago.desenhar(c, _tex[asa], ombro, linha, _t, andando)
	if minerando == Vector2i(-1, -1):
		_desenhar_pessoa(c, chave if _tex[chave] else "mago", pos_vis, linha, quadro)
		if asa != "" and linha == 3:
			AsasMago.desenhar(c, _tex[asa], ombro, linha, _t, andando)
		return
	# minerando: corpo inclina para trás ao erguer e para a frente ao bater (squash and stretch)
	var dirv := Vector2(minerando - pos).normalized()
	var fase := fmod(_progresso_batida * GOLPES_POR_BATIDA, 1.0)
	var ergue := _curva_golpe(fase)  # 1 = picareta no alto, 0 = batendo
	var incl := -dirv * ergue * 4.0 + dirv * (1.0 - ergue) * 3.0
	var esc := Vector2(1.0 - 0.04 * ergue, 1.0 + 0.05 * ergue) if ergue > 0.3 else Vector2(1.06, 0.93)
	var desenhar_picareta := func():
		_desenhar_picareta(c, dirv, ergue, fase)
	if direcao == Vector2i.UP:
		desenhar_picareta.call()  # de costas: a picareta fica atrás do corpo
	_desenhar_pessoa(c, chave if _tex[chave] else "mago", pos_vis, linha, 0, true, incl, esc)
	if direcao != Vector2i.UP:
		desenhar_picareta.call()


## 0..IMPACTO: erguer devagar (com easing) e descer rápido; depois do impacto, voltar.
func _curva_golpe(fase: float) -> float:
	var subida := 0.6
	if fase < subida:
		return ease(fase / subida, 0.5)
	if fase < IMPACTO_GOLPE:
		return 1.0 - ease((fase - subida) / (IMPACTO_GOLPE - subida), 2.6)
	return 0.25 * ((fase - IMPACTO_GOLPE) / (1.0 - IMPACTO_GOLPE))


func _desenhar_picareta(c: Control, dirv: Vector2, ergue: float, fase: float) -> void:
	var lado := 1.0 if dirv.x >= 0 else -1.0
	if dirv.x == 0:
		lado = 1.0
	var maos := pos_vis * T - camera + Vector2(T * 0.5, T * 0.15) + dirv * 6
	# ângulo do cabo: no alto aponta para trás e para cima; batendo aponta para a pedra
	var a_bate := dirv.angle() + 0.35 * lado
	var a_alto := a_bate - 2.3 * lado
	var ang := lerp_angle(a_bate, a_alto, ergue)
	var comp := 30.0
	var cabeca := maos + Vector2.from_angle(ang) * comp
	# rastro de movimento na descida
	if fase > 0.6 and fase < IMPACTO_GOLPE + 0.06:
		for k in range(1, 5):
			var ak := lerp_angle(a_bate, a_alto, minf(1.0, ergue + k * 0.12))
			var pk := maos + Vector2.from_angle(ak) * comp
			c.draw_line(cabeca, pk, Color(1, 1, 1, 0.35 - k * 0.07), 10 - k * 2)
	c.draw_line(maos, cabeca, Color("#3a2418"), 6)
	c.draw_line(maos, cabeca, Color("#8a5a32"), 3)
	var perp := Vector2.from_angle(ang + PI / 2)
	var ponta_a := cabeca + perp * 11 + Vector2.from_angle(ang) * 3
	var ponta_b := cabeca - perp * 11 + Vector2.from_angle(ang) * 3
	c.draw_polyline(PackedVector2Array([ponta_a, cabeca + Vector2.from_angle(ang) * 6, ponta_b]), Color("#2a2a36"), 7)
	c.draw_polyline(PackedVector2Array([ponta_a, cabeca + Vector2.from_angle(ang) * 6, ponta_b]), Color("#b8c0d0"), 3)


func _balao(c: Control, p: Vector2, txt: String) -> void:
	c.draw_rect(Rect2(p - Vector2(14, 34), Vector2(28, 30)), Color.WHITE)
	c.draw_rect(Rect2(p - Vector2(14, 34), Vector2(28, 30)), Color("#2a2140"), false, 3)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -5), p + Vector2(5, -5), p + Vector2(0, 3)]), Color.WHITE)
	c.draw_string(ThemeDB.fallback_font, p + Vector2(-5, -11), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#e0453a"))


## Luz, partículas, névoa de guerra e vinheta (por cima do mundo, filtro suave).
## Fase I: partículas do elemento no ar da sala (fagulha, bolha, folha, floco, vaga-lume, pena, pó dourado)
## e, na mina profunda, a escuridão com a luz da lanterna em volta do jogador.
const COR_PARTICULA := {"fagulha": Color("#ffb050"), "bolha": Color("#bfeaff"), "folha": Color("#8fd86a"), "floco": Color("#f4fbff"),
	"vagalume": Color("#e8ff7a"), "pena": Color("#f6fff8"), "po": Color("#ffd870")}


## Ao ar livre: o que voa pelo ar em cada reino (folhas, plumas, flocos, fagulhas...).
const AR_LIVRE := {"": "folha", "floresta": "folha", "vento": "pena", "neve": "floco", "fogo": "fagulha",
	"pantano": "vagalume", "agua": "folha", "pedra": "po"}


func _desenhar_ar_da_sala(c: Control) -> void:
	var tipo := mapa.particulas
	var fora := mapa.exterior
	if fora and festa_ui.enfeitado:
		tipo = ""  # a neve ou as pétalas da festa caem no lugar das folhas (festa_ui.efeitos)
	elif fora and tipo == "":
		tipo = String(AR_LIVRE.get(mapa.tema, ""))
	if tipo != "" and COR_PARTICULA.has(tipo):
		var cor: Color = COR_PARTICULA[tipo]
		# lá fora as partículas ocupam só a tela (com paralaxe); dentro, a sala inteira
		var area := (size + Vector2(80, 80)) if fora else Vector2(mapa.largura, mapa.altura) * T
		for i in (22 if fora else 34):
			var h := absi(hash(Vector2i(i, 7)))
			var vel := 14.0 + h % 20
			var x0 := float(h % 1000) / 1000.0 * area.x
			var y0 := float((h >> 10) % 1000) / 1000.0 * area.y
			var p := Vector2(x0, y0)
			match tipo:
				"fagulha", "bolha", "vagalume", "po":
					p.y = fposmod(y0 - _t * vel, area.y)
					p.x += sin(_t * 1.3 + i) * 10.0
				_:
					p.y = fposmod(y0 + _t * vel, area.y)
					p.x += sin(_t * 0.8 + i) * 22.0
			if fora:
				p = Vector2(fposmod(p.x - camera.x * 0.6, area.x), fposmod(p.y - camera.y * 0.6, area.y)) - Vector2(40, 40)
			else:
				p -= camera
			if p.x < -10 or p.y < -10 or p.x > size.x + 10 or p.y > size.y + 10:
				continue
			var a := 0.35 + 0.35 * sin(_t * 3.0 + i * 1.7)
			if tipo == "vagalume":
				c.draw_circle(p, 7.0, Color(cor, 0.12 * a))
			c.draw_rect(Rect2(p, Vector2(3, 3) if tipo != "folha" and tipo != "pena" else Vector2(5, 3)), Color(cor, a))
	if mapa.escuro:
		# lanterna: um círculo de luz em volta do jogador; o resto fica escuro (mais fundo = mais escuro)
		var centro := pos_vis * T + Vector2(T, T) / 2 - camera
		var raio := T * 5.0 * Oficina.mult_luz(jogador)
		var esc_a := clampf(mapa.escuridao, 0.2, 0.97)
		if _tex_lanterna == null:
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
			g.colors = PackedColorArray([Color(0, 0, 0.02, 0), Color(0, 0, 0.02, 0.05), Color(0, 0, 0.02, 0.7), Color(0, 0, 0.02, 1)])
			_tex_lanterna = GradientTexture2D.new()
			_tex_lanterna.gradient = g
			_tex_lanterna.fill = GradientTexture2D.FILL_RADIAL
			_tex_lanterna.fill_from = Vector2(0.5, 0.5)
			_tex_lanterna.fill_to = Vector2(1.0, 0.5)
			_tex_lanterna.width = 256
			_tex_lanterna.height = 256
		var negro := Color(0, 0, 0.02, esc_a)
		var r := Rect2(centro - Vector2(raio, raio), Vector2(raio, raio) * 2)
		c.draw_texture_rect(_tex_lanterna, r, false, Color(1, 1, 1, esc_a))
		c.draw_rect(Rect2(0, 0, size.x, maxf(0.0, r.position.y)), negro)
		c.draw_rect(Rect2(0, r.end.y, size.x, maxf(0.0, size.y - r.end.y)), negro)
		c.draw_rect(Rect2(0, r.position.y, maxf(0.0, r.position.x), r.size.y), negro)
		c.draw_rect(Rect2(r.end.x, r.position.y, maxf(0.0, size.x - r.end.x), r.size.y), negro)
		for i in 6:  # brilho quente da lanterna, sem borda dura
			c.draw_circle(centro, raio * (0.42 - i * 0.06), Color(1, 0.85, 0.5, 0.014))
	_desenhar_etiquetas_pedra(c)  # por cima do escuro


## Gotas claras descendo pelos fios d'água da fonte e anéis onde elas caem (posições em pixels da arte de 126x162).
const QUEDAS_FONTE := [[52, 38, 63, 2.0], [74, 38, 63, 2.0], [39, 67, 107, 3.0], [87, 67, 107, 3.0], [48, 73, 125, 3.0], [78, 73, 125, 3.0], [63, 74, 128, 3.0]]
func _agua_da_fonte(c: CanvasItem, o: Vector2) -> void:
	if o.x < -140 or o.y < -170 or o.x > size.x or o.y > size.y:
		return
	for i in QUEDAS_FONTE.size():
		var q: Array = QUEDAS_FONTE[i]
		var x: float = o.x + float(q[0])
		var alt: float = float(q[2]) - float(q[1])
		for k in 3:
			var v := fposmod(_t * 1.5 + k / 3.0 + i * 0.29, 1.0)
			var y: float = o.y + float(q[1]) + alt * v * v
			c.draw_rect(Rect2(x - 1.0 + (k - 1) * 1.6, y, 2, 5 + 4 * v), Color(1, 1, 1, 0.75 * (1.0 - v * 0.4)))
		var anel := fposmod(_t * 0.9 + i * 0.37, 1.0)
		c.draw_set_transform(Vector2(x, o.y + float(q[2]) + 1.0), 0.0, Vector2(1.0, 0.42))
		c.draw_arc(Vector2.ZERO, float(q[3]) * (1.0 + anel * 2.6), 0, TAU, 20, Color(0.9, 0.98, 1, 0.7 * (1.0 - anel)), 1.5)
		c.draw_set_transform(Vector2.ZERO)


func _desenhar_efeitos() -> void:
	var c := efeitos_cv
	var leve := Config.qualidade_baixa()  # sem luzes, fumaça, borboletas e brilhos na água
	# luzes quentes (postes, janelas, cristais)
	for l in ([] if leve else _luzes):
		var p: Vector2 = l.p - camera
		if p.x < -200 or p.y < -200 or p.x > size.x + 200 or p.y > size.y + 200:
			continue
		if mapa.exterior and not revelado.is_empty():  # luz em área ainda escondida pela névoa não aparece
			var cel := Vector2i((l.p / T).floor())
			if mapa.dentro(cel) and revelado[cel.y * mapa.largura + cel.x] == 0:
				continue
		var pulso := 1.0 + sin(_t * 2.0 + p.x * 0.01) * 0.05
		for i in 4:
			c.draw_circle(p, l.r * pulso * (1.0 - i * 0.22), Color(l.cor, l.cor.a * 0.45))
	# fumaça subindo dos telhados (bolinhas que crescem e somem, levadas pelo vento)
	for i in (0 if leve else _fumacas.size()):
		var f: Vector2 = _fumacas[i]
		var fp := f - camera
		if fp.x < -60 or fp.y < -120 or fp.x > size.x + 60 or fp.y > size.y + 40:
			continue
		var cel_f := Vector2i((f / T).floor())
		if not revelado.is_empty() and mapa.dentro(cel_f) and revelado[cel_f.y * mapa.largura + cel_f.x] == 0:
			continue
		for k in 6:
			var vida := fposmod(_t * 0.22 + k / 6.0 + i * 0.37, 1.0)
			var pp := fp + Vector2(sin(_t * 0.9 + k * 1.3 + i) * 4.0 + vida * 26.0, -vida * 70.0)
			var cinza := 0.62 + 0.2 * vida
			c.draw_circle(pp, 5.0 + vida * 12.0, Color(cinza, cinza, cinza + 0.04, 0.5 * (1.0 - vida) * minf(1.0, vida * 6.0)))
	# brilho especial nas pedras melhores (azul em diante): o jogador sente que vale mais
	for k in pedras:
		var pd: PedraMineracao = pedras[k]
		if pd.tipo in ["branca", "verde"] or pd.esgotada():
			continue
		var pk: PackedStringArray = String(k).split(",")
		if mapa.exterior and not revelado.is_empty() and revelado[int(pk[1]) * mapa.largura + int(pk[0])] == 0:
			continue  # ainda na névoa: não entrega onde está
		var pc := Vector2(int(pk[0]), int(pk[1])) * T + Vector2(T / 2.0, T * 0.4) - camera
		if pc.x < -80 or pc.y < -80 or pc.x > size.x + 80 or pc.y > size.y + 80:
			continue
		var cor_p: Color = COR_PEDRA.get(pd.tipo, Color.WHITE)
		var pulso_p := 0.75 + 0.25 * sin(_t * 2.4 + pc.x * 0.05)
		for i in 3:
			c.draw_circle(pc, (46.0 - i * 12.0) * pulso_p, Color(cor_p, 0.1 + i * 0.05))
		var cint := pc + Vector2(sin(_t * 1.7 + pc.y) * 12, -10 + cos(_t * 2.1) * 6)
		c.draw_rect(Rect2(cint - Vector2(5, 1), Vector2(10, 2)), Color(1, 1, 1, 0.8 * pulso_p))
		c.draw_rect(Rect2(cint - Vector2(1, 5), Vector2(2, 10)), Color(1, 1, 1, 0.8 * pulso_p))
	festa_ui.efeitos(c)
	ermo_ui.efeitos(c)
	_desenhar_fx_mina(c)
	_desenhar_seta_rastreio(c)
	cronica_ui.desenhar_seta(c)
	if mapa.exterior:
		# borboletas
		for b in ([] if leve else _borboletas):
			var bp: Vector2 = b.o + Vector2(sin(_t * 0.7 + b.f) * 60, cos(_t * 0.9 + b.f * 1.3) * 30) - camera
			if bp.x < -20 or bp.y < -20 or bp.x > size.x + 20 or bp.y > size.y + 20:
				continue
			var asa := absf(sin(_t * 14 + b.f)) * 5 + 1
			c.draw_rect(Rect2(bp + Vector2(-asa, -2), Vector2(asa, 4)), b.cor)
			c.draw_rect(Rect2(bp + Vector2(1, -2), Vector2(asa, 4)), b.cor)
		# brilhos na água
		var x0 := maxi(0, int(camera.x / T))
		var y0 := maxi(0, int(camera.y / T))
		var x1 := mini(mapa.largura - 1, int((camera.x + size.x) / T) + 1)
		var y1 := mini(mapa.altura - 1, int((camera.y + size.y) / T) + 1)
		for y in range(y0, y0 if leve else y1 + 1):
			for x in range(x0, x1 + 1):
				var cel := Vector2i(x, y)
				var h := absi(hash(cel * 13))
				if mapa.tile(cel) == "~" and h % 9 == 0 and fmod(_t * 0.8 + h % 50 * 0.1, 3.0) < 0.35:
					var sp := Vector2(cel) * T - camera + Vector2(h % 30 + 8, h % 26 + 10)
					c.draw_line(sp - Vector2(5, 0), sp + Vector2(5, 0), Color(1, 1, 1, 0.8), 2)
					c.draw_line(sp - Vector2(0, 4), sp + Vector2(0, 4), Color(1, 1, 1, 0.8), 2)
		_desenhar_fendas(c)
		ginasios_ui.desenhar_etiquetas(c)
		andarilhos_ui.desenhar_etiquetas(c)
		_desenhar_ar_da_sala(c)
		# luz do dia: leve tom quente
		c.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.92, 0.75, 0.05))
	else:
		c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.08, 0.25, 0.12))
		_desenhar_ar_da_sala(c)
	# vinheta
	var bordas := [[Rect2(0, 0, size.x, 60), true], [Rect2(0, size.y - 60, size.x, 60), false]]
	for i in 6:
		var a := 0.05 * (6 - i) / 6.0
		c.draw_rect(Rect2(0, i * 10, size.x, 10), Color(0, 0, 0, a))
		c.draw_rect(Rect2(0, size.y - (i + 1) * 10, size.x, 10), Color(0, 0, 0, a))
		c.draw_rect(Rect2(i * 10, 0, 10, size.y), Color(0, 0, 0, a))
		c.draw_rect(Rect2(size.x - (i + 1) * 10, 0, 10, size.y), Color(0, 0, 0, a))


# ================================================================ batalha final (H8)

signal _final_escolhido(sim: bool)
signal _fim_fechado


## A porta da Torre de Ozne: fechada até o nível de Arquimago; depois, a revelação e a batalha final.
func _porta_torre() -> void:
	if bloqueado:
		return
	if not Final.liberada(jogador):
		var falas: Array = (mapa.falas_portas.get("m", ["A Torre de Ozne."]) as Array).duplicate()
		falas.append("(A porta só reconhece um Arquimago: nível %d de mago.)" % int(Final.dados().nivel_min))
		_dialogo(falas)
		return
	var time_vivo: Array[Mistico] = []
	for m in jogador.time():
		if not m.caido():
			time_vivo.append(m)
	if time_vivo.is_empty():
		_dialogo(["{serio}Ozne: \"Com o time exausto? Descanse. Eu espero.\""])
		return
	if Final.vencida(jogador):
		await _dialogo(["{serio}Ozne: \"De novo? Está bem. O grimório não guarda rancor… eu talvez guarde.\""])
	elif not bool(jogador.mundo.get("ozne_revelado", false)):
		await _dialogo([
			"A porta da torre se abre sozinha. Uma escada em espiral sobe até uma plataforma aberta para o céu.",
			"{neutro}Ozne: \"Arquimago. Eu sabia que você chegaria até aqui.\"",
			"{serio}Ozne: \"Nunca se perguntou de onde vieram os Místicos? Fui eu quem os escreveu, página por página, neste grimório.\"",
			"{sombrio}Ozne: \"A Ordem do Eclipse? Meus alunos mais fiéis. Cada ameaça que você enfrentou fui eu que mandei… para você ficar forte.\"",
			"{sombrio}Ozne: \"Agora quero ver quem é a minha melhor obra: você ou eles. Mostre a sua força.\""])
		jogador.mundo["ozne_revelado"] = true
	else:
		await _dialogo(["{sombrio}Ozne: \"Voltou. Ótimo. O grimório continua aberto.\""])
	if not await _confirmar_final():
		return
	await abrir_final(time_vivo)


func _confirmar_final() -> bool:
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.97), 16, Tema.OURO, 2, 18))
	p.position = Vector2(340, 210)
	p.custom_minimum_size = Vector2(600, 0)
	camada_modal.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Tema.label("Batalha final: Ozne", 24, Tema.OURO, true))
	var d := Tema.label("Seu time contra o Heptarion e duas lendárias. Quando caírem, Ozne abre o grimório e o Grimorix entra. Sem aprendizes: é a sua força contra a dele. %d rodadas. Perder não tira nada." % int(Final.dados().max_rodadas), 15, Tema.TEXTO)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.custom_minimum_size = Vector2(560, 0)
	v.add_child(d)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var b1 := Tema.botao("Enfrentar Ozne", func(): _final_escolhido.emit(true), true)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b1)
	var b2 := Tema.botao("Agora não", func(): _final_escolhido.emit(false))
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b2)
	var sim: bool = await _final_escolhido
	p.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false
	return sim


func abrir_final(time_vivo: Array[Mistico]) -> void:
	bloqueado = true
	minerando = Vector2i(-1, -1)
	var nivel := Final.nivel_ozne(_nivel_medio_time())
	var cena := TelaEstrategica.new()
	cena.automatico = Config.batalha_automatica()
	cena.jogador = jogador
	cena.time_jogador = time_vivo.duplicate()
	cena.time_inimigo = Final.time_ozne(nivel, rng)
	cena.final_supremo = Final.supremo_ozne(nivel, rng)
	cena.modo = Final.modo()
	cena.nome_adversario = "Ozne"
	cena.rival = AcoesInterior.rival_do_duelo(mapa, {"nome": "Ozne", "legenda": "Torre de Ozne  ·  batalha final"})
	cena.deck_inimigo = Final.dados().deck
	cena.fundo_caminho = "res://arte/interiores/int_torre_ozne.png"
	camada_modal.add_child(cena)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaFinal = await cena.terminou
	cena.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var res := Final.aplicar_resultado(jogador, b, time_vivo, rng)
	if b.estado == Batalha.Estado.VITORIA:
		var rec := Recordes.marcar(jogador, "ozne", b.rodada)
		if rec != "":
			res.texto.append(rec)
	_curar_quem_lutou(time_vivo, true)
	if b.estado == Batalha.Estado.VITORIA and res.primeira:
		await _dialogo([
			"{serio}Ozne: \"…Então é isso. Você superou quem te ensinou tudo.\"",
			"{neutro}Ozne: \"O Grimorix foi o primeiro Místico que eu escrevi. Nunca obedeceu a ninguém… até agora.\"",
			"O Grimorix fecha o grimório com a pata e caminha até você.",
			"{sombrio}Ozne: \"Vá. Os sete reinos são seus para proteger. Eu continuo observando.\""])
		await _tela_fim(res.grimorix)
	elif b.estado == Batalha.Estado.VITORIA:
		await _dialogo(["{serio}Ozne: \"Mais forte a cada vez. Interessante.\""])
	else:
		await _dialogo(["{sombrio}Ozne: \"Ainda não. Volte quando estiver pronto: a torre não vai a lugar nenhum.\""])
	for t in res.texto:
		_toast(t, Tema.OURO)
	bloqueado = false
	_atualizar_hud()
	_autosalvar()


## Fim da campanha principal: o Grimorix e o aviso de que o mundo continua aberto.
func _tela_fim(grimorix: Mistico) -> void:
	bloqueado = true
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.08, 0.94)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada_modal.add_child(fundo)
	var v := VBoxContainer.new()
	v.position = Vector2(290, 60)
	v.custom_minimum_size = Vector2(700, 0)
	v.add_theme_constant_override("separation", 14)
	fundo.add_child(v)
	var t := Tema.label("Fim da campanha principal", 40, Tema.OURO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if grimorix:
		var a := ArteCriatura.new()
		a.de_mistico(grimorix)
		a.custom_minimum_size = Vector2(700, 300)
		v.add_child(a)
	var txt := Tema.label("Você venceu Ozne no topo da torre.%s\nO mundo continua aberto: raids, lendárias, aprendizes e Cintilantes esperam por você." % ("\nO Grimorix, o primeiro Místico do grimório, agora é seu." if grimorix else ""), 18, Tema.TEXTO)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD
	txt.custom_minimum_size = Vector2(700, 0)
	v.add_child(txt)
	var b := Tema.botao("Continuar", func(): _fim_fechado.emit(), true)
	b.custom_minimum_size = Vector2(260, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	await _fim_fechado
	fundo.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE



# ================================================================ Fase K: totens, coleção, vela e expedição

## K1: gira o totem rúnico da célula `c`.
func girar_totem(c: Vector2i) -> void:
	var r := Colecao.girar_totem(jogador, _ks(c), rng)
	if not r.ok:
		_toast(String(r.motivo), Tema.TEXTO_SUAVE)
		return
	_giros_totem[_k(c)] = 1.2
	Som.efeito("totem_girar")
	var partes: Array = []
	var i := 0
	for id in r.itens:
		partes.append("%d× %s" % [r.itens[id], _nome_item(id)])
		_textos_mina.append({"p": (Vector2(c) + Vector2(0.5, -2.6)) * T - Vector2(0, 24 * i), "txt": "+%d %s" % [r.itens[id], _nome_item(id)],
			"cor": Color("#9fe3ff"), "vida": 1.6 + i * 0.15, "grande": false})
		i += 1
	_toast("Totem: " + ", ".join(partes), Tema.BOM)
	_toast("+%d XP de mago%s" % [r.xp, " (1º giro do dia!)" if r.primeiro_do_dia else ""], Tema.OURO)
	_achados(Oficios.drop_totem(jogador, rng))
	if String(r.get("espirito", "")) != "":
		_toast(String(r.espirito), Tema.OURO)
	if String(r.get("ovo", "")) != "":
		var oi := Ovos.info(String(r.ovo))
		_toast("Você ganhou um %s! Ande para chocar (%d passos). Veja em Criaturas › Ovos [U]." % [oi.nome, int(oi.distancia)], Color(String(oi.cor)))
		var no_ninho := Ovos.em(Ovos.lista(jogador)[-1]) != ""
		_recompensa("ovo_" + String(r.ovo), "%s!" % oi.nome, "Já está chocando: ande para abrir." if no_ninho else "Guardado: ponha numa incubadora [U].", Color(String(oi.cor)))
	_atualizar_hud()


## Ingredientes e sementes dos Ofícios que caíram agora (já estão na despensa).
func _achados(ids: Array) -> void:
	for id in ids:
		_toast("+1 %s (despensa de casa)" % Oficios.nome(String(id)), Color("#ffd98a"))


func _desenhar_totem(c: Control, cel: Vector2i) -> void:
	var pronto := Colecao.totem_pronto(jogador, _ks(cel))
	var tex := _textura("obj_totem_runico" if pronto else "obj_totem_runico_usado")
	if tex == null:
		tex = _textura("obj_totem_runico")
	var tam := Vector2(32, 48) * ESC if tex == null else Vector2(tex.get_size()) * ESC
	var base := Vector2(cel.x * T + T / 2.0, (cel.y + 1) * T) - camera
	var topo := base + Vector2(0, -tam.y * 0.8)
	var giro := float(_giros_totem.get(_k(cel), 0.0))
	if tex:
		c.draw_texture_rect(tex, Rect2(base - Vector2(tam.x / 2.0, tam.y), tam), false)
	else:
		c.draw_rect(Rect2(base - Vector2(tam.x / 2.0, tam.y), tam), Color("#5a5670"))
	if pronto and giro <= 0.0:
		# brilho calmo do disco pronto
		c.draw_circle(topo, 10 + sin(_t * 2.5 + cel.x) * 2, Color(0.4, 0.75, 1.0, 0.18))
	if giro > 0.0:
		# o disco gira e solta brilho (anel de runas em elipse girando)
		var f := giro / 1.2
		for k in 8:
			var a := _t * 14.0 + k * TAU / 8.0
			var p := topo + Vector2(cos(a) * 26, sin(a) * 8)
			c.draw_circle(p, 3.5, Color(0.55, 0.85, 1.0, f))
		c.draw_circle(topo, 22 * (1.0 - f) + 8, Color(0.6, 0.9, 1.0, 0.35 * f))


func _atualizar_efeitos_hud() -> void:
	if hud_efeitos == null:
		return
	for ch in hud_efeitos.get_children():
		ch.queue_free()
	for id in Colecao.INCENSOS:
		var s := Colecao.efeito_restante(jogador, id)
		if s <= 0.0:
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.add_child(Tema.icone_item(id, 26))
		h.add_child(Tema.label("%d:%02d" % [int(s) / 60, int(s) % 60], 15, {"vela_laco": Color("#d6b8ff"), "isca_aromatica": Color("#ffd08a")}.get(id, Color("#9fffb8"))))
		hud_efeitos.add_child(h)
	var desc := MoveisVivos.descanso_s(jogador)
	if desc > 0:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.tooltip_text = "Descanso da lareira: +5% de XP para as criaturas"
		h.add_child(Tema.icone_item("descanso_lareira", 26))
		h.add_child(Tema.label("%d:%02d" % [desc / 60, desc % 60], 15, Color("#ffb070")))
		hud_efeitos.add_child(h)
	var caca := guilda_ui.aviso()
	if caca:
		hud_efeitos.add_child(caca)
	var prato := Cozinha.ativo(jogador)
	if not prato.is_empty():
		var s := Cozinha.restante_s(jogador)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.tooltip_text = "%s: %s" % [Cozinha.receita(String(prato.id)).nome, Cozinha.texto_efeito(String(prato.id), int(prato.q))]
		h.add_child(Tema.icone_item(Cozinha.icone(String(prato.id)), 26))
		h.add_child(Tema.label("%d:%02d" % [s / 60, s % 60], 15, Color("#ffd98a")))
		hud_efeitos.add_child(h)


## K4: captura direta da Vela do Laço (a tela de arremesso da H7, sem batalha).
func captura_rapida(ini: Mistico) -> void:
	bloqueado = true
	minerando = Vector2i(-1, -1)
	ini.recalcular(false)  # sem o bônus de selvagem
	var base := Progressao.especie_base(ini.especie_id)
	jogador.diario.especies_vistas[base] = int(jogador.diario.especies_vistas.get(base, 0)) + 1
	var tc := TelaCaptura.new()
	tc.jogador = jogador
	tc.sessao = Captura.new(ini, int(Dados.config_cartas.captura_max_tentativas))
	tc.usa_selos_do_jogador = true
	tc.titulo = "Vela do Laço: %s apareceu!" % ini.nome
	tc.local = _zona_atual
	camada_modal.add_child(tc)
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	await tc.terminou
	var txt := tc.sessao.aplicar(jogador, _zona_atual)
	if Festas.fichas_da_batalha(jogador, ini.especie_id, tc.sessao.resultado == "capturado", rng) > 0:
		txt.append("+Fichas da Festa")
	if tc.sessao.resultado == "capturado":
		for id in Oficios.drop_batalha(jogador, ini.elementos, rng):
			txt.append("+1 %s (despensa de casa)" % Oficios.nome(String(id)))
		for idm in Missoes.registrar(jogador, "capturar", 1, Dados.especies[ini.especie_id].elementos):
			txt.append("Missão pronta: %s. Fale com %s!" % [Missoes.def(idm).titulo, Missoes.nome_giver(idm)])
	tc.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_ganhos(txt)  # um aviso só, uma linha para cada ganho
	bloqueado = false
	_atualizar_hud()
	_autosalvar()


func abrir_colecao() -> void:
	if bloqueado:
		return
	var cena := TelaColecao.new()
	cena.jogador = jogador
	cena.mundo = self
	_abrir_modal(cena)


## K7: "Sua expedição voltou" com o que o batedor encontrou enquanto o jogo estava fechado.
## Depois de uma semana fora: onde o jogador parou e o que fazer agora. A expedição aparece quando ela fecha.
func abrir_volta(dias: int) -> void:
	if bloqueado:
		return
	var tela := TelaVolta.criar(self, dias)
	_abrir_modal(tela)
	tela.tree_exited.connect(func():
		if is_inside_tree() and not is_queued_for_deletion() and not retorno_expedicao.is_empty() and minerando == Vector2i(-1, -1) and caminho.is_empty():
			mostrar_retorno_expedicao.call_deferred(retorno_expedicao))


func mostrar_retorno_expedicao(res: Array) -> void:
	if res.is_empty() or bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(140, 60)
	p.size = Vector2(1000, 590)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 20))
	raiz.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var batedor := jogador.buscar(String(jogador.expedicao.get("batedor", "")))
	var capt := res.filter(func(e): return e.capturado).size()
	v.add_child(Tema.label("Sua expedição voltou!", 30, Tema.OURO, true))
	v.add_child(Tema.label("%s encontrou %d Místicos enquanto você estava fora. Capturados: %d. (Expedição não dá XP.)" % [
		batedor.nome_exibido() if batedor else "O batedor", res.size(), capt], 16, Tema.TEXTO_SUAVE))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(960, 440)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	rol.add_child(g)
	for e in res:
		var c := PanelContainer.new()
		c.custom_minimum_size = Vector2(152, 150)
		c.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 12, Tema.BOM if e.capturado else Tema.BORDA, 2, 6))
		var vv := VBoxContainer.new()
		c.add_child(vv)
		var a := ArteCriatura.new()
		a.especie_id = String(e.especie)
		a.custom_minimum_size = Vector2(140, 80)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vv.add_child(a)
		vv.add_child(Tema.label("%s%s  Nv %d" % ["★ " if e.cintilante else "", Dados.especies[e.especie].nome, e.nivel], 13))
		var st := "Capturado" if e.capturado else ("Escapou do selo" if e.selo != "" else "Só visto (sem selo)")
		vv.add_child(Tema.label(st, 14, Tema.BOM if e.capturado else Tema.TEXTO_SUAVE))
		g.add_child(c)
	_abrir_modal(raiz)


# ================================================================ Vigília (o mago trabalha sozinho)

func alternar_vigilia() -> void:
	if vigilia:
		parar_vigilia("Você encerrou a vigília.")
	elif Passos.aberto(jogador, "vigilia") and mapa != null and mapa.exterior and mapa.tile(pos) == "\"":
		abrir_selos_vigilia()  # na grama ela gasta selos: primeiro o jogador diz quais
	else:
		iniciar_vigilia()


## Quais selos a vigília na grama pode gastar. Com ela já rodando, só muda a escolha.
func abrir_selos_vigilia() -> TelaSelosVigilia:
	if bloqueado:
		return null
	var t := TelaSelosVigilia.new()
	t.jogador = jogador
	t.andando = vigilia != null
	t.confirmou.connect(func():
		_fechar_modal(t)
		if vigilia == null:
			iniciar_vigilia()
		else:
			_atualizar_painel_vigilia())
	_abrir_modal(t)
	return t


## Na mina: bate nas pedras e vai de veio em veio. Na grama alta: procura Místicos e arremessa selos.
func iniciar_vigilia(agora := -1.0) -> bool:
	if bloqueado or vigilia or mapa == null:
		return false
	if not Passos.aberto(jogador, "vigilia"):
		_toast("A Vigília abre no nível %d de mago." % int(Passos.passo("vigilia").nivel), Tema.TEXTO_SUAVE)
		return false
	var modo := ""
	if mapa.exterior and mapa.tile(pos) == "\"":
		if not Vigilia.tem_selo(jogador):
			_toast("Nenhum selo liberado para a vigília: marque outro tipo ou guarde menos.", Tema.RUIM)
			return false
		modo = "grama"
	elif not pedras.is_empty():
		modo = "mina"
	else:
		_toast("Para a Vigília, pare na grama alta ou entre na mina.", Tema.TEXTO_SUAVE)
		return false
	Passos.abriu(jogador, "vigilia")
	vigilia = Vigilia.comecar(modo, agora if agora >= 0.0 else Time.get_unix_time_from_system())
	_avisos_vigilia.clear()
	_vig_salvar = 0.0
	_vig_busca = 0.0
	caminho.clear()
	_alvo_interacao = Vector2i(-1, -1)
	DisplayServer.screen_set_keep_on(true)
	painel_vigilia.visible = true
	_vig_selos.visible = modo == "grama"
	_atualizar_painel_vigilia()
	_toast("Vigília: %s. Pode minimizar o jogo." % ("o mago vai minerando de pedra em pedra" if modo == "mina" else "o mago procura Místicos na grama alta"), Tema.OURO)
	return true


func parar_vigilia(motivo := "") -> void:
	if vigilia == null:
		return
	var v := vigilia
	if v.fim == "":
		v.fim = motivo if motivo != "" else "Vigília encerrada."
	vigilia = null
	_restaurar_fps()
	painel_vigilia.visible = false
	caminho.clear()
	_alvo_interacao = Vector2i(-1, -1)
	_atualizar_hud()
	_autosalvar()
	_mostrar_resumo_vigilia(v)


## Chamado a cada quadro. Conta pelo relógio real: com o jogo parado (menu aberto, janela sem quadros),
## o tempo fica guardado e é alcançado de uma vez.
func _processar_vigilia(agora := -1.0) -> void:
	if vigilia == null or mapa == null:
		return  # segue com menu aberto: a mina continua batendo e a grama continua procurando
	var d := vigilia.passo(agora if agora >= 0.0 else Time.get_unix_time_from_system())
	var alcancar := d >= float(Vigilia.cfg().get("alcancar_a_partir_s", 3.0))
	if vigilia.modo == "mina":
		if alcancar:
			_vigilia_alcancar_mina(d)
		else:
			_vig_busca -= d
			if _vig_busca <= 0.0 and not bloqueado:  # com menu aberto ele não anda até a próxima pedra
				_vig_busca = 1.0
				_vigilia_proxima_pedra()
	else:
		var n := vigilia.encontros_devidos(d)
		for i in n:
			if not _vigilia_encontro(n <= 2):
				break
		if n > 2:
			_atualizar_hud()
	_vig_salvar += d
	if _vig_salvar >= float(Vigilia.cfg().get("salvar_a_cada_s", 300)):
		_autosalvar()
		_vig_salvar = 0.0
	_vig_painel_t -= d
	if _vig_painel_t <= 0.0 or alcancar:
		_vig_painel_t = 0.5
		_atualizar_painel_vigilia()
	if vigilia.fim != "":
		parar_vigilia()


func _cel_de(k: String) -> Vector2i:
	var p := k.split(",")
	return Vector2i(int(p[0]), int(p[1]))


## Pedra que dá para bater agora: a que já está minerando ou a mais perto.
func _vigilia_pedra_disponivel() -> Vector2i:
	if minerando != Vector2i(-1, -1) and pedras.has(_k(minerando)) and not pedras[_k(minerando)].esgotada():
		return minerando
	var melhor := Vector2i(-1, -1)
	for k in pedras:
		if pedras[k].esgotada():
			continue
		var c := _cel_de(k)
		if melhor.x < 0 or (c - pos).length_squared() < (melhor - pos).length_squared():
			melhor = c
	return melhor


## Com o jogo rodando: quando a pedra acaba, anda até a próxima e começa a bater.
func _vigilia_proxima_pedra() -> void:
	if minerando != Vector2i(-1, -1) or not caminho.is_empty() or _alvo_interacao != Vector2i(-1, -1):
		return
	var alvos: Array = []
	for k in pedras:
		if not pedras[k].esgotada():
			alvos.append(_cel_de(k))
	if alvos.is_empty():
		return  # todas esgotadas: espera renascer
	alvos.sort_custom(func(a, b): return (a - pos).length_squared() < (b - pos).length_squared())
	for c in alvos.slice(0, 8):
		if (c - pos).length() <= 1.01:
			direcao = c - pos
			interagir(c)
			return
		for viz in [c + Vector2i.DOWN, c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.UP]:
			if mapa.dentro(viz) and mapa.passavel(viz):
				var rota := mapa.caminho(pos, viz, Montarias.flutua(jogador, mapa))
				if not rota.is_empty():
					caminho = rota
					_alvo_interacao = c
					return


## Alcança o tempo em que o jogo ficou sem quadros: mesmas batidas e recargas, sem efeitos na tela.
func _vigilia_alcancar_mina(segundos: float) -> void:
	var dur := Oficina.duracao_batida(jogador)
	var mult_recarga := 1.0 + minf(0.6, Talentos.bonus(jogador, "recarga"))
	var tempo := segundos
	var guarda := 0
	while tempo > 0.0 and guarda < 50000:
		guarda += 1
		var cel := _vigilia_pedra_disponivel()
		if cel == Vector2i(-1, -1):
			var espera := INF
			for k in pedras:
				if pedras[k].esgotada():
					espera = minf(espera, pedras[k].recarga_restante / mult_recarga)
			if espera == INF:
				break
			var pulo := minf(espera + 0.01, tempo)
			for k in pedras:
				pedras[k].avancar(pulo * mult_recarga)
			tempo -= pulo
			continue
		if tempo < dur:
			break
		_vig_instante = vigilia.duracao() - tempo
		_aplicar_batida(pedras[_k(cel)], cel, false)
		for k in pedras:
			pedras[k].avancar(dur * mult_recarga)
		tempo -= dur
	_vig_instante = -1.0
	_pular_recarga = true
	_progresso_batida = 0.0
	_atualizar_hud()


## Um encontro na grama alta: sorteia como o encontro normal e arremessa selos sozinho.
func _vigilia_encontro(mostrar: bool) -> bool:
	if not Vigilia.tem_selo(jogador):
		var res_v := int(Vigilia.escolha(jogador).reserva)
		vigilia.fim = "Acabaram os selos que você liberou." + (" A reserva de %d ficou guardada." % res_v if res_v > 0 else "")
		return false
	var zona := String(mapa.zona_em(pos).get("nome", ""))
	var area := Rastreio.com_isca(jogador, mapa.id, zona, mapa.especies_em(pos))
	var iscado := area != mapa.especies_em(pos)
	if not iscado and Colecao.efeito_ativo(jogador, "isca_aromatica"):
		area = Colecao.area_da_isca(jogador, area, Campanha.elemento_do_mapa(mapa.id))
		iscado = true  # sem visitantes de fora enquanto a isca queima
	var id := Ermo.sortear(jogador, area, rng, Rotina.agora(), false) if ermo_ui.aqui() else Eventos.sortear_encontro(area, jogador.nivel,
		Armadura.percepcao(jogador), rng, Campanha.area_de_lutadores(mapa.id, zona), Campanha.elemento_do_mapa(mapa.id), iscado)
	if id == "" or not Dados.especies.has(id):
		return true
	var nivel := Campanha.nivel_selvagem(id, maxi(3, _nivel_medio_time()), int(jogador.atributos.percepcao), rng, Ermo.PISO_NIVEL if ermo_ui.aqui() else 1)
	var ini := Campanha.criar_selvagem(id, nivel, 3, rng)
	ini.sortear_individuo(rng, int(jogador.atributos.percepcao), true, Campanha.eh_filhote(nivel, maxi(3, _nivel_medio_time())))
	ini.recalcular(false)
	var base := Progressao.especie_base(ini.especie_id)
	jogador.diario.especies_vistas[base] = int(jogador.diario.especies_vistas.get(base, 0)) + 1
	var res := Vigilia.tentar_captura(jogador, ini, _zona_atual, rng)
	vigilia.registrar_encontro(ini, res)
	if res.resultado == "capturado":
		for idm in Missoes.registrar(jogador, "capturar", 1, Dados.especies[ini.especie_id].elementos):
			_aviso_mina(mostrar, "Missão pronta: %s. Fale com %s!" % [Missoes.def(idm).titulo, Missoes.nome_giver(idm)], Tema.BOM)
	if mostrar:
		direcao = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT][rng.randi() % 4]
		if res.resultado == "capturado":
			_toast("Vigília: %s%s capturado!" % ["★ " if ini.cintilante else "", ini.nome], Tema.BOM)
		else:
			_toast("Vigília: %s escapou." % ini.nome, Tema.TEXTO_SUAVE)
		_atualizar_hud()
	return true


func _atualizar_painel_vigilia() -> void:
	if vigilia == null or _vig_titulo == null:
		return
	var v := vigilia
	if v.modo == "mina":
		_vig_titulo.text = "Vigília na mina  ·  %s" % Vigilia.tempo_txt(v.duracao())
		var itens := 0
		for it in v.itens:
			itens += int(v.itens[it])
		_vig_info.text = "Aço Negro +%d   ·   Batidas %d   ·   Itens %d   ·   Rende %d%%\nPode minimizar o jogo. Andar ou Parar encerra." % [v.aco, v.batidas, itens, roundi(Vigilia.rende(v.duracao()) * 100.0)]
	else:
		var selos := Vigilia.selos_livres(jogador)
		_vig_titulo.text = "Vigília na grama alta  ·  %s" % Vigilia.tempo_txt(v.duracao())
		_vig_info.text = "Encontros %d   ·   Capturados %d   ·   Escaparam %d   ·   Selos para gastar %d\nPode minimizar o jogo. Andar ou Parar encerra." % [v.encontros, v.capturas.size(), v.fugiram, selos]


func _mostrar_resumo_vigilia(v: Vigilia) -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(140, 60)
	p.size = Vector2(1000, 590)
	p.add_theme_stylebox_override("panel", Tema.moldura_ui("hud_painel"))
	raiz.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(Tema.label("Fim da vigília  ·  %s" % Vigilia.tempo_txt(v.duracao()), 30, Tema.OURO, true))
	vb.add_child(Tema.label(v.fim, 16, Tema.TEXTO_SUAVE))
	if v.modo == "mina":
		vb.add_child(Tema.label("Aço Negro: +%d   ·   Batidas: %d" % [v.aco, v.batidas], 22, Color("#9fe3ff")))
		var nomes: Array = []
		for it in v.itens:
			nomes.append("%s ×%d" % [_nome_item(it), int(v.itens[it])])
		var li := Tema.label("Itens: " + (", ".join(nomes) if not nomes.is_empty() else "nenhum desta vez."), 16)
		li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		li.custom_minimum_size = Vector2(940, 0)
		vb.add_child(li)
	else:
		vb.add_child(Tema.label("Encontros: %d   ·   Capturados: %d   ·   Escaparam: %d   ·   Selos gastos: %d" % [v.encontros, v.capturas.size(), v.fugiram, v.selos_gastos], 20, Tema.BOM))
	if v.trocadas > 0:
		vb.add_child(Tema.label("Bolsa de Criaturas cheia: %d repetida%s mais fraca%s viraram fragmentos." % [v.trocadas, "s" if v.trocadas != 1 else "", "s" if v.trocadas != 1 else ""], 16, Tema.OURO))
	for a in _avisos_vigilia.slice(0, 6):
		vb.add_child(Tema.label("• " + String(a), 14, Tema.OURO))
	if not v.capturas.is_empty():
		var rol := ScrollContainer.new()
		rol.custom_minimum_size = Vector2(960, 330)
		rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vb.add_child(rol)
		var g := GridContainer.new()
		g.columns = 7
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 6)
		rol.add_child(g)
		for e in v.capturas.slice(0, 70):
			var c := PanelContainer.new()
			c.custom_minimum_size = Vector2(130, 128)
			c.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 10, Tema.OURO if e.cintilante or int(e.get("iv", 0)) >= 90 else Tema.BORDA, 2, 4))
			var cv := VBoxContainer.new()
			c.add_child(cv)
			var art := ArteCriatura.new()
			art.especie_id = String(e.especie)
			art.custom_minimum_size = Vector2(120, 76)
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(art)
			cv.add_theme_constant_override("separation", 0)
			cv.add_child(Tema.label("%s%s" % ["★ " if e.cintilante else "", Dados.especies[e.especie].nome], 13))
			var iv := int(e.get("iv", 0))
			cv.add_child(Tema.label("Nv %d  ·  IV %d%%" % [e.nivel, iv], 14, Tema.OURO if iv >= 90 else Tema.BOM if iv >= 80 else Tema.TEXTO_SUAVE, iv >= 90))
			g.add_child(c)
		if v.capturas.size() > 70:
			vb.add_child(Tema.label("… e mais %d no estábulo." % (v.capturas.size() - 70), 14, Tema.TEXTO_SUAVE))
	_abrir_modal(raiz)


# ================================================================ Mapa de Rastreio (Fase L4)

func abrir_ovos() -> void:
	if bloqueado:
		return
	var cena := TelaOvos.new()
	cena.jogador = jogador
	cena.mudou.connect(func():
		_autosalvar()
		_atualizar_hud())
	cena.abrir_creche.connect(func():
		_fechar_modal(cena)
		abrir_creche())
	_abrir_modal(cena)


## Creche dos Místicos: abre com a Cuidadora e, depois da primeira conversa, também pela tela de Ovos.
func abrir_creche() -> void:
	if bloqueado:
		return
	var cena := TelaCreche.new()
	cena.jogador = jogador
	cena.mudou.connect(_autosalvar)
	cena.abrir_ovos.connect(func():
		_fechar_modal(cena)
		abrir_ovos())
	_abrir_modal(cena)


## Aba Evolução. Da ficha de uma criatura, o Fechar volta para cá.
func abrir_evolucao(estado := {}) -> void:
	if bloqueado:
		return
	var cena := TelaEvolucao.new()
	cena.jogador = jogador
	cena.mundo = self
	for k in estado:
		cena.set(k, estado[k])
	cena.mudou.connect(func():
		_autosalvar()
		_atualizar_prontas()
		_atualizar_hud())
	cena.ver_ficha.connect(func(uid: String):
		var volta := {"filtro": cena.filtro, "base": cena.base, "pagina": cena.pagina, "pagina_c": cena.pagina_c, "criterio": cena.criterio}
		_fechar_modal(cena)
		abrir_estabulo(uid, false, abrir_evolucao.bind(volta)))
	_abrir_modal(cena)


var _n_prontas := 0
var _ate_prontas := 0


func _atualizar_prontas() -> void:
	var colher := Oficios.avisos(jogador, int(Time.get_unix_time_from_system()))
	if selo_casa:
		selo_casa.visible = colher > 0
		selo_casa.text = "%d" % colher
	if colher > _n_colher:
		_toast("Colheita pronta no Jardim de casa!" if colher == 1 else "%d colheitas prontas no Jardim de casa!" % colher, Tema.BOM)
	_n_colher = colher
	_n_prontas = Avaliacao.total_prontas(jogador)
	if selo_evolucao:
		selo_evolucao.visible = _n_prontas > 0
		selo_evolucao.text = "%d" % _n_prontas if _n_prontas < 100 else "99"


## Duelo de magos: escolher a liga (1.000, 2.000 ou sem limite de PM). Devolve o id ou "" se o jogador desistiu.
func escolher_runa(adversario: String, time: Array, premio_fixo := 0) -> String:
	bloqueado = true
	var tela := TelaRunas.new()
	tela.jogador = jogador
	tela.time = time
	tela.adversario = adversario
	tela.premio_fixo = premio_fixo
	camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_modal.add_child(tela)
	var id: String = await tela.escolheu
	tela.queue_free()
	camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloqueado = false
	return id


func abrir_rastreio() -> void:
	if bloqueado or not Rastreio.desbloqueado(jogador):
		return
	var cena := TelaRastreio.new()
	cena.jogador = jogador
	cena.mundo = self
	_abrir_modal(cena)


## Nível 30: a Diretora Ilvara entrega o Mapa de Rastreio e algumas Bússolas.
func entregar_rastreio() -> void:
	jogador.mundo["rastreio_entregue"] = true
	var n := int(Rastreio.cfg().get("bussolas_iniciais", 3))
	jogador.inventario.adicionar("bussola_rastreio", n)
	await _dialogo([
		"{aprovacao}Diretora Ilvara: \"Nível %d, %s. Um mago formado precisa achar o que procura sem depender da sorte.\"" % [jogador.nivel, jogador.nome],
		"Diretora Ilvara: \"Este é o Mapa de Rastreio da Academia. Escolha uma espécie que você já viu: ele mostra as zonas onde ela vive.\"",
		"Diretora Ilvara: \"Leve também %d Bússolas de Rastreio. Cada uma leva você até a zona; se esteve no reino há pouco, nem precisa dela.\"" % n,
	])
	_toast("Mapa de Rastreio liberado! Criaturas ▸ Bestiário ▸ Rastreio [R].", Tema.OURO)
	_atualizar_hud()
	salvar()


## "Ir para lá": viaja até o reino (ou anda até a zona, se já estiver nele) e põe o mago na entrada da zona.
func ir_rastreio(especie: String, mapa_id: String, zona: String, cena: Control = null) -> Dictionary:
	var destino := {}
	for d in _destinos_viagem():
		if d.id == mapa_id:
			destino = d
	if destino.is_empty() or not destino.aberto:
		return {"ok": false, "motivo": "Esse reino ainda não abriu na sua campanha."}
	var res := Rastreio.iniciar(jogador, especie, mapa_id, zona, int(Time.get_unix_time_from_system()))
	if not res.ok:
		return res
	if cena != null:
		_fechar_modal(cena)
	var nome := String(Dados.especies[especie].nome)
	if res.gastou:
		_toast("Bússola de Rastreio usada. Rumo a %s!" % zona, Tema.OURO)
	if mapa.id == mapa_id:
		_entrar_mapa(mapa_id, res.entrada)
		_atualizar_hud()
	else:
		var d2 := destino.duplicate()
		d2["onde"] = res.entrada
		_viajar(d2)
	_toast("Rastreando %s em %s: a seta mostra a zona. Por %d min ela aparece mais ali." % [nome, zona, int(Rastreio.cfg().isca_min)], Tema.BOM)
	salvar()
	return res


## Seta em volta do mago apontando para a zona rastreada (some dentro da zona).
func _desenhar_seta_rastreio(c: Control) -> void:
	var caca := guilda_ui.alvo_da_seta()
	if not caca.is_empty():
		_seta_para_zona(c, String(caca.zona), caca.cor)
	var a := Rastreio.alvo(jogador)
	if a.is_empty() or String(a.mapa) != mapa.id or String(a.zona) == String(caca.get("zona", "")):
		return
	_seta_para_zona(c, String(a.zona), Tema.OURO)


func _seta_para_zona(c: Control, zona: String, cor: Color) -> void:
	if String(mapa.zona_em(pos).get("nome", "")) == zona:
		return
	var alvo := Rastreio.centro_da_zona(mapa, zona)
	if alvo != Vector2i(-1, -1):
		_seta_para_celula(c, Vector2(alvo), zona, cor)


func _seta_para_celula(c: Control, alvo: Vector2, rotulo: String, cor: Color) -> void:
	var centro := pos_vis * T + Vector2(T / 2.0, T / 2.0) - camera
	var dir := (alvo - pos_vis).normalized()
	if dir == Vector2.ZERO:
		return
	var ponta := centro + dir * (T * 1.45 + sin(_t * 4.0) * 4.0)
	var lado := dir.orthogonal() * 11.0
	var base := ponta - dir * 22.0
	c.draw_colored_polygon(PackedVector2Array([ponta, base + lado, base - lado]), Color(cor, 0.95))
	c.draw_polyline(PackedVector2Array([ponta, base + lado, base - lado, ponta]), Color(0, 0, 0, 0.7), 2.0)
	if rotulo == "":
		return
	# etiqueta com fundo, do lado de fora da ponta: lê-se por cima das placas e do cenário
	var fonte := get_theme_default_font()
	var larg := fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0
	var cx := Rect2((ponta + dir * Vector2(larg / 2.0 + 6.0, 19.0) - Vector2(larg / 2.0, 11.0)).round(), Vector2(larg, 22))
	c.draw_style_box(_caixa_etiqueta("seta", cor), cx)
	c.draw_string(fonte, cx.position + Vector2(8, 16), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cor.lightened(0.35))
