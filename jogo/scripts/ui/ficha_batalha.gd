class_name FichaBatalha
extends PanelContainer
## Ficha rápida de uma criatura no meio da luta (toque nela): vida, elementos, de quem apanha mais,
## o que ela aguenta bem, golpes e os estados explicados. Fecha com um toque em qualquer lugar.

const LARG := 372.0


static func abrir(pai: Control, m: Mistico, do_jogador: bool, extra := "", pm := -1) -> FichaBatalha:
	fechar(pai)
	var f := FichaBatalha.new()
	f.name = "FichaBatalha"
	f.z_index = 30
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	f.add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.05, 0.15, 0.97), 16, Tema.cor_elemento(String(m.elementos[0])), 3, 12))
	pai.add_child(f)
	f._montar(m, do_jogador, extra, pm)
	f.reset_size()
	var alt := f.get_combined_minimum_size().y
	# do lado contrário da criatura, para não tampar quem o jogador está olhando
	f.position = Vector2(1280 - LARG - 60 if do_jogador else 30.0, clampf(330.0 - alt / 2.0, 14.0, maxf(14.0, 706.0 - alt)))
	f.pivot_offset = Vector2(LARG / 2, alt / 2)
	f.scale = Vector2(0.92, 0.92)
	f.create_tween().tween_property(f, "scale", Vector2.ONE, 0.12)
	Som.efeito("ui_abrir", -6.0)
	return f


static func aberta(pai: Control) -> bool:
	return pai != null and pai.has_node("FichaBatalha")


static func fechar(pai: Control) -> bool:
	if not aberta(pai):
		return false
	var f := pai.get_node("FichaBatalha")
	f.name = "FichaFechando"
	f.queue_free()
	return true


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		accept_event()
		fechar(get_parent() as Control)


static func fraquezas(m: Mistico) -> Dictionary:
	var r := {"apanha": [], "aguenta": []}
	for e in Dados.elementos:  # todos: Metal, Elétrico, Fantasma e Dragão também pesam
		if e == "neutro":
			continue
		var x := Dados.multiplicador(e, m.elementos)
		if x > 1.0:
			r.apanha.append(e)
		elif x < 1.0:
			r.aguenta.append(e)
	return r


static func _cores(els: Array) -> String:
	if els.is_empty():
		return "[color=#b8b0d8]nenhum[/color]"
	return "  ".join(els.map(func(e): return "[color=#%s]● %s[/color]" % [Tema.cor_elemento(String(e)).lightened(0.25).to_html(false), Dados.nome_elemento(String(e))]))


func _texto(v: VBoxContainer, bb: String, tam := 15) -> void:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(LARG - 32, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", tam)
	r.text = bb
	v.add_child(r)


func _montar(m: Mistico, do_jogador: bool, extra: String, pm: int) -> void:
	custom_minimum_size = Vector2(LARG, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var t := Tema.label(m.nome_exibido() + m.marcas(), 22, Tema.OURO, true)
	v.add_child(t)
	v.add_child(Tema.label("Nv %d · PM %d · %s · HP %d/%d%s" % [m.nivel, pm if pm >= 0 else m.pm(), SeloRaridade.nome(m.raridade), m.hp, m.hp_max, extra], 14, Tema.TEXTO_SUAVE))
	_texto(v, _cores(m.elementos))
	var fr := fraquezas(m)
	_texto(v, "[color=#ff9d8f]Apanha mais de:[/color]  " + _cores(fr.apanha))
	_texto(v, "[color=#7dffa0]Aguenta bem:[/color]  " + _cores(fr.aguenta))
	v.add_child(HSeparator.new())
	var linhas: Array = []
	for gid in m.golpes:
		var g: Dictionary = Dados.golpes[gid]
		linhas.append("[color=#%s]●[/color] %s  [color=#b8b0d8]%s[/color]" % [Tema.cor_elemento(String(g.elemento)).lightened(0.25).to_html(false), g.nome,
			("poder %d" % int(g.poder)) if int(g.poder) > 0 else "apoio"])
	_texto(v, "\n".join(linhas))
	var est := IconesEstado.lista(m)
	if not est.is_empty():
		v.add_child(HSeparator.new())
		var le: Array = []
		for e in est.slice(0, 5):
			var expl := String((Dados.estados.get(e.id, {}) as Dictionary).get("texto", ""))
			le.append("[color=#%s]%s %s[/color]%s%s" % [(e.cor as Color).to_html(false), e.icone, e.nome,
				(" (%d turno%s)" % [e.turnos, "s" if e.turnos > 1 else ""]) if int(e.turnos) > 0 else "", (" [color=#cfc8ea]" + expl + "[/color]") if expl != "" else ""])
		_texto(v, "\n".join(le), 14)
	v.add_child(Tema.label("Seu time" if do_jogador else "Toque na ficha para fechar", 14, Tema.TEXTO_SUAVE))
