class_name CasaUI
extends RefCounted
## Tudo que a casa do jogador mostra no mundo (Fase M): o painel da casa, o Modo Decorar (M6), o armazém dos
## baús (M4), a Loja de Móveis / Catálogo Arcano, a ampliação (M3), o companheiro andando pela casa e o diário
## dele (M7) e os móveis de luxo. As regras ficam em core/casa.gd e core/companheiro.gd.

var m  # o mundo (scripts/ui/mundo.gd)
var painel: PanelContainer  # o Painel do Lar (canto esquerdo, só dentro de casa)
var _painel_v: VBoxContainer
var _luz: ColorRect  # tom do clima da casa (multiplica o mapa)
var _luz_jogador: TextureRect  # luz em volta do mago na Noite e nas Velas
var _editor_topo: PanelContainer
var _lbl_aconchego: Label
var _t_aconchego := 0.0
# pet da casa andando
var pet_pos := Vector2(-1, -1)
var pet_caminho: Array[Vector2i] = []
var pet_tempo := 0.0
var pet_balao := ""
var pet_balao_t := 0.0
var pet_olha := 1.0
var pet_dorme := false
var _pet_tex: Texture2D
var _pet_uid := ""
var _pet_busca := ""
var pet_rect := Rect2()  # onde o pet foi desenhado (para o clique)
var decorando := false
var sel := -1             # índice do móvel selecionado em casa.moveis
var novo := ""            # id do móvel do inventário que está sendo posto
var cursor := Vector2i(-1, -1)
var _aviso: Label
var _barra: PanelContainer
var _lista_inv: VBoxContainer
var _cat := ""

# companheiro andando pela casa
var comp_pos := Vector2(-1, -1)
var comp_alvo := Vector2i(-1, -1)
var comp_caminho: Array[Vector2i] = []
var comp_estado := "passear"
var comp_tempo := 0.0
var comp_balao := ""
var comp_olha := 1.0
var _comp_tex: Texture2D
var _comp_uid := ""
var moveis: MoveisUI  # aquário, piano, lareira e os outros móveis com função


func _init(mundo) -> void:
	m = mundo
	moveis = MoveisUI.new(mundo)


func montar() -> void:
	painel = PanelContainer.new()
	painel.position = Vector2(12, 104)
	painel.custom_minimum_size = Vector2(262, 0)
	painel.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.93), 14, Color("#c9a24a"), 2, 12))
	painel.visible = false
	_por_baixo_dos_modais(painel)
	_painel_v = VBoxContainer.new()
	_painel_v.add_theme_constant_override("separation", 6)
	painel.add_child(_painel_v)
	# clima da casa: um tom que multiplica o mapa, por cima dele e por baixo do HUD
	_luz = ColorRect.new()
	_luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_luz.size = Vector2(1280, 720)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_luz.material = mat
	_luz.visible = false
	_luz_jogador = TextureRect.new()
	_luz_jogador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 256
	g.height = 256
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.8, 0.5, 0.42))
	gr.set_color(1, Color(1.0, 0.8, 0.5, 0.0))
	g.gradient = gr
	_luz_jogador.texture = g
	_luz_jogador.size = Vector2(420, 420)
	var mat2 := CanvasItemMaterial.new()
	mat2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_luz_jogador.material = mat2
	_luz_jogador.visible = false
	if m.mundo_cv:
		m.add_child(_luz)
		m.move_child(_luz, m.mundo_cv.get_index() + 1)
		m.add_child(_luz_jogador)
		m.move_child(_luz_jogador, _luz.get_index() + 1)
	_aviso = Tema.label("", 15, Tema.OURO, true)
	_aviso.position = Vector2(560, 118)  # logo abaixo da faixa do Editor
	_aviso.size = Vector2(700, 24)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.visible = false
	_por_baixo_dos_modais(_aviso)


## Os controles da casa ficam por baixo das telas abertas (armazém, loja, diálogos).
func _por_baixo_dos_modais(n: Control) -> void:
	m.add_child(n)
	if m.camada_modal:
		m.move_child(n, m.camada_modal.get_index())


func na_casa() -> bool:
	return m.mapa != null and Casa.eh_casa(m.mapa.id)


## Chamado ao entrar num mapa: painel, montagem dos móveis e o que acontece ao chegar em casa.
func ao_entrar() -> void:
	if painel:
		painel.visible = na_casa()
	sair_decorar()
	comp_pos = Vector2(-1, -1)
	pet_pos = Vector2(-1, -1)
	aplicar_clima()
	if not na_casa():
		return
	atualizar_painel()
	var j: Jogador = m.jogador
	var agora := int(Time.get_unix_time_from_system())
	var pr := Lar.presente(j, agora, m.rng)  # o pet traz um presente por dia
	if not pr.is_empty():
		m._recompensa(String(pr.item), "Presente do morador da casa!", String(pr.texto), Color("#ff9ec7"))
		pet_balao = "♥"
		pet_balao_t = 4.0
	if Casa.tem_bonus(j, "fonte_mana"):
		j.curar_time()
		m._toast("A Fonte de Mana curou o seu time.", Tema.BOM)
	for t in Companheiro.chegar_em_casa(j, agora, m.rng):
		m._toast(t, Tema.BOM)
	if not Casa.estado(j).get("aviso_bau", false):
		Casa.estado(j).aviso_bau = true
		m.call_deferred("_dialogo", ["O baú da casa agora guarda itens! Todos os baús abrem o mesmo armazém.",
			"O estábulo ganhou o Ninho do Estábulo. É nele que você troca o time."])


func reaplicar() -> void:
	Casa.aplicar_moveis(m.jogador, m.mapa)
	m._montar_objetos()
	m.mundo_cv.queue_redraw()


# ================================================================ ações dos móveis

func acao_movel(ac: Dictionary, c: Vector2i) -> void:
	var d := Casa.movel(String(ac.id))
	var j: Jogador = m.jogador
	var agora := int(Time.get_unix_time_from_system())
	if d.has("bonus") and String(d.bonus) != "":
		_bonus(String(d.bonus), d)
		return
	if d.has("companheiro"):
		var comp := Companheiro.atual(j)
		var nome := comp.nome_exibido() if comp else "o seu companheiro"
		match String(d.companheiro):
			"comer":
				var motivo := Companheiro.dar_fruta(j, agora)
				m._toast(motivo if motivo != "" else "%s comeu a fruta, feliz!" % nome, Tema.TEXTO_SUAVE if motivo != "" else Tema.BOM)
				if motivo == "":
					comp_estado = "comer"
					comp_tempo = 4.0
					comp_balao = "♥"
				m._autosalvar()
			"brincar":
				var mot := Companheiro.carinho(j, agora)
				m._toast(mot if mot != "" else "Você brincou com %s. A amizade cresceu." % nome, Tema.TEXTO_SUAVE if mot != "" else Tema.BOM)
				if mot == "":
					comp_estado = "brincar"
					comp_tempo = 4.0
					comp_balao = "♪"
				m._autosalvar()
			_:
				m._dialogo(["A %s de %s. Está arrumadinha." % [String(d.nome).to_lower(), nome]])
		return
	match String(d.get("acao", "")):
		"cama":
			j.curar_time()
			j.diario["sonecas"] = int(j.diario.get("sonecas", 0)) + 1
			m.salvar()
			m._dialogo(["Você dorme profundamente. Seus Místicos recuperaram toda a energia.", "(Jogo salvo.)"])
		"bau":
			abrir_armazem()
		"diario":
			m.abrir_diario()
		"estabulo":
			m.abrir_estabulo()
		"livros":
			m._dialogo(["Livros sobre os sete reinos. Um deles tem uma página arrancada… justamente a que falava de quem criou os Místicos."])
		"alquimia":
			await m._acoes._alquimia()
		"cartas":
			m.abrir_deck()
		"horta":
			if Oficios.aberto(j, "jardim"):
				m.abrir_oficios("jardim")
			else:
				horta(c)
		"cozinha":
			m.abrir_oficios("cozinha")
		"forja":
			m.abrir_oficios("forja")
		"trofeus":
			_trofeus()
		"vitrine":
			_vitrine()
		_:
			if not moveis.acao(String(d.get("acao", "")), d):
				m._dialogo(["%s." % String(d.nome)])


func horta(c: Vector2i) -> void:
	var r := Casa.colher(m.jogador, "%s/%d,%d" % [m.mapa.id, c.x, c.y], int(Time.get_unix_time_from_system()), m.rng)
	if String(r.item) == "":
		m._toast("A horta ainda está crescendo: volte em %d h %02d min." % [int(r.falta_s) / 3600, (int(r.falta_s) % 3600) / 60], Tema.TEXTO_SUAVE)
	else:
		m._toast("Você colheu 1 %s." % m._nome_item(String(r.item)), Tema.BOM)
		m._autosalvar()


func _trofeus() -> void:
	var j: Jogador = m.jogador
	var linhas: Array = ["Estante de troféus:"]
	linhas.append("Insígnias: %d · Raids vencidas: %d · Vitórias: %d" % [j.insignias.size(), int(j.raid.get("vencidas", 0)), int(j.diario.get("vitorias", 0))])
	for t in Casa.titulos(j):
		linhas.append(t)
	m._dialogo(["\n".join(linhas)])


