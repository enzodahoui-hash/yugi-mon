class_name GinasiosUI
extends RefCounted
## As Torres (ginásios de rua) no mundo: ocupam 3 casas, mostram a cor de quem domina, a guardiã mais forte em cima e,
## quando há raid, o casulo com a contagem ou o chefe com o tempo que resta. Regras em core/ginasios.gd e core/raids.gd.

const TAM := TorreViva.TAM
const ALTAR := 48.0  # altura do tampo dentro da arte da torre

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaTorre
var _t_confere := 3.0
var _vistas := {}  # a forma de cada torre que está na tela: quando o dono muda, ela se transforma
var _viradas := {}  # id da torre: {de, t0}
var _fechados := {}  # casulos que o jogador viu fechados: avisa quando abrirem


func _init(mundo) -> void:
	m = mundo


static func casulo_de(estrelas: int) -> int:
	return 1 if estrelas <= 2 else (2 if estrelas == 3 else 3)


# ================================================================ no mapa

## Depois da festa e da semana, que mexem nos extras do mapa.
func ao_entrar() -> void:
	Ginasios.avancar(m.jogador)
	_fechados = {}
	_vistas = {}
	_viradas = {}
	if not m.mapa.exterior:
		return
	for t in Ginasios.torres_do_mapa(m.mapa.id):
		Ginasios.torre(m.jogador, String(t.id))
		for i in [-1, 0, 1]:
			m.mapa.extras[Vector2i(int(t.x) + i, int(t.y))] = "torre|" + String(t.id)


func eh(k: String) -> bool:
	return k.begins_with("torre|")


func lista() -> Array:
	var r: Array = []
	if m.mapa.exterior:
		for t in Ginasios.torres_do_mapa(m.mapa.id):
			r.append({"y": (int(t.y) + 1) * m.T - 1.0, "tipo": "torre", "torre": t})
	return r


func dica(k: String) -> String:
	var id := k.trim_prefix("torre|")
	var f := Raids.na_torre(m.jogador, m.mapa.id, id)
	if not f.is_empty() and Raids.aberta(f):
		return "[E] Torre %s: raid %s" % [Ginasios.info(id).nome, "★".repeat(int(f.estrelas))]
	var tr := Ginasios.torre(m.jogador, id)
	return "[E] Torre %s (%s)" % [Ginasios.info(id).nome, Ginasios.nome_ordem(String(tr.ordem))]


func interagir(k: String) -> void:
	abrir(k.trim_prefix("torre|"))


func _base(t: Dictionary) -> Vector2:
	return Vector2(int(t.x) * m.T + m.T / 2.0, (int(t.y) + 1) * m.T + 2.0) - m.camera


func _na_tela(p: Vector2) -> bool:
	return p.x > -140 and p.x < m.size.x + 140 and p.y > -30 and p.y < m.size.y + 380


func desenhar(c: Control, o: Dictionary) -> void:
	var t: Dictionary = o.torre
	var base := _base(t)
	if not _na_tela(base):
		return
	var tr := Ginasios.torre(m.jogador, String(t.id))
	var ordem := String(tr.ordem)
	var cor := Ginasios.cor(ordem)
	var relogio: float = m._t + int(t.x)
	var v := _virada(String(t.id), ordem)
	if v.has("p"):
		TorreViva.desenhar_virada(c, base.round(), 1.0, String(v.de), ordem, float(v.p), relogio, tr.guardas.size())
		if float(v.p) < TorreViva.TROCA + 0.5:
			return
	else:
		TorreViva.desenhar(c, base.round(), 1.0, String(v.de), relogio, tr.guardas.size())
	var altar := base + Vector2(0, ALTAR - TAM.y)
	var pulso := 0.5 + 0.5 * sin(m._t * 2.2 + int(t.x))
	var f := Raids.na_torre(m.jogador, m.mapa.id, String(t.id))
	if not f.is_empty():
		_desenhar_raid(c, f, altar, pulso)
		return
	# luz do tampo na cor da Ordem
	c.draw_set_transform(altar, 0.0, Vector2(1.0, 0.28))
	c.draw_circle(Vector2.ZERO, 40 + pulso * 4, Color(cor.lightened(0.3), 0.16 + 0.10 * pulso))
	c.draw_set_transform(Vector2.ZERO)
	var g := Ginasios.destaque(m.jogador, tr)
	if g.is_empty():
		return
	var mi := Ginasios.mistico_de(m.jogador, g)
	var ct := PecasGinasio.recorte(mi.especie_id, 92)
	if ct:
		var a := Ginasios.animo_agora(tr, g) / 100.0
		var tam := ct.get_size()
		var resp: float = 1.0 + sin(m._t * 2.4 + int(t.y)) * 0.018
		var r := Rect2(altar + Vector2(-tam.x / 2.0, 6 - tam.y * resp), Vector2(tam.x, tam.y * resp))
		c.draw_texture_rect(ct, r, false, Color(0.62, 0.6, 0.72).lerp(Color.WHITE, clampf(a * 1.6, 0.0, 1.0)))


