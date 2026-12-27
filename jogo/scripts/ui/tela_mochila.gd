class_name TelaMochila
extends Control
## Mochila [B]: abas por serventia, ícone grande e, do lado, a ficha do item: o que é, para que serve, onde usar e como
## conseguir. Um toque só mostra; quem gasta o item é sempre o botão da ficha. A Coleção abre esta mesma tela.
## Os textos ficam em data/guia_itens.json e o preço de compra é lido das lojas (a_venda), para não mentir quando mudar.
## Item novo: o que ainda não está em jogador.mundo.itens_vistos (id -> true).

const FILTROS := [["tenho", "Tenho"], ["novos", "Novos"], ["agora", "Dá para usar agora"], ["falta", "Ainda não tenho"]]
const COR_RARIDADE := {"comum": "#b9b4d6", "incomum": "#6fdc8c", "rara": "#5aa8ff", "epica": "#c58cff", "épica": "#c58cff", "lendaria": "#ffc53a"}
const NOME_RARIDADE := {"comum": "Comum", "incomum": "Incomum", "rara": "Raro", "epica": "Épico", "épica": "Épico", "lendaria": "Lendário"}
## destino do botão -> método do mundo que abre a tela; vazio = a Mochila mesma resolve, em _agir()
const DESTINOS := {"cidade": "abrir_cidade", "mercado": "ir_ao_mercado", "estabulo": "abrir_estabulo", "evolucao": "abrir_evolucao", "rotina": "abrir_rotina",
	"espiritos": "abrir_espiritos", "ovos": "abrir_ovos", "oficina": "abrir_oficina", "oficios": "abrir_oficios", "arvore": "abrir_arvore",
	"diario": "abrir_diario", "rastreio": "abrir_rastreio", "montarias": "montarias_ui.abrir_loja", "ginasios": "ginasios_ui.abrir_painel",
	"guilda": "guilda_ui.abrir", "festa": "festa_ui.abrir", "deck": "abrir_deck",
	"pocoes": "abrir_pocoes", "curar": "", "efeito": "", "time": "", "envelope": "", "selo": "", "prato": ""}
const MAX_CURA := 40  # criaturas na lista de cura: com centenas feridas a tela travava

static var _guia: Dictionary = {}
static var _vendas: Dictionary = {}  # id -> [loja, preço, é em Gema Arcana?]
var jogador: Jogador
var mundo: Node = null
var aba := "usar"
var filtro := "tenho"
var escolhido := ""
var _abas: VBoxContainer
var _filtros: HBoxContainer
var _grade: GridContainer
var _vazio: Label
var _rol: ScrollContainer
var _ficha: VBoxContainer
var _titulo_aba: Label
var elemento := ""  # filtro da aba Pergaminhos
var _elementos: HBoxContainer
var busca := ""
var _campo: LineEdit
var _casas := {}  # id -> botão da grade
var _msg: Label
var _rodape: HBoxContainer
var _cura: Control = null
var abrir_em := ""  # item que já abre escolhido (tocaram na moeda em outra tela)
var _vender_tudo := ""  # item que espera o segundo toque em "Tudo"


static func guia() -> Dictionary:
	if _guia.is_empty():
		_guia = JSON.parse_string(FileAccess.get_file_as_string("res://data/guia_itens.json"))
	return _guia


## A ficha do item: a própria ou a da família (tesouro_, incubadora_, pergaminhos de golpe, ingredientes).
static func ficha(id: String) -> Dictionary:
	var its: Dictionary = guia().itens
	if its.has(id):
		return its[id]
	if id.begins_with("prato:"):
		return its.prato
	if id.begins_with("semente_"):
		return its.semente
	if id.begins_with("pergaminho_"):
		return its.pergaminho_golpe
	for fam in ["tesouro_", "incubadora_"]:
		if id.begins_with(fam):
			return its[fam]
	if Oficios.eh_ingrediente(id):
		return its.ingrediente
	return {}


static func nome(id: String) -> String:
	var f := ficha(id)
	if f.has("nome"):
		return String(f.nome)
	if id.begins_with("prato:"):
		return "%s %s" % [Cozinha.receita(_prato(id)[0]).nome, "★".repeat(int(_prato(id)[1]))]
	if id == "aco_negro":
		return "Aço Negro"
	if id == "essencia_arcana":
		return "Gema Arcana"
	if id == "essencia_mistica":
		return "Seiva Arcana"
	if id.begins_with("semente_"):
		return "Semente: " + Oficios.nome(id.substr(8))
	return String(Dados.itens[id].nome) if Dados.itens.has(id) else Oficios.nome(id)


## "prato:sopa:2" -> ["sopa", "2"]
static func _prato(id: String) -> PackedStringArray:
	return id.trim_prefix("prato:").split(":")