func _vitrine() -> void:
	var j: Jogador = m.jogador
	var raros: Array = []
	for mi in j.estabulo:
		if mi.cintilante or mi.raridade in ["lendaria", "suprema"]:
			raros.append(mi.nome_exibido() + (" ✦" if mi.cintilante else ""))
	m._dialogo(["Na vitrine: " + (", ".join(raros.slice(0, 8)) if not raros.is_empty() else "ainda vazia. Lendárias e Cintilantes aparecem aqui.")])


func _bonus(b: String, d: Dictionary) -> void:
	var j: Jogador = m.jogador
	var agora := int(Time.get_unix_time_from_system())
	match b:
		"fonte_mana":
			j.curar_time()
			m._toast("A Fonte de Mana curou o seu time.", Tema.BOM)
		"relogio_astral":
			var fendas: Array = m._acoes.fendas_abertas()
			var prontos := 0
			for mid in Rastreio.MAPAS:
				for t in Rastreio.mapa(mid).encontrar("@"):
					if Colecao.totem_pronto(j, "%s/%d,%d" % [mid, t.x, t.y], agora):
						prontos += 1
			m._dialogo(["Relógio Astral: %d fenda(s) de raid aberta(s) agora." % fendas.size(),
				"Totens prontos para girar nos 8 reinos: %d." % prontos])
		"arvore_cristal":
			if not Casa.usar_bonus_do_dia(j, b, agora):
				m._toast("A Árvore de Cristal já deu o fragmento de hoje.", Tema.TEXTO_SUAVE)
				return
			var time := j.time()
			if time.is_empty():
				return
			var alvo: Mistico = time[m.rng.randi_range(0, time.size() - 1)]
			var frag := Progressao.chave_fragmento(alvo.especie_id)
			j.inventario.adicionar(frag, 1)
			m._toast("A Árvore de Cristal deu 1 fragmento de %s." % alvo.nome_exibido(), Tema.BOM)
			m._autosalvar()
		"altar_elemental":
			m._dialogo(["Altar Elemental: hoje o elemento é %s. Místicos desse elemento ganham +10%% de XP." % Dados.nome_elemento(Casa.elemento_do_dia(agora))])
		"telescopio_dourado":
			var id := especie_rara_do_dia(agora)
			var zs := Rastreio.zonas_da_especie(id, j.nivel)
			var onde := "%s, %s" % [zs[0].reino, zs[0].zona] if not zs.is_empty() else "em lugar nenhum por enquanto"
			m._dialogo(["Telescópio Dourado: a espécie rara do dia é %s. Aparece em %s." % [String(Dados.especies[id].nome), onde]])
		_:
			m._dialogo(["%s. %s" % [String(d.nome), String(d.get("bonus_texto", ""))]])


static func especie_rara_do_dia(agora: int) -> String:
	var raras: Array = []
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.raridade) == "rara" and not e.has("festa") and e.get("na_natureza", true) != false and String(e.get("classe", "")) != "lutador":
			raras.append(id)
	raras.sort()
	return raras[Casa.dia(agora) % raras.size()] if not raras.is_empty() else "brasalim"


# ================================================================ Modo Decorar (M6)

func alternar_decorar() -> void:
	if decorando:
		sair_decorar()
	elif na_casa() and not m.bloqueado:
		decorando = true
		sel = -1
		novo = ""
		painel.visible = false
		_montar_barra()
		_montar_editor_topo()
		if m.hud_missao:
			m.hud_missao.get_parent().visible = false  # Editor limpo: só a casa
		m._hud_painel.visible = false  # a faixa do Editor passava por cima dele
		_aviso.visible = true
		_avisar("Escolha um móvel para mexer.", Tema.TEXTO_SUAVE)


func sair_decorar() -> void:
	var estava := decorando
	decorando = false
	sel = -1
	novo = ""
	if _barra:
		_barra.queue_free()
		_barra = null
	if _editor_topo:
		_editor_topo.queue_free()
		_editor_topo = null
	if estava and m.hud_missao:
		m.hud_missao.get_parent().visible = true
	if estava:
		m._hud_painel.visible = true
	if painel and na_casa():
		painel.visible = true
		if estava:
			atualizar_painel()
	if _aviso:
		_aviso.visible = false
	if m.mundo_cv:
		m.mundo_cv.queue_redraw()


func _avisar(t: String, cor := Tema.OURO) -> void:
	_aviso.text = t
	_aviso.add_theme_color_override("font_color", cor)


func _montar_barra() -> void:
	_barra = PanelContainer.new()
	_barra.position = Vector2(14, 162)
	_barra.custom_minimum_size = Vector2(300, 0)
	_barra.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.94), 12, Tema.OURO, 2, 10))
	_por_baixo_dos_modais(_barra)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_barra.add_child(v)
	v.add_child(Tema.label("Móveis guardados", 18, Tema.OURO, true))
	_lbl_aconchego = Tema.label("", 13, Color("#ffd98a"))
	v.add_child(_lbl_aconchego)
	_atualizar_lbl_aconchego()
	var info := Casa.info_nivel(Casa.nivel(m.jogador))
	v.add_child(Tema.label("Colocados: %d/%d · Baús: %d/%d" % [Casa.total_colocados(m.jogador), int(info.get("moveis", 0)),
		Casa.baus_colocados(m.jogador), int(info.get("baus", 0))], 13, Tema.TEXTO_SUAVE))
	var ob := OptionButton.new()
	ob.add_item("Todas as categorias")
	for c in Casa.catalogo().categorias:
		ob.add_item(String(c[1]))
	ob.item_selected.connect(func(i): _cat = "" if i == 0 else String(Casa.catalogo().categorias[i - 1][0]); _atualizar_inv())
	v.add_child(ob)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(290, 230)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_lista_inv = VBoxContainer.new()
	_lista_inv.custom_minimum_size = Vector2(276, 0)
	sc.add_child(_lista_inv)
	var hm := HBoxContainer.new()
	hm.add_theme_constant_override("separation", 6)
	for a in [["Girar", "girar"], ["Pintar", "pintar"], ["Guardar", "guardar"]]:
		var bm := Tema.botao(a[0], no_movel.bind(a[1]))
		bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bm.focus_mode = Control.FOCUS_NONE
		bm.add_theme_font_size_override("font_size", 14)
		hm.add_child(bm)
	v.add_child(hm)
	v.add_child(Tema.botao("Sair do Editor [F]", sair_decorar))
	_atualizar_inv()


func _atualizar_inv() -> void:
	if _lista_inv == null:
		return
	for n in _lista_inv.get_children():
		n.queue_free()
	var inv: Dictionary = Casa.estado(m.jogador).inventario_moveis
	if inv.is_empty():
		_lista_inv.add_child(Tema.label("Nada guardado. Compre na Loja de Móveis (Cidade de Ozne) ou guarde um móvel com Del.", 13, Tema.TEXTO_SUAVE))
		(_lista_inv.get_child(0) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(_lista_inv.get_child(0) as Label).custom_minimum_size = Vector2(270, 0)
		return
	for id in inv:
		var d := Casa.movel(String(id))
		if _cat != "" and String(d.get("categoria", "")) != _cat:
			continue
		var mid := String(id)
		var b := Tema.botao("%s  ×%d" % [d.get("nome", id), int(inv[id])], func(): _pegar_novo(mid))
		b.custom_minimum_size = Vector2(270, 34)
		b.toggle_mode = true
		b.button_pressed = novo == mid
		_lista_inv.add_child(b)


func _pegar_novo(id: String) -> void:
	novo = id
	sel = -1
	_avisar("Clique no chão para pôr: %s" % Casa.movel(id).get("nome", id))
	_atualizar_inv()


## Entrada do mouse e do teclado no Modo Decorar. Retorna true se consumiu o evento.
func entrada(ev: InputEvent) -> bool:
	if not decorando:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_F and na_casa() and not m.bloqueado:
			alternar_decorar()
			return true
		# carinho no pet: E perto dele, ou clique nele
		# (só enquanto ele quer carinho: depois, E e clique voltam a valer para o que está em volta)
		if na_casa() and pet_pos.x >= 0 and not m.bloqueado and Lar.pode_carinho(m.jogador, int(Time.get_unix_time_from_system())):
			var perto: bool = Vector2(m.pos).distance_to(pet_pos) < 1.6
			if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_E, KEY_SPACE] and perto:
				carinho_no_pet()
				return true
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if pet_rect.has_point(ev.position):
					carinho_no_pet()
					return true
		return false
	if ev is InputEventMouseMotion:
		cursor = Vector2i(((ev.position + m.camera) / m.T).floor())
		m.mundo_cv.queue_redraw()
		return false
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_F, KEY_ESCAPE:
				sair_decorar()
				return true
			KEY_R:
				no_movel("girar")
				return true
			KEY_T:
				no_movel("pintar")
				return true
			KEY_DELETE, KEY_BACKSPACE:
				no_movel("guardar")
				return true
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var c := Vector2i(((ev.position + Vector2(m.camera)) / float(m.T)).floor())
		clicar(c)
		return true
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		sel = -1
		novo = ""
		_atualizar_inv()
		m.mundo_cv.queue_redraw()
		return true
	return false


