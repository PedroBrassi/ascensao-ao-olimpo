shader_type canvas_item;
// Fogo animado (procedural): ruído fractal subindo + distorção lateral, recortado numa forma de chama.
// O brilho define a cor (vermelho escuro → laranja → amarelo → quase branco no miolo) e a transparência.
uniform float velocidade = 1.6;
uniform float semente = 0.0;
uniform float escala_v = 1.0;   // >1 em retângulos altos: línguas menores e mais numerosas
uniform float densidade = 1.0;  // <1 deixa o fogo mais translúcido
uniform vec4 cor_borda : source_color = vec4(0.55, 0.08, 0.02, 1.0);
uniform vec4 cor_meio : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform vec4 cor_miolo : source_color = vec4(1.0, 0.86, 0.45, 1.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int k = 0; k < 5; k++) { v += a * ruido(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
void fragment() {
	vec2 uv = UV; float t = TIME * velocidade + semente;
	float alt = 1.0 - uv.y;                         // 0 na base, 1 no topo
	float d1 = (fbm(vec2(uv.x * 2.5, uv.y * 1.8 * escala_v + t * 0.9)) - 0.5);
	float distorcao = d1 * 0.55 * alt;
	float x = uv.x - 0.5 + distorcao;
	float largura = mix(0.40, 0.02, pow(alt, 0.7));  // larga na base, fina no topo
	float forma = 1.0 - smoothstep(largura * 0.35, largura, abs(x));
	// línguas: ruído esticado na vertical subindo rápido
	float n = fbm(vec2(uv.x * 6.0 + distorcao * 5.0, uv.y * 2.6 * escala_v + t * 1.8));
	float intensidade = forma * (n * 1.9 - alt * 1.15) + forma * (1.0 - alt) * 0.25;
	intensidade = clamp(intensidade * 1.5, 0.0, 1.0);
	vec3 c = mix(cor_borda.rgb, cor_meio.rgb, smoothstep(0.08, 0.45, intensidade));
	c = mix(c, cor_miolo.rgb, smoothstep(0.6, 0.95, intensidade));
	float a = smoothstep(0.04, 0.32, intensidade) * densidade;
	COLOR = vec4(c, a);
}
