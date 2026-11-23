shader_type canvas_item;
// Visual das essências absorvidas pelo protagonista (uma cor por fase).
// fase 0 = mortal (sem efeito) · 1 Afrodite · 2 Ares · 3 Hades · 4 Poseidon · 5 Zeus · 6 Cronos (corrupção total)
uniform int fase : hint_range(0, 6) = 0;
uniform float intensidade : hint_range(0.0, 1.0) = 1.0;
uniform float espessura : hint_range(0.0, 8.0) = 3.0;

const vec3 CORES[7] = vec3[7](
	vec3(0.0), vec3(1.0, 0.45, 0.8), vec3(0.95, 0.15, 0.2), vec3(0.3, 0.95, 0.7),
	vec3(0.25, 0.55, 1.0), vec3(1.0, 0.82, 0.25), vec3(0.65, 0.25, 1.0));

float ruido(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (fase == 0) { COLOR = base; }
	else {
		vec3 cor = CORES[fase];
		float pulso = 0.75 + 0.25 * sin(TIME * 3.0);
		// contorno: alfa máximo dos vizinhos onde o próprio pixel é transparente
		vec2 px = TEXTURE_PIXEL_SIZE * espessura;
		float viz = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			viz = max(viz, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * px).a);
		}
		float contorno = clamp(viz - base.a, 0.0, 1.0);
		// marcas/fissuras: faixas finas que pulsam sobre o corpo, mais fortes nas fases altas
		float n = ruido(floor(UV * 48.0));
		float fissura = step(0.95 - 0.015 * float(fase), n) * step(0.5, base.a);
		float forca = intensidade * (0.35 + 0.1 * float(fase));
		vec3 dentro = base.rgb + cor * 0.18 * forca + cor * fissura * 0.8 * pulso * intensidade;
		float a = max(base.a, contorno * pulso * intensidade);
		vec3 rgb = mix(cor, dentro, base.a);
		COLOR = vec4(rgb, a);
	}
}
