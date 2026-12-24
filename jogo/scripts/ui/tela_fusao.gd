class_name TelaFusao
extends Control
## Fusão de Espíritos: as cópias guardadas de um grau vão para o círculo e podem sair como um espírito do grau
## acima. Falhou, volta uma do mesmo grau e a Promessa anda; na Promessa cheia, a próxima é garantida.
## Regras em Espiritos.fundir e receita em espiritos.json → fusao.

signal mudou
signal fechou
signal outra  # ir para a outra fusão (espíritos <-> relíquias)

const C := Vector2(424, 306)
const RAIO := 168.0
const VAGA := 112.0
const GIRO_S := 1.35

var jogador: Jogador
var grau := "incomum"
var vagas: Array = []  # ids das cópias no círculo
var fase := "escolha"  # escolha, girando, resultado
var res: Dictionary = {}  # última fusão
var varios: Array = []  # resultados do "Fundir tudo"
var _t := 0.0
var _t_fase := 0.0
var _parts: Array = []  # [pos, vel, vida, tam, cor]
var _rng := RandomNumberGenerator.new()
var _fundo: Texture2D
var _brilho: Texture2D
var _chama: Texture2D
var _palco: Control
var _nos_vaga: Array = []
var _alvo: TextureRect
var _msg := ""
var pergunta: ColorRect  # confirmação do "Fundir tudo"
var _mostra: Array = []  # ids que giram no círculo (as peças já foram gastas)
var btn_fundir: Button  # testes
var btn_tudo: Button
var btn_ok: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_brilho = load("res://arte/efeitos/brilho.png")
	_chama = load("res://arte/efeitos/chama.png")
	if ResourceLoader.exists("res://arte/reinos/espiritos_fundo.png"):
		_fundo = load("res://arte/reinos/espiritos_fundo.png")
	if not grau in _ordem():
		grau = _ordem()[0]
	for r in _ordem():  # abre no primeiro grau que já dá para fundir
		if _prontas(r) > 0:
			grau = r
			break
	_montar()


# ---------------------------------------------------------------- o que se funde (TelaFusaoReliquias troca estas)
# `v` é o que ocupa uma vaga: aqui o id do espírito; nas relíquias, o uid da peça.

func _palavras() -> Dictionary:
	return {"titulo": "Fusão de Espíritos", "outra": "Relíquias", "um": "espírito", "varios": "espíritos", "icone": "espirito_",
		"guardado": "guardado", "novo": "um", "sai": "sair um espírito", "este": "o espírito",
		"plural": {"incomum": "incomuns", "raro": "raros", "epico": "épicos", "lendario": "lendários"},
		"regra": "Só os repetidos entram aqui. O espírito que você usa nunca é gasto. Toque para pôr no círculo.",
		"lendario": "%d lendários repetidos chamam um que ainda falta",
		"onde": "Eles caem em batalhas, capturas, totens, mina, torres, raids e baús.", "dica": "",
		"po": "+%d Pó Espiritual, que sobe as estrelas dos seus espíritos."}


func _ordem() -> Array:
	return Espiritos.ORDEM


func _receita() -> Dictionary:
	return Espiritos.receita(grau)


func _prontas(r: String) -> int:
	return Espiritos.fusoes_prontas(jogador, r)


func _total(r: String) -> int:
	return Espiritos.total_copias(jogador, r)


func _falta() -> int:
	return Espiritos.falta_promessa(jogador, grau)


func _cor(r: String) -> Color:
	return Color(String(Espiritos.cfg().raridades[r].cor))


func _nome(r: String) -> String:
	return String(Espiritos.cfg().raridades[r].nome)


func _imagem(id: String) -> Texture2D:
	return TelaEspiritos.arte(id)


func _nome_de(id: String) -> String:
	return String(Espiritos.dados(id).nome)


func _id_da_vaga(v: String) -> String:
	return v


func _efeito_novo(id: String) -> String:
	return "  ·  ".join(Espiritos.textos_efeitos(id, 1))


func _escolher(ja: Array) -> Array:
	return Espiritos.escolher_copias(jogador, grau, ja)


