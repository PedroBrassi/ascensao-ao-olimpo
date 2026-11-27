shader_type canvas_item;
// Chama dos braseiros em 2D com a MESMA forma e paleta da muralha 3D (chama_3d.gdshader): línguas de alturas
// diferentes, base branco-amarelada, laranja, pontas vermelhas, bordas recortadas. Mais fraca (brilho < 1).
render_mode blend_add;
uniform float semente = 0.0;
uniform float brilho = 0.5;
uniform int linguas = 4;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.1 + 3.7) * 0.3 + ruido(p * 4.3 + 9.1) * 0.15; }
vec4 lingua(vec2 uv, float sd, float alt) {
	float t = TIME * (1.6 + h21(vec2(sd, 1.0)) * 0.6) + sd * 3.1;
	float topo = alt * (0.78 + 0.22 * ruido(vec2(t * 0.9, sd)));
	float y = uv.y / topo;
	if (y > 1.3) return vec4(0.0);
	float ondula = (fbm(vec2(uv.y * 3.0 - t * 1.3, sd)) - 0.5) * 0.5 * clamp(y, 0.0, 1.2);
	float x = uv.x - 0.5 + ondula;
	float larg = mix(0.42, 0.04, pow(clamp(y, 0.0, 1.0), 0.75));
	float corpo = smoothstep(larg, larg * 0.25, abs(x));
	float l = fbm(vec2(x * 4.0, uv.y * 2.6 - t * 2.2));
	float a = corpo * (1.0 - smoothstep(0.55, 1.0, y + (l - 0.5) * 0.55)) * smoothstep(0.0, 0.06, uv.y);
	a *= smoothstep(0.15, 0.45, l + 0.35 * (1.0 - y));
	float quente = clamp(corpo * (1.15 - y), 0.0, 1.0);
	vec3 cor = mix(vec3(0.5, 0.04, 0.02), vec3(1.0, 0.36, 0.06), smoothstep(0.12, 0.6, quente));
	cor = mix(cor, vec3(1.0, 0.86, 0.5), smoothstep(0.7, 1.0, quente));
	return vec4(cor * a, a);
}
void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec4 soma = vec4(0.0);
	for (int i = 0; i < linguas; i++) {
		float fi = float(i);
		float dx = (h21(vec2(fi, semente)) - 0.5) * 0.45;
		float lw = 0.55 + 0.25 * h21(vec2(semente, fi));
		vec2 u = vec2((uv.x - 0.5 - dx) / lw + 0.5, uv.y);
		if (u.x < 0.0 || u.x > 1.0) continue;
		soma += lingua(u, semente * 7.0 + fi * 1.37, 0.6 + 0.4 * h21(vec2(fi * 3.0, semente)));
	}
	COLOR = vec4(soma.rgb * brilho * 0.55, clamp(soma.a * brilho, 0.0, 1.0));
}
