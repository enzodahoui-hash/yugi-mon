class_name RivaisUI
extends RefCounted
## Os três rivais no mundo: abre a tela, põe o duelo marcado e volta com o resultado. Regras em core/tres_rivais.gd.

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaRivais  # testes


func _init(mundo) -> void:
	m = mundo


func abrir(resultado := {}) -> void:
	if m.bloqueado:
		return
	if not TresRivais.liberado(m.jogador):
		m._dialogo(["Os três rivais aparecem no nível %d de mago." % int(TresRivais.cfg().nivel_min)])
		return
	tela = TelaRivais.new()
	tela.jogador = m.jogador
	tela.resultado = resultado
	var t := tela
	t.duelar.connect(func(id: String, choque: bool):
		m._fechar_modal(t)
		lutar.call_deferred(id, choque))
	m._abrir_modal(t)


func lutar(id: String, choque := false) -> void:
	var j: Jogador = m.jogador
	if TresRivais.duelou(j, id):
		return
	var time: Array = j.time().filter(func(x): return not x.caido())
	var lutou := [false]
	var cfg := TresRivais.duelo(j, id)
	cfg["choque"] = choque
	var ok: bool = await m._acoes.duelo(cfg, lutou)
	if not lutou[0]:
		return
	var r := TresRivais.registrar(j, id, ok, time)
	if not (r.tres as Array).is_empty():
		Som.efeito("conquista")
	m._atualizar_hud()
	m._autosalvar()
	abrir(r)
