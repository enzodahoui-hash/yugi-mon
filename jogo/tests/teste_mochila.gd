extends SceneTree
## Mochila [B]: abre cada aba com save de iniciante e com save cheio, aperta cada tipo de botão da ficha e confere que
## um toque só mostra (nunca gasta). Todo item de data/itens.json tem o que é, para que serve, onde usar e como conseguir,
## e cada lugar citado em "como conseguir" é comparado com os dados do jogo: o guia não pode mentir.

const TELAS := {"estabulo": "", "evolucao": "TelaEvolucao", "rotina": "TelaRotina", "espiritos": "TelaEspiritos", "ovos": "TelaOvos",
	"oficina": "TelaOficina", "oficios": "TelaOficios", "arvore": "TelaArvore", "diario": "TelaMissoes", "rastreio": "TelaRastreio",
	"montarias": "TelaMontarias", "guilda": "TelaGuilda", "cidade": "TelaCidade", "deck": ""}
var falhas := 0
var mundo: Node


func _ok(certo: bool, nome: String) -> void:
	if not certo:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_mochila.json"
	Dados.garantir()
	seed(4)
	_guia()
	_fontes()
	await process_frame
	await _save()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var novo := Jogador.novo("Lina", "floresta", rng)
	var cheio := _cheio(rng)
	mundo = load("res://scenes/mundo.tscn").instantiate()
	mundo.jogador = cheio
	mundo.entrada_real = false
	mundo._vaga_apresentada = true
	root.add_child(mundo)
	mundo._ate_conquistas = 99999
	for i in 8:
		await process_frame
	await _abas("iniciante", novo)
	await _abas("cheio", cheio)
	await _usos(cheio)
	await _vendas(cheio)
	await _busca(cheio)
	await _destinos(cheio)
	await _colecao()
	print("MOCHILA OK" if falhas == 0 else "MOCHILA: %d problema(s)" % falhas)
	mundo.queue_free()
	await process_frame
	quit(1 if falhas > 0 else 0)


func _cheio(rng: RandomNumberGenerator) -> Jogador:
	var j := Jogador.novo("Aprendiz das Estrelas", "fogo", rng)
	j.nivel = 50
	j.mundo["intro_feita"] = true
	j.mundo["rastreio_entregue"] = true
	j.inventario.aco_negro = 1234567
	j.inventario.essencia_arcana = 98765
	j.inventario.essencia_mistica = 4321
	for id in Dados.itens:
		j.inventario.itens[id] = 1 + absi(hash(id)) % 240
	j.inventario.itens["selo_cobre"] = 98765  # "×98,8 mil" não pode cobrir o desenho
	for el in Dados.reinos.reinos:
		j.inventario.itens["pedra_" + String(el)] = 12
	j.inventario.itens[Progressao.chave_fragmento(j.time()[0].especie_id)] = 240
	Oficina.sem_provas = true
	for id in Oficios.dados().ingredientes:
		Oficios.guardar(j, id, 9)
	Oficios.guardar(j, "semente_trigo_runico", 3)
	var receita: String = Oficios.dados().receitas.keys()[0]
	Oficios.estado(j).pratos["%s:2" % receita] = 2
	Guilda.estado(j)["aberta"] = true
	var vistos := {}
	var tudo := TelaMochila.separar(j)
	for a in tudo:
		for id in tudo[a]:
			vistos[id] = true
	for id in ["selo_ouro", "tesouro_estelar", "tesouro_ouro", "doce_universal"]:
		vistos.erase(id)
	j.mundo["itens_vistos"] = vistos
	return j


# ---------------------------------------------------------------- o guia diz a verdade

