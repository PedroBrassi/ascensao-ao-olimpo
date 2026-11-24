shader_type canvas_item;
// Pontes e ruínas da Subida (camada L2): à esquerda/baixo ficam distantes (névoa azulada, transparentes, não parecem
// caminho); o templo no alto à direita, perto da saída, fica nítido e com borda quente — a meta aparece mais definida.
uniform vec4 nevoa : source_color = vec4(0.62, 0.66, 0.82, 1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float meta = smoothstep(0.62, 0.8, UV.x) * smoothstep(0.55, 0.3, UV.y);   // templo e escadaria do alto
	float def = mix(0.0, 1.0, meta);
	vec3 r = mix(c.rgb * 0.75 + nevoa.rgb * 0.35, c.rgb, def);
	// borda quente no templo: realça pixels claros
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	r += vec3(1.0, 0.82, 0.45) * smoothstep(0.65, 0.95, l) * 0.18 * def;
	COLOR = vec4(r, c.a * mix(0.42, 0.97, def));
}