## Teclas R, T e Del e os botões do Editor: girar, pintar ou guardar o móvel escolhido.
func no_movel(o_que: String) -> void:
	if sel < 0:
		_avisar("Escolha um móvel da sala primeiro.", Tema.RUIM)
		return
	match o_que:
		"girar":
			Casa.girar(m.jogador, sel)
			reaplicar()
		"pintar":
			abrir_tinta(sel)
		"guardar":
			var mot := Casa.guardar(m.jogador, sel)
			if mot != "":
				_avisar(mot, Tema.RUIM)
				return
			sel = -1
			reaplicar()
			_atualizar_inv()
			_avisar("Guardado no inventário de móveis.")


## Clique numa célula: pega um móvel, solta o selecionado ou põe o novo.
func clicar(c: Vector2i) -> String:
	var j: Jogador = m.jogador
	var mot := ""
	if novo != "":
		mot = Casa.colocar(j, m.mapa.id, novo, c.x, c.y)
		if mot == "":
			if int(Casa.estado(j).inventario_moveis.get(novo, 0)) <= 0:
				novo = ""
			Companheiro.conferir_lar(j)
			reaplicar()
			_atualizar_inv()
			_avisar("Pronto! (clique com o botão direito para soltar a seleção)")
		else:
			_avisar(mot, Tema.RUIM)
		return mot
	if sel >= 0:
		var mv: Dictionary = Casa.estado(j).moveis[sel]
		if Vector2i(int(mv.x), int(mv.y)) == c:
			sel = -1
			return ""
		mot = Casa.mover(j, sel, c.x, c.y)
		if mot == "":
			sel = -1
			reaplicar()
			_avisar("Móvel no lugar novo.")
		else:
			_avisar(mot, Tema.RUIM)
		return mot
	var idx := movel_em(c)
	if idx >= 0:
		sel = idx
		_avisar("Pegou: %s. Clique no destino · R gira · T pinta · Del guarda" % Casa.movel(String(Casa.estado(j).moveis[idx].id)).get("nome", ""))
	m.mundo_cv.queue_redraw()
	return ""


func movel_em(c: Vector2i) -> int:
	var cs := Casa.estado(m.jogador)
	var achou := -1
	for i in Casa.moveis_em(m.jogador, m.mapa.id):
		var mv: Dictionary = cs.moveis[i]
		var w := int(Casa.movel(String(mv.id)).get("w", 1))
		if c.y == int(mv.y) and c.x >= int(mv.x) and c.x < int(mv.x) + w:
			if achou < 0 or not Casa.movel(String(mv.id)).get("chao", false):
				achou = i
	return achou


## M5 Galeria dos Lendários: cada vitrine mostra uma lendária, suprema ou cintilante do jogador.
func expostos() -> Array:
	var r: Array = []
	for mi in m.jogador.estabulo:
		if mi.raridade in ["lendaria", "suprema"] or mi.cintilante:
			r.append(mi)
	r.sort_custom(func(a, b): return int(a.raridade in ["lendaria", "suprema"]) > int(b.raridade in ["lendaria", "suprema"]))
	return r


var _cache_tex := {}


## Arte da criatura reduzida para o tamanho do mapa (evita o quadro branco de uma textura de 512 px desenhada pequena).
## Altura na tela (px) de uma criatura andando pela casa ou atrás do mago, pela altura dela em metros (varia
## por indivíduo). A escala é suave: 0,5 m = 67 px, 1 m = 98, 2,3 m = 155 e 3,4 m = 190 (o mago tem 72).
static func altura_na_casa(mi: Mistico) -> float:
	var h: float = mi.altura_m if mi.altura_m > 0.0 else float(Dados.especies.get(mi.especie_id, {}).get("altura_m", 1.0))
	return clampf(98.0 * pow(h, 0.55), 50.0, 190.0)


## A arte sem as margens vazias, já no tamanho em que vai ser desenhada (nítida, sem esticar na hora).
func _tex_na_casa(mi: Mistico, altura := 0.0) -> Texture2D:
	var alvo := altura if altura > 0.0 else altura_na_casa(mi)
	var giro := mi.cor_giro if mi.cintilante else 0.0
	var chave := "%s@%d@%.3f" % [mi.especie_id, roundi(alvo), giro]
	if not _cache_tex.has(chave):
		var caminho := "res://arte/criaturas/%s.png" % mi.especie_id
		var t: Texture2D = null
		if ResourceLoader.exists(caminho):
			var img: Image = (load(caminho) as Texture2D).get_image()
			if img:
				if img.is_compressed():
					img.decompress()
				img = img.get_region(img.get_used_rect())
				var s := minf(alvo / img.get_height(), alvo * 1.35 / img.get_width())  # as compridas não viram um trem
				img.resize(maxi(1, roundi(img.get_width() * s)), maxi(1, roundi(img.get_height() * s)), Image.INTERPOLATE_LANCZOS)
				if giro > 0.0:
					_girar_cor(img, giro)
				t = ImageTexture.create_from_image(img)
		_cache_tex[chave] = t
	return _cache_tex[chave]


## A cor do Cintilante direto nos pixels (mesma regra de shaders/cintilante.gdshaderinc).
static func _girar_cor(img: Image, giro: float) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.02 and p.s > 0.18 and p.v > 0.15:
				img.set_pixel(x, y, Color.from_hsv(fposmod(p.h + giro, 1.0), p.s, p.v, p.a))


## O companheiro que segue o mago (mundo e interiores).
func desenhar_seguidor(c: Control, mi: Mistico, cel: Vector2, olha: float, andando: bool) -> void:
	var tex := _tex_na_casa(mi)
	if tex == null:
		return
	var pulo: float = absf(sin(m._t * 9.0)) * 5.0 if andando else 1.0 + sin(m._t * 2.4)
	var r := _desenhar_na_casa(c, tex, cel, olha, false, pulo)
	if mi.cintilante:
		_estrelinhas(c, r)


func _estrelinhas(c: Control, r: Rect2) -> void:
	for k in 4:
		var f := fposmod(m._t * 0.6 + k * 0.27, 1.0)
		var p := r.position + Vector2(fposmod(k * 0.37 + floorf(m._t * 0.6 + k * 0.27) * 0.23, 1.0) * r.size.x, (0.15 + 0.2 * k) * r.size.y)
		var t := sin(f * PI) * 5.0
		var cor := Color(1.0, 0.9, 0.45, sin(f * PI))
		c.draw_line(p - Vector2(t, 0), p + Vector2(t, 0), cor, 2.0)
		c.draw_line(p - Vector2(0, t), p + Vector2(0, t), cor, 2.0)


## Desenha uma criatura no chão da casa: sombra, sprite pela base e transparência se tapar o mago. Devolve o retângulo.
func _desenhar_na_casa(c: Control, tex: Texture2D, cel: Vector2, olha: float, dorme: bool, pulo: float) -> Rect2:
	var T: float = m.T
	var tam := tex.get_size() * (Vector2(1.08, 0.87) if dorme else Vector2.ONE)
	var base: Vector2 = cel * T + Vector2(T / 2.0, T * 0.92) - m.camera
	c.draw_set_transform(base + Vector2(0, -2), 0.0, Vector2(1.0, 0.42))
	c.draw_circle(Vector2.ZERO, clampf(tam.x * 0.38, 13.0, 62.0), Color(0, 0, 0, 0.28))
	c.draw_set_transform(Vector2.ZERO)
	var r := Rect2(base - Vector2(tam.x / 2.0, tam.y + pulo), tam)
	var mago := Rect2(Vector2(m.pos_vis) * T - m.camera + Vector2(6, -20), Vector2(T - 12, T + 10))
	var alfa := 0.55 if cel.y > m.pos_vis.y and tam.y > 90.0 and r.intersects(mago) else 1.0
	# a arte olha para a esquerda; largura negativa espelha no mesmo lugar (a posição continua a da esquerda)
	var d := r if olha < 0 else Rect2(r.position, Vector2(-r.size.x, r.size.y))
	c.draw_texture_rect(tex, d, false, Color(1, 1, 1, alfa))
	return r


func _tex_criatura(especie_id: String) -> Texture2D:
	if not _cache_tex.has(especie_id):
		var caminho := "res://arte/criaturas/%s.png" % especie_id
		var t: Texture2D = null
		if ResourceLoader.exists(caminho):
			var img: Image = (load(caminho) as Texture2D).get_image()
			if img:
				if img.is_compressed():
					img.decompress()
				img.resize(96, 96, Image.INTERPOLATE_LANCZOS)
				t = ImageTexture.create_from_image(img)
		_cache_tex[especie_id] = t
	return _cache_tex[especie_id]


func _desenhar_galeria(c: Control) -> void:
	if m.mapa.id != "casa_mansao_galeria":
		return
	var lista := expostos()
	var k := 0
	var cs := Casa.estado(m.jogador)
	for i in Casa.moveis_em(m.jogador, m.mapa.id):
		if String(Casa.movel(String(cs.moveis[i].id)).get("acao", "")) != "vitrine" or k >= lista.size():
			continue
		var mi: Mistico = lista[k]
		k += 1
		var tex := _tex_criatura(mi.especie_id)
		if tex == null:
			continue
		var w := int(Casa.movel(String(cs.moveis[i].id)).get("w", 1))
		var T: float = m.T
		var centro: Vector2 = Vector2(int(cs.moveis[i].x) + w / 2.0, int(cs.moveis[i].y) - 0.55) * T - m.camera
		var tam := Vector2(46, 46) + Vector2.ONE * sin(m._t * 2.0 + k) * 1.5
		c.draw_circle(centro + Vector2(0, 6), 26, Color(1, 0.9, 0.5, 0.12) if not mi.cintilante else Color(0.6, 0.9, 1, 0.18))
		c.draw_texture_rect(tex, Rect2(centro - tam / 2.0, tam), false)


