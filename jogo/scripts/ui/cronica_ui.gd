class_name CronicaUI
extends RefCounted
## A Crônica no mundo: pistas no chão, a perseguição, o agente do Eclipse, os balões "!" e "?" em cima de quem tem
## missão, a seta até o alvo, o cartão de capítulo e a página no fim. As regras ficam em core/cronica.gd.
## As coisas no chão moram em mapa.extras com a chave "cron|<história>|<tipo>|<índice>".

const COR := Color("#c79bff")
const PERTO_FUGA := 3.4
const AGENTE := {"inicial": "eclipse_soldado"}
const FALTA_CHAO := Vector2i(-1, -1)

var m  # o mundo (scripts/ui/mundo.gd)
var cartao: Control  # cartão de capítulo na tela (não trava o jogo)
var _marcas := {}  # nome da pessoa -> "!" ou "?"
var _fumacas: Array = []  # {p: Vector2 em células, t}
var _alcance: PackedByteArray
var _alcance_de := ""
var _feito := ""  # o que já está posto no mapa (só recoloca quando muda)
var _cartoes: Array = []  # ids esperando o cartão
var _ocupada := false
var _ate_final := 1.0
var _corrida := {}  # saga: {id, t (segundos que faltam), total, acesas: [células]}
var relogio: Control


func _init(mundo) -> void:
	m = mundo


# ================================================================ estado no mapa

func ao_entrar() -> void:
	_corrida = {}
	_feito = ""
	_fumacas.clear()
	atualizar()


## Abre o que já pode começar, põe as coisas no chão e refaz os balões. Chamado a cada mudança do HUD.
func atualizar() -> void:
	if m.mapa == null:
		return
	for id in Cronica.ids("cronica"):
		if Cronica.liberada(m.jogador, id) and (id == "cap_ozne" or m.mapa.id == Cronica.mapa_de(id)):
			if Cronica.comecar(m.jogador, id):
				_cartoes.append(id)
	_colocar()
	_marcar()


func eh(k: String) -> bool:
	return k.begins_with("cron|")


func _colocar() -> void:
	var assina: String = m.mapa.id
	var aqui: Array = []
	for id in Cronica.ativas(m.jogador):
		if Cronica.mapa_de(id) == m.mapa.id:
			var e: Dictionary = Cronica.estado(m.jogador)[id]
			assina += "|%s:%d:%d:%d" % [id, int(e.passo), int(e.prog), (e.vistos as Array).size()]
			aqui.append(id)
	if assina == _feito:
		return
	_feito = assina
	for c in m.mapa.extras.keys():
		if eh(String(m.mapa.extras[c])):
			m.mapa.extras.erase(c)
	var usados: Array = []  # de todas as histórias deste mapa, já examinadas ou não: nada muda de lugar no meio
	for id in aqui:
		var p := Cronica.passo(m.jogador, id)
		var e: Dictionary = Cronica.estado(m.jogador)[id]
		var chave := "%s#%d" % [id, int(e.passo)]  # sempre no mesmo lugar, mesmo depois de carregar o save
		match String(p.get("tipo", "")):
			"pistas":
				var vistos: Array = (e.vistos as Array).map(func(x): return int(x))
				for i in (p.pistas as Array).size():
					var c := achar_lugar(id, String(p.pistas[i].onde), "%s:%d" % [chave, i], usados)
					if c != FALTA_CHAO and not i in vistos:
						m.mapa.extras[c] = "cron|%s|pista|%d" % [id, i]
			"perseguir":
				var i := mini(int(e.prog), (p.pontos as Array).size() - 1)
				var cel := achar_lugar(id, String(p.pontos[i]), "%s:%d" % [chave, i], usados)
				if cel != FALTA_CHAO:
					m.mapa.extras[cel] = "cron|%s|fuga|%d" % [id, i]
			"corrida":
				if _corrida.get("id", "") != id:
					e.prog = 0  # corrida interrompida (saiu do mapa ou carregou o save) recomeça do zero
				for i in int(p.n):
					var c := achar_lugar(id, String(p.onde), "%s:%d" % [chave, i], usados)
					if c != FALTA_CHAO:
						m.mapa.extras[c] = "cron|%s|luz|%d" % [id, i]
			"chefe":
				var c := achar_lugar(id, String(p.onde), chave, usados)
				if c != FALTA_CHAO:
					m.mapa.extras[c] = "cron|%s|chefe|0" % id
			"duelo":
				if not String(p.onde).begins_with("n:") or cel_de(String(p.quem)) == FALTA_CHAO:
					var c := achar_lugar(id, String(p.onde), chave, usados)
					if c != FALTA_CHAO:
						m.mapa.extras[c] = "cron|%s|agente|0" % id


## Chão onde dá para chegar a pé a partir da chegada do mapa.
func _alcancavel() -> PackedByteArray:
	if _alcance_de == m.mapa.id:
		return _alcance
	_alcance_de = m.mapa.id
	_alcance = PackedByteArray()
	_alcance.resize(m.mapa.largura * m.mapa.altura)
	var ini: Vector2i = m.mapa.chegada
	if ini.x < 0 or not m.mapa.passavel(ini):
		ini = m.pos
	var fila: Array[Vector2i] = [ini]
	_alcance[ini.y * m.mapa.largura + ini.x] = 1
	var i := 0
	while i < fila.size():
		var c := fila[i]
		i += 1
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var v: Vector2i = c + d
			if m.mapa.dentro(v) and _alcance[v.y * m.mapa.largura + v.x] == 0 and m.mapa.passavel(v) and m.mapa.porta_em(v).is_empty():
				_alcance[v.y * m.mapa.largura + v.x] = 1
				fila.append(v)
	return _alcance


## Livre sem contar as coisas da própria Crônica (senão examinar uma pista mudaria as outras de lugar).
func _livre(c: Vector2i) -> bool:
	return m.mapa.passavel(c) or (m.mapa.dentro(c) and eh(String(m.mapa.extras.get(c, ""))))


