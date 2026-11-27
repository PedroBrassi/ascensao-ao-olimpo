shader_type spatial;
// Sulco de brasas no piso (plano deitado ao longo do pátio): fenda escura com brasas pulsando.
// Com a muralha apagada as brasas continuam, mais vermelhas e pulsando devagar.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float forca = 1.0;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float x = abs(uv.x - 0.5) * 2.0 / mix(0.55, 1.0, uv.y);   // estreita ao fundo                     // 0 no meio da fenda, 1 na borda
	float fenda = 1.0 - smoothstep(0.55, 0.95, x);
	float fim = smoothstep(0.0, 0.04, uv.y) * smoothstep(1.0, 0.96, uv.y);
	vec2 p = vec2(uv.x * 7.0, uv.y * 60.0) + vec2(ruido(uv * vec2(3.0, 20.0)) * 2.0, 0.0);
	float celula = ruido(p + vec2(0.0, TIME * 0.15));
	float pulso = 0.6 + 0.4 * sin(TIME * (1.2 + 2.0 * forca) + h21(floor(p)) * 6.28);
	float brasa = smoothstep(0.55, 0.9, celula) * pulso * (1.0 - smoothstep(0.15, 0.6, x)) * mix(0.55, 1.0, uv.y);
	vec3 escuro = vec3(0.06, 0.03, 0.02);
	vec3 quente = mix(vec3(0.7, 0.12, 0.03), vec3(1.0, 0.55, 0.15), forca);
	vec3 cor = mix(escuro, quente * (1.4 + 0.6 * forca), brasa);
	cor += vec3(1.0, 0.45, 0.1) * 0.35 * forca * (1.0 - x);  // brilho do fogo sobre a fenda
	ALBEDO = cor;
	ALPHA = fenda * fim * mix(0.55, 0.9, uv.y);
}
