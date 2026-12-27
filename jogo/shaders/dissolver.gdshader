shader_type canvas_item;
// Dissolução em blocos de pixel (desmaio). progresso 0 = inteiro, 1 = sumiu.
// Também aplica o giro de cor dos Cintilantes (a criatura na batalha só tem um material).
#include "res://shaders/cintilante.gdshaderinc"

uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_borda : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float tam_pixel = 6.0;
uniform float giro = 0.0;
float ruido(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	COLOR.rgb = cintilante_no_corpo(COLOR.rgb, giro, UV);
	vec2 bloco = floor(FRAGCOORD.xy / tam_pixel);
	float n = ruido(bloco) * 0.6 + (1.0 - SCREEN_UV.y) * 0.25;
	float limite = progresso * 1.1;
	if (n < limite - 0.08) {
		COLOR.a = 0.0;
	} else if (n < limite) {
		COLOR.rgb = mix(COLOR.rgb, cor_borda.rgb, 0.85);
	}
}