## Para que serve: o texto da ficha ou, nas famílias, o do próprio item.
static func serve(id: String) -> String:
	var t := String(ficha(id).get("serve", ""))
	if t != "":
		return t
	if id.begins_with("prato:"):
		var q := int(_prato(id)[1])
		return "%s por %s." % [Cozinha.texto_efeito(_prato(id)[0], q), Cozinha.texto_duracao(_prato(id)[0], q)]
	if id.begins_with("tesouro_"):
		var b: Dictionary = Tesouros.cfg().baus[id]
		return "Dá de %s a %s de Aço Negro e %d prêmio%s." % [Rotina.milhar(int(b.aco[0])), Rotina.milhar(int(b.aco[1])), int(b.premios), "" if int(b.premios) == 1 else "s"]
	if id.begins_with("incubadora_"):
		var red := roundi(float(Ovos.incubadora(id.trim_prefix("incubadora_")).get("reduz", 0.0)) * 100.0)
		return "Choca 1 ovo a mais ao mesmo tempo%s." % (", com %d%% menos passos" % red if red > 0 else "")
	return String(Dados.itens.get(id, {}).get("texto", ""))


## Onde se compra mais barato e por quanto, com o desconto do Mural ("" = nenhuma loja vende).
static func a_venda(j: Jogador, id: String) -> String:
	if _vendas.is_empty():
		_montar_vendas()
	if not _vendas.has(id):
		return ""
	var v: Array = _vendas[id]
	return "À venda: %s, por %s." % [v[0], Rotina.conta(int(v[1]), "Gema Arcana") if v[2] else "%s de Aço Negro" % Rotina.milhar(Oficina.preco_loja(j, id, int(v[1])))]


static func _montar_vendas() -> void:
	var fora: Dictionary = Mapa.carregar("reino_fogo").loja
	var praca: Dictionary = Mapa.carregar("reino_inicial").loja
	for id in praca:
		_oferta(id, "barraca do mercado, na praça" if fora.has(id) else "barraca do mercado do Reino de Ozne", praca[id])
	var lojas: Dictionary = Interiores.dados().lojas
	for l in lojas:
		var onde := String(lojas[l].nome)
		if String(l).begins_with("pergaminhos_"):
			onde = "Biblioteca da escola do %s" % Dados.reinos.reinos[String(l).trim_prefix("pergaminhos_")].nome
		for id in lojas[l].itens:
			_oferta(id, onde, lojas[l].itens[id])
	for t in Ovos.cfg().incubadoras:
		if Ovos.incubadora(t).has("preco"):
			_oferta("incubadora_" + String(t), "tela de Ovos", Ovos.incubadora(t).preco)


static func _oferta(id: String, onde: String, preco: Variant) -> void:
	var ess := preco is Dictionary
	var p := int(preco.essencia) if ess else int(preco)
	if not _vendas.has(id) or (not ess and (_vendas[id][2] or p < int(_vendas[id][1]))):
		_vendas[id] = [onde, p, ess]


static func como_conseguir(j: Jogador, id: String) -> String:
	var vem := String(ficha(id).get("vem", ""))
	if Oficios.eh_ingrediente(id):
		vem = String(Oficios.dados().ingredientes[id].get("onde", ""))
		vem = vem.substr(0, 1).to_upper() + vem.substr(1) + "."
	var loja := a_venda(j, id)
	if loja == "" and vem == "":
		if id in Mercado.pergaminhos_raros():
			return "Hoje na Estante do dia da Biblioteca Arcana, em Ozne!" if Mercado.estante().any(func(o): return o.id == id) else "Estante do dia da Biblioteca Arcana, em Ozne: são 3 por dia, e este ainda vai passar por lá."
		return "Prêmio de missão. Nenhuma biblioteca vende este golpe hoje." if id == "pergaminho_golpe_duplo" else "Nenhuma biblioteca vende este golpe hoje."
	return (loja + " " + ("Também: " + (vem if vem.begins_with("Totens") else vem.substr(0, 1).to_lower() + vem.substr(1)) if loja != "" and vem != "" else vem)).strip_edges()


static func vende(j: Jogador, id: String) -> bool:
	return j.inventario.quantidade(id) > 0 and Colecao.categoria(id) != "materiais"


static func quantidade(j: Jogador, id: String) -> int:
	match id:
		"aco_negro":
			return j.inventario.aco_negro
		"essencia_arcana":
			return j.inventario.essencia_arcana
		"essencia_mistica":
			return j.inventario.essencia_mistica
		"lume":
			return Ginasios.lumes(j)
		"brasao_guilda":
			return Guilda.brasoes(j)
		"fragmentos":
			var n := 0
			for k in j.inventario.itens:
				if String(k).begins_with("frag_"):
					n += int(j.inventario.itens[k])
			return n
	if id.begins_with("prato:"):
		return int(Oficios.estado(j).pratos.get(id.trim_prefix("prato:"), 0)) if not j.oficios.is_empty() else 0
	if id.begins_with("semente_"):
		return int(Oficios.estado(j).sementes.get(id.substr(8), 0)) if not j.oficios.is_empty() else 0
	return int(j.oficios.get("despensa", {}).get(id, 0)) if Oficios.eh_ingrediente(id) else j.inventario.quantidade(id)


