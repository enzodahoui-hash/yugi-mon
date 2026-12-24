class_name GuildaUI
extends RefCounted
## A Guilda no mundo: a tela do Salão, as pistas na grama alta, a luta com o Procurado, a seta até a zona do contrato,
## o aviso no HUD e a volta de quem estava em serviço. As regras ficam em core/guilda.gd.

const COR := Color("#ff9a8a")

var m  # o mundo (scripts/ui/mundo.gd)
var _ate_conferir := 0.0
var seguindo := false  ## "Ir até lá" em andamento: continua sozinho a cada mapa novo, até a zona da caça
var _mapa_partida := ""  # onde o trecho atual começou


func _init(mundo) -> void:
	m = mundo


func abrir(aba := "contratos") -> void:
	if m.bloqueado:
		return
	var cena := TelaGuilda.new()
	cena.jogador = m.jogador
	cena.nivel_time = maxi(3, m._nivel_medio_time())
	cena.aba = aba
	cena.mudou.connect(func():
		conferir_posto()
		m._autosalvar())
	cena.ir_ate_a_caca.connect(func():
		m._fechar_modal(cena)
		ir_ate_a_caca())
	m._abrir_modal(cena)


## Primeira visita: quem é quem no Salão. Depois, direto para a tela.
func visitar(aba: String) -> void:
	var e := Guilda.estado(m.jogador)
	if not bool(e.aberta):
		await m._dialogo(["Capitã Jaciara: \"Carne nova! Eu sou Jaciara, capitã desta Guilda. Aqui ninguém pergunta de onde você veio, só o que você caçou.\"",
			"Capitã Jaciara: \"Todo dia eu prego três Procurados no mural. Pegue um, siga as pistas na grama alta e traga o bicho. Ou o susto que deu nele.\"",
			"Capitã Jaciara: \"O Aurélio arruma serviço para as criaturas que estão paradas, e a Rosa troca Brasões por coisa boa. Boa caçada, mago.\""])
		e.aberta = true
		m._autosalvar()
	m.bloqueado = false
	abrir(aba)


# ================================================================ tempo

## Chamado pelo mundo a cada segundo, sem tela aberta.
func processar(dt: float) -> void:
	if seguindo and not m.bloqueado and m.mapa.id != _mapa_partida and m.caminho.is_empty():
		ir_ate_a_caca()
	_ate_conferir -= dt
	if _ate_conferir > 0.0:
		return
	_ate_conferir = 4.0
	var voltaram := Guilda.conferir_servicos(m.jogador)
	for r in voltaram:
		var quem: String = r.mistico.nome_exibido() if r.mistico else "Sua criatura"
		var b := int(r.pago.brasoes)
		m._recompensa("servico_guilda", "%s voltou!" % quem, "+%s de Aço Negro  ·  +%d Bras%s" % [Rotina.milhar(int(r.pago.aco)), b, "ão" if b == 1 else "ões"], Color("#8fc4ff"))
		m._toast("%s: %s." % [r.servico.nome, Guilda.texto_pago(r.pago)], Tema.BOM)
	if not voltaram.is_empty():
		conferir_posto()
		m._autosalvar()


func conferir_posto() -> void:
	for p in Guilda.conferir_posto(m.jogador):
		Som.efeito("conquista")
		m._recompensa("brasao_guilda", "Novo posto: %s!" % p.nome, "Abriu: %s" % p.abre if p.abre != "" else "O prêmio já está na mochila.", Tema.OURO)
		m._toast("Prêmio do posto: %s." % Rotina.texto_itens(p.itens), Tema.BOM)


# ================================================================ a caça

## Um passo na grama alta. Retorna true se o Procurado apareceu (o encontro comum não acontece).
func pisou_grama() -> bool:
	var r := Guilda.pisou_grama(m.jogador, m.mapa.id, String(m.mapa.zona_em(m.pos).get("nome", "")))
	if r.is_empty():
		return false
	if r.has("pista"):
		Som.efeito("ui_clique")
		m._recompensa("contrato_guilda", "Pista %d de %d" % [r.pista, int(Guilda.cfg().pistas)], r.texto, COR)
		m._atualizar_efeitos_hud()
		return false
	encontrar(r.achou)
	return true


func encontrar(c: Dictionary) -> void:
	m.caminho.clear()
	if m.jogador.time().all(func(x): return x.caido()):
		m._toast("%s passou correndo, mas seu time está sem energia!" % c.alcunha, Tema.RUIM)
		return
	var nome := String(Dados.especies[c.especie].nome)
	await m._dialogo(["É ele! %s, o %s do cartaz, sai da moita e encara você. Este bate mais forte que os outros." % [c.alcunha, nome]])
	m.bloqueado = false
	m._encontro(String(c.especie), c)


