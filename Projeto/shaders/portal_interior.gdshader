shader_type canvas_item;
// Abertura do portal do Jardim. A textura é a máscara da abertura do arco (alfa).
// energia 0 = apagado (vidro escuro e parado), ~0.45 = desperto pela metade (redemoinho rosa lento),
// 1 = saída liberada (redemoinho claro e rápido com núcleo branco).
uniform float energia : hint_range(0.0, 1.0) = 0.0;
uniform vec2 centro = vec2(0.49, 0.6);
uniform float proporcao = 0.79; // largura/altura da textura

float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(127.1, 311.7))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(127.1, 311.7))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(127.1, 311.7))) * 43758.5);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float m = texture(TEXTURE, UV).a;
	vec2 p = (UV - centro) * vec2(proporcao, 1.0);
	float r = length(p) * 2.6; float ang = atan(p.y, p.x);
	float vel = mix(0.15, 1.6, energia);
	float giro = ang + r * mix(1.0, 4.5, energia) - TIME * vel;
	float bracos = 0.5 + 0.5 * sin(giro * 3.0 + ruido(vec2(r * 4.0, giro)) * 2.0);
	float nevoa = ruido(vec2(UV.x * 5.0 + TIME * 0.05, UV.y * 6.0 - TIME * 0.08));
	vec3 escuro = vec3(0.16, 0.13, 0.2) + nevoa * 0.06;
	vec3 rosa = mix(vec3(0.55, 0.25, 0.5), vec3(1.0, 0.62, 0.82), bracos);
	vec3 claro = mix(vec3(1.0, 0.7, 0.88), vec3(1.0, 0.97, 0.92), bracos);
	vec3 cor = energia < 0.5 ? mix(escuro, rosa, energia * 2.0 * (0.5 + 0.5 * bracos)) : mix(rosa, claro, (energia - 0.5) * 2.0);
	float nucleo = exp(-r * r * 6.0) * smoothstep(0.5, 1.0, energia);
	cor += vec3(nucleo);
	COLOR = vec4(cor, m * mix(0.92, 0.97, energia));
}