## Que forma desenhar: {de} parada ou {de, p} se transformando há `p` segundos. Com uma tela aberta por cima, espera:
## o jogador vê a mudança quando volta ao mapa.
func _virada(id: String, ordem: String) -> Dictionary:
	if not _vistas.has(id):
		_vistas[id] = ordem
	if _viradas.has(id):
		var p: float = m._t - float(_viradas[id].t0)
		if p < TorreViva.VIRADA:
			if p >= TorreViva.TROCA and not _viradas[id].has("som"):
				_viradas[id]["som"] = true
				Som.efeito("conquista" if ordem != "" and ordem == Ginasios.ordem(m.jogador) else "veio_quebra")
			return {"de": _viradas[id].de, "p": p}
		_viradas.erase(id)
	if _vistas[id] != ordem:
		if m.bloqueado:
			return {"de": _vistas[id]}
		_viradas[id] = {"de": _vistas[id], "t0": m._t}
		_vistas[id] = ordem
		Som.efeito("totem_girar")
		return {"de": _viradas[id].de, "p": 0.0}
	return {"de": ordem}


func _desenhar_raid(c: Control, f: Dictionary, altar: Vector2, pulso: float) -> void:
	var est := int(f.estrelas)
	var cor: Color = [Color("#a35cff"), Color("#ff8a2a"), Color("#28d0ff")][casulo_de(est) - 1]
	for i in 3:
		c.draw_circle(altar + Vector2(0, -52), 78.0 - i * 20 + pulso * 6, Color(cor, 0.09))
	if not Raids.aberta(f):
		var falta := int(f.abre) - Raids.agora()
		var tex: Texture2D = m._textura("casulo_%d_hd" % casulo_de(est))
		var treme: float = sin(m._t * 38.0) * 2.0 if falta < 20 else 0.0  # quase abrindo
		if tex:
			c.draw_texture_rect(tex, Rect2((altar + Vector2(-42 + treme, -106 + sin(m._t * 2.0) * 4)).round(), Vector2(84, 102)), false)
		return
	var ct := PecasGinasio.recorte(String(f.chefe), 150)
	for k in 10:  # faíscas subindo em volta do chefe
		var fr := fposmod(m._t * 0.5 + k * 0.137, 1.0)
		var px: float = altar.x + sin(k * 2.4 + m._t * 0.8) * 64.0
		c.draw_rect(Rect2(Vector2(px, altar.y - fr * 150.0), Vector2(4, 4)), Color(cor.lightened(0.4), 1.0 - fr))
	if ct:
		var tam := ct.get_size()
		var sobe: float = sin(m._t * 1.8) * 3.0
		for d in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3)]:  # contorno aceso
			c.draw_texture_rect(ct, Rect2(altar + Vector2(-tam.x / 2.0, 8 - tam.y + sobe) + d, tam), false, Color(cor.r * 2.5, cor.g * 2.5, cor.b * 2.5, 0.35))
		c.draw_texture_rect(ct, Rect2(altar + Vector2(-tam.x / 2.0, 8 - tam.y + sobe), tam), false)


func _etiqueta(c: Control, p: Vector2, txt: String, cor: Color, borda: Color, tam := 17) -> void:
	var fonte: Font = m.get_theme_default_font()
	var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 24
	p.y = maxf(p.y, 24.0)  # colado na torre, o topo sai da tela: a etiqueta fica
	var r := Rect2((p - Vector2(w / 2.0, 15)).round(), Vector2(roundf(w), 28))
	c.draw_style_box(Tema.caixa(cor, 14, borda, 2, 0), r)
	c.draw_string(fonte, r.position + Vector2(0, 20), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, tam, Color.WHITE)