## [liberado, "o que falta"] do sistema que o item pede.
static func liberado(j: Jogador, id: String) -> Array:
	match String(ficha(id).get("abre", "")):
		"espiritos":
			return [Espiritos.liberados(j), "Espíritos abrem no nível %d de mago." % int(Espiritos.cfg().espacos_por_nivel[0])]
		"baus":
			return [Rotina.tem_bau(j), "Baús Espirituais abrem no nível %d de mago." % int(Rotina.cfg().get("nivel_bau", 20))]
		"talentos":
			return [Talentos.aberta(j), "A Árvore Arcana abre no nível %d de mago." % int(Talentos.cfg().nivel_abre)]
		"ginasios":
			return [Ginasios.liberado(j), "Ginásios abrem no nível %d de mago." % int(Ginasios.cfg().nivel_min)]
		"guilda":
			return [bool(Guilda.estado(j).aberta), "A Guilda abre no nível %d de mago." % int(Guilda.cfg().nivel)]
		"rastreio":
			return [Rastreio.desbloqueado(j), "O Rastreio abre no nível %d de mago." % int(Rastreio.cfg().nivel)]
		"raids":
			return [j.nivel >= int(Raids.dados().nivel_min), "Raids abrem no nível %d de mago." % int(Raids.dados().nivel_min)]
		"oficios":
			return [Oficios.algum_aberto(j), "Ofícios abrem no Mural da Oficina."]
		"festa":
			return [j.inventario.quantidade("ficha_festa") > 0, "Só vale durante a festa."]
	return [true, ""]


## Todos os itens de cada aba, com e sem quantidade: {aba: [ids]}. Sistema fechado e quantidade zero: não aparece.
static func separar(j: Jogador) -> Dictionary:
	var todos := {}
	for k in guia().itens:
		if not String(k).ends_with("_") and k not in ["pergaminho_golpe", "ingrediente", "semente", "prato"]:
			todos[k] = true
	for k in Tesouros.cfg().baus:
		todos[k] = true
	for t in Ovos.cfg().incubadoras:
		if t != "fixa":
			todos["incubadora_" + String(t)] = true
	if _vendas.is_empty():
		_montar_vendas()
	for k in _vendas:
		if String(k).begins_with("pergaminho_"):
			todos[k] = true
	if not j.oficios.is_empty():
		var e := Oficios.estado(j)
		for k in e.despensa:
			todos[k] = true
		for k in e.sementes:
			todos["semente_" + String(k)] = true
		for k in e.pratos:
			todos["prato:" + String(k)] = true
	for k in j.inventario.itens:
		if not String(k).begins_with("frag_"):
			todos[k] = true
	var r := {}
	for a in guia().abas:
		r[a.id] = []
	for id in todos:
		var tem := quantidade(j, id) > 0
		if not tem and (not liberado(j, id)[0] or id in ["troca_habilidade", "coleira_estelar"] or String(id).begins_with("prato:")):
			continue
		r[String(ficha(id).get("aba", "materiais"))].append(String(id))
	return r


static func da_aba(j: Jogador, qual: String) -> Array:
	return separar(j)[qual]


static func eh_novo(j: Jogador, id: String) -> bool:
	return quantidade(j, id) > 0 and not (j.mundo.get("itens_vistos", {}) as Dictionary).has(id)


func _ready() -> void:
	Dados.garantir()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Tema.aplicar(self)
	if not jogador.mundo.has("itens_vistos"):  # save de antes desta tela: o que já estava na Mochila não é novidade
		var v := {}
		var tudo := separar(jogador)
		for a in tudo:
			for id in tudo[a]:
				if quantidade(jogador, id) > 0:
					v[id] = true
		jogador.mundo["itens_vistos"] = v
	var fundo := ColorRect.new()  # primeiro filho ColorRect: o Esc do mundo fecha esta tela
	fundo.color = Color(0.03, 0.02, 0.07, 0.86)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := Panel.new()
	p.position = Vector2(30, 20)
	p.size = Vector2(1220, 640)
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 0))
	add_child(p)
	_por(p, Tema.label("Mochila", 30, Tema.OURO, true), Vector2(26, 14))
	_titulo_aba = Tema.label("", 16, Tema.TEXTO_SUAVE)
	_titulo_aba.clip_text = true
	_titulo_aba.size = Vector2(360, 26)
	_por(p, _titulo_aba, Vector2(232, 24))
	_campo = LineEdit.new()
	_campo.placeholder_text = "Buscar por nome…"
	_campo.size = Vector2(200, 38)
	_campo.clear_button_enabled = true
	_campo.text_changed.connect(func(t: String): busca = t; escolhido = ""; _montar_grade())
	_por(p, _campo, Vector2(602, 9))
	_filtros = HBoxContainer.new()
	_filtros.add_theme_constant_override("separation", 6)
	_por(p, _filtros, Vector2(228, 62))
	_elementos = HBoxContainer.new()
	_elementos.add_theme_constant_override("separation", 4)
	_por(p, _elementos, Vector2(228, 108))
	_abas = VBoxContainer.new()
	_abas.add_theme_constant_override("separation", 6)
	_por(p, _abas, Vector2(18, 66))
	_rol = ScrollContainer.new()
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_por(p, _rol, Vector2(228, 112))
	_grade = GridContainer.new()
	_grade.columns = 4
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 8)
	_rol.add_child(_grade)
	_vazio = Tema.label("", 17, Tema.TEXTO_SUAVE)
	_vazio.size = Vector2(500, 90)
	_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_por(p, _vazio, Vector2(262, 280))
	_msg = Tema.label("Toque num item para ver para que ele serve.", 15, Tema.TEXTO_SUAVE)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.add_theme_constant_override("line_spacing", -4)
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg.size = Vector2(580, 38)
	_por(p, _msg, Vector2(230, 596))
	var lado := PanelContainer.new()
	lado.size = Vector2(382, 604)
	lado.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL_2, 14, Tema.BORDA, 1, 14))
	_por(p, lado, Vector2(820, 18))
	_ficha = VBoxContainer.new()
	_ficha.add_theme_constant_override("separation", 5)
	lado.add_child(_ficha)
	_rodape = HBoxContainer.new()
	_rodape.add_theme_constant_override("separation", 8)
	_por(self, _rodape, Vector2(40, 668))
	tree_exiting.connect(_ver_aba)
	var fi := ficha(abrir_em)
	if abrir_em != "" and not fi.is_empty():
		aba = String(fi.get("aba", "materiais"))
		filtro = "tenho" if quantidade(jogador, abrir_em) > 0 else "falta"
		escolhido = abrir_em
	atualizar()
	if escolhido == abrir_em and _casas.has(abrir_em):
		_rol.ensure_control_visible.call_deferred(_casas[abrir_em])


