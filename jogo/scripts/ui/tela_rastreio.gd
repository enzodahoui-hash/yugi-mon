class_name TelaRastreio
extends Control
## Mapa de Rastreio (Fase L4). À esquerda as espécies já vistas (as outras como "???"), com busca e filtros por
## elemento, raridade, classe e "pedidas por missão". À direita os 8 reinos com as zonas; a espécie escolhida
## acende as zonas onde aparece, com a chance por encontro, a melhor primeiro, e o botão "Ir para lá".

var jogador: Jogador
var mundo: Node = null  # o mundo (viagem e reinos abertos); pode ser nulo nos testes

var busca := ""
var elemento := ""
var raridade := ""
var classe := ""
var so_missao := false
var escolhida := ""

var _lista: VBoxContainer
var _mapa: GridContainer
var _info: VBoxContainer
var _msg: Label

const ELEMENTOS := [["", "Todos"], ["fogo", "Fogo"], ["agua", "Água"], ["floresta", "Floresta"], ["pedra", "Pedra"],
	["vento", "Vento"], ["neve", "Neve"], ["pantano", "Pântano"], ["metal", "Metal"]]
const RARIDADES := [["", "Todas"], ["comum", "Comum"], ["incomum", "Incomum"], ["rara", "Rara"], ["epica", "Épica"], ["lendaria", "Lendária"]]
const CLASSES := [["", "Todas"], ["fauna", "Fauna"], ["dragao", "Dragão"], ["inseto", "Inseto"], ["automato", "Autômato"], ["lutador", "Lutador"]]