## Contagem da raid e PM da guardiã: por cima das árvores e dos prédios.
func desenhar_etiquetas(c: Control) -> void:
	if not m.mapa.exterior:
		return
	var fonte: Font = m.get_theme_default_font()
	for t in Ginasios.torres_do_mapa(m.mapa.id):
		var base := _base(t)
		if not _na_tela(base):
			continue
		var altar := base + Vector2(0, ALTAR - TAM.y)
		var f := Raids.na_torre(m.jogador, m.mapa.id, String(t.id))
		if not f.is_empty():
			var aberta := Raids.aberta(f)
			var y := maxf(altar.y - (172 if aberta else 132), 50.0)
			var s := maxi(0, int(f.expira if aberta else f.abre) - Raids.agora())
			_etiqueta(c, Vector2(base.x, y), "Treino" if bool(f.get("treino", false)) else "Mítica" if bool(f.get("mitica", false)) else PecasGinasio.relogio(s), Color("#c2264a") if bool(f.get("mitica", false)) else Color("#e2602a") if aberta else Color("#d8488c"), Color.WHITE)
			var e := "★".repeat(int(f.estrelas))
			var w := fonte.get_string_size(e, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			c.draw_string_outline(fonte, Vector2(base.x - w / 2.0, y - 22), e, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.9))
			c.draw_string(fonte, Vector2(base.x - w / 2.0, y - 22), e, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.OURO)
			continue
		if Vector2(int(t.x), int(t.y)).distance_to(m.pos_vis) > 9.0:
			continue
		var tr := Ginasios.torre(m.jogador, String(t.id))
		var g := Ginasios.destaque(m.jogador, tr)
		if g.is_empty():  # com guardiã, só a criatura aparece: o PM fica na tela da torre
			_etiqueta(c, Vector2(base.x, altar.y - 30), "Sem dono", Ginasios.cor(String(tr.ordem)).darkened(0.3), Color("#d8d2e6"), 15)


func desenhar_mini(mini: Control, esc: Vector2) -> void:
	if not m.mapa.exterior:
		return
	for t in Ginasios.torres_do_mapa(m.mapa.id):
		var cel := Vector2i(int(t.x), int(t.y))
		var f := Raids.na_torre(m.jogador, m.mapa.id, String(t.id))
		if f.is_empty() and not m.revelado[cel.y * m.mapa.largura + cel.x]:
			continue
		var p := (Vector2(cel) + Vector2(0.5, 0.5)) * esc
		var tr := Ginasios.torre(m.jogador, String(t.id))
		mini.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)]), Color(0, 0, 0, 0.85))
		mini.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4.5), p + Vector2(3.6, 0), p + Vector2(0, 4.5), p + Vector2(-3.6, 0)]), Ginasios.cor(String(tr.ordem)))
		if not f.is_empty():
			mini.draw_arc(p, 7.0 + sin(m._t * 4.0), 0, TAU, 16, Color("#ff8a4a") if Raids.aberta(f) else Color("#ff6fae"), 2.0)


# ================================================================ o tempo

func processar(dt: float) -> void:
	_t_confere -= dt
	if _t_confere > 0.0 or m.bloqueado:
		return
	_t_confere = 5.0
	Ginasios.avancar(m.jogador)
	mostrar_noticias()
	for f in Raids.fendas_de(m.jogador, m.mapa.id):
		if not f.has("torre"):
			continue
		if not Raids.aberta(f):
			_fechados[f.torre] = true
		elif _fechados.has(f.torre):
			_fechados.erase(f.torre)
			Som.efeito("ovo_chocar")
			m._recompensa("ev_fendas", "O casulo se abriu!", "%s gigante na Torre %s, por 1 hora." % [Dados.especies[f.chefe].nome, Ginasios.info(String(f.torre)).nome], Color("#ff9a5a"))


