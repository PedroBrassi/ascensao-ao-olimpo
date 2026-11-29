extends Area2D
## Onda baixa de Poseidon: corre rente ao chão até a borda da arena. Quem estiver no chão leva dano; pular resolve.
var direcao: float = 1.0
var velocidade: float = 430.0
var cor: Color = Color(0.25, 0.65, 1)
var dano: int = 1
var altura: float = 48.0
var _t: float = 0.0
var x_min: float = 150.0
var x_max: float = 1160.0
var empurrao: float = 300.0  # com dano 0 a onda só empurra (travessia)
var rastro_espuma: bool = false   # arena de Poseidon: deixa espuma no chão que baixa depois da passagem (espuma_rastro.gd)
signal empurrou

func _ready() -> void:
	collision_layer = 0; collision_mask = 2
	var f := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(70, altura - 6)
	f.shape = r; f.position = Vector2(0, -(altura - 6) / 2); add_child(f)
	body_entered.connect(_tocar)
	z_index = 3
	if rastro_espuma:
		var r2 := Node2D.new(); r2.set_script(load("res://scripts/espuma_rastro.gd")); r2.onda = self; r2.y_chao = global_position.y
		r2.z_index = -1; get_parent().add_child.call_deferred(r2)

var _dissipando: float = -1.0   # ≥ 0: crista baixando e virando espuma (já não fere)
const NASCER := 0.1               # a onda cresce do jorro do impacto em 0,1 s
const DISSIPAR := 0.75

func _physics_process(delta: float) -> void:
	_t += delta
	if _dissipando >= 0.0:
		_dissipando += delta
		position.x += direcao * velocidade * 0.12 * delta * (1.0 - _dissipando / DISSIPAR)  # a espuma ainda escorre um pouco
		if _dissipando >= DISSIPAR: queue_free()
		queue_redraw(); return
	position.x += direcao * velocidade * delta
	if position.x < x_min or position.x > x_max: _dissipar()
	queue_redraw()

func _dissipar() -> void:
	_dissipando = 0.0
	set_deferred("monitoring", false)
	Audio.tocar("onda_quebrar", -6.0)

func _tocar(corpo: Node) -> void:
	if _dissipando >= 0.0: return
	if corpo.is_in_group(&"jogador") and corpo.has_method("receber_dano"):
		if corpo.has_method("invulneravel") and corpo.invulneravel() and corpo.has_node("Passo") and corpo.get_node("Passo").em_nevoa(): return  # névoa atravessa a onda
		if dano <= 0:
			if corpo.has_method("empurrar"): corpo.empurrar(Vector2(direcao * empurrao, -300.0), 0.45)
			empurrou.emit()
		elif corpo.receber_dano(dano) and "velocity" in corpo:
			corpo.velocity.x = direcao * empurrao; corpo.velocity.y = -200.0
		Audio.tocar("projetil_impacto", -3.0)

## Paleta pintada (perto dos azuis da cúpula e da Travessia): fundo, meio e luz da água.
const AZUL_FUNDO := Color(0.07, 0.3, 0.46)
const AZUL_MEIO := Color(0.2, 0.52, 0.7)
const AZUL_LUZ := Color(0.62, 0.86, 0.94)

func _ruido(x: float) -> float:  # 0..1, irregular e estável (espuma que não pisca)
	return 0.5 + 0.5 * sin(x * 1.7 + 0.6 * sin(x * 3.1 + _t * 2.0)) * cos(x * 0.73 - _t * 1.3)

func _espuma_residual(a: float) -> void:
	# rastro inofensivo: lençol baixo (≤ 6 px), translúcido e de pouco contraste — dá para pousar aqui
	var d := direcao; var w := 35.0
	var pts := PackedVector2Array()
	for i in 13:
		var x := -d * (w + i * 14.0)
		pts.append(Vector2(x, -2.5 - 2.5 * (1.0 - i / 12.0) * (0.6 + 0.4 * _ruido(i * 1.3))))
	pts.append(Vector2(-d * (w + 12 * 14.0), 0)); pts.append(Vector2(-d * w, 0))
	draw_colored_polygon(pts, Color(AZUL_LUZ, 0.16 * a))
	for i in 9:
		var r: float = (3.2 - i * 0.28) * (0.7 + 0.5 * _ruido(i * 2.1))
		draw_circle(Vector2(-d * (w + 8 + i * 18.0 + 4.0 * _ruido(i)), -2.5 - 1.5 * _ruido(i + 5.0)), r, Color(0.92, 0.97, 1.0, (0.2 - i * 0.018) * a))

