class_name SeloRaridade
extends PanelContainer
## Selo que diz a raridade da criatura (Comum até Mítica), com a cor de cada uma. Pedido do dono (25/12):
## dava para ter uma lendária e não perceber. É o mesmo na ficha, na lista e onde mais precisar.
## Lendária e mítica têm estrelas e pulsam.

const NOMES := {"comum": "Comum", "incomum": "Incomum", "rara": "Rara", "epica": "Épica",
	"lendaria": "Lendária", "mitica": "Mítica", "suprema": "Suprema"}
const CORES := {"comum": "#cfd6e4", "incomum": "#6fdc8c", "rara": "#5a9dff", "epica": "#c07cff",
	"lendaria": "#ffc83d", "mitica": "#ff5d7a", "suprema": "#ff7ad9"}
const EXPLICA := {
	"comum": "Aparece em todo canto.",
	"incomum": "Um pouco mais difícil de achar que a comum.",
	"rara": "Difícil de achar, e mais forte que as comuns.",
	"epica": "Super rara: chega ao nível 55.",
	"lendaria": "Entre as mais fortes do jogo: chega ao nível 55 e só aparece do nível 30 do mago em diante.",
	"mitica": "As mais fortes de todas, acima das lendárias: chegam ao nível 55.",
	"suprema": "Acima de todas."}

var raridade := "comum"
var texto: Label
var _t := 0.0


static func nome(r: String) -> String:
	return String(NOMES.get(r, r.capitalize()))


static func cor(r: String) -> Color:
	return Color(String(CORES.get(r, "#cfd6e4")))


static func criar(r: String, tam := 14) -> SeloRaridade:
	var s := SeloRaridade.new()
	s.texto = Tema.label("", tam, Color("#16122a"))
	s.texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_child(s.texto)
	s.mostrar(r)
	return s


func mostrar(r: String) -> void:
	raridade = r
	var c := cor(r)
	var alto := r in Dados.LENDARIAS
	var tam := texto.get_theme_font_size("font_size")
	texto.text = ("★ %s ★" if alto else "%s") % nome(r).to_upper()
	add_theme_stylebox_override("panel", Tema.caixa(c, 20, Color.WHITE if alto else c.lightened(0.45), 2 if tam > 13 else 1, 3 if tam > 13 else 1))
	tooltip_text = "%s. %s" % [nome(r), EXPLICA.get(r, "")]
	set_process(alto)
	self_modulate = Color.WHITE
	reset_size()


## Só lendária e mítica: a cor respira.
func _process(dt: float) -> void:
	_t += dt
	var b := 1.0 + 0.16 * (0.5 + 0.5 * sin(_t * 3.2))
	self_modulate = Color(b, b, b)