func _ready() -> void:
	Dados.garantir()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.obter()
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(Tema.FUNDO, 0.97)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var titulo := Tema.label("Mapa de Rastreio", 32, Tema.OURO, true)
	titulo.position = Vector2(24, 10)
	add_child(titulo)
	var sub := Tema.label("Escolha uma espécie já vista: as zonas onde ela aparece acendem no mapa.", 15, Tema.TEXTO_SUAVE)
	sub.position = Vector2(330, 24)
	add_child(sub)

	# filtros
	var f1 := HBoxContainer.new()
	f1.position = Vector2(24, 60)
	f1.add_theme_constant_override("separation", 6)
	add_child(f1)
	var campo := LineEdit.new()
	campo.placeholder_text = "Buscar…"
	campo.custom_minimum_size = Vector2(170, 34)
	campo.text_changed.connect(func(t): busca = t; atualizar())
	f1.add_child(campo)
	var tg := CheckButton.new()
	tg.text = "Pedidas por missão"
	tg.toggled.connect(func(v): so_missao = v; atualizar())
	f1.add_child(tg)
	var f2 := HBoxContainer.new()
	f2.position = Vector2(24, 100)
	f2.add_theme_constant_override("separation", 6)
	add_child(f2)
	for par in [[ELEMENTOS, "elemento"], [RARIDADES, "raridade"], [CLASSES, "classe"]]:
		var ob := OptionButton.new()
		ob.custom_minimum_size = Vector2(124, 32)
		for o in par[0]:
			ob.add_item(o[1])
		var opcoes: Array = par[0]
		var campo_f: String = par[1]
		ob.item_selected.connect(func(i): set(campo_f, opcoes[i][0]); atualizar())
		f2.add_child(ob)

	var sc := ScrollContainer.new()
	sc.position = Vector2(24, 142)
	sc.size = Vector2(400, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	_lista = VBoxContainer.new()
	_lista.custom_minimum_size = Vector2(384, 0)
	_lista.add_theme_constant_override("separation", 3)
	sc.add_child(_lista)

	# mapa dos reinos
	_mapa = GridContainer.new()
	_mapa.columns = 4
	_mapa.position = Vector2(440, 60)
	_mapa.add_theme_constant_override("h_separation", 6)
	_mapa.add_theme_constant_override("v_separation", 6)
	add_child(_mapa)
	_info = VBoxContainer.new()
	_info.position = Vector2(440, 470)
	_info.custom_minimum_size = Vector2(816, 0)
	_info.add_theme_constant_override("separation", 4)
	add_child(_info)
	_msg = Tema.label("", 15, Tema.OURO)
	_msg.position = Vector2(440, 690)
	add_child(_msg)
	atualizar()


func vista(id: String) -> bool:
	var base := Progressao.especie_base(id)
	return jogador.diario.get("especies_vistas", {}).has(base) or jogador.diario.get("especies_vistas", {}).has(id)


func _classe(id: String) -> String:
	var c := String(Dados.especies[id].get("classe", ""))
	return c if c != "" else "fauna"


## Espécies que aparecem na natureza (zona de algum reino ou classe especial), filtradas.
func especies_filtradas() -> Array:
	var r: Array = []
	for id in TelaBestiario.ordem_bestiario():
		var e: Dictionary = Dados.especies[id]
		if e.get("na_natureza", true) == false or String(e.raridade) == "suprema" or String(e.get("classe", "")) == "lutador" and Rastreio.zonas_da_especie(id, jogador.nivel).is_empty():
			continue
		if elemento != "" and not elemento in e.elementos:
			continue
		if raridade != "" and String(e.raridade) != raridade:
			continue
		if classe != "" and _classe(id) != classe:
			continue
		if so_missao and not Rastreio.pedidas_por_missao(jogador, id):
			continue
		if busca != "" and not (vista(id) and String(e.nome).to_lower().contains(busca.to_lower())):
			continue
		r.append(id)
	return r


func atualizar() -> void:
	for n in _lista.get_children():
		n.queue_free()
	for id in especies_filtradas():
		var e: Dictionary = Dados.especies[id]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(380, 34)
		if vista(id):
			b.text = "%s   · %s · %s" % [e.nome, " / ".join(e.elementos.map(func(x): return Dados.nome_elemento(x))), String(e.raridade).capitalize()]
			b.toggle_mode = true
			b.button_pressed = id == escolhida
			var eid: String = id
			b.pressed.connect(func(): escolher(eid))
			if Rastreio.pedidas_por_missao(jogador, id):
				b.add_theme_color_override("font_color", Tema.OURO)
		else:
			b.text = "???"
			b.disabled = true
		_lista.add_child(b)
	_desenhar_mapa()


func escolher(id: String) -> void:
	escolhida = id
	_msg.text = ""
	atualizar()


func _desenhar_mapa() -> void:
	for n in _mapa.get_children():
		n.queue_free()
	for n in _info.get_children():
		n.queue_free()
	var zonas: Array = Rastreio.zonas_da_especie(escolhida, jogador.nivel, int(jogador.atributos.percepcao)) if escolhida != "" else []
	var acesas := {}
	for z in zonas:
		acesas["%s/%s" % [z.mapa, z.zona]] = z.chance
	var abertos := _reinos_abertos()
	for mid in Rastreio.MAPAS:
		var el := Campanha.elemento_do_mapa(mid)
		var cor: Color = Tema.cor_elemento(el) if el != "" else Tema.OURO
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(198, 198)
		var tem := false
		for k in acesas:
			if String(k).begins_with(mid + "/"):
				tem = true
		card.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16) if not tem else Color(cor, 0.22), 10, cor if tem else Color(0.3, 0.28, 0.4), 2, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)
		v.add_child(Tema.label(Rastreio.nome_reino(mid), 15, cor.lightened(0.3), true))
		if not mid in abertos:
			v.add_child(Tema.label("(ainda fechado)", 12, Tema.TEXTO_SUAVE))
		for z in Rastreio.mapa(mid).zonas:
			if (z.get("especies", []) as Array).is_empty():
				continue
			var k := "%s/%s" % [mid, z.nome]
			var l := Tema.label(("● %s  %s" % [z.nome, _pct(acesas[k])]) if acesas.has(k) else ("· " + String(z.nome)), 12, Tema.OURO if acesas.has(k) else Tema.TEXTO_SUAVE, acesas.has(k))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(180, 0)
			v.add_child(l)
		_mapa.add_child(card)
	if escolhida == "":
		_info.add_child(Tema.label("Escolha uma espécie na lista.", 16, Tema.TEXTO_SUAVE))
		return
	var e: Dictionary = Dados.especies[escolhida]
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 8)
	_info.add_child(cab)
	var arte := ArteCriatura.new()
	arte.especie_id = escolhida
	arte.custom_minimum_size = Vector2(64, 60)
	cab.add_child(arte)
	arte.sombra = ArteCriatura.sombra_de(jogador, escolhida)  # vista e ainda não capturada: só a sombra
	cab.add_child(Tema.label(String(e.nome), 20, Tema.OURO, true))
	var esp := Rastreio.chance_especial(escolhida, jogador.nivel, int(jogador.atributos.percepcao))
	if esp > 0.0:
		var nome_cl: String = {"dragao": "dragão", "inseto": "inseto", "automato": "autômato"}.get(Rastreio.classe_especial(escolhida), "")
		_info.add_child(Tema.label("Qualquer zona de qualquer reino: %s por encontro (%s; ×3 no reino do elemento dela)." % [_pct(esp), nome_cl], 15, Tema.TEXTO))
	if zonas.is_empty() and esp <= 0.0:
		_info.add_child(Tema.label("Não aparece na natureza no seu nível.", 15, Tema.RUIM))
	var agora := int(Time.get_unix_time_from_system())
	var n := 0
	for z in zonas:
		if n >= 4 or float(z.chance) <= 0.0:
			continue
		n += 1
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(Tema.label("%s · %s: %s por encontro" % [z.reino, z.zona, _pct(z.chance)], 15, Tema.TEXTO))
		var custo := "grátis (visitou nas últimas %d h)" % int(Rastreio.cfg().gratis_horas) if Rastreio.gratis(jogador, z.mapa, agora) \
			else "1 Bússola (tem %d)" % jogador.inventario.quantidade("bussola_rastreio")
		h.add_child(Tema.label(custo, 13, Tema.TEXTO_SUAVE))
		var zz: Dictionary = z
		var b := Tema.botao("Ir para lá", func(): ir(zz))
		b.disabled = not String(z.mapa) in abertos
		h.add_child(b)
		_info.add_child(h)


func _pct(c: float) -> String:
	return ("%.1f%%" % (c * 100.0)) if c < 0.1 else ("%d%%" % roundi(c * 100.0))


func _reinos_abertos() -> Array:
	if mundo == null or not mundo.has_method("_destinos_viagem"):
		return Rastreio.MAPAS
	var r: Array = []
	for d in mundo._destinos_viagem():
		if d.aberto:
			r.append(d.id)
	return r


func ir(z: Dictionary) -> void:
	if mundo == null:
		return
	var res: Dictionary = mundo.ir_rastreio(escolhida, String(z.mapa), String(z.zona), self)
	if not res.get("ok", false):
		_msg.text = String(res.get("motivo", ""))