func _draw() -> void:
	# Área de dano = 70 px × (altura − 6) centrada na onda; a borda dianteira branca marca onde ela começa.
	# Corpo translúcido nos azuis do cenário; contorno escuro só suave e só na base/traseira (a crista branca já se
	# destaca do fundo); espuma irregular na crista; lençol de espuma de pouco contraste atrás (inofensivo).
	var d := direcao; var w := 35.0; var hh := altura - 6.0
	if _dissipando >= 0.0:  # crista baixa e vira espuma de contraste suave
		var f: float = _dissipando / DISSIPAR
		var hd: float = hh * 1.1 * (1.0 - f)
		_espuma_residual(1.0 - f)
		var pts := PackedVector2Array([Vector2(-d * w * 1.6, 0), Vector2(-d * w * 0.5, -hd * 0.5), Vector2(d * w * 0.2, -hd), Vector2(d * (w + 25 * f), -hd * 0.45), Vector2(d * (w + 40 * f), 0)])
		_sobre_cor(pts, Color(AZUL_LUZ, 0.4 * (1.0 - f)))
		for i in 14:
			var a := i * 0.63
			draw_circle(Vector2(d * (-w * 1.4 + i * 8.0 + 30 * f * sin(a)), -3.0 - hd * 0.6 * abs(sin(a + f * 3.0))), (4.5 - 3.0 * f) * (0.6 + 0.6 * _ruido(i)), Color(0.95, 0.98, 1.0, 0.45 * (1.0 - f)))
		return
	var nasc: float = clampf(_t / NASCER, 0.0, 1.0)
	var H := hh * (0.3 + 0.7 * nasc)   # a crista branca fica no topo da área de dano: o que se vê é o que atinge
	_espuma_residual(nasc)
	draw_rect(Rect2(-w - 6, -2, w * 2 + 12, 3), Color(0.0, 0.06, 0.14, 0.3))  # sombra molhada (suave)
	draw_rect(Rect2(-w, -1.5, w * 2, 3), Color(1, 1, 1, 0.55 * nasc))       # faixa no chão = largura exata de onde a onda atinge
	var c: float = fmod(_t * 2.4, 1.0)
	var en: float = sin(c * PI * 0.5)
	var pico := Vector2(d * w * 0.15, -H)
	var corpo := PackedVector2Array([
		Vector2(-d * w * 2.2, 0), Vector2(-d * w * 1.5, -H * 0.12), Vector2(-d * w * 0.9, -H * 0.32), Vector2(-d * w * 0.35, -H * 0.66),
		pico, Vector2(d * w * 0.62, -H * 0.86), Vector2(d * w * 0.86, -H * 0.62), Vector2(d * w * 0.95, -H * 0.36), Vector2(d * w, 0)])
	# contorno suave só na base e na traseira (onde a água encontra o chão/o fundo); a crista dispensa
	draw_polyline(PackedVector2Array([corpo[3], corpo[2], corpo[1], corpo[0], Vector2(d * w, 0)]), Color(0.0, 0.07, 0.16, 0.32), 3.0, true)
	# corpo em camadas translúcidas: fundo → meio → luz (o cenário aparece um pouco através da água)
	_sobre_cor(corpo, Color(AZUL_FUNDO, 0.78))
	_sobre_cor(PackedVector2Array([Vector2(-d * w * 0.9, -H * 0.32), Vector2(-d * w * 0.35, -H * 0.66), pico, Vector2(d * w * 0.62, -H * 0.86), Vector2(d * w * 0.5, -H * 0.5), Vector2(-d * w * 0.2, -H * 0.25)]), Color(AZUL_MEIO, 0.75))
	_sobre_cor(PackedVector2Array([Vector2(-d * w * 0.35, -H * 0.66), pico, Vector2(d * w * 0.62, -H * 0.86), Vector2(d * w * 0.3, -H * 0.72)]), Color(AZUL_LUZ, 0.7))
	for i in 3:  # veios de luz subindo pela face (variam de azul)
		var y0: float = -H * (0.18 + 0.16 * i) - 2.0 * sin(_t * 10.0 + i * 1.7)
		draw_line(Vector2(-d * w * (1.1 - i * 0.25), y0 + 6), Vector2(d * w * 0.55, y0 - H * 0.1), Color(AZUL_LUZ.lerp(AZUL_MEIO, i * 0.3), 0.4), 2.5, true)
	var barril := Vector2(d * w * 0.62, -H * 0.5)  # tubo sob o lábio (mais fundo, translúcido)
	draw_circle(barril, H * 0.17, Color(AZUL_FUNDO.darkened(0.35), 0.75))
	var lp := PackedVector2Array()
	var raio: float = H * 0.34
	var cen := Vector2(d * w * 0.55, -H * 0.62)
	var a_ini: float = -PI * 0.75; var a_fim: float = lerpf(-PI * 0.25, PI * 0.45, en)
	for i in 10:
		var u: float = i / 9.0
		var a2: float = lerpf(a_ini, a_fim, u)
		lp.append(Vector2(cen.x + d * cos(a2) * raio, cen.y + sin(a2) * raio))
	lp[0] = pico
	draw_polyline(lp, Color(AZUL_MEIO, 0.85), 8.0, true)
	draw_polyline(lp, Color(1, 1, 1, 0.95), 3.5, true)
	# espuma irregular na crista: bolhas de tamanhos variados ao longo do topo e do lábio
	var topo := PackedVector2Array([Vector2(-d * w * 0.9, -H * 0.32), Vector2(-d * w * 0.35, -H * 0.66), pico])
	for k in topo.size() - 1:
		for m in 5:
			var u: float = m / 5.0
			var q: Vector2 = topo[k].lerp(topo[k + 1], u)
			var rr: float = 1.8 + 2.6 * _ruido(k * 5.0 + m)
			draw_circle(q + Vector2(0, -1.0 - 1.5 * _ruido(m + k * 7.0 + 3.0)), rr, Color(1, 1, 1, 0.55 + 0.4 * _ruido(m * 1.9 + k)))
	for i in 6:
		var a := _t * 11.0 + i * 1.9
		draw_circle(pico + Vector2(-d * (i * 6.0 + 3.0 * _ruido(i)), -3.0 - 3.5 * abs(sin(a))), (3.4 - i * 0.4) * (0.7 + 0.5 * _ruido(i * 3.0)), Color(1, 1, 1, 0.85))
	if c > 0.65:  # quebra: respingos caindo à frente
		var q: float = (c - 0.65) / 0.35
		for i in 7:
			var p := lp[lp.size() - 1] + Vector2(d * (3.0 + i * 2.5 + 12.0 * q), -4.0 + 26.0 * q * q + sin(i * 2.3) * 5.0)
			draw_circle(p, (3.2 - i * 0.35) * (0.7 + 0.5 * _ruido(i)), Color(1, 1, 1, 0.85 * (1.0 - q * 0.5)))
	# frente do perigo: traço branco na borda dianteira, do chão até a altura da área de dano (sombra fina para ler)
	draw_line(Vector2(d * (w + 1.5), 2), Vector2(d * (w + 1.5), -hh), Color(0, 0.05, 0.12, 0.35), 3.0, true)
	draw_line(Vector2(d * w, 2), Vector2(d * w, -hh), Color(1, 1, 1, 0.95), 3.0, true)
	for i in 4:  # espuma na base da frente
		draw_circle(Vector2(d * (w + 2 + i * 5), -3 - sin(_t * 15.0 + i) * 2.0), (3.5 - i * 0.6) * (0.8 + 0.4 * _ruido(i * 2.0)), Color(1, 1, 1, 0.8))
	if nasc < 1.0:
		for i in 7:
			draw_circle(Vector2(d * (-12 + i * 7), -H - 14 * (1.0 - nasc) - i * 3), 4.5 * (1.0 - nasc), Color(1, 1, 1, 0.85))

func _sobre_cor(pts: PackedVector2Array, cor: Color) -> void:
	if Geometry2D.triangulate_polygon(pts).is_empty(): draw_polyline(pts, cor, 3.0)
	else: draw_colored_polygon(pts, cor)