## Célula boa para pôr alguma coisa: dá para chegar, não fecha passagem e não fica na frente de porta.
func _serve(c: Vector2i) -> bool:
	if not m.mapa.dentro(c) or _alcancavel()[c.y * m.mapa.largura + c.x] == 0 or not _livre(c) or c == m.mapa.chegada or m.mapa.tile(c) == "\"":
		return false
	var livres := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var v := c + Vector2i(dx, dy)
			if v == c:
				continue
			if _livre(v):
				livres += 1
				if not m.mapa.porta_em(v).is_empty():
					return false
			elif dx == 0 or dy == 0:
				return false
	return livres >= 7


## Acha a célula para "@lugar", "#Zona", "p7" ou "n:Nome". A mesma chave dá sempre a mesma célula; `usados` afasta
## uma coisa da outra e recebe a escolhida.
func achar_lugar(id: String, onde: String, chave: String, usados: Array) -> Vector2i:
	var cands: Array[Vector2i] = []
	if onde.begins_with("#"):
		for z in m.mapa.zonas:
			if String(z.nome) == onde.substr(1):
				var q: Array = z.ret
				for y in range(int(q[1]), int(q[3]) + 1):
					for x in range(int(q[0]), int(q[2]) + 1):
						if _serve(Vector2i(x, y)):
							cands.append(Vector2i(x, y))
	else:
		var centro := FALTA_CHAO
		if onde.begins_with("@"):
			for l in Lugares.da_cidade(m.mapa):
				if String(l.tipo) == onde.substr(1):
					centro = l.portas[0]
					break
		else:
			centro = cel_fixa(Cronica.nome_de(m.jogador, id, onde))
		if centro == FALTA_CHAO:
			return FALTA_CHAO
		for raio in [4, 7, 11, 16]:
			cands.clear()
			for y in range(centro.y - raio, centro.y + raio + 1):
				for x in range(centro.x - raio, centro.x + raio + 1):
					var c := Vector2i(x, y)
					if (c - centro).length() >= 1.9 and _serve(c):
						cands.append(c)
			if cands.size() >= 3:
				break
	var semente := hash(chave) & 0xffff
	var notas: Array = []
	for c in cands:
		if not c in usados:
			notas.append([hash(Vector3i(c.x, c.y, semente)), c])
	if notas.is_empty():
		return FALTA_CHAO
	notas.sort_custom(func(a, b): return a[0] < b[0])
	var melhor: Vector2i = notas[0][1]
	var longe := -1.0
	for n in notas.slice(0, 16):
		var perto := 999.0
		for u in usados:
			perto = minf(perto, (n[1] - (u as Vector2i)).length())
		if perto > longe:
			longe = perto
			melhor = n[1]
	usados.append(melhor)
	return melhor


## Onde a pessoa mora no mapa (quem passeia conta pelo primeiro ponto do caminho: não muda de hora em hora).
func cel_fixa(nome: String) -> Vector2i:
	for k in m.mapa.npcs:
		if String(m.mapa.npcs[k].get("nome", "")) == nome:
			var p: PackedStringArray = String(k).split(",")
			return Vector2i(int(p[0]), int(p[1]))
	for ps in m.mapa.passeios:
		if String(ps.get("nome", "")) == nome:
			return Vector2i(int(ps.pontos[0][0]), int(ps.pontos[0][1]))
	return FALTA_CHAO


## Onde a pessoa está agora.
func cel_de(nome: String) -> Vector2i:
	if nome == "Ozne":
		var o: Array[Vector2i] = m.mapa.encontrar("O")
		return o[0] if not o.is_empty() else FALTA_CHAO
	for i in m.mapa.passeios.size():
		if String(m.mapa.passeios[i].get("nome", "")) == nome:
			return Vector2i(m._pos_passeio(m.mapa.passeios[i], i).round())
	return cel_fixa(nome)


# ================================================================ balões de quem tem missão

func _marcar() -> void:
	_marcas = {}
	var j: Jogador = m.jogador
	for k in m.mapa.npcs:  # pedidos dos moradores
		var n: Dictionary = m.mapa.npcs[k]
		var pd := String(n.get("pedido", ""))
		if pd != "" and not Missoes.def(pd).is_empty():
			if not j.missoes.has(pd):
				_marcas[String(n.nome)] = "!"
			elif String(j.missoes[pd].estado) == "pronta":
				_marcas[String(n.nome)] = "?"
	for id in Cronica.ids("lado") + Cronica.ids("saga"):
		if Cronica.mapa_de(id) == m.mapa.id and Cronica.liberada(j, id):
			_marcas[Cronica.nome_de(j, id, String(Cronica.def(id).quem))] = "!"
	for id in Cronica.ativas(j):
		if Cronica.mapa_de(id) != m.mapa.id:
			continue
		var p := Cronica.passo(j, id)
		match String(p.tipo):
			"falar", "enigma":
				_marcas[Cronica.nome_de(j, id, String(p.quem))] = "?" if p.tipo == "enigma" else "!"
			"entregar":
				_marcas[Cronica.nome_de(j, id, String(p.quem))] = "?" if Cronica.tem_itens(j, p) else ""
			"duelo":
				if String(p.onde).begins_with("n:"):
					_marcas[String(p.quem)] = "!"


func marca(nome: String) -> String:
	return String(_marcas.get(nome, ""))


## Balão com "!" (tem algo para contar) ou "?" (esperando você) sobre a pessoa. `cel` em células, pode ser fração.
func desenhar_marca(c: Control, nome: String, cel: Vector2) -> void:
	var t := marca(nome)
	if t != "":
		m._balao(c, cel * m.T - m.camera + Vector2(m.T / 2.0, -m.T * 0.55 + sin(m._t * 3) * 3), t)


# ================================================================ desenho

func lista() -> Array:
	var r: Array = []
	for c in m.mapa.extras:
		if eh(String(m.mapa.extras[c])):
			r.append({"y": (c.y + 1) * m.T - 1.0, "tipo": "cron", "k": m.mapa.extras[c], "cel": c})
	for f in _fumacas:
		r.append({"y": (f.p.y + 1.1) * m.T, "tipo": "cron", "k": "", "fumaca": f})
	return r


