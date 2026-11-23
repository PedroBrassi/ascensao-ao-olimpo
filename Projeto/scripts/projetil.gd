extends Area2D
## Projétil mágico simples (desenhado em código), atinge o jogador uma vez.
var direcao: float = 1.0
var velocidade: float = 420.0
var cor: Color = Color(1, 0.45, 0.8)
var dano: int = 1
var vida_util: float = 3.0
var y_final: float = INF  # se definido, desce até essa altura (esfera rente ao chão)

func _ready() -> void:
	collision_layer = 0; collision_mask = 2
	var f := CollisionShape2D.new(); var c := CircleShape2D.new(); c.radius = 16; f.shape = c; add_child(f)
	body_entered.connect(_tocar)

func _physics_process(delta: float) -> void:
	position.x += direcao * velocidade * delta
	if y_final != INF: global_position.y = move_toward(global_position.y, y_final, 420.0 * delta)
	vida_util -= delta
	if vida_util <= 0: queue_free()
	queue_redraw()

func _tocar(corpo: Node) -> void:
	if corpo.is_in_group(&"jogador") and corpo.has_method("receber_dano"):
		corpo.receber_dano(dano)
		Audio.tocar("projetil_impacto", -3.0)
		queue_free()

func _draw() -> void:
	var t: float = Time.get_ticks_msec() / 120.0
	draw_circle(Vector2.ZERO, 18, Color(cor, 0.25))
	draw_circle(Vector2.ZERO, 11 + sin(t) * 2, Color(cor, 0.8))
	draw_circle(Vector2.ZERO, 5, Color(1, 1, 1, 0.95))
	for i in 3:
		draw_circle(Vector2(-direcao * (14 + i * 10), sin(t + i) * 4), 5 - i, Color(cor, 0.5 - i * 0.12))
