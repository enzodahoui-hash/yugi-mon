class_name ErmoUI
extends RefCounted
## O Ermo de Umbra no mapa: Abrigo, Catedral, Covil, Farol e Cripta (as letras dos prédios), a chama do Farol,
## os fogos-fátuos e o tom de noite. Regras em core/ermo.gd.

const CHAMA := Color("#6ff0c8")
const LUGAR := {"E": "altar", "x": "altar", "1": "covil", "2": "covil", "3": "farol", "4": "farol", "Z": "cripta", "z": "cripta", "G": "abrigo", "u": "abrigo"}

var m  # o mundo (scripts/ui/mundo.gd)


func _init(mundo) -> void:
	m = mundo


func aqui() -> bool:
	return m.mapa != null and m.mapa.id == Ermo.MAPA


func ao_entrar() -> void:
	if aqui():
		Ermo.estado(m.jogador).visitou = true


func eh(letra: String) -> bool:
	return aqui() and LUGAR.has(letra)


func dica(letra: String) -> String:
	var j: Jogador = m.jogador
	var t := Rotina.agora()
	match String(LUGAR[letra]):
		"altar":
			if Ermo.altar_descansa(j, t):
				return "[E] Catedral Partida: o altar descansa até segunda-feira"
			return "[E] Catedral Partida: %d de %d Chamas de Umbra" % [int(Ermo.estado(j).chamas), int(Ermo.cfg().altar.chamas)]
		"covil":
			return "[E] Entrar no Covil do Crânio" if Ermo.pronto(j, "covil", t) else "O Covil está quieto. Volte amanhã."
		"farol":
			if Ermo.farol_aceso(j, t):
				return "Farol aceso: mais %s de lendárias em dobro" % tempo(Ermo.farol_resta(j, t))
			return "[E] Acender o Farol" if Ermo.pronto(j, "farol", t) else "O Farol já queimou hoje. Volte amanhã."
		"cripta":
			return "[E] Descer à Cripta" if Ermo.pronto(j, "cripta", t) else "A Cripta está em silêncio. Volte amanhã."
	return "[E] Entrar no Abrigo do Vigia"


static func tempo(s: int) -> String:
	return "%d:%02d" % [s / 60, s % 60]


func interagir(letra: String) -> void:
	if m.bloqueado:
		return
	match String(LUGAR[letra]):
		"altar":
			_altar()
		"covil":
			_covil()
		"farol":
			_farol()
		"cripta":
			_cripta()
		_:
			_abrigo()


## Precisa de alguém de pé para abrir uma luta: o uso do dia não se perde à toa.
func _tem_time() -> bool:
	if m.jogador.time().any(func(x): return not x.caido()):
		return true
	m._toast("Seu time está caído. Descanse no Abrigo do Vigia antes.", Tema.RUIM)
	return false


func _abrigo() -> void:
	var q: int = await m._acoes.menu("Abrigo do Vigia", "Fogo aceso, sopa quente e uma cama dura. Ninguém é atacado aqui dentro.", [
		{"texto": "Descansar", "sub": "Levanta e cura todas as suas criaturas, de graça"},
		{"texto": "Ver o que o Vigia vende", "sub": "Poções e selos"}], "Vigia do Abrigo")
	if q == 0:
		m.jogador.curar_time()
		m._atualizar_hud()
		Som.efeito("cura")
		m._toast("O time dormiu ao lado do fogo e está inteiro de novo.", Tema.BOM)
		m.salvar()
	elif q == 1:
		m.abrir_loja("Abrigo do Vigia")


func _altar() -> void:
	var j: Jogador = m.jogador
	var t := Rotina.agora()
	var custa := int(Ermo.cfg().altar.chamas)
	var tem := int(Ermo.estado(j).chamas)
	var sub := "Uma lendária responde. Se for possível, uma que você ainda não tem."
	if Ermo.altar_descansa(j, t):
		sub = "O altar já foi aceso nesta semana. Volta na segunda-feira."
	elif tem < custa:
		sub = "Faltam %d. Cada vitória na grama do Ermo solta uma." % (custa - tem)
	var q: int = await m._acoes.menu("Catedral Partida", "O altar guarda %d de %d Chamas de Umbra. Cheio, ele chama uma criatura lendária, uma vez por semana." % [mini(tem, custa), custa], [
		{"texto": "Acender o altar", "sub": sub, "desabilitado": not Ermo.pode_acender(j, t)}])
	if q != 0 or not _tem_time():
		return
	Ermo.acender_altar(j, t)
	await m._dialogo(["As %d chamas sobem juntas até o teto que falta. Lá em cima, alguma coisa abre os olhos." % custa])
	await m._encontro(Ermo.lendaria(j, m.rng, true), {}, "ermo")
	if m.ultimo_fim == Batalha.Estado.DERROTA:
		Ermo.desfazer_altar(j)
		m._toast("As chamas voltaram para você. Descanse e acenda o altar de novo.", CHAMA)
		m.salvar()