func _sprite_agente(id: String) -> String:
	var reino := String(Cronica.def(id).reino)
	return String(AGENTE.get(reino, "eclipse_" + reino))


func desenhar(c: Control, o: Dictionary) -> void:
	if o.has("fumaca"):
		_desenhar_fumaca(c, o.fumaca)
		return
	var p: PackedStringArray = String(o.k).split("|")
	var passo := Cronica.passo(m.jogador, p[1])
	if passo.is_empty():
		return
	var cel := Vector2(o.cel)
	var base: Vector2 = cel * m.T - m.camera
	var meio := base + Vector2(m.T / 2.0, m.T * 0.62)
	match p[2]:
		"pista":
			var ps: Array = passo.get("pistas", [])
			if int(p[3]) >= ps.size():
				return
			_brilho(c, meio, Color("#ffe08a"), 0.8)
			var tex: Texture2D = m._textura("cron_" + String(ps[int(p[3])].icone))
			if tex:
				var tam: Vector2 = Vector2(tex.get_size()) * m.ESC
				c.draw_texture_rect(tex, Rect2((base + Vector2((m.T - tam.x) / 2.0, m.T - tam.y - 2 - absf(sin(m._t * 2.4 + cel.x)) * 4.0)).round(), tam), false)
			_faiscas(c, meio, cel.x)
		"agente":
			_aura(c, meio)
			m._desenhar_pessoa(c, _sprite_agente(p[1]), cel, m._olhar_npc(o.cel, 0), 0, false, Vector2.ZERO, m._respiro(o.cel))
			m._balao(c, base + Vector2(m.T / 2.0, -m.T * 0.55 + sin(m._t * 3) * 3), "!")
		"luz":
			_desenhar_luz(c, meio, Color(_cor_da_saga(p[1])), o.cel in _corrida.get("acesas", []) and _corrida.get("id", "") == p[1])
		"chefe":
			_desenhar_chefe(c, String(Cronica.def(p[1]).criatura), base, meio, Color(_cor_da_saga(p[1])))
		"fuga":
			var fig := String(passo.get("figura", ""))
			if fig == "luz":
				_brilho(c, meio - Vector2(0, 26 + sin(m._t * 2.0) * 6), Color("#9fffe0"), 1.5)
				c.draw_circle(meio - Vector2(0, 26 + sin(m._t * 2.0) * 6), 6.0, Color("#f2fffb"))
			elif fig.begins_with("criatura:") or fig.begins_with("item:"):
				var cam := "res://arte/criaturas/%s.png" % fig.substr(9) if fig.begins_with("criatura:") else "res://arte/itens/%s.png" % fig.substr(5)
				var tex: Texture2D = load(cam) if ResourceLoader.exists(cam) else null
				if tex:
					var alto := 58.0 if fig.begins_with("criatura:") else 36.0
					var tam := Vector2(tex.get_size()) * (alto / tex.get_height())
					var pulo := absf(sin(m._t * 5.0)) * 7.0
					c.draw_circle(base + Vector2(m.T / 2.0, m.T - 4), 13.0, Color(0, 0, 0, 0.2))
					c.draw_texture_rect(tex, Rect2(base + Vector2((m.T - tam.x) / 2.0, m.T - tam.y - pulo), tam), false)
			else:
				_aura(c, meio)
				m._desenhar_pessoa(c, _sprite_agente(p[1]), cel, m._olhar_npc(o.cel, 0), 0, false, Vector2.ZERO, m._respiro(o.cel))
			if int(p[3]) == (passo.pontos as Array).size() - 1:
				m._balao(c, base + Vector2(m.T / 2.0, -m.T * 0.55 + sin(m._t * 3) * 3), "!")


func _brilho(c: Control, p: Vector2, cor: Color, forca: float) -> void:
	var r := (20.0 + sin(m._t * 2.6) * 3.0) * forca
	for i in 4:
		c.draw_circle(p, r * (1.0 - i * 0.2), Color(cor, 0.10))


func _faiscas(c: Control, p: Vector2, semente: float) -> void:
	for i in 3:
		var f := fposmod(m._t * 0.7 + i / 3.0 + semente * 0.13, 1.0)
		var q := p + Vector2(sin(i * 2.4 + semente) * 16.0, 8.0 - f * 34.0)
		var t := 2.0 + 2.0 * sin(f * PI)
		c.draw_rect(Rect2((q - Vector2(1, t)).round(), Vector2(2, t * 2)), Color(1, 0.95, 0.7, sin(f * PI)))
		c.draw_rect(Rect2((q - Vector2(t, 1)).round(), Vector2(t * 2, 2)), Color(1, 0.95, 0.7, sin(f * PI)))


## Sombra viva em volta de quem é da Ordem.
func _aura(c: Control, p: Vector2) -> void:
	for i in 7:
		var a: float = m._t * 0.9 + TAU * i / 7.0
		var q := p + Vector2(cos(a) * 24.0, 12.0 + sin(a) * 9.0)
		c.draw_circle(q, 9.0 + sin(m._t * 3.0 + i) * 2.0, Color(0.12, 0.05, 0.2, 0.28))


func _desenhar_fumaca(c: Control, f: Dictionary) -> void:
	var t: float = f.t / 0.8
	var p: Vector2 = f.p * m.T - m.camera + Vector2(m.T / 2.0, m.T * 0.3)
	for i in 9:
		var a := TAU * i / 9.0 + i
		var q := p + Vector2.from_angle(a) * (10.0 + 34.0 * t) - Vector2(0, 22.0 * t)
		c.draw_circle(q, 15.0 * (1.0 - t * 0.6), Color(0.2, 0.13, 0.3, 0.75 * (1.0 - t)))
	c.draw_circle(p, 22.0 * (1.0 - t), Color(0.75, 0.6, 1.0, 0.5 * (1.0 - t)))


