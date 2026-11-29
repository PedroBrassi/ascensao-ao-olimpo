shader_type canvas_item;
// Visual das essências absorvidas pelo protagonista (uma cor por fase).
// fase 0 = mortal (sem efeito) · 1 Afrodite · 2 Ares · 3 Hades · 4 Poseidon · 5 Zeus · 6 Cronos (corrupção total)
uniform int fase : hint_range(0, 6) = 0;
uniform float intensidade : hint_range(0.0, 1.0) = 1.0;
uniform float espessura : hint_range(0.0, 8.0) = 3.0;
// Realce de leitura (vale para todos os personagens): os sprites renderizados saem escuros sobre os cenários pintados.
uniform float brilho : hint_range(0.5, 2.0) = 1.08;      // multiplica a cor
uniform float gama : hint_range(0.4, 1.5) = 0.95;       // < 1 clareia as sombras
uniform float saturacao : hint_range(0.0, 2.0) = 1.05;
uniform float contorno_escuro : hint_range(0.0, 1.0) = 0.55; // contorno fino escuro para separar do fundo
// Realce de silhueta: luz de recorte na borda interna (mais forte em cima), na cor de cada personagem.
// Ajuda a separar protagonista e chefe quando se cruzam. Alfa 0 = desligado.
uniform vec4 cor_realce : source_color = vec4(1.0, 0.9, 0.7, 0.0);
// Luz do lugar (integração com a pintura): multiplica o personagem pela cor ambiente da cena. Alfa = força (0 = desligado).
uniform vec4 luz_ambiente : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Desintegração na morte dos chefes: 0 inteiro → 1 desfeito. A borda que avança brilha na cor do elemento.
// sentido: 1 = desfaz dos pés para a cabeça, -1 = da cabeça para os pés, 0 = só em manchas (espalhado).
uniform float desfazer : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_desfazer : source_color = vec4(1.0, 0.8, 0.9, 1.0);
uniform float sentido = 1.0;

const vec3 CORES[7] = vec3[7](
	vec3(0.0), vec3(1.0, 0.45, 0.8), vec3(0.95, 0.15, 0.2), vec3(0.3, 0.95, 0.7),
	vec3(0.25, 0.55, 1.0), vec3(1.0, 0.82, 0.25), vec3(0.65, 0.25, 1.0));

float ruido(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido_suave(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ruido(i), ruido(i + vec2(1, 0)), f.x), mix(ruido(i + vec2(0, 1)), ruido(i + vec2(1, 1)), f.x), f.y);
}

vec3 realce(vec3 c) {
	c = pow(max(c, vec3(0.0)), vec3(gama)) * brilho;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return clamp(mix(vec3(l), c, saturacao), 0.0, 1.0);
}

void fragment() {
	vec4 base = COLOR;  // no Godot 4, COLOR já é textura × modulate (inclui o piscar de dano)
	base.rgb = realce(base.rgb);
	base.rgb = mix(base.rgb, base.rgb * luz_ambiente.rgb * 1.25, luz_ambiente.a);
	// contorno escuro de 1,5 px onde o pixel é transparente e há personagem ao lado
	vec2 p1 = TEXTURE_PIXEL_SIZE * 1.5;
	float viz1 = 0.0;
	for (int i = 0; i < 8; i++) {
		float a1 = float(i) * 0.785398;
		viz1 = max(viz1, texture(TEXTURE, UV + vec2(cos(a1), sin(a1)) * p1).a);
	}
	float borda = clamp(viz1 - base.a, 0.0, 1.0) * contorno_escuro;
	// borda interna: pixel opaco com vizinho transparente a 2,5 px (peso maior para cima)
	vec2 p2 = TEXTURE_PIXEL_SIZE * 2.5;
	float recorte = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 d = vec2(cos(float(i) * 0.785398), sin(float(i) * 0.785398));
		float peso = 0.55 + 0.45 * clamp(-d.y, 0.0, 1.0);
		recorte = max(recorte, (1.0 - texture(TEXTURE, UV + d * p2).a) * peso);
	}
	base.rgb = mix(base.rgb, cor_realce.rgb, cor_realce.a * recorte * step(0.5, base.a));
	base = vec4(mix(vec3(0.04, 0.03, 0.05), base.rgb, base.a / max(base.a + borda, 0.001)), max(base.a, borda));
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
	if (desfazer > 0.0) {
		float n = ruido_suave(UV * vec2(14.0, 22.0)) * 0.6 + ruido_suave(UV * 48.0) * 0.4;
		float g = sentido > 0.5 ? 1.0 - UV.y : (sentido < -0.5 ? UV.y : 0.5);
		float v = mix(n, g, abs(sentido) * 0.6) * 0.92 + 0.04;
		float limiar = desfazer * 1.08 - 0.04;
		float fica = step(limiar, v);
		float borda = (1.0 - smoothstep(limiar, limiar + 0.08, v)) * fica * step(0.01, desfazer);
		COLOR.rgb = mix(COLOR.rgb, cor_desfazer.rgb, borda * 0.9);
		COLOR.rgb = mix(COLOR.rgb, cor_desfazer.rgb, desfazer * 0.25);
		COLOR.a *= fica;
	}
}
