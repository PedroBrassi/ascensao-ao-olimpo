shader_type canvas_item;
// Folhagem do primeiro plano balançando ao vento. As bordas da tela e a base ficam presas
// (os ramos "nascem" ali); o deslocamento cresce para dentro da tela, como pontas de galho.
uniform float amplitude = 2.2;   // px
uniform float velocidade = 1.1;
uniform vec2 tamanho = vec2(1280.0, 720.0);
void fragment() {
	vec2 uv = UV;
	float preso_borda = smoothstep(0.0, 0.10, min(uv.x, 1.0 - uv.x));
	float preso_base = 1.0 - smoothstep(0.90, 1.0, uv.y);
	float peso = max(preso_borda, 0.35) * preso_base;
	float onda = sin(TIME * velocidade + uv.y * 7.0 + uv.x * 3.0) * 0.7 + sin(TIME * velocidade * 1.9 + uv.x * 11.0) * 0.3;
	vec2 d = vec2(onda * amplitude, cos(TIME * velocidade * 0.8 + uv.x * 5.0) * amplitude * 0.35) * peso / tamanho;
	COLOR = texture(TEXTURE, uv + d);
}