## Seta até o alvo da missão que o mago está seguindo (some quando ele chega perto).
func desenhar_seta(c: Control) -> void:
	var id: String = m._missao_em_aberto()
	if not id.begins_with(Cronica.PREFIXO) or not m.mapa.exterior:
		return
	var a := alvos(id.trim_prefix(Cronica.PREFIXO))
	var cels: Array = a.get("celulas", [])
	if cels.is_empty() or not a.get("exato", false):
		return
	var cel := _mais_perto(cels)
	if Vector2(cel).distance_to(m.pos_vis) > 4.0:
		m._seta_para_celula(c, Vector2(cel), "%d passos" % roundi(Vector2(cel).distance_to(m.pos_vis)), COR)


func desenhar_mini(mini_cv: Control, esc: Vector2) -> void:
	for c in m.mapa.extras:
		if eh(String(m.mapa.extras[c])):
			mini_cv.draw_circle((Vector2(c) + Vector2(0.5, 0.5)) * esc, 3.0 + sin(m._t * 4.0), Color(COR, 0.95))
	for nome in _marcas:
		if _marcas[nome] != "":
			var q := cel_de(nome)
			if q != FALTA_CHAO:
				mini_cv.draw_circle((Vector2(q) + Vector2(0.5, 0.5)) * esc, 2.0, Color("#ffd84a"))


func _mais_perto(cels: Array) -> Vector2i:
	var r: Vector2i = cels[0]
	for c in cels:
		if (c - m.pos).length_squared() < (r - m.pos).length_squared():
			r = c
	return r


# ================================================================ a cada quadro

func processar(dt: float) -> void:
	for f in _fumacas:
		f.t += dt
	_fumacas = _fumacas.filter(func(f): return f.t < 0.8)
	if cartao == null and not _cartoes.is_empty() and not m.bloqueado and m._t > 1.2:
		_mostrar_cartao(_cartoes.pop_front())
	if m.bloqueado or _ocupada:
		return
	if not _corrida.is_empty():
		_correr(dt)
	_ate_final -= dt
	if _ate_final <= 0.0:
		_ate_final = 2.0
		var antes := Cronica.ativas(m.jogador).size()
		Cronica.conferir_final(m.jogador)
		Sagas.conferir(m.jogador)
		if not Missoes.avisos.is_empty() or antes != Cronica.ativas(m.jogador).size():
			m._atualizar_hud()
	_fuga()


## A perseguição: quem foge some quando o mago chega perto e reaparece mais longe, até o último ponto.
func _fuga() -> void:
	for c in m.mapa.extras.keys():
		var p: PackedStringArray = String(m.mapa.extras[c]).split("|")
		if p.size() < 4 or p[0] != "cron" or p[2] != "fuga" or Vector2(c).distance_to(m.pos_vis) > PERTO_FUGA:
			continue
		var passo := Cronica.passo(m.jogador, p[1])
		var i := int(p[3])
		if i >= (passo.pontos as Array).size() - 1:
			continue
		var seguia: bool = m._alvo_interacao == c
		Cronica.estado(m.jogador)[p[1]].prog = i + 1
		_fumacas.append({"p": Vector2(c), "t": 0.0})
		Som.efeito("golpe_vento")
		m.falas_ui.dizer(String(passo.gritos[i]).replace("{nome}", m.jogador.nome), c)
		m.caminho.clear()
		m._alvo_interacao = FALTA_CHAO
		m._atualizar_hud()
		if seguia:
			ir_para(p[1])
		return


# ================================================================ interagir

func dica(k: String) -> String:
	var p: PackedStringArray = k.split("|")
	var passo := Cronica.passo(m.jogador, p[1])
	match p[2]:
		"pista":
			return "[E] Examinar"
		"agente":
			return "[E] Enfrentar %s" % passo.get("quem", "")
		"luz":
			return "[E] Acender (começa o relógio)" if _corrida.is_empty() else ""
		"chefe":
			return "[E] Chegar perto de %s" % Dados.especies[String(Cronica.def(p[1]).criatura)].nome
	return "[E] Alcançar" if String(passo.get("figura", "")).begins_with("item:") else "[E] Falar"


func interagir(c: Vector2i) -> void:
	var p: PackedStringArray = String(m.mapa.extras.get(c, "")).split("|")
	if p.size() < 4 or _ocupada:
		return
	var id := p[1]
	var passo := Cronica.passo(m.jogador, id)
	if passo.is_empty():
		return
	match p[2]:
		"pista":
			_ocupada = true
			Som.efeito("moeda")
			await m._dialogo(Cronica.linhas(m.jogador, id, passo.pistas[int(p[3])].fala))
			_ocupada = false
			m.mapa.extras.erase(c)
			if Cronica.ver_pista(m.jogador, id, int(p[3])):
				await _terminou_passo(id)
			else:
				var pr := Cronica.progresso(m.jogador, id)
				m._toast("%s: %d de %d" % [Cronica.def(id).nome, pr[0], pr[1]], COR)
				m._atualizar_hud()
				m._autosalvar()
		"fuga":
			if int(p[3]) == (passo.pontos as Array).size() - 1:
				_ocupada = true
				await m._dialogo(Cronica.linhas(m.jogador, id, ([[passo.quem, "neutro", passo.gritos[-1]]] if String(passo.get("figura", "")) == "" else []) + passo.falas))
				_ocupada = false
				_fumacas.append({"p": Vector2(c), "t": 0.0})
				await _terminou_passo(id)
		"agente":
			await _duelar(id, passo)
		"luz":
			if _corrida.is_empty():
				_largar(id, passo, c)
		"chefe":
			await _chefe(id, passo, c)


# ================================================================ sagas

## O passo "Sagas" (nível 14) e quem mais quiser abrir o livro direto nesta aba.
func abrir_sagas() -> void:
	m.abrir_diario("saga")


func _cor_da_saga(id: String) -> Color:
	return Tema.cor_elemento(String(Dados.especies[String(Cronica.def(id).criatura)].elementos[-1]))


