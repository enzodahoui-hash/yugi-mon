// Giro de cor dos Místicos Cintilantes (docs/briefings/cintilantes.md).
// Gira o tom só dos pixels coloridos (saturação > 0,18 e brilho > 0,15):
// contorno preto, brancos e olhos ficam iguais.
vec3 cintilante_rgb_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 cintilante_hsv_rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

vec3 cintilante_girar(vec3 cor, float giro) {
	if (giro <= 0.0) {
		return cor;
	}
	vec3 hsv = cintilante_rgb_hsv(cor);
	if (hsv.y > 0.18 && hsv.z > 0.15) {
		hsv.x = fract(hsv.x + giro);
		return cintilante_hsv_rgb(hsv);
	}
	return cor;
}
