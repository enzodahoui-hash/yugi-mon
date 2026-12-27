class_name ChoqueUI
extends RefCounted
## Choque de Magos no mundo: abre a tela com o time, paga o duelo e volta ao mapa. Por enquanto, só com a Treinadora Vela.
## Só o duelo valendo paga (Aço e XP iguais aos do treino com ela); treinar sem relógio não dá nada.

const RIVAL := "treinadora_vela"

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaChoque  # testes


func _init(mundo) -> void:
	m = mundo


static func premio() -> Dictionary:
	return Modos.modo("mago").recompensas


func rivais(vivos: Array) -> Array[Mistico]:
	var especies: Array = (m.mapa.especies_selvagens if not m.mapa.especies_selvagens.is_empty() else Dados.especies.keys()).duplicate()
	especies.append_array(Campanha.lutadores_arena())
	var pms := vivos.map(func(x): return x.pm())  # pelas três mais fortes: escolher as melhores não deixa a Vela para trás
	pms.sort()
	pms = pms.slice(-3)
	return Runas.montar_time(especies, maxi(60, roundi(0.96 * pms.reduce(func(a, b): return a + b, 0) / pms.size())), pms.size(), m.rng)


func abrir(escolhidos := []) -> void:
	if m.bloqueado:
		return
	var vivos: Array[Mistico] = []
	for x in m.jogador.time():
		if not x.caido():
			vivos.append(x)
	if vivos.is_empty():
		m._dialogo(["{sorrindo}Vela: \"Seus Místicos estão exaustos. Descanse primeiro e volte!\""])
		return
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	tela = TelaChoque.new()
	var t := tela
	t.jogador = m.jogador
	t.time = vivos
	t.escolhidos = escolhidos.duplicate()
	t.rival_id = RIVAL
	t.reino = String(m.mapa.id).trim_prefix("reino_")
	t.rivais = rivais(vivos)
	m.camada_modal.add_child(t)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	t.terminou.connect(func(d): pagar(t, d))
	var pedido: String = await t.fechou
	var ordem := t.escolhidos.duplicate()
	t.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	m._atualizar_hud()
	if pedido == "revanche":
		abrir.call_deferred(ordem)


func pagar(t: TelaChoque, d: DueloChoque) -> void:
	var j: Jogador = m.jogador
	var linhas: Array = []
	var venceu := d.vencedor == 0
	# correr na primeira escolha não ensina nada: a mania nova pede um duelo de verdade
	var mania := DueloChoque.aprender_mania(j, t.rival_id) if d.rodada >= 4 else ""
	if t.valendo:
		var mudou := DueloChoque.registrar(j, venceu, d.valor)
		linhas.append("Você continua com 0 pontos de Choque" if mudou == 0 else "%s%d ponto%s de Choque (total: %d)" % ["+" if mudou > 0 else "−", absi(mudou), "" if absi(mudou) == 1 else "s", DueloChoque.ficha(j).pontos])
		j.diario.batalhas += 1
		Sequencia._mais(j, "duelos_vencidos" if venceu else "duelos_perdidos")
		for l in d.lados[0].time:
			l.m.estatisticas.batalhas += 1
			l.m.estatisticas["vitorias" if venceu else "derrotas"] += 1
		if venceu:
			j.diario.vitorias += 1
			var r := premio()
			j.inventario.aco_negro += int(r.aco_negro)
			for l in d.lados[0].time:
				Colecao.dar_xp_mistico(j, l.m, int(r.xp_misticos))
			Colecao.dar_xp_mago(j, int(r.xp_mago))
			linhas.append("+%d Aço Negro, +%d de experiência para o time" % [int(r.aco_negro), int(r.xp_misticos)])
			linhas.append_array(Sequencia.vencer(j))
			var esp := Espiritos.achados(j, "duelo", m.rng)
			if esp != "":
				linhas.append(esp)
		else:
			linhas.append_array(Sequencia.perder(j))
	else:
		linhas.append("Treino: sem pontos e sem prêmio")
	m._autosalvar()
	t.resultado(linhas, mania)