## Grade do chão, o móvel selecionado e o fantasma do que vai ser posto.
func desenhar(c: Control) -> void:
	if na_casa():
		_desenhar_galeria(c)
	if not decorando or not na_casa():
		return
	var T: float = m.T
	var b := Casa.base(m.mapa.id)
	for y in b.altura:
		for x in b.largura:
			if b.tile(Vector2i(x, y)) == ".":
				c.draw_rect(Rect2(Vector2(x, y) * T - m.camera, Vector2(T, T)), Color(1, 1, 1, 0.08), false, 1.0)
	var cs := Casa.estado(m.jogador)
	if sel >= 0 and sel < cs.moveis.size():
		var mv: Dictionary = cs.moveis[sel]
		var w := int(Casa.movel(String(mv.id)).get("w", 1))
		c.draw_rect(Rect2(Vector2(int(mv.x), int(mv.y)) * T - m.camera, Vector2(w * T, T)), Color(Tema.OURO, 0.35))
		c.draw_rect(Rect2(Vector2(int(mv.x), int(mv.y)) * T - m.camera, Vector2(w * T, T)), Tema.OURO, false, 3.0)
	var id := novo if novo != "" else (String(cs.moveis[sel].id) if sel >= 0 and sel < cs.moveis.size() else "")
	if id != "" and b.dentro(cursor):
		var ok := Casa.pode_colocar(m.jogador, m.mapa.id, id, cursor.x, cursor.y, sel if novo == "" else -1) == ""
		var w2 := int(Casa.movel(id).get("w", 1))
		var r: Rect2 = Rect2(Vector2(cursor) * T - m.camera, Vector2(w2 * T, T))
		c.draw_rect(r, Color(0.3, 1, 0.4, 0.3) if ok else Color(1, 0.2, 0.2, 0.3))
		var tex: Texture2D = m._textura(String(Casa.movel(id).sprite))
		if tex:
			var tam: Vector2 = Vector2(tex.get_size()) * float(m.ESC)
			c.draw_texture_rect(tex, Rect2(Vector2(r.position.x + r.size.x / 2.0 - tam.x / 2.0, r.end.y - tam.y), tam), false, Color(1, 1, 1, 0.55))


# ================================================================ armazém (M4)

func abrir_armazem() -> void:
	if m.bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.FUNDO, 0.96)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	raiz.set_meta("filtro", "")
	m._abrir_modal(raiz)
	_montar_armazem(raiz)


const FILTROS_ARMAZEM := [["", "Tudo"], ["selos", "Selos"], ["cura", "Poções"], ["frutas", "Frutas"], ["materiais", "Materiais"],
	["evolucao", "Evolução"], ["outros", "Outros"]]


func _filtro_item(item: String, f: String) -> bool:
	if f == "":
		return true
	var cat := Colecao.categoria(item)
	if f in ["selos", "cura", "frutas"]:
		return cat == f
	if f == "materiais":
		return Casa.eh_material(item) and not item.begins_with("pedra_") and not item.begins_with("frag_")
	if f == "evolucao":
		return item.begins_with("pedra_") or item.begins_with("frag_")
	return cat == "" and not Casa.eh_material(item)


func _montar_armazem(raiz: Control) -> void:
	for n in raiz.get_children():
		if n.has_meta("arm"):
			n.queue_free()
	var j: Jogador = m.jogador
	var f := String(raiz.get_meta("filtro", ""))
	var topo := VBoxContainer.new()
	topo.set_meta("arm", true)
	topo.position = Vector2(24, 12)
	raiz.add_child(topo)
	topo.add_child(Tema.label("Armazém da casa", 30, Tema.OURO, true))
	topo.add_child(Tema.label("Todos os baús abrem o mesmo estoque: %d / %d itens. Clique move 1; Shift+clique move tudo." % [Casa.itens_no_bau(j), Casa.capacidade(j)], 15, Tema.TEXTO_SUAVE))
	var hf := HBoxContainer.new()
	hf.add_theme_constant_override("separation", 6)
	topo.add_child(hf)
	for par in FILTROS_ARMAZEM:
		var b := Button.new()
		b.text = par[1]
		b.toggle_mode = true
		b.button_pressed = f == par[0]
		var chave: String = par[0]
		b.pressed.connect(func(): raiz.set_meta("filtro", chave); _montar_armazem(raiz))
		hf.add_child(b)
	hf.add_child(Tema.botao("Guardar materiais", func():
		var n := Casa.guardar_materiais(j)
		m._toast("%d materiais guardados." % n, Tema.BOM)
		_montar_armazem(raiz)))
	for lado in 2:
		var col := VBoxContainer.new()
		col.set_meta("arm", true)
		col.position = Vector2(24 + lado * 620, 140)
		raiz.add_child(col)
		col.add_child(Tema.label("Mochila  →" if lado == 0 else "←  Baú", 20, Tema.OURO, true))
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(600, 500)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(sc)
		var lista := VBoxContainer.new()
		lista.custom_minimum_size = Vector2(586, 0)
		sc.add_child(lista)
		var fonte: Dictionary = j.inventario.itens if lado == 0 else Casa.estado(j).bau
		var ids: Array = fonte.keys()
		ids.sort()
		for item in ids:
			if int(fonte[item]) <= 0 or not _filtro_item(String(item), f):
				continue
			var it := String(item)
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = "%s  ×%d" % [m._nome_item(it), int(fonte[item])]
			b.custom_minimum_size = Vector2(580, 32)
			var esq := lado == 0
			b.pressed.connect(func():
				var tudo := Input.is_key_pressed(KEY_SHIFT)
				var q := 0
				if esq:
					q = Casa.guardar_item(j, it, j.inventario.quantidade(it) if tudo else 1)
					if q == 0:
						m._toast("O armazém está cheio. Ponha mais baús (Loja de Móveis).", Tema.RUIM)
				else:
					q = Casa.retirar_item(j, it, int(Casa.estado(j).bau.get(it, 0)) if tudo else 1)
					if q == 0:
						m._toast("A mochila está cheia.", Tema.RUIM)
				_montar_armazem(raiz))
			lista.add_child(b)


# ================================================================ Loja de Móveis / Catálogo Arcano

func abrir_loja(titulo := "Loja de Móveis") -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.FUNDO, 0.96)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	raiz.set_meta("cat", "camas")
	raiz.set_meta("titulo", titulo)
	m._abrir_modal(raiz)
	_montar_loja(raiz)


func _montar_loja(raiz: Control) -> void:
	for n in raiz.get_children():
		if n.has_meta("lj"):
			n.queue_free()
	var j: Jogador = m.jogador
	var cat := String(raiz.get_meta("cat"))
	var topo := VBoxContainer.new()
	topo.set_meta("lj", true)
	topo.position = Vector2(24, 12)
	raiz.add_child(topo)
	topo.add_child(Tema.label(String(raiz.get_meta("titulo")), 30, Tema.OURO, true))
	topo.add_child(Tema.label("Aço Negro: %s · O que você nunca teve aparece em sombra. O botão Vender diz quanto a loja paga de volta." % Rotina.milhar(j.inventario.aco_negro), 15, Tema.TEXTO_SUAVE))
	var hc := GridContainer.new()
	hc.columns = 7
	hc.add_theme_constant_override("h_separation", 6)
	hc.add_theme_constant_override("v_separation", 6)
	topo.add_child(hc)
	for par in Casa.catalogo().categorias:
		var b := Button.new()
		b.text = String(par[1])
		b.toggle_mode = true
		b.button_pressed = cat == String(par[0])
		var chave := String(par[0])
		b.pressed.connect(func(): raiz.set_meta("cat", chave); _montar_loja(raiz))
		hc.add_child(b)
	var sc := ScrollContainer.new()
	sc.set_meta("lj", true)
	sc.position = Vector2(24, 196)
	sc.size = Vector2(1232, 446)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(sc)
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	sc.add_child(grade)
	var ids: Array = []
	for id in Casa.catalogo().moveis:
		if String(Casa.movel(id).categoria) == cat and (not Casa.movel(id).has("festa") or Casa.conhece(m.jogador, id)) \
				and (not Casa.movel(id).has("oficio") or Oficios.aberto(m.jogador, String(Casa.movel(id).oficio))):
			ids.append(id)  # móvel de festa só aparece para quem já trocou por ele; o de ofício, para quem abriu o ofício
	ids.sort_custom(func(a, b): return int(Casa.movel(a).preco) < int(Casa.movel(b).preco))
	for id in ids:
		grade.add_child(_cartao_movel(raiz, String(id)))


