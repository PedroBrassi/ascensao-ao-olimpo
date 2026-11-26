shader_type canvas_item;
// Reflexo da mãe nos espelhos da contenção: recorte oval com borda suave e "sumir" (0→1) apagando a imagem em
// manchas a partir da borda, como uma lembrança se desfazendo.
uniform float sumir : hint_range(0.0, 1.0) = 0.0;
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
float ruido(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = (UV - 0.5) / vec2(0.5, 0.5);
	float r = length(d);
	float borda = 1.0 - smoothstep(0.82, 1.0, r);
	float n = mix(ruido(UV * 22.0), ruido(UV * 7.0), 0.5);
	float limiar = sumir * 1.35 - (1.0 - r) * 0.35;
	float fica = smoothstep(limiar - 0.06, limiar + 0.06, n);
	c.rgb = mix(c.rgb, vec3(1.0, 0.86, 0.92), 0.18 + 0.4 * sumir);  // reflexo rosado, lavado
	COLOR = vec4(c.rgb, c.a * borda * fica * alfa);
}