func _covil() -> void:
	var t := Rotina.agora()
	if not Ermo.pronto(m.jogador, "covil", t):
		m._dialogo(["Só ossos e vento quente. O dragão de hoje já foi embora. Amanhã aparece outro."])
		return
	var q: int = await m._acoes.menu("Covil do Crânio", "O bafo que sai daqui é quente. Todo dia um dragão já crescido dorme entre os ossos.", [
		{"texto": "Entrar e enfrentar o dragão", "sub": "Uma vez por dia. Dá para capturar."}])
	if q != 0 or not _tem_time():
		return
	Ermo.usar(m.jogador, "covil", t)
	await m._encontro(Ermo._forma(Ermo.dragoes(true), m.rng), {}, "ermo_covil")


func _cripta() -> void:
	var j: Jogador = m.jogador
	var t := Rotina.agora()
	var lista := Ermo.fantasmas(j)
	if lista.is_empty():
		m._dialogo(["Alguém respira aí embaixo, mas não chega perto.", "Fantasmas só confiam em quem já ganhou a família deles. Termine uma saga de fantasma no Livro de Missões [J], aba Sagas, e volte."])
		return
	if not Ermo.pronto(j, "cripta", t):
		m._dialogo(["As velas estão apagadas. Amanhã a Cripta acorda de novo."])
		return
	var q: int = await m._acoes.menu("Cripta", "Uma vela se acende sozinha lá embaixo. Todo dia um fantasma espera visita.", [
		{"texto": "Descer", "sub": "Uma vez por dia. Dá para capturar."}])
	if q != 0 or not _tem_time():
		return
	Ermo.usar(j, "cripta", t)
	await m._encontro(Ermo._forma(lista, m.rng), {}, "fantasma")


func _farol() -> void:
	var j: Jogador = m.jogador
	var t := Rotina.agora()
	if Ermo.farol_aceso(j, t):
		m._toast(dica("3"), CHAMA)
		return
	if not Ermo.pronto(j, "farol", t):
		m._dialogo(["O óleo de hoje acabou. Amanhã o Farol acende outra vez."])
		return
	var min_f := int(Ermo.cfg().farol.minutos)
	var q: int = await m._acoes.menu("Farol Apagado", "O óleo dá para %d minutos por dia. Com a luz acesa, as lendárias do Ermo aparecem o dobro." % min_f, [
		{"texto": "Acender o Farol", "sub": "Dura %d minutos, só no Ermo. Leve o time curado e os selos prontos." % min_f}])
	if q != 0:
		return
	Ermo.acender_farol(j, t)
	Som.efeito("bonus")
	m._toast("Farol aceso! Lendárias em dobro por %d minutos." % min_f, CHAMA)
	m.salvar()


## Depois de uma luta na grama do Ermo.
func depois_da_batalha(ganhou: bool, na_grama: bool) -> void:
	if not aqui() or not ganhou or not na_grama:
		return
	var custa := int(Ermo.cfg().altar.chamas)
	var tem := Ermo.ganhar_chama(m.jogador)
	if tem == custa and not Ermo.altar_descansa(m.jogador, Rotina.agora()):
		m._recompensa("chama_umbra", "Altar pronto!", "Leve as %d Chamas de Umbra à Catedral Partida: uma lendária responde." % custa, CHAMA)
	elif tem <= custa:
		m._toast("Chama de Umbra: %d de %d" % [tem, custa], CHAMA)


## Noite do Ermo, fogos-fátuos e o facho do Farol, por cima do mapa.
func efeitos(c: CanvasItem) -> void:
	if not aqui():
		return
	c.draw_rect(Rect2(Vector2.ZERO, m.size), Color(0.07, 0.03, 0.17, 0.2))
	for i in (0 if Config.qualidade_baixa() else 16):
		var h := absi(hash(Vector2i(i, 41)))
		var area: Vector2 = m.size + Vector2(120, 120)
		var p := Vector2(h % 1000, (h >> 10) % 1000) / 1000.0 * area
		p += Vector2(sin(m._t * 0.5 + i) * 46.0, cos(m._t * 0.37 + i * 1.7) * 26.0) - m.camera * 0.7
		p = Vector2(fposmod(p.x, area.x), fposmod(p.y, area.y)) - Vector2(60, 60)
		var a := 0.45 + 0.35 * sin(m._t * 1.9 + i * 2.1)
		c.draw_circle(p, 13.0, Color(CHAMA, 0.07 * a))
		c.draw_circle(p, 7.0, Color(CHAMA, 0.16 * a))
		c.draw_circle(p, 2.6, Color(0.88, 1.0, 0.95, 0.85 * a))
	if Ermo.farol_aceso(m.jogador, Rotina.agora()):
		var torre: Array = m.mapa.encontrar("3")
		if not torre.is_empty():
			var o: Vector2 = Vector2(torre[0]) * m.T - m.camera + Vector2(3.0 * m.T, -2.2 * m.T)
			for lado in 2:
				var ang: float = m._t * 0.5 + lado * PI
				var pts := PackedVector2Array([o, o + Vector2.from_angle(ang - 0.13) * 1500.0, o + Vector2.from_angle(ang + 0.13) * 1500.0])
				c.draw_polygon(pts, PackedColorArray([Color(CHAMA, 0.4), Color(CHAMA, 0.0), Color(CHAMA, 0.0)]))
			for k in 4:
				c.draw_circle(o, 60.0 - k * 14.0, Color(CHAMA, 0.16))
