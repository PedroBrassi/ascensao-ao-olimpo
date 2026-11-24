shader_type canvas_item;
render_mode blend_add;
// Raios de luz filtrados pela água (cúpula de Poseidon): faixas inclinadas que oscilam devagar e somem para baixo,
// mais a cáustica (rede de luz) na faixa do chão. `limite_y` (UV) é onde os raios já sumiram: acima da crista.
uniform float forca = 1.0;
uniform float limite_y = 0.62;
uniform vec4 cor : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float causticas = 0.0;   // 1 = desenha só a cáustica (no retângulo do chão)
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float cel(vec2 p) {  // distância à borda da célula (voronoi simples) → linhas de cáustica
	vec2 i = floor(p); vec2 f = fract(p); float d1 = 8.0; float d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = vec2(h(i + g), h(i + g + 17.0));
		o = 0.5 + 0.45 * sin(TIME * 0.9 + 6.28 * o);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; } }
	return d2 - d1; }
void fragment() {
	vec2 uv = UV;
	if (causticas > 0.5) {
		float l = 1.0 - smoothstep(0.0, 0.12, cel(vec2(uv.x * 26.0, uv.y * 7.0)));
		float borda = smoothstep(0.0, 0.25, uv.y) * smoothstep(1.0, 0.6, uv.y) * smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x);
		COLOR = vec4(cor.rgb * l * 0.22 * forca * borda, 1.0);
	} else {
		float x = uv.x + uv.y * 0.22;   // inclinação dos raios
		float raios = 0.0;
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float c = 0.08 + fi * 0.17 + 0.02 * sin(TIME * (0.3 + fi * 0.07) + fi * 2.0);
			float w = 0.018 + 0.014 * h(vec2(fi, 3.0));
			raios += smoothstep(w, 0.0, abs(x - c)) * (0.55 + 0.45 * sin(TIME * (0.5 + 0.13 * fi) + fi));
		}
		float desce = (1.0 - smoothstep(limite_y * 0.45, limite_y, uv.y));
		float nuvem = 0.7 + 0.3 * ruido(vec2(uv.x * 6.0, uv.y * 3.0 - TIME * 0.2));
		COLOR = vec4(cor.rgb * raios * desce * nuvem * 0.16 * forca, 1.0);
	}
}