func _guia() -> void:
	var j := Jogador.new()
	var abas: Array = TelaMochila.guia().abas.map(func(a): return a.id)
	var ids: Array = Dados.itens.keys() + ["aco_negro", "essencia_arcana", "essencia_mistica", "lume", "brasao_guilda", "fragmentos"]
	for el in Dados.reinos.reinos:
		ids.append("pedra_" + String(el))
	for id in ids:
		var f := TelaMochila.ficha(id)
		_ok(not f.is_empty(), "sem ficha: %s" % id)
		if f.is_empty():
			continue
		_ok(String(f.aba) in abas, "%s numa aba que não existe" % id)
		_ok(String(f.que) != "" and TelaMochila.serve(id) != "", "%s sem o que é ou para que serve" % id)
		_ok(TelaMochila.como_conseguir(j, id) != "", "%s sem como conseguir" % id)
		if id not in ["coleira_estelar", "troca_habilidade"]:  # os dois que não se usam dizem isso em "para que serve"
			_ok(String(f.get("onde", "")) != "", "%s sem onde usar" % id)
		for k in ["usar", "buscar"]:
			_ok(not f.has(k) or TelaMochila.DESTINOS.has(f[k][1]), "destino desconhecido em %s" % id)
	_ok(TelaMochila.a_venda(j, "pocao").contains("praça") and TelaMochila.a_venda(j, "pocao").contains("10 de Aço"), "a loja mais barata da Poção")
	_ok(TelaMochila.a_venda(j, "cristal_reaprender").contains("Ozne"), "o Cristal só vende na barraca de Ozne")
	_ok(TelaMochila.a_venda(j, "pergaminho_avalanche").contains("Biblioteca"), "pergaminho diz qual biblioteca vende")
	_ok(TelaMochila.a_venda(j, "troca_habilidade") == "", "o que ninguém vende não ganha loja")


## Cada lugar escrito em "vem" tem de existir nos dados; e quem está no totem, na mina ou no caldeirão tem de dizer isso.
func _fontes() -> void:
	var totem := {}
	for l in Colecao.dados().tabela:
		totem[l.id] = int(l.get("nivel_min", 0))
	var mina := {}
	for p in Dados.mineracao.drops:
		for id in Dados.mineracao.drops[p]:
			mina[id] = true
	var baus := JSON.stringify(Tesouros.cfg().premios)
	var arbusto: Dictionary = _json("missoes").coleta.drops
	arbusto.merge(_json("missoes").coleta.raros)
	var caldeirao := {}
	for r in Interiores.receitas():
		caldeirao[r.resultado] = true
	var texto := {"Guilda": JSON.stringify(_json("guilda")), "Crônica": JSON.stringify(_json("cronica")), "desafios": JSON.stringify(Rotina.cfg().desafios)}
	for id in Dados.itens:
		if String(id).begins_with("pergaminho_") and id != "pergaminho_fenda" or id in ["po_espiritual", "doce_animo", "tesouro_bronze"]:
			continue
		var vem := String(TelaMochila.ficha(id).get("vem", ""))
		_ok(vem.contains("Totens") == totem.has(id), "%s e os Totens" % id)
		if totem.get(id, 0) > 0:
			_ok(vem.contains("nível %d " % totem[id]), "%s: o nível do Totem é %d" % [id, totem[id]])
		if id != "pedra_elemento":
			_ok((vem.contains("ina") and (vem.contains("mina") or vem.contains("Mina"))) == mina.has(id), "%s e a mina" % id)
		_ok(vem.to_lower().contains("arbusto") == arbusto.has(id), "%s e os arbustos" % id)
		_ok(vem.to_lower().contains("caldeirão") == caldeirao.has(id), "%s e o caldeirão" % id)
		_ok(vem.contains("jardim") == Oficios.dados().plantas.has(id), "%s e o jardim" % id)
		if not (String(id).begins_with("tesouro_") or String(id).begins_with("incubadora_")):
			_ok(vem.to_lower().contains("baús") == baus.contains('"%s"' % id), "%s e os baús" % id)
			for k in texto:
				_ok(not vem.contains(k) or texto[k].contains('"%s"' % id) or id == "bau_espiritual", "%s diz %s e não sai de lá" % [id, k])
	var selos: Dictionary = _json("cartas").captura_base.get("selos", {}) if _json("cartas").get("captura_base", {}).has("selos") else _achar(_json("cartas"), "selos")
	_ok(is_equal_approx(float(selos.prata.multiplicador), 1.4) and is_equal_approx(float(selos.ouro.multiplicador), 1.9), "40% e 90% melhores que o de cobre")
	var fr: Dictionary = _achar(_json("captura"), "jabuticaba_runica")
	_ok(is_equal_approx(float(fr.mult), 1.5), "Jabuticaba ×1,5")
	_ok(is_equal_approx(float(_achar(_json("captura"), "pitanga_dourada").mult), 2.5), "Pitanga ×2,5")
	_ok(Jogador.CURA_ITENS == {"pocao": 50, "super_pocao": 150}, "as curas do guia")
	_ok(Progressao.fragmentos_por_doce() == 5 and is_equal_approx(float(Dados.progressao.doce_universal_chance), 0.15), "o Doce Universal do guia")
	var ef: Dictionary = Colecao.dados().efeitos
	_ok(int(ef.vela_laco.min) == 30 and int(ef.cha_estudo.min) == 30 and int(ef.isca_aromatica.min) == 5 and int(ef.isca_aromatica.max_min) == 15, "os minutos do guia")
	_ok(int(Ginasios.cfg().animo.doces.doce_animo) == 20 and Progressao.nivel_veterano() == 40, "ânimo e nível 40 do guia")
	var forja: Array = Oficios.dados().forja.fornalhas.map(func(f): return int(f.minerio))
	_ok(forja == [3, 8, 20], "minério da forja")