func mostrar_noticias() -> void:
	var ns: Array = Ginasios.estado(m.jogador).noticias
	if ns.is_empty():
		return
	var quedas: Array = ns.filter(func(n): return n.size() > 5 and String(n[4]) == "queda")
	if not quedas.is_empty() and not DisplayServer.window_is_focused():
		DisplayServer.window_request_attention()  # jogando minimizado: o botão da janela pisca
	if quedas.size() >= 3:  # várias de uma vez (jogo fechado): um cartão só
		var total := 0
		for n in quedas:
			total += int(n[5])
			ns.erase(n)
		m._recompensa("ginasio", "%d criaturas suas caíram" % quedas.size(), "Elas voltaram com %d Lumes. Veja em Mago ▸ Ginásios e tome as torres de volta!" % total, Color("#ff9a7a"))
	for n in ns:
		m._recompensa(String(n[0]), String(n[1]), String(n[2]), Color(String(n[3])))
	if not quedas.is_empty():
		Som.efeito("veio_quebra")
	ns.clear()
	m._autosalvar()


# ================================================================ telas

signal _cor_escolhida(o: String)


## Garante que o jogador tem uma cor (saves de antes dos ginásios escolhem aqui).
func _pedir_cor() -> bool:
	if Ginasios.ordem(m.jogador) != "":
		return true
	var tl := TelaOrdem.new()
	tl.sugerida = m.jogador.elemento_inicial if Ginasios.cfg().ordens.has(m.jogador.elemento_inicial) else "fogo"
	tl.escolheu.connect(func(o): _cor_escolhida.emit(o))
	tl.tree_exiting.connect(func(): _cor_escolhida.emit(""))
	m._abrir_modal(tl)
	var o: String = await _cor_escolhida
	if o == "":
		return false
	Ginasios.escolher_ordem(m.jogador, o)
	# as torres sorteadas antes da escolha não podem já ser da cor dele
	Ginasios.estado(m.jogador).torres = {}
	m._fechar_modal(tl)
	Som.efeito("selo_gravar")
	m._recompensa("ginasio", Ginasios.nome_ordem(o), "Esta é a sua cor. Domine as torres dos reinos!", Ginasios.cor_clara(o))
	return true


func abrir(id: String) -> void:
	if m.bloqueado:
		return
	if not await _pedir_cor():
		return
	Ginasios.avancar(m.jogador)
	tela = TelaTorre.new()
	tela.jogador = m.jogador
	tela.id = id
	tela.mapa_id = m.mapa.id
	var tl := tela
	tl.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	tl.enfrentar_raid.connect(func(f):
		m._fechar_modal(tl)
		m.abrir_fenda(f))
	tl.lutar.connect(func(uids):
		m._fechar_modal(tl)
		lutar(id, uids))
	m._abrir_modal(tl)


func abrir_painel() -> void:
	if m.bloqueado:
		return
	if not await _pedir_cor():
		return
	Ginasios.avancar(m.jogador)
	var p := TelaGinasios.new()
	p.jogador = m.jogador
	p.mapa = m.mapa
	p.pos = m.pos
	p.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	p.ir_ate.connect(func(id):
		m._fechar_modal(p)
		ir_ate(id))
	p.montarias.connect(func():
		m._fechar_modal(p)
		m.montarias_ui.abrir_loja())
	p.placar.connect(func():
		m._fechar_modal(p)
		abrir_placar.call_deferred())
	m._abrir_modal(p)


## Placar das Ordens (F9).
func abrir_placar() -> void:
	if m.bloqueado:
		return
	if not Ginasios.liberado(m.jogador):
		m._dialogo(["Os ginásios abrem no nível de mago %d." % int(Ginasios.cfg().nivel_min)])
		return
	if not await _pedir_cor():
		return
	Ginasios.avancar(m.jogador)
	var p := TelaPlacarOrdens.new()
	p.jogador = m.jogador
	p.mapa_id = m.mapa.id
	p.ir_ate.connect(func(id):
		m._fechar_modal(p)
		ir_ate(id))
	m._abrir_modal(p)


func ir_ate(id: String) -> void:
	var c := Ginasios.celula(id)
	if not m.ir_ate_alvos({"celulas": [c, c + Vector2i.LEFT, c + Vector2i.RIGHT], "interagir": true, "onde": "a Torre %s" % Ginasios.info(id).nome}):
		m._toast("Não achei caminho até a torre daqui.", Tema.TEXTO_SUAVE)


