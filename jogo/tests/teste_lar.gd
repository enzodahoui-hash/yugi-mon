extends SceneTree
## O Lar: botão Ir para casa [L] (com a Cabana mostra onde conseguir casa: Mural da Oficina, ramo Casa),
## Painel do Lar dentro de casa, Editor da Casa, clima da casa, Aconchego e o Pet da Casa com bônus.
## Com vídeo, salva o painel, o editor, a tela do pet, o clima da noite e o aviso da Cabana.

var falhas := 0
var rng := RandomNumberGenerator.new()


func _checar(ok: bool, nome: String) -> void:
	if not ok:
		falhas += 1
		print("FALHOU: ", nome)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_lar.json"  # nunca toca no save real
	Oficina.sem_provas = true  # as provas têm teste próprio (teste_desafio)
	Dados.garantir()
	rng.seed = 7171
	_save_antigo()
	_aconchego()
	_clima()
	_pet()
	_bonus()
	_carinho_presente()
	await _mundo_casa()
	print("LAR %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _novo(nivel_mago := 12) -> Jogador:
	var j := Jogador.novo("Morador", "fogo", rng)
	j.nivel = nivel_mago
	return j


## Uma criatura do estábulo fora do time, do elemento pedido.
func _criatura(j: Jogador, el: String, raridade := "") -> Mistico:
	for id in Dados.especies:
		var e: Dictionary = Dados.especies[id]
		if String(e.get("elementos", [""])[0]) == el and (raridade == "" or String(e.get("raridade", "")) == raridade):
			var m := Mistico.criar(id, 10, rng)
			j.adicionar_mistico(m, "Teste")
			j.time_ids.erase(m.uid)
			return m
	return null


## Save de antes do Lar abre: sem clima, sem pet, sem afeto.
func _save_antigo() -> void:
	var j := _novo()
	var d := j.to_dict()
	d.erase("casa")
	var j2 := Jogador.from_dict(d)
	_checar(Lar.clima(j2) == "natural", "save antigo: clima Natural")
	_checar(Lar.pet(j2) == null and Lar.afeto(j2) == 0, "save antigo: sem pet")
	_checar(Lar.mult(j2, "aco") == 1.0 and Lar.mult(j2, "xp") == 1.0, "sem pet não muda nada")
	_checar(not Lar.pode_carinho(j2, 1000000), "sem pet não tem carinho")


## Aconchego: mais móveis e mais categorias sobem os pontos; o nível segue a tabela.
func _aconchego() -> void:
	var j := _novo()
	Casa.estado(j)
	_checar(Lar.aconchego(j) == 0 and Lar.nivel_aconchego(j) == 0, "casa vazia: Aconchego 0 (Simples)")
	_checar(Lar.nome_aconchego(0) == "Simples" and Lar.nome_aconchego(4) == "Lendária", "nomes dos níveis")
	_checar(Lar.proximo_aconchego(j) == 40, "próximo nível pede 40")
	Casa.montar(j, "casa_jogador_1")
	var a1 := Lar.aconchego(j)
	_checar(a1 > 0, "móveis da Cabana dão Aconchego (%d)" % a1)
	var ids: Array = Casa.catalogo().moveis.keys()
	for i in 40:
		j.casa.moveis.append({"id": String(ids[i % ids.size()]), "comodo": "casa_jogador_1", "x": 1, "y": 1, "giro": 0})
	var a2 := Lar.aconchego(j)
	_checar(a2 > a1 and Lar.nivel_aconchego(j) >= 2, "muitos móveis sobem o Aconchego (%d, nível %d)" % [a2, Lar.nivel_aconchego(j)])


func _clima() -> void:
	var j := _novo()
	_checar(Lar.clima(j) == "natural" and Lar.cor_clima(j) == Color.WHITE, "clima padrão é Natural e não tinge")
	Lar.definir_clima(j, "noite")
	_checar(Lar.clima(j) == "noite", "clima Noite")
	Lar.definir_clima(j, "inventado")
	_checar(Lar.clima(j) == "noite", "clima inválido é ignorado")
	var volta := Jogador.from_dict(j.to_dict())
	_checar(Lar.clima(volta) == "noite", "clima vai e volta no save")


func _pet() -> void:
	var j := _novo()
	var do_time: Mistico = j.time()[0] if not j.time().is_empty() else null
	if do_time:
		_checar(Lar.escolher_pet(j, do_time) != "" and Lar.pet(j) == null, "criatura do time não vira pet")
	var m := _criatura(j, "fogo")
	_checar(Lar.escolher_pet(j, m) == "" and Lar.pet(j) == m, "criatura fora do time vira pet")
	var volta := Jogador.from_dict(j.to_dict())
	_checar(Lar.pet(volta) != null and Lar.pet(volta).uid == m.uid, "pet vai e volta no save")
	j.time_ids.append(m.uid)
	_checar(Lar.pet(j) == null, "foi para o time: deixa de ser pet")
	j.time_ids.erase(m.uid)
	Lar.escolher_pet(j, m)
	Lar.remover_pet(j)
	_checar(Lar.pet(j) == null, "tirar o pet")


## Bônus pelo elemento: fogo dá Aço, água XP, floresta Pó, vento ovos, elétrico XP do mago.
func _bonus() -> void:
	for par in [["fogo", "aco"], ["agua", "xp"], ["floresta", "po"], ["vento", "ovos"], ["eletrico", "xp_mago"]]:
		var j := _novo()
		var m := _criatura(j, String(par[0]))
		if m == null:
			continue
		Lar.escolher_pet(j, m)
		var chave := String(par[1])
		_checar(Lar.mult(j, chave) > 1.0, "pet de %s dá bônus em %s (×%.2f)" % [par[0], chave, Lar.mult(j, chave)])
		for outra in ["aco", "xp", "po", "ovos", "xp_mago"]:
			if outra != chave:
				_checar(Lar.mult(j, outra) == 1.0, "pet de %s não mexe em %s" % [par[0], outra])
		_checar(Lar.texto_bonus(j).begins_with("+"), "texto do bônus (%s)" % Lar.texto_bonus(j))
	# raridade, afeto e a Cama do Companheiro aumentam
	var j := _novo()
	var m := _criatura(j, "fogo")
	Lar.escolher_pet(j, m)
	var v0 := Lar.valor_bonus(j)
	Casa.estado(j)["pet_afeto"] = {m.uid: 10}
	var v1 := Lar.valor_bonus(j)
	_checar(v1 > v0 * 1.9, "afeto máximo dobra o bônus (%.3f → %.3f)" % [v0, v1])
	j.oficina.append("cama_pet")
	_checar(Lar.tem_cama_pet(j) and Lar.valor_bonus(j) > v1 * 1.4, "Cama do Companheiro dá ×1,5")
	var no := Oficina.no("cama_pet")
	_checar(not no.get("em_breve", false), "a Cama do Companheiro saiu do Em breve")


func _carinho_presente() -> void:
	var j := _novo()
	var m := _criatura(j, "agua")
	Lar.escolher_pet(j, m)
	var agora := 1_800_000_000
	_checar(Lar.pode_carinho(j, agora), "carinho disponível")
	var t := Lar.carinho(j, agora)
	_checar(t.contains("Afeto 1/10") and Lar.afeto(j) == 1, "carinho sobe o afeto (%s)" % t)
	_checar(not Lar.pode_carinho(j, agora + 60) and Lar.afeto(j) == 1, "só um carinho por dia")
	Lar.carinho(j, agora + 60)
	_checar(Lar.afeto(j) == 1, "o segundo carinho do dia não sobe")
	Lar.carinho(j, agora + 86400)
	_checar(Lar.afeto(j) == 2, "no dia seguinte sobe de novo")
	var aco0 := j.inventario.aco_negro
	var pr := Lar.presente(j, agora, rng)
	_checar(not pr.is_empty() and int(pr.qtd) > 0, "presente do dia (%s)" % pr.get("texto", ""))
	_checar(Lar.presente(j, agora + 100, rng).is_empty(), "um presente por dia")
	_checar(not Lar.presente(j, agora + 86400, rng).is_empty(), "outro presente no dia seguinte")
	_checar(j.inventario.aco_negro >= aco0, "presentes não tiram nada")


func _abrir(j: Jogador) -> Control:
	var cena: Control = load("res://scenes/mundo.tscn").instantiate()
	cena.jogador = j
	cena.entrada_real = false
	cena._vaga_apresentada = true
	root.add_child(cena)
	for i in 20:
		await process_frame
	return cena


func _esperar(seg: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < seg * 1000.0:
		await process_frame


func _print(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://prints")
	img.save_png("res://prints/%s.png" % nome)


func _mundo_casa() -> void:
	# 1) Só com a Cabana: o botão Casa explica onde conseguir casa
	var j := _novo(12)
	j.mundo.mapa = "reino_inicial"
	j.mundo.x = 45
	j.mundo.y = 41
	j.mundo["tutorial_visto"] = true
	var cena: Control = await _abrir(j)
	_checar(cena.btn_casa != null and cena.btn_casa.is_inside_tree(), "botão Casa na barra")
	cena.bloqueado = false
	cena.ir_para_casa()
	await process_frame
	_checar(cena.ultimo_aviso_casa == "oficina", "com a Cabana, mostra o Mural da Oficina")
	await _esperar(0.4)
	await _print("lar_cabana_aviso")
	cena._fechar_modal(cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1))
	cena.queue_free()
	await process_frame

	# 2) Com a Casinha: vai direto e volta para onde estava
	var j2 := _novo(12)
	j2.inventario.aco_negro = 99999
	_checar(Casa.ampliar(j2), "amplia para a Casinha")
	j2.mundo.mapa = "reino_inicial"
	j2.mundo.x = 45
	j2.mundo.y = 41
	j2.mundo["tutorial_visto"] = true
	Casa.estado(j2)["aviso_bau"] = true  # sem a fala de novidade por cima dos prints
	var pet := _criatura(j2, "fogo")
	Lar.escolher_pet(j2, pet)
	cena = await _abrir(j2)
	var de := Vector2i(cena.pos)
	cena.bloqueado = false
	cena.ir_para_casa()
	await _esperar(1.6)
	_checar(cena.mapa.id == Casa.mapa_do_nivel(j2), "botão Casa leva para a casa (%s)" % cena.mapa.id)
	_checar(not j2.mundo.get("antes_casa", {}).is_empty(), "lembra de onde veio")
	_checar(cena.casa_ui.painel.visible, "Painel do Lar aparece em casa")
	_checar(int(Casa.estado(j2).get("pet_presente", -1)) >= 0, "presente do pet ao chegar")
	await _esperar(1.5)
	_checar(cena.casa_ui.pet_pos.x >= 0, "o pet anda pela casa")
	await _esperar(2.5)
	await _print("lar_painel")
	# carinho
	var af := Lar.afeto(j2)
	cena.casa_ui.carinho_no_pet()
	_checar(Lar.afeto(j2) == af + 1, "carinho pelo mundo sobe o afeto")
	# clima
	Lar.definir_clima(j2, "noite")
	cena.casa_ui.aplicar_clima()
	await _esperar(0.5)
	await _print("lar_noite")
	Lar.definir_clima(j2, "natural")
	cena.casa_ui.aplicar_clima()
	# editor
	cena.casa_ui.alternar_decorar()
	await _esperar(0.4)
	_checar(cena.casa_ui.decorando and not cena.casa_ui.painel.visible, "Editor abre e esconde o painel")
	_checar(cena.casa_ui._editor_topo != null and cena.casa_ui._editor_topo.is_inside_tree(), "faixa do Editor no topo")
	await _print("lar_editor")
	cena.casa_ui.sair_decorar()
	await process_frame
	_checar(not cena.casa_ui.decorando and cena.casa_ui.painel.visible, "sair do Editor volta o painel")
	# o tamanho do pet segue a altura da criatura
	var alt_antes := 0.0
	for id in ["brasalim", "brasarion", "brasoberano", "glaciomar"]:
		var gp := Mistico.criar(id, 30, rng)
		gp.altura_m = float(Dados.especies[id].altura_m)
		j2.adicionar_mistico(gp, "Teste")
		j2.time_ids.erase(gp.uid)
		Lar.escolher_pet(j2, gp)
		cena._ate_conquistas = 99999
		j2.avisos.clear()
		cena.casa_ui.pet_pos = Vector2(-1, -1)
		await _esperar(0.1)
		cena.casa_ui.pet_pos = Vector2(cena.pos) + Vector2(-2, 0)
		cena.casa_ui.pet_caminho.clear()
		cena.casa_ui.pet_dorme = false
		cena.casa_ui.pet_tempo = 9.0
		await _esperar(4.2 if id == "brasalim" and DisplayServer.get_name() != "headless" else 0.15)
		var alt := CasaUI.altura_na_casa(gp)
		_checar(alt > alt_antes, "%s (%.1f m) é maior que a anterior: %.0f px" % [id, gp.altura_m, alt])
		_checar(absf(cena.casa_ui._pet_tex.get_height() - alt) < 2.0 or cena.casa_ui._pet_tex.get_width() > alt * 1.3, "%s desenhada nesse tamanho" % id)
		alt_antes = alt
		await _print("lar_tamanho_" + id)
	_checar(alt_antes > 180.0, "lendária de 3,4 m ocupa quase 4 casas de altura")
	# quem segue o mago também cresce, e não aparece duas vezes em casa
	var pet_atual := Lar.pet(j2)
	j2.companheiro_uid = pet_atual.uid
	cena._atualizar_hud()
	cena._atualizar_companheiro()
	_checar(cena.companheiro == pet_atual and cena.casa_ui.mora_aqui(pet_atual.uid), "o pet não aparece de novo atrás do mago")
	var seg := Mistico.criar("brasoberano", 30, rng)
	seg.cintilante = true
	seg.cor_giro = 0.5
	j2.adicionar_mistico(seg, "Teste")
	j2.companheiro_uid = seg.uid
	cena._atualizar_companheiro()
	_checar(not cena.casa_ui.mora_aqui(seg.uid), "outro companheiro segue o mago dentro de casa")
	# na frente do mago, o grandão fica transparente
	cena.casa_ui.pet_pos = Vector2(cena.pos) + Vector2(0, 1)
	await _esperar(0.1)
	await _print("lar_tamanho_frente")
	# tela do pet
	cena.casa_ui.abrir_pet()
	await _esperar(0.6)
	await _print("lar_pet")
	cena._fechar_modal(cena.camada_modal.get_child(cena.camada_modal.get_child_count() - 1))
	await process_frame
	# volta para onde estava
	cena.bloqueado = false
	cena.ir_para_casa()
	await _esperar(1.6)
	_checar(cena.mapa.id == "reino_inicial" and Vector2i(cena.pos) == de, "[L] em casa volta para onde estava (%s %s)" % [cena.mapa.id, cena.pos])
	_checar(j2.mundo.get("antes_casa", {}).is_empty(), "esquece o lugar ao voltar")
	_checar(not cena.casa_ui.painel.visible, "painel some fora de casa")
	await _esperar(3.5)
	await _print("mundo_companheiro_grande")
	j2.companheiro_uid = pet.uid
	cena._atualizar_companheiro()
	await _esperar(0.6)
	await _print("mundo_companheiro_pequeno")
	cena.queue_free()
	await process_frame
