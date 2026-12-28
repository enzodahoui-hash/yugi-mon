class_name CircuitoUI
extends RefCounted
## O Circuito dos Magos no mundo: abre a tela, põe o duelo da vez e volta para a tela com o resultado.
## As regras ficam em core/circuito.gd.

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaCircuito  # testes


func _init(mundo) -> void:
	m = mundo


func abrir(resultado := {}) -> void:
	if m.bloqueado:
		return
	if not Circuito.liberado(m.jogador):
		m._dialogo(["O Circuito dos Magos abre no nível %d de mago." % int(Circuito.cfg().nivel_min)])
		return
	Circuito.estado(m.jogador)  # vira a temporada, se for a hora
	tela = TelaCircuito.new()
	tela.jogador = m.jogador
	tela.resultado = resultado
	var t := tela
	t.duelar.connect(func(choque: bool):
		m._fechar_modal(t)
		lutar.call_deferred(choque))
	t.trocar_time.connect(func():
		m._fechar_modal(t)
		m.abrir_time.call_deferred())
	m._abrir_modal(t)


func lutar(choque := false) -> void:
	var j: Jogador = m.jogador
	if not Circuito.em_serie(j):
		Circuito.comecar(j, m.rng, -1, choque)
	var s: Dictionary = Circuito.estado(j).serie
	var id := Circuito.proximo(j)
	var rv := Rivais.info(id)
	var k := (s.res as Array).size() + 1
	var tema := String(rv.tema)
	var antes: int = (s.res as Array).size()
	var aj := Circuito.ajuste(int(Circuito.estado(j).div), String(s.liga), k == int(Circuito.cfg().duelos))
	var cfg := {"nome": String(rv.nome), "rival": id, "n": 3, "nivel_rel": int(aj.nivel_rel), "forca": aj.forca, "esperteza": aj.esperteza, "deck_rival": Circuito.deck(id, int(Circuito.estado(j).div)),
		"runa": String(s.liga), "conta_runa": false, "circuito": true, "revanche": false, "legenda": "Circuito dos Magos  ·  duelo %d de %d" % [k, int(Circuito.cfg().duelos)],
		"sprite": String(rv.get("sprite", "")), "fundo": "res://arte/batalha/%s.png" % tema, "musica": "batalha_ginasio" if k == int(Circuito.cfg().duelos) else "batalha_mago"}
	if bool(s.get("choque", false)):
		cfg["choque"] = true
		cfg["ficha_choque"] = DueloChoque.no_circuito(id, int(Circuito.estado(j).div), k == int(Circuito.cfg().duelos))
	var lutou := [false]
	var ok: bool = await m._acoes.duelo(cfg, lutou)
	var na_mao: bool = m._acoes.venceu_na_mao
	if not lutou[0] or (Circuito.estado(j).serie as Dictionary).is_empty() or (Circuito.estado(j).serie.res as Array).size() != antes:
		return
	var r := Circuito.registrar(j, ok, -1, na_mao)
	if int(r.get("aco_mao", 0)) > 0:
		m._toast("Vitórias na mão: +%s de Aço Negro" % Rotina.milhar(int(r.aco_mao)), Tema.OURO)
	if int(r.pos) < int(r.pos_antes):
		Som.efeito("conquista")
	m._atualizar_hud()
	m._autosalvar()
	abrir(r)
