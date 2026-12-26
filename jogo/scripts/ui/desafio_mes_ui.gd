class_name DesafioMesUI
extends RefCounted
## O Desafio do Mês no mundo: abre a tela, põe o duelo do andar e volta para a tela com as estrelas.
## As regras ficam em core/desafio_mes.gd.

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaDesafioMes  # testes


func _init(mundo) -> void:
	m = mundo


func abrir(andar := -1, resultado := {}) -> void:
	if m.bloqueado:
		return
	if not DesafioMes.liberado(m.jogador):
		m._dialogo(["O Desafio do Mês abre no nível %d de mago." % int(DesafioMes.cfg().nivel_min)])
		return
	tela = TelaDesafioMes.new()
	tela.jogador = m.jogador
	tela.andar = andar
	tela.resultado = resultado
	var t := tela
	t.mudou.connect(func():
		m._autosalvar()
		m._atualizar_hud())
	t.lutar.connect(func(a: Dictionary, time: Array):
		m._fechar_modal(t)
		lutar.call_deferred(a, time))
	m._abrir_modal(t)


func lutar(a: Dictionary, time: Array) -> void:
	var rv := Rivais.info(String(a.rival))
	var extra: Dictionary = (a.modo as Dictionary).duplicate()
	var cfg := {"nome": String(rv.nome), "rival": String(a.rival), "n": int(a.n), "time": time, "nivel": DesafioMes.nivel_rival(time, a, DesafioMes.ajuda(m.jogador, int(a.k))), "nivel_rel": int(a.nivel_rel) - DesafioMes.ajuda(m.jogador, int(a.k)),
		"runa": String(a.liga), "conta_runa": false, "circuito": true, "revanche": false, "clima": String(a.clima), "modo_extra": extra,
		"legenda": "Desafio do Mês  ·  andar %d: %s" % [int(a.k) + 1, a.nome], "sprite": String(rv.get("sprite", "")),
		"fundo": "res://arte/batalha/%s.png" % rv.tema, "musica": "batalha_ginasio" if a.chefe else "batalha_mago"}
	var mes := DesafioMes.mes()
	var lutou := [false]
	var ok: bool = await m._acoes.duelo(cfg, lutou)
	if not lutou[0] or DesafioMes.mes() != mes:  # virou o mês no meio da luta: a torre já é outra
		return
	var res := {"venceu": ok, "caidos": int(m._acoes.ultimo.caidos), "rodadas": int(m._acoes.ultimo.rodadas)}
	res.merge(DesafioMes.registrar(m.jogador, a, time, res))
	if ok and not res.facilitou:
		res["recorde"] = Recordes.desafio(m.jogador, int(a.k), int(res.rodadas))
	if res.melhorou:
		Som.efeito("conquista")
	m._atualizar_hud()
	m._autosalvar()
	abrir(int(a.k), res)
