shader_type spatial;
// Fundo do vão (sala de trás) visto pelas barras: escuro com a grade fechada; com luz, um brilho quente que nasce
// do centro-baixo (tochas da antecâmara), com bordas escuras e névoa leve. Coordenadas do próprio objeto.
render_mode unshaded, cull_disabled;
uniform float luz = 0.0;
uniform vec2 meia = vec2(1.0, 1.65);   // meia largura / meia altura do vão (m)
varying vec3 loc;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { loc = VERTEX; }
void fragment() {
	vec2 p = vec2(loc.x / meia.x, (loc.y - meia.y) / meia.y);   // -1..1
	float centro = 1.0 - smoothstep(0.0, 1.25, length(p * vec2(0.9, 0.7) - vec2(0.0, -0.25)));
	float nevoa = ruido(p * 3.0 + vec2(TIME * 0.15, 0.0));
	float chao = smoothstep(-0.6, -1.0, p.y) * 0.5;
	vec3 quente = vec3(1.0, 0.6, 0.3) * (centro * (0.75 + 0.25 * nevoa) + chao);
	ALBEDO = mix(vec3(0.02, 0.015, 0.015), quente * 0.9 + vec3(0.06, 0.03, 0.02), luz);
}