## Tempo da corrida: o caminho a pé passando por todas as luzes, com folga, e mais um pouco a cada tentativa.
func tempo_da_corrida(id: String, de: Vector2i) -> float:
	var cfg: Dictionary = Sagas.dados().corrida
	var faltam: Array = m.mapa.extras.keys().filter(func(c): return String(m.mapa.extras[c]).begins_with("cron|%s|luz|" % id) and c != de)
	var casas := 0
	var aqui := de
	while not faltam.is_empty():
		var perto: Vector2i = faltam[0]
		var melhor := 99999
		for c in faltam:
			var n: int = m.mapa.caminho(aqui, c).size()
			if n > 0 and n < melhor:
				melhor = n
				perto = c
		casas += melhor if melhor < 99999 else 12
		faltam.erase(perto)
		aqui = perto
	var tent := int(Cronica.estado(m.jogador)[id].get("tent", 0))
	return maxf(float(cfg.minimo), casas * float(m.PASSO) * float(cfg.folga) + float(cfg.por_ponto) * int(Cronica.passo(m.jogador, id).n)) + tent * float(cfg.por_tentativa)


func _largar(id: String, passo: Dictionary, c: Vector2i) -> void:
	var t := tempo_da_corrida(id, c)
	_corrida = {"id": id, "t": t, "total": t, "acesas": [c], "n": int(passo.n)}
	Cronica.estado(m.jogador)[id].prog = 1
	Som.efeito("golpe_fogo")
	m._toast("Valendo! %d segundos. As luzes acendem quando você passa." % ceili(t), Tema.OURO)
	_mostrar_relogio()
	m._atualizar_hud()


func _correr(dt: float) -> void:
	var id := String(_corrida.id)
	_corrida.t -= dt
	for c in m.mapa.extras:
		if String(m.mapa.extras[c]).begins_with("cron|%s|luz|" % id) and not c in _corrida.acesas and Vector2(c).distance_to(m.pos_vis) <= 1.6:
			_corrida.acesas.append(c)
			Cronica.estado(m.jogador)[id].prog = _corrida.acesas.size()
			Som.efeito("golpe_fogo", 0.0, 1.0 + 0.07 * _corrida.acesas.size())
			m._atualizar_hud()
	if _corrida.acesas.size() >= int(_corrida.n):
		_venceu_corrida(id)
	elif _corrida.t <= 0.0:
		var e: Dictionary = Cronica.estado(m.jogador)[id]
		e.prog = 0
		e["tent"] = int(e.get("tent", 0)) + 1
		var faltou := int(_corrida.n) - (_corrida.acesas as Array).size()
		_corrida = {}
		_tirar_relogio()
		Som.efeito("ui_erro")
		m._toast("O tempo acabou: faltou %d. Na próxima você tem mais %d segundos." % [faltou, int(Sagas.dados().corrida.por_tentativa)], Tema.OURO)
		_feito = ""
		m._atualizar_hud()


func _venceu_corrida(id: String) -> void:
	var cfg: Dictionary = Sagas.dados().corrida
	var sobra: float = _corrida.t / _corrida.total
	var passo := Cronica.passo(m.jogador, id)
	_corrida = {}
	_tirar_relogio()
	Som.efeito("bonus")
	m.caminho.clear()
	if sobra >= float(cfg.sobra_boa):
		var aco := int(cfg.aco_sobra[0]) + int(cfg.aco_sobra[1]) * int(m.jogador.nivel)
		m.jogador.inventario.aco_negro += aco
		m._toast("Que rapidez! Sobrou %d%% do tempo: +%d Aço Negro" % [roundi(sobra * 100), aco], Tema.BOM)
	await _conversa(id, passo.falas)
	await _terminou_passo(id)


func _mostrar_relogio() -> void:
	_tirar_relogio()
	var r := Control.new()
	relogio = r
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = Vector2(520, 96)
	r.size = Vector2(240, 64)
	var fonte: Font = m.get_theme_default_font()
	r.draw.connect(func():
		if _corrida.is_empty():
			return
		var k := clampf(_corrida.t / _corrida.total, 0.0, 1.0)
		var cor := Color("#7be08a") if k > 0.5 else (Color("#ffc23d") if k > 0.2 else Color("#ff6b5a"))
		var n := int(_corrida.n)
		r.draw_style_box(Tema.caixa(Color(0.07, 0.04, 0.12, 0.9), 14, cor, 2, 0), Rect2(0, 0, 240, 64))
		r.draw_rect(Rect2(14, 48, 212, 6), Color(1, 1, 1, 0.15))
		r.draw_rect(Rect2(14, 48, 212 * k, 6), cor)
		r.draw_string(fonte, Vector2(14, 36), "%.1f s" % maxf(0.0, _corrida.t), HORIZONTAL_ALIGNMENT_LEFT, 90, 24, cor)
		for i in n:
			var acesa: bool = i < (_corrida.acesas as Array).size()
			r.draw_circle(Vector2(222 - (n - 1 - i) * 19, 27), 6.5, Color("#ffd76a") if acesa else Color(1, 1, 1, 0.22)))
	m.add_child(r)
	m.move_child(r, m.camada_modal.get_index())


func _tirar_relogio() -> void:
	if relogio and is_instance_valid(relogio):
		relogio.queue_free()
	relogio = null


