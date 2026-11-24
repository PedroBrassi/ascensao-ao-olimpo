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

func _physics_process(delta: float) -> void:
	_t += delta
	position.x += direcao * velocidade * delta
	if position.x < x_min or position.x > x_max: queue_free()
	queue_redraw()

func _tocar(corpo: Node) -> void:
	if corpo.is_in_group(&"jogador") and corpo.has_method("receber_dano"):
		if dano <= 0:
			if corpo.has_method("empurrar"): corpo.empurrar(Vector2(direcao * empurrao, -300.0), 0.45)
			empurrou.emit()
		elif corpo.receber_dano(dano) and "velocity" in corpo:
			corpo.velocity.x = direcao * empurrao; corpo.velocity.y = -200.0
		Audio.tocar("projetil_impacto", -3.0)

func _draw() -> void:
	# O corpo da onda ocupa exatamente a área de dano (70 px × altura): o que é branco/azul forte machuca;
	# o rastro baixo e transparente atrás dela não machuca (dá para cair ali).
	var d := direcao; var h := altura - 6.0; var w := 35.0
	var bal: float = sin(_t * 14.0) * 4.0  # balanço lateral da crista
	# rastro inofensivo: espuma baixa e apagada
	for i in 6:
		var x := -d * (w + 12 + i * 20)
		draw_circle(Vector2(x, -4 - 2 * sin(_t * 10 + i)), 7 - i, Color(1, 1, 1, 0.28 - i * 0.04))
	draw_rect(Rect2(minf(-d * w, -d * (w + 120)), -3, 120, 3), Color(0.7, 0.9, 1, 0.25))
	# sombra molhada no chão sob a onda
	draw_rect(Rect2(-w - 4, -2, w * 2 + 8, 4), Color(0, 0.05, 0.15, 0.5))
	# corpo: rampa baixa atrás subindo até a crista na frente, que se enrola para a frente
	var corpo := PackedVector2Array([
		Vector2(-d * w, 0), Vector2(-d * w, -h * 0.28), Vector2(-d * w * 0.3, -h * 0.62), Vector2(d * w * 0.25, -h * 0.9),
		Vector2(d * (w * 0.6 + bal * 0.4), -h), Vector2(d * (w + 7 + bal), -h * 0.82), Vector2(d * (w * 0.72), -h * 0.68),
		Vector2(d * w, -h * 0.38), Vector2(d * w, 0)])
	var contorno := corpo.duplicate(); contorno.append(corpo[0])
	draw_polyline(contorno, Color(0, 0.04, 0.12, 0.75), 6.0, true)
	draw_colored_polygon(corpo, Color(cor.darkened(0.15), 0.95))
	draw_colored_polygon(PackedVector2Array([Vector2(-d * w * 0.3, -h * 0.62), Vector2(d * w * 0.25, -h * 0.9), Vector2(d * (w * 0.6 + bal * 0.4), -h), Vector2(d * (w + 7 + bal), -h * 0.82), Vector2(d * (w * 0.72), -h * 0.68), Vector2(d * w * 0.1, -h * 0.55)]), Color(cor.lightened(0.45), 0.95))
	# crista de espuma e respingos à frente
	draw_polyline(PackedVector2Array([Vector2(-d * w * 0.3, -h * 0.62), Vector2(d * w * 0.25, -h * 0.9), Vector2(d * (w * 0.6 + bal * 0.4), -h), Vector2(d * (w + 7 + bal), -h * 0.82)]), Color(1, 1, 1, 0.95), 5.0, true)
	for i in 5:
		var a := _t * 9.0 + i * 1.7
		draw_circle(Vector2(d * (w + 10 + 7 * i + 3 * sin(a)), -h * (0.9 - i * 0.17) - 4 * cos(a)), 3.8 - i * 0.6, Color(1, 1, 1, 0.9))
	# frente do perigo: traço claro vertical na borda dianteira
	draw_line(Vector2(d * w, 0), Vector2(d * w, -h * 0.3), Color(1, 1, 1, 0.8), 3.0, true)
