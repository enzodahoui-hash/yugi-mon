shader_type canvas_item;
// Místico Cintilante: outra cor no corpo, sem arte nova. Usado no mundo, na ficha,
// no estábulo e no Bestiário; na batalha o mesmo giro vai dentro de dissolver.gdshader.
#include "res://shaders/cintilante.gdshaderinc"

uniform float giro = 0.0;

void fragment() {
	COLOR.rgb = cintilante_no_corpo(COLOR.rgb, giro, UV);
}