func _desenhar_luz(c: Control, p: Vector2, cor: Color, acesa: bool) -> void:
	var pe := p + Vector2(0, 14)
	c.draw_circle(pe + Vector2(0, 2), 12.0, Color(0, 0, 0, 0.25))
	for r in [[Rect2(-9, -4, 18, 6), "#5a5468"], [Rect2(-5, -18, 10, 15), "#7a748c"], [Rect2(-10, -24, 20, 7), "#938dA8"]]:  # castiçal de pedra
		c.draw_rect(Rect2(pe + r[0].position, r[0].size), Color(String(r[1])))
	c.draw_rect(Rect2(pe + Vector2(-5, -18), Vector2(3, 15)), Color(1, 1, 1, 0.14))
	var topo := pe + Vector2(0, -26)
	if not acesa:
		_brilho(c, topo, cor, 0.6)
		c.draw_rect(Rect2(topo - Vector2(2, 4), Vector2(4, 5)), Color("#2c2838"))
		return
	_brilho(c, topo - Vector2(0, 8), cor, 1.9)
	for i in 4:
		var k := 1.0 - i * 0.22
		var bal := sin(m._t * 9.0 + i + p.x) * 2.0 * k
		c.draw_circle(topo + Vector2(bal, -5.0 - i * 5.0), 7.5 * k, cor.lerp(Color.WHITE, 0.2 + i * 0.15))
	_faiscas(c, topo, p.x)


func _desenhar_chefe(c: Control, criatura: String, base: Vector2, meio: Vector2, cor: Color) -> void:
	_brilho(c, meio, cor, 2.6)
	var tex: Texture2D = m._textura("../criaturas/" + criatura)
	if tex:
		var alto: float = m.T * (1.7 if String(Dados.especies[criatura].raridade) == "rara" else 2.7)
		var tam := Vector2(tex.get_size()) * (alto / tex.get_height()) * Vector2(1.0, 1.0 + 0.02 * sin(m._t * 2.2))
		c.draw_set_transform(base + Vector2(m.T / 2.0, m.T - 3), 0.0, Vector2(1.0, 0.3))
		c.draw_circle(Vector2.ZERO, tam.x * 0.36, Color(0, 0, 0, 0.3))
		c.draw_set_transform(Vector2.ZERO)
		c.draw_texture_rect(tex, Rect2(base + Vector2((m.T - tam.x) / 2.0, m.T - tam.y), tam), false)
		m._balao(c, base + Vector2(m.T / 2.0, m.T - tam.y - 10 + sin(m._t * 3) * 3), "!")
	_faiscas(c, meio, meio.x)


var tela_chefe: TelaChefeSaga  # testes
var chegada: ChegadaSaga


func _chefe(id: String, p: Dictionary, cel: Vector2i) -> void:
	var j: Jogador = m.jogador
	_ocupada = true
	m.bloqueado = true
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	tela_chefe = TelaChefeSaga.criar(j, id, p)
	m.camada_modal.add_child(tela_chefe)
	var op: String = await tela_chefe.escolheu
	tela_chefe.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	_ocupada = false
	if op != "lutar":
		return
	var time_vivo: Array[Mistico] = []
	for x in j.time():
		if not x.caido():
			time_vivo.append(x)
	if time_vivo.is_empty():
		m._toast("Seu time está caído. Use uma Poção (Mochila) ou vá ao Santuário de Cura!", Tema.RUIM)
		return
	await _conversa(id, p.falas)
	_ocupada = true
	m.bloqueado = true
	Som.efeito("encontro")
	var nivel: int = m._nivel_medio_time()
	var ini := Sagas.criar_chefe(j, id, p, nivel, time_vivo.size(), m.rng)
	var cena: Control = load("res://scenes/batalha.tscn").instantiate()
	cena.jogador = j
	cena.time_inicial = time_vivo
	cena.inimigo_inicial = ini
	cena.local = String(Cronica.def(id).nome)
	cena.fases = p.fases
	cena.chefe_saga = {"abertura": "%s aceita o desafio!" % ini.nome}
	var res := {}
	cena.premiar = func(b2: Batalha):
		var antes := PremioRaid.retrato(j)
		var n: int = j.avisos.size()
		res.merge(Campanha.aplicar_resultado(j, b2, String(Cronica.def(id).nome)))
		return m._fechar_premio(antes, n, res.texto, res)
	m.camada_modal.add_child(cena)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: Batalha = await cena.terminou
	cena.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await fim_do_chefe(id, p, cel, b, nivel, res)


## Depois da luta: vitória traz a criatura; derrota deixa o chefe mais fraco para a próxima.
func fim_do_chefe(id: String, p: Dictionary, cel: Vector2i, b: Batalha, nivel: int, res := {}) -> void:
	var j: Jogador = m.jogador
	var fugiu := b.jogador_fugiu
	var venceu := b.estado == Batalha.Estado.FUGIU and not fugiu
	if res.is_empty():  # sem o painel de prêmios da luta
		res = Campanha.aplicar_resultado(j, b, String(Cronica.def(id).nome))
		m._toast_ganhos(res.texto)
	for x in b.time:
		x.buffs.clear()
	m._curar_quem_lutou(b.time)
	m.bloqueado = false
	_ocupada = false
	if fugiu:
		m._atualizar_hud()
		return
	if not venceu:
		Sagas.perdeu(j, id)
		await _conversa(id, p.derrota)
		m._toast("Na próxima ele terá %d%% menos vida." % roundi(Sagas.cansaco(j, id) * 100), Tema.OURO)
		m._atualizar_hud()
		m._autosalvar()
		return
	await _conversa(id, p.vitoria)
	_fumacas.append({"p": Vector2(cel), "t": 0.0})
	var novo := Sagas.ganhar(j, id, nivel, m.rng)
	_ocupada = true
	m.bloqueado = true
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var prox: Dictionary = Cronica.def(id).passos[int(Cronica.estado(j)[id].passo) + 1]
	chegada = ChegadaSaga.new()
	chegada.mistico = novo
	chegada.proximo = String(prox.texto)
	chegada.ganho = Sagas.texto_ganho(id, prox)
	m.camada_modal.add_child(chegada)
	var levar: bool = await chegada.fechou
	chegada.queue_free()
	if levar:
		j.companheiro_uid = novo.uid
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	_ocupada = false
	await _terminou_passo(id)