func _por(pai: Control, no: Control, onde: Vector2) -> void:
	no.position = onde
	pai.add_child(no)


func _limpar(no: Control) -> void:
	for c in no.get_children():
		no.remove_child(c)
		c.queue_free()


## Quem saiu da aba já viu o que tinha de novo nela.
func _ver_aba() -> void:
	for id in _casas:
		if eh_novo(jogador, id):
			jogador.mundo.itens_vistos[id] = true


func _trocar(aba_nova: String, filtro_novo: String, el := "") -> void:
	_ver_aba()
	aba = aba_nova
	filtro = filtro_novo
	elemento = el
	escolhido = ""
	if busca != "":
		busca = ""
		_campo.text = ""
	atualizar()


func atualizar() -> void:
	_montar_abas()
	_montar_grade()
	_montar_rodape()


func _montar_abas() -> void:
	_limpar(_abas)
	var tudo := separar(jogador)
	for a in guia().abas:
		var ids: Array = tudo[a.id]
		if a.id == aba or ids.any(func(i): return quantidade(jogador, i) > 0 or (jogador.mundo.itens_vistos as Dictionary).has(i)):
			_abas.add_child(_botao_aba(a, ids))  # aba só aparece depois do primeiro item dela: quem começa vê três, não oito


func _montar_rodape() -> void:
	_limpar(_rodape)
	for par in [["aco_negro", "#9fe3ff"], ["essencia_arcana", "#d6b8ff"], ["essencia_mistica", "#ffb8ec"]]:
		if par[0] == "essencia_mistica" and not Talentos.aberta(jogador):
			continue
		_rodape.add_child(Tema.icone_item(par[0], 34))
		var l := Tema.label("%s %s" % [nome(par[0]), Rotina.milhar(quantidade(jogador, par[0]))], 17, Color(par[1]))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_rodape.add_child(l)
		var vao := Control.new()
		vao.custom_minimum_size = Vector2(10, 0)
		_rodape.add_child(vao)
	var b := Tema.botao("Cartas: deck %d de %d  ▸" % [jogador.deck.size(), jogador.deck_max()], func(): ir("deck"))
	b.add_theme_font_size_override("font_size", 15)
	_rodape.add_child(b)