func _fundir_um() -> Dictionary:
	return Espiritos.fundir(jogador, grau, vagas, _rng)


func _fundir_muitos() -> Array:
	return Espiritos.fundir_tudo(jogador, grau, _rng)


func _po_das_vagas() -> int:
	var po := 0
	for id in vagas:
		po += int(Espiritos.raridade(String(id)).duplicata_po)
	return po


func _desfazer() -> int:
	return Espiritos.desfazer(jogador, vagas)


## Cartas da direita: [{id, resta, tem, pegar (vaga que entra ao tocar), nota}].
func _guardados() -> Array:
	var ids := Espiritos.lista().filter(func(e): return String(e.raridade) == grau).map(func(e): return String(e.id))
	ids.sort_custom(func(a, b): return Espiritos.copias(jogador, a) > Espiritos.copias(jogador, b))
	return ids.map(func(id): return {"id": id, "resta": Espiritos.copias(jogador, id) - vagas.count(id), "tem": jogador.espiritos.has(id), "pegar": id, "nota": ""})


## Só para a animação do "Fundir tudo": peças do grau que o mago já tem.
func _amostra() -> Array:
	var ids := jogador.espiritos.keys().filter(func(i): return String(Espiritos.dados(String(i)).get("raridade", "")) == grau)
	var r: Array = []
	for i in int(_receita().usa):
		r.append(String(ids[i % ids.size()]))
	return r


func _carta_premio(id: String, n: int, r: String) -> Dictionary:
	return {"espirito": id, "nome": _nome_de(id), "qtd": n, "cor": _cor(r).to_html(false)}


# ---------------------------------------------------------------- montagem

func _montar() -> void:
	if is_instance_valid(_palco):
		_palco.queue_free()
	_nos_vaga = []
	btn_fundir = null
	btn_tudo = null
	btn_ok = null
	_palco = Control.new()
	_palco.size = Vector2(1280, 720)
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_palco)
	if fase == "resultado" and not varios.is_empty():
		_montar_varios()
		return
	_texto(String(_palavras().titulo), 30, Tema.OURO, Rect2(28, 12, 500, 42), HORIZONTAL_ALIGNMENT_LEFT)
	_montar_vagas()
	if fase == "resultado":
		_montar_resultado()
		return
	if fase == "girando":
		return
	_montar_graus()
	_montar_chance()
	_montar_copias()
	var fechar := Tema.botao("Voltar [Esc]", func(): fechou.emit())
	fechar.position = Vector2(1110, 12)
	fechar.size = Vector2(150, 42)
	_palco.add_child(fechar)
	var ir := Tema.botao("Fusão de " + String(_palavras().outra), func(): outra.emit())
	ir.position = Vector2(846, 12)
	ir.size = Vector2(250, 42)
	_palco.add_child(ir)


func _texto(s: String, tam: int, c: Color, r: Rect2, al := HORIZONTAL_ALIGNMENT_CENTER, pai: Control = null) -> Label:
	var l := Tema.label(s, tam, c, true)
	l.horizontal_alignment = al
	l.position = r.position
	l.size = r.size
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(pai if pai else _palco).add_child(l)
	return l


func _montar_graus() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.position = Vector2(28, 62)
	_palco.add_child(h)
	for r in _ordem():
		var n := _prontas(r)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(190, 52)
		var c := _cor(r)
		b.add_theme_stylebox_override("normal", Tema.caixa(Color(Tema.PAINEL_2.lerp(c, 0.28 if r == grau else 0.0), 0.94), 12, c if r == grau else Color(c, 0.45), 3 if r == grau else 2, 4))
		b.add_theme_stylebox_override("hover", Tema.caixa(Tema.PAINEL_2.lerp(c, 0.35), 12, Tema.OURO, 2, 4))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16122a"), 12, Tema.OURO, 2, 4))
		b.pressed.connect(func():
			grau = r
			vagas = []
			_msg = ""
			Som.efeito("ui_clique")
			_montar())
		h.add_child(b)
		var ic := Tema.icone_item(String(_palavras().icone) + r, 38)
		ic.position = Vector2(8, 7)
		b.add_child(ic)
		_texto(_nome(r), 16, c.lightened(0.3), Rect2(52, 5, 134, 22), HORIZONTAL_ALIGNMENT_LEFT, b)
		_texto("%d %s%s" % [_total(r), _palavras().guardado, "" if _total(r) == 1 else "s"], 13, Tema.TEXTO if n > 0 else Tema.TEXTO_SUAVE, Rect2(52, 26, 134, 20), HORIZONTAL_ALIGNMENT_LEFT, b)
		if n > 0:  # bolinha: quantas fusões prontas
			var p := Panel.new()
			p.add_theme_stylebox_override("panel", Tema.caixa(Color("#d8372f"), 12, Color.WHITE, 2, 0))
			p.position = Vector2(158, -8)
			p.size = Vector2(38, 24)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(p)
			_texto(str(n) if n < 1000 else "999", 13, Color.WHITE, Rect2(0, 1, 38, 22), HORIZONTAL_ALIGNMENT_CENTER, p)


