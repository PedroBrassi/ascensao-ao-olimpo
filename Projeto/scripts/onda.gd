extends Area2D
## Onda baixa de Poseidon: corre rente ao chão até a borda da arena. Quem estiver no chão leva dano; pular resolve.
var direcao: float = 1.0
var velocidade: float = 430.0
var cor: Color = Color(0.25, 0.65, 1)
var dano: int = 1
var altura: float = 48.0
var _t: float = 0.0

func _ready() -> void:
	collision_layer = 0; collision_mask = 2
	var f := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(70, altura - 6)
	f.shape = r; f.position = Vector2(0, -(altura - 6) / 2); add_child(f)
	body_entered.connect(_tocar)
	z_index = 3

func _physics_process(delta: float) -> void:
	_t += delta
	position.x += direcao * velocidade * delta
	if position.x < 150 or position.x > 1160: queue_free()
	queue_redraw()

func _tocar(corpo: Node) -> void:
	if corpo.is_in_group(&"jogador") and corpo.has_method("receber_dano"):
		if corpo.receber_dano(dano) and "velocity" in corpo:
			corpo.velocity.x = direcao * 300.0; corpo.velocity.y = -200.0
		Audio.tocar("projetil_impacto", -3.0)

func _draw() -> void:
	var d := direcao; var h := altura
	var pts := PackedVector2Array([Vector2(-d * 60, 0), Vector2(-d * 50, -h * 0.35), Vector2(-d * 20, -h * 0.75), Vector2(d * 5, -h), Vector2(d * 28, -h * 0.85), Vector2(d * 40, -h * 0.4), Vector2(d * 30, 0)])
	draw_colored_polygon(pts, Color(cor, 0.75))
	draw_polyline(PackedVector2Array([Vector2(-d * 20, -h * 0.75), Vector2(d * 5, -h), Vector2(d * 28, -h * 0.85)]), Color(1, 1, 1, 0.9), 4.0, true)
	for i in 4:  # espuma e rastro
		draw_circle(Vector2(-d * (70 + i * 22), -6 - 4 * sin(_t * 12 + i)), 6 - i, Color(1, 1, 1, 0.5 - i * 0.1))