func _cartao_movel(raiz: Control, id: String) -> Control:
	var j: Jogador = m.jogador
	var d := Casa.movel(id)
	var conhece := Casa.conhece(j, id)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(298, 150)
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.16), 10, Tema.BORDA, 2, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(84, 84)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.texture = m._textura(String(d.sprite))
	if not conhece:
		img.modulate = Color(0.05, 0.04, 0.1)  # sombra: ainda não teve
	h.add_child(img)
	var v := VBoxContainer.new()
	h.add_child(v)
	var nome := Tema.label(String(d.nome), 15, Tema.OURO if conhece else Tema.TEXTO_SUAVE, true)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.custom_minimum_size = Vector2(190, 0)
	v.add_child(nome)
	var extra := "%s Aço" % Rotina.milhar(int(d.preco))
	if d.has("bau"):
		extra += " · +%d itens" % int(d.bau)
	if d.has("bonus_texto"):
		extra += "\n" + String(d.bonus_texto)
	var tem := int(Casa.estado(j).inventario_moveis.get(id, 0))
	if tem > 0:
		extra += "\nGuardado: %d" % tem
	var l := Tema.label(extra, 12, Tema.TEXTO_SUAVE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(190, 0)
	v.add_child(l)
	var hb := HBoxContainer.new()
	v.add_child(hb)
	var comprar := Tema.botao("Comprar", func():
		var mot := Casa.comprar(j, id)
		m._toast(mot if mot != "" else "Comprou: %s (Decorar [F] em casa)." % d.nome, Tema.RUIM if mot != "" else Tema.BOM)
		m._autosalvar()
		_montar_loja(raiz))
	comprar.disabled = j.inventario.aco_negro < int(d.preco) or not (d.has("oficio") or Oficina.movel_liberado(j, int(d.preco)))
	if not d.has("oficio") and not Oficina.movel_liberado(j, int(d.preco)):
		comprar.text = "🔒 Mural"
		comprar.tooltip_text = "Desbloqueie esta faixa de móveis no Mural da Oficina."
	if d.has("festa"):
		comprar.disabled = true
		comprar.text = Casa.origem_festa(d)[0]
		comprar.tooltip_text = Casa.origem_festa(d)[1]
	hb.add_child(comprar)
	if tem > 0:
		hb.add_child(Tema.botao("Vender (%s)" % Rotina.milhar(Casa.preco_venda(id)), func():
			Casa.vender(j, id)
			m._autosalvar()
			_montar_loja(raiz)))
	return p


# ================================================================ ampliar (M3)

func abrir_ampliar() -> void:
	if m.bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.FUNDO, 0.96)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	m._abrir_modal(raiz)
	_montar_ampliar(raiz)


## As 5 casas lado a lado: a sua em cores, as seguintes em sombra com o requisito (acréscimo de 14/12).
func _montar_ampliar(raiz: Control) -> void:
	for n in raiz.get_children():
		if n.has_meta("amp"):
			n.queue_free()
	var j: Jogador = m.jogador
	var nv := Casa.nivel(j)
	var v := VBoxContainer.new()
	v.set_meta("amp", true)
	v.position = Vector2(8, 14)  # os 5 cartões juntos têm 1.260 px
	v.add_theme_constant_override("separation", 8)
	raiz.add_child(v)
	v.add_child(Tema.label("Sua casa: %s, nível %d de 5" % [Casa.info_nivel(nv).nome, nv], 30, Tema.OURO, true))
	var sub := "Ao ampliar, os móveis que você pôs vão para o inventário de móveis; a casa nova já vem com o básico. Aço Negro: %s" % Rotina.milhar(j.inventario.aco_negro)
	var titulos := Casa.titulos(j)
	if not titulos.is_empty():
		sub += "\nTítulos de decorador que você já ganhou: " + ", ".join(titulos)
	v.add_child(Tema.label(sub, 15, Tema.TEXTO_SUAVE))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for d in Casa.dados().niveis:
		var n := int(d.nivel)
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(238, 520)
		p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2 if n == nv else Tema.PAINEL, 12, Tema.OURO if n == nv else Tema.BORDA, 2, 10))
		h.add_child(p)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 6)
		p.add_child(c)
		var img := TextureRect.new()
		img.custom_minimum_size = Vector2(216, 220)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		img.texture = m._textura(String(d.sprite))
		if n > nv:
			img.modulate = Color(0.06, 0.05, 0.12)  # sombra da casa que ainda não é sua
		c.add_child(img)
		c.add_child(Tema.label("%d. %s" % [n, d.nome] if n <= nv + 1 else "%d. ???" % n, 20, Tema.OURO if n <= nv else Tema.TEXTO, true))
		var info := "%d baús · %d móveis" % [int(d.baus), int(d.moveis)]
		if n > nv:
			info = "Mago nível %d\n%s Aço Negro\n" % [int(d.nivel_mago), Rotina.milhar(int(d.custo))] + info
		var li := Tema.label(info, 14, Tema.TEXTO_SUAVE)
		c.add_child(li)
		var lb := Tema.label(String(d.libera), 13, Tema.TEXTO)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(216, 0)
		c.add_child(lb)
		if n == nv:
			c.add_child(Tema.label("(a sua casa)", 14, Tema.BOM))
		elif n == nv + 1:
			var mot := Casa.pode_ampliar(j)
			var b := Tema.botao("Ampliar", func(): _ampliar(raiz))
			b.disabled = mot != ""
			c.add_child(b)
			if mot != "":
				var lm := Tema.label(mot, 13, Tema.RUIM)
				lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lm.custom_minimum_size = Vector2(216, 0)
				c.add_child(lm)


func _ampliar(raiz: Control) -> void:
	var j: Jogador = m.jogador
	if not Casa.ampliar(j):
		return
	Som.jingle("conquista_jingle")
	if Casa.nivel(j) == 2 and not j.missoes.has("m_lar"):
		Missoes.iniciar(j, "m_lar")
		Companheiro.conferir_lar(j)
	m._fechar_modal(raiz)
	m.salvar()
	m._toast("A casa virou %s!" % Casa.info_nivel(Casa.nivel(j)).nome, Tema.OURO)
	var info := Casa.info_nivel(Casa.nivel(j))
	var dentro := Casa.base(String(info.mapa))
	m._entrar_mapa(String(info.mapa), dentro.chegada)
	m._atualizar_hud()


# ================================================================ companheiro (M7)

func abrir_companheiro() -> void:
	if m.bloqueado:
		return
	var j: Jogador = m.jogador
	var atual := Companheiro.atual(j)
	var ops: Array = []
	if atual:
		ops.append({"texto": "Diário de %s" % atual.nome_exibido(), "sub": "Amizade %d/10 (%s)" % [Companheiro.nivel(j, atual.uid), Companheiro.nome_nivel(Companheiro.nivel(j, atual.uid))]})
	ops.append({"texto": "Escolher companheiro", "sub": "Do time ou do estábulo. A amizade de cada Místico fica guardada nele."})
	var i: int = await m._acoes.menu("Companheiro", "O companheiro mora em casa: anda pelos cômodos, dorme, come e ajuda na casa conforme o elemento. Dê 1 fruta e 1 carinho por dia (comedouro e bola).", ops)
	if i < 0:
		return
	if atual and i == 0:
		abrir_diario_companheiro()
		return
	await _escolher_companheiro()


func _escolher_companheiro() -> void:
	var j: Jogador = m.jogador
	var lista: Array = j.estabulo.duplicate()
	lista.sort_custom(func(a, b): return Companheiro.pontos(j, a.uid) > Companheiro.pontos(j, b.uid) or (Companheiro.pontos(j, a.uid) == Companheiro.pontos(j, b.uid) and a.nivel > b.nivel))
	lista = lista.slice(0, 10)
	var ops: Array = []
	for mi in lista:
		ops.append({"texto": "%s  (Nv %d)" % [mi.nome_exibido(), mi.nivel], "sub": "Amizade %d/10 · %s" % [Companheiro.nivel(j, mi.uid), " / ".join(mi.elementos.map(func(e): return Dados.nome_elemento(e)))]})
	var i: int = await m._acoes.menu("Quem vem morar em casa?", "Os 10 com mais amizade e nível.", ops)
	if i < 0:
		return
	Companheiro.escolher(j, lista[i])
	comp_pos = Vector2(-1, -1)
	m._toast("%s agora mora com você!" % lista[i].nome_exibido(), Tema.BOM)
	m._autosalvar()