## Conversa com alguém do mapa. true = a história tomou a conversa (o mundo não mostra a fala comum).
func falar_com(nome: String) -> bool:
	if _ocupada or nome == "":
		return false
	var j: Jogador = m.jogador
	for id in Cronica.ativas(j):
		if Cronica.mapa_de(id) != m.mapa.id:
			continue
		var p := Cronica.passo(j, id)
		if not p.has("quem") or Cronica.nome_de(j, id, String(p.quem)) != nome:
			continue
		match String(p.tipo):
			"falar":
				await _conversa(id, p.falas)
				Falas.apresentar(j, m.mapa.id, String(Cronica.def(id).get("reino", "")), String(p.quem))
				await _terminou_passo(id)
				return true
			"entregar":
				if not Cronica.tem_itens(j, p):
					await _conversa(id, [[p.quem, "neutro", p.falta]])
					return false  # sem os itens, a pessoa segue com a conversa de sempre
				Cronica.gastar_itens(j, p)
				await _conversa(id, p.falas)
				Falas.apresentar(j, m.mapa.id, String(Cronica.def(id).get("reino", "")), String(p.quem))
				await _terminou_passo(id)
				return true
			"enigma":
				return await _enigma(id, p, nome)
			"duelo":
				if String(p.onde).begins_with("n:"):
					await _duelar(id, p)
					return true
	for id in Cronica.ids("lado") + Cronica.ids("saga"):
		if Cronica.mapa_de(id) == m.mapa.id and Cronica.liberada(j, id) and Cronica.nome_de(j, id, String(Cronica.def(id).quem)) == nome:
			Cronica.comecar(j, id)
			var p := Cronica.passo(j, id)
			await _conversa(id, p.falas)
			Falas.apresentar(j, m.mapa.id, String(Cronica.def(id).get("reino", "")), String(Cronica.def(id).quem))
			if String(Cronica.def(id).tipo) == "saga":
				_cartoes.append(id)
				j.mundo["missao_seguida"] = Cronica.PREFIXO + id
			else:
				m._toast("Nova história: %s" % Cronica.def(id).nome, COR)
			await _terminou_passo(id)
			return true
	return false


func _conversa(id: String, falas: Array) -> void:
	_ocupada = true
	m.falas_ui.calar()
	await m._dialogo(Cronica.linhas(m.jogador, id, falas))
	_ocupada = false


func _enigma(id: String, p: Dictionary, nome: String) -> bool:
	await _conversa(id, p.falas)
	_ocupada = true
	var ops: Array = (p.opcoes as Array).map(func(t): return {"texto": t})
	var i: int = await m._acoes.menu("Pense bem…", String(p.pergunta), ops, nome)
	_ocupada = false
	if i < 0:
		return true
	if i != int(p.certa):
		Som.efeito("ui_erro")
		await _conversa(id, [[p.quem, "neutro", p.erro]])
		return true
	Som.efeito("bonus")
	await _conversa(id, p.acerto)
	await _terminou_passo(id)
	return true


func _duelar(id: String, p: Dictionary) -> void:
	await _conversa(id, p.falas)
	_ocupada = true
	var j: Jogador = m.jogador
	var reino := String(Cronica.def(id).reino)
	var darian := String(p.onde).begins_with("n:")
	var n: int = mini(int(p.get("n", 3)), maxi(1, j.time().size()))
	var licao: bool = id == "cap_ozne" and not j.mundo.get("duelo_licao_feito", false)  # o 1º duelo do jogo é jogado por você, com dicas
	if licao:
		n = 2 if j.time().size() >= 2 else 1
	var cfg := {"licao": licao, "nome": p.quem, "especies": Cronica.especies_do_duelo("fogo" if darian else reino, j.nivel), "n": n,
		"nivel_rel": int(p.get("nivel_rel", 0)), "piso": int(p.get("piso", 5)), "legenda": String(Cronica.def(id).nome),
		"fundo": "res://arte/batalha/%s.png" % reino, "aco": 40 + 3 * j.nivel, "xp_misticos": 60}
	if not darian:
		cfg["sprite"] = _sprite_agente(id)
	var venceu: bool = await m._acoes.duelo(cfg)
	_ocupada = false
	if licao and venceu:
		j.mundo["duelo_licao_feito"] = true
	if not venceu:
		await _conversa(id, p.derrota)
		return
	var cel := FALTA_CHAO
	for c in m.mapa.extras:
		if String(m.mapa.extras[c]) == "cron|%s|agente|0" % id:
			cel = c
	await _conversa(id, p.vitoria)
	if cel != FALTA_CHAO:
		_fumacas.append({"p": Vector2(cel), "t": 0.0})
	await _terminou_passo(id)


## Fecha o passo: prêmio, próximo objetivo e, no fim, a página do capítulo.
func _terminou_passo(id: String) -> void:
	var j: Jogador = m.jogador
	var r := Cronica.avancar(j, id)
	var h := Cronica.def(id)
	m._autosalvar()
	if not r.fim:
		Som.efeito("recompensa")
		m._toast("+%d Aço Negro  ·  +%d XP de mago%s" % [r.aco, r.xp, "  ·  +%d fragmentos" % r.frag if int(r.frag) > 0 else ""], Tema.BOM)
		m._toast("Próximo: %s" % Cronica.passo(j, id).texto, COR)
		m._atualizar_hud()
		return
	_ocupada = true
	m._atualizar_hud()
	var premios: Array = [["aco", r.aco]] + r.itens
	if String(h.tipo) != "lado":
		var pg := PaginaCronica.new()
		pg.rotulo = Cronica.rotulo(j, id)
		pg.titulo = String(h.nome)
		pg.numero = int(r.pagina)
		pg.texto = Cronica.texto_pagina(int(r.pagina)) if int(r.pagina) > 0 else String(h.get("sub", "%s cresceu com você. Esta história agora é dos dois." % Dados.especies[h.criatura].nome if h.has("criatura") else ""))
		pg.premios = premios
		pg.xp = int(r.xp)
		m.bloqueado = true
		m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
		m.camada_modal.add_child(pg)
		await pg.fechou
		pg.queue_free()
		m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.bloqueado = false
	else:
		Som.jingle("conquista_jingle")
		m._recompensa("pergaminho", String(h.nome), "+%d Aço Negro, +%d Seiva Arcana, +%d XP, %s" % [r.aco, int(r.get("mistica", 0)), r.xp, Rotina.texto_itens(r.itens)], COR)
	for it in r.itens:
		if String(it[0]).begins_with("tesouro_"):
			m._toast("O baú está na Rotina [Y].", Tema.OURO)
	_ocupada = false
	m._atualizar_hud()


