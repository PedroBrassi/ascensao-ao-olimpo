shader_type canvas_item;
// Mar pintado em movimento (decorativo): dentro do retângulo `area` (UV), só nos pixels que parecem água
// (azul-esverdeado saturado) ou espuma (claro e pouco saturado), a imagem ondula e faixas de brilho deslizam.
// `forca` 1 = mar agitado (Ruínas Alagadas); ~0.5 = água calma de fundo (Travessia).
uniform vec4 area = vec4(0.0, 0.3, 1.0, 1.0);
uniform float forca = 1.0;
uniform float escurecer = 0.0;   // escurece a camada inteira (dá destaque ao que está na frente)
uniform vec4 tingir = vec4(0.0, 0.0, 0.0, 0.0);  // rgb = cor do lugar, a = quanto (luz de tempestade, entardecer, fundo do mar)
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float dentro = smoothstep(area.x, area.x + 0.04, uv.x) * smoothstep(area.z, area.z - 0.04, uv.x) * smoothstep(area.y, area.y + 0.04, uv.y) * smoothstep(area.w, area.w - 0.04, uv.y);
	vec4 c0 = texture(TEXTURE, uv);
	float mx = max(c0.r, max(c0.g, c0.b)); float mn = min(c0.r, min(c0.g, c0.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float azul = smoothstep(0.02, 0.12, max(c0.b, c0.g) - c0.r) * smoothstep(0.12, 0.3, sat);
	float espuma = smoothstep(0.72, 0.88, mx) * (1.0 - smoothstep(0.12, 0.3, sat));
	float agua = dentro * clamp(azul + espuma, 0.0, 1.0) * c0.a;
	float prof = mix(0.4, 1.0, (uv.y - area.y) / max(area.w - area.y, 0.01));  // perto = ondula mais
	vec2 d = vec2(sin(uv.y * 120.0 + TIME * 1.6) * 0.0018 + sin(uv.y * 41.0 - TIME * 0.9 + uv.x * 9.0) * 0.0014,
				  sin(uv.x * 70.0 + TIME * 1.3) * 0.0016) * forca * prof;
	vec4 c = texture(TEXTURE, uv + d * agua);
	float faixa = smoothstep(0.66, 0.92, ruido(vec2(uv.x * 22.0 - TIME * 0.12 * forca, uv.y * 90.0 + sin(uv.x * 6.0 + TIME) ))) * 0.14 * forca;
	c.rgb += vec3(0.75, 0.92, 1.0) * faixa * agua * prof;
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, tingir.rgb * (0.35 + 1.1 * l), tingir.a);
	c.rgb *= 1.0 - escurecer;
	COLOR = c;
}