func _montar_grade() -> void:
	for lista in [_filtros, _grade, _elementos]:
		_limpar(lista)
	_casas.clear()
	_vender_tudo = ""
	var tudo := separar(jogador)
	for a in guia().abas:
		if a.id == aba:
			_titulo_aba.text = "%s: %s" % [a.nome, String(a.sub).to_lower()]
	for f in FILTROS:
		var b := _pilula(f[1], f[0] == filtro)
		b.pressed.connect(_trocar.bind(aba, f[0]))
		_filtros.add_child(b)
	var mostra: Array = []
	if busca != "":  # a busca olha a Mochila inteira
		_titulo_aba.text = "Procurando em todas as abas"
		var alvo := _simples(busca)
		for a in tudo:
			mostra.append_array(tudo[a].filter(func(i): return quantidade(jogador, i) > 0 and _simples(nome(i)).contains(alvo)))
	else:
		mostra = tudo[aba].filter(_passa)
	var golpes := aba == "golpes" and busca == ""
	_rol.position.y = 152.0 if golpes else 112.0
	_rol.size = Vector2(580, 440 if golpes else 480)
	if golpes:  # 170 desenhos iguais não dizem nada: uma pílula por elemento e o símbolo dele em cada pergaminho
		for el in [""] + _elementos_de(mostra):
			var be := _pilula("Todos" if el == "" else "", el == elemento)
			be.custom_minimum_size = Vector2(46, 36)
			if el != "":
				var ie := _simbolo(el, 26)
				ie.size = Vector2(26, 26)
				_por(be, ie, Vector2(10, 5))
				be.tooltip_text = Dados.nome_elemento(el)
			be.pressed.connect(_trocar.bind(aba, filtro, el))
			_elementos.add_child(be)
		if elemento != "":
			mostra = mostra.filter(func(i): return elemento_do_golpe(i) == elemento)
	var ordem := {}
	for i in mostra.size():  # novos primeiro, depois a ordem do guia; pergaminhos por elemento
		var x := String(mostra[i])
		ordem[x] = "%d%s" % [0 if eh_novo(jogador, x) else 1,
			elemento_do_golpe(x) + _simples(nome(x)) if x.begins_with("pergaminho_") else ("zz" if aba == "golpes" else "") + "%04d" % i]
	mostra.sort_custom(func(x, y): return ordem[x] < ordem[y])
	if escolhido not in mostra:
		escolhido = "" if mostra.is_empty() else String(mostra[0])
	for id in mostra:
		_casas[id] = _casa(id)
		_grade.add_child(_casas[id])
	_vazio.text = "" if not mostra.is_empty() else "Nenhum item seu tem esse nome." if busca != "" else {
		"tenho": "Nada aqui ainda. Toque em \"Ainda não tenho\" para ver o que existe e como conseguir.",
		"novos": "Você já viu tudo desta aba.", "agora": "Nada desta aba dá para usar agora.", "falta": "Você já tem de tudo nesta aba!"}[filtro]
	_montar_ficha()


## Sem acento e minúsculo, para a busca achar "pocao" e "Poção".
static func _simples(t: String) -> String:
	t = t.to_lower()
	for par in ["áa", "àa", "ãa", "âa", "ée", "êe", "íi", "óo", "õo", "ôo", "úu", "üu", "çc"]:
		t = t.replace(par[0], par[1])
	return t


static func elemento_do_golpe(id: String) -> String:
	return String(Dados.golpes.get(String(Dados.itens.get(id, {}).get("golpe", "")), {}).get("elemento", ""))


static func _simbolo(el: String, tam: int) -> Control:
	if ResourceLoader.exists("res://arte/itens/tipo_%s.png" % el):
		return Tema.icone_item("tipo_" + el, tam)
	var l := Tema.label("✦", tam - 8, Color.WHITE, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _elementos_de(ids: Array) -> Array:
	var r: Array = []
	for id in ids:
		var el := elemento_do_golpe(id)
		if el != "" and el not in r:
			r.append(el)
	r.sort()
	return r


func _passa(id: String) -> bool:
	var q := quantidade(jogador, id)
	match filtro:
		"novos":
			return eh_novo(jogador, id)
		"agora":
			return q > 0 and ficha(id).has("usar") and String(ficha(id).usar[1]) != "cidade" and liberado(jogador, id)[0] and not (id.begins_with("selo_") and jogador.selo_padrao == id.substr(5))
		"falta":
			return q <= 0
	return q > 0


func _estilo(b: Button, cor: Color, borda: Color, larg: int) -> void:
	for e in ["normal", "hover", "pressed", "focus"]:
		var forte: bool = e in ["hover", "focus"]
		b.add_theme_stylebox_override(e, Tema.caixa(cor.lightened(0.1) if forte else cor, 12, Tema.OURO if forte else borda, larg, 6))


func _pilula(t: String, ligada: bool) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 14)
	_estilo(b, Color("#5a36a8") if ligada else Tema.PAINEL_2, Tema.OURO if ligada else Tema.BORDA, 2 if ligada else 1)
	return b


func _botao_aba(a: Dictionary, ids: Array) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(196, 63)
	_estilo(b, Color("#5a36a8") if a.id == aba else Tema.PAINEL_2, Tema.OURO if a.id == aba else Tema.BORDA, 2 if a.id == aba else 1)
	_por(b, Tema.icone_item(String(a.icone), 42), Vector2(10, 10))
	_por(b, Tema.label(String(a.nome), 17, Tema.TEXTO, true), Vector2(62, 8))
	var tem := ids.filter(func(i): return quantidade(jogador, i) > 0).size()
	_por(b, Tema.label("%d tipo%s" % [tem, "" if tem == 1 else "s"], 14, Tema.TEXTO_SUAVE), Vector2(62, 33))
	var novos := ids.filter(func(i): return eh_novo(jogador, i)).size()
	if novos > 0:
		_por(b, _selo_novo(str(novos)), Vector2(166, 6))
	b.pressed.connect(_trocar.bind(String(a.id), "tenho"))
	return b