# ================================================================ guiar

## Onde a história se resolve agora: {celulas, interagir, onde, exato}. exato = a seta aponta para lá.
func alvos(id: String) -> Dictionary:
	var destino := Cronica.mapa_de(id)
	if Sagas.sem_lugar(m.jogador, id):
		var ob: Dictionary = Cronica.passo(m.jogador, id).objetivo
		return m.alvos_do_objetivo(ob) if String(ob.tipo) == "vencer" and m.mapa.exterior else {"celulas": []}
	if not m.mapa.exterior:
		return {"celulas": m.saidas_da_sala(), "interagir": false, "onde": "a saída"}
	if m.mapa.id != destino:
		return {"celulas": m.mapa.encontrar("X"), "interagir": true, "onde": "o Portão dos Reinos (destino: %s)" % Cronica.nome_reino(id)}
	var p := Cronica.passo(m.jogador, id)
	if p.is_empty():  # história que ainda não começou: quem conta
		var h := Cronica.def(id)
		var c0 := cel_de(Cronica.nome_de(m.jogador, id, String(h.get("quem", ""))))
		return {"celulas": [c0] if c0 != FALTA_CHAO else [], "interagir": true, "onde": String(h.nome), "exato": true}
	if String(p.tipo) == "fazer":
		if String(p.objetivo.tipo) == "final":
			for l in Lugares.da_cidade(m.mapa):
				if String(l.tipo) == "torre":
					return {"celulas": l.portas, "interagir": l.interagir, "onde": "a Torre de Ozne"}
		return m.alvos_do_objetivo(p.objetivo)
	var cels: Array = []
	for c in m.mapa.extras:
		if String(m.mapa.extras[c]).begins_with("cron|%s|" % id):
			cels.append(c)
	if cels.is_empty() and p.has("quem"):
		var c := cel_de(Cronica.nome_de(m.jogador, id, String(p.quem)))
		if String(p.tipo) == "entregar" and not Cronica.tem_itens(m.jogador, p):
			return m.alvos_do_objetivo({"tipo": "coletar"})
		if c != FALTA_CHAO:
			return {"celulas": [c], "interagir": true, "onde": Cronica.nome_de(m.jogador, id, String(p.quem)), "exato": true}
	return {"celulas": cels, "interagir": true, "onde": String(Cronica.def(id).nome), "exato": true}


func ir_para(id: String) -> void:
	var a := alvos(id)
	if (a.celulas as Array).is_empty() or not m.ir_ate_alvos(a):
		var p := Cronica.passo(m.jogador, id)
		m._toast("%s: %s" % [Cronica.def(id).nome, p.get("texto", "em " + Cronica.nome_reino(id))], COR)
		if p.has("dica"):
			m._toast("Dica: " + String(p.dica), Tema.OURO)


# ================================================================ cartão de capítulo

## Faixas de cinema com o nome do capítulo. Não trava o mago: some sozinho em 5 segundos.
func _mostrar_cartao(id: String) -> void:
	var h := Cronica.def(id)
	if m.vigilia != null:
		return
	Som.efeito("suspense")
	var r := Control.new()
	cartao = r
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(1280, 720)
	var estado := {"t": 0.0}
	var rot := Cronica.rotulo(m.jogador, id).to_upper()
	var fonte: Font = m.get_theme_default_font()
	r.draw.connect(func():
		var t: float = estado.t
		var a := clampf(minf(t / 0.6, (5.0 - t) / 0.7), 0.0, 1.0)
		var e := a * a * (3.0 - 2.0 * a)
		r.draw_rect(Rect2(0, 250, 1280, 190), Color(0.05, 0.02, 0.1, 0.82 * e))
		for i in 12:
			r.draw_rect(Rect2(0, 250 - 24 + i * 2, 1280, 2), Color(0.05, 0.02, 0.1, 0.82 * e * i / 12.0))
			r.draw_rect(Rect2(0, 440 + 22 - i * 2, 1280, 2), Color(0.05, 0.02, 0.1, 0.82 * e * i / 12.0))
		var larg := 420.0 * e
		r.draw_rect(Rect2(640 - larg, 292, larg * 2, 2), Color(Tema.OURO, e))
		r.draw_rect(Rect2(640 - larg, 398, larg * 2, 2), Color(Tema.OURO, e))
		# o eclipse atrás do nome
		r.draw_circle(Vector2(640, 345), 74.0, Color(0.5, 0.3, 0.8, 0.10 * e))
		r.draw_arc(Vector2(640, 345), 62.0 + sin(t * 2.0) * 2.0, 0, TAU, 64, Color(Tema.OURO, 0.25 * e), 3.0)
		r.draw_string(fonte, Vector2(0, 281), rot, HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(COR, e))
		r.draw_string_outline(fonte, Vector2(0, 362), String(h.nome), HORIZONTAL_ALIGNMENT_CENTER, 1280, 46, 10, Color(0, 0, 0, 0.7 * e))
		r.draw_string(fonte, Vector2(0, 362), String(h.nome), HORIZONTAL_ALIGNMENT_CENTER, 1280, 46, Color(1, 0.96, 0.86, e))
		r.draw_string(fonte, Vector2(0, 426), String(h.get("sub", h.resumo)), HORIZONTAL_ALIGNMENT_CENTER, 1280, 19, Color(0.88, 0.82, 1.0, e)))
	m.add_child(r)
	m.move_child(r, m.camada_modal.get_index())
	var tw := r.create_tween()
	tw.tween_method(func(t: float):
		estado.t = t
		r.queue_redraw(), 0.0, 5.0, 5.0)
	tw.tween_callback(func():
		r.queue_free()
		cartao = null)