func _json(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % nome))


func _achar(d: Dictionary, chave: String) -> Variant:
	if d.get(chave) is Dictionary:
		return d[chave]
	for k in d:
		if d[k] is Dictionary:
			var r: Variant = _achar(d[k], chave)
			if r != null:
				return r
	return null


func _save() -> void:
	var j := Jogador.novo("Lina", "agua", RandomNumberGenerator.new())
	_ok(j.mundo.itens_vistos.is_empty(), "jogo novo começa sem nada visto")
	j.mundo.itens_vistos["pocao"] = true
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.to_dict()))
	_ok(Jogador.from_dict(d).mundo.itens_vistos.has("pocao"), "o que foi visto fica no save")
	d.mundo.erase("itens_vistos")
	var velho := Jogador.from_dict(d)
	_ok(not velho.mundo.has("itens_vistos"), "save antigo carrega sem o campo")
	var t := TelaMochila.new()
	t.jogador = velho
	root.add_child(t)
	await process_frame
	_ok(velho.mundo.itens_vistos.has("pocao") and not t._casas.is_empty(), "save antigo não vira uma parede de NOVO")
	t.free()


# ---------------------------------------------------------------- telas

func _abrir(j: Jogador, aba := "usar", id := "") -> TelaMochila:
	mundo.jogador = j
	while mundo.camada_modal.get_child_count() > 0:
		mundo.camada_modal.get_child(-1).free()
	mundo.bloqueado = false
	mundo.abrir_mochila()
	var t: TelaMochila = mundo.camada_modal.get_child(-1)
	t._trocar(aba, "tenho")
	if id != "":
		t.escolher(id)
	return t


func _abas(quem: String, j: Jogador) -> void:
	for a in TelaMochila.guia().abas:
		var t := _abrir(j, a.id)
		for i in 4:
			await process_frame
		if quem == "iniciante":
			_ok(t._abas.get_child_count() <= 4, "quem começa vê poucas abas (%d)" % t._abas.get_child_count())
		else:
			_ok(not t._casas.is_empty(), "aba %s vazia no save cheio" % a.id)
		for id in t._casas.keys():
			t.escolhido = id
			t._montar_ficha()
			await process_frame
			var fundo: float = t._ficha.get_parent().get_global_rect().end.y
			_ok(fundo <= 660.0, "ficha de %s passa da tela (%d)" % [id, fundo])
		t.escolhido = ""
		t.atualizar()
		if quem == "iniciante" and a.id not in ["usar", "captura"]:
			continue
		await _foto(t, "mochila_%s_%s" % [quem, a.id])
		if a.id == "captura" and quem == "cheio":
			var casa: Button = t._casas.selo_cobre
			var filhos := casa.get_children()
			var qtd: Label = filhos.filter(func(c): return c is Label and c.text.begins_with("×"))[0]
			_ok(not qtd.get_global_rect().intersects(filhos[0].get_global_rect().grow(-3)), "a quantidade grande não cobre o ícone")
	var f := _abrir(j, "captura")
	f._trocar("captura", "falta")
	await _foto(f, "mochila_%s_falta" % quem)


