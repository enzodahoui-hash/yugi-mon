class_name ChoqueUI
extends RefCounted
## Choque de Magos no mundo: abre a tela com o time, paga o duelo e volta ao mapa.
## Na Arena, com a Treinadora Vela, é `abrir()`. Com os outros magos (alunos, professores, Ligas, Três Rivais e
## Circuito) quem chama é AcoesInterior.duelo(cfg) com `"choque": true`: o prêmio grande continua com quem chamou.

const RIVAL := "treinadora_vela"

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaChoque  # testes


func _init(mundo) -> void:
	m = mundo


static func premio() -> Dictionary:
	return Modos.modo("mago").recompensas


## PM do rival quando não há limite: 96% das três mais fortes. Escolher as melhores não pode deixar o rival para trás.
## `nivel_rel`: quantos níveis ele está acima (ou abaixo) do seu time; cada um vale 4% de PM, como nas ligas.
static func pm_do_rival(vivos: Array, nivel_rel := 0) -> int:
	var pms := vivos.map(func(x): return x.pm())
	pms.sort()
	pms = pms.slice(-3)
	return maxi(60, roundi(0.96 * (1.0 + 0.04 * nivel_rel) * pms.reduce(func(a, b): return a + b, 0) / pms.size()))


func rivais(vivos: Array) -> Array[Mistico]:
	var especies: Array = (m.mapa.especies_selvagens if not m.mapa.especies_selvagens.is_empty() else Dados.especies.keys()).duplicate()
	especies.append_array(Campanha.lutadores_arena())
	return Runas.montar_time(especies, pm_do_rival(vivos), mini(3, vivos.size()), m.rng)


func _nova(vivos: Array, inimigos: Array, rival: String) -> TelaChoque:
	tela = TelaChoque.new()
	tela.jogador = m.jogador
	tela.time = vivos
	tela.rivais = inimigos
	tela.rival_id = rival
	tela.reino = String(m.mapa.id).trim_prefix("reino_")
	return tela


## Mostra a tela e espera fechar. Devolve o pedido: "", "revanche" ou "saiu" (sem lutar).
func _mostrar(t: TelaChoque) -> String:
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	m.camada_modal.add_child(t)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var pedido: String = await t.fechou
	t.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	return pedido


# ---------------------------------------------------------------- Arena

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
	var t := _nova(vivos, rivais(vivos), RIVAL)
	t.escolhidos = escolhidos.duplicate()
	t.pode_treinar = true
	t.terminou.connect(func(d):
		var r := premio()
		pagar(t, d, {"aco": int(r.aco_negro), "xp": int(r.xp_misticos), "xp_mago": int(r.xp_mago)}))
	var pedido := await _mostrar(t)
	var ordem := t.escolhidos.duplicate()
	m._atualizar_hud()
	if pedido == "revanche":
		abrir.call_deferred(ordem)


# ---------------------------------------------------------------- os outros magos

## O duelo de `cfg` (o mesmo de AcoesInterior.duelo) em Choque. O time já vem com a liga aplicada e sai dela aqui.
## Devolve {venceu, pedido}. `lutou[0]` fica true quando o duelo aconteceu.
func duelo(cfg: Dictionary, vivos: Array, inimigos: Array, runa: String, lutou: Array) -> Dictionary:
	var rival := String(cfg.rival)
	var rv := Rivais.info(rival)
	var t := _nova(vivos, inimigos, rival)
	t.info = cfg.get("ficha_choque", {})
	t.reino = String(rv.tema)
	t.cor = Tema.cor_elemento(t.reino).lightened(0.35)
	t.sprite = String(AcoesInterior.rival_do_duelo(m.mapa, cfg, runa).sprite)
	t.musica = String(cfg.get("musica", "batalha_mago"))
	t.legenda = "  ·  ".join([String(cfg.get("legenda", "")), "%s (até %s de PM)" % [Runas.info(runa).nome, Rotina.milhar(Runas.teto(runa))] if Runas.teto(runa) > 0 else ""].filter(func(x): return x != ""))
	t.pode_revanche = false
	var r := {"venceu": false, "pedido": ""}
	t.terminou.connect(func(d: DueloChoque):
		lutou[0] = true
		r.venceu = d.vencedor == 0
		t.pode_revanche = bool(cfg.get("revanche", true)) and not r.venceu  # quem venceu já tem o prêmio garantido
		Rivais.registrar(m.jogador, rival, r.venceu)
		var dificil: bool = Runas.teto(runa) > 0 or bool(cfg.get("circuito", false)) or String(cfg.get("grupo", "")) in ["liga", "campeao"]
		pagar(t, d, {"aco_fora": int(cfg.get("aco", 0)), "xp": roundi(int(cfg.get("xp_misticos", 40)) * Sequencia.mult_anterior(m.jogador)), "dificil": dificil,
			"runa": runa if bool(cfg.get("conta_runa", true)) else "livre", "placar": Rivais.texto_placar(m.jogador, rival)}))
	r.pedido = await _mostrar(t)
	Runas.soltar(vivos)
	return r


