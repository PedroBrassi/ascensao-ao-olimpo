shader_type canvas_item;
// Estandartes pintados no fundo balançando ao vento: dentro de cada retângulo (UV), o topo fica preso
// e a parte de baixo ondula. Até 6 retângulos (x0, y0, x1, y1 em UV; zero = não usado).
uniform vec4 r0 = vec4(0.0); uniform vec4 r1 = vec4(0.0); uniform vec4 r2 = vec4(0.0);
uniform vec4 r3 = vec4(0.0); uniform vec4 r4 = vec4(0.0); uniform vec4 r5 = vec4(0.0);
uniform float amplitude = 0.0028;
vec2 ondula(vec2 uv, vec4 r, float k) {
	if (r.z <= 0.0 || uv.x < r.x || uv.x > r.z || uv.y < r.y || uv.y > r.w) return vec2(0.0);
	float v = (uv.y - r.y) / (r.w - r.y);
	float borda = smoothstep(0.0, 0.18, (uv.x - r.x) / (r.z - r.x)) * smoothstep(0.0, 0.18, (r.z - uv.x) / (r.z - r.x));
	return vec2(sin(TIME * 1.7 + v * 5.0 + k * 1.9) * amplitude * v * borda, 0.0);
}
void fragment() {
	vec2 d = ondula(UV, r0, 0.0) + ondula(UV, r1, 1.0) + ondula(UV, r2, 2.0) + ondula(UV, r3, 3.0) + ondula(UV, r4, 4.0) + ondula(UV, r5, 5.0);
	COLOR = texture(TEXTURE, UV + d);
}