func _foto(_t: TelaMochila, nome: String) -> void:
	for i in 4:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://prints/%s.png" % nome)


func _botao(t: Control, chave: String, valor: Variant) -> Button:
	for b in t.find_children("*", "Button", true, false):
		if b.has_meta(chave) and b.get_meta(chave) == valor and not b.is_queued_for_deletion():
			return b
	return null


func _apertar(t: Control, chave: String, valor: Variant) -> bool:
	var b := _botao(t, chave, valor)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


func _usos(j: Jogador) -> void:
	# um toque em cada item não gasta nada
	var antes: Dictionary = j.inventario.itens.duplicate()
	var t := _abrir(j)
	for id in t._casas.keys():
		t._casas[id].pressed.emit()
	_ok(j.inventario.itens == antes and j.efeitos.is_empty(), "um toque só mostra: nada foi gasto")
	# item de tempo: só pelo botão, e para no máximo
	t.escolher("cha_estudo")
	var n := j.inventario.quantidade("cha_estudo")
	for i in 3:
		_ok(_apertar(t, "destino", "efeito"), "botão do Chá")
	_ok(j.inventario.quantidade("cha_estudo") == n - 2 and Colecao.efeito_ativo(j, "cha_estudo"), "o Chá acumula 2 e o 3º não é gasto")
	# envelope
	var cartas := _soma(j.inventario.cartas)
	n = j.inventario.quantidade("carta_aleatoria")
	t.escolher("carta_aleatoria")
	_ok(_apertar(t, "destino", "envelope") and _soma(j.inventario.cartas) == cartas + 1 and j.inventario.quantidade("carta_aleatoria") == n - 1, "o envelope dá 1 carta")
	# prato
	var prato: String = t._casas.keys().filter(func(i): return String(i).begins_with("prato:"))[0]
	t.escolher(prato)
	_ok(_apertar(t, "destino", "prato") and not Cozinha.ativo(j).is_empty() and t.quantidade(j, prato) == 1, "comer o prato pela Mochila")
	# curar escolhendo a criatura, várias vezes seguidas
	var m: Mistico = j.time()[0]
	m.hp_max = maxi(m.hp_max, 200)
	m.hp = 5
	n = j.inventario.quantidade("pocao")
	t.escolher("pocao")
	_ok(_apertar(t, "destino", "curar") and t._cura != null, "a Poção pergunta em quem")
	await _foto(t, "mochila_curar")
	for i in 2:
		_ok(_apertar(t._cura, "uid", m.uid), "a criatura ferida está na lista")
	_ok(m.hp == 105 and j.inventario.quantidade("pocao") == n - 2 and t._cura != null, "cura 50 por Poção e a lista segue aberta")
	m.hp = 0
	t._cura.free()
	t._cura = null
	t.escolher("reviver")
	_ok(_apertar(t, "destino", "curar") and _apertar(t._cura, "uid", m.uid) and m.hp == m.hp_max / 2 and t._cura == null, "a Essência de Retorno levanta e a lista fecha sozinha")
	m.hp = m.hp_max
	# selo padrão
	t = _abrir(j, "captura", "selo_ouro")
	_ok(not t._casas.selo_ouro.has_meta("novo") and j.mundo.itens_vistos.has("selo_ouro"), "ver o item tira o NOVO")
	_ok(_apertar(t, "destino", "selo") and j.selo_padrao == "ouro" and _botao(t, "destino", "selo").disabled, "marca o selo padrão")


