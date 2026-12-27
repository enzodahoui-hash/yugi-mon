shader_type canvas_item;
// Criatura viva (Fase J1, docs/briefings/animacao-batalha.md). Um material só para toda criatura
// (batalha, estábulo, Bestiário). A respiração, o balanço e o voo são feitos no desenho
// (ui/arte_criatura.gd, com o pé parado); aqui fica o que é de cor:
//  - giro de cor dos Cintilantes, com um brilho de estrelinhas de vez em quando;
//  - contorno fino e pulsante na cor do elemento (buff, golpe carregando, Medidor cheio);
//  - dissolução em blocos de pixel no desmaio (mesmos parâmetros do antigo dissolver.gdshader).
#include "res://shaders/cintilante.gdshaderinc"

uniform float giro = 0.0;
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_borda : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float tam_pixel = 6.0;
uniform float brilho : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_brilho : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float espessura = 10.0;  // em pixels da textura (a arte tem 512 px)
// Fase M (coleção em sombra): pinta a arte de uma cor só (a = força); o contorno usa o "brilho"
uniform vec4 silhueta : source_color = vec4(0.0, 0.0, 0.0, 0.0);

float ruido(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 c = COLOR;  // já vem com a textura
	c.rgb = cintilante_no_corpo(c.rgb, giro, UV);
	// Cintilante: um brilho que passa em diagonal pelo corpo a cada ~4 s
	if (giro > 0.0 && c.a > 0.5) {
		float faixa = fract(TIME * 0.25) * 2.4 - 0.7;
		float d = abs((UV.x + UV.y) * 0.5 - faixa);
		c.rgb += vec3(1.0, 0.95, 0.7) * smoothstep(0.05, 0.0, d) * 0.45 * step(0.9, ruido(floor(UV * 64.0)) + 0.3);
	}
	c.rgb = mix(c.rgb, silhueta.rgb, silhueta.a);
	// contorno do elemento: pixel transparente com vizinho opaco vira borda
	if (brilho > 0.0 && texture(TEXTURE, UV).a < 0.5) {  // só nas bordas da arte (a sombra é polígono)
		vec2 px = TEXTURE_PIXEL_SIZE * espessura;
		float viz = 0.0;
		viz = max(viz, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		viz = max(viz, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		viz = max(viz, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		viz = max(viz, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		viz = max(viz, texture(TEXTURE, UV + px * 0.7).a);
		viz = max(viz, texture(TEXTURE, UV - px * 0.7).a);
		viz = max(viz, texture(TEXTURE, UV + vec2(px.x, -px.y) * 0.7).a);
		viz = max(viz, texture(TEXTURE, UV + vec2(-px.x, px.y) * 0.7).a);
		viz = max(viz, texture(TEXTURE, UV + vec2(px.x * 0.5, 0.0)).a);
		viz = max(viz, texture(TEXTURE, UV - vec2(px.x * 0.5, 0.0)).a);
		viz = max(viz, texture(TEXTURE, UV + vec2(0.0, px.y * 0.5)).a);
		viz = max(viz, texture(TEXTURE, UV - vec2(0.0, px.y * 0.5)).a);
		float pulso = 0.85 + 0.15 * sin(TIME * 5.0);
		float a = step(0.5, viz) * brilho * pulso;  // COLOR.a aqui é 0 (já vem com a textura)
		c = mix(c, vec4(cor_brilho.rgb, 1.0), a);
		c.a = max(c.a, a);
	}
	// desmaio
	vec2 bloco = floor(FRAGCOORD.xy / tam_pixel);
	float n = ruido(bloco) * 0.6 + (1.0 - SCREEN_UV.y) * 0.25;
	float limite = progresso * 1.1;
	if (progresso > 0.0) {
		if (n < limite - 0.08) {
			c.a = 0.0;
		} else if (n < limite) {
			c.rgb = mix(c.rgb, cor_borda.rgb, 0.85);
		}
	}
	COLOR = c;
}
