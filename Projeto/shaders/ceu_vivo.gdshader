shader_type canvas_item;
// Céu vivo: as nuvens derivam devagar (vai e volta, sem mostrar emenda) e, se houver mar, ele cintila.
// Opcional: cascata (retângulo em UV) com faixas de água descendo.
uniform float deriva = 0.006;            // amplitude do vai-e-vem horizontal (em UV)
uniform float mar_y = -1.0;              // UV.y onde começa o mar (-1 = sem mar)
uniform float mar_y_fim = 1.0;
uniform vec4 cascata = vec4(0.0);        // x0, y0, x1, y1 em UV (0 = sem cascata)
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	float topo = 1.0 - smoothstep(0.0, 0.6, uv.y);   // o alto do céu deriva mais que o horizonte
	uv.x += sin(TIME * 0.035) * deriva * topo + sin(TIME * 0.11 + uv.y * 8.0) * 0.0008 * topo;
	vec4 c = texture(TEXTURE, uv);
	if (mar_y >= 0.0 && uv.y > mar_y && uv.y < mar_y_fim) {
		float n = ruido(vec2(uv.x * 260.0 + TIME * 0.6, uv.y * 900.0));
		float brilho = smoothstep(0.86, 1.0, n) * (0.5 + 0.5 * sin(TIME * 3.0 + uv.x * 40.0));
		c.rgb += vec3(brilho * 0.35);
	}
	if (cascata.z > 0.0 && uv.x > cascata.x && uv.x < cascata.z && uv.y > cascata.y && uv.y < cascata.w) {
		float fx = (uv.x - cascata.x) / (cascata.z - cascata.x);
		float faixas = ruido(vec2(fx * 14.0, uv.y * 40.0 - TIME * 6.0));
		float agua = smoothstep(0.55, 0.95, (c.r + c.g + c.b) / 3.0);  // só onde já é água clara
		c.rgb += vec3(0.85, 0.95, 1.0) * smoothstep(0.55, 0.9, faixas) * agua * 0.45;
	}
	COLOR = c;
}
