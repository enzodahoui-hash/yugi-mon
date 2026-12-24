class_name AbasCriaturas
extends RefCounted
## O cabeçalho igual das duas telas de criaturas: "Criaturas" (Time, Todas, Prontas para evoluir) e "Bestiário"
## (Espécies, Rastreio). Cada aba é a tela de antes, com a tecla de antes; aqui só se passa de uma para a outra.

const GRUPOS := {
	"criaturas": ["Criaturas", [["time", "Time", "abrir_time"], ["todas", "Todas", "abrir_colecao"], ["prontas", "Prontas para evoluir", "abrir_evolucao"]]],
	"bestiario": ["Bestiário", [["especies", "Espécies", "abrir_bestiario"], ["rastreio", "Rastreio", "abrir_rastreio"]]],
}


## Põe título e abas em `tela`. `mundo` nulo (testes de tela solta): as abas aparecem, mas não trocam.
static func por(tela: Control, mundo: Node, jogador: Jogador, grupo: String, atual: String) -> HBoxContainer:
	var g: Array = GRUPOS[grupo]
	var t := Tema.label(String(g[0]), 32, Tema.OURO, true)
	t.position = Vector2(24, 3)
	tela.add_child(t)
	var h := HBoxContainer.new()
	h.name = "AbasCriaturas"
	h.position = Vector2(196, 2)
	h.add_theme_constant_override("separation", 6)
	tela.add_child(h)
	for a in g[1]:
		var texto := String(a[1])
		var b := Button.new()
		if a[0] == "prontas" and jogador:
			var n := Avaliacao.total_prontas(jogador)
			texto += "  (%d)" % n if n > 0 else ""
		if a[0] == "rastreio" and jogador and not Rastreio.desbloqueado(jogador):
			texto += "  (nível %d)" % int(Rastreio.cfg().get("nivel", 30))
			b.disabled = true
		b.text = texto
		b.set_meta("aba", a[0])
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = a[0] == atual
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func():
			b.set_pressed_no_signal(a[0] == atual)
			if a[0] == atual or mundo == null:
				return
			mundo._fechar_modal(tela)
			mundo.call(String(a[2])))
		h.add_child(b)
	return h
