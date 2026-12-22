// Névoa de guerra do mapa: a máscara (1 px por tile, alfa = escondido) é borrada
// e recortada por um ruído que anda devagar, para a borda parecer nuvem e não degraus.
shader_type canvas_item;

uniform bool leve = false;  // qualidade Baixa: um ruído só, sem camadas
uniform vec4 cor : source_color = vec4(0.04, 0.03, 0.09, 1.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * vn(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			a += texture(TEXTURE, UV + vec2(float(i), float(j)) * px * 0.9).a;
		}
	}
	a /= 9.0;
	if (a <= 0.002) {
		COLOR = vec4(0.0);  // já revelado: aqui a névoa sempre dá transparente, então nem calcula o ruído
	} else {
	vec2 w = UV / px;  // posição em tiles
	vec2 q = w * 0.35 + vec2(TIME * 0.05, TIME * 0.03);
	float n = leve ? vn(q * 1.6) * 0.94 : fbm(q);
	float al = smoothstep(0.22, 0.78, a + (n - 0.5) * 0.5);
	float lum = leve ? n : fbm(w * 0.6 - vec2(TIME * 0.04, TIME * 0.01));
	COLOR = vec4(cor.rgb * (0.75 + 0.7 * lum) + vec3(0.03, 0.02, 0.07) * lum, al * 0.97);
	}
}
