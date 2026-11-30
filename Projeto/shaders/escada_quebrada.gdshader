shader_type canvas_item;
// Escadaria da Subida com o lance de cima desabado. A escada da arte é vista em 3/4: cada degrau sai da linha dos pés
// (a → b) na direção `largura_dir` por `largura` px, e tem `espessura` px de espelho e apoio por baixo. Some o trecho
// desse "paralelepípedo" entre x0 e x1 (x medido na linha dos pés); as bordas ficam irregulares e escurecidas, como
// pedra partida. Coordenadas em pixels da tela.
uniform float x0 = 715.0;
uniform float x1 = 900.0;
uniform vec2 a = vec2(250.0, 736.7);
uniform vec2 b = vec2(917.7, 313.6);
uniform vec2 largura_dir = vec2(0.959, 0.283);
uniform float largura_ini = -30.0;
uniform float largura = 255.0;
uniform float espessura = 40.0;
uniform float x_max = 2000.0;   // à direita disto nada some: o patamar e os restos de degrau presos a ele ficam
varying vec2 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float ruido(float y) { return sin(y * 0.21) * 7.0 + sin(y * 0.057 + 1.3) * 10.0 + sin(y * 0.9) * 2.5; }
// distância (em x da linha dos pés) até a borda do corte; < 0 dentro do corte
float dentro(vec2 p) {
	vec2 R = b - a;
	float det = R.x * largura_dir.y - R.y * largura_dir.x;
	vec2 q = p - a;
	float u = (q.x * largura_dir.y - q.y * largura_dir.x) / det;
	float v = (R.x * q.y - R.y * q.x) / det;
	float xl = a.x + u * R.x;
	if (v < largura_ini || v > largura) return 999.0;
	float e0 = x0 + ruido(v * 0.6 + p.y * 0.25);
	float e1 = x1 + ruido(v * 0.6 + p.y * 0.25 + 50.0) * 0.5;
	float em = x_max + ruido(p.y * 0.35 + 20.0) * 0.6;
	return max(max(e0 - xl, xl - e1), p.x - em);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = 999.0;
	for (int i = 0; i <= 24; i++) d = min(d, dentro(mundo - vec2(0.0, espessura * float(i) / 24.0)));
	if (d < 0.0) c.a = 0.0;
	else if (d < 7.0) c.rgb *= mix(0.45, 1.0, d / 7.0);   // quebra escura nas bordas
	COLOR = c;
}