func _soma(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


func _vendas(j: Jogador) -> void:
	j.inventario.itens["selo_prata"] = 25
	var t := _abrir(j, "captura", "selo_prata")
	var aco := j.inventario.aco_negro
	var preco := Colecao.preco_venda("selo_prata")
	_ok(_apertar(t, "vender", 1) and j.inventario.quantidade("selo_prata") == 24, "vender 1")
	_ok(_apertar(t, "vender", 10) and j.inventario.quantidade("selo_prata") == 14, "vender 10")
	_ok(_apertar(t, "vender", -1) and j.inventario.quantidade("selo_prata") == 14, "Tudo pede confirmação")
	_ok(_apertar(t, "vender", -1) and j.inventario.quantidade("selo_prata") == 0, "o segundo toque vende tudo")
	_ok(j.inventario.aco_negro == aco + 25 * preco, "o Aço da venda bate")
	for id in ["po_arcano", "pergaminho_avalanche", "bussola_rastreio"]:  # nunca foram vendidos
		_ok(not TelaMochila.vende(j, id), "%s não se vende" % id)
	_ok(TelaMochila.vende(j, "pedra_fogo") and TelaMochila.vende(j, "pedra_universal"), "as pedras se vendem aqui")


func _busca(j: Jogador) -> void:
	var t := _abrir(j)
	t._campo.text = "pocao"
	t._campo.text_changed.emit("pocao")
	_ok(t._casas.has("pocao") and t._casas.has("super_pocao") and t._casas.size() == 2, "a busca ignora acento")
	t._campo.text_changed.emit("avalanche")
	_ok(t._casas.has("pergaminho_avalanche"), "a busca acha pergaminho estando em outra aba")
	await _foto(t, "mochila_busca")
	t._trocar("golpes", "tenho", "fogo")
	_ok(t.busca == "" and not t._casas.is_empty() and t._casas.keys().all(func(i): return TelaMochila.elemento_do_golpe(i) == "fogo"), "pergaminhos por elemento")
	await _foto(t, "mochila_pergaminhos_fogo")


## Cada botão que sai da Mochila fecha a tela e abre a certa.
func _destinos(j: Jogador) -> void:
	var de := {"rotina": "tesouro_ouro", "espiritos": "bau_espiritual", "ovos": "incubadora_azul", "oficios": "fragmento_minerio",
		"rastreio": "bussola_rastreio", "arvore": "essencia_mistica", "montarias": "lume", "guilda": "brasao_guilda", "estabulo": "po_arcano",
		"evolucao": "doce_universal", "cidade": "aco_negro", "oficina": "isca_aromatica", "diario": "essencia_arcana", "deck": "carta_aleatoria"}
	j.mundo["guilda"] = j.mundo.get("guilda", {})
	for d in de:
		var t := _abrir(j)
		t.escolhido = de[d]
		t.ir(d)
		for i in 3:
			await process_frame
		var filhos: Array = mundo.camada_modal.get_children().filter(func(c): return not c.is_queued_for_deletion())
		var abriu: bool = filhos.size() == 1 and not filhos[0] is TelaMochila
		_ok(abriu, "o botão %s abre outra tela" % d)
		if abriu and TELAS[d] != "":
			_ok(filhos[0].get_script().get_global_name() == TELAS[d], "%s abriu %s" % [d, filhos[0].get_script().get_global_name()])
		if d == "rotina" and abriu:
			_ok(is_instance_valid(mundo.tela_rotina.abertura), "o baú já abre na Rotina")


func _colecao() -> void:
	while mundo.camada_modal.get_child_count() > 0:
		mundo.camada_modal.get_child(-1).free()
	mundo.bloqueado = false
	mundo.abrir_colecao()
	await _foto(null, "colecao_nova")
	mundo.camada_modal.get_child(-1).abrir_mochila()
	await process_frame
	await process_frame
	_ok(mundo.camada_modal.get_child(-1) is TelaMochila, "a Coleção abre a mesma Mochila")
