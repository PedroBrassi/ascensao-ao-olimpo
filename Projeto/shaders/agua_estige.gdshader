shader_type canvas_item;
// Água do Estige (decorativa): dentro do retângulo (UV), só nos pixels escuros (a água), o reflexo ondula
// devagar e faixas frias e opacas deslizam. Sem contorno e sem saturação: nunca se confunde com um aviso.
uniform vec4 area = vec4(0.28, 0.53, 0.95, 0.79);
uniform float verde_menos = 0.0;   // contém o verde forte da pintura (ver verde_contido.gdshader)
uniform vec4 poupar = vec4(0.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float dentro = smoothstep(area.x, area.x + 0.03, uv.x) * smoothstep(area.z, area.z - 0.03, uv.x) * smoothstep(area.y, area.y + 0.03, uv.y) * smoothstep(area.w, area.w - 0.03, uv.y);
	vec4 c0 = texture(TEXTURE, uv);
	float lum = dot(c0.rgb, vec3(0.3, 0.59, 0.11));
	float agua = dentro * (1.0 - smoothstep(0.16, 0.3, lum));
	vec2 d = vec2(sin(uv.y * 160.0 + TIME * 0.8) * 0.0016 + sin(uv.y * 57.0 - TIME * 0.5) * 0.0011, 0.0);
	vec4 c = texture(TEXTURE, uv + d * agua);
	float faixa = smoothstep(0.62, 0.9, ruido(vec2(uv.x * 18.0 - TIME * 0.05, uv.y * 140.0))) * 0.10;
	c.rgb += vec3(0.55, 0.65, 0.7) * faixa * agua;
	float verde = smoothstep(0.0, 0.08, c.g - max(c.r, c.b)) * smoothstep(0.12, 0.35, c.g);
	float poupado = step(poupar.x, uv.x) * step(uv.x, poupar.z) * step(poupar.y, uv.y) * step(uv.y, poupar.w);
	float l2 = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(l2 * 0.82, l2 * 0.9, l2 * 0.88) * 0.85, verde_menos * verde * (1.0 - poupado));
	COLOR = c;
}
