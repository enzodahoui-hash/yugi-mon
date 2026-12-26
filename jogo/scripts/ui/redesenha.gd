extends Control
## Um Control que se redesenha todo quadro (enfeites animados desenhados no sinal draw).


func _process(_dt: float) -> void:
	queue_redraw()
