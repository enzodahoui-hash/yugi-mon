class_name TrocaDoce
extends Control
## Janela que troca Doces Universais por fragmentos de uma espécie. O doce não evolui ninguém sozinho e nunca
## é gasto sem o jogador mandar: aqui ele escolhe quantos e vê o resultado antes de confirmar.
## Usada na ficha da criatura e na aba Evolução.

signal trocou(ganhou: int)
signal fechou

var jogador: Jogador
var especie_id := ""  # qualquer forma da linha
var pede := 0  # fragmentos da próxima evolução (0 = não mostra meta)
var qtd := 1
var botoes := {}  # testes
var _p: Panel


func _ready() -> void:
	theme = Tema.obter()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	var f := ColorRect.new()
	f.color = Color(0.02, 0.01, 0.05, 0.8)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	qtd = clampi(_para_completar(), 1, maxi(1, _doces()))
	_montar()


func _doces() -> int:
	return jogador.inventario.quantidade("doce_universal")


func _tem() -> int:
	return jogador.inventario.quantidade(Progressao.chave_fragmento(especie_id))


## Doces que faltam para fechar a conta da evolução.
func _para_completar() -> int:
	return ceili(maxi(0, pede - _tem()) / float(Progressao.fragmentos_por_doce()))


func _txt(s: String, tam: int, c: Color, y: float, forte := false) -> void:
	var l := Tema.label(s, tam, c, forte)
	l.position = Vector2(20, y)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(480, tam + 8)
	l.set_deferred("size", Vector2(480, tam + 8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_p.add_child(l)


func _bt(chave: String, t: String, r: Rect2, acao: Callable, destaque := false, liga := true) -> void:
	var b := Tema.botao(t, acao, destaque)
	b.position = r.position
	b.custom_minimum_size = r.size
	b.size = r.size
	b.disabled = not liga
	b.add_theme_font_size_override("font_size", 17)
	_p.add_child(b)
	botoes[chave] = b


func _montar() -> void:
	if _p:
		_p.queue_free()
	botoes = {}
	var por := Progressao.fragmentos_por_doce()
	var doces := _doces()
	qtd = clampi(qtd, 1, maxi(1, doces))
	var depois := _tem() + qtd * por
	_p = Panel.new()
	_p.position = Vector2(380, 170)
	_p.size = Vector2(520, 372)
	_p.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, 18, Color("#c58cff"), 2, 0))
	add_child(_p)
	_txt("Trocar Doces por fragmentos", 25, Color("#e2c2ff"), 16, true)
	_txt("1 Doce Universal = %d fragmentos de %s" % [por, Dados.especies[Progressao.especie_base(especie_id)].nome], 16, Tema.TEXTO_SUAVE, 54)
	for par in [["doce_universal", 128], ["", 238]]:
		if par[0] != "":
			var i := Tema.icone_item(par[0], 84)
			i.position = Vector2(par[1] - 42 + 20, 84)
			i.size = Vector2(84, 84)
			i.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_p.add_child(i)
	var seta := Tema.label("→", 40, Tema.TEXTO_SUAVE)
	seta.position = Vector2(240, 96)
	_p.add_child(seta)
	var a := ArteCriatura.new()
	a.de_especie(Progressao.especie_base(especie_id))
	a.animar = false
	a.position = Vector2(318, 78)
	a.size = Vector2(110, 96)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_p.add_child(a)
	_bt("menos", "−", Rect2(120, 180, 50, 44), func(): _mudar(-1), false, qtd > 1)
	_txt("%d de %d Doce%s" % [qtd, doces, "" if doces == 1 else "s"], 20, Tema.TEXTO, 188, true)
	_bt("mais", "+", Rect2(350, 180, 50, 44), func(): _mudar(1), false, qtd < doces)
	_txt("Fragmentos: %d → %d%s" % [_tem(), depois, (" / %d" % pede) if pede > 0 else ""], 20, Tema.BOM if pede > 0 and depois >= pede else Tema.OURO, 236, true)
	if pede > 0:
		var falta := pede - depois
		_txt("Fecha os fragmentos desta evolução!" if falta <= 0 else "Ainda vão faltar %d." % falta, 15, Tema.TEXTO_SUAVE, 266)
	_bt("cancelar", "Cancelar", Rect2(24, 306, 150, 48), fechar)
	_bt("trocar", "Trocar %d Doce%s" % [qtd, "" if qtd == 1 else "s"], Rect2(186, 306, 310, 48), _trocar, true, doces > 0)


func _mudar(passo: int) -> void:
	qtd = clampi(qtd + passo, 1, maxi(1, _doces()))
	_montar()


func _trocar() -> void:
	var g := Progressao.trocar_doces(jogador.inventario, especie_id, qtd)
	if g > 0:
		Som.efeito("doce")
		trocou.emit(g)
	fechar()


func fechar() -> void:
	fechou.emit()
	queue_free()