func _selo_novo(t: String) -> Label:
	var l := Tema.label(t, 14, Color.WHITE, true)
	l.add_theme_stylebox_override("normal", Tema.caixa(Color("#e0414f"), 9, Color.WHITE, 1, 0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _cor(id: String) -> Color:
	return Color(String(COR_RARIDADE.get(String(Dados.itens.get(id, {}).get("raridade", "comum")), "#b9b4d6")))


func _icone(id: String) -> String:
	if id.begins_with("prato:"):
		return Cozinha.icone(_prato(id)[0])
	return String(ficha(id).get("icone", id)) if not id.begins_with("semente_") or ResourceLoader.exists("res://arte/itens/%s.png" % id) else id.substr(8)


## Um item da grade: quantidade em cima, ícone grande, nome embaixo, borda na cor da raridade.
func _casa(id: String) -> Button:
	var q := quantidade(jogador, id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(137, 126)
	_vestir(b, id)
	var ic := Tema.icone_item(_icone(id), 62)
	ic.size = Vector2(62, 62)
	if q <= 0:
		ic.modulate = Color(0.35, 0.33, 0.5, 0.9)
	_por(b, ic, Vector2(37, 24))  # a quantidade fica acima do desenho: "×98,8 mil" cobria o ícone
	var el := elemento_do_golpe(id)
	if el != "":
		var ie := _simbolo(el, 30)
		ie.size = Vector2(30, 30)
		_por(b, ie, Vector2(8, 46))
	var n := Tema.label(nome(id).trim_prefix("Pergaminho: "), 14, Tema.TEXTO if q > 0 else Tema.TEXTO_SUAVE)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(129, 0)
	n.max_lines_visible = 2
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_theme_constant_override("line_spacing", -4)
	_por(b, n, Vector2(4, 86))
	n.size = Vector2(129, 38)
	if q > 0:
		var l := Tema.label("×" + Tema.curto(q), 14, Tema.OURO, true)
		l.size = Vector2(76, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_por(b, l, Vector2(53, 3))
	if not liberado(jogador, id)[0]:
		ic.modulate.a = 0.55
		_por(b, Tema.label("fechado", 14, Tema.RUIM, true), Vector2(7, 4))
	elif eh_novo(jogador, id):
		var novo := _selo_novo("NOVO")
		_por(b, novo, Vector2(5, 4))
		b.set_meta("novo", novo)
	elif id.begins_with("selo_") and jogador.selo_padrao == id.substr(5):
		_por(b, Tema.label("★ padrão", 14, Tema.OURO, true), Vector2(7, 4))
	elif id in Colecao.INCENSOS and Colecao.efeito_ativo(jogador, id):
		_por(b, Tema.label("ativo", 14, Tema.BOM, true), Vector2(7, 4))
	for c in b.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func(): escolher(id))
	return b


func _vestir(b: Button, id: String) -> void:
	var marca := id == escolhido
	_estilo(b, Color("#4a3488") if marca else Tema.PAINEL_2, Tema.OURO if marca else Color(_cor(id), 0.65), 3 if marca else 2)


## Um toque: mostra a ficha e tira o "NOVO". Nunca usa nem gasta nada.
func escolher(id: String) -> void:
	var antes := escolhido
	escolhido = id
	_vender_tudo = ""
	jogador.mundo.itens_vistos[id] = true
	for x in [antes, id]:
		if _casas.has(x):
			_vestir(_casas[x], x)
	if _casas.has(id) and _casas[id].has_meta("novo"):
		_casas[id].get_meta("novo").queue_free()
		_casas[id].remove_meta("novo")
		_montar_abas()
	Som.efeito("ui_clique")
	_montar_ficha()


func _bloco(titulo: String, texto: String, cor := Tema.OURO) -> void:
	if texto == "":
		return
	_ficha.add_child(Tema.label(titulo, 14, cor, true))
	var l := Tema.label(texto, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -1)
	_ficha.add_child(l)


func _montar_ficha() -> void:
	_limpar(_ficha)
	if escolhido == "":
		_ficha.add_child(Tema.label("Escolha um item para ver\npara que ele serve.", 17, Tema.TEXTO_SUAVE))
		return
	var id := escolhido
	var f := ficha(id)
	var q := quantidade(jogador, id)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	_ficha.add_child(topo)
	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", Tema.caixa(Tema.FUNDO, 14, _cor(id), 2, 4))
	quadro.add_child(Tema.icone_item(_icone(id), 88))
	topo.add_child(quadro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	topo.add_child(v)
	var n := Tema.label(nome(id), 20, Tema.OURO, true)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	if Dados.itens.has(id):
		v.add_child(Tema.label(String(NOME_RARIDADE.get(String(Dados.itens[id].raridade), "")), 14, _cor(id)))
	v.add_child(Tema.label("Você tem %s" % Rotina.milhar(q) if q > 0 else "Você ainda não tem", 15, Tema.TEXTO if q > 0 else Tema.TEXTO_SUAVE))
	_bloco("O QUE É", String(f.get("que", "")))
	_bloco("PARA QUE SERVE", serve(id), Tema.BOM)
	var lib := liberado(jogador, id)
	_bloco("ONDE USAR", String(f.get("onde", "")) if lib[0] else String(lib[1]), Color("#8fd8ff") if lib[0] else Tema.RUIM)
	if id in Colecao.INCENSOS and Colecao.efeito_ativo(jogador, id):
		_ficha.add_child(Tema.label("Valendo agora: faltam %d min." % ceili(Colecao.efeito_restante(jogador, id) / 60.0), 15, Tema.BOM, true))
	if f.has("usar") and q > 0 and lib[0]:
		_ficha.add_child(_acao(f.usar, true))
	_bloco("COMO CONSEGUIR MAIS", como_conseguir(jogador, id), Color("#ffb870"))
	if f.has("buscar") and lib[0]:
		_ficha.add_child(_acao(f.buscar, false))
	if vende(jogador, id):
		var meio := Control.new()
		meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_ficha.add_child(meio)
		var preco := Colecao.preco_venda(id)
		_ficha.add_child(Tema.label("Vender por %d de Aço Negro cada" % preco, 14, Tema.TEXTO_SUAVE))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		_ficha.add_child(h)
		for par in [[1, "Vender 1"], [10, "Vender 10"], [-1, "Tudo"]]:
			var n_v: int = par[0]
			var t_v := String(par[1])
			if n_v < 0 and _vender_tudo == id:
				t_v = "Confirma?"
			var bv := Tema.botao(t_v, vender.bind(id, n_v))
			bv.set_meta("vender", n_v)
			bv.custom_minimum_size = Vector2(0, 38)
			bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bv.add_theme_font_size_override("font_size", 14)
			bv.disabled = n_v == 10 and q < 10
			h.add_child(bv)


func _acao(a: Array, destaque: bool) -> Button:
	var d := String(a[1])
	var t := String(a[0])
	if d == "selo" and jogador.selo_padrao == escolhido.substr(5):
		t = "★ Este é o seu selo padrão"
	elif DESTINOS[d] != "":
		t += "  ▸"
	var b := Tema.botao(t, func(): ir(d), destaque)
	b.disabled = t.begins_with("★")
	b.set_meta("destino", d)
	b.custom_minimum_size.y = 40
	b.add_theme_font_size_override("font_size", 15)
	return b


func _avisar(t: String, cor := Tema.BOM) -> void:
	_msg.text = t
	_msg.add_theme_color_override("font_color", cor)


## Depois de usar ou vender: grava, atualiza o mundo atrás e refaz a tela.
func _mudou(t: String, deu := true) -> void:
	_avisar(t, Tema.BOM if deu else Tema.RUIM)
	if mundo and deu:
		mundo._aplicar_espiritos()  # o prato pode mexer na chance de cintilante
		mundo._atualizar_efeitos_hud()
		mundo._atualizar_hud()
		mundo._autosalvar()
	atualizar()


## O botão da ficha: usa aqui mesmo ou fecha a Mochila e abre a tela certa.
func ir(destino: String) -> void:
	if DESTINOS[destino] == "":
		_agir(destino)
		return
	if mundo == null:
		return
	if destino == "cidade" and not mundo.mapa.exterior:
		_avisar("Saia para a rua para ver os lugares da cidade.", Tema.RUIM)
		return
	if destino == "festa" and Festas.ativa() == "":
		_avisar("Não há festa acontecendo agora.", Tema.RUIM)
		return
	var bau := Tesouros.eh(escolhido)
	var alvo: Object = mundo
	var partes := String(DESTINOS[destino]).split(".")
	if partes.size() == 2:
		alvo = mundo.get(partes[0])
	var m := mundo
	var abre_bau := destino == "rotina" and bau and quantidade(jogador, escolhido) > 0
	m._fechar_modal(self)
	if destino == "evolucao":
		m.abrir_evolucao({"filtro": "todas"})
	else:
		alvo.call(partes[-1])
	if abre_bau:
		m.tela_rotina.abrir_guardados()


func _agir(destino: String) -> void:
	var id := escolhido
	match destino:
		"curar":
			_abrir_cura(id)
		"efeito":
			var erro := Colecao.usar_efeito(jogador, id)
			_mudou(erro if erro != "" else "%s valendo: %d min." % [nome(id), ceili(Colecao.efeito_restante(jogador, id) / 60.0)], erro == "")
		"time":
			var ruim_t := Pocoes.beber(jogador, id)
			_mudou(ruim_t if ruim_t != "" else "O time inteiro está de pé e curado.", ruim_t == "")
		"envelope":
			if not jogador.inventario.remover(id):
				return
			var no_deck := jogador.deck.size()
			var carta: Dictionary = Dados.cartas[jogador.abrir_envelope(id == "carta_suprema")]
			Som.efeito("bonus")
			_mudou("Carta nova: %s! %s" % [carta.nome, "Já entrou no seu deck." if jogador.deck.size() > no_deck else "O deck está cheio: troque no botão Cartas, aqui embaixo."])
		"selo":
			jogador.selo_padrao = id.substr(5)
			_mudou("%s agora é o seu selo padrão." % nome(id))
		"prato":
			var ruim := Cozinha.comer(jogador, id.trim_prefix("prato:"))
			_mudou(ruim if ruim != "" else "%s: %s" % [nome(id), serve(id)], ruim == "")


## Vende 1, 10 ou tudo (-1). "Tudo" pede um segundo toque.
func vender(id: String, qtd: int) -> void:
	var tem := jogador.inventario.quantidade(id)
	if qtd < 0 and _vender_tudo != id:
		_vender_tudo = id
		_avisar("Vender %s× %s por %s de Aço Negro? Toque de novo para confirmar." % [Rotina.milhar(tem), nome(id), Rotina.milhar(tem * Colecao.preco_venda(id))], Tema.OURO)
		_montar_ficha()
		return
	var n := tem if qtd < 0 else mini(qtd, tem)
	var ganho := Colecao.vender(jogador, id, qtd)
	if ganho > 0:
		_mudou("Vendeu %s× %s: +%s de Aço Negro." % [Rotina.milhar(n), nome(id), Rotina.milhar(ganho)])


# ================================================================ curar

## Quem recebe a cura: o time primeiro, depois quem está pior. A lista fica aberta para curar vários seguidos.
func _abrir_cura(id: String, recado := "") -> void:
	if _cura:
		_cura.queue_free()
	_cura = Control.new()
	_cura.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cura)
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.6)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cura.add_child(veu)
	var caixa := PanelContainer.new()
	caixa.position = Vector2(320, 70)
	caixa.size = Vector2(640, 560)
	caixa.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Tema.OURO, 2, 18))
	_cura.add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	caixa.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	topo.add_child(Tema.icone_item(id, 44))
	topo.add_child(Tema.label("%s em quem?  (×%d)" % [nome(id), jogador.inventario.quantidade(id)], 22, Tema.OURO, true))
	v.add_child(topo)
	v.add_child(Tema.label(recado if recado != "" else serve(id), 15, Tema.BOM if recado != "" else Tema.TEXTO_SUAVE))
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	rol.add_child(lista)
	var quem := jogador.estabulo.filter(func(m): return _pode_curar(id, m))
	quem.sort_custom(func(a, b):
		var ta: bool = a.uid in jogador.time_ids
		return ta if ta != (b.uid in jogador.time_ids) else float(a.hp) / a.hp_max < float(b.hp) / b.hp_max)
	for m in quem.slice(0, MAX_CURA):
		lista.add_child(_linha_cura(id, m))
	if quem.is_empty():
		lista.add_child(Tema.label("Ninguém caiu: guarde para depois." if id == "reviver" else "Ninguém ferido nem caído agora.", 17, Tema.TEXTO_SUAVE))
	elif quem.size() > MAX_CURA:
		lista.add_child(Tema.label("e mais %d, depois destas" % (quem.size() - MAX_CURA), 14, Tema.TEXTO_SUAVE))
	v.add_child(Tema.botao("Voltar para a Mochila", func():
		_cura.queue_free()
		_cura = null
		atualizar()))


