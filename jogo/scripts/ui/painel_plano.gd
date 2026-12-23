class_name PainelPlano
extends HBoxContainer
## Ataques automáticos: um botão por criatura sua, com o golpe que ela vai usar e quem está de frente para ela.
## Tocar troca o plano: alterna os golpes → sempre o 1º → sempre o 2º → alterna. Fica guardado na criatura.

signal mudou

var batalha: BatalhaEstrategica
var _bts: Array = []


## `time` são só as criaturas do jogador: os aprendizes agem sozinhos e não aparecem aqui.
static func criar(b: BatalhaEstrategica, time: Array[Mistico], altura: int, largura := 960) -> PainelPlano:
	var p := PainelPlano.new()
	p.batalha = b
	p.add_theme_constant_override("separation", 8)
	var larg := mini(300, int((largura - 8 * (time.size() - 1)) / maxf(1.0, time.size())))
	for m in time:
		var bt := Button.new()
		bt.custom_minimum_size = Vector2(larg, altura)
		bt.focus_mode = Control.FOCUS_NONE
		bt.set_meta("m", m)
		bt.pressed.connect(p.trocar.bind(m))
		bt.draw.connect(p._desenhar.bind(bt))
		p.add_child(bt)
		p._bts.append(bt)
	p.atualizar()
	return p


## O plano que vale hoje ("" se o golpe escolhido saiu da criatura).
static func plano_de(m: Mistico) -> String:
	return m.plano if m.plano in m.golpes else ""


## Próximo plano da criatura.
static func proximo(m: Mistico) -> String:
	var i: int = m.golpes.find(plano_de(m)) + 1
	return String(m.golpes[i]) if i < m.golpes.size() else ""


func trocar(m: Mistico) -> void:
	m.plano = proximo(m)
	Som.efeito("ui_clique")
	atualizar()
	mudou.emit()


func atualizar() -> void:
	for bt: Button in _bts:
		var m: Mistico = bt.get_meta("m")
		var p := plano_de(m)
		var cor: Color = Tema.cor_elemento(String(Dados.golpes[p].elemento)) if p != "" else Color("#6a58b0")
		var vez := batalha.atual == m and batalha.pode_agir()
		bt.disabled = m.caido()
		bt.add_theme_stylebox_override("normal", Tema.caixa(cor.darkened(0.6), 12, Tema.OURO if vez else cor, 3 if vez else 2))
		bt.add_theme_stylebox_override("hover", Tema.caixa(cor.darkened(0.45), 12, Tema.OURO, 2))
		bt.add_theme_stylebox_override("pressed", Tema.caixa(cor.darkened(0.3), 12, Tema.OURO, 2))
		bt.add_theme_stylebox_override("disabled", Tema.caixa(cor.darkened(0.8), 12, cor.darkened(0.6), 2))
		var nomes: Array = m.golpes.map(func(g): return String(Dados.golpes[g].nome))
		bt.tooltip_text = "%s: %s\nToque para trocar." % [m.nome_exibido(), ("alterna " + " e ".join(nomes)) if p == "" else ("sempre " + String(Dados.golpes[p].nome))]
		bt.queue_redraw()


## Os textos do botão: quem, o golpe e contra quem.
func textos(m: Mistico) -> Array:
	var p := plano_de(m)
	var golpe := "Alterna os golpes" if p == "" else String(Dados.golpes[p].nome)
	if m.golpes.size() < 2 and p == "":
		golpe = String(Dados.golpes[m.golpes[0]].nome) if not m.golpes.is_empty() else ""
	var alvo := batalha.alvo_de_frente(m)
	return [m.nome_exibido(), golpe, "caiu" if m.caido() else ("contra " + alvo.nome_exibido() if alvo else "")]


func _desenhar(bt: Button) -> void:
	var m: Mistico = bt.get_meta("m")
	var f := bt.get_theme_font("font", "Button")
	var t := textos(m)
	var w := bt.size.x - 24.0
	var ap := 0.45 if m.caido() else 1.0
	var passo := (bt.size.y - 8.0) / 3.0
	var p := plano_de(m)
	var cores := [Color(1, 1, 1, ap), Color(Tema.OURO if p == "" else Tema.cor_elemento(String(Dados.golpes[p].elemento)).lightened(0.55), ap), Color(0.85, 0.82, 1.0, ap)]
	for i in 3:
		var tam: int = [16, 15, 13][i] if bt.size.y > 70 else [14, 14, 12][i]
		while tam > 11 and f.get_string_size(t[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > w:
			tam -= 1
		var y := 4.0 + passo * i + passo * 0.5 + tam * 0.36
		bt.draw_string_outline(f, Vector2(12, y), t[i], HORIZONTAL_ALIGNMENT_LEFT, w, tam, 4, Color(0, 0, 0, 0.7))
		bt.draw_string(f, Vector2(12, y), t[i], HORIZONTAL_ALIGNMENT_LEFT, w, tam, cores[i])
