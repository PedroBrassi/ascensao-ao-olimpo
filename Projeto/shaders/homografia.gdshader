shader_type canvas_item;
// Projeta uma textura frontal (u,v em 0..1, v para cima) num quadrilátero da tela pela inversa de uma homografia:
// (u, v, w) = hinv · (x, y, 1). Fora do quadrilátero não desenha. A textura vem de uma SubViewport transparente
// (já pré-multiplicada), daí blend_premul_alpha.
render_mode blend_premul_alpha;
uniform sampler2D textura : filter_linear, repeat_disable;
uniform mat3 hinv;
uniform vec2 origem;
varying vec2 tela;
void vertex() { tela = VERTEX + origem; }
void fragment() {
	vec3 q = hinv * vec3(tela, 1.0);
	vec2 uv = q.xy / q.z;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) discard;
	COLOR = texture(textura, vec2(uv.x, 1.0 - uv.y));
}
