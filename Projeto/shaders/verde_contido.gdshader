shader_type canvas_item;
// Contém o verde forte da pintura (bordas decorativas dos portões, lanternas): dessatura e escurece os pixels
// verdes e claros, menos no retângulo `poupar` (UV). O verde vivo fica para o que é interativo (alavanca, pouso, saída).
uniform float forca : hint_range(0.0, 1.0) = 0.6;
uniform vec4 poupar = vec4(0.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float verde = smoothstep(0.0, 0.08, c.g - max(c.r, c.b)) * smoothstep(0.12, 0.35, c.g);
	float dentro = step(poupar.x, UV.x) * step(UV.x, poupar.z) * step(poupar.y, UV.y) * step(UV.y, poupar.w);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 frio = vec3(l * 0.82, l * 0.9, l * 0.88) * 0.85;
	c.rgb = mix(c.rgb, frio, forca * verde * (1.0 - dentro));
	COLOR = c;
}
