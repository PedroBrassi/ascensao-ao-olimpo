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
signal empurrou

func _ready() -> void:
	collision_layer = 0; collision_mask = 2
	var f := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(70, altura - 6)
	f.shape = r; f.position = Vector2(0, -(altura - 6) / 2); add_child(f)
	body_entered.connect(_tocar)
	z_index = 3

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
		if dano <= 0:
			if corpo.has_method("empurrar"): corpo.empurrar(Vector2(direcao * empurrao, -300.0), 0.45)
			empurrou.emit()
		elif corpo.receber_dano(dano) and "velocity" in corpo:
			corpo.velocity.x = direcao * empurrao; corpo.velocity.y = -200.0
		Audio.tocar("projetil_impacto", -3.0)

func _espuma_residual(a: float) -> void:
	# rastro inofensivo: lençol de espuma baixo (≤ 6 px), contraste suave — dá para pousar aqui
	var d := direcao; var w := 35.0
	var pts := PackedVector2Array()
	for i in 13:
		var x := -d * (w + i * 14.0)
		pts.append(Vector2(x, -3.0 - 2.5 * (1.0 - i / 12.0) - 1.2 * sin(_t * 8.0 + i * 1.3)))
	pts.append(Vector2(-d * (w + 12 * 14.0), 0)); pts.append(Vector2(-d * w, 0))
	draw_colored_polygon(pts, Color(0.75, 0.9, 1.0, 0.22 * a))
	for i in 9:
		draw_circle(Vector2(-d * (w + 8 + i * 18.0), -3.0 - sin(_t * 7.0 + i) * 1.5), 3.5 - i * 0.3, Color(1, 1, 1, (0.32 - i * 0.03) * a))