# ---------------------------------------------------------------- prêmio

## `x`: {aco e xp_mago pagos aqui, aco_fora (quem chamou paga; aqui só os 25% de vencer na mão), xp, dificil, runa, placar}.
func pagar(t: TelaChoque, d: DueloChoque, x: Dictionary) -> void:
	var j: Jogador = m.jogador
	var linhas: Array = []
	var venceu := d.vencedor == 0
	# correr na primeira escolha não ensina nada: a mania nova pede um duelo de verdade
	var mania := DueloChoque.aprender_mania(j, t.rival_id) if d.rodada >= 4 else ""
	if not t.valendo:
		t.resultado(["Treino: sem pontos e sem prêmio"], mania)
		m._autosalvar()
		return
	var mudou := DueloChoque.registrar(j, venceu, d.valor)
	linhas.append("Você continua com 0 pontos de Choque" if mudou == 0 else "%s%d ponto%s de Choque (total: %d)" % ["+" if mudou > 0 else "−", absi(mudou), "" if absi(mudou) == 1 else "s", DueloChoque.ficha(j).pontos])
	if String(x.get("placar", "")) != "":
		linhas.append(String(x.placar))
	j.diario.batalhas += 1
	Sequencia._mais(j, "duelos_vencidos" if venceu else "duelos_perdidos")
	for l in d.lados[0].time:
		l.m.estatisticas.batalhas += 1
		l.m.estatisticas["vitorias" if venceu else "derrotas"] += 1
	if venceu:
		j.diario.vitorias += 1
		var fora := int(x.get("aco_fora", 0))
		var aco := int(x.get("aco", 0)) + roundi(fora * AcoesInterior.BONUS_MAO)
		j.inventario.aco_negro += aco
		var descanso := Descanso.usar(j)
		for l in d.lados[0].time:
			Colecao.dar_xp_mistico(j, l.m, int(x.xp))
		if int(x.get("xp_mago", 0)) > 0:
			Colecao.dar_xp_mago(j, int(x.xp_mago))
		linhas.append(("+%s de Aço Negro, " % Rotina.milhar(aco + fora) if aco + fora > 0 else "") + "+%d de experiência para quem lutou" % int(x.xp))
		if descanso != "":
			linhas.append(descanso)
		var nv := 1
		for l in d.lados[1].time:
			nv = maxi(nv, l.m.nivel)
		var seiva := Talentos.ganhar_essencia(j, Talentos.essencia_vitoria(j, "duelo", nv))
		if seiva > 0:
			linhas.append("+%d Seiva Arcana" % seiva)
		linhas.append_array(Runas.vencer(j, String(x.get("runa", "livre"))))
		linhas.append_array(Sequencia.vencer(j))
		var esp := Espiritos.achados(j, "duelo", m.rng)
		if esp != "":
			linhas.append(esp)
	elif bool(x.get("dificil", false)):
		if Sequencia.atual(j) >= 2:
			linhas.append("Derrota difícil: sua sequência de %d vitórias continua." % Sequencia.atual(j))
	else:
		linhas.append_array(Sequencia.perder(j))
	m._autosalvar()
	t.resultado(linhas, mania)
