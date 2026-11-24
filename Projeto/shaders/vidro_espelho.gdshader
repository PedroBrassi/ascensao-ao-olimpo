shader_type canvas_item;
// Vidro do espelho: brilho que varre o vidro ao girar + cintilação lenta. Só afeta os pixels do vidro
// (azulados e claros); a moldura de bronze fica como está.
uniform float varredura = -1.0;   // posição da faixa de brilho (-1 = fora; 0..1 atravessa)
uniform float aceso = 0.0;        // 1 = espelho alinhado com o receptor (tom rosado)
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float vidro = smoothstep(0.02, 0.12, c.b - c.r) * smoothstep(0.35, 0.6, c.b);
	float diag = UV.x * 0.6 + UV.y * 0.8;
	float faixa = (varredura >= 0.0) ? exp(-pow((diag - (varredura * 1.8 - 0.3)) / 0.07, 2.0)) : 0.0;
	float cintila = 0.06 * sin(TIME * 1.7 + diag * 9.0);
	vec3 tom = mix(vec3(1.0), vec3(1.15, 0.95, 1.08), aceso);
	c.rgb = mix(c.rgb, c.rgb * tom + vec3(faixa * 0.9 + cintila), vidro);
	COLOR = c;
}
