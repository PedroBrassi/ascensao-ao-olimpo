shader_type canvas_item;
// Corrente vertical (ColorRect com um período da corrente pintada repetido): `desloc` (px) anda os elos para cima —
// a corrente sendo recolhida pelo guincho; `folga` (px) curva a corrente para o lado no meio (frouxa) e some quando
// ela estica.
uniform sampler2D textura : filter_linear, repeat_enable;
uniform float periodo = 37.0;     // px de um período da textura
uniform float comprimento = 180.0;
uniform float largura = 52.0;    // largura do retângulo (com sobra para a folga)
uniform float larg_tex = 26.0;   // largura da corrente na tela
uniform float desloc = 0.0;
uniform float folga = 0.0;
void fragment() {
	float y = UV.y * comprimento;
	float x = UV.x * largura - folga * sin(UV.y * PI);
	vec2 uv = vec2((x - (largura - larg_tex) * 0.5) / larg_tex, (y + desloc) / periodo);
	if (uv.x < 0.0 || uv.x > 1.0) discard;
	vec4 c = texture(textura, uv);
	// bordas laterais suaves (a textura traz um pouco da pedra de trás)
	c.a *= smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	COLOR = c;
}
