class_name AsasMago
extends RefCounted
## Desenha o par de asas no mago do mapa. Um desenho só (o par aberto, visto de costas) serve para as 4 direções:
## de frente fica atrás do corpo, de costas por cima, e de lado aparece só a metade que sai das costas.

const LARGURA := 108.0


## `linha`: 0 frente, 1 esquerda, 2 direita, 3 costas. `ombro`: meio das costas do mago.
static func desenhar(c: CanvasItem, tex: Texture2D, ombro: Vector2, linha: int, t: float, andando: bool) -> void:
	var tam := tex.get_size()
	var meio := Vector2(tam.x / 2.0, tam.y)
	var esc := LARGURA / tam.x
	var bate := 0.88 + 0.12 * sin(t * (7.0 if andando else 2.6))
	var alt := tam.y * esc
	for lado in [-1.0, 1.0]:
		if (linha == 1 and lado < 0.0) or (linha == 2 and lado > 0.0):
			continue  # de lado: só a asa que sai das costas
		var w: float = meio.x * esc * bate * (0.8 if linha in [1, 2] else 1.0)
		var origem := Vector2(meio.x if lado > 0.0 else 0.0, 0.0)
		var x: float = ombro.x if lado > 0.0 else ombro.x - w
		c.draw_texture_rect_region(tex, Rect2(Vector2(x, ombro.y - alt * 0.5 + sin(t * 2.6) * 1.0), Vector2(w, alt)), Rect2(origem, meio))
