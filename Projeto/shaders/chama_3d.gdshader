shader_type spatial;
// Língua de fogo (quad vertical, uv.y = 0 na base). Desenhada com mistura aditiva; a forma vem de ruído.
// A muralha inteira compartilha os uniforms de abertura (furo) e de força (apagar).
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;

uniform float semente = 0.0;
uniform float velocidade = 1.8;
uniform float altura = 1.0;          // fração da altura do quad que a chama alcança com força 1
uniform float forca = 1.0;           // 1 = acesa · 0 = só brasas (apagou)
uniform float brilho = 1.0;          // intensidade (braseiros < 1)
uniform vec3 furo_centro = vec3(0.0, 1.5, 0.0);  // projétil (mundo)
uniform float furo = 0.0;            // 0..1: abertura em volta do projétil
uniform float furo_raio = 0.75;
uniform vec3 cam_frente = vec3(0.0, 0.0, -1.0);
uniform vec2 tamanho = vec2(1.0, 3.0); // tamanho do quad (m)

varying vec3 mundo;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.1 + 3.7) * 0.3 + ruido(p * 4.3 + 9.1) * 0.15; }

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV; uv.y = 1.0 - uv.y;   // 0 = base
	float t = TIME * velocidade + semente * 3.1;
	// abertura: empurra a forma para longe do projétil (no plano da câmera) e recorta um túnel
	vec3 d = mundo - furo_centro; d -= cam_frente * dot(d, cam_frente);
	float dist = length(d);
	float empurra = furo * exp(-dist / furo_raio) * 0.7;
	vec2 dir = dist > 0.001 ? normalize(vec2(d.x, d.y)) : vec2(0.0, 1.0);
	uv -= dir * empurra / tamanho;
	// altura com tremulação; com força baixa as línguas encolhem até sumir
	float topo = altura * forca * (0.78 + 0.22 * ruido(vec2(t * 0.9, semente)));
	float y = uv.y / max(topo, 0.001);
	if (y > 1.3 || topo < 0.01) { discard; }   // acima da ponta: nada a desenhar (poupa o ruído)
	float ondula = (fbm(vec2(uv.y * 3.0 - t * 1.3, semente)) - 0.5) * 0.55 * clamp(y, 0.0, 1.2);
	float x = uv.x - 0.5 + ondula;
	float larg = mix(0.42, 0.04, pow(clamp(y, 0.0, 1.0), 0.75));
	float corpo = smoothstep(larg, larg * 0.25, abs(x));
	float lingua = fbm(vec2(x * 4.0, uv.y * 2.6 - t * 2.2));
	float fim = 1.0 - smoothstep(0.55, 1.0, y + (lingua - 0.5) * 0.55);
	float base = smoothstep(0.0, 0.06, uv.y);
	float a = corpo * fim * base;
	a *= smoothstep(0.15, 0.45, lingua + 0.35 * (1.0 - y));  // buracos e bordas recortadas
	// recorte do túnel e borda clara em volta do projétil
	float tunel = smoothstep(furo_raio * 0.55, furo_raio * 1.05, dist);
	a *= mix(1.0, tunel, furo);
	float borda = furo * smoothstep(furo_raio * 0.5, furo_raio * 0.95, dist) * (1.0 - smoothstep(furo_raio * 0.95, furo_raio * 1.5, dist));
	// cor: branco-amarelado no centro da base, laranja, vermelho escuro nas pontas
	float quente = clamp(corpo * (1.15 - y), 0.0, 1.0);
	vec3 cor = mix(vec3(0.5, 0.04, 0.02), vec3(1.0, 0.36, 0.06), smoothstep(0.12, 0.6, quente));
	cor = mix(cor, vec3(1.0, 0.86, 0.5), smoothstep(0.7, 1.0, quente));
	cor = mix(cor, vec3(1.0, 0.82, 0.92), borda * 0.6);
	float apagando = smoothstep(0.0, 0.6, forca);
	cor *= mix(0.55, 1.0, apagando);
	ALBEDO = cor * a * brilho * 0.55 * (1.0 + borda * 1.2);
	ALPHA = clamp(a * brilho, 0.0, 1.0);
}