func _pos_vaga(i: int, giro := 0.0, raio := RAIO) -> Vector2:
	var n := int(_receita().usa)
	return C + Vector2.from_angle(-PI * 0.5 + TAU * i / n + (PI / 4 if n == 4 else 0.0) + giro) * Vector2(raio * 1.28, raio * 0.92)


func _montar_vagas() -> void:
	var c := _cor(grau)
	for i in int(_receita().usa):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(VAGA, VAGA)
		b.position = _pos_vaga(i) - b.size * 0.5
		b.pivot_offset = b.size * 0.5
		var cheio := i < vagas.size()
		for est in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(est, Tema.caixa(Color(Color("#120d26").lerp(c, 0.25 if cheio else 0.05), 0.95), 56, (Tema.OURO if est == "hover" else c) if cheio else Color(c, 0.4), 4 if cheio else 2, 0))
		if cheio:
			var tr := _arte(_id_da_vaga(String(vagas[i])) if fase == "escolha" else String(_mostra[i]), Vector2(92, 92))
			tr.position = Vector2(10, 8)
			b.add_child(tr)
			b.tooltip_text = "Tirar %s do círculo" % _nome_de(_id_da_vaga(String(vagas[i]))) if fase == "escolha" else ""
			b.pressed.connect(func():
				if fase == "escolha":
					vagas.remove_at(i)
					Som.efeito("ui_clique")
					_montar())
		else:
			_texto("+", 40, Color(c, 0.7), Rect2(0, 24, VAGA, 60), HORIZONTAL_ALIGNMENT_CENTER, b)
			b.tooltip_text = "Preencher com as cópias que mais sobram"
			b.pressed.connect(func():
				if fase == "escolha":
					_preencher())
		_palco.add_child(b)
		_nos_vaga.append(b)
	_alvo = Tema.icone_item(String(_palavras().icone) + String(_receita().vira), 132) as TextureRect
	_alvo.position = C - Vector2(66, 66)
	_alvo.size = Vector2(132, 132)
	_alvo.pivot_offset = Vector2(66, 66)
	_alvo.modulate = Color(1, 1, 1, 0.55 if vagas.size() < int(_receita().usa) else 1.0)
	_palco.add_child(_alvo)