static func _pode_curar(id: String, m: Mistico) -> bool:
	return m.hp <= 0 if id == "reviver" else m.hp < m.hp_max


func _linha_cura(id: String, m: Mistico) -> Button:
	var b := Tema.botao("", func(): curar(id, m))
	b.custom_minimum_size = Vector2(590, 62)
	b.set_meta("uid", m.uid)
	var a := ArteCriatura.new()
	a.de_mistico(m)
	a.size = Vector2(54, 54)
	_por(b, a, Vector2(8, 4))
	var n := Tema.label("%s   Nv %d%s" % [m.nome_exibido(), m.nivel, "   ✦ no time" if m.uid in jogador.time_ids else ""], 17, Tema.TEXTO, true)
	n.clip_text = true
	n.size = Vector2(360, 26)
	_por(b, n, Vector2(72, 6))
	var pct := clampf(float(m.hp) / maxf(1.0, m.hp_max), 0.0, 1.0)
	for par in [[1.0, Color(0, 0, 0, 0.45)], [pct, Color("#3ddc84") if pct > 0.5 else (Color("#ffc23d") if pct > 0.2 else Color("#ff4d4d"))]]:
		var barra := ColorRect.new()
		barra.color = par[1]
		barra.size = Vector2(360 * par[0], 8)
		_por(b, barra, Vector2(72, 40))
	_por(b, Tema.label("HP %d/%d" % [m.hp, m.hp_max], 16, Tema.TEXTO_SUAVE), Vector2(450, 18))
	for c in b.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func curar(id: String, m: Mistico) -> void:
	var antes := m.hp
	var erro := jogador.usar_cura(id, m)
	if erro == "":
		Som.efeito("cura")
	_mudou(erro if erro != "" else "%s recuperou %d HP." % [m.nome_exibido(), m.hp - antes], erro == "")
	if jogador.inventario.quantidade(id) > 0 and jogador.estabulo.any(func(x): return _pode_curar(id, x)):
		_abrir_cura(id, _msg.text)
	elif _cura:
		_cura.queue_free()
		_cura = null