func abrir_diario_companheiro() -> void:
	var j: Jogador = m.jogador
	var mi := Companheiro.atual(j)
	if mi == null:
		return
	var d := Companheiro.diario(j, mi.uid)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.FUNDO, 0.96)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var arte := ArteCriatura.new()
	arte.especie_id = mi.especie_id
	arte.position = Vector2(60, 90)
	arte.size = Vector2(320, 320)
	raiz.add_child(arte)
	var v := VBoxContainer.new()
	v.position = Vector2(420, 30)
	v.custom_minimum_size = Vector2(800, 0)
	v.add_theme_constant_override("separation", 6)
	raiz.add_child(v)
	var nv := Companheiro.nivel(j, mi.uid)
	v.add_child(Tema.label("Diário de %s" % mi.nome_exibido(), 32, Tema.OURO, true))
	v.add_child(Tema.label("Amizade %d/10 · %s · %d pontos" % [nv, Companheiro.nome_nivel(nv), Companheiro.pontos(j, mi.uid)], 18, Tema.TEXTO))
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(700, 14)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	barra.max_value = 1000
	barra.value = Companheiro.pontos(j, mi.uid)
	barra.show_percentage = false
	v.add_child(barra)
	var dias := int((Time.get_unix_time_from_system() - float(d.get("inicio", 0))) / 86400.0)
	var golpe := "—"
	var maior := 0
	for g in mi.estatisticas.get("golpes", {}):
		if int(mi.estatisticas.golpes[g]) > maior:
			maior = int(mi.estatisticas.golpes[g])
			golpe = String(g)
	for linha in ["Dias juntos: %d" % dias, "Batalhas juntos: %d · vitórias: %d" % [int(d.batalhas), int(d.vitorias)],
			"Capturas em que ajudou: %d" % int(d.capturas), "Golpe mais usado: %s" % golpe,
			"Maior dano: %d" % int(mi.estatisticas.get("maior_dano", d.get("maior_dano", 0))),
			"Reinos visitados juntos: %d" % (d.reinos as Dictionary).size()]:
		v.add_child(Tema.label(linha, 16, Tema.TEXTO))
	var tarefa: Array = Companheiro.TAREFAS.get(mi.elementos[0], Companheiro.TAREFAS.neutro)
	v.add_child(Tema.label("Em casa, %s %s." % [mi.nome_exibido(), tarefa[0]], 15, Tema.TEXTO_SUAVE))
	var benef := ["3: traz 1 fruta da horta por dia", "5: deixa 1 item comum na porta por dia", "7: +5% de XP para ele", "10: título Inseparável e anda atrás de você no mapa"]
	var lb := Tema.label("Presentes da amizade: " + " · ".join(benef), 13, Tema.TEXTO_SUAVE)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.custom_minimum_size = Vector2(780, 0)
	v.add_child(lb)
	v.add_child(Tema.label("Marcos:", 18, Tema.OURO, true))
	for mc in (d.marcos as Array).slice(-8):
		v.add_child(Tema.label("• %s  (%s)" % [mc.texto, mc.data], 14, Tema.TEXTO))
	m._abrir_modal(raiz)


# ---------------------------------------------------------------- companheiro andando pela casa

func atualizar_companheiro(dt: float) -> void:
	if not na_casa():
		return
	_atualizar_luz_jogador()
	_atualizar_pet(dt)
	moveis.processar(dt)
	if decorando:
		_t_aconchego -= dt
		if _t_aconchego <= 0.0:
			_t_aconchego = 0.5
			_atualizar_lbl_aconchego()
	var mi := Companheiro.atual(m.jogador)
	if mi == null:
		comp_pos = Vector2(-1, -1)
		return
	if _comp_uid != mi.uid or _comp_tex == null:
		_comp_uid = mi.uid
		_comp_tex = _tex_na_casa(mi)
		comp_pos = Vector2(-1, -1)
	if comp_pos.x < 0:
		var ch: Vector2i = m.mapa.chegada if m.mapa.chegada != Vector2i(-1, -1) else m.pos
		comp_pos = Vector2(_livre_perto(ch + Vector2i(1, -1)))
		comp_estado = "passear"
		comp_tempo = 2.0
	# anda pelo caminho, sem atravessar móveis
	if not comp_caminho.is_empty():
		var alvo := Vector2(comp_caminho[0])
		var dirv := alvo - comp_pos
		var passo := dt * 2.4
		if dirv.length() <= passo:
			comp_pos = alvo
			comp_caminho.remove_at(0)
		else:
			comp_pos += dirv.normalized() * passo
			if absf(dirv.x) > 0.01:
				comp_olha = signf(dirv.x)
		return
	comp_tempo -= dt
	if comp_tempo > 0.0:
		return
	_novo_estado(mi)


func _novo_estado(mi: Mistico) -> void:
	var perto: bool = Vector2(m.pos).distance_to(comp_pos) < 3.0
	var r: float = m.rng.randf()
	var estados := ["passear", "dormir", "comer", "brincar", "janela", "tarefa"]
	comp_estado = "seguir" if perto and r < 0.3 else estados[m.rng.randi_range(0, estados.size() - 1)]
	comp_tempo = m.rng.randf_range(6.0, 15.0)
	comp_balao = ""
	var alvo := Vector2i(-1, -1)
	match comp_estado:
		"seguir":
			alvo = m.pos + Vector2i(1, 0)
			comp_tempo = 3.0
		"dormir":
			alvo = _movel_com("cama")
			comp_balao = "Zz"
		"comer":
			alvo = _movel_com("comer")
			comp_balao = "♥"
		"brincar":
			alvo = _movel_com("brincar")
			comp_balao = "♪"
		"janela":
			alvo = Vector2i(m.rng.randi_range(2, m.mapa.largura - 3), 0)
			comp_balao = "…"
		"tarefa":
			var t: Array = Companheiro.TAREFAS.get(mi.elementos[0], Companheiro.TAREFAS.neutro)
			comp_balao = String(t[1])
			alvo = _movel_com("")
		_:
			alvo = Vector2i(m.rng.randi_range(1, m.mapa.largura - 2), m.rng.randi_range(3, m.mapa.altura - 2))
	if alvo == Vector2i(-1, -1):
		alvo = Vector2i(m.rng.randi_range(1, m.mapa.largura - 2), m.rng.randi_range(3, m.mapa.altura - 2))
	alvo = _livre_perto(alvo)
	var de := Vector2i(comp_pos.round())
	comp_caminho.clear()
	if alvo != de:
		comp_caminho.assign(m.mapa.caminho(de, alvo))


## Célula livre perto de um móvel com essa função de companheiro ("" = qualquer móvel).
func _movel_com(tipo: String) -> Vector2i:
	var cs := Casa.estado(m.jogador)
	var opcoes: Array[Vector2i] = []
	var pref: Array[Vector2i] = []
	var mi := Companheiro.atual(m.jogador)
	for i in Casa.moveis_em(m.jogador, m.mapa.id):
		var d := Casa.movel(String(cs.moveis[i].id))
		if tipo != "" and String(d.get("companheiro", "")) != tipo:
			continue
		var c := Vector2i(int(cs.moveis[i].x), int(cs.moveis[i].y) + 1)
		opcoes.append(c)
		if mi and Companheiro.prefere(mi, d):
			pref.append(c)
	var lista := pref if not pref.is_empty() else opcoes
	return lista[m.rng.randi_range(0, lista.size() - 1)] if not lista.is_empty() else Vector2i(-1, -1)


func _livre_perto(c: Vector2i) -> Vector2i:
	for raio in 6:
		for dy in range(-raio, raio + 1):
			for dx in range(-raio, raio + 1):
				var n := c + Vector2i(dx, dy)
				if m.mapa.passavel(n) and m.mapa.tile(n) != "E" and n != m.pos:
					return n
	return m.pos


func desenhar_companheiro(c: Control) -> void:
	if comp_pos.x < 0 or _comp_tex == null or not na_casa():
		return
	var andando := not comp_caminho.is_empty()
	var pulo: float = absf(sin(m._t * 9.0)) * 5.0 if andando else sin(m._t * 2.0) * 1.5
	var dormindo := comp_estado == "dormir" and comp_caminho.is_empty()
	var r := _desenhar_na_casa(c, _comp_tex, comp_pos, comp_olha, dormindo, maxf(0.0, pulo))
	if comp_balao != "" and comp_caminho.is_empty():
		var p: Vector2 = Vector2(r.get_center().x + 14, r.position.y - 12 + sin(m._t * 3.0) * 2)
		c.draw_circle(p, 13, Color(1, 1, 1, 0.92))
		c.draw_string(m.get_theme_default_font(), p + Vector2(-9, 5), comp_balao, HORIZONTAL_ALIGNMENT_CENTER, 18, 13, Color(0.2, 0.1, 0.3))


# ================================================================ Painel do Lar