func _arte(id: String, tam: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _imagem(id)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = tam
	tr.custom_minimum_size = tam
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _montar_chance() -> void:
	var rc := _receita()
	var alvo := String(rc.vira)
	var pl := _palavras()
	var falta := _falta()
	var certa := falta == 0
	var frase := "%d%% de chance de %s %s" % [roundi(float(rc.chance) * 100), pl.sai, _nome(alvo)]
	if bool(rc.get("novo", false)):
		frase = String(pl.lendario) % int(rc.usa)
	elif certa:
		frase = "Promessa cheia: a próxima fusão é garantida!"
	_texto(frase, 20, Tema.OURO if certa else _cor(alvo).lightened(0.25), Rect2(24, 500, 800, 30))
	if not bool(rc.get("novo", false)):
		var total := int(rc.promessa)
		var barra := ProgressBar.new()
		barra.max_value = total
		barra.value = total - falta
		barra.show_percentage = false
		barra.position = Vector2(254, 536)
		barra.size = Vector2(340, 14)
		barra.add_theme_stylebox_override("background", Tema.caixa(Color("#0e0a1e"), 7, Tema.BORDA, 1, 0))
		barra.add_theme_stylebox_override("fill", Tema.caixa(Tema.OURO, 7, Tema.OURO, 0, 0))
		_palco.add_child(barra)
		_texto("Depois dela, a Promessa recomeça." if certa else "Se falhar, volta 1 %s %s e a Promessa anda (%d de %d)." % [pl.um, _nome(grau).to_lower(), total - falta, total], 14, Tema.TEXTO_SUAVE, Rect2(24, 553, 800, 22))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	h.position = Vector2(24, 584)
	h.size = Vector2(800, 50)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.add_child(h)
	var prontas := _prontas(grau)
	var cheio := vagas.size() == int(rc.usa)
	btn_fundir = Tema.botao("Fundir", fundir, true) if cheio else Tema.botao("Preencher", _preencher, prontas > 0)
	btn_fundir.custom_minimum_size = Vector2(170, 48)
	btn_fundir.disabled = not cheio and prontas == 0
	h.add_child(btn_fundir)
	btn_tudo = Tema.botao("Fundir tudo  (%d)" % prontas, pedir_tudo)
	btn_tudo.custom_minimum_size = Vector2(190, 48)
	btn_tudo.disabled = prontas < 1
	btn_tudo.tooltip_text = "Funde até acabar, usando primeiro o que mais sobra."
	h.add_child(btn_tudo)
	# sempre os três, do mesmo tamanho: se um some, os outros andam e o segundo clique cai no botão errado
	var bp := Tema.botao("Desfazer em Pó" + ("" if vagas.is_empty() else "  (+%d)" % _po_das_vagas()), func():
		var deu := _desfazer()
		vagas = []
		_msg = String(_palavras().po) % deu
		Som.efeito("bonus")
		mudou.emit()
		_montar())
	bp.custom_minimum_size = Vector2(230, 48)
	bp.disabled = vagas.is_empty()
	h.add_child(bp)
	var aviso := _msg
	if aviso == "" and prontas == 0:
		var faltam := int(rc.usa) - _total(grau)
		aviso = "Falta%s %d %s. %s" % ["" if faltam == 1 else "m", faltam, pl.um if faltam == 1 else pl.varios, pl.onde]
	elif aviso == "":
		aviso = String(pl.dica)
	_texto(aviso, 15, Tema.BOM if _msg != "" else Tema.TEXTO_SUAVE, Rect2(24, 646, 800, 24))


func _montar_copias() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.PAINEL, 0.94), 16, Color(_cor(grau), 0.7), 2, 12))
	p.position = Vector2(846, 66)
	p.size = Vector2(414, 634)
	_palco.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(Tema.label("%s %s" % [String(_palavras().varios).capitalize(), _palavras().plural[grau]], 18, _cor(grau).lightened(0.25), true))
	var d := Tema.label(String(_palavras().regra), 13, Tema.TEXTO_SUAVE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(386, 0)
	v.add_child(d)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	rol.add_child(g)
	for x in _guardados():
		g.add_child(_carta(x))


func _carta(x: Dictionary) -> Control:
	var id := String(x.id)
	var resta := int(x.resta)
	var c := _cor(grau)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(91, 130)
	b.disabled = resta <= 0
	b.add_theme_stylebox_override("normal", Tema.caixa(Tema.PAINEL_2, 10, c, 2, 4))
	b.add_theme_stylebox_override("disabled", Tema.caixa(Color(Tema.PAINEL_2, 0.5), 10, Color(c, 0.25), 2, 4))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color("#3a2f72"), 10, Tema.OURO, 2, 4))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color("#16122a"), 10, Tema.OURO, 2, 4))
	var tr := _arte(id, Vector2(68, 68))
	tr.position = Vector2(11, 4)
	if not x.tem:
		tr.modulate = Color(0, 0, 0, 0.8)
	elif resta <= 0:
		tr.modulate = Color(1, 1, 1, 0.4)
	b.add_child(tr)
	var nome := _texto(_nome_de(id) if x.tem else "?", 11, Tema.TEXTO_SUAVE, Rect2(3, 72, 85, 30), HORIZONTAL_ALIGNMENT_CENTER, b)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.add_theme_constant_override("line_spacing", -4)
	nome.set_deferred("size", Vector2(85, 30))
	_texto("×%d" % resta, 17, Tema.OURO if resta > 0 else Tema.TEXTO_SUAVE, Rect2(0, 101, 91, 24), HORIZONTAL_ALIGNMENT_CENTER, b)
	if String(x.get("selo", "")) != "":  # peça fortalecida
		_texto(String(x.selo), 12, Tema.BOM, Rect2(2, 0, 87, 18), HORIZONTAL_ALIGNMENT_RIGHT, b)
	b.tooltip_text = _nome_de(id) + ("\n" + String(x.nota) if String(x.nota) != "" else "") if x.tem else "Ainda não encontrado"
	b.pressed.connect(func():
		if vagas.size() < int(_receita().usa):
			vagas.append(x.pegar)
			_msg = ""
			Som.efeito("carta", 0.0, 1.0 + 0.08 * vagas.size())
			_montar())
	return b


