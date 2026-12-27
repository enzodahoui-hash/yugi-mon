class_name TorreSemFimUI
extends RefCounted
## A Torre sem Fim no mundo (abre a tela, põe o duelo do andar e volta com o resultado) e os efeitos dos marcos do mago
## desenhados no chão: o Rastro de Estrelas (nível 55) e a Aura Arcana (nível 70). Regras em core/torre_sem_fim.gd.

const DURA := 1.6  # segundos que uma estrela fica no chão

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaTorreSemFim  # testes
var _estrelas: Array = []  # [posição no mundo em px, quando nasceu, giro]
var _ult := Vector2.INF


func _init(mundo) -> void:
	m = mundo


func abrir(resultado := {}) -> void:
	if m.bloqueado:
		return
	if not TorreSemFim.liberado(m.jogador):
		m._dialogo(["A Torre sem Fim abre no nível %d de mago." % int(TorreSemFim.cfg().nivel_min)])
		return
	tela = TelaTorreSemFim.new()
	tela.jogador = m.jogador
	tela.resultado = resultado
	var t := tela
	t.lutar.connect(func(a: Dictionary, time: Array):
		m._fechar_modal(t)
		lutar.call_deferred(a, time))
	m._abrir_modal(t)


func lutar(a: Dictionary, time: Array) -> void:
	var rv := Rivais.info(String(a.rival))
	var cfg := {"nome": String(rv.nome), "rival": String(a.rival), "n": int(a.n), "time": time, "nivel": DesafioMes.nivel_rival(time, a), "nivel_rel": int(a.nivel_rel),
		"runa": String(a.liga), "conta_runa": false, "circuito": true, "revanche": false, "clima": String(a.clima), "modo_extra": (a.modo as Dictionary).duplicate(),
		"forca": float(a.forca), "esperteza": float(a.esperteza), "legenda": "Torre sem Fim  ·  andar %d" % (int(a.k) + 1), "sprite": String(rv.get("sprite", "")),
		"fundo": "res://arte/batalha/%s.png" % rv.tema, "musica": "batalha_ginasio" if a.chefe else "batalha_mago"}
	var semana := Eventos.semana(Eventos.agora())
	var lutou := [false]
	var ok: bool = await m._acoes.duelo(cfg, lutou)
	if not lutou[0] or Eventos.semana(Eventos.agora()) != semana:  # virou a semana no meio da luta: a torre já é outra
		return
	var r := TorreSemFim.registrar(m.jogador, a, time, ok)
	if not (r.itens as Array).is_empty() or r.recorde:
		Som.efeito("conquista")
	m._atualizar_hud()
	m._autosalvar()
	abrir(r)
	if is_instance_valid(tela):
		ColunaLuz.festejar(tela, r.get("itens", []))


# ================================================================ efeitos no chão

func no_chao(c: Control) -> void:
	var estrelas := TorreSemFim.ligado(m.jogador, "estrelas")
	var aura := TorreSemFim.ligado(m.jogador, "aura")
	if not estrelas and not aura:
		return
	var pe: Vector2 = m.pos_vis * m.T + Vector2(m.T * 0.5, m.T - 6)
	if estrelas:
		if _ult == Vector2.INF or _ult.distance_to(pe) > 300.0:
			_ult = pe
		if _ult.distance_to(pe) > 26.0:
			_ult = pe
			var k := float(_estrelas.size() % 5) - 2.0
			_estrelas.append([pe + Vector2(k * 6.0, k * 2.5), m._t, k])
		_estrelas = _estrelas.filter(func(e): return m._t - e[1] < DURA and m._t >= e[1])
		for e in _estrelas:
			var f: float = 1.0 - (m._t - e[1]) / DURA
			_estrela(c, e[0] - m.camera - Vector2(0, (1.0 - f) * 10.0), 4.0 + 8.0 * f, Color("#ffe08a" if e[2] > -1.0 else "#9fd8ff", f), e[2] * 0.4 + m._t * 0.8)
	if aura:
		_aura(c, pe - m.camera)


static func _estrela(c: Control, p: Vector2, r: float, cor: Color, giro: float) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(giro + i * PI / 4.0) * (r if i % 2 == 0 else r * 0.38))
	c.draw_colored_polygon(pts, cor)


func _aura(c: Control, pe: Vector2) -> void:
	var cor := Tema.cor_elemento(m.jogador.elemento_inicial).lightened(0.25)
	var pulso: float = 0.7 + 0.2 * sin(m._t * 2.4)
	c.draw_set_transform(pe, 0.0, Vector2(1.0, 0.42))  # deitado no chão
	c.draw_circle(Vector2.ZERO, 52.0, Color(cor, 0.2))
	c.draw_arc(Vector2.ZERO, 52.0, 0, TAU, 48, Color(cor, pulso), 3.0)
	c.draw_arc(Vector2.ZERO, 40.0, 0, TAU, 40, Color(cor, pulso * 0.7), 1.5)
	for i in 6:  # seis runas girando
		var o: Vector2 = Vector2.from_angle(m._t * 0.7 + i * TAU / 6.0) * 46.0
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(6, 0), o + Vector2(0, 8), o + Vector2(-6, 0)]), Color(cor.lightened(0.4), minf(1.0, pulso + 0.3)))
	c.draw_set_transform(Vector2.ZERO)