## Monta o Painel do Lar: nome e nível da casa, Aconchego, o pet e os botões com ícone.
func atualizar_painel() -> void:
	if _painel_v == null:
		return
	for c in _painel_v.get_children():
		c.queue_free()
	var j: Jogador = m.jogador
	var inf := Casa.info_nivel(Casa.nivel(j))
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	topo.add_child(Tema.icone_item("ramo_casa", 44))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.add_child(Tema.label(String(inf.get("nome", "Casa")), 21, Tema.OURO, true))
	tv.add_child(Tema.label("Casa nível %d de 5" % Casa.nivel(j), 13, Tema.TEXTO_SUAVE))
	topo.add_child(tv)
	_painel_v.add_child(topo)
	# Aconchego
	var pts := Lar.aconchego(j)
	var n := Lar.nivel_aconchego(j)
	var prox := Lar.proximo_aconchego(j)
	_painel_v.add_child(Tema.label("Aconchego: %s  ·  %d%s" % [Lar.nome_aconchego(n), pts, (" / %d" % prox) if prox > 0 else ""], 14, Color("#ffd98a")))
	var barra := ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(236, 8)
	var ini := int(Lar.cfg().aconchego.niveis[n][0])
	barra.max_value = maxf(1.0, float(prox - ini)) if prox > 0 else 1.0
	barra.value = float(pts - ini) if prox > 0 else 1.0
	barra.add_theme_stylebox_override("fill", Tema.caixa(Color("#ffb347"), 4))
	barra.add_theme_stylebox_override("background", Tema.caixa(Color(0, 0, 0, 0.4), 4))
	_painel_v.add_child(barra)
	# pet
	var p := Lar.pet(j)
	var hp := HBoxContainer.new()
	hp.add_theme_constant_override("separation", 8)
	if p:
		var tr := TextureRect.new()
		tr.texture = _tex_criatura(p.especie_id)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(40, 40)
		hp.add_child(tr)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	pv.add_child(Tema.label(("Pet: %s  %s" % [p.nome_exibido(), "♥".repeat(mini(5, (Lar.afeto(j) + 1) / 2))]) if p else "Sem pet", 14, Tema.TEXTO, true))
	var lb := Tema.label(Lar.texto_bonus(j), 12, Tema.BOM if p else Tema.TEXTO_SUAVE)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.custom_minimum_size = Vector2(190 if p else 236, 0)
	pv.add_child(lb)
	hp.add_child(pv)
	_painel_v.add_child(hp)
	# botões com ícone, 2 por linha
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for b in [["movel_editor", "Editor [F]", alternar_decorar], ["bau_madeira", "Armazém", abrir_armazem],
			["cama_pet", "Morador", abrir_pet], ["ramo_casa", "Ampliar", abrir_ampliar],
			["trevo_dourado", "Companheiro", abrir_companheiro], ["clima_casa", "Luz", _ciclar_clima],
			["piso_parede", "Piso/Parede", abrir_decoracao], ["modo_foto", "Foto [Z]", func(): m.abrir_foto()]]:
		g.add_child(_botao_icone(b[0], b[1], b[2]))
	_painel_v.add_child(g)
	var of := _botao_icone("cozinha_arcana", "Ofícios: cozinhar, forjar e plantar", func(): m.abrir_oficios())
	of.custom_minimum_size = Vector2(236, 40)
	of.add_theme_font_size_override("font_size", 13)
	var colher := Oficios.avisos(j, int(Time.get_unix_time_from_system()))
	if colher > 0:
		of.text = "Ofícios: %d para colher!" % colher
	_painel_v.add_child(of)
	var sair := Tema.botao("Sair de casa  [L]", func(): m.ir_para_casa())
	sair.custom_minimum_size = Vector2(236, 36)
	sair.add_theme_font_size_override("font_size", 14)
	_painel_v.add_child(sair)


func _botao_icone(icone: String, texto: String, f: Callable) -> Button:
	var b := Tema.botao(texto, f)
	b.custom_minimum_size = Vector2(115, 36)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 14)
	var p := "res://arte/itens/%s.png" % icone
	if ResourceLoader.exists(p):
		b.icon = load(p)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 24)
	else:
		b.text = {"movel_editor": "✎ ", "clima_casa": "☀ "}.get(icone, "") + texto
	return b


# ================================================================ clima da casa

func aplicar_clima() -> void:
	if _luz == null:
		return
	var em_casa := na_casa()
	var c := Lar.clima(m.jogador)
	_luz.visible = em_casa and c != "natural"
	_luz.color = Lar.cor_clima(m.jogador)
	_luz_jogador.visible = em_casa and c in ["noite", "velas"]
	_luz_jogador.modulate = Color("#9fb4ff") if c == "noite" else Color.WHITE


func _ciclar_clima() -> void:
	var ids: Array = Lar.cfg().climas.keys()
	var i := ids.find(Lar.clima(m.jogador))
	Lar.definir_clima(m.jogador, String(ids[(i + 1) % ids.size()]))
	aplicar_clima()
	m._toast("Luz da casa: %s" % String(Lar.cfg().climas[Lar.clima(m.jogador)].nome), Tema.OURO)
	m._autosalvar()


func abrir_decoracao() -> void:
	if m.bloqueado or not Decoracao.aceita(m.mapa.casca):
		return
	var t := TelaDecoracao.new()
	t.jogador = m.jogador
	t.comodo = m.mapa.id
	t.casca = m.mapa.casca
	t.mudou.connect(func():
		m._montar_chao()
		m.mundo_cv.queue_redraw()
		m._autosalvar())
	m._abrir_modal(t)


func abrir_tinta(idx: int) -> void:
	if m.bloqueado:
		return
	var t := TelaTinta.new()
	t.jogador = m.jogador
	t.idx = idx
	t.pintou.connect(func(tinta: String):
		var mot := Decoracao.pintar(m.jogador, idx, tinta)
		m._fechar_modal(t)
		reaplicar()
		_avisar(mot if mot != "" else "Pintado!", Tema.RUIM if mot != "" else Tema.OURO)
		m._autosalvar())
	m._abrir_modal(t)


func _atualizar_luz_jogador() -> void:
	if _luz_jogador and _luz_jogador.visible:
		var centro: Vector2 = Vector2(m.pos) * m.T + Vector2(m.T, m.T) * 0.5 - m.camera
		_luz_jogador.position = centro - _luz_jogador.size * 0.5 + Vector2(sin(m._t * 7.0), cos(m._t * 5.0)) * 2.0


func _atualizar_lbl_aconchego() -> void:
	if _lbl_aconchego:
		var j: Jogador = m.jogador
		var prox := Lar.proximo_aconchego(j)
		_lbl_aconchego.text = "Aconchego %d · %s%s" % [Lar.aconchego(j), Lar.nome_aconchego(Lar.nivel_aconchego(j)),
			("  (próximo: %d)" % prox) if prox > 0 else ""]


## Faixa do Editor no topo: o que cada tecla faz e o clima.
func _montar_editor_topo() -> void:
	_editor_topo = PanelContainer.new()
	_editor_topo.position = Vector2(560, 14)  # no lugar do pergaminho da missão, escondido no Editor
	_editor_topo.custom_minimum_size = Vector2(700, 0)
	_editor_topo.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.94), 12, Color("#b58cff"), 2, 8))
	_por_baixo_dos_modais(_editor_topo)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_editor_topo.add_child(v)
	var t := Tema.label("✎  EDITOR DA CASA", 18, Color("#d7c2ff"), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var dica := Tema.label("Clique: pegar / soltar  ·  R: girar  ·  T: pintar  ·  Del: guardar  ·  F ou Esc: sair", 12, Tema.TEXTO_SUAVE)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dica)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	var pp := Tema.botao("Piso e parede", abrir_decoracao)
	pp.custom_minimum_size = Vector2(0, 28)
	pp.add_theme_font_size_override("font_size", 11)
	h.add_child(pp)
	h.add_child(Tema.label("Luz:", 13, Tema.TEXTO))
	for id in Lar.cfg().climas:
		var cid := String(id)
		var b := Tema.botao(String(Lar.cfg().climas[cid].get("curto", Lar.cfg().climas[cid].nome)), func():
			Lar.definir_clima(m.jogador, cid)
			aplicar_clima()
			m._autosalvar()
			_editor_topo.queue_free()
			_montar_editor_topo())
		b.custom_minimum_size = Vector2(0, 28)
		b.add_theme_font_size_override("font_size", 11)
		b.toggle_mode = true
		b.button_pressed = Lar.clima(m.jogador) == cid
		h.add_child(b)
	v.add_child(h)


# ================================================================ pet da casa

## Em casa, a criatura que é pet ou companheiro de casa já anda solta: não aparece de novo atrás do mago.
func mora_aqui(uid: String) -> bool:
	return na_casa() and ((pet_pos.x >= 0 and uid == _pet_uid) or (comp_pos.x >= 0 and uid == _comp_uid))


func carinho_no_pet() -> void:
	var t := Lar.carinho(m.jogador, int(Time.get_unix_time_from_system()))
	if t == "":
		return
	pet_balao = "♥"
	pet_balao_t = 3.0
	pet_caminho.clear()
	pet_tempo = 3.0
	m._toast(t, Color("#ff9ec7"))
	atualizar_painel()
	m._autosalvar()


func _atualizar_pet(dt: float) -> void:
	var p := Lar.pet(m.jogador)
	if p == null:
		pet_pos = Vector2(-1, -1)
		return
	if _pet_uid != p.uid or _pet_tex == null:
		_pet_uid = p.uid
		_pet_tex = _tex_na_casa(p)
		pet_pos = Vector2(-1, -1)
	if pet_pos.x < 0:
		var ch: Vector2i = m.mapa.chegada if m.mapa.chegada != Vector2i(-1, -1) else m.pos
		pet_pos = Vector2(_livre_perto(ch + Vector2i(-2, -2)))
		pet_tempo = 1.5
	pet_balao_t -= dt
	if pet_balao_t <= 0.0 and pet_balao == "♥":
		pet_balao = ""
	if not pet_caminho.is_empty():
		var alvo := Vector2(pet_caminho[0])
		var dirv := alvo - pet_pos
		var passo := dt * 2.8
		if dirv.length() <= passo:
			pet_pos = alvo
			pet_caminho.remove_at(0)
		else:
			pet_pos += dirv.normalized() * passo
			if absf(dirv.x) > 0.01:
				pet_olha = signf(dirv.x)
		return
	pet_tempo -= dt
	if pet_tempo > 0.0:
		return
	# próximo passeio: às vezes vem até o mago, às vezes dorme, às vezes passeia
	var r: float = m.rng.randf()
	pet_dorme = false
	var alvo_c := Vector2i(-1, -1)
	if r < 0.35:
		alvo_c = m.pos + Vector2i(-1 if m.rng.randf() < 0.5 else 1, 0)
		pet_tempo = 4.0
		if Lar.pode_carinho(m.jogador, int(Time.get_unix_time_from_system())):
			pet_balao = "?"  # quer carinho
	elif r < 0.5:
		pet_dorme = true
		pet_tempo = m.rng.randf_range(8.0, 14.0)
		pet_balao = "Zz"
		return
	else:
		alvo_c = Vector2i(m.rng.randi_range(1, m.mapa.largura - 2), m.rng.randi_range(3, m.mapa.altura - 2))
		pet_tempo = m.rng.randf_range(3.0, 7.0)
		if pet_balao != "?":
			pet_balao = ""
	alvo_c = _livre_perto(alvo_c)
	var de := Vector2i(pet_pos.round())
	_andar_ate(de, alvo_c)