# ---------------------------------------------------------------- fundir

func _preencher() -> void:
	vagas = _escolher(vagas)
	_msg = ""
	Som.efeito("carta")
	_montar()


func fundir() -> void:
	if fase != "escolha":
		return
	var usadas := vagas.duplicate()
	_mostra = vagas.map(func(v): return _id_da_vaga(String(v)))
	res = _fundir_um()
	if res.is_empty():
		return
	mudou.emit()  # já entregue e salvo: fechar no meio da animação não perde nada
	varios = []
	vagas = usadas
	fase = "girando"
	_t_fase = 0.0
	_montar()
	Som.efeito("suspense", -4.0, 1.5, 0.0)


## "Fundir tudo" gasta de uma vez: com 2 fusões ou mais, pergunta antes.
func pedir_tudo() -> void:
	var n := _prontas(grau)
	if fase != "escolha" or n < 1 or is_instance_valid(pergunta):
		return
	if n == 1:
		fundir_tudo()
		return
	pergunta = ColorRect.new()
	pergunta.color = Color(0, 0, 0, 0.62)
	pergunta.size = Vector2(1280, 720)
	_palco.add_child(pergunta)
	var cx := Panel.new()
	cx.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 16, Tema.OURO, 2, 0))
	cx.position = Vector2(390, 250)
	cx.size = Vector2(500, 200)
	pergunta.add_child(cx)
	var pl := _palavras()
	_texto("Fundir tudo?", 24, Tema.OURO, Rect2(20, 18, 460, 34), HORIZONTAL_ALIGNMENT_CENTER, cx)
	var frase := _texto("São %d fusões seguidas com %s %s. Quem falhar devolve 1 e entra de novo." % [n, pl.varios, pl.plural[grau]], 16, Tema.TEXTO, Rect2(30, 58, 440, 60), HORIZONTAL_ALIGNMENT_CENTER, cx)
	frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frase.set_deferred("size", Vector2(440, 60))
	var nao := Tema.botao("Cancelar", func(): pergunta.queue_free())
	nao.position = Vector2(40, 132)
	nao.size = Vector2(200, 48)
	cx.add_child(nao)
	var sim := Tema.botao("Fundir tudo", fundir_tudo, true)
	sim.position = Vector2(260, 132)
	sim.size = Vector2(200, 48)
	cx.add_child(sim)


func fundir_tudo() -> void:
	if fase != "escolha" or _prontas(grau) < 1:
		return
	_mostra = _amostra()
	varios = _fundir_muitos()
	mudou.emit()
	res = {}
	vagas = _mostra.duplicate()
	fase = "girando"
	_t_fase = 0.0
	_montar()
	Som.efeito("suspense", -4.0, 1.5, 0.0)