func _draw() -> void:
	# Área de dano = 70 px × (altura − 6) centrada na onda; a borda dianteira clara marca onde começa o perigo.
	# A crista desenhada sobe acima dela (espuma e lábio enrolando) só para a onda ser lida como onda à distância;
	# atrás, o lençol de espuma baixo e apagado é inofensivo (dá para pousar).
	var d := direcao; var w := 35.0; var hh := altura - 6.0
	if _dissipando >= 0.0:  # crista baixa e vira espuma de contraste suave
		var f: float = _dissipando / DISSIPAR
		var hd: float = hh * 1.1 * (1.0 - f)
		_espuma_residual(1.0 - f)
		var pts := PackedVector2Array([Vector2(-d * w * 1.6, 0), Vector2(-d * w * 0.5, -hd * 0.5), Vector2(d * w * 0.2, -hd), Vector2(d * (w + 25 * f), -hd * 0.45), Vector2(d * (w + 40 * f), 0)])
		_sobre_cor(pts, Color(0.62, 0.82, 0.96, 0.5 * (1.0 - f)))
		for i in 14:
			var a := i * 0.63
			draw_circle(Vector2(d * (-w * 1.4 + i * 8.0 + 30 * f * sin(a)), -3.0 - hd * 0.6 * abs(sin(a + f * 3.0))), 4.5 - 3.0 * f, Color(1, 1, 1, 0.5 * (1.0 - f)))
		return
	var nasc: float = clampf(_t / NASCER, 0.0, 1.0)
	var H := hh * 1.55 * (0.3 + 0.7 * nasc)       # altura visual da crista
	_espuma_residual(nasc)
	draw_rect(Rect2(-w - 6, -2, w * 2 + 12, 4), Color(0, 0.05, 0.15, 0.55))  # sombra molhada sob a onda
	var c: float = fmod(_t * 2.4, 1.0)            # ciclo do lábio: sobe → enrola → quebra
	var en: float = sin(c * PI * 0.5)             # 0 → 1 (quanto já enrolou)
	var pico := Vector2(d * w * 0.15, -H)
	# corpo: rampa longa atrás (baixa, fora da área de dano) → pico → face dianteira côncava até a borda
	var corpo := PackedVector2Array([
		Vector2(-d * w * 2.2, 0), Vector2(-d * w * 1.5, -H * 0.12), Vector2(-d * w * 0.9, -H * 0.32), Vector2(-d * w * 0.35, -H * 0.66),
		pico, Vector2(d * w * 0.62, -H * 0.86), Vector2(d * w * 0.86, -H * 0.62), Vector2(d * w * 0.95, -H * 0.36), Vector2(d * w, 0)])
	var contorno := corpo.duplicate(); contorno.append(corpo[0])
	draw_polyline(contorno, Color(0, 0.04, 0.12, 0.85), 6.0, true)
	_sobre_cor(corpo, Color(cor.darkened(0.35), 0.97))
	_sobre_cor(PackedVector2Array([Vector2(-d * w * 0.9, -H * 0.32), Vector2(-d * w * 0.35, -H * 0.66), pico, Vector2(d * w * 0.62, -H * 0.86), Vector2(d * w * 0.5, -H * 0.5), Vector2(-d * w * 0.2, -H * 0.25)]), Color(cor, 0.95))
	_sobre_cor(PackedVector2Array([Vector2(-d * w * 0.35, -H * 0.66), pico, Vector2(d * w * 0.62, -H * 0.86), Vector2(d * w * 0.3, -H * 0.72)]), Color(cor.lightened(0.45), 0.95))
	for i in 3:  # veios de água clara subindo pela face
		var y0: float = -H * (0.18 + 0.16 * i) - 2.0 * sin(_t * 10.0 + i * 1.7)
		draw_line(Vector2(-d * w * (1.1 - i * 0.25), y0 + 6), Vector2(d * w * 0.55, y0 - H * 0.1), Color(cor.lightened(0.5), 0.55), 2.5, true)
	# tubo escuro sob o lábio
	var barril := Vector2(d * w * 0.62, -H * 0.5)
	draw_circle(barril, H * 0.17, Color(0.01, 0.08, 0.22, 0.9))
	# lábio: nasce no pico, avança e enrola para baixo à frente (no máximo 10 px além da borda de perigo)
	var lp := PackedVector2Array()
	var raio: float = H * 0.34
	var cen := Vector2(d * w * 0.55, -H * 0.62)
	var a_ini: float = -PI * 0.75; var a_fim: float = lerpf(-PI * 0.25, PI * 0.45, en)
	for i in 10:
		var u: float = i / 9.0
		var a2: float = lerpf(a_ini, a_fim, u)
		var px: float = cen.x + d * cos(a2) * raio
		lp.append(Vector2(px, cen.y + sin(a2) * raio))
	lp[0] = pico
	draw_polyline(lp, Color(0, 0.04, 0.12, 0.75), 11.0, true)
	draw_polyline(lp, Color(cor.lightened(0.55), 1.0), 8.0, true)
	draw_polyline(lp, Color(1, 1, 1, 0.95), 4.0, true)
	# espuma da crista
	draw_polyline(PackedVector2Array([Vector2(-d * w * 0.9, -H * 0.32), Vector2(-d * w * 0.35, -H * 0.66), pico]), Color(1, 1, 1, 0.9), 4.0, true)
	for i in 5:
		var a := _t * 11.0 + i * 1.9
		draw_circle(pico + Vector2(-d * (i * 7.0), -3.0 - 3.0 * abs(sin(a))), 3.6 - i * 0.5, Color(1, 1, 1, 0.9))
	# quebra: no fim do ciclo o lábio solta respingos que caem à frente
	if c > 0.65:
		var q: float = (c - 0.65) / 0.35
		for i in 7:
			var p := lp[lp.size() - 1] + Vector2(d * (3.0 + i * 2.5 + 12.0 * q), -4.0 + 26.0 * q * q + sin(i * 2.3) * 5.0)
			draw_circle(p, 3.4 - i * 0.35, Color(1, 1, 1, 0.9 * (1.0 - q * 0.5)))
	# frente do perigo: traço claro na borda dianteira, do chão até a altura da área de dano
	draw_line(Vector2(d * w, 2), Vector2(d * w, -hh), Color(0, 0.04, 0.12, 0.6), 6.0, true)
	draw_line(Vector2(d * w, 2), Vector2(d * w, -hh), Color(1, 1, 1, 0.95), 3.0, true)
	for i in 4:  # espuma na base da frente
		draw_circle(Vector2(d * (w + 2 + i * 5), -3 - sin(_t * 15.0 + i) * 2.0), 3.5 - i * 0.6, Color(1, 1, 1, 0.85))
	if nasc < 1.0:  # jorro do nascimento
		for i in 7:
			draw_circle(Vector2(d * (-12 + i * 7), -H - 14 * (1.0 - nasc) - i * 3), 4.5 * (1.0 - nasc), Color(1, 1, 1, 0.85))

func _sobre_cor(pts: PackedVector2Array, cor: Color) -> void:
	if Geometry2D.triangulate_polygon(pts).is_empty(): draw_polyline(pts, cor, 3.0)  # polígono degenerado (lado invertido)
	else: draw_colored_polygon(pts, cor)