func _andar_ate(de: Vector2i, alvo: Vector2i) -> void:
	pet_caminho.clear()
	if alvo != de:
		pet_caminho.assign(m.mapa.caminho(de, alvo))


## O pet larga o que está fazendo e vem deitar perto (Lareira).
func pet_vem_para(c: Vector2i) -> void:
	if pet_pos.x < 0:
		return
	var alvo := _livre_perto(c + Vector2i(1, 0))
	var de := Vector2i(pet_pos.round())
	_andar_ate(de, alvo)
	pet_dorme = true
	pet_tempo = 16.0
	pet_balao = "Zz"


func desenhar_pet(c: Control) -> void:
	if pet_pos.x < 0 or _pet_tex == null or not na_casa():
		return
	var andando := not pet_caminho.is_empty()
	var pulo: float = absf(sin(m._t * 10.0)) * 6.0 if andando else (0.0 if pet_dorme else sin(m._t * 2.4) * 1.5)
	pet_rect = _desenhar_na_casa(c, _pet_tex, pet_pos, pet_olha, pet_dorme, maxf(0.0, pulo))
	if Lar.pet(m.jogador) and Lar.pet(m.jogador).cintilante:
		_estrelinhas(c, pet_rect)
	if pet_balao != "" and not andando:
		var p: Vector2 = Vector2(pet_rect.get_center().x + 14, pet_rect.position.y - 12 + sin(m._t * 3.0) * 2)
		var cor := Color("#ffd6e8") if pet_balao == "♥" else Color(1, 1, 1, 0.92)
		c.draw_circle(p, 13, cor)
		c.draw_string(m.get_theme_default_font(), p + Vector2(-9, 5), pet_balao, HORIZONTAL_ALIGNMENT_CENTER, 18, 13, Color("#c0306a") if pet_balao == "♥" else Color(0.2, 0.1, 0.3))


## Tela do Pet da Casa: o pet atual (bônus, afeto, carinho, remover) e as criaturas fora do time para escolher.
func abrir_pet() -> void:
	if m.bloqueado:
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.set_meta("tela_pet", true)
	_montar_pet(raiz)
	m._abrir_modal(raiz)


func _montar_pet(raiz: Control) -> void:
	for c in raiz.get_children():
		if not c.has_meta("fechar_modal"):
			c.queue_free()
	var j: Jogador = m.jogador
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.03, 0.08, 0.92)
	fundo.size = Vector2(1280, 720)
	raiz.add_child(fundo)
	var titulo := Tema.label("Morador da casa", 32, Tema.OURO, true)
	titulo.position = Vector2(40, 22)
	raiz.add_child(titulo)
	var sub := Tema.label("Uma criatura fora do time mora em casa: dá bônus pelo elemento, ganha afeto com carinho (1 por dia, [E] perto dela) e traz um presente por dia.", 15, Tema.TEXTO_SUAVE)
	sub.position = Vector2(42, 70)
	sub.size = Vector2(1200, 24)
	raiz.add_child(sub)
	# ficha do pet atual
	var ficha := PanelContainer.new()
	ficha.position = Vector2(40, 110)
	ficha.custom_minimum_size = Vector2(360, 520)
	ficha.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 14, Color("#ff9ec7"), 2, 14))
	raiz.add_child(ficha)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 8)
	ficha.add_child(fv)
	var p := Lar.pet(j)
	if p:
		var a := ArteCriatura.new()
		a.de_mistico(p)
		a.custom_minimum_size = Vector2(330, 230)
		fv.add_child(a)
		fv.add_child(Tema.label(p.nome_exibido() + "   Nv %d" % p.nivel, 24, Tema.TEXTO, true))
		var afe := Lar.afeto(j)
		fv.add_child(Tema.label("Afeto  " + "♥".repeat(afe) + "♡".repeat(int(Lar.cfg().pet.afeto_max) - afe), 18, Color("#ff9ec7")))
		var bl := Tema.label("Bônus: " + Lar.texto_bonus(j), 17, Tema.BOM, true)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.custom_minimum_size = Vector2(330, 0)
		fv.add_child(bl)
		var det := Tema.label("Cresce com a raridade, o Aconchego da casa (%s), o afeto%s." % [
			Lar.nome_aconchego(Lar.nivel_aconchego(j)), " e a Cama do Companheiro (×1,5)" if Lar.tem_cama_pet(j) else " e a Cama do Companheiro da Oficina"], 13, Tema.TEXTO_SUAVE)
		det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		det.custom_minimum_size = Vector2(330, 0)
		fv.add_child(det)
		var agora := int(Time.get_unix_time_from_system())
		var bc := Tema.botao("Fazer carinho ♥" if Lar.pode_carinho(j, agora) else "Carinho feito hoje ♥", func():
			carinho_no_pet()
			_montar_pet(raiz), true)
		bc.disabled = not Lar.pode_carinho(j, agora)
		fv.add_child(bc)
		fv.add_child(Tema.botao_sair("Tirar de casa", func():
			Lar.remover_pet(j)
			pet_pos = Vector2(-1, -1)
			atualizar_painel()
			m._autosalvar()
			_montar_pet(raiz)))
	else:
		fv.add_child(Tema.label("Sem pet ainda", 24, Tema.TEXTO, true))
		var e := Tema.label("Escolha ao lado. O bônus depende do elemento:\n\n• Fogo, Pedra, Metal: + Aço Negro\n• Água, Neutro: + XP das criaturas\n• Floresta, Pântano: + Pó Arcano\n• Vento, Neve: ovos chocam mais rápido\n• Elétrico: + XP do mago", 15, Tema.TEXTO_SUAVE)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size = Vector2(330, 0)
		fv.add_child(e)
	# lista para escolher
	var lt := Tema.label("Escolher um pet (criaturas fora do time)", 18, Tema.OURO, true)
	lt.position = Vector2(430, 110)
	raiz.add_child(lt)
	var campo := LineEdit.new()
	campo.placeholder_text = "Buscar nome e Enter"
	campo.text = _pet_busca
	campo.clear_button_enabled = true
	campo.position = Vector2(990, 102)
	campo.size = Vector2(250, 36)
	campo.text_submitted.connect(func(x: String):
		_pet_busca = x.strip_edges()
		_montar_pet(raiz))
	campo.text_changed.connect(func(x: String):
		if x == "" and _pet_busca != "":
			_pet_busca = ""
			_montar_pet(raiz))
	raiz.add_child(campo)
	var sc := ScrollContainer.new()
	sc.position = Vector2(430, 144)
	sc.size = Vector2(810, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(sc)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	sc.add_child(g)
	var lista: Array = j.estabulo.filter(func(x): return not x.uid in j.time_ids)
	var vazia := "Todas as suas criaturas estão no time. Capture mais para ter um pet!"
	if _pet_busca != "":
		lista = lista.filter(func(x): return _pet_busca.to_lower() in x.nome_exibido().to_lower() or _pet_busca.to_lower() in x.nome.to_lower())
		vazia = "Nenhuma criatura com esse nome."
	lista.sort_custom(func(a, b): return a.favorito if a.favorito != b.favorito else a.pm() > b.pm())  # favoritas na frente
	if lista.is_empty():
		var vz := Tema.label(vazia, 15, Tema.TEXTO_SUAVE)
		g.add_child(vz)
	for mi in lista.slice(0, 60):
		var cand: Mistico = mi
		var b := Button.new()
		b.custom_minimum_size = Vector2(152, 150)
		b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2 if not (p and p.uid == cand.uid) else Color("#5a2d4a"), 10, Tema.cor_elemento(String(cand.elementos[0])) if not cand.elementos.is_empty() else Tema.OURO, 2))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2f66"), 10, Tema.OURO, 2))
		b.pressed.connect(func():
			var mot := Lar.escolher_pet(j, cand)
			if mot != "":
				m._toast(mot, Tema.RUIM)
				return
			pet_pos = Vector2(-1, -1)
			atualizar_painel()
			m._autosalvar()
			_montar_pet(raiz))
		var bv := VBoxContainer.new()
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.position = Vector2(6, 4)
		bv.size = Vector2(140, 142)
		bv.add_theme_constant_override("separation", 0)
		var tr := TextureRect.new()
		tr.texture = _tex_criatura(cand.especie_id)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(140, 84)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(tr)
		var ln := Tema.label(cand.nome_exibido(), 14, Tema.TEXTO, true)
		ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(ln)
		var lb2 := Tema.label("+ " + String(Lar.tipo_bonus(cand)[1]), 11, Tema.BOM)
		lb2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb2.custom_minimum_size = Vector2(140, 0)
		lb2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(lb2)
		b.add_child(bv)
		g.add_child(b)
	call_deferred("_fechar_na_frente", raiz)


func _fechar_na_frente(raiz: Control) -> void:
	if is_instance_valid(raiz):
		for c in raiz.get_children():
			if c.has_meta("fechar_modal"):
				raiz.move_child(c, -1)