func _revelar() -> void:
	fase = "resultado"
	_t_fase = 0.0
	var melhor := varios.any(func(x): return x.sucesso) if not varios.is_empty() else bool(res.sucesso)
	var q := _ordem().find(String(_receita().vira)) if melhor else 0
	Som.efeito("bau_estouro", -7.0 + q * 2.0, 1.1 - q * 0.05)
	if melhor:
		Som.jingle(["revela_incomum", "revela_raro", "revela_epico", "revela_lendario"][q])
	var c := _cor(String(_receita().vira)) if melhor else Color("#8a86a8")
	for i in (50 + 40 * q if melhor else 18):
		_parts.append([C, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(120, 420 + 90 * q), _rng.randf_range(0.6, 1.5), _rng.randf_range(2.5, 5.5), c.lerp(Color.WHITE, _rng.randf() * 0.5)])
	_montar()


func _montar_resultado() -> void:
	for n in _nos_vaga:
		n.visible = false
	_alvo.visible = false
	var id := String(res.id)
	var c := _cor(String(res.raridade))
	var lado := 300.0 if res.sucesso else 190.0
	var tr := _arte(id, Vector2(lado, lado))
	tr.position = Vector2(640, 330) - Vector2(lado, lado) * 0.5
	tr.pivot_offset = tr.size * 0.5
	tr.scale = Vector2(0.2, 0.2)
	_palco.add_child(tr)
	tr.create_tween().tween_property(tr, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var titulo := "%s %s!" % [String(_palavras().um).capitalize(), _nome(String(res.raridade))] if res.sucesso else "Não foi desta vez"
	_texto(titulo, 46 if res.sucesso else 34, c.lightened(0.25) if res.sucesso else Tema.TEXTO, Rect2(0, 76, 1280, 64))
	var nome := _nome_de(id)
	var sub := "%s   ·   %s" % [nome, "NOVO!" if res.novo else "foi para a coleção"] if res.sucesso else "Voltou 1 %s." % nome
	_texto(sub, 22, Tema.TEXTO, Rect2(0, 500, 1280, 32))
	var falta := _falta()
	var nota := ""
	if res.sucesso and res.garantido:
		nota = "A Promessa se cumpriu."
	elif not res.sucesso:
		nota = "Promessa cheia: a próxima é garantida!" if falta == 0 else "A Promessa subiu um degrau. Quando enche, a fusão é garantida."
	elif bool(res.novo):
		nota = _efeito_novo(id)
	_texto(nota, 16, Tema.OURO if falta == 0 or res.sucesso else Tema.TEXTO_SUAVE, Rect2(0, 536, 1280, 26))
	if not res.sucesso:
		_barra_da_promessa(int(_receita().promessa), falta)
	_botoes_fim(616)


## Falhou: a barra da garantia sobe um degrau na frente do jogador e diz quantas faltam.
func _barra_da_promessa(total: int, falta: int) -> void:
	if total <= 0:
		return
	var feito := total - falta
	var larg := 420.0
	var passo := larg / total
	for i in total:
		var q := Panel.new()
		q.position = Vector2(640 - larg * 0.5 + i * passo, 572)
		q.size = Vector2(passo - 4, 16)
		var cheia := i < feito
		q.add_theme_stylebox_override("panel", Tema.caixa(Tema.OURO if cheia else Color("#1a1430"), 6, Color("#fff1c4") if cheia else Tema.BORDA, 1, 0))
		_palco.add_child(q)
		if i == feito - 1:  # o degrau que acabou de ganhar
			q.pivot_offset = q.size * 0.5
			q.scale = Vector2(0.1, 1.0)
			var tw := q.create_tween()
			tw.tween_interval(0.35)
			tw.tween_property(q, "scale", Vector2(1.12, 1.9), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(q, "scale", Vector2.ONE, 0.2)
	_texto("garantida!" if falta == 0 else "falta 1" if falta == 1 else "faltam %d" % falta, 16, Tema.OURO, Rect2(640 + larg * 0.5 + 12, 567, 140, 26), HORIZONTAL_ALIGNMENT_LEFT)


func _botoes_fim(y: float) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.position = Vector2(0, y)
	h.size = Vector2(1280, 50)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.add_child(h)
	if varios.is_empty() and _prontas(grau) > 0:
		var de_novo := Tema.botao("Fundir de novo  (%d)" % _prontas(grau), func():
			voltar()
			_preencher()
			fundir(), true)
		de_novo.custom_minimum_size = Vector2(210, 48)
		h.add_child(de_novo)
	btn_ok = Tema.botao("Continuar", voltar, h.get_child_count() == 0)
	btn_ok.custom_minimum_size = Vector2(160, 48)
	h.add_child(btn_ok)


func voltar() -> void:
	fase = "escolha"
	vagas = []
	varios = []
	res = {}
	_msg = ""
	_montar()


func _montar_varios() -> void:
	var sucessos := varios.filter(func(x): return x.sucesso)
	var alvo := String(_receita().vira)
	_texto("%d fus%s" % [varios.size(), "ão" if varios.size() == 1 else "ões"], 22, Tema.TEXTO, Rect2(0, 24, 1280, 32))
	var titulo := "%d %s %s!" % [sucessos.size(), _palavras().um if sucessos.size() == 1 else _palavras().varios, _nome(alvo).to_lower() if sucessos.size() == 1 else _palavras().plural[alvo]] if not sucessos.is_empty() else "Nenhuma deu certo desta vez"
	_texto(titulo, 42, _cor(alvo).lightened(0.25) if not sucessos.is_empty() else Tema.TEXTO, Rect2(0, 54, 1280, 60))
	var por := {}
	for x in sucessos:
		if not por.has(x.id):
			por[x.id] = {"n": 0, "novo": false}
		por[x.id].n += 1
		por[x.id].novo = por[x.id].novo or x.novo
	var ids := por.keys()
	ids.sort_custom(func(a, b): return int(por[a].novo) * 1000 + int(por[a].n) > int(por[b].novo) * 1000 + int(por[b].n))
	var por_linha := 7
	var tam := Vector2(140, 168)
	var g := GridContainer.new()
	g.columns = mini(por_linha, maxi(1, ids.size()))
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	_palco.add_child(g)
	var i := 0
	for id in ids:
		var ct := AberturaBau.carta(_carta_premio(id, int(por[id].n), alvo), tam)
		if por[id].novo:
			_texto("NOVO!", 14, Tema.OURO, Rect2(0, -2, tam.x, 20), HORIZONTAL_ALIGNMENT_CENTER, ct)
		ct.modulate.a = 0.0
		g.add_child(ct)
		ct.create_tween().tween_property(ct, "modulate:a", 1.0, 0.2).set_delay(0.1 + i * 0.07)
		i += 1
	var larg := g.columns * tam.x + (g.columns - 1) * 12.0
	var linhas := ceili(ids.size() / float(por_linha))
	g.position = Vector2(640 - larg * 0.5, 330 - (linhas * tam.y + (linhas - 1) * 12.0) * 0.5)
	var sobra := _total(grau)
	var falta := _falta()
	_texto("Sobr%s %d %s   ·   %s" % ["ou" if sobra == 1 else "aram", sobra, _palavras().um if sobra == 1 else _palavras().varios, "a próxima fusão é garantida!" if falta == 0 else "Promessa: garantido depois de mais %d falha%s" % [falta, "" if falta == 1 else "s"]], 16, Tema.TEXTO_SUAVE, Rect2(0, 596, 1280, 26))
	_botoes_fim(640)


# ---------------------------------------------------------------- entrada e quadro a quadro

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and fase == "girando":
		_t_fase = GIRO_S


## Esc: do resultado volta à escolha; da escolha, fecha. Retorna true se usou a tecla.
func voltar_um() -> bool:
	if fase == "girando":
		_t_fase = GIRO_S
	elif fase == "resultado":
		voltar()
	else:
		fechou.emit()
	return true


func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(pergunta):
			pergunta.queue_free()
			return
		voltar_um()


func _process(dt: float) -> void:
	_t += dt
	_t_fase += dt
	if fase == "girando":
		var dur := GIRO_S if Config.animacoes_completas() else 0.4
		var k := clampf(_t_fase / dur, 0.0, 1.0)
		for i in _nos_vaga.size():  # os espíritos giram e são puxados para o centro
			var n: Control = _nos_vaga[i]
			n.position = _pos_vaga(i, k * k * TAU * 1.4, RAIO * (1.0 - k * k * k)) - n.size * 0.5
			n.scale = Vector2.ONE * (1.0 - 0.6 * k * k)
		_alvo.scale = Vector2.ONE * (1.0 + 0.18 * k + 0.05 * sin(_t * 26.0) * k)
		if _rng.randf() < 0.7:
			var a := _rng.randf() * TAU
			_parts.append([C + Vector2.from_angle(a) * 230.0, -Vector2.from_angle(a) * 320.0, 0.65, _rng.randf_range(2, 4.5), _cor(grau).lerp(_cor(String(_receita().vira)), k)])
		if k >= 1.0:
			_revelar()
	for p in _parts:
		p[0] += p[1] * dt
		p[2] -= dt
	_parts = _parts.filter(func(p): return p[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#0b0718"))
	if _fundo:
		draw_texture_rect(_fundo, Rect2(0, 0, 1280, 720), false, Color(0.42, 0.40, 0.58))
	var c := _cor(grau)
	var ca := _cor(String(_receita().vira))
	if fase == "resultado":
		var ok := varios.any(func(x): return x.sucesso) if not varios.is_empty() else bool(res.sucesso)
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.01, 0.05, 0.55))
		var o := Vector2(640, 330)
		var cr := ca if ok else Color("#77729a")
		draw_texture_rect(_brilho, Rect2(o - Vector2(380, 380), Vector2(760, 760)), false, Color(cr, 0.4 if ok else 0.18))
		if ok:
			for i in 16:
				var a := _t * 0.22 + TAU * i / 16
				draw_polygon(PackedVector2Array([o, o + Vector2.from_angle(a - 0.06) * 640, o + Vector2.from_angle(a + 0.06) * 640]), PackedColorArray([Color(cr, 0.32), Color(cr, 0.0), Color(cr, 0.0)]))
			if _t_fase < 0.5:
				draw_rect(Rect2(0, 0, 1280, 720), Color(cr.lerp(Color.WHITE, 0.6), 0.7 * (1.0 - _t_fase / 0.5)))
	else:
		var k := clampf(_t_fase / GIRO_S, 0.0, 1.0) if fase == "girando" else 0.0
		var cheias := vagas.size() / float(int(_receita().usa))
		draw_texture_rect(_brilho, Rect2(C - Vector2(330, 280), Vector2(660, 560)), false, Color(c.lerp(ca, k), 0.16 + 0.2 * cheias + 0.3 * k))
		var esc := Vector2(1.28, 0.92)
		draw_set_transform(C, 0.0, esc)
		for r in [[RAIO, 3.0, 0.55], [RAIO + 26.0, 2.0, 0.3], [92.0, 3.0, 0.6]]:
			draw_arc(Vector2.ZERO, r[0], 0, TAU, 96, Color(c.lerp(ca, k), float(r[2]) * (0.5 + 0.5 * cheias)), r[1], true)
		for i in 24:
			var a := _t * (0.12 + k * 2.0) + TAU * i / 24.0
			draw_line(Vector2.from_angle(a) * (RAIO + 8.0), Vector2.from_angle(a) * (RAIO + (24.0 if i % 3 == 0 else 15.0)), Color(c, 0.6), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		for i in vagas.size():  # fio de luz de cada espírito até o centro
			var p := _pos_vaga(i) if fase == "escolha" else (_nos_vaga[i] as Control).position + Vector2(VAGA, VAGA) * 0.5
			draw_line(p, C, Color(c, 0.35 + 0.15 * sin(_t * 5.0 + i)), 5.0, true)
			draw_line(p, C, Color(c.lerp(Color.WHITE, 0.6), 0.6), 1.5, true)
			var s := fposmod(_t * 0.7 + i * 0.25, 1.0)
			draw_texture_rect(_brilho, Rect2(p.lerp(C, s) - Vector2(14, 14), Vector2(28, 28)), false, Color(c.lerp(Color.WHITE, 0.5), 0.9))
	for p in _parts:
		draw_circle(p[0], p[3], Color(p[4], clampf(float(p[2]) * 1.5, 0.0, 1.0)))
