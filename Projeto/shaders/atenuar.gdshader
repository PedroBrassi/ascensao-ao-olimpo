shader_type canvas_item;
// Reduz o contraste de um trecho do fundo (escurece e dessatura, com borda suave em elipse).
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float escurecer : hint_range(0.0, 1.0) = 0.38;
uniform float dessaturar : hint_range(0.0, 1.0) = 0.55;
uniform float contraste : hint_range(0.0, 1.0) = 0.55; // 1 = mantém, 0 = achata no valor médio

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 r = mix(c, vec3(l), dessaturar);
	r = mix(vec3(0.22), r, contraste) * (1.0 - escurecer);
	vec2 d = (UV - 0.5) * 2.0;
	float m = 1.0 - smoothstep(0.45, 1.0, length(d));
	COLOR = vec4(mix(c, r, m), 1.0);
}