## Depois da luta com o Procurado.
func fim_da_caca(c: Dictionary, venceu: bool, capturado: bool) -> void:
	var r := Guilda.fim_da_caca(m.jogador, venceu, capturado)
	if not r.cumprido:
		m._toast("%s escapou. Ache mais uma pista na mesma zona para ter outra chance." % c.alcunha, Tema.RUIM)
		return
	m._recompensa("brasao_guilda", "Contrato cumprido!", "+%d Brasões da Guilda" % int(r.brasoes), Tema.OURO)
	m._toast("%s: %s." % [c.alcunha, Rotina.texto_itens(r.itens)], Tema.BOM)
	if r.os_tres:
		var b: Dictionary = Guilda.cfg().os_tres
		m._recompensa("tesouro_cristal", "Os três do dia!", "+%d Brasões e %s" % [int(b.brasoes), Rotina.texto_itens(b.itens)], Color("#c58cff"))
	conferir_posto()


## Leva o mago até a zona do contrato andando: sai da sala, vai ao Portão dos Reinos ou à grama da zona.
## Vai até a zona do contrato, um mapa por vez: sai do prédio, chega ao Portão e, do outro lado, segue até a grama.
## Andar com o teclado ou escolher outro destino cancela.
func ir_ate_a_caca() -> void:
	_andar_ate_a_caca()
	_mapa_partida = m.mapa.id
	seguindo = destino() != "" and m.mapa.id != destino()


## Mapa do contrato em andamento ("" = sem contrato).
func destino() -> String:
	return String(Guilda.ativo(m.jogador).get("mapa", ""))


func _andar_ate_a_caca() -> void:
	var c := Guilda.ativo(m.jogador)
	if c.is_empty():
		return
	var cels: Array = []
	if not m.mapa.exterior:
		for k in m.mapa.portas:
			var dest := String(m.mapa.portas[k].get("mapa", ""))
			if dest.begins_with("reino_"):
				var p: PackedStringArray = String(k).split(",")
				cels.append(Vector2i(int(p[0]), int(p[1])))
		if cels.is_empty() or not m.ir_ate_alvos({"celulas": cels, "interagir": false, "onde": "a saída"}):
			m._toast("Saia para a rua: a caça é em %s, %s." % [c.zona, Rastreio.nome_reino(c.mapa)], COR)
		return
	if m.mapa.id == String(c.mapa):
		for g in m.mapa.encontrar("\""):
			if String(m.mapa.zona_em(g).get("nome", "")) == String(c.zona):
				cels.append(g)
		if not m.ir_ate_alvos({"celulas": cels, "interagir": false, "onde": String(c.zona)}):
			m._toast("Siga a seta até %s." % c.zona, COR)
		return
	for l in Lugares.da_cidade(m.mapa):
		if l.tipo == "portao":
			m.ir_ate_alvos({"celulas": l.portas, "interagir": l.interagir, "onde": "o Portão dos Reinos"})
	m._toast("A caça é em %s, %s: viaje pelo Portão dos Reinos." % [c.zona, Rastreio.nome_reino(c.mapa)], COR)


# ================================================================ HUD

## O aviso do contrato em andamento, na linha de efeitos do HUD (null = nada a mostrar).
func aviso() -> Control:
	var c := Guilda.ativo(m.jogador)
	if c.is_empty() or m.mapa == null or Casa.eh_casa(m.mapa.id):
		return null
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.tooltip_text = "Procurado: %s. Ande na grama alta de %s, %s. Toque para ir até lá." % [c.alcunha, c.zona, Rastreio.nome_reino(c.mapa)]
	h.add_child(Tema.icone_item("contrato_guilda", 26))
	h.add_child(Tema.label("%d/%d · ir" % [int(c.pistas), int(Guilda.cfg().pistas)], 15, COR))
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for f in h.get_children():
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not m.bloqueado:
			h.accept_event()
			ir_ate_a_caca())
	return h


## Para onde a seta da caça aponta: {zona, cor} ou {}.
func alvo_da_seta() -> Dictionary:
	var c := Guilda.ativo(m.jogador)
	if c.is_empty() or String(c.mapa) != m.mapa.id:
		return {}
	return {"zona": String(c.zona), "cor": COR}