## A luta inteira, com o resultado na própria tela e a volta para a torre.
func lutar(id: String, uids: Array) -> void:
	var j: Jogador = m.jogador
	var tr := Ginasios.torre(j, id)
	var time: Array = uids.map(func(u): return j.buscar(String(u))).filter(func(x): return x != null)
	var gs: Array = []
	for g in tr.guardas:  # da mais fraca para a mais forte
		gs.append({"m": Ginasios.mistico_de(j, g), "fator": Ginasios.fator(Ginasios.animo_agora(tr, g)), "guarda": g})
	gs.sort_custom(func(a, b): return a.m.pm() * a.fator < b.m.pm() * b.fator)
	if time.is_empty() or gs.is_empty():
		return
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	var cena := TelaBatalhaGinasio.new()
	cena.time = time
	cena.guardas = gs
	cena.reino = m.mapa.reino if m.mapa.reino != "" else "inicial"
	cena.nome_torre = String(Ginasios.info(id).nome)
	cena.ordem_rival = String(tr.ordem)
	cena.minha_ordem = Ginasios.ordem(j)
	m.camada_modal.add_child(cena)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaGinasio = await cena.terminou
	var venceu := b.estado == BatalhaGinasio.Estado.VITORIA
	var antes := PremioRaid.retrato(j)
	var r := Ginasios.fim_da_luta(j, id, b.caidas, time, venceu, m.rng, -1, b.entraram)
	if venceu:
		Sagas.juntos(j, "ginasio", 1, time)
	for l in b.time:
		if l.caiu():
			l.m.hp = 0
	m._curar_quem_lutou(b.entraram)
	m._autosalvar()
	var alvo: Mistico = Ginasios.oferta(j, b.caidas, r.tomou, m.rng) if venceu else null
	if alvo:
		r.textos.push_front("%s quer vir com você!" % ("★ BRILHANTE! %s" % alvo.nome if alvo.cintilante else alvo.nome))
	if venceu and gs.size() >= Recordes.TORRE_MIN and b.caidas.size() == gs.size():
		var rec := Recordes.marcar(j, "torre", ceili(float(Ginasios.cfg().batalha.tempo_max) - b.restante))
		if rec != "":
			r.textos.push_front(rec)
	cena.resultado(venceu, r.tomou, r.textos.map(func(x): return PremioRaid.sem_raros(String(x))).filter(func(x): return x != ""))
	ColunaLuz.festejar(cena, PremioRaid.ganhos(antes, PremioRaid.retrato(j)), Vector2(640, 150))
	await cena.fechou
	if alvo:
		await _capturar(id, alvo)
	cena.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	m._atualizar_hud()
	if venceu:
		abrir(id)


var tela_captura: TelaCaptura  # testes


## A guardiã vencida que quis vir: a tela de arremesso, com os selos que a torre dá.
func _capturar(id: String, alvo: Mistico) -> void:
	var j: Jogador = m.jogador
	var local := "Torre %s" % Ginasios.info(id).nome
	var base := Progressao.especie_base(alvo.especie_id)
	j.diario.especies_vistas[base] = int(j.diario.especies_vistas.get(base, 0)) + 1
	if alvo.cintilante:
		j.diario.cintilantes_vistos[alvo.especie_id] = int(j.diario.cintilantes_vistos.get(alvo.especie_id, 0)) + 1
	tela_captura = TelaCaptura.new()
	tela_captura.jogador = j
	tela_captura.sessao = Captura.na_torre(alvo)
	var faixa := Ginasios.faixa_pm(alvo)
	tela_captura.titulo = "%s%s  ·  Nv %d  ·  PM %d  (de %d a %d)" % ["★ " if alvo.cintilante else "", alvo.nome, alvo.nivel, alvo.pm(), faixa[0], faixa[1]]  # o PM só aparece aqui, no encontro
	tela_captura.local = local
	m.camada_modal.add_child(tela_captura)
	await tela_captura.terminou
	var txt := tela_captura.sessao.aplicar(j, local)
	if tela_captura.sessao.resultado == "capturado":
		for idm in Missoes.registrar(j, "capturar", 1, Dados.especies[alvo.especie_id].elementos):
			txt.append("Missão pronta: %s. Fale com %s!" % [Missoes.def(idm).titulo, Missoes.nome_giver(idm)])
	tela_captura.queue_free()
	tela_captura = null
	for t in txt:
		m._toast(t, Tema.BOM)
	m._autosalvar()
